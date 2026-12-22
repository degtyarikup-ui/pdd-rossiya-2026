class_name QuestionBank
extends RefCounted

const DATA_PATH := "res://data/questions_road.json"

var questions: Array[Dictionary] = []
var _deck: Array[int] = []
var _asked_this_run: Dictionary = {}
var _image_cache: Dictionary = {}
var _audio_cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	load_bank()


func load_bank() -> bool:
	questions.clear()
	_deck.clear()
	if not FileAccess.file_exists(DATA_PATH):
		push_warning("QuestionBank: missing %s" % DATA_PATH)
		return false
	var raw := FileAccess.get_file_as_string(DATA_PATH)
	var parsed = JSON.parse_string(raw)
	if not (parsed is Array):
		push_warning("QuestionBank: invalid JSON array")
		return false
	for item in parsed:
		if item is Dictionary:
			questions.append(item)
	_refill_deck()
	return not questions.is_empty()


func _refill_deck() -> void:
	_deck.clear()
	for i in questions.size():
		_deck.append(i)
	for i in range(_deck.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := _deck[i]
		_deck[i] = _deck[j]
		_deck[j] = tmp


func reset_deck() -> void:
	_asked_this_run.clear()
	_refill_deck()


func reset_run_history() -> void:
	_asked_this_run.clear()


func next_question(priority_ids: Array[String] = []) -> Dictionary:
	if questions.is_empty():
		return {}
	# Spaced repetition: ~40% chance to resurface a previously missed ticket not yet asked this run!
	if not priority_ids.is_empty() and _rng.randf() < 0.40:
		var candidates: Array[int] = []
		for i in questions.size():
			var qid := String(questions[i].get("id", ""))
			if priority_ids.has(qid) and not _asked_this_run.has(qid):
				candidates.append(i)
		if not candidates.is_empty():
			var pick: int = candidates[_rng.randi() % candidates.size()]
			var pq := questions[pick].duplicate(true)
			_asked_this_run[String(pq.get("id", ""))] = true
			return pq
	if _deck.is_empty():
		_refill_deck()
	var tries := _deck.size()
	while tries > 0 and not _deck.is_empty():
		var idx: int = _deck.pop_back()
		var qid := String(questions[idx].get("id", ""))
		if not _asked_this_run.has(qid):
			_asked_this_run[qid] = true
			return questions[idx].duplicate(true)
		tries -= 1
	var idx_fallback: int = _deck.pop_back() if not _deck.is_empty() else 0
	return questions[idx_fallback].duplicate(true)


func get_image(img_hash: Variant) -> Texture2D:
	if img_hash == null:
		return null
	var h := String(img_hash)
	if h.is_empty() or h == "null":
		return null
	if _image_cache.has(h):
		return _image_cache[h]
	var raw := PackFiles.bytes("res://questions/%s.webp" % h)
	if raw.is_empty():
		return null
	var img := Image.new()
	if img.load_webp_from_buffer(raw) != OK:
		return null
	var tex := ImageTexture.create_from_image(img)
	if tex != null:
		_image_cache[h] = tex
	return tex


func request_image(img_hash: Variant, on_ready: Callable) -> void:
	var existing := get_image(img_hash)
	if existing != null:
		on_ready.call(existing)
		return
	if img_hash == null:
		on_ready.call(null)
		return
	var h := String(img_hash)
	if h.is_empty() or h == "null" or not PackFiles.web():
		on_ready.call(null)
		return
	PackFiles.fetch("res://questions/%s.webp" % h, func(_ok: bool):
		on_ready.call(get_image(h))
	)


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
