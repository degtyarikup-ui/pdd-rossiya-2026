## Complete regression check for integrated "Драйв" mode (res://drive.tscn).
## Ports all 21 suites from PDD Rossia Road/tests/run_tests.gd plus asset,
## PackFiles WebP (including verified_ab_*), voice/mute, safe-area inset,
## and full drive.tscn lifecycle checks.
## Run: godot --headless --path game_godot --script res://tests/drive_check.gd
extends SceneTree

var failures: Array[String] = []
var checks := 0
var _host: Node
var _save_data: Node
var _sound_fx: Node
var _HudUI: GDScript
var _TrafficAndGates: GDScript
var _PlayerController: GDScript
var _RoadWorld: GDScript
var _DebugPanel: GDScript


func add_child(node: Node) -> void:
	_host.add_child(node)


func assert_true(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)
		printerr("[FAIL] ", msg)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("=== PDD Rossia Drive Full Tests ===")
	_host = Node.new()
	_host.name = "DriveTestHost"
	root.add_child(_host)
	_save_data = root.get_node("SaveData")
	_sound_fx = root.get_node("SoundFX")
	_HudUI = load("res://scripts/drive/drive_hud_ui.gd")
	_TrafficAndGates = load("res://scripts/drive/drive_traffic_and_gates.gd")
	_PlayerController = load("res://scripts/drive/drive_player_controller.gd")
	_RoadWorld = load("res://scripts/drive/drive_road_world.gd")
	_DebugPanel = load("res://scripts/drive/drive_debug_panel.gd")
	_save_data.ensure_loaded()

	_test_question_bank()
	_test_game_profiles()
	_test_config_and_lanes()
	_test_gate_logic()
	_test_models()
	_test_player_logic()
	_test_stop_lamps()
	_test_traffic_avoids_obstacles()
	_test_traffic_ai_calmness()
	_test_remaster_contracts()
	_test_v2_features()
	_test_v4_features()
	_test_debug_mode()
	_test_save_data()
	_test_v5_progression_and_variety()
	_test_v7_garage_and_vice_variety()
	_test_v8_flow_pickups_puddles_chase_branches()
	_test_road_pickups()
	_test_buff_fields()
	_test_v9_tunnel_and_vice_heli()
	_test_v10_roadworks_heli_beam_and_cancel()
	_test_v11_palms_bridge_detour_seasons()
	_test_v12_pdd_rhythm_night_summer()
	_test_v13_ramps_tunnel_pdd_signs_debug()
	_test_v14_nitro_and_gantry_deconflict()
	_test_v15_polish_all_7()
	_test_drive_assets_complete()
	await _test_drive_hud()
	await _test_integrated_drive_scene()

	_host.queue_free()
	await process_frame

	print("Checks run: %d | Failures: %d" % [checks, failures.size()])
	if not failures.is_empty():
		print("DRIVE CHECK FAILED (%d)" % failures.size())
		quit(1)
	else:
		print("DRIVE CHECK PASSED")
		quit(0)


func _test_drive_assets_complete() -> void:
	var drive_shaders := [
		"car_finish.gdshader",
		"drive_scenery.gdshader",
		"drive_sky.gdshader",
		"exhaust.gdshader",
		"exhaust_spill.gdshader",
		"glitch_overlay.gdshader",
		"hologram_beam.gdshader",
		"magnet_field.gdshader",
		"precipitation.gdshader",
		"puddle.gdshader",
		"searchlight.gdshader",
		"searchlight_pool.gdshader",
		"shield_dome.gdshader",
		"smoke_puff.gdshader",
		"spark_streak.gdshader",
		"stop_glow.gdshader",
		"street_light.gdshader",
		"studio_backdrop.gdshader",
		"studio_plinth.gdshader",
		"vehicle_spill.gdshader",
		"vice_ocean.gdshader",
	]
	for s in drive_shaders:
		var sh := load("res://shaders/drive/" + s) as Shader
		assert_true(sh != null, "Drive shader failed to load: " + s)

	var shared_shaders := [
		"baked.gdshader",
		"contact.gdshader",
		"npc_vehicle.gdshader",
		"rain.gdshader",
	]
	for s in shared_shaders:
		var sh := load("res://shaders/" + s) as Shader
		assert_true(sh != null, "Shared shader failed to load: " + s)

	var detail_textures := [
		"asphalt", "ballast", "bark", "brick", "deck", "dirt", "door",
		"grass", "gravel", "leaves", "metal", "panel", "pavement",
		"plaster", "roofFlat", "roofTile", "sleeper", "window", "wood",
	]
	for k in detail_textures:
		var tex := load("res://textures/detail/%s.png" % k) as Texture2D
		assert_true(tex != null and tex.get_width() > 0, "Detail texture failed to load: " + k)
	var clouds := load("res://textures/clouds.png") as Texture2D
	assert_true(clouds != null and clouds.get_width() > 0, "clouds.png failed to load")

	for sfx in ["streak.wav", "swipe.wav", "message.wav"]:
		var stream := load("res://drive_sfx/" + sfx) as AudioStream
		assert_true(stream != null, "Drive SFX failed to load: " + sfx)

	for icon_name in ["hud_location.svg", "hud_star.svg", "hud_warning.svg", "hud_wheel.svg"]:
		var ic := load("res://icons/" + icon_name) as Texture2D
		assert_true(ic != null and ic.get_width() > 0, "HUD icon failed to load: " + icon_name)

	# Verify both a standard 32-hex question image and a verified_ab_* image decode via PackFiles.
	var qb := QuestionBank.new()
	var hex_ok := false
	var verified_ok := false
	for q: Dictionary in qb.questions:
		var h = q.get("image")
		if h == null or String(h).is_empty():
			continue
		var hs := String(h)
		if not verified_ok and hs.begins_with("verified_ab_"):
			var vt := qb.get_image(hs)
			verified_ok = vt != null and vt.get_width() > 0
		elif not hex_ok and hs.length() == 32:
			var ht := qb.get_image(hs)
			hex_ok = ht != null and ht.get_width() > 0
		if hex_ok and verified_ok:
			break
	assert_true(hex_ok, "Standard 32-hex question WebP failed to decode via PackFiles")
	assert_true(verified_ok, "verified_ab_* question WebP failed to decode via PackFiles")

	# Verify sound settings and keep development controls off the start screen.
	var prev_sound: bool = _save_data.sound_enabled
	_sound_fx._host_muted = true
	_save_data.sound_enabled = true
	assert_true(not _sound_fx.is_sound_active(), "Host mute should make is_sound_active() false")
	_sound_fx.set_sound_enabled(true)
	assert_true(_sound_fx.is_sound_active(), "Explicitly enabling sound inside Drive must clear host mute")
	_save_data.sound_enabled = prev_sound
	_sound_fx._host_muted = false

	var hud = _HudUI.new()
	add_child(hud)
	hud.apply_insets(44.0, 34.0)
	assert_true(hud._title_top_m.get_theme_constant("margin_top") >= 44, "Title actions must respect top inset")
	hud.set_debug_mode_active(true)
	assert_true(not hud.btn_title_debug.is_visible_in_tree(), "Debug must not take space in the lobby")
	hud.open_settings()
	for label in hud._sheet_content.find_children("*", "Label", true, false):
		assert_true(label.text != Ui.t("driveGestures") and label.text != Ui.t("driveChangeLane"), "Settings omit the steering guide")
	assert_true(hud.btn_title_debug.is_visible_in_tree(), "Debug remains accessible from settings when enabled")
	hud.free()


func _test_drive_hud() -> void:
	var hud = _HudUI.new()
	add_child(hud)
	hud.apply_insets(48, 34)
	hud.show_playing()
	hud.update_stats(1, 0, false, 0, 3, 3, 1, 101)
	for i in 5: await process_frame
	var star: Control = hud.lbl_stars_run.get_parent().get_child(0)
	var initial_x := star.global_position.x
	var brake: Rect2 = hud.btn_brake.get_global_rect()
	assert_true(hud.btn_pause.is_visible_in_tree() and hud.btn_pause.modulate.a == 1.0, "Pause is always visible")
	assert_true(hud.btn_brake.visible and hud.btn_turbo.visible and hud.btn_brake.text.is_empty() and hud.btn_turbo.text.is_empty(), "Both pedal pads are visible without text")
	assert_true(hud._speed_value.text == "101" and hud._speed_value.get_parent() is HBoxContainer, "Speed is a bare number")
	assert_true(brake.size == Vector2(90, 90) and hud.btn_turbo.size == brake.size, "Both pedals have larger square touch targets")
	assert_true(brake.end.y <= root.get_visible_rect().end.y - 34, "Pedals are above the gesture area")
	hud.update_turbo(0.5, false)
	assert_true(hud.btn_turbo.disabled and is_equal_approx(hud.btn_turbo.charge, 0.5), "Turbo charge is visible before activation")
	hud.update_turbo(1.0, false)
	assert_true(not hud.btn_turbo.disabled and is_equal_approx(hud.btn_turbo.charge, 1.0), "Full charge enables turbo")
	hud.update_turbo(0.0, true)
	assert_true(hud.btn_turbo.disabled and is_equal_approx(hud.btn_turbo.charge, 1.0), "Active turbo stays blue and cannot be reused")
	assert_true(hud.btn_turbo.active and hud.btn_turbo.is_processing(), "A turbo swipe animates the accelerator")
	hud.btn_brake.button_down.emit()
	hud.btn_brake.button_up.emit()
	hud.btn_brake._process(0.11)
	assert_true(is_equal_approx(hud.btn_brake.travel, 1.0), "A quick tap finishes the downstroke")
	hud.btn_brake._process(0.17)
	assert_true(hud.btn_brake.travel < 0 and hud.btn_brake.get_global_rect() == brake, "The pedal springs back without moving the touch target")
	hud.btn_brake._process(0.2)
	assert_true(is_zero_approx(hud.btn_brake.travel) and not hud.btn_brake.is_processing(), "Idle pedals do not animate")
	hud.btn_brake.button_down.emit()
	hud.btn_brake._process(0.6)
	assert_true(hud.btn_brake.travel == 1.0, "Holding the pedal holds the stop")
	hud.btn_brake.button_up.emit()
	hud.btn_brake._process(0.4)
	hud.update_stats(987654, 3, true, 1234, 2, 4, 2, 120)
	hud.begin_effect("shield", 18.0)
	hud.update_effect("shield", 9.0)
	hud.update_effect("magnet", 8.0)
	hud.show_bonus(_HudUI.RideIcon.NEAR, 160, Ui.t("driveNear"))
	for i in 5: await process_frame
	assert_true(is_equal_approx(initial_x, star.global_position.x), "Score and heart widths must not displace the star")
	assert_true(hud._effects.shield.visible and hud._effects.magnet.visible and is_equal_approx(hud._effects.shield.fraction, 0.5), "Simultaneous rings respect upgrades")
	assert_true(hud.buff_bar.get_global_rect().end.y < brake.position.y and hud.btn_brake.get_global_rect() == brake, "Effects must sit above a stationary brake")
	assert_true(hud._bonus.get_global_rect().end.y < hud.btn_turbo.global_position.y and hud._bonus.get_global_rect().end.x <= hud.btn_turbo.get_global_rect().end.x, "Bonus stays inside the right edge above turbo")
	var regions := []
	for id in _HudUI.EFFECTS:
		var picture: TextureRect = hud._effects[id].get_child(0)
		assert_true(picture.texture is AtlasTexture and not regions.has(picture.texture.region), "Distinct effect art for " + id)
		if picture.is_visible_in_tree():
			var ring: Control = hud._effects[id]
			assert_true(picture.size.x >= 34 and picture.get_global_rect().get_center().is_equal_approx(ring.get_global_rect().get_center()), "The icon stays centered in the countdown ring")
		regions.append(picture.texture.region)
	for kind in [_HudUI.RideIcon.NEAR, _HudUI.RideIcon.JUMP, _HudUI.RideIcon.RAM, _HudUI.RideIcon.STUNT]:
		hud.show_bonus(kind, 150, "")
		assert_true(hud._bonus_icon.visible and not hud._bonus_heart.visible and not regions.has(hud._bonus_icon.texture.region), "Distinct art for driving bonus")
		regions.append(hud._bonus_icon.texture.region)
	hud.show_bonus(_HudUI.RideIcon.HEART, 1, "")
	assert_true(hud._bonus_heart.visible and not hud._bonus_icon.visible, "Health bonus matches the life counter")
	hud.update_effect("shield", 0)
	hud.update_effect("magnet", 0)
	for i in 4: await process_frame
	assert_true(not hud.buff_bar.visible and hud.btn_brake.get_global_rect() == brake, "No empty slots or moving pedals after expiry")
	hud.update_vice_banner(true, 0.0, 0.0, "chase", 2.5)
	hud.spawn_popup(Ui.t("driveSlowed"), GameConfig.RED)
	for i in 5: await process_frame
	var notice: Control = hud._active_popups[0].node
	var message: Label = notice.get_child(0).get_child(1)
	assert_true(message.get_line_count() == 1 and notice.size.y <= 44, "Roadblock warning stays on one line under the chase banner")
	assert_true(absf(notice.get_global_rect().get_center().x - root.get_visible_rect().get_center().x) <= 1.0, "Roadblock warning is centered")
	hud.spawn_popup(Ui.t("driveSlowed").repeat(3), GameConfig.GREEN, 13, 120)
	for i in 5: await process_frame
	notice = hud._active_popups[0].node
	message = notice.get_child(0).get_child(1)
	assert_true(message.get_line_count() > 1 and notice.size.y < 110, "Long notices wrap with room for the reward")
	assert_true(notice.get_global_rect().end.x <= root.get_visible_rect().end.x - 16 and notice.global_position.x >= 16, "Notices stay inside both HUD margins")
	hud.free()


func _test_integrated_drive_scene() -> void:
	var scene: PackedScene = load("res://drive.tscn")
	assert_true(scene != null, "drive.tscn loads")
	if scene == null:
		return
	var drive := scene.instantiate()
	add_child(drive)
	await process_frame
	await process_frame

	assert_true(drive.question_bank != null, "question_bank initialized")
	assert_true(drive.hud != null and drive.hud.btn_title_close != null, "HUD and close button initialized")

	drive.hud.apply_insets(44.0, 34.0)
	assert_true(is_equal_approx(drive.hud._safe_top, 44.0), "safe top inset applied")
	assert_true(is_equal_approx(drive.hud._safe_bottom, 34.0), "safe bottom inset applied")

	var hud = drive.hud
	var old_best: int = _save_data.best_score
	drive._parse_cli_args(["--best-score=%d" % (old_best + 1240)])
	drive._parse_cli_args(["--best-score=0"])
	assert_true(_save_data.best_score == old_best + 1240, "host record restores and a lower value cannot replace it")
	_save_data.best_score = old_best
	var original_mode: String = _save_data.selected_mode
	var unlocked: bool = _save_data.vice_city_unlocked
	_save_data.vice_city_unlocked = false
	_save_data.selected_mode = "classic"
	hud.show_title()
	for i in 3: await process_frame
	assert_true(hud.btn_title_close.global_position.y >= 44.0, "Top buttons must clear the status bar")
	assert_true(hud.btn_title_play.get_global_rect().end.y <= root.get_visible_rect().size.y - 34.0, "Start must clear the home indicator")
	hud.btn_mode.pressed.emit()
	for i in 4: await process_frame
	assert_true(hud.menu_overlay.visible and hud._modes.visible, "The selected mode opens the list of modes")
	assert_true(hud._sheet.get_global_rect().position.y >= 44.0, "The mode sheet must clear the status bar")
	assert_true(hud._modes.get_child_count() == 2, "Mode sheet must show only Free Drive and Exam (no Vice City)")
	hud._modes.get_child(1).pressed.emit()
	assert_true(_save_data.selected_mode == "exam" and not hud.menu_overlay.visible, "Selection dismisses the mode sheet")
	hud.btn_settings.pressed.emit()
	drive._back()
	assert_true(drive.state == 0 and not hud.menu_overlay.visible, "Back closes settings without leaving the game")
	hud.btn_title_missions.pressed.emit()
	assert_true(hud.missions_list.visible and hud.missions_list.get_child_count() >= 5, "Show rank and all three missions")
	drive._back()
	hud.btn_title_play.pressed.emit()
	assert_true(drive.exam_mode, "The start button uses the selected mode")
	hud.btn_pause.pressed.emit()
	assert_true(drive.state == 2 and hud.pause_overlay.is_visible_in_tree(), "Pause opens the controls")
	drive._back()
	assert_true(drive.state == 1 and not hud.menu_overlay.visible, "Back resumes a paused run")
	drive.go_to_title()
	_save_data.vice_city_unlocked = true
	_save_data.set_selected_mode("vice")
	assert_true(_save_data.selected_mode != "vice", "Vice City must not be selectable as a main menu mode")
	_save_data.selected_mode = "classic"
	hud.restart_requested.emit()
	assert_true(not drive.vice_sprint_mode and drive.state == 1, "Retry starts classic run without vice sprint")
	_sound_fx.road.flat_tire = true
	drive.traffic._spawn_portal(drive.player.lane, drive.player.position.z + 1.5)
	drive.traffic.tick(0.016, drive.player, drive.question_bank)
	assert_true(drive.traffic.vice_city_mode and drive.player.vice_city_boost, "Crossing the portal enters Vice City")
	assert_true(not _sound_fx.road.flat_tire and _sound_fx.get_active_bgm_biome() == "vice_city",
			"Portal drops the flat tire sound and starts the Vice City track")
	drive.go_to_title()
	_save_data.vice_city_unlocked = unlocked
	_save_data.selected_mode = original_mode

	drive.start_run()
	assert_true(drive.state == 1, "start_run enters PLAYING state")
	for _i in 6:
		await process_frame

	drive._update_camera(1.0)
	var normal_angle: float = drive.camera.rotation.x
	var q_sample: Dictionary = drive.question_bank.next_question()
	drive._on_capsule_collected(q_sample, 8.0, 50.0)
	hud.update_question_lane(0)
	assert_true(hud._answer_icons[0].modulate.a == 1.0, "The selected answer has a car marker")
	hud.update_question_lane(1)
	assert_true(hud._answer_icons[0].modulate.a == 0.0 and hud._answer_icons[1].modulate.a == 1.0, "Only the new answer is selected")
	hud.update_question_lane(-1)
	assert_true(hud._answer_icons[1].modulate.a == 0.0, "A closed lane must not select an answer")
	for i in 5: await process_frame
	# Measure the sheet itself, independent of its entrance animation.
	var bottom_gap: float = hud._answer_sheet.get_global_rect().end.y - hud.q_answers_box.get_global_rect().end.y
	assert_true(is_equal_approx(bottom_gap, 10.0), "The question ends directly after the last answer, without a lane footer")
	drive._update_camera(1.0)
	var lift: float = drive._question_lift
	assert_true(lift > 0.0, "The camera tilts up for a question")
	for distance in [16.0, 75.0, 165.0]:
		var gate_number := Vector3(0.0, 3.65, drive.player.position.z + distance)
		var gate_pos: Vector2 = drive.camera.unproject_position(gate_number)
		assert_true(gate_pos.y > hud.question_panel.get_global_rect().end.y, "Gate numbers must be below the answer card at %d m" % distance)
	drive._on_question_resolved(true, int(q_sample.get("correct_index", 0)), q_sample)
	drive._update_camera(1.0 / 60.0)
	assert_true(drive._question_lift < lift and (drive._reduce_motion or drive._question_lift > 0.0), "The camera eases back when feedback appears")
	drive._update_camera(1.0)
	assert_true(is_zero_approx(drive._question_lift) and absf(drive.camera.rotation.x - normal_angle) < 0.01, "The original camera angle is restored")
	assert_true(drive.correct_count == 1, "correct answer increments correct_count")

	assert_true(hud._question_stars > 0, "Stars belong in answer feedback")
	hud.show_mission_reward(45)
	assert_true(hud._mission_stars >= 45 and hud._active_popups.is_empty(), "Rewards cannot obscure the answer")
	hud.show_event_banner("60", GameConfig.RED, Ui.t("driveSlow"))
	assert_true(hud.event_banner.visible, "Speed limit must be visible even during answer feedback")
	drive.state = 3
	drive._complete_run_gameover(0, "Test")
	hud._results.share_pressed.emit()
	assert_true(hud._results._count_progress == 1.0, "Share the final values even before the score animation ends")
	hud._results.garage_button.pressed.emit()
	assert_true(drive.in_garage and not hud.gameover_overlay.visible, "Garage replaces the result screen")
	drive._back()
	assert_true(not drive.in_garage and hud.gameover_overlay.visible and not hud.title_root.visible, "Return from the garage to the result")
	var summary: Dictionary = drive._build_summary()
	assert_true(summary.get("game", "") == "drive", "summary game == drive")
	var runs: Array = summary.get("runs", [])
	assert_true(runs.size() == 1 and int(runs[0].get("solved", 0)) == 1 and int(runs[0].get("score", 0)) > 0, "summary run recorded")

	assert_true(runs.front().id == drive._session_id + "-1" and runs.front().finished, "first run uses the verified session format")
	drive.go_to_title()
	assert_true(drive.state == 0, "go_to_title returns to TITLE")
	drive.start_run()
	drive.player._active_touch_id = 1
	drive.player._swiping = true
	drive.player.brake_held = true
	var distance: float = drive.player.distance_m
	var fx_time: float = hud._fx_clock
	drive._hitstop = 0.3
	drive.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	drive.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	drive.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	drive._process(2.2)
	hud.brake_button_pressed.emit()
	await process_frame
	assert_true(drive.player.brake_time == 0.0 and drive._hitstop == 0.3 and hud._fx_clock == fx_time,
		"interrupted games ignore pedal presses and freeze all effect clocks")
	drive._hitstop = 0.0
	assert_true(drive.state == 2 and not _sound_fx.can_process() and drive.player.distance_m == distance,
		"system interruption stops motion and audio until the player continues")
	assert_true(not drive.player.brake_held and not drive.player._swiping and drive.player._active_touch_id == -1,
		"system interruption clears all held driving controls")
	drive._back()
	assert_true(drive.state == 1 and _sound_fx.can_process(), "resume restores motion and sound")
	drive._on_capsule_collected(q_sample, 8.0, 50.0)
	drive._on_question_resolved(true, q_sample.correct_index, q_sample)
	var score: int = int(drive.score)
	hud.btn_pause.pressed.emit()
	hud.pause_overlay.get_child(2).pressed.emit()
	drive.start_run()
	runs = drive._build_summary().runs
	assert_true(runs.size() == 2 and runs.back().id == drive._session_id + "-2" and not runs.back().finished
		and runs.back().score == score and score > 0 and runs.back().solved == 1,
		"pause to menu to new game preserves the second score once without a completion bonus")
	drive.go_to_title()
	drive.queue_free()
	await process_frame


func _test_game_profiles() -> void:
	var sd = load("res://scripts/drive/drive_save_data.gd").new()
	var token := str(Time.get_ticks_usec()).sha256_text()
	sd._legacy_path = "user://test_garage_%s.json" % token
	sd.ensure_loaded()
	sd.total_coins = 234
	sd.unlocked_cars.append(1)
	sd.best_score = 900
	sd.record_mistake("unowned")
	var a := ["--profile-id=" + token]
	var b := ["--profile-id=" + token.sha256_text()]
	sd.ensure_loaded(a)
	var first: String = sd._save_path
	assert_true(sd.unlocked_cars.has(1) and sd.total_coins == 234 and sd.mistake_ids.is_empty() and sd.best_score == 0,
		"the first profile keeps the old garage without the unowned history")
	sd.record_mistake("a")
	sd.ensure_loaded(b)
	var second: String = sd._save_path
	assert_true(first != second and sd.total_coins == 0 and not sd.unlocked_cars.has(1) and sd.mistake_ids.is_empty(),
		"an account switch on the same autoload starts with an independent garage and answers")
	sd.record_mistake("b")
	sd.ensure_loaded(a)
	assert_true(sd.mistake_ids.size() == 1 and sd.mistake_ids.front() == "a" and sd.unlocked_cars.has(1),
		"switching back restores only this profile's garage and answers")
	sd.ensure_loaded(["--profile-id=../bad"])
	assert_true(sd._save_path.is_empty() and sd.mistake_ids.is_empty() and not sd.save_data(),
		"a malformed profile cannot read or overwrite a shared save")
	for file in [first, second, sd._legacy_path, sd._legacy_path + ".garage-claim"]:
		DirAccess.remove_absolute(file)
	sd.free()


func _test_question_bank() -> void:
	var original_lang := Ui.lang
	Ui.lang = "ru"
	var qb := QuestionBank.new()
	for lang in ["en", "kk"]:
		Ui.lang = lang
		var localized := QuestionBank.new()
		var same_mapping := localized.size() == qb.size() and qb.size() == 500
		if same_mapping:
			for i in qb.size():
				var a: Dictionary = qb.questions[i]
				var b: Dictionary = localized.questions[i]
				same_mapping = same_mapping and a.id == b.id and a.correct_index == b.correct_index and a.answers.size() == b.answers.size()
		assert_true(same_mapping and qb.questions.front().question != localized.questions.front().question,
			"Drive %s uses localized questions with the same lane mapping" % lang)
	Ui.lang = original_lang
	assert_true(qb.size() >= 400, "QuestionBank should have >= 400 questions, got %d" % qb.size())
	var missing_imgs := 0
	var missing_aud := 0
	for q: Dictionary in qb.questions:
		var answers: Array = q.get("answers", [])
		assert_true(answers.size() >= 2 and answers.size() <= 4, "Question %s answer count %d out of 2..4" % [q.get("id"), answers.size()])
		var ci := int(q.get("correct_index", -1))
		assert_true(ci >= 0 and ci < answers.size(), "Question %s invalid correct_index %d" % [q.get("id"), ci])
		assert_true(bool(answers[ci].get("correct", false)), "Question %s correct_index mismatch" % q.get("id"))
		var img_h = q.get("image")
		if img_h != null and not String(img_h).is_empty():
			var ip := "res://questions/%s.webp" % String(img_h)
			if not PackFiles.exists(ip):
				missing_imgs += 1
		if bool(q.get("has_audio", false)):
			var ap := "res://question_audio/q_%s.mp3" % String(q.get("id"))
			if not PackFiles.exists(ap):
				missing_aud += 1
	assert_true(missing_imgs == 0, "Missing question image files: %d" % missing_imgs)
	assert_true(missing_aud == 0, "Missing question audio files: %d" % missing_aud)
	var sample := qb.next_question()
	assert_true(not sample.is_empty(), "next_question() returned empty dict")


func _test_config_and_lanes() -> void:
	assert_true(GameConfig.LANE_X.size() == 4, "Should have 4 lanes")
	# +X is screen-left, -X is screen-right
	assert_true(GameConfig.lane_x(0) > GameConfig.lane_x(1), "Lane 0 must be left (+X) of Lane 1")
	assert_true(GameConfig.lane_x(1) > GameConfig.lane_x(2), "Lane 1 must be left (+X) of Lane 2")
	assert_true(GameConfig.lane_x(2) > GameConfig.lane_x(3), "Lane 2 must be left (+X) of Lane 3")
	assert_true(GameConfig.CAR_TIERS.size() == 8, "Should have 8 car tiers")


func _test_gate_logic() -> void:
	var l2 = _TrafficAndGates.build_gate_layout(2, 0)
	assert_true(l2 == [0, 0, 1, 1], "2-answer layout mismatch: %s" % str(l2))
	var r2_ok = _TrafficAndGates.evaluate_gate_lane(3, l2, 1)
	assert_true(bool(r2_ok.correct) and int(r2_ok.chosen) == 1, "2-answer lane 3 should match answer 1")

	var l3_a = _TrafficAndGates.build_gate_layout(3, 0)
	assert_true(l3_a == [0, 1, 2, -1], "3-answer layout 0 mismatch")
	var r3_wall = _TrafficAndGates.evaluate_gate_lane(3, l3_a, 2)
	assert_true(not bool(r3_wall.correct) and int(r3_wall.chosen) == -1, "Blocked lane should fail")

	var l3_b = _TrafficAndGates.build_gate_layout(3, 1)
	assert_true(l3_b == [-1, 0, 1, 2], "3-answer layout 1 mismatch")
	var r3_ok = _TrafficAndGates.evaluate_gate_lane(2, l3_b, 1)
	assert_true(bool(r3_ok.correct), "3-answer layout 1 lane 2 should match answer 1")

	var l4 = _TrafficAndGates.build_gate_layout(4, 0)
	assert_true(l4 == [0, 1, 2, 3], "4-answer layout mismatch")


func _test_models() -> void:
	for cid: String in GameConfig.CAR_TIERS:
		var c := ModelFactory.build_player_car(cid, Color("#0574F8"), false)
		var meshes := c.find_children("*", "MeshInstance3D", true, false)
		assert_true(meshes.size() >= 2, "Player car %s should have mesh + contact shadow" % cid)
		c.free()
	for tk: String in _TrafficAndGates.TRAFFIC_POOL_KINDS:
		var t := ModelFactory.build_traffic_vehicle(tk, Color("#ED4621"))
		var meshes := t.find_children("*", "MeshInstance3D", true, false)
		assert_true(meshes.size() >= 2, "Traffic vehicle %s should have mesh + contact shadow" % tk)
		t.free()
	var cone := ModelFactory.build_parking_prop("cone")
	assert_true(cone.find_children("*", "MeshInstance3D", true, false).size() >= 1, "Cone prop should have mesh")
	cone.free()
	var barr := ModelFactory.build_parking_prop("roadworks_barrier")
	assert_true(barr.find_children("*", "MeshInstance3D", true, false).size() >= 1, "Barrier prop should have mesh")
	barr.free()
	var mascot := ModelFactory.build_cone_mascot()
	assert_true(mascot.find_children("*", "MeshInstance3D", true, false).size() >= 1, "Mascot should have mesh")
	mascot.free()


func _test_player_logic() -> void:
	var p = _PlayerController.new()
	add_child(p)
	p.debug_start_tier = 0
	p.reset_run()
	assert_true(p.car_tier == 0, "Should start at tier 0 (mini)")
	assert_true(p.evolve_up(), "Should evolve from tier 0 to 1")
	assert_true(p.car_tier == 1, "Should now be tier 1 (hatch)")
	for i in 10:
		p.evolve_up()
	assert_true(p.car_tier == 7, "Car tier should clamp at 7 (cyber)")
	assert_true(p.devolve_down() and p.car_tier == 6, "Should devolve from 7 to 6")

	p.grant_buff("shield")
	assert_true(p.has_shield(), "Shield should be active")
	var out_sh = p.take_collision_hit()
	assert_true(out_sh == "shield" and not p.has_shield() and p.hp == 3, "Shield should absorb hit cleanly")

	p.invuln_time = 0.0
	p.grant_buff("nitro_ram")
	assert_true(p.is_ramming(), "Nitro ram should be active")
	assert_true(p.take_collision_hit() == "smash", "Nitro ram should smash traffic")

	p.nitro_time = 0.0
	p.invuln_time = 0.0
	var out_dmg = p.take_collision_hit()
	assert_true(out_dmg == "damage" and p.hp == 2, "Unprotected hit should reduce HP to 2")
	assert_true(p.heal_one() and p.hp == 3, "Heal should restore HP to 3")

	p.lane = 1
	p.apply_debuff("glitch_invert")
	p.change_lane(1, true)
	assert_true(p.lane == 0, "Inverted steering right should move left (1 -> 0)")

	p.apply_debuff("flat_tire")
	assert_true(p.flat_tire_time > 5.0, "Flat tire debuff should run for >= 5s")
	p.apply_debuff("heavy_fog")
	assert_true(p.fog_debuff_time > 5.0, "Heavy fog debuff should run for >= 5s")
	p.apply_debuff("traffic_surge")
	assert_true(p.traffic_surge_time >= 5.0, "Traffic surge debuff should run for >= 5s")

	p.free()


func _test_stop_lamps() -> void:
	var p = _PlayerController.new()
	add_child(p)
	p.debug_start_tier = 0
	p.reset_run()
	assert_true(not p.body_pivot.has_node("PlayerBrakeLights"), "No solid brake bar across the boot")
	p.trigger_brake(1.0)
	p.tick(0.016)
	for tier in GameConfig.CAR_TIERS.size():
		if tier > 0:
			p.set_tier(tier, false)
		var id := GameConfig.get_car_id(tier)
		var sides := {}
		for glow: MeshInstance3D in p._stop_glows:
			var lens := glow.get_parent() as MeshInstance3D
			assert_true(glow.is_visible_in_tree() and lens.name.begins_with("brake_") and p.car_model.is_ancestor_of(lens), id + " lights the current car's brake lenses")
			var pos: Vector3 = p.car_model.to_local(glow.global_position)
			sides[signf(pos.x)] = true
			if id != "cyber":
				var mat := lens.get_active_material(0) as StandardMaterial3D
				assert_true(mat != null and mat.emission_enabled, id + " stop lens emits light")
		assert_true(p._stop_glows.size() == 2 and sides.has(-1.0) and sides.has(1.0), id + " has two separate stop lights")
	p.brake_time = 0.0
	p.tick(0.016)
	assert_true(not p._stop_glows[0].visible and not p._stop_glows[1].visible, "Both lamps go out when braking ends")
	p.brake_held = true
	p.tick(0.016)
	assert_true(p._stop_glows[0].visible and p._stop_glows[1].visible, "Holding the brake also lights the lamps")
	p.reset_run()
	assert_true(not p._stop_glows[0].visible and not p._stop_material.emission_enabled, "Restart clears braking and restores dim tail lamps")
	p.free()


func _test_traffic_avoids_obstacles() -> void:
	var tg = _TrafficAndGates.new()
	add_child(tg)
	var dummy_player = _PlayerController.new()
	add_child(dummy_player)
	dummy_player.reset_run()
	dummy_player.position = Vector3(GameConfig.lane_x(0), 0.0, -40.0)
	dummy_player.invuln_time = 999.0

	# Box a traffic car in lane 2 with a roadwork barrier directly ahead, and cars blocking lanes 1 & 3
	tg._spawn_roadwork(2, 60.0)
	tg._spawn_traffic_car(2, 22.0, "sedan")
	tg._spawn_traffic_car(1, 24.0, "truck")
	tg._spawn_traffic_car(3, 24.0, "truck")

	var clipped := false
	for frame in 180:
		for v: Dictionary in tg.vehicles:
			tg._update_traffic_ai(v, 1.0 / 60.0, dummy_player.position.z)
		for v: Dictionary in tg.vehicles:
			var vn: Node3D = v.node
			for o: Dictionary in tg.obstacles:
				if absf(vn.position.x - GameConfig.lane_x(int(o.lane))) < 1.5:
					var front_z := vn.position.z + float(v.dims.y)
					if front_z > float(o.z) - 0.5 and vn.position.z - float(v.dims.y) < float(o.z) + 0.5:
						clipped = true
	assert_true(not clipped, "Traffic must NEVER clip through roadwork barriers (brake or dodge)")

	tg.free()
	dummy_player.free()


func _test_traffic_ai_calmness() -> void:
	# 1. Player proximity lock: car 25m ahead (< 48m) MUST NOT start a lane change
	var tg = _TrafficAndGates.new()
	add_child(tg)
	tg._spawn_roadwork(2, 60.0)
	tg._spawn_traffic_car(2, 25.0, "sedan")
	var car: Dictionary = tg.vehicles[0]
	var orig_lane := int(car.lane)
	for frame in 60:
		tg._update_traffic_ai(car, 1.0 / 60.0, 0.0)
	assert_true(int(car.lane) == orig_lane and not bool(car.get("wants_shift", false)), "Traffic <48m ahead of player must NOT change lanes")
	tg.free()

	# 2. Single-shift limit: car 100m ahead (> 48m) facing roadwork with free adjacent lane changes ONCE and avoids barrier
	var tg2 = _TrafficAndGates.new()
	add_child(tg2)
	tg2._spawn_roadwork(2, 138.0)
	tg2._spawn_traffic_car(2, 100.0, "sedan")
	var car2: Dictionary = tg2.vehicles[0]
	var clipped := false
	for frame in 120:
		tg2._update_traffic_ai(car2, 1.0 / 60.0, 0.0)
		var vn: Node3D = car2.node
		for o: Dictionary in tg2.obstacles:
			if absf(vn.position.x - GameConfig.lane_x(int(o.lane))) < 1.5:
				var front_z := vn.position.z + float(car2.dims.y)
				if front_z > float(o.z) - 0.5 and vn.position.z - float(car2.dims.y) < float(o.z) + 0.5:
					clipped = true
	assert_true(int(car2.get("shifts_done", 0)) == 1, "Traffic facing roadwork far ahead should change lane exactly once, got %d" % int(car2.get("shifts_done", 0)))
	assert_true(not clipped, "Traffic changing lane far ahead must avoid roadwork barrier")
	tg2.free()


func _test_v2_features() -> void:
	# 1. Per-tier speed progression
	assert_true(GameConfig.CAR_STATS.size() == 8, "Should have 8 car stat entries")
	var s0 := GameConfig.get_car_stats(0)
	var s7 := GameConfig.get_car_stats(7)
	assert_true(float(s7.base_speed) - float(s0.base_speed) >= 15.0, "Cybercar must be >=15 m/s faster than Mini")
	assert_true(float(s7.lane_speed) > float(s0.lane_speed), "Cybercar must steer faster than Mini")

	# 2. Vice City biome config, ocean shader & procedural palm/lifeguard meshes
	assert_true(GameConfig.BIOME_CONFIG.has("vice_city"), "vice_city biome config missing")
	assert_true(not GameConfig.BIOMES.has("vice_city"), "vice_city must be a bonus biome, not in normal rotation")
	assert_true(ResourceLoader.exists("res://shaders/drive/vice_ocean.gdshader"), "vice_ocean.gdshader missing")
	var rw = _RoadWorld.new()
	var pm = rw._create_palm_mesh()
	assert_true(pm != null and pm.get_surface_count() >= 1, "Procedural palm mesh must build cleanly")
	var lgm = rw._create_lifeguard_mesh()
	assert_true(lgm != null and lgm.get_surface_count() >= 1, "Procedural lifeguard tower mesh must build cleanly")
	rw.free()

	# 3. Night traffic lights & portal spawning
	var tg = _TrafficAndGates.new()
	add_child(tg)
	tg._spawn_traffic_car(1, 50.0, "sedan")
	var car_node: Node3D = tg.vehicles[0].node
	assert_true(car_node.has_node("TailLights"), "Traffic car must have permanent TailLights")
	assert_true(car_node.has_node("TailGlow"), "Traffic car must have night TailGlow")
	assert_true(car_node.has_node("HeadLights"), "Traffic car must have HeadLights")
	assert_true(car_node.has_node("HeadPool"), "Traffic car must have night HeadPool")
	var car: Dictionary = tg.vehicles[0]
	var lens: MeshInstance3D = car.stop_lamps.get_child(0)
	tg._set_traffic_lights(car, true, false)
	assert_true(car.stop_lamps.visible and car.tail_glow.visible and lens.material_override == tg._tail_marker, "Night traffic lights the lenses as well as the road")
	tg._set_traffic_lights(car, true, true)
	assert_true(lens.get_active_material(0) == tg._stop_glow and car.body_mat.get_shader_parameter("braking"), "Brake lights brighten over the running lights")
	tg._set_traffic_lights(car, true, false)
	assert_true(lens.material_override == tg._tail_marker, "Releasing the brake restores night markers")
	tg._set_traffic_lights(car, false, false)
	assert_true(not car.stop_lamps.visible and not car.tail_glow.visible, "Daylight clears both tail lights and the road reflection")
	tg._spawn_portal(2, 80.0)
	assert_true(tg.portals.size() == 1, "Vice City portal should spawn")
	tg.free()

	# 4. Nitro ramp stunts
	var p = _PlayerController.new()
	add_child(p)
	p.debug_start_tier = 0
	p.reset_run()
	p.grant_buff("nitro_ram")
	p.trigger_jump()
	assert_true(p.is_doing_stunt(), "Jumping with nitro active must start a ramp stunt")
	p.free()

	# 5. SaveData car ownership, rank gating & Vice City unlock persistence
	var tmp := "user://test_pdd_road_v2.json"
	var sd = load("res://scripts/drive/drive_save_data.gd").new()
	sd.total_coins = 500
	assert_true(not sd.buy_or_select_car(1), "Tier 1 hatch must require Cadet rank")
	sd.total_score = int(GameConfig.DRIVER_RANKS[1].min_score)
	assert_true(sd.buy_or_select_car(1), "Should buy tier 1 hatch once Cadet rank is met")
	assert_true(sd.selected_car_tier == 1 and sd.is_car_unlocked(1), "Tier 1 should be unlocked & selected")
	sd.unlock_vice_city()
	assert_true(sd.save_data(tmp), "SaveData v2 write failed")
	var sd2 = load("res://scripts/drive/drive_save_data.gd").new()
	sd2.load_data(tmp)
	assert_true(sd2.selected_car_tier == 1 and sd2.is_car_unlocked(1) and sd2.vice_city_unlocked, "SaveData v2 reload mismatch")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	sd.free()
	sd2.free()


func _test_v4_features() -> void:
	# 1. The motorcycle's tyre extends behind its single brake lens.
	var tg = _TrafficAndGates.new()
	add_child(tg)
	for kind in ["bus", "truck", "tanker", "motorcycle"]:
		tg._spawn_traffic_car(1, 50.0, kind)
		var vnode: Node3D = tg.vehicles[-1].node
		var tails := vnode.get_node("TailLights")
		var data: Array = vnode.get_node("body").mesh.surface_get_arrays(0)
		var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var lens_z := INF
		for i in tags.size():
			if tags[i].x < 0.5 and is_equal_approx(tags[i].y, 2.0):
				lens_z = minf(lens_z, points[i].z)
		assert_true(tails.get_child_count() == (1 if kind == "motorcycle" else 2), kind + " has the correct stop lamp count")
		for stop: Node3D in tails.get_children():
			assert_true(absf(stop.position.z - lens_z) < 0.025, kind + " stop glow stays attached to the rear lens")
	tg.free()

	# 2. Safe Gate Corridor: predictive natural flow adjusts speed calmly without teleport warp
	var tg2 = _TrafficAndGates.new()
	add_child(tg2)
	var dummy = _PlayerController.new()
	add_child(dummy)
	dummy.reset_run()
	var qb := QuestionBank.new()
	tg2.trigger_question_now(dummy, qb, 180.0)
	var gz := float(tg2.active_gate.z)
	tg2._spawn_traffic_car(1, gz - 35.0, "sedan")
	var start_z := (tg2.vehicles[0].node as Node3D).position.z
	for f in 45:
		tg2.tick(1.0 / 60.0, dummy, qb, 0.0)
	if not tg2.vehicles.is_empty():
		var end_z := (tg2.vehicles[0].node as Node3D).position.z
		assert_true(end_z - start_z > 6.0 and end_z - start_z < 30.0, "Predictive gate flow must move car smoothly without rocket warp, moved %.1fm" % (end_z - start_z))
	tg2.free()
	dummy.free()

	# 3. Longer seasons, rarer Vice City & rich dynamic weather
	assert_true(GameConfig.BIOME_DISTANCE >= 3500.0, "Season distance must be >= 3500m, got %.0f" % GameConfig.BIOME_DISTANCE)
	assert_true(GameConfig.VICE_STREAK_TRIGGER == 5, "Vice City streak trigger must be 5")
	assert_true(GameConfig.WEATHER_CONFIG.size() >= 8, "Should have >= 8 dynamic weather presets")
	var rw = _RoadWorld.new()
	rw.set_weather("summer_rain", true)
	assert_true(rw.current_weather == "summer_rain", "_RoadWorld.set_weather failed")
	rw.free()

	# 4. Balanced arcade speed curve, Turbo charge & redesigned Shield/Magnet VFX
	assert_true(float(GameConfig.get_car_stats(7).base_speed) >= 45.0, "Cybercar base speed should be >= 45 m/s")
	assert_true(float(GameConfig.get_car_stats(7).max_speed) <= 55.0, "Cybercar max speed should be <= 55 m/s for readable questions")
	assert_true(ResourceLoader.exists("res://shaders/drive/shield_dome.gdshader"), "shield_dome.gdshader missing")
	assert_true(ResourceLoader.exists("res://shaders/drive/magnet_field.gdshader"), "magnet_field.gdshader missing")
	var p = _PlayerController.new()
	add_child(p)
	p.debug_start_tier = 0
	p.reset_run()
	assert_true(p.magnet_rig != null, "Redesigned MagnetRig missing on _PlayerController")
	p.add_turbo_charge(1.0)
	assert_true(p.is_turbo_ready() and p.turbo_time == 0.0, "Full turbo charge must wait for manual activation")
	assert_true(p.try_activate_turbo() and p.turbo_time > 0.0, "try_activate_turbo must start Turbo burst")
	p.free()


func _test_debug_mode() -> void:
	# 7 taps on stars pill unlock and open _DebugPanel
	var hud = _HudUI.new()
	add_child(hud)
	assert_true(hud.debug_panel != null and not hud.debug_panel.visible, "_DebugPanel should start hidden")
	for i in 7:
		hud._handle_stars_tap()
	assert_true(hud.debug_panel.visible, "7 taps on stars pill must open _DebugPanel")
	assert_true(hud.btn_title_debug.visible, "Debug button should appear after unlock")
	hud.free()


	# god_mode and debug_start_tier on _PlayerController
	var p = _PlayerController.new()
	add_child(p)
	p.debug_start_tier = 7
	p.reset_run()
	assert_true(p.car_tier == 7, "debug_start_tier=7 must spawn tier 7 (cyber), got %d" % p.car_tier)
	p.god_mode = true
	p.invuln_time = 0.0
	p.take_collision_hit()
	assert_true(p.hp == _PlayerController.MAX_HP, "god_mode must prevent collision HP loss")
	p.take_penalty_damage()
	assert_true(p.hp == _PlayerController.MAX_HP, "god_mode must prevent penalty HP loss")
	p.free()

	# _save_data.add_coins (restore previous value cleanly)
	var prev_coins: int = _save_data.total_coins
	var prev_skins: Array = _save_data.unlocked_skins.duplicate()
	var prev_sel: String = _save_data.selected_skin
	var prev_cars: Array = _save_data.unlocked_cars.duplicate()
	var prev_car_sel: int = _save_data.selected_car_tier
	var prev_vice: bool = _save_data.vice_city_unlocked
	_save_data.add_coins(500)
	assert_true(_save_data.total_coins == prev_coins + 500, "_save_data.add_coins(500) should increment total_coins")
	_save_data.total_coins = prev_coins
	_save_data.unlocked_skins = prev_skins
	_save_data.selected_skin = prev_sel
	_save_data.unlocked_cars = prev_cars
	_save_data.selected_car_tier = prev_car_sel
	_save_data.vice_city_unlocked = prev_vice
	_save_data.save_data()


func _test_remaster_contracts() -> void:
	assert_true(GameConfig.BIOME_DISTANCE >= 1800.0, "Biome distance should be >= 1800m for calm season pacing")
	assert_true(ResourceLoader.exists("res://shaders/drive/smoke_puff.gdshader"), "smoke_puff shader missing")
	assert_true(ResourceLoader.exists("res://shaders/drive/hologram_beam.gdshader"), "hologram_beam shader missing")
	assert_true(ResourceLoader.exists("res://shaders/drive/spark_streak.gdshader"), "spark_streak shader missing")
	assert_true(ResourceLoader.exists("res://fonts/MaterialIcons-Regular.otf"), "MaterialIcons font missing")

	var tg = _TrafficAndGates.new()
	add_child(tg)
	var dummy = _PlayerController.new()
	add_child(dummy)
	dummy.reset_run()

	# Check compact text-free mascot bonus!
	tg._spawn_capsule(1, 50.0)
	assert_true(tg.capsules.size() == 1, "Capsule should spawn")
	var cap_node: Node3D = tg.capsules[0].node
	var labels := cap_node.find_children("*", "Label3D", true, false)
	assert_true(labels.is_empty(), "PDD mascot bonus must have ZERO Label3D text, found %d" % labels.size())
	var max_h := 0.0
	for mi in cap_node.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m != null:
			var aabb := m.get_aabb()
			var top_world := (mi as MeshInstance3D).global_transform * Vector3(0.0, aabb.end.y, 0.0)
			var top_y := cap_node.to_local(top_world).y
			max_h = maxf(max_h, top_y)
	assert_true(max_h < 2.6, "PDD bonus mascot must be compact (<2.6m), got %.2fm" % max_h)

	# Check calm, reduced traffic density (2..6 regular cars ahead in normal mode; +2 buses if bus_lane event spawned)
	tg.traffic_density_mode = "normal"
	tg.reset_run(false)
	tg._spawn_ahead(dummy, 0.0)
	var normal_count = tg.vehicles.size()
	var max_allowed := 8 if not tg.bus_lanes.is_empty() else 6
	assert_true(normal_count >= 2 and normal_count <= max_allowed, "Normal traffic should be comfortable (2..%d cars ahead), got %d" % [max_allowed, normal_count])

	tg.traffic_density_mode = "low"
	tg.reset_run(false)
	tg._spawn_ahead(dummy, 0.0)
	var low_count = tg.vehicles.size()

	tg.traffic_density_mode = "high"
	tg.reset_run(false)
	tg._spawn_ahead(dummy, 0.0)
	var high_count = tg.vehicles.size()
	assert_true(low_count <= high_count, "Low density (%d) should be <= high density (%d)" % [low_count, high_count])

	# Check HUD glitch layer sits strictly BELOW HUD layer
	var hud = _HudUI.new()
	add_child(hud)
	assert_true(hud.glitch_layer != null and hud.glitch_layer.layer < hud.layer, "Glitch layer must be below HUD layer so question card stays sharp")
	hud.free()

	tg.free()
	dummy.free()


func _test_save_data() -> void:
	var tmp := "user://test_pdd_road_save.json"
	var sd = load("res://scripts/drive/drive_save_data.gd").new()
	sd.total_coins = 500
	sd.best_score = 1234
	assert_true(sd.save_data(tmp), "SaveData should write JSON")
	var sd2 = load("res://scripts/drive/drive_save_data.gd").new()
	sd2.load_data(tmp)
	assert_true(sd2.total_coins == 500 and sd2.best_score == 1234, "SaveData should reload persisted values")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	sd.free()
	sd2.free()


func _test_v5_progression_and_variety() -> void:
	# 1. Driver ranks & detailed run breakdown (Score trophies -> Stars currency!)
	assert_true(GameConfig.DRIVER_RANKS.size() == 8, "Should have 8 driver ranks")
	assert_true(GameConfig.get_rank_index(0) == 0, "Score 0 must be Novice")
	assert_true(GameConfig.get_rank_index(4500) == 1, "Score 4500 must be Cadet")
	var sd = load("res://scripts/drive/drive_save_data.gd").new()
	sd.reset_progress()
	var bd: Dictionary = sd.record_run_detailed(4500, 1200, 50, 5, 6, 40)
	assert_true(bool(bd.is_new_record), "First run should be new record")
	assert_true(int(bd.stars_from_score) == int(4500 / GameConfig.SCORE_PER_BONUS_STAR), "stars_from_score mismatch")
	assert_true(int(bd.rank_up_stars) == 40, "Rank up to Cadet should grant +40 stars, got %d" % int(bd.rank_up_stars))
	assert_true(int(bd.total_stars_gained) == 50 + int(bd.stars_from_score) + 40 + 40, "total_stars_gained sum mismatch")
	assert_true(sd.total_coins == int(bd.total_stars_gained), "total_coins should equal total_stars_gained")

	# 2. Tuning purchases (5 levels each!)
	sd.total_coins = 800
	assert_true(GameConfig.TUNING_MAX_LEVEL == 5, "TUNING_MAX_LEVEL must be 5")
	assert_true(sd.buy_tuning("engine") and sd.get_tuning_level("engine") == 1, "Should buy engine tuning lvl 1")
	assert_true(sd.buy_tuning("handling") and sd.get_tuning_level("handling") == 1, "Should buy handling tuning lvl 1")
	assert_true(sd.buy_tuning("luck") and sd.get_tuning_level("luck") == 1, "Should buy luck tuning lvl 1")

	# 3. Mission system
	sd.ensure_missions()
	assert_true(sd.active_missions.size() == 3, "Should always have 3 active missions")
	var m0_type := String(sd.active_missions[0].type)
	var m0_target := int(sd.active_missions[0].target)
	var coins_before: int = sd.total_coins
	var done_arr: Array[Dictionary] = sd.advance_missions(m0_type, m0_target)
	assert_true(not done_arr.is_empty() and sd.total_coins > coins_before, "Completing mission must reward stars")
	assert_true(sd.refresh_completed_missions() >= 1, "Should refresh completed missions")
	sd.free()

	# 4. Car perks: SUV 4 HP, Wagon start shield, Cyber passive magnet, Drive level keeps model!
	var p = _PlayerController.new()
	add_child(p)
	p.debug_start_tier = 5 # SUV
	p.reset_run()
	assert_true(p.max_hp == 4 and p.hp == 4, "SUV perk must grant 4 HP")
	p.debug_start_tier = 4 # Wagon
	p.reset_run()
	assert_true(p.shield_time > 5.0, "Wagon perk must grant starting shield")
	p.debug_start_tier = 7 # Cyber
	p.reset_run()
	assert_true(p.get_passive_magnet_radius() >= 7.0, "Cyber perk must grant >=7m passive magnet")
	var orig_tier = p.car_tier
	assert_true(p.upgrade_drive_level() and p.drive_level == 2 and p.car_tier == orig_tier, "upgrade_drive_level must keep selected car model")
	p.trigger_brake(1.0)
	assert_true(p.is_braking(), "trigger_brake must activate braking")
	p.free()

	# 5. Road variety events & direct pickups
	var tg = _TrafficAndGates.new()
	add_child(tg)
	tg.spawn_debug_event("camera", 0.0, 1)
	assert_true(tg.speed_cameras.size() == 1, "Speed camera should spawn")
	tg.spawn_debug_event("emergency", 0.0, 1)
	tg.spawn_debug_event("bus_lane", 0.0, 1)
	tg.spawn_debug_event("fork", 0.0, 1)
	tg.spawn_debug_event("light", 0.0, 1)
	tg.spawn_debug_event("puddle", 0.0, 1)
	tg.spawn_debug_event("powerup", 0.0, 1)
	assert_true(tg.emergency_vehicles.size() == 1, "Emergency vehicle should spawn")
	assert_true(tg.bus_lanes.size() == 1, "Bus lane should spawn")
	assert_true(tg.fork_gates.size() == 1, "Fork gate should spawn")
	assert_true(tg.traffic_lights.size() == 1, "Traffic light should spawn")
	assert_true(tg.puddles.size() == 1, "Puddle should spawn")
	assert_true(tg.powerups.size() >= 1, "Road powerup should spawn")
	tg.free()

	# 6. 3D Showroom Garage instantiation & preview switching
	var sr := GarageShowroom.new()
	add_child(sr)
	sr.set_preview(3, GameConfig.get_skin("cyber_gold"), false)
	var fr := sr.get_camera_framing()
	assert_true(fr.has("pos") and fr.has("target") and fr.has("fov"), "Showroom framing dict invalid")
	sr.rotate_by_drag(40.0)
	sr.tick(0.05)
	sr.free()

	# 7. _RoadWorld architectural zones
	assert_true(GameConfig.ROAD_ZONES.size() == 4, "Should have 4 road zones")
	assert_true(GameConfig.VICE_SPRINT_DURATION == 60.0, "Vice sprint duration should be 60s")

	# 8. v6 audit fixes: question corridor clears ALL road events, Vice City festival, 3D traffic light, Bus Lane A
	var tg_v6 = _TrafficAndGates.new()
	add_child(tg_v6)
	var p_v6 = _PlayerController.new()
	add_child(p_v6)
	p_v6.debug_start_tier = 2
	p_v6.reset_run()
	var qb_v6 := QuestionBank.new()

	# Spawn events beyond fog horizon (z >= 180m), then trigger a PDD question — distant overlapping events MUST be cleared!
	tg_v6.spawn_debug_event("camera", 190.0, 1)
	tg_v6.spawn_debug_event("light", 210.0, 1)
	tg_v6.spawn_debug_event("fork", 230.0, 1)
	tg_v6.spawn_debug_event("bus_lane", 240.0, 1)
	tg_v6.spawn_debug_event("emergency", 250.0, 1)
	assert_true(tg_v6.traffic_lights.size() == 1 and tg_v6.bus_lanes.size() == 1, "Events should spawn before question clear")
	tg_v6.trigger_question_now(p_v6, qb_v6, 260.0)
	assert_true(tg_v6.speed_cameras.is_empty(), "Question corridor must clear speed cameras beyond fog")
	assert_true(tg_v6.traffic_lights.is_empty(), "Question corridor must clear traffic lights beyond fog")
	assert_true(tg_v6.fork_gates.is_empty(), "Question corridor must clear fork gates beyond fog")
	assert_true(tg_v6.bus_lanes.is_empty(), "Question corridor must clear bus lanes beyond fog")
	assert_true(tg_v6.emergency_vehicles.is_empty(), "Question corridor must clear emergency vehicles beyond fog")

	# Verify 3D traffic light spawns with phases (red -> yellow -> green)
	tg_v6.reset_run(false)
	tg_v6.spawn_debug_event("light", 0.0, 1)
	assert_true(tg_v6.traffic_lights.size() == 1 and String(tg_v6.traffic_lights[0].phase) == "red", "3D traffic light starts red")
	assert_true(tg_v6.traffic_lights[0].housings.size() == 2, "3D traffic light must have 2 light housings")

	# Verify Bus Lane A spawns real buses & blocks stars/barriers inside lane 3
	tg_v6.spawn_debug_event("bus_lane", 0.0, 1)
	assert_true(tg_v6._is_inside_bus_lane(3, 40.0), "_is_inside_bus_lane must detect lane 3 inside bus zone")
	var bus_count := 0
	for v: Dictionary in tg_v6.vehicles:
		if String(v.kind) == "bus":
			bus_count += 1
	assert_true(bus_count >= 2, "Bus Lane A must spawn >=2 real buses, got %d" % bus_count)

	# Verify Vice City speed festival: sports-only traffic, invincible ram, 16m passive magnet!
	tg_v6.reset_run(false)
	tg_v6.vice_city_mode = true
	p_v6.vice_city_boost = true
	assert_true(p_v6.is_ramming(), "Vice City must enable ramming")
	assert_true(p_v6.take_collision_hit() == "smash", "Vice City collisions must smash traffic invincibly")
	assert_true(p_v6.get_passive_magnet_radius() >= 16.0, "Vice City must grant >=16m passive magnet")
	for k in 12:
		tg_v6._spawn_traffic_car(k % 4, 50.0 + float(k) * 20.0)
	var bad_vice := 0
	for v: Dictionary in tg_v6.vehicles:
		if not (String(v.kind) in GameConfig.VICE_TRAFFIC_KINDS):
			bad_vice += 1
	assert_true(bad_vice == 0, "Vice City traffic must not spawn tractors/trucks/buses, found %d" % bad_vice)

	# Verify lane guide carpet stays disabled
	p_v6.set_lane_guide(true, GameConfig.ACCENT)
	assert_true(p_v6._lane_guide_node == null or not p_v6._lane_guide_node.visible, "Colored lane guide carpet must stay hidden")

	tg_v6.free()
	p_v6.free()


func _test_v7_garage_and_vice_variety() -> void:
	# 1. Dynamic garage camera framing for all 8 cars (Cybertruck > Mini, every car fits portrait 390x844 FOV=46°)
	var sr := GarageShowroom.new()
	add_child(sr)
	sr.set_preview(0, GameConfig.get_skin("pdd_blue"), false)
	var mini_dist := sr.get_current_cam_dist()
	var aspect := 390.0 / 844.0
	for t in GameConfig.CAR_TIERS.size():
		sr.set_preview(t, GameConfig.get_skin("pdd_blue"), false)
		var d := sr.get_current_cam_dist()
		var fr := sr.get_camera_framing()
		var hfov := 2.0 * atan(tan(deg_to_rad(float(fr.fov)) * 0.5) * aspect)
		var half_vis_w := d * tan(hfov * 0.5)
		var car_dims := GameConfig.get_car_dims(t)
		assert_true(half_vis_w >= car_dims.y * 1.05, "Tier %d (%s) must fit horizontally at 360° (vis_w=%.2f vs half_len=%.2f)" % [t, GameConfig.get_car_id(t), half_vis_w, car_dims.y])
	sr.set_preview(7, GameConfig.get_skin("pdd_blue"), false)
	var cyber_dist := sr.get_current_cam_dist()
	assert_true(cyber_dist > mini_dist, "Cybercar cam dist (%.2f) must be farther than Mini (%.2f)" % [cyber_dist, mini_dist])
	sr.free()

	# 2. clear_for_vice_city() & player.clear_debuffs()
	var tg = _TrafficAndGates.new()
	add_child(tg)
	var p = _PlayerController.new()
	add_child(p)
	p.debug_start_tier = 3
	p.reset_run()
	p.apply_debuff("heavy_fog")
	p.apply_debuff("flat_tire")
	p.apply_debuff("glitch_invert")
	p.clear_debuffs()
	assert_true(p.fog_debuff_time == 0.0 and p.flat_tire_time == 0.0 and p.invert_time == 0.0, "clear_debuffs must clear all active debuffs")

	tg._spawn_capsule(1, 30.0)
	tg.spawn_debug_event("camera", 0.0, 1)
	tg.spawn_debug_event("light", 20.0, 1)
	tg.clear_for_vice_city(0.0)
	assert_true(tg.capsules.is_empty() and tg.speed_cameras.is_empty() and tg.traffic_lights.is_empty(), "clear_for_vice_city must clear all PDD capsules and events")

	# 3. All 3 Vice City scenarios: festival, slalom, chase
	assert_true(GameConfig.VICE_SCENARIOS.size() == 3, "Must have 3 Vice City scenarios")
	tg.vice_city_mode = true
	p.vice_city_boost = true
	tg.spawn_debug_vice_demo("slalom", p.position.z, p.lane)
	assert_true(tg.vice_rings.size() >= 2, "Slalom demo must spawn >=2 neon rings")
	tg.spawn_debug_vice_demo("chase", p.position.z, p.lane)
	assert_true(tg.police_roadblocks.size() >= 1 and tg.police_pursuers.size() >= 1, "Chase demo must spawn roadblock + pursuer")
	var hp_before = p.hp
	var rb_z := float(tg.police_roadblocks[0].z)
	var blocked_lane: int = int(tg.police_roadblocks[0].blocked_lanes[0])
	p.position = Vector3(GameConfig.lane_x(blocked_lane), 0.0, rb_z)
	p.turbo_time = 0.0
	p.nitro_time = 0.0
	tg._tick_vice_scenarios(0.016, p)
	assert_true(p.hp == hp_before, "Chase roadblock bump without Turbo must be non-lethal (no HP loss)")

	# 4. Bus lane clears lane-3 cars before spawning 2 buses
	tg.reset_run(false)
	tg._spawn_traffic_car(3, 50.0, "sedan")
	tg._spawn_bus_lane(24.0)
	var lane3_non_bus := 0
	for v: Dictionary in tg.vehicles:
		if int(v.lane) == 3 and String(v.kind) != "bus":
			lane3_non_bus += 1
	assert_true(lane3_non_bus == 0, "Bus lane must clear non-bus traffic from lane 3 before spawning buses, found %d" % lane3_non_bus)

	# 5. AI traffic brakes at red traffic light STOP-line
	tg.reset_run(false)
	tg._spawn_traffic_light(80.0)
	tg._spawn_traffic_car(1, 56.0, "sedan")
	var car: Dictionary = tg.vehicles[0]
	for f in 180:
		tg._update_traffic_ai(car, 1.0 / 60.0, -40.0)
	var stop_front_z := (car.node as Node3D).position.z + float(car.dims.y)
	assert_true(stop_front_z <= 75.5, "Traffic car must brake before red light STOP-line (z=74.5), got front_z=%.2f" % stop_front_z)
	tg.free()
	p.free()


	# 6. _HudUI.show_gameover() clears active popups and FX
	var hud = _HudUI.new()
	add_child(hud)
	hud.show_playing()
	hud.spawn_popup("Test popup", GameConfig.GOLD, 13)
	assert_true(not hud._active_popups.is_empty(), "In-run notices appear before clearing")
	hud.set_fx_levels(1.0, 1.0, 1.0, 1.0, 1.0, 1.0)
	var empty_mistakes: Array[Dictionary] = []
	hud.show_gameover(1000, false, 500, 10, 1, 1, empty_mistakes)
	assert_true(hud._results._reward_count.text == "+10" and hud._results._reward_count.get_parent() is VBoxContainer, "Result shows the total stars without an expandable breakdown")
	assert_true(hud._active_popups.is_empty(), "show_gameover must clear active popups")
	assert_true(hud._glitch_alpha == 0.0 and hud._speed_lines_alpha == 0.0, "show_gameover must clear screen FX levels")
	hud.free()


func _test_buff_fields() -> void:
	var p = _PlayerController.new()
	add_child(p)
	p.debug_start_tier = 0
	p.reset_run()
	p._reduce_motion = false
	p.grant_buff("shield")
	p.grant_buff("magnet")
	for i in 20:
		p.tick(1.0 / 60.0)
	assert_true(p.shield_dome.visible and p.magnet_rig.visible, "Buffs can coexist")
	assert_true(p.shield_dome.mesh is SphereMesh and p.shield_dome.mesh.get_surface_count() == 1,
			"Shield uses one round shell")
	assert_true(p.magnet_rig.scale.x > p.shield_dome.scale.x and p.magnet_rig.scale.z > p.shield_dome.scale.z,
			"Magnet field surrounds the shield on both axes")
	assert_true(p._magnet_field_mat.render_priority < p._shield_mat.render_priority,
			"Magnetic waves render beneath the shield")
	var mini: Vector3 = p.shield_dome.scale
	p.set_tier(7, false)
	assert_true(p.shield_dome.scale.z > mini.z and p.shield_dome.scale.x > mini.x, "Shield fits longer cars")
	var hp_before: int = p.hp
	assert_true(p.take_collision_hit() == "shield" and p.hp == hp_before, "Shield absorbs one hit")
	p.tick(0.03)
	assert_true(p.body_pivot.visible, "Car stays visible through shield impact")
	assert_true(not p.has_shield() and p.shield_dome.visible and p._shield_hit > 0.0,
			"Release wave does not extend protection")
	for i in 20:
		p.tick(1.0 / 60.0)
	assert_true(not p.shield_dome.visible and p.magnet_rig.visible, "Shield release is independent of magnet")
	p.magnet_time = 0.01
	p.tick(0.02)
	assert_true(not p.magnet_rig.visible, "Magnet expires without residual light")
	p.reset_run()
	p._reduce_motion = true
	p.grant_buff("shield")
	p.grant_buff("magnet")
	p.tick(0.1)
	assert_true(p._shield_mat.get_shader_parameter("clock") == 0.0 and
			p._magnet_field_mat.get_shader_parameter("clock") == 0.0 and
			p._magnet_field_mat.get_shader_parameter("reduced"), "Reduced motion keeps static magnet rings")
	p.take_collision_hit()
	p.tick(0.02)
	assert_true(not p.shield_dome.visible, "Reduced motion skips expanding impact wave")
	p.reset_run()
	assert_true(not p.shield_dome.visible and not p.magnet_rig.visible, "Reset turns both effects off")
	p.free()


func _test_road_pickups() -> void:
	var tg = _TrafficAndGates.new()
	add_child(tg)
	var art = tg._pickups
	for kind: String in ["heart", "magnet", "shield", "nitro_ram", "star", "portal", "sunset", "slalom"]:
		var mesh: ArrayMesh = art._models[kind]
		assert_true(mesh.get_aabb().size.z > 0.08, kind + " has a solid profile")
		assert_true(mesh.get_surface_count() == 1, kind + " shares one surface for all finishes")
		assert_true(mesh.surface_get_material(0) == art._finish, kind + " uses the shared pickup material")
		var data := mesh.surface_get_arrays(0)
		assert_true(data[Mesh.ARRAY_NORMAL].size() == data[Mesh.ARRAY_VERTEX].size(), kind + " has normals")

	var car = _PlayerController.new()
	add_child(car)
	car.debug_start_tier = 0
	car.reset_run()
	var bank := QuestionBank.new()
	for key: String in ["_next_traffic_z", "_next_heart_z", "_next_coin_z", "_next_ramp_z",
			"_next_event_z", "_next_powerup_z", "_next_obstacle_z", "_next_puddle_z",
			"_next_portal_z", "_next_capsule_z"]:
		tg.set(key, 1000.0)
	var rewards: Array[String] = []
	tg.powerup_collected.connect(func(kind: String): rewards.append(kind))
	tg.heart_collected.connect(func(): rewards.append("heart"))
	tg.coin_collected.connect(func(_n: int): rewards.append("star"))
	var lane: int = car.lane
	var x: float = car.position.x
	for kind: String in ["magnet", "shield", "nitro_ram"]:
		tg._spawn_powerup(lane, 1.0, kind)
		tg.tick(0.016, car, bank)
	tg._spawn_heart(lane, 1.0)
	tg.tick(0.016, car, bank)
	tg._spawn_coin(x, 0.9, 1.0)
	tg.tick(0.016, car, bank)
	tg.tick(0.016, car, bank)
	assert_true(rewards == ["magnet", "shield", "nitro_ram", "heart", "star"], "One reward per contact")
	assert_true(art._sparks.visible_instance_count <= art.MAX_SPARKS, "Shared spark budget")
	tg._spawn_capsule(lane, 30.0)
	var mascot: Node3D = tg.capsules[0].spinner
	var facing := true
	for i in 45:
		tg.tick(0.06, car, bank)
		facing = facing and mascot.basis.z.z < -0.83
	assert_true(facing, "Question mascot consistently faces the player")
	assert_true(art._sparks.visible_instance_count == 0, "Pickup sparks expire")
	tg._clear_all()
	for i in 72:
		tg._spawn_coin(x, 0.9, 8.0 + i)
	tg.tick(0.016, car, bank)
	assert_true(art._stars.visible_instance_count == 72, "Long trails share a growing mesh batch")
	assert_true(art._batch.visible_instance_count == art.MAX_LIGHTS, "Glow count is bounded on dense trails")
	var anchor: Vector3 = tg.coins[0].node.position
	tg.tick(0.15, car, bank)
	assert_true(tg.coins[0].node.position == anchor, "Star motion does not move its collection centre")
	car.magnet_time = 3.0
	tg.tick(0.05, car, bank)
	assert_true(tg.coins[0].node.position.z < anchor.z, "Magnet still pulls batched stars")
	if not art._reduced:
		assert_true(art._streaks > 0 and art._streaks <= art.MAX_SPARKS / 2, "Pulled stars share the spark budget")
	car.magnet_time = 0.0
	tg.tick(0.016, car, bank)
	assert_true(art._sparks.visible_instance_count == 0, "Streaks stop when pull ends")
	tg.reset_run(false)
	assert_true(art._stars.visible_instance_count == 0 and art._batch.visible_instance_count == 0,
			"Run reset clears the entire pickup batch")
	car.free()
	tg.free()


func _test_v8_flow_pickups_puddles_chase_branches() -> void:
	# 1. Sculpted 3D pickups have procedural meshes and ZERO Label3D clutter
	var tg = _TrafficAndGates.new()
	add_child(tg)
	tg._spawn_heart(0, 40.0)
	tg._spawn_powerup(1, 40.0, "shield")
	tg._spawn_powerup(2, 40.0, "nitro_ram")
	tg._spawn_powerup(3, 40.0, "magnet")
	assert_true(tg.hearts.size() == 1 and tg.powerups.size() == 3, "All 4 sculpted pickups must spawn")
	for d: Dictionary in tg.hearts:
		assert_true((d.node as Node3D).find_children("*", "Label3D", true, false).is_empty(), "Heart pickup must have ZERO Label3D")
	for d: Dictionary in tg.powerups:
		assert_true((d.node as Node3D).find_children("*", "Label3D", true, false).is_empty(), "Powerup %s must have ZERO Label3D" % String(d.kind))

	# 2. Weather-gated shader puddles & winter ice
	var p = _PlayerController.new()
	add_child(p)
	p.debug_start_tier = 2
	p.reset_run()
	tg.reset_run(false)
	tg.set_surface_hazard_mode("")
	tg._next_puddle_z = 40.0
	tg._spawn_ahead(p, 0.0)
	assert_true(tg.puddles.is_empty(), "Dry weather MUST spawn ZERO puddles")

	tg.reset_run(false)
	tg.set_surface_hazard_mode("puddle")
	tg._next_traffic_z = 300.0
	tg._next_puddle_z = 40.0
	tg._spawn_ahead(p, 0.0)
	assert_true(not tg.puddles.is_empty() and not bool(tg.puddles[0].is_ice), "Rainy weather must spawn liquid puddles")

	tg.reset_run(false)
	tg.set_surface_hazard_mode("ice")
	tg._next_traffic_z = 300.0
	tg._next_puddle_z = 40.0
	tg._spawn_ahead(p, 0.0)
	assert_true(not tg.puddles.is_empty() and bool(tg.puddles[0].is_ice), "Winter weather must spawn ice patches")

	# 3. Zero on-screen pop-out on capsule pickup (cars < 175m ahead remain!)
	tg.reset_run(false)
	var qb := QuestionBank.new()
	tg._spawn_traffic_car(1, 75.0, "sedan")
	tg.trigger_question_now(p, qb, 140.0, true)
	assert_true(tg.vehicles.size() == 1, "Visible on-screen vehicle (<175m) must NOT pop out on question pickup")
	assert_true(bool(tg.active_gate.get("is_branch_question", false)), "Branch question flag must be set on active gate")

	# 4. Varied Police Roadblocks (4 variants) & AI avoidance
	tg.reset_run(false)
	tg.vice_city_mode = true
	tg.set_vice_scenario("chase", 0.0)
	tg._spawn_police_roadblock(80.0, 1) # SWAT van + barrier + ramp
	assert_true(tg.police_roadblocks.size() == 1 and int(tg.police_roadblocks[0].variant) == 1, "Variant 1 SWAT roadblock should spawn")
	var blocked_l: int = int(tg.police_roadblocks[0].blocked_lanes[0])
	tg._spawn_traffic_car(blocked_l, 48.0, "sedan")
	var ai_car: Dictionary = tg.vehicles[0]
	for f in 180:
		tg._update_traffic_ai(ai_car, 1.0 / 60.0, -40.0)
	var car_front := (ai_car.node as Node3D).position.z + float(ai_car.dims.y)
	var still_same_lane := absf((ai_car.node as Node3D).position.x - GameConfig.lane_x(blocked_l)) < 1.5
	assert_true(not still_same_lane or car_front <= 79.0, "AI traffic must dodge or stop before police roadblock, got front=%.2f" % car_front)

	# 5. Temporary Road Branches
	tg.reset_run(false)
	tg.set_road_branch("express", 0.0)
	assert_true(tg.active_branch == "express" and not tg.branch_markers.is_empty(), "Express branch should spawn golden chevrons")
	tg.set_road_branch("star_lane", 0.0)
	assert_true(tg.active_branch == "star_lane" and not tg.powerups.is_empty(), "Star lane branch should spawn guaranteed powerup")
	tg.set_road_branch("detour", 0.0)
	assert_true(tg.active_branch == "detour" and not tg.obstacles.is_empty(), "Detour branch should spawn construction barriers")

	# 6. Hydroplaning drag & _RoadWorld living ambience nodes
	p.speed = 40.0
	p.apply_skid(1.15, false)
	assert_true(p.speed < 36.0 and p.skid_time > 0.5, "Puddle hydroplaning must apply speed drag and skid")
	var rw = _RoadWorld.new()
	rw._build_ambient_life()
	assert_true(rw._sky_plane != null and rw._bridge_train != null and rw._country_turbines.size() == 6, "Regular world ambient objects missing")
	assert_true(rw._vice_heli != null and rw._vice_blimp != null and rw._vice_yachts.size() == 3, "Unique Vice City ambient objects missing")
	rw.free()

	# 7. HUD hides hint_banner when PDD question opens
	var hud = _HudUI.new()
	add_child(hud)
	hud.show_hint("Test hint", 3.0)
	assert_true(hud.hint_banner.visible, "Hint should be visible before question")
	hud.show_question(qb.next_question())
	assert_true(not hud.hint_banner.visible, "hint_banner must hide when PDD question opens")
	hud.free()

	tg.free()
	p.free()


func _test_v9_tunnel_and_vice_heli() -> void:
	var env := Environment.new()
	var sun := DirectionalLight3D.new()
	add_child(sun)
	var rw = _RoadWorld.new()
	add_child(rw)
	rw.setup(env, sun, "summer")

	# 1. Tunnel MUST block rain, snow & leaves even during summer_rain!
	rw.set_forced_weather("summer_rain")
	rw.set_forced_zone("city")
	rw.tick(0.1, 0.0, 0.0)
	assert_true(rw.rain_mesh.visible, "Rain must be visible outdoors during summer_rain")

	rw.set_forced_zone("tunnel")
	rw.tick(0.1, 0.0, 0.0)
	assert_true(rw.is_in_tunnel(), "is_in_tunnel() must return true in tunnel zone")
	assert_true(not rw.rain_mesh.visible and not rw.snow_mesh.visible and not rw.leaf_mesh.visible, "Tunnel must block ALL rain, snow, and leaves!")

	# Stream both sides before the player crosses a portal.
	rw.set_forced_zone("")
	assert_true(rw.rain_mesh.visible and not rw.zone_tunnel_nodes[0].visible, "Clearing a tunnel override must restore the city immediately")
	var entrance := GameConfig.ZONE_DISTANCE * 3.0
	rw.tick(0.1, entrance - 10.0, entrance - 10.0)
	var portal: int = floori(entrance / rw.CHUNK_LEN) % rw.TOTAL_CHUNKS
	assert_true(rw.zone_tunnel_nodes[portal].visible and rw.zone_country_nodes[portal - 1].visible and not rw.zone_bridge_nodes[portal - 1].visible, "Countryside highway leads directly into the mountain tunnel (no bridge->tunnel jump)")
	assert_true(rw.rain_mesh.visible and not rw.is_in_tunnel(), "A portal ahead must not switch off rain")
	rw.tick(0.1, entrance + 1.0, entrance + 1.0)
	assert_true(rw.is_in_tunnel() and not rw.rain_mesh.visible, "Rain stops when the car enters the tunnel")
	var outdoors := entrance + GameConfig.ZONE_DISTANCE + 1.0
	rw.tick(0.1, outdoors, outdoors)
	assert_true(rw.current_zone == "city" and rw.rain_mesh.visible, "Rain resumes on exiting the tunnel")
	assert_true(rw.current_biome == "summer" and rw.biome_for(outdoors + 300.0) == "autumn", "Roadside foliage should anticipate the season change")
	for prop in rw.prop_pools:
		var total := 0
		for count in rw.prop_counts[prop]:
			total += count
		assert_true(rw.prop_pools[prop].multi.visible_instance_count == total, "Draw only active instances of %s" % prop)

	# 2. Vice City Police Helicopter MUST be hidden in Slalom/Festival and visible ONLY in Chase!
	rw.set_forced_zone("city")
	rw.set_forced_biome("vice_city")
	assert_true(not rw.rain_mesh.visible and is_zero_approx(rw._cur_wetness), "Entering Vice City clears rain and wet asphalt")
	rw.set_vice_chase_active(false)
	rw.tick(0.1, 0.0, 0.0)
	assert_true(not rw._vice_heli.visible, "Police helicopter must be HIDDEN in Vice City Festival/Slalom")
	assert_true(rw._vice_blimp.visible, "Neon blimp should remain visible in Vice City Festival/Slalom")

	rw.set_vice_chase_active(true)
	rw.tick(0.1, 0.0, 0.0)
	assert_true(rw._vice_heli.visible, "Police helicopter must be VISIBLE during Vice City Chase")

	rw.free()
	sun.free()


func _test_v10_roadworks_heli_beam_and_cancel() -> void:
	var tg = _TrafficAndGates.new()
	add_child(tg)
	var p = _PlayerController.new()
	add_child(p)
	p.debug_start_tier = 3
	p.reset_run()

	# 1. Compact roadworks site includes barrier, cones, manhole/patch & blinking beacon
	tg._spawn_roadwork(1, 50.0)
	assert_true(tg.obstacles.size() == 1 and tg.obstacles[0].has("beacon") and is_instance_valid(tg.obstacles[0].beacon), "Roadwork site must have blinking amber beacon")

	# 2. _clear_active_gate() emits question_cancelled for unresolved question
	var cancel_state := {"fired": false}
	tg.question_cancelled.connect(func(): cancel_state.fired = true)
	var qb := QuestionBank.new()
	tg.trigger_question_now(p, qb, 140.0)
	assert_true(tg.has_active_question(), "Question should be active before cancel")
	tg._clear_active_gate()
	assert_true(bool(cancel_state.fired), "_clear_active_gate must emit question_cancelled when unresolved question is cleared")

	# 3. Helicopter-anchored searchlight beam connects nose lamp to ground spot
	var env := Environment.new()
	var sun := DirectionalLight3D.new()
	add_child(sun)
	var rw = _RoadWorld.new()
	add_child(rw)
	rw.setup(env, sun, "vice_city")
	rw.set_vice_chase_active(true)
	rw.tick(0.1, 0.0, 0.0)
	var nose = rw.get_vice_heli_nose_pos()
	assert_true(nose.y > 10.0, "Helicopter nose lamp must be elevated above road, got y=%.2f" % nose.y)
	tg.vice_city_mode = true
	tg.set_vice_scenario("chase", 0.0)
	tg._tick_heli_spotlight(0.1, p)
	tg.set_heli_source_pos(nose)
	var spot_pos = tg._heli_root.global_position + Vector3(0.0, 0.07, 0.0)
	var beam_top = tg._heli_beam.global_position + tg._heli_beam.global_basis.y * 0.5
	var beam_bot = tg._heli_beam.global_position - tg._heli_beam.global_basis.y * 0.5
	assert_true(beam_top.distance_to(nose) < 0.25, "Beam top must anchor directly to helicopter nose lamp (err=%.2fm)" % beam_top.distance_to(nose))
	assert_true(beam_bot.distance_to(spot_pos) < 0.25, "Beam bottom must anchor directly to asphalt spot (err=%.2fm)" % beam_bot.distance_to(spot_pos))

	assert_true(tg._heli_beam.mesh is QuadMesh and not tg._heli_light.shadow_enabled, "Helicopter uses a single slice without a shadow map")
	assert_true(tg._heli_light.global_position.distance_to(nose) < 0.01, "The moving spotlight tracks the nose")
	var catches := {"count": 0}
	tg.chase_spotlight_caught.connect(func(): catches.count += 1)
	p.position.x = GameConfig.lane_x(0)
	p.speed = 50.0
	for i in 180:
		tg._tick_heli_spotlight(1.0 / 60.0, p)
	assert_true(catches.count == 1 and p.speed < 50.0, "The passing searchlight reaches the lane and catches once")
	for protection in ["turbo", "nitro", "dodge"]:
		tg.set_vice_scenario("chase", p.position.z)
		p.turbo_time = 3.0 if protection == "turbo" else 0.0
		p.nitro_time = 3.0 if protection == "nitro" else 0.0
		p.position.x = GameConfig.lane_x(0)
		for i in 180:
			if protection == "dodge" and i == 114:
				p.position.x = GameConfig.lane_x(2)
			tg._tick_heli_spotlight(1.0 / 60.0, p)
		assert_true(catches.count == 1, protection + " prevents a catch")
	tg.set_vice_scenario("festival", p.position.z)
	assert_true(not tg._heli_light.is_visible_in_tree() and not tg._heli_beam.is_visible_in_tree(), "Leaving chase hides the light and shaft")
	rw.project_headlights(p.headlight_beams, 1.0)
	assert_true(rw.scenery_mat.get_shader_parameter("beam_strength") > 0.95, "Dipped lights reach the road")
	p.body_pivot.rotation.x = PI
	rw.project_headlights(p.headlight_beams, 1.0)
	assert_true(is_zero_approx(rw.scenery_mat.get_shader_parameter("beam_strength")), "No inverted road projection during a flip")
	p.body_pivot.rotation.x = 0.0
	rw.project_headlights(p.headlight_beams, 0.0)
	assert_true(is_zero_approx(rw.scenery_mat.get_shader_parameter("beam_strength")), "Daylight clears road projection")

	# 4. Brake overrides Nitro / Express Corridor so player can always slow down for cameras & red lights!
	p.grant_buff("nitro_ram")
	p.express_branch_active = true
	p.speed = 65.0
	p.brake_held = true
	p.trigger_brake(1.0)
	for f in 90:
		p.tick(1.0 / 60.0)
	p.brake_held = false
	var max_brake_target := float(GameConfig.get_car_stats(p.car_tier).base_speed) * 0.72
	assert_true(p.speed <= max_brake_target, "Brake must slow car cleanly even during Nitro/Express (spd=%.1f vs limit=%.1f)" % [p.speed, max_brake_target])

	rw.free()
	sun.free()
	tg.free()
	p.free()


func _test_v11_palms_bridge_detour_seasons() -> void:
	var rw = _RoadWorld.new()
	var env := Environment.new()
	var sun := DirectionalLight3D.new()
	rw.setup(env, sun)
	add_child(rw)
	rw.rebuild_around(0.0)

	# 1. Watertight Vice City palm crownshaft bridges trunk top & frond stems (no floating gap!)
	var pm = rw._create_palm_mesh()
	var arrays = pm.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var collar_verts := 0
	for v: Vector3 in verts:
		if v.y >= 6.70 and v.y <= 7.65:
			collar_verts += 1
	assert_true(collar_verts >= 24, "Palm mesh must have crownshaft collar vertices bridging trunk & fronds, got %d" % collar_verts)

	# 2. Bridge embankment: ZERO trees or skyscrapers placed over water (x < 29.0 on +X in bridge zone)
	rw._debug_bridge_min_x = INF
	rw.set_forced_zone("bridge")
	rw.set_forced_biome("summer")
	rw.rebuild_around(0.0)
	for slot in rw.TOTAL_CHUNKS:
		assert_true(rw._lamp_counts[slot] == 4 and rw.prop_counts["street/lamp"][slot] == 0, "Each deck has four lit fixtures and no extra street poles")
	var bridge_props_placed := 0
	for prop_name: String in rw.prop_pools:
		if prop_name == "street/lamp":
			continue
		for c: int in rw.prop_counts[prop_name]:
			bridge_props_placed += c
	assert_true(bridge_props_placed > 0, "Bridge zone must populate embankment trees & buildings")
	assert_true(rw._debug_bridge_min_x >= 30.0, "Bridge zone must place zero trees/buildings over water (min_x=%.2f)" % rw._debug_bridge_min_x)

	# 3. Seasonal roadside MultiMesh pools populate non-zero instances for EVERY season & reset cleanly
	rw.set_forced_zone("city")
	rw.set_forced_biome("summer")
	rw.rebuild_around(0.0)
	var sum_f := 0
	for c: int in rw._summer_flower_counts: sum_f += c
	assert_true(sum_f > 0, "Summer biome must populate flowerbed planters")

	rw.set_forced_biome("autumn")
	rw.rebuild_around(0.0)
	var sum_f_after := 0
	for c: int in rw._summer_flower_counts: sum_f_after += c
	var aut_p := 0
	for c: int in rw._autumn_pile_counts: aut_p += c
	assert_true(sum_f_after == 0, "Switching from summer to autumn must reset summer flowers")
	assert_true(aut_p > 0, "Autumn biome must populate fallen leaf piles")

	rw.set_forced_biome("winter")
	rw.rebuild_around(0.0)
	var win_s := 0
	for c: int in rw._winter_drift_counts: win_s += c
	assert_true(win_s > 0, "Winter biome must populate snowdrifts")

	rw.set_forced_biome("neon_rain")
	rw.rebuild_around(0.0)
	for slot in rw.TOTAL_CHUNKS:
		assert_true(rw._lamp_counts[slot] == 3 and rw._lamp_counts[slot] == rw.prop_counts["street/lamp"][slot], "A halo is attached to every city diffuser")
		for j in rw._lamp_counts[slot]:
			var pos: Vector3 = rw.prop_pools["street/lamp"].placements[slot][j][0].origin
			var expected := 30.0 if pos.x > 0.0 else 10.0
			assert_true(is_equal_approx(fposmod(pos.z, 40.0), expected), "Road illumination and actual staggered lamps are in phase")
	assert_true(rw.scenery_mat.get_shader_parameter("window_layer") == rw._scenery.layer_of("window") and rw.scenery_mat.get_shader_parameter("lamps") == 1.0, "Night lights use the authored glass layer")

	# 4. Detour uses yellow directional chevron arrow (no green rectangle DetourBeacon)
	var tg = _TrafficAndGates.new()
	tg._font_bold = load(GameConfig.FONT_BOLD)
	add_child(tg)
	tg.reset_run()
	tg._spawn_detour_barriers(80.0)
	assert_true(tg.branch_markers.size() == 1, "Detour must spawn directional arrow marker")
	var arrow: Node3D = tg.branch_markers[0].node
	assert_true(arrow.name == "DetourArrow" and arrow.get_child_count() == 3, "Detour marker must be 3-piece yellow chevron arrow, got %s (%d children)" % [arrow.name, arrow.get_child_count()])

	# 5. Traffic light & speed camera gantries sit strictly above camera height (6.6m)
	tg._spawn_traffic_light(140.0)
	var tl_root: Node3D = tg.traffic_lights[0].node
	var max_tl_y := 0.0
	for ch in tl_root.get_children():
		if ch is MeshInstance3D and ch.position.y > max_tl_y:
			max_tl_y = ch.position.y
	assert_true(max_tl_y >= 8.0, "Traffic light gantry must sit strictly above camera (max_y=%.2f)" % max_tl_y)

	tg._spawn_speed_camera(210.0, 70)
	var sc_root: Node3D = tg.speed_cameras[0].node
	var max_sc_y := 0.0
	for ch in sc_root.get_children():
		if ch is MeshInstance3D and ch.position.y > max_sc_y:
			max_sc_y = ch.position.y
	assert_true(max_sc_y >= 8.0, "Speed camera gantry must sit strictly above camera (max_y=%.2f)" % max_sc_y)

	# 6. _is_near_road_event blocks ramps/roadworks inside traffic light & speed camera clearance
	assert_true(tg._is_near_road_event(135.0), "Position near traffic light crosswalk must be blocked by _is_near_road_event")
	assert_true(tg._is_near_road_event(205.0), "Position near speed camera must be blocked by _is_near_road_event")
	assert_true(not tg._is_near_road_event(320.0), "Open road position must be allowed by _is_near_road_event")

	tg.free()
	rw.free()
	sun.free()


func _test_v12_pdd_rhythm_night_summer() -> void:
	# 1. Spaced repetition mistake tracking (without polluting user save permanently)
	var old_mistakes: Array = _save_data.mistake_ids.duplicate()
	_save_data.mistake_ids.clear()
	_save_data.record_mistake("test_q_abc")
	assert_true(_save_data.mistake_ids.has("test_q_abc"), "record_mistake must store ticket id")
	_save_data.record_mistake("test_q_abc")
	assert_true(_save_data.mistake_ids.size() == 1, "record_mistake must deduplicate ticket ids")
	_save_data.clear_mistake("test_q_abc")
	assert_true(not _save_data.mistake_ids.has("test_q_abc"), "clear_mistake must remove mastered ticket id")
	_save_data.mistake_ids = old_mistakes

	# 2. QuestionBank spaced repetition & no duplicate tickets within one run
	var qb := QuestionBank.new()
	qb.reset_run_history()
	var seen: Dictionary = {}
	var target_id := String(qb.questions[0].get("id", ""))
	var dupes := 0
	for k in 25:
		var q := qb.next_question([target_id])
		var qid := String(q.get("id", ""))
		if seen.has(qid):
			dupes += 1
		seen[qid] = true
	assert_true(dupes == 0, "QuestionBank must not repeat tickets inside a single run (dupes=%d)" % dupes)

	# 3. Compare only the chosen and correct answers, then review at leisure.
	var sample := qb.questions[0].duplicate(true)
	var correct := int(sample.correct_index)
	var chosen: int = (correct + 1) % sample.answers.size()
	var hud = _HudUI.new()
	add_child(hud)
	hud.show_question(sample)
	hud.show_question_result(false, chosen, correct)
	assert_true(hud.q_answer_chips[chosen].visible and hud.q_answer_chips[correct].visible and hud.q_feedback_banner.visible, "Feedback compares the two relevant answers")
	hud._last_mistakes.assign([{"question": sample, "chosen_idx": chosen}])
	hud.open_mistakes()
	var explanation: Label = hud.mistakes_list.get_child(0).get_child(0).get_child(-1)
	assert_true(not explanation.text.is_empty() and explanation.text == String(sample.comment).strip_edges(), "Review preserves the full explanation")
	assert_true(hud._q_hide_timer >= 2.4, "Mistake result timer must stay readable (>=2.4s), got %.2f" % hud._q_hide_timer)
	assert_true(hud.q_feedback_label.text == Ui.t("gameMistake"), "Mistake banner must display error text")
	hud.free()

	# 4. Dry weather clears stale wet puddles immediately
	var tg = _TrafficAndGates.new()
	tg._font_bold = load(GameConfig.FONT_BOLD)
	add_child(tg)
	tg.reset_run()
	tg.set_surface_hazard_mode("puddle")
	tg._spawn_puddle(1, 55.0, false)
	assert_true(tg.puddles.size() == 1, "Puddle should exist in wet mode")
	tg.set_surface_hazard_mode("")
	assert_true(tg.puddles.is_empty(), "Switching to dry weather must immediately clear leftover puddles")

	# 5. Vice City Slalom Ring has NO flat PlaneMesh green rectangle pad
	tg._spawn_vice_ring(1, 100.0)
	var vr_root: Node3D = tg.vice_rings[0].node
	var plane_pads := 0
	for ch in vr_root.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is PlaneMesh:
			plane_pads += 1
	assert_true(plane_pads == 0, "ViceSlalomRing must NOT contain flat PlaneMesh green rectangle, got %d" % plane_pads)
	tg.free()

	# 6. Staggered night lamp pools (<=6/chunk) & reduced summer density (<=2 umbrellas, <=4 flowers/chunk)
	var rw = _RoadWorld.new()
	assert_true(rw.LAMPS_PER_CHUNK <= 6, "Night lamp pools must be thinned to <=6 per chunk")
	assert_true(rw.SUMMER_UMBRELLA_PER_CHUNK <= 2, "Summer umbrellas must be curated to <=2 per chunk")
	assert_true(rw.SUMMER_FLOWER_PER_CHUNK <= 4, "Summer flowerbeds must be curated to <=4 per chunk")
	rw.free()


func _test_v13_ramps_tunnel_pdd_signs_debug() -> void:
	# 1. Ramps: gunmetal steel on regular road, midnight violet/cyan neon in Vice City
	var tg = _TrafficAndGates.new()
	tg._font_bold = load(GameConfig.FONT_BOLD)
	add_child(tg)
	tg.reset_run()
	tg.vice_city_mode = false
	tg._spawn_ramp(1, 80.0)
	var r_body: MeshInstance3D = tg.ramps[0].node.get_child(0)
	var r_mat := r_body.material_override as StandardMaterial3D
	assert_true(r_mat != null and r_mat.albedo_color.b < 0.45, "Regular ramp must be neutral gunmetal steel, not bright blue")
	tg.vice_city_mode = true
	tg._spawn_ramp(2, 120.0)
	var vc_body: MeshInstance3D = tg.ramps[1].node.get_child(0)
	var vc_mat := vc_body.material_override as StandardMaterial3D
	assert_true(vc_mat != null and vc_mat.albedo_color.r < 0.25 and vc_mat.albedo_color.b > 0.20, "Vice City ramp must use dark neon violet deck")

	# 2. Modern Urban Tunnel detail richness + Feathered Winter Aurora ShaderMaterial
	var rw = _RoadWorld.new()
	var env := Environment.new()
	var sun := DirectionalLight3D.new()
	rw.setup(env, sun)
	add_child(rw)
	assert_true(not rw.zone_tunnel_nodes.is_empty(), "Tunnel zone nodes must exist")
	var tunnel: Node3D = rw.zone_tunnel_nodes[0]
	var faces := 0
	for batch: MeshInstance3D in tunnel.get_children():
		faces += batch.mesh.surface_get_array_index_len(0) / 3
	assert_true(faces >= 900 and tunnel.get_child_count() <= 10, "Tunnel geometry and equipment retained in material batches (%d triangles)" % faces)
	assert_true(tunnel.get_child(0).mesh == rw.zone_tunnel_nodes[2].get_child(0).mesh, "Tunnel slots reuse geometry")
	assert_true(rw._winter_aurora != null and rw._winter_aurora.material_override is ShaderMaterial, "Winter aurora must use feathered ShaderMaterial (no flat rectangle)")

	# 3. 3-digit speed limit signs shrink font to fit inside circular ring
	tg.vice_city_mode = false
	tg._spawn_speed_camera(160.0, 105)
	var sc_105: Node3D = tg.speed_cameras[0].node
	var lbl_105: Label3D = null
	for ch in sc_105.get_children():
		if ch is Label3D:
			lbl_105 = ch
			break
	assert_true(lbl_105 != null and lbl_105.font_size <= 70, "3-digit speed sign must scale font_size <= 70, got %d" % (lbl_105.font_size if lbl_105 != null else -1))
	tg._spawn_speed_camera(220.0, 70)
	var sc_70: Node3D = tg.speed_cameras[1].node
	var lbl_70: Label3D = null
	for ch in sc_70.get_children():
		if ch is Label3D:
			lbl_70 = ch
			break
	assert_true(lbl_70 != null and lbl_70.font_size >= 88, "2-digit speed sign must use crisp large font_size >= 88")

	# 4. Exclusive PDD Mastery multipliers & Green Wave ideal driver mode + penalty speed check
	assert_true(GameConfig.get_pdd_mastery_mult(0) == 1.0 and GameConfig.get_pdd_mastery_mult(5) == 2.5, "PDD mastery multipliers must scale 1.0 -> 2.5")
	var p = _PlayerController.new()
	add_child(p)
	p.debug_start_tier = 2
	p.reset_run()
	var qb := QuestionBank.new()
	tg.ideal_driver_mode = true
	tg._spawn_traffic_light(60.0)
	tg.tick(0.05, p, qb, 0.0)
	assert_true(String(tg.traffic_lights[0].phase) == "green", "Ideal driver mode must automatically turn approaching traffic light green")
	var pen_lim = tg.spawn_penalty_speed_check(p)
	assert_true(pen_lim >= 65 and pen_lim <= 130, "Penalty speed check must spawn valid camera limit, got %d" % pen_lim)

	# Developer tools must not reveal the right answer or add metadata to questions.
	var hud = _HudUI.new()
	add_child(hud)
	hud.set_debug_mode_active(true)
	assert_true(hud.is_debug_mode_active() and hud.btn_title_debug.visible, "Debug controls remain accessible in settings")
	var q := qb.questions[0]
	var ok_idx := int(q.correct_index)
	hud.show_question(q)
	assert_true(hud.q_text_label.text == q.question and not hud.q_feedback_banner.visible, "Developer mode has the same clean question layout")
	hud.update_question_lane((ok_idx + 1) % q.answers.size())
	assert_true(hud.q_answer_labels[ok_idx].text == q.answers[ok_idx].text, "Debug answer hints do not leak into the question")
	hud.show_event_banner("105", GameConfig.RED, "Камера скорости")
	assert_true(hud.event_badge.custom_minimum_size.x >= 36.0, "3-digit event badge must be widened >= 36px")
	hud.set_debug_mode_active(false)
	assert_true(not hud.is_debug_mode_active(), "Developer mode can be turned off")

	hud.free()
	p.free()
	tg.free()
	rw.free()
	sun.free()


func _test_v14_nitro_and_gantry_deconflict() -> void:
	# 1. Redesigned Plasma Afterburner Nitro / Turbo FX
	var p = _PlayerController.new()
	add_child(p)
	p.debug_start_tier = 0
	p.reset_run()
	assert_true(p.nitro_flames is MultiMeshInstance3D and p.nitro_flames.material_override is ShaderMaterial, "Dual streams use one shader draw")
	var count: int = p.nitro_flames.multimesh.instance_count
	assert_true(count == (2 if p._reduce_motion else 18), "Two jets and 16 GPU sparks, omitting sparks under reduced motion")
	assert_true(p._nitro_ground_glow.material_override is ShaderMaterial, "Twin exhaust glow uses one road patch")
	var mini_sx: float = p._nitro_plume_mat.get_shader_parameter("spread")
	p.set_tier(7, false)
	var cyber_sx: float = p._nitro_plume_mat.get_shader_parameter("spread")
	assert_true(is_equal_approx(cyber_sx, p._nitro_ground_mat.get_shader_parameter("spread")), "Exhaust and road reflection spacing match")
	assert_true(cyber_sx > mini_sx, "Dual exhaust width must adapt dynamically from Mini (%.2f) to Cybercar (%.2f)" % [mini_sx, cyber_sx])
	p.grant_buff("nitro_ram")
	for f in 10:
		p.tick(1.0 / 60.0)
	assert_true(p.nitro_flames.visible and p._nitro_turbo_mix < 0.25, "Nitro-Ram must keep turbo_mix near 0.0 (cyan-violet)")
	p.turbo_charge = 1.0
	p.try_activate_turbo()
	for f in 35:
		p.tick(1.0 / 60.0)
	assert_true(p._nitro_turbo_mix > 0.75, "Turbo Overcharge must blend turbo_mix toward 1.0 (molten-gold)")

	p.turbo_time = 0.0
	p.nitro_time = 0.0
	p.tick(1.0 / 60.0)
	assert_true(p._nitro_power > 0.0 and p._nitro_power < 1.0, "Jets ease out on release")
	for i in 12:
		p.tick(1.0 / 60.0)
	assert_true(not p.nitro_flames.visible and not p._nitro_ground_glow.visible, "No idle jets or light left on the road")

	# 2. Overlapping gantry prevention (SpeedCamera + TrafficLight auto-separate >= 45m)
	var tg = _TrafficAndGates.new()
	tg._font_bold = load(GameConfig.FONT_BOLD)
	add_child(tg)
	tg.reset_run()
	tg._spawn_speed_camera(100.0, 70)
	tg._spawn_traffic_light(100.0)
	var sc_z := float(tg.speed_cameras[0].z)
	var tl_z := float(tg.traffic_lights[0].z)
	assert_true(absf(tl_z - sc_z) >= 45.0, "Traffic light and speed camera must never overlap (sep=%.1fm)" % absf(tl_z - sc_z))

	# 3. _is_near_road_event blocks random ramps inside Police Roadblocks & Vice City Slalom Rings
	tg.vice_city_mode = true
	tg.set_vice_scenario("chase", 0.0)
	tg._spawn_police_roadblock(200.0, 1)
	assert_true(tg._is_near_road_event(190.0), "Random ramp near police roadblock must be blocked")
	tg.set_vice_scenario("slalom", 0.0)
	tg._spawn_vice_ring(1, 300.0)
	assert_true(tg._is_near_road_event(298.0), "Random ramp near slalom ring must be blocked")

	# 4. Switching detour -> express clears leftover roadwork obstacles far ahead
	tg.vice_city_mode = false
	tg.reset_run()
	tg.set_road_branch("detour", 0.0)
	assert_true(not tg.obstacles.is_empty(), "Detour branch must spawn roadworks")
	tg.set_road_branch("express", 0.0)
	assert_true(tg.obstacles.is_empty(), "Switching to Express branch must clear far-ahead detour roadworks")

	tg.free()
	p.free()


func _test_v15_polish_all_7() -> void:
	# 1. Vice City removed from main menu modes; old save "vice" migrates to "classic"
	assert_true(not GameConfig.GAME_MODES.has("vice"), "GAME_MODES must not include vice")
	assert_true(GameConfig.GAME_MODES.size() == 2, "GAME_MODES must contain only classic and exam")
	var tmp_m := "user://test_pdd_mode_migrate.json"
	var f := FileAccess.open(tmp_m, FileAccess.WRITE)
	f.store_string(JSON.stringify({"selected_mode": "vice", "unlocked_cars": [0, 7], "selected_car_tier": 7, "total_score": 0}))
	f.close()
	var sd_m = load("res://scripts/drive/drive_save_data.gd").new()
	sd_m.load_data(tmp_m)
	assert_true(sd_m.selected_mode == "classic", "Saved mode 'vice' must migrate to 'classic'")
	assert_true(sd_m.is_car_unlocked(7) and sd_m.selected_car_tier == 7, "Previously owned cars must be preserved regardless of rank")
	assert_true(not sd_m.is_car_rank_met(5), "Rank gate must block unowned higher-tier cars at score 0")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_m))
	sd_m.free()

	# 2. Tuning has 5 levels each and respects TUNING_MAX_LEVEL
	for spec: Dictionary in GameConfig.TUNING_SPECS:
		assert_true((spec.prices as Array).size() == 5, "Tuning track %s must have 5 levels" % String(spec.key))

	# 3. No auto-slowdown on questions; gate distance scales with car speed & reading length; visible objects never vanish
	var p = _PlayerController.new()
	add_child(p)
	p.debug_start_tier = 7
	p.reset_run()
	p.speed = 48.0
	for _i in 60:
		p.tick(1.0 / 60.0)
	assert_true(p.speed >= 45.0, "Cybercar speed must NOT be artificially slowed (got %.1f)" % p.speed)
	var short_q := {"question": "Можно?", "answers": ["Да", "Нет"]}
	var long_q := {
		"question": "В каком случае водитель обязан уступить дорогу пешеходам на нерегулируемом перекрёстке и продолжить движение?",
		"answers": ["Вариант первый с длинным описанием", "Вариант второй с длинным описанием", "Вариант третий", "Вариант четвёртый"],
		"image": "q_test.jpg",
	}
	var short_t: float = _TrafficAndGates.compute_question_answer_time(short_q)
	var long_t: float = _TrafficAndGates.compute_question_answer_time(long_q)
	assert_true(long_t > short_t + 2.5, "Long question with image must get noticeably more time (%.1f vs %.1f)" % [long_t, short_t])
	var dist_mini: float = _TrafficAndGates.compute_question_gate_distance(short_q, 0, 27.0)
	var dist_cyber: float = _TrafficAndGates.compute_question_gate_distance(short_q, 7, 46.0)
	var dist_cyber_long: float = _TrafficAndGates.compute_question_gate_distance(long_q, 7, 46.0)
	assert_true(dist_cyber > dist_mini + 140.0, "Cybercar gate distance must scale well above Mini (%.1f vs %.1f)" % [dist_cyber, dist_mini])
	assert_true(dist_cyber_long > dist_cyber + 80.0, "Longer question must place gate further ahead (%.1f vs %.1f)" % [dist_cyber_long, dist_cyber])
	var tg_q = _TrafficAndGates.new()
	add_child(tg_q)
	tg_q._font_bold = load(GameConfig.FONT_BOLD)
	tg_q.reset_run()
	tg_q._spawn_traffic_car(0, 75.0, "sedan")
	tg_q._spawn_roadwork(1, 95.0)
	var qb_q := QuestionBank.new()
	tg_q.trigger_question_now(p, qb_q)
	assert_true(tg_q.vehicles.size() == 1 and tg_q.obstacles.size() == 1, "Visible cars/obstacles closer than fog horizon must NOT pop out on question trigger")
	tg_q.free()
	p.free()

	# 4. Sound overhaul: all SFX files load, all 5 biome BGM tracks exist (<3 MB, looping) & crossfade/ducking work smoothly
	for key: String in _sound_fx.SFX_FILES:
		var spath: String = _sound_fx.SFX_FILES[key]
		assert_true(ResourceLoader.exists(spath), "Missing SFX WAV file: %s" % spath)
	var req_bgm_biomes: Array[String] = ["summer", "autumn", "winter", "neon_rain", "vice_city"]
	for b_id: String in req_bgm_biomes:
		assert_true(_sound_fx.BGM_TRACKS.has(b_id), "BGM_TRACKS missing biome: %s" % b_id)
		var bpath: String = String(_sound_fx.BGM_TRACKS[b_id])
		assert_true(ResourceLoader.exists(bpath), "Missing looping background beat for %s: %s" % [b_id, bpath])
		var bstream := load(bpath)
		assert_true(bstream is AudioStreamOggVorbis, "BGM %s must load as AudioStreamOggVorbis" % b_id)
		if bstream is AudioStreamOggVorbis:
			assert_true((bstream as AudioStreamOggVorbis).loop, "BGM %s must have loop=true" % b_id)
		var babs := ProjectSettings.globalize_path(bpath)
		var bf := FileAccess.open(babs, FileAccess.READ)
		assert_true(bf != null and bf.get_length() > 100000 and bf.get_length() < 3 * 1024 * 1024, "BGM %s must be between 100 KB and 3 MB" % b_id)
		if bf != null:
			bf.close()
	# Smooth LPF filter-sweep & Vice City tape-stop crossfade state machine checks
	_sound_fx.set_bgm_biome("summer", true)
	assert_true(_sound_fx.get_active_bgm_biome() == "summer" and _sound_fx.get_bgm_xfade() == 1.0, "Immediate BGM switch to summer must finish immediately")
	_sound_fx.set_bgm_biome("autumn")
	assert_true(_sound_fx.get_active_bgm_biome() == "autumn", "Active BGM biome should switch to autumn")
	assert_true(_sound_fx.get_bgm_transition_mode() == "season" and _sound_fx.get_bgm_xfade() < 0.01 and _sound_fx.get_bgm_xfade_duration() >= 2.2, "Seasonal BGM LPF crossfade must start at 0 with >=2.2s duration")
	_sound_fx._update_bgm(0.6)
	_sound_fx._update_bgm(0.6)
	var mid_xfade: float = _sound_fx.get_bgm_xfade()
	assert_true(mid_xfade > 0.30 and mid_xfade < 0.58, "Seasonal LPF crossfade after 1.2s should be mid-transition (got %.2f)" % mid_xfade)
	assert_true(_sound_fx.get_bgm_outgoing_cutoff() < 1800.0, "Outgoing season LPF cutoff should sweep low mid-transition (got %.0f Hz)" % _sound_fx.get_bgm_outgoing_cutoff())
	assert_true(_sound_fx.get_bgm_active_cutoff() < 12000.0, "Incoming season LPF cutoff should still be opening mid-transition (got %.0f Hz)" % _sound_fx.get_bgm_active_cutoff())
	assert_true(is_equal_approx(_sound_fx.get_bgm_outgoing_pitch(), 1.0), "Seasonal crossfade must keep outgoing pitch at 1.0")
	_sound_fx._update_bgm(2.0)
	assert_true(_sound_fx.get_bgm_xfade() >= 0.99 and _sound_fx.get_bgm_active_cutoff() >= 20000.0, "Seasonal LPF crossfade must finish fully open")
	# Vice City Drift Phonk dramatic tape-stop drop
	_sound_fx.set_bgm_biome("vice_city")
	assert_true(_sound_fx.get_bgm_transition_mode() == "vice_in" and _sound_fx.get_bgm_xfade_duration() <= 1.2, "Vice City BGM transition must use brisk vice_in tape-stop mode")
	_sound_fx._update_bgm(0.3)
	assert_true(_sound_fx.get_bgm_outgoing_pitch() < 0.80, "Vice City tape-stop must slow outgoing pitch (got %.2f)" % _sound_fx.get_bgm_outgoing_pitch())
	assert_true(_sound_fx.get_bgm_outgoing_cutoff() < 2500.0, "Vice City tape-stop must sweep outgoing LPF down (got %.0f Hz)" % _sound_fx.get_bgm_outgoing_cutoff())
	_sound_fx._update_bgm(0.8)
	assert_true(_sound_fx.get_bgm_xfade() >= 0.99 and _sound_fx.get_active_bgm_biome() == "vice_city" and _sound_fx.get_bgm_active_cutoff() >= 20000.0, "Vice City Drift Phonk drop must finish cleanly")
	# Returning from Vice City uses vice_out filter sweep
	_sound_fx.set_bgm_biome("autumn")
	assert_true(_sound_fx.get_bgm_transition_mode() == "vice_out", "Returning from Vice City must use vice_out mode")
	_sound_fx._update_bgm(2.0)
	assert_true(_sound_fx.get_bgm_xfade() >= 0.99 and _sound_fx.get_active_bgm_biome() == "autumn", "vice_out return must complete cleanly")
	_sound_fx.set_bgm_biome("summer", true)
	_sound_fx.voice_duck_active = true
	for _i in 20:
		_sound_fx._update_duck_step(0.05)
	assert_true(_sound_fx.get_duck_gain() < 0.45, "Voice ducking must lower background gain (got %.2f)" % _sound_fx.get_duck_gain())
	_sound_fx.voice_duck_active = false
	for _i in 30:
		_sound_fx._update_duck_step(0.05)
	assert_true(_sound_fx.get_duck_gain() > 0.95, "Background gain must recover after voice stops")

	# 4b. Coin anti-spam throttle & gentle pentatonic walk
	_sound_fx._coin_cooldown = 0.0
	_sound_fx._coin_idle_t = 0.0
	_sound_fx._coin_step = 0
	var cp1: float = _sound_fx.consume_coin_sfx_pitch()
	assert_true(cp1 >= 0.90 and cp1 <= 1.05, "First coin pitch should be calm near 1.0 (got %.2f)" % cp1)
	var cp_spam: float = _sound_fx.consume_coin_sfx_pitch()
	assert_true(cp_spam < 0.0, "Immediate back-to-back coin SFX must be throttled")
	_sound_fx._update_coin_sfx_step(0.10)
	var cp2: float = _sound_fx.consume_coin_sfx_pitch()
	assert_true(cp2 > cp1 and cp2 <= 1.30, "Next coin after cooldown must step gently up pentatonic scale (got %.2f)" % cp2)
	_sound_fx._update_coin_sfx_step(0.85)
	assert_true(_sound_fx._coin_step == 0, "Coin pentatonic step must reset after idle gap")

	# 4c. Coin spawn bug fixes: zero coins inside barriers/roadblocks & zero floating coins without ramp
	var tg_c = _TrafficAndGates.new()
	add_child(tg_c)
	tg_c.reset_run()
	assert_true(tg_c._spawn_coin(GameConfig.lane_x(1), 0.9, 98.0), "Ground coin before roadwork spawns")
	assert_true(tg_c._spawn_coin(GameConfig.lane_x(1), 0.9, 100.0), "Ground coin at roadwork spawns before barrier")
	assert_true(tg_c._spawn_coin(GameConfig.lane_x(1), 0.9, 102.0), "Ground coin after roadwork spawns before barrier")
	assert_true(tg_c._spawn_coin(GameConfig.lane_x(2), 0.9, 100.0), "Neighbor lane coin spawns")
	tg_c._spawn_roadwork(1, 100.0)
	var lane1_near := 0
	var lane2_near := 0
	for c_d: Dictionary in tg_c.coins:
		var cn: Node3D = c_d.node
		if is_instance_valid(cn) and absf(cn.position.z - 100.0) <= 5.8:
			if absf(cn.position.x - GameConfig.lane_x(1)) < 1.85:
				lane1_near += 1
			elif absf(cn.position.x - GameConfig.lane_x(2)) < 1.85:
				lane2_near += 1
	assert_true(lane1_near == 0 and lane2_near == 1, "Roadwork must clear lane 1 coins (got %d) and keep neighbor lane (got %d)" % [lane1_near, lane2_near])
	assert_true(not tg_c._spawn_coin(GameConfig.lane_x(1), 0.9, 100.5), "Spawning coin inside roadwork barrier must be blocked")

	tg_c._spawn_police_roadblock(160.0, 1)
	var rb_blocked_coins := 0
	for rb_d: Dictionary in tg_c.police_roadblocks:
		for u_d: Dictionary in rb_d.get("units", []):
			var ul := int(u_d.get("lane", -1))
			var uz := float(rb_d.z) + float(u_d.get("z_off", 0.0))
			assert_true(not tg_c._spawn_coin(GameConfig.lane_x(ul), 0.9, uz), "Spawning coin inside police roadblock unit must be blocked")
			for c_d: Dictionary in tg_c.coins:
				var cn: Node3D = c_d.node
				if is_instance_valid(cn) and cn.position.y <= 1.35 and absf(cn.position.x - GameConfig.lane_x(ul)) < 1.85 and absf(cn.position.z - uz) <= 5.8:
					rb_blocked_coins += 1
	assert_true(rb_blocked_coins == 0, "Police roadblock must contain 0 ground coins inside blocked units")

	var test_rid: int = tg_c._spawn_ramp(2, 220.0)
	for k in 5:
		var arc_t := float(k) / 4.0
		assert_true(tg_c._spawn_coin(GameConfig.lane_x(2), 1.4 + sin(arc_t * PI) * 3.1, 226.0 + float(k) * 5.0, test_rid), "Ramp arc coin %d should spawn" % k)
	tg_c._clear_props_around_event(220.0, 22.0, 14.0)
	var orphan_air := 0
	for c_d: Dictionary in tg_c.coins:
		var cn: Node3D = c_d.node
		if is_instance_valid(cn) and cn.position.y > 1.25:
			orphan_air += 1
	assert_true(orphan_air == 0, "Removing a ramp must remove its airborne arc coins (found %d orphans)" % orphan_air)
	tg_c.free()

	# 5. DebugPanel scroll fix & active zone highlight
	var dp = _DebugPanel.new()
	add_child(dp)
	assert_true(dp._scroll != null and dp._scroll.scroll_deadzone >= 10, "DebugPanel ScrollContainer must set scroll_deadzone >= 10")
	assert_true(dp._car_btns[0].mouse_filter == Control.MOUSE_FILTER_PASS, "DebugPanel buttons inside ScrollContainer must use MOUSE_FILTER_PASS")
	dp.sync_state(0, "", "normal", false, false, false, "bridge")
	assert_true(dp._selected_zone == "bridge" and dp._zone_btns.has("bridge"), "DebugPanel must track and highlight active zone")
	dp.free()

	# 6. Bridge water shader, seasonal boats/balloons, Ferris wheel lights & Tunnel portals
	assert_true(ResourceLoader.exists("res://shaders/drive/bridge_water.gdshader"), "bridge_water.gdshader missing")
	var rw = _RoadWorld.new()
	var env := Environment.new()
	var sun := DirectionalLight3D.new()
	add_child(rw)
	rw.setup(env, sun)
	rw.set_forced_zone("bridge")
	rw.set_forced_biome("summer")
	rw.tick(0.016, 0.0, 0.0)
	assert_true(rw._bridge_boats[0].visible, "Bridge sailboats must be visible in summer")
	assert_true(float(rw._bridge_water_mat.get_shader_parameter("ice_amount")) < 0.1, "Bridge water must not be frozen in summer")
	rw.set_forced_biome("winter")
	rw.tick(0.016, 0.0, 0.0)
	assert_true(not rw._bridge_boats[0].visible, "Bridge sailboats must be hidden in winter")
	assert_true(float(rw._bridge_water_mat.get_shader_parameter("ice_amount")) > 0.9, "Bridge water must freeze into ice in winter")
	rw.set_forced_zone("park")
	rw.tick(0.016, 0.0, 0.0)
	assert_true(not rw._park_balloons[0].visible, "Countryside hot-air balloons must be hidden in winter")
	assert_true(rw._country_turbines[0].visible and rw._country_turbine_beacons[0].visible, "Distant wind turbines and beacons must turn on in winter")
	rw.set_forced_biome("neon_rain")
	rw.tick(0.016, 0.0, 0.0)
	assert_true(not rw._park_balloons[0].visible, "Countryside hot-air balloons must be hidden at night")
	assert_true(rw._country_turbine_beacons[0].visible, "Wind turbine aviation beacons must shine at night")
	# Tunnel portals appear on entry/exit chunk boundaries
	rw.set_forced_biome("summer")
	rw.set_forced_zone("")
	var p_chunk: int = int(GameConfig.ZONE_DISTANCE * 3.0 / GameConfig.CHUNK_LENGTH)
	rw.rebuild_around(float(p_chunk) * GameConfig.CHUNK_LENGTH)
	var p_slot := posmod(p_chunk, rw.TOTAL_CHUNKS)
	assert_true(rw.zone_tunnel_portal_in_nodes[p_slot].visible, "Tunnel entry portal must be visible at tunnel start chunk")
	var last_t_chunk: int = p_chunk + int(GameConfig.ZONE_DISTANCE / GameConfig.CHUNK_LENGTH) - 1
	rw.rebuild_around(float(last_t_chunk) * GameConfig.CHUNK_LENGTH)
	var last_slot := posmod(last_t_chunk, rw.TOTAL_CHUNKS)
	assert_true(rw.zone_tunnel_portal_out_nodes[last_slot].visible, "Tunnel exit portal must be visible at tunnel end chunk")

	# 7. Comprehensive fixes verification (zone order, boats, train, Vice City neon, fork gantry, emergency livery, tunnel clearance)
	assert_true(GameConfig.ROAD_ZONES == ["city", "bridge", "park", "tunnel"], "Natural zone order must be city -> bridge -> park -> tunnel")
	assert_true(GameConfig.ZONE_TITLES["park"] == "Загородная трасса", "Countryside highway title must be updated")
	# Boats: zero flat PrismMesh sails
	var prism_sails := 0
	for b_node: Node3D in rw._bridge_boats:
		if b_node.has_meta("prism_sails"):
			prism_sails += int(b_node.get_meta("prism_sails"))
		else:
			for ch in b_node.find_children("*", "MeshInstance3D", true, false):
				if (ch as MeshInstance3D).mesh is PrismMesh:
					prism_sails += 1
	assert_true(prism_sails == 0, "Bridge boats must use sculpted curved sails/hulls, not PrismMesh rectangles (got %d)" % prism_sails)
	# Bridge abutments visible at bridge ends
	var b_chunk: int = int(GameConfig.ZONE_DISTANCE / GameConfig.CHUNK_LENGTH)
	rw.rebuild_around(float(b_chunk) * GameConfig.CHUNK_LENGTH)
	assert_true(rw.zone_bridge_abutment_in_nodes[posmod(b_chunk, rw.TOTAL_CHUNKS)].visible, "Bridge entry abutment must seal river bank")
	# Tunnel portal event clearance
	var tg_ev = _TrafficAndGates.new()
	tg_ev._font_bold = load(GameConfig.FONT_BOLD)
	add_child(tg_ev)
	tg_ev.zone_resolver = Callable(rw, "zone_at_z")
	assert_true(tg_ev._is_tunnel_or_portal(2700.0, 45.0) and tg_ev._is_tunnel_or_portal(2670.0, 45.0), "Tunnel portal zone must block conflicting traffic lights")
	assert_true(not tg_ev._is_tunnel_or_portal(240.0, 45.0), "Open city road must not trigger tunnel clearance")
	# Emergency livery: zero emissive blue hull contour & single-direction valid tip
	tg_ev._spawn_emergency_vehicle(0, 100.0)
	var ev_node: Node3D = tg_ev.emergency_vehicles[0].node
	var emissive_stripes := 0
	var tip_txt := ""
	for ch in ev_node.find_children("*", "MeshInstance3D", true, false):
		var m := (ch as MeshInstance3D).material_override
		if m is StandardMaterial3D and m.emission_enabled and (ch as MeshInstance3D).mesh is BoxMesh:
			var bm := (ch as MeshInstance3D).mesh as BoxMesh
			if bm.size.z > 1.0:
				emissive_stripes += 1
	for ch in ev_node.find_children("*", "Label3D", true, false):
		tip_txt = (ch as Label3D).text
	assert_true(emissive_stripes == 0, "Emergency livery stripes must be non-emissive (no glowing contour halo)")
	assert_true(tip_txt.ends_with("→") and tip_txt.contains("УСТУПИ") and not tip_txt.contains("←"), "Lane 0 emergency prompt must point strictly right with yield instruction (got '%s')" % tip_txt)
	# Vice City PD SUV: zero emissive side contour
	var pd_d: Dictionary = tg_ev._build_vice_pd_suv("suv")
	var pd_emissive := 0
	for ch in (pd_d.node as Node3D).find_children("*", "MeshInstance3D", true, false):
		var m := (ch as MeshInstance3D).material_override
		if m is StandardMaterial3D and m.emission_enabled and (ch as MeshInstance3D).mesh is BoxMesh:
			if ((ch as MeshInstance3D).mesh as BoxMesh).size.z > 1.0:
				pd_emissive += 1
	assert_true(pd_emissive == 0, "Vice City police SUV livery must have zero emissive side contour")
	(pd_d.node as Node3D).free()
	# Unified fork gate: zero tall translucent wall sheets
	tg_ev._spawn_fork_gate(200.0)
	var fg_node: Node3D = tg_ev.fork_gates[0].node
	var wall_sheets := 0
	for ch in fg_node.find_children("*", "MeshInstance3D", true, false):
		var m := (ch as MeshInstance3D).mesh
		if m is PlaneMesh and (m as PlaneMesh).size.y > 4.0:
			wall_sheets += 1
	assert_true(wall_sheets == 0, "Unified fork gate must have no tall orange/green translucent walls (got %d)" % wall_sheets)
	# Round-2 checks: stationary world-anchored wind turbines, countryside field/plots, boat flybridge pillars
	rw.set_forced_zone("park")
	rw.set_forced_biome("summer")
	rw.rebuild_around(1800.0)
	rw.tick(0.016, 1800.0, 1800.0)
	var tracked_wt: Node3D = null
	var tracked_z := 0.0
	for wt: Node3D in rw._country_turbines:
		if wt.visible and wt.position.z > 1830.0 and wt.position.z < 2050.0:
			tracked_wt = wt
			tracked_z = wt.position.z
			break
	assert_true(tracked_wt != null, "Expected a visible wind turbine ahead in countryside")
	if tracked_wt != null:
		assert_true(absf(tracked_wt.position.x) >= 115.0, "Wind turbines must sit far in the distance (got |x|=%.1f)" % absf(tracked_wt.position.x))
		rw.tick(0.016, 1816.0, 1816.0)
		assert_true(absf(tracked_wt.position.z - tracked_z) < 0.01, "Wind turbine must remain anchored in world Z (was %.2f, now %.2f)" % [tracked_z, tracked_wt.position.z])
	assert_true(rw._country_hill_y(90.0, 15.0, -1.0) <= 0.0, "Right countryside side (-X) must be a flat open plain without hills")
	assert_true(rw._country_hill_y(90.0, 15.0, 1.0) > 4.0, "Left countryside side (+X) must retain rolling hills")
	# Countryside wheat field & fenced homestead plots exist and hide beside tunnel portal
	assert_true(rw.zone_country_field_nodes.size() == rw.TOTAL_CHUNKS and rw.zone_country_plot_nodes.size() == rw.TOTAL_CHUNKS, "Countryside field & homestead plot node arrays must match chunk count")
	rw.set_forced_zone("")
	var mid_c_chunk := int(2160.0 / GameConfig.CHUNK_LENGTH) # even chunk inside countryside
	rw.rebuild_around(float(mid_c_chunk) * GameConfig.CHUNK_LENGTH)
	var mid_c_slot := posmod(mid_c_chunk, rw.TOTAL_CHUNKS)
	assert_true(rw.zone_country_field_nodes[mid_c_slot].visible, "Countryside wheat field must be visible inside park zone")
	var pre_t_chunk := int((GameConfig.ZONE_DISTANCE * 3.0 - GameConfig.CHUNK_LENGTH) / GameConfig.CHUNK_LENGTH)
	rw.rebuild_around(float(pre_t_chunk) * GameConfig.CHUNK_LENGTH)
	var pre_t_slot := posmod(pre_t_chunk, rw.TOTAL_CHUNKS)
	assert_true(not rw.zone_country_field_nodes[pre_t_slot].visible and not rw.zone_country_plot_nodes[pre_t_slot].visible, "Countryside field & plots must hide adjacent to tunnel portal")
	# Boats & Vice City yachts must have vertical flybridge support pillars (no floating canopy!)
	for boat_check: Array in [[rw._bridge_boats[0], "river cruiser 0"], [rw._bridge_boats[2], "river cruiser 2"], [rw._vice_yachts[0], "vice yacht 0"]]:
		var b_node: Node3D = boat_check[0]
		var pillars := int(b_node.get_meta("flybridge_pillars", 0))
		if pillars == 0:
			for ch in b_node.find_children("*", "MeshInstance3D", true, false):
				var mi := ch as MeshInstance3D
				if mi.mesh is BoxMesh:
					var bs := (mi.mesh as BoxMesh).size
					if bs.x < 0.25 and bs.z < 0.25 and bs.y > 0.65:
						pillars += 1
		assert_true(pillars >= 4, "%s must have 4+ flybridge support pillars (got %d)" % [boat_check[1], pillars])
	# Optimization checks: batched ambient train & tunnel portal, hidden palm pool outside Vice City
	assert_true(rw._bridge_train.get_child_count() <= 10, "Bridge express train must be material-batched (got %d)" % rw._bridge_train.get_child_count())
	assert_true(rw.zone_tunnel_portal_in_nodes[0].get_child_count() <= 10, "Tunnel portal must be material-batched (got %d)" % rw.zone_tunnel_portal_in_nodes[0].get_child_count())
	var palm_pool := rw.get_node_or_null("Pool_VicePalms") as MultiMeshInstance3D
	assert_true(palm_pool != null and not palm_pool.visible, "Vice City palm MultiMesh pool must stay hidden outside Vice City")
	# Round-5 checks: deferred SaveData flush, pre-staging streaming budget, smooth zone transitions
	assert_true(GameConfig.CHUNKS_BEHIND == 2 and rw.TOTAL_CHUNKS >= 10, "Behind-camera chunk buffer must keep 2 chunks for safe pre-staging (got %d)" % GameConfig.CHUNKS_BEHIND)
	# SaveData dirty flush on non-completion mission advance
	var prev_dirty: bool = _save_data._dirty
	var prev_missions: Array = _save_data.active_missions.duplicate(true)
	var prev_coins_r5: int = _save_data.total_coins
	var prev_done_cnt: int = _save_data.completed_missions_count
	_save_data._dirty = false
	_save_data.active_missions = [{"id": "tmp_r5", "type": "collect_stars", "title": "tmp", "target": 999, "progress": 0, "reward": 10, "completed": false}]
	var done_r5: Array = _save_data.advance_missions("collect_stars", 1)
	assert_true(done_r5.is_empty() and _save_data._dirty, "Incremental mission progress must defer disk write via _dirty flag")
	_save_data.active_missions = prev_missions
	_save_data.total_coins = prev_coins_r5
	_save_data.completed_missions_count = prev_done_cnt
	_save_data.flush_if_dirty()
	assert_true(not _save_data._dirty, "flush_if_dirty() must clear _dirty flag after persisting")
	_save_data._dirty = prev_dirty
	# Transition bridge -> park (z = 1800): field/plot hidden on entry chunk, hill ramps in smoothly
	rw.set_forced_zone("")
	var entry_p_chunk := int(GameConfig.ZONE_DISTANCE * 2.0 / GameConfig.CHUNK_LENGTH)
	rw.rebuild_around(float(entry_p_chunk) * GameConfig.CHUNK_LENGTH)
	var entry_p_slot := posmod(entry_p_chunk, rw.TOTAL_CHUNKS)
	assert_true(not rw.zone_country_field_nodes[entry_p_slot].visible and not rw.zone_country_plot_nodes[entry_p_slot].visible, "Countryside entry chunk after bridge must keep meadow open (no sharp field cut)")
	assert_true(rw.zone_country_hill_in_nodes[entry_p_slot].visible and not rw.zone_country_hill_mid_nodes[entry_p_slot].visible, "Countryside entry chunk must ramp left hill up smoothly")
	# Transition tunnel -> city (z = 3600): first 38m of city chunk must have ZERO props inside tunnel exit mountain
	var exit_c_chunk := int(GameConfig.ZONE_DISTANCE * 4.0 / GameConfig.CHUNK_LENGTH)
	rw.rebuild_around(float(exit_c_chunk) * GameConfig.CHUNK_LENGTH)
	var exit_c_slot := posmod(exit_c_chunk, rw.TOTAL_CHUNKS)
	var exit_z0 := float(exit_c_chunk) * GameConfig.CHUNK_LENGTH
	var clipped_exit_props := 0
	for p_info: Dictionary in rw.prop_pools.values():
		for item: Array in p_info.placements[exit_c_slot]:
			var xf_item: Transform3D = item[0]
			if xf_item.origin.z < exit_z0 + 38.0:
				clipped_exit_props += 1
	assert_true(clipped_exit_props == 0, "City chunk immediately after tunnel must have 0 props inside 38m exit foothills (got %d)" % clipped_exit_props)
	# Forced-zone ambient isolation: crane must hide in park, wind turbines must hide in bridge
	rw.set_forced_zone("park")
	rw.tick(0.016, 1800.0, 1800.0)
	assert_true(not rw._city_crane.visible, "City crane must stay hidden when forced zone is park")
	rw.set_forced_zone("bridge")
	rw.tick(0.016, 900.0, 900.0)
	assert_true(not rw._country_turbines[0].visible, "Countryside wind turbines must stay hidden when forced zone is bridge")
	rw.set_forced_zone("")
	tg_ev.free()
	rw.free()
	sun.free()
