class_name QuestionBank
extends RefCounted

# EN and KK use the same ticket slots and lane mapping as the Russian deck.
# Regenerate them with tools/godot_export/export_drive_questions.py.
const DATA_PATH := "res://data/questions_road%s.json"
const MAX_IMAGES := 8

# The worker owns only the WebP bytes and a fresh Image. The native asset bridge,
# texture upload, cache and HUD callbacks stay on the Godot main thread.
class ImageJob:
	var key: String
	var image: Image

	func decode(raw: PackedByteArray) -> void:
		var result := Image.new()
		if not raw.is_empty() and result.load_webp_from_buffer(raw) == OK:
			image = result


var questions: Array[Dictionary] = []
var _deck: Array[int] = []
var _asked_this_run: Dictionary = {}
var _image_cache: Dictionary[String, Texture2D] = {}
var _pending: Dictionary[String, Array] = {}
var _queue: Array[String] = []
var _web_data: Dictionary[String, PackedByteArray] = {}
var _job: ImageJob
var _task := -1
var _closed := false
var _audio_cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	load_bank()


func load_bank() -> bool:
	questions.clear()
	_deck.clear()
	var path := DATA_PATH % ("_" + Ui.lang if Ui.lang in ["en", "kk"] else "")
	if not FileAccess.file_exists(path):
		push_warning("QuestionBank: missing %s" % path)
		return false
	var raw := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw)
	if not (parsed is Array):
		push_warning("QuestionBank: invalid JSON array")
		return false
	for item in parsed:
		if item is Dictionary:
			questions.append(item)
	_refill_deck(_deck, _rng)
	return not questions.is_empty()


func _refill_deck(deck: Array[int], rng: RandomNumberGenerator) -> void:
	deck.clear()
	for i in questions.size():
		deck.append(i)
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := deck[i]
		deck[i] = deck[j]
		deck[j] = tmp


func reset_deck() -> void:
	_asked_this_run.clear()
	_refill_deck(_deck, _rng)


func reset_run_history() -> void:
	_asked_this_run.clear()


# Preview and actual selection use the same rules. Only next_question consumes
# the real deck and random stream and records the question in the run history.
func _draw_index(deck: Array[int], rng: RandomNumberGenerator, priority_ids: Array[String]) -> int:
	if not priority_ids.is_empty() and rng.randf() < 0.40:
		var candidates: Array[int] = []
		for i in questions.size():
			var qid := String(questions[i].get("id", ""))
			if priority_ids.has(qid) and not _asked_this_run.has(qid):
				candidates.append(i)
		if not candidates.is_empty():
			return candidates[rng.randi() % candidates.size()]
	if deck.is_empty():
		_refill_deck(deck, rng)
	while not deck.is_empty():
		var idx: int = deck.pop_back()
		if not _asked_this_run.has(String(questions[idx].get("id", ""))):
			return idx
	return -1


func next_question(priority_ids: Array[String] = []) -> Dictionary:
	if questions.is_empty():
		return {}
	var idx := _draw_index(_deck, _rng, priority_ids)
	if idx < 0:
		return questions[0].duplicate(true)
	var q := questions[idx]
	_asked_this_run[String(q.get("id", ""))] = true
	return q.duplicate(true)


func prefetch_next_images(priority_ids: Array[String] = []) -> void:
	if _closed or questions.is_empty():
		return
	# Road capsules draw from the normal deck. Timed gates can favour mistakes.
	var preview := RandomNumberGenerator.new()
	preview.seed = _rng.seed
	preview.state = _rng.state
	var timed := maxi(0, _draw_index(_deck.duplicate(), preview, priority_ids))
	request_image(questions[timed].get("image"), Callable())
	if not priority_ids.is_empty():
		preview.state = _rng.state
		var capsule := maxi(0, _draw_index(_deck.duplicate(), preview, []))
		if capsule != timed:
			request_image(questions[capsule].get("image"), Callable())


func _cached(h: String) -> Texture2D:
	var texture: Texture2D = _image_cache.get(h)
	if texture != null:
		# Dictionaries preserve insertion order. Reinsert hits as most recent.
		_image_cache.erase(h)
		_image_cache[h] = texture
	return texture


func _upload(job: ImageJob) -> Texture2D:
	if job.image == null:
		return null
	var texture := ImageTexture.create_from_image(job.image)
	if texture != null:
		_image_cache[job.key] = texture
		if _image_cache.size() > MAX_IMAGES:
			_image_cache.erase(_image_cache.keys()[0])
	return texture


# Synchronous lookup for asset checks. In play the HUD always uses request_image.
func get_image(img_hash: Variant) -> Texture2D:
	if _closed or img_hash == null or String(img_hash) in ["", "null"]:
		return null
	var h := String(img_hash)
	var existing := _cached(h)
	if existing != null:
		return existing
	var job := ImageJob.new()
	job.key = h
	job.decode(PackFiles.bytes("res://questions/%s.webp" % h))
	return _upload(job)


func request_image(img_hash: Variant, on_ready: Callable) -> void:
	if _closed or img_hash == null or String(img_hash) in ["", "null"]:
		if on_ready.is_valid():
			on_ready.call(null)
		return
	var h := String(img_hash)
	var existing := _cached(h)
	if existing != null:
		if on_ready.is_valid():
			on_ready.call(existing)
		return
	var first := not _pending.has(h)
	if first:
		_pending[h] = []
	if on_ready.is_valid():
		_pending[h].append(on_ready)
	if first and PackFiles.web():
		PackFiles.fetch("res://questions/%s.webp" % h, _web_ready.bind(weakref(self), h))
	elif first:
		_enqueue(h)
	elif on_ready.is_valid() and _queue.has(h):
		_queue.erase(h)
		_enqueue(h)


func _enqueue(h: String) -> void:
	# Visible content goes before speculative work, preserving the review order.
	if not _pending[h].is_empty():
		for i in _queue.size():
			if _pending[_queue[i]].is_empty():
				_queue.insert(i, h)
				return
	_queue.append(h)


static func _web_ready(ok: bool, owner: WeakRef, h: String) -> void:
	# A browser response can outlive this scene or have other listeners. Retain
	# the bytes only until the HUD polls, release after all listeners have run.
	var path := "res://questions/%s.webp" % h
	var bank: QuestionBank = owner.get_ref()
	if bank != null and bank._pending.has(h):
		bank._web_data[h] = PackFiles.bytes(path) if ok else PackedByteArray()
		bank._enqueue(h)
	PackFiles.forget.call_deferred(path)


func _deliver(h: String, texture: Texture2D) -> void:
	var callbacks := _pending[h]
	_pending.erase(h)
	for callback: Callable in callbacks:
		if not _closed and callback.is_valid():
			callback.call(texture)


# Once per HUD frame, including the results screen. Never wait on a live worker
# during a ride. Single-threaded web exports process at most one picture per frame.
func poll_images() -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		var finished := _job
		_job = null
		_deliver(finished.key, _upload(finished))
		return
	if _queue.is_empty():
		return
	var h: String = _queue.pop_front()
	var job := ImageJob.new()
	job.key = h
	if _web_data.has(h):
		job.decode(_web_data[h])
		_web_data.erase(h)
		_deliver(h, _upload(job))
		return
	var raw := PackFiles.bytes("res://questions/%s.webp" % h)
	if raw.is_empty():
		_deliver(h, null)
		return
	_job = job
	_task = WorkerThreadPool.add_task(job.decode.bind(raw))


func shutdown_images() -> void:
	_closed = true
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_job = null
	_web_data.clear()
	_queue.clear()
	_pending.clear()
	_image_cache.clear()


func get_audio(question_id: String) -> AudioStream:
	if question_id.is_empty():
		return null
	if _audio_cache.has(question_id):
		return _audio_cache[question_id]
	var raw := PackFiles.bytes("res://question_audio/q_%s.mp3" % question_id)
	if raw.is_empty():
		return null
	var stream := AudioStreamMP3.new()
	stream.data = raw
	_audio_cache[question_id] = stream
	return stream


func size() -> int:
	return questions.size()
