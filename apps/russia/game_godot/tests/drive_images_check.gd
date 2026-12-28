## Run with godot --headless --script res://tests/drive_images_check.gd
extends SceneTree

var _failures := 0
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error(message)


func _drain(bank: QuestionBank) -> void:
	var deadline := Time.get_ticks_msec() + 5000
	while not bank._pending.is_empty() and Time.get_ticks_msec() < deadline:
		bank.poll_images()
		await process_frame
	_check(bank._pending.is_empty() and bank._task == -1, "Image queue stalled")


func _run() -> void:
	var bank := QuestionBank.new()
	var photos: Array[Dictionary] = []
	for q in bank.questions:
		if q.get("image") != null:
			photos.append(q)
	_check(photos.size() >= 50, "50 illustrated tickets required")
	if photos.size() < 50:
		quit(1)
		return

	# A preview must not change the order of either timed gates or road capsules.
	var control := QuestionBank.new()
	var mistakes: Array[String] = []
	for i in 30:
		mistakes.append(photos[i].id)
	for b: QuestionBank in [bank, control]:
		b._rng.seed = 348013
		b.reset_deck()
	var priorities_seen := 0
	var warm_us: Array[int] = []
	for i in 50:
		bank.prefetch_next_images(mistakes)
		await _drain(bank)
		var priority: Array[String] = []
		if i % 3 != 0:
			priority = mistakes
		var expected := control.next_question(priority)
		var actual := bank.next_question(priority)
		_check(actual == expected and bank._rng.state == control._rng.state and bank._deck == control._deck, "Preview consumed a question or random draw")
		if actual.id in mistakes:
			priorities_seen += 1
		if actual.get("image") != null:
			var delivered: Array = []
			var capture := func(texture): delivered.append(texture)
			var started := Time.get_ticks_usec()
			bank.request_image(actual.image, capture)
			warm_us.append(Time.get_ticks_usec() - started)
			_check(delivered.size() == 1 and delivered[0] != null, "Preview missed " + actual.id)
	_check(priorities_seen > 0, "Exercise spaced repetition")
	_check(not warm_us.is_empty(), "Expected illustrated questions")
	if not warm_us.is_empty():
		warm_us.sort()
		print("Warm requests: %d, median %d us, p95 %d us" % [warm_us.size(), warm_us[floori(warm_us.size() * 0.5)], warm_us[ceili(warm_us.size() * 0.95) - 1]])
	bank.shutdown_images()

	bank = QuestionBank.new()
	for i in 50:
		var h: String = photos[i].image
		var ready: Array[Texture2D] = []
		var receive := func(tex: Texture2D): ready.append(tex)
		bank.request_image(h, receive)
		bank.request_image(h, receive)
		_check(ready.is_empty() and bank._queue.size() == 1, "Miss must be asynchronous and coalesced")
		await _drain(bank)
		_check(ready.size() == 2 and ready[0] != null and ready[0] == ready[1], "Shared decode for " + h)
		bank.request_image(h, receive)
		_check(ready.size() == 3 and ready[2] == ready[0], "Warm picture must be delivered immediately")
		_check(bank._image_cache.size() == mini(i + 1, 8), "Texture limit")
	bank.reset_deck()
	_check(bank._image_cache.size() == 8, "Replay keeps a bounded warm cache")
	var oldest: String = photos[42].image
	bank.get_image(oldest)
	bank.get_image(photos[0].image)
	_check(bank._image_cache.has(oldest) and not bank._image_cache.has(photos[43].image), "Retain recently used pictures")
	var missing: Array = []
	bank.request_image("absent_image", func(texture): missing.append(texture))
	await _drain(bank)
	_check(missing == [null] and bank._image_cache.size() == 8, "Missing image does not poison the cache")
	bank.shutdown_images()

	# Feed actual PackFiles bytes through the browser callback without HTTP.
	bank = QuestionBank.new()
	var web_key: String = photos[0].image
	var browser: Array = []
	var on_web := func(tex): browser.append(tex)
	bank._pending[web_key] = [on_web]
	QuestionBank._web_ready(true, weakref(bank), web_key)
	_check(browser.is_empty() and bank._web_data.size() == 1, "Web response waits for a frame")
	bank.poll_images()
	_check(browser.size() == 1 and browser[0] != null and bank._web_data.is_empty() and bank._task < 0, "Single-threaded WebP decode")
	bank._pending["missing"] = [on_web]
	QuestionBank._web_ready(false, weakref(bank), "missing")
	bank.poll_images()
	_check(browser.size() == 2 and browser[1] == null, "Failed web response")
	var owner: WeakRef = weakref(bank)
	bank.shutdown_images()
	bank = null
	QuestionBank._web_ready(true, owner, web_key)
	_check(owner.get_ref() == null and browser.size() == 2, "Late web callback after shutdown")

	bank = QuestionBank.new()
	root.get_node("SaveData").ensure_loaded()
	var hud = load("res://scripts/drive/drive_hud_ui.gd").new()
	root.add_child(hud)
	hud.set_question_bank(bank)
	hud.show_playing()
	hud.show_question(photos[0])
	bank.poll_images()
	_check(bank._task >= 0, "Start a real native worker")
	# The previous image may complete after another request, even for the same ID.
	var changed := photos[1].duplicate()
	changed.id = photos[0].id
	hud.show_question(changed)
	_check(hud.q_image_rect.texture == null and hud.q_text_label.text == changed.question, "Show the new text immediately")
	var stale := false
	var deadline := Time.get_ticks_msec() + 5000
	while not bank._pending.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
		var shown: Texture2D = hud.q_image_rect.texture
		if shown != null and shown != bank._image_cache.get(changed.image):
			stale = true
	_check(not stale and hud.q_image_rect.texture != null and hud.q_image_rect.texture == bank._image_cache.get(changed.image), "Late completion replaced the new picture")

	hud.show_question(photos[2])
	hud.hide_question()
	await _drain(bank)
	_check(hud.q_image_rect.texture == null, "Hidden question received a texture")
	var errors: Array[Dictionary] = [{"question": photos[2], "chosen_idx": -1}]
	hud.show_gameover(0, false, 0, 0, 0, 1, errors)
	hud.open_mistakes()
	_check(hud.mistakes_list.get_child_count() == 1, "Review opens")
	hud.show_playing()
	_check(hud.mistakes_list.get_child_count() == 0, "Review released on retry")
	hud.show_question(photos[3])
	bank.poll_images()
	hud.free()
	_check(bank._task == -1 and bank._pending.is_empty() and bank._image_cache.is_empty(), "Exit joins the decode and clears callbacks")
	await process_frame
	print("Drive images: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)
