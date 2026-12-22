## Smoke check for integrated "Драйв" mode (res://drive.tscn).
## Verifies autoloads, QuestionBank, PackFiles WebP decoding, start_run,
## frame ticking, gameover summary, and safe-area / exit wiring.
extends SceneTree

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		push_error("FAIL: " + msg)
	else:
		print("OK: " + msg)


func _initialize() -> void:
	var scene: PackedScene = load("res://drive.tscn")
	_check(scene != null, "drive.tscn loads")
	if scene == null:
		_finish()
		return
	var drive := scene.instantiate()
	root.add_child(drive)
	await process_frame
	await process_frame

	_check(drive.question_bank != null, "question_bank initialized")
	_check(drive.question_bank.size() >= 100, "question_bank has >= 100 questions (got %d)" % drive.question_bank.size())

	var loaded_img := false
	for q in drive.question_bank.questions:
		var h: Variant = q.get("image")
		if h != null and not String(h).is_empty():
			var tex: Texture2D = drive.question_bank.get_image(h)
			if tex != null and tex.get_width() > 0:
				loaded_img = true
				print("OK: PackFiles decoded question image %s (%dx%d)" % [String(h), tex.get_width(), tex.get_height()])
				break
	_check(loaded_img, "at least one question WebP image decoded via PackFiles")

	_check(drive.hud != null, "HUD initialized")
	_check(drive.hud.btn_title_close != null, "title close button present")

	drive.hud.apply_insets(44.0, 34.0)
	_check(is_equal_approx(drive.hud._safe_top, 44.0), "safe top inset applied")
	_check(is_equal_approx(drive.hud._safe_bottom, 34.0), "safe bottom inset applied")

	drive.start_run()
	_check(drive.state == 1, "start_run enters PLAYING state")
	for _i in 10:
		await process_frame

	var q_sample: Dictionary = drive.question_bank.next_question()
	_check(not q_sample.is_empty(), "next_question returns a question")
	drive._on_capsule_collected(q_sample, 8.0, 50.0)
	drive._on_question_resolved(true, int(q_sample.get("correct_index", 0)), q_sample)
	_check(drive.correct_count == 1, "correct answer increments correct_count")

	drive._complete_run_gameover(0, "Test")
	var summary: Dictionary = drive._build_summary()
	_check(summary.get("game", "") == "drive", "summary game == drive")
	var runs: Array = summary.get("runs", [])
	_check(runs.size() == 1, "summary contains 1 completed run")
	if runs.size() == 1:
		_check(int(runs[0].get("solved", 0)) == 1, "run solved == 1")
		_check(int(runs[0].get("score", 0)) > 0, "run score > 0")

	drive.go_to_title()
	_check(drive.state == 0, "go_to_title returns to TITLE")

	drive.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	if failures.is_empty():
		print("DRIVE CHECK PASSED")
		quit(0)
	else:
		print("DRIVE CHECK FAILED (%d)" % failures.size())
		quit(1)
