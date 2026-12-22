extends Node3D

enum GameState { TITLE, PLAYING, PAUSED, GAMEOVER }

const BUFF_POOL := ["nitro_ram", "shield", "magnet"]
const DEBUFF_POOL := ["glitch_invert", "flat_tire", "traffic_surge", "heavy_fog"]

var state := GameState.TITLE

var env: Environment
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var camera: Camera3D

var road_world: RoadWorld
var showroom: GarageShowroom
var player: PlayerController
var traffic: TrafficAndGates
var hud: HudUI
var question_bank: QuestionBank
var in_garage := false
var exam_mode := false
var _last_mission_dist_step := 0

# Run stats
var score := 0.0
var coins_run := 0
var combo := 0
var max_combo := 0
var correct_count := 0
var answered_count := 0
var upgrade_progress := 0
var vice_bonus_time := 0.0
var _vice_total_dur := 0.0
var vice_sprint_mode := false
var _vice_endless := false
var _vice_scenario := "festival"
var _last_vice_scenario := ""
var _vice_mult := 2.0
var _vice_chase_streak := 0
var _vice_sprint_phase := 0
var _branch_id := ""
var _branch_time := 0.0
var _branch_total_dur := 0.0
var _branch_clean := true
var _branch_q_counter := 0
var _branch_next_reward := "express"
var _saved_pre_vice_biome := "summer"
var _stunt_slowmo_t := 0.0
var _pdd_auto_timer := 4.5
var _pdd_penalty_toggle := 0
var mistakes_run: Array[Dictionary] = []

# Camera & juice state
var _cam_shake := 0.0
var _hitstop := 0.0
var _title_orbit := 0.0
var _rng := RandomNumberGenerator.new()

# CLI verification flags
var _cli_auto := false
var _cli_shot := ""
var _cli_wait := 3.0
var _cli_force_question := false
var _cli_biome := ""
var _cli_reels := false
var _cli_showcase := false
var _cli_debug_menu := false
var _cli_show_results := false
var _cli_vice := false
var _cli_night := false
var _cli_stunt := false
var _cli_garage := false
var _cli_garage_tab := ""
var _cli_garage_tier := -1
var _cli_vice_scenario := ""
var _cli_weather := ""
var _cli_branch := ""
var _cli_missions := false
var _cli_event := ""
var _cli_zone := ""
var _cli_mode := ""
var _cli_audit_showcase := false
var _audit_clock := 0.0
var _audit_stage := 0
var _cli_full_showcase := false
var _full_clock := 0.0
var _full_stage := 0
var _cli_shield := false
var _cli_magnet := false
var _cli_promo := ""
var _promo_clock := 0.0
var _promo_stage := 0
var _cli_record_duration := 0.0
var _debug_telemetry := false
var _debug_biome_override := ""
var _exiting := false
var _host_muted := false
var _host_no_haptics := false
var _drive_debug := false
var _session_id := "drive"
var _run_seq := 0
var _completed_runs: Array[Dictionary] = []
var _shared_voice: SharedQuestionVoice
var _voice_clip := ""
var _voice_question_text := ""
var _voice_paused := false
var _record_elapsed := 0.0
var _shot_elapsed := 0.0
var _shot_taken := false
var _auto_lane_cd := 0.0
var _force_q_pending := false
var _force_q_timer := 0.0
var _showcase_clock := 0.0
var _showcase_stage := 0
var _showcase_want_wrong := false
var _showcase_next_buff := ""
var _showcase_next_debuff := ""


func _ready() -> void:
	_rng.randomize()
	var user_args := Host.user_args()
	Host.begin_events()
	Ui.configure_theme(user_args)
	var loader := Loader.attach(self)
	SaveData.ensure_loaded()
	_parse_cli_args(user_args)
	SoundFX.activate(_host_muted, _host_no_haptics)
	_setup_scene_nodes()
	_connect_signals()
	if SharedQuestionVoice.supported():
		_shared_voice = SharedQuestionVoice.new()
		_shared_voice.acknowledged.connect(_on_shared_voice_ack)
		add_child(_shared_voice)
	_apply_safe_insets()
	Ui.watch_insets(hud, _apply_safe_insets)
	if _drive_debug:
		hud.set_debug_mode_active(true)

	if _cli_reels:
		SaveData.reels_mode = true
		hud.set_reels_mode(true)
	if not _cli_biome.is_empty():
		_debug_biome_override = _cli_biome
		road_world.set_forced_biome(_cli_biome)
	if not _cli_zone.is_empty():
		road_world.set_forced_zone(_cli_zone)
	if not _cli_weather.is_empty():
		road_world.set_forced_weather(_cli_weather)
	if not _cli_mode.is_empty():
		SaveData.set_selected_mode(_cli_mode)

	if _cli_debug_menu:
		hud.open_debug_panel()
		_sync_debug_panel()
	elif _cli_garage:
		hud.open_garage(_cli_garage_tab)
		if _cli_garage_tier >= 0:
			hud._preview_tier = clampi(_cli_garage_tier, 0, GameConfig.CAR_TIERS.size() - 1)
			showroom.set_preview(hud._preview_tier, SaveData.get_active_skin(), false)
			hud._refresh_garage_content()
			_update_camera(1.0)
	elif _cli_missions:
		hud.open_missions()
	elif _cli_show_results:
		state = GameState.GAMEOVER
		var demo_bd := {
			"is_new_record": true, "stars_road": 145, "stars_from_score": 40,
			"rank_up_stars": 60, "extra_bonus_stars": 0, "total_stars_gained": 245,
		}
		hud.show_gameover(4850, true, 1240, 145, 7, 8, 5, GameConfig.get_drive_level_title(4), [], demo_bd)
	elif not _cli_branch.is_empty():
		start_run()
		player.god_mode = true
		_start_road_branch(_cli_branch)
	elif not _cli_event.is_empty():
		start_run()
		player.god_mode = true
		if _cli_event == "camera":
			player.add_turbo_charge(0.65)
		elif _cli_event == "puddle":
			road_world.set_forced_weather("summer_rain")
		elif _cli_event == "ice":
			road_world.set_forced_biome("winter")
			road_world.set_forced_weather("frost_sun")
		traffic.spawn_debug_event(_cli_event, player.position.z, player.lane)
	elif _cli_vice:
		start_run()
		_enter_vice_city(true, -1.0, _cli_vice_scenario)
		if not _cli_vice_scenario.is_empty():
			traffic.spawn_debug_vice_demo(_cli_vice_scenario, player.position.z, player.lane)
	elif _cli_stunt:
		start_run()
		player.grant_buff("nitro_ram")
		player.trigger_jump()
	elif _cli_shield:
		start_run()
		player.set_tier(3, false)
		player.grant_buff("shield")
	elif _cli_magnet:
		start_run()
		player.set_tier(3, false)
		player.grant_buff("magnet")
	elif _cli_night:
		start_run()
		road_world.set_forced_biome("neon_rain")
	elif not _cli_promo.is_empty():
		_setup_promo_clip(_cli_promo)
	elif (_cli_auto or _cli_force_question) and not _cli_showcase:
		start_run()
	call_deferred("_finish_boot", loader)


func _finish_boot(loader: Loader) -> void:
	if not is_inside_tree() or _exiting:
		return
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		if not is_inside_tree() or _exiting:
			return
	loader.dismiss()


func _apply_safe_insets() -> void:
	if hud == null or not is_inside_tree():
		return
	var safe := Ui.insets(get_viewport())
	hud.apply_insets(float(safe.get("top", 0.0)), float(safe.get("bottom", 0.0)))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not _exiting:
		if hud != null and hud.debug_panel != null and hud.debug_panel.visible:
			hud.debug_panel.visible = false
		elif hud != null and hud.mistakes_overlay != null and hud.mistakes_overlay.visible:
			hud.mistakes_overlay.visible = false
		elif hud != null and hud.missions_overlay != null and hud.missions_overlay.visible:
			hud.missions_overlay.visible = false
		elif in_garage and hud != null:
			hud.close_garage()
		elif state == GameState.PLAYING:
			toggle_pause()
		elif state == GameState.PAUSED or state == GameState.GAMEOVER:
			go_to_title()
		else:
			_on_exit()


func _build_summary() -> Dictionary:
	return {
		"game": "drive",
		"runs": _completed_runs.duplicate(true),
		"best_score": SaveData.best_score,
	}


func _on_exit() -> void:
	if _exiting:
		return
	_exiting = true
	if state == GameState.PLAYING or state == GameState.PAUSED:
		if answered_count > 0 or int(score) > 0:
			_run_seq += 1
			var dist_i := int(player.distance_m) if player != null else 0
			_completed_runs.append({
				"id": "%s:%d" % [_session_id, _run_seq],
				"score": int(score),
				"solved": correct_count,
				"wrong": maxi(0, answered_count - correct_count),
				"combo": max_combo,
				"distance_m": dist_i,
				"mileage_mm": dist_i * 1000,
			})
	_stop_question_voice()
	SoundFX.deactivate()
	Host.exit(_build_summary(), get_tree())


func _play_question_voice(q: Dictionary) -> void:
	if not SoundFX.is_sound_active() or not SaveData.voice_enabled:
		return
	var qid := String(q.get("id", ""))
	_voice_question_text = String(q.get("question", ""))
	if _shared_voice != null and qid.length() == 32:
		_voice_clip = qid
		_voice_paused = false
		_shared_voice.apply(qid, "drive:%s" % _run_seq, false, 1.0)
	else:
		var audio := question_bank.get_audio(qid)
		SoundFX.play_voice(audio, _voice_question_text)


func _on_shared_voice_ack(data: Dictionary) -> void:
	if _exiting or _voice_clip.is_empty() or _voice_paused or not SoundFX.is_sound_active() or not SaveData.voice_enabled:
		return
	if not bool(data.get("ok", false)):
		var audio := question_bank.get_audio(_voice_clip)
		SoundFX.play_voice(audio, _voice_question_text)


func _stop_question_voice() -> void:
	if _shared_voice != null and not _voice_clip.is_empty():
		_shared_voice.apply("", "drive:%s" % _run_seq, false, 1.0)
		_voice_clip = ""
		_voice_paused = false
	_voice_question_text = ""
	SoundFX.stop_voice()


func _parse_cli_args(args: Array = []) -> void:
	if args.is_empty():
		args = Host.user_args()
	for raw_arg in args:
		var arg := str(raw_arg)
		if arg == "--mute":
			_host_muted = true
		elif arg == "--no-haptics":
			_host_no_haptics = true
		elif arg == "--drive-debug":
			_drive_debug = true
		elif arg.begins_with("--session-id="):
			var sid := arg.trim_prefix("--session-id=")
			if not sid.is_empty():
				_session_id = sid
		elif arg == "--auto":
			_cli_auto = true
		elif arg == "--force-question":
			_cli_force_question = true
		elif arg == "--reels":
			_cli_reels = true
		elif arg == "--showcase":
			_cli_showcase = true
			_cli_auto = true
		elif arg == "--audit-showcase":
			_cli_audit_showcase = true
		elif arg == "--full-showcase":
			_cli_full_showcase = true
		elif arg == "--debug-menu":
			_cli_debug_menu = true
		elif arg == "--show-results":
			_cli_show_results = true
		elif arg == "--vice-city":
			_cli_vice = true
		elif arg == "--night":
			_cli_night = true
		elif arg == "--stunt-demo":
			_cli_stunt = true
		elif arg == "--garage":
			_cli_garage = true
		elif arg.begins_with("--garage-tab="):
			_cli_garage = true
			_cli_garage_tab = arg.substr(13)
		elif arg.begins_with("--garage-tier="):
			_cli_garage = true
			_cli_garage_tier = clampi(int(arg.substr(14)), 0, GameConfig.CAR_TIERS.size() - 1)
		elif arg.begins_with("--vice-scenario="):
			_cli_vice = true
			_cli_vice_scenario = arg.substr(16)
		elif arg.begins_with("--weather="):
			_cli_weather = arg.substr(10)
		elif arg.begins_with("--branch="):
			_cli_branch = arg.substr(9)
		elif arg == "--missions":
			_cli_missions = true
		elif arg.begins_with("--event="):
			_cli_event = arg.substr(8)
		elif arg.begins_with("--zone="):
			_cli_zone = arg.substr(7)
		elif arg.begins_with("--mode="):
			var m := arg.substr(7)
			if m != "drive":
				_cli_mode = m
		elif arg == "--shield-demo":
			_cli_shield = true
		elif arg == "--magnet-demo":
			_cli_magnet = true
		elif arg.begins_with("--promo="):
			_cli_promo = arg.substr(8)
		elif arg.begins_with("--record-duration="):
			_cli_record_duration = maxf(1.0, float(arg.substr(18)))
		elif arg.begins_with("--shot="):
			_cli_shot = arg.substr(7)
		elif arg.begins_with("--wait="):
			_cli_wait = maxf(0.2, float(arg.substr(7)))
		elif arg.begins_with("--biome="):
			_cli_biome = arg.substr(8)


func _setup_scene_nodes() -> void:
	env = Environment.new()
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-64.0, 28.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.45
	sun.directional_shadow_max_distance = 110.0
	sun.shadow_blur = 1.25
	sun.shadow_bias = 0.025
	add_child(sun)

	camera = Camera3D.new()
	camera.fov = 64.0
	camera.near = 0.4
	camera.far = 760.0
	add_child(camera)

	question_bank = QuestionBank.new()

	road_world = RoadWorld.new()
	road_world.name = "RoadWorld"
	add_child(road_world)
	road_world.setup(env, sun, _cli_biome if not _cli_biome.is_empty() else "summer")

	showroom = GarageShowroom.new()
	showroom.name = "GarageShowroom"
	add_child(showroom)

	player = PlayerController.new()
	player.name = "Player"
	add_child(player)

	traffic = TrafficAndGates.new()
	traffic.name = "TrafficAndGates"
	add_child(traffic)

	hud = HudUI.new()
	hud.name = "HudUI"
	add_child(hud)
	hud.set_question_bank(question_bank)

	_update_camera(1.0)


func _connect_signals() -> void:
	# HUD
	hud.start_requested.connect(start_run)
	hud.restart_requested.connect(start_run)
	hud.pause_requested.connect(toggle_pause)
	hud.resume_requested.connect(toggle_pause)
	hud.exit_to_menu_requested.connect(go_to_title)
	hud.exit_to_app_requested.connect(_on_exit)
	hud.skin_selected.connect(func(sid: String): player.apply_skin(GameConfig.get_skin(sid)))
	hud.car_selected.connect(func(tier: int): player.set_tier(tier, true))
	hud.tuning_bought.connect(func(_key: String): hud._refresh_title_toggles())
	hud.garage_opened.connect(func():
		in_garage = true
		showroom.visible = true
		showroom.reset_spin()
		showroom.set_preview(SaveData.selected_car_tier, SaveData.get_active_skin(), false)
		road_world.set_showroom_mode(true)
		_update_camera(1.0)
	)
	hud.garage_closed.connect(func():
		in_garage = false
		showroom.visible = false
		road_world.set_showroom_mode(false)
		if state == GameState.GAMEOVER:
			go_to_title()
		else:
			_update_camera(1.0)
	)
	hud.garage_preview_changed.connect(func(tier: int, sid: String):
		showroom.set_preview(tier, GameConfig.get_skin(sid), true)
	)
	hud.garage_dragged.connect(func(dx: float):
		showroom.rotate_by_drag(dx)
	)
	hud.turbo_button_pressed.connect(func():
		player.try_activate_turbo()
	)
	hud.brake_button_pressed.connect(func():
		player.trigger_brake(1.25)
	)
	hud.vice_mode_requested.connect(func():
		start_run()
		vice_sprint_mode = true
		_enter_vice_city(false, GameConfig.VICE_SPRINT_DURATION)
	)
	hud.debug_unlocked.connect(_sync_debug_panel)

	# Secret Debug Panel
	if hud.debug_panel != null:
		hud.debug_panel.car_tier_selected.connect(func(tier: int):
			player.debug_start_tier = tier
			player.set_tier(tier, true)
		)
		hud.debug_panel.skin_selected.connect(func(sid: String):
			SaveData.selected_skin = sid
			player.apply_skin(GameConfig.get_skin(sid))
		)
		hud.debug_panel.coins_added.connect(func(amount: int):
			SaveData.add_coins(amount)
			hud._refresh_title_toggles()
		)
		hud.debug_panel.all_skins_unlocked.connect(func():
			SaveData.unlock_all_skins()
			SaveData.unlock_all_cars()
			SaveData.unlock_vice_city()
			hud._refresh_title_toggles()
		)
		hud.debug_panel.progress_reset.connect(func():
			SaveData.reset_progress()
			player.debug_start_tier = -1
			player.set_tier(0, false)
			player.apply_skin(SaveData.get_active_skin())
			hud._refresh_title_toggles()
			_sync_debug_panel()
		)
		hud.debug_panel.biome_selected.connect(func(bid: String):
			_debug_biome_override = bid
			road_world.set_forced_biome(bid)
			if bid.is_empty():
				road_world.set_biome("summer", true)
		)
		hud.debug_panel.weather_selected.connect(func(wid: String):
			road_world.set_forced_weather(wid)
		)
		hud.debug_panel.density_selected.connect(func(mode: String):
			traffic.traffic_density_mode = mode
		)
		hud.debug_panel.god_mode_toggled.connect(func(on: bool):
			player.god_mode = on
		)
		hud.debug_panel.autopilot_toggled.connect(func(on: bool):
			_cli_auto = on
		)
		hud.debug_panel.telemetry_toggled.connect(func(on: bool):
			_debug_telemetry = on
			hud.set_telemetry_visible(on)
		)
		hud.debug_panel.scenario_requested.connect(_launch_debug_scenario)
		hud.debug_panel.zone_selected.connect(func(zid: String):
			road_world.set_forced_zone(zid)
			if zid.is_empty():
				road_world.set_zone("city", true)
		)

	# Player
	player.hp_changed.connect(func(_hp: int, _max_hp: int):
		if _hp < _max_hp:
			if _branch_id == "detour":
				_branch_clean = false
			hud.trigger_damage_flash()
			_cam_shake = maxf(_cam_shake, 0.75)
	)
	player.tier_changed.connect(func(_tier: int, cname: String, evolved: bool):
		if state != GameState.PLAYING:
			return
		if evolved:
			hud.spawn_popup("Улучшение: %s" % cname, GameConfig.ACCENT, 13)
		else:
			hud.spawn_popup("Снижение уровня: %s" % cname, GameConfig.RED, 13)
	)
	player.jump_started.connect(func():
		score += 150.0 * _score_multiplier()
		player.add_turbo_charge(0.25)
		if not player.is_doing_stunt():
			hud.spawn_popup("Прыжок · +150", GameConfig.ACCENT, 13)
	)
	player.turbo_activated.connect(func(_dur: float):
		_cam_shake = maxf(_cam_shake, 0.35)
		hud.spawn_popup("Турбо-рывок!", GameConfig.GOLD, 14)
		_advance_mission("use_turbo", 1)
	)
	player.turbo_ready.connect(func():
		hud.spawn_popup("Турбо готово · свайп ↑ или Пробел!", GameConfig.GOLD, 13)
		_show_first_hint("turbo_ready", "Турбо заряжено! Жмите «ТУРБО ↑» или свайп вверх")
	)
	player.drive_level_changed.connect(func(lvl: int, title: String, mult: float):
		hud.spawn_popup("Драйв %d: %s (×%s)" % [lvl, title, str(snappedf(mult, 0.05))], GameConfig.GOLD, 13)
	)
	player.stunt_started.connect(func(_sid: String, title_ru: String, bonus: int):
		score += float(bonus) * _score_multiplier()
		_stunt_slowmo_t = 0.55
		_cam_shake = maxf(_cam_shake, 0.32)
		hud.spawn_popup("%s · +%d" % [title_ru, bonus], GameConfig.GOLD, 14)
	)
	player.stunt_landed.connect(func(was_stunt: bool):
		_cam_shake = maxf(_cam_shake, 0.58 if was_stunt else 0.22)
	)
	player.debuff_activated.connect(func(kind: String, _dur: float):
		if kind == "flat_tire":
			_cam_shake = maxf(_cam_shake, 0.95)
		elif kind == "glitch_invert":
			_cam_shake = maxf(_cam_shake, 0.55)
		elif kind == "heavy_fog":
			road_world.trigger_lightning()
	)
	player.player_died.connect(_on_player_died)

	# Road biomes & dynamic weather
	road_world.biome_changed.connect(func(_id: String, title_ru: String):
		if state == GameState.PLAYING:
			hud.show_biome_toast(title_ru)
	)
	road_world.weather_changed.connect(func(_wid: String, title_ru: String):
		if state == GameState.PLAYING:
			hud.show_biome_toast(title_ru)
	)
	road_world.zone_changed.connect(func(_zid: String, title_ru: String):
		if state == GameState.PLAYING:
			hud.show_biome_toast(title_ru)
	)

	# Traffic & PDD Gates
	traffic.coin_collected.connect(func(amount: int):
		var vice_m := _vice_mult if _is_in_vice_city() else 1.0
		var branch_m := float(GameConfig.ROAD_BRANCH_META.get(_branch_id, {}).get("star_mult", 1.0)) if not _branch_id.is_empty() else 1.0
		var gained := maxi(1, roundi(float(amount) * vice_m * branch_m * player.get_star_multiplier()))
		coins_run += gained
		score += 25.0 * vice_m * branch_m * _score_multiplier()
		player.add_turbo_charge(0.04)
		_advance_mission("collect_stars", gained)
		SoundFX.play_event("coin", clampf(0.95 + float(combo) * 0.05, 0.95, 1.4))
	)
	traffic.powerup_collected.connect(func(kind: String):
		player.grant_buff(kind)
		var p_msg := "Бонус: нитро-таран"
		match kind:
			"shield": p_msg = "Бонус: энергощит"
			"magnet": p_msg = "Бонус: магнит ★"
		hud.spawn_popup(p_msg, GameConfig.ACCENT, 13)
	)
	traffic.speed_camera_approaching.connect(func(limit_kmh: int, _dist: float, cur_kmh: int):
		var ok := cur_kmh <= limit_kmh + 6
		var txt := "Камера · скорость в норме!" if ok else "Камера · сбросьте до %d (свайп ↓)" % limit_kmh
		hud.show_event_banner(str(limit_kmh), GameConfig.GREEN if ok else GameConfig.RED, txt, 0.35)
		_show_first_hint("speed_camera", "Камера скорости: нажмите «Тормоз ↓» или свайп вниз")
	)
	traffic.speed_camera_resolved.connect(func(passed: bool, limit_kmh: int):
		if passed:
			coins_run += 15
			score += 250.0 * _score_multiplier()
			player.add_turbo_charge(0.18)
			SoundFX.play_event("camera_ok")
			hud.spawn_popup("Лимит %d соблюдён · +15 ★" % limit_kmh, GameConfig.GREEN, 13)
			_advance_mission("speed_camera", 1)
		else:
			score = maxf(0.0, score - 120.0)
			SoundFX.play_event("camera_flash")
			hud.spawn_popup("Превышение %d км/ч · -120 очков" % limit_kmh, GameConfig.RED, 13)
	)
	traffic.emergency_approaching.connect(func(lane_idx: int, _dist: float):
		var txt := "Уступите полосу спецтранспорту!" if player.lane == lane_idx else "Отлично, полоса свободна!"
		hud.show_event_banner("!", GameConfig.RED if player.lane == lane_idx else GameConfig.GREEN, txt, 0.35)
		_show_first_hint("emergency", "Спецтранспорт с мигалкой: освободите полосу за бонус ★")
	)
	traffic.emergency_yielded.connect(func():
		coins_run += 20
		score += 300.0 * _score_multiplier()
		SoundFX.play_event("camera_ok")
		hud.spawn_popup("Пропустили спецтранспорт · +20 ★", GameConfig.GREEN, 13)
		_advance_mission("yield_emergency", 1)
	)
	traffic.bus_lane_approaching.connect(func(in_bus_lane: bool):
		if in_bus_lane:
			hud.show_event_banner("A", GameConfig.ACCENT, "Впереди полоса А · уйдите влево!", 0.45)
	)
	traffic.bus_lane_warning.connect(func(inside: bool):
		if inside:
			hud.show_event_banner("A", GameConfig.RED, "Полоса А — только для автобусов!", 1.2)
	)
	traffic.bus_lane_passed.connect(func(clean: bool):
		if clean:
			coins_run += 10
			score += 120.0
			hud.spawn_popup("Полоса А соблюдена · +10 ★", GameConfig.GREEN, 13)
			_advance_mission("bus_lane_clean", 1)
	)
	traffic.fork_chosen.connect(func(kind: String, title_ru: String):
		var popup_txt := title_ru
		if kind == "shield":
			player.grant_buff("shield")
		elif kind == "magnet":
			player.grant_buff("magnet")
		elif kind == "heal":
			if not player.heal_one():
				coins_run += 25
				popup_txt = "Полное здоровье · +25 ★"
		hud.spawn_popup(popup_txt, GameConfig.GOLD if kind == "risk" else GameConfig.ACCENT, 13)
		_advance_mission("fork_choose", 1)
	)
	traffic.puddle_hit.connect(func(is_ice: bool):
		hud.trigger_splash_fx(is_ice)
		hud.spawn_popup("Гололёд! Скользко" if is_ice else "Аквапланирование!", GameConfig.ACCENT, 12)
	)
	traffic.traffic_light_approaching.connect(func(phase: String, sec_left: int, _dist: float):
		match phase:
			"red":
				hud.show_event_banner(str(maxi(1, sec_left)), GameConfig.RED, "Светофор · притормозите (свайп ↓)", 0.35)
				_show_first_hint("traffic_light", "Притормозите на красный, чтобы поймать Зелёную волну!")
			"yellow":
				hud.show_event_banner("!", GameConfig.GOLD, "Светофор · готовимся к зелёному", 0.35)
			"green":
				hud.show_event_banner("●", GameConfig.GREEN, "Зелёный свет · можно ехать!", 0.35)
	)
	traffic.traffic_light_resolved.connect(func(green: bool):
		if green:
			coins_run += 15
			score += 250.0 * _score_multiplier()
			player.add_turbo_charge(0.25)
			SoundFX.play_event("camera_ok")
			hud.spawn_popup("Зелёная волна · +15 ★", GameConfig.GREEN, 13)
			_advance_mission("green_wave", 1)
		else:
			SoundFX.play_event("wrong")
			hud.spawn_popup("Красный свет · -120 очков", GameConfig.RED, 13)
			score = maxf(0.0, score - 120.0)
	)
	traffic.vice_portal_collected.connect(func():
		_enter_vice_city(false)
	)
	traffic.vice_ring_passed.connect(func(streak: int):
		_vice_mult = minf(4.0, 2.0 + float(streak) * 0.5)
		var bonus_s := roundi(10.0 * _vice_mult * 0.5)
		coins_run += bonus_s
		score += 180.0 * _vice_mult
		player.add_turbo_charge(0.22)
		SoundFX.play_event("slalom_ring", 1.0 + float(mini(streak, 6)) * 0.08)
		hud.spawn_popup("Неоновое кольцо · ×%s ★" % str(snappedf(_vice_mult, 0.5)), Color("#00C4B4"), 13)
	)
	traffic.vice_ring_missed.connect(func():
		_vice_mult = 2.0
	)
	traffic.chase_roadblock_cleared.connect(func(smashed: bool):
		_vice_chase_streak += 1
		_vice_mult = minf(4.0, 2.0 + float(_vice_chase_streak) * 0.5)
		var reward := 40 if smashed else 30
		coins_run += reward
		score += float(reward * 10)
		player.add_turbo_charge(0.28)
		SoundFX.play_event("camera_ok" if not smashed else "evolve", 1.1)
		hud.spawn_popup(("Прорыв блокпоста! +%d ★" if smashed else "Отрыв от погони! +%d ★") % reward, GameConfig.GOLD, 13)
	)
	traffic.chase_roadblock_bumped.connect(func():
		_vice_chase_streak = 0
		_vice_mult = 2.0
		_cam_shake = maxf(_cam_shake, 0.72)
		SoundFX.play_event("roadblock_bump")
		hud.spawn_popup("Блокпост! Скорость снижена", GameConfig.RED, 13)
	)
	traffic.chase_spotlight_caught.connect(func():
		_cam_shake = maxf(_cam_shake, 0.35)
		SoundFX.play_event("siren_chirp")
		hud.spawn_popup("В луче вертолёта! Меняйте полосу!", GameConfig.RED, 13)
	)
	traffic.heart_collected.connect(func():
		if player.heal_one():
			hud.spawn_popup("+1 жизнь", GameConfig.GREEN, 13)
		else:
			score += 200.0
			hud.spawn_popup("Бонус +200", GameConfig.GREEN, 13)
	)
	traffic.near_miss.connect(func(bonus: int):
		score += float(bonus) * _score_multiplier()
		player.trigger_near_miss_kick()
		hud.spawn_popup("Близко · +%d" % bonus, GameConfig.GOLD, 13)
		_cam_shake = maxf(_cam_shake, 0.22)
		_advance_mission("near_miss", 1)
	)
	traffic.traffic_smashed.connect(func(bonus: int):
		score += float(bonus) * _score_multiplier()
		_hitstop = 0.045
		_cam_shake = maxf(_cam_shake, 0.55)
		if _is_in_vice_city():
			coins_run += 5
			hud.spawn_popup("Неон-таран · +5 ★", Color("#FF4FA3"), 13)
		else:
			hud.spawn_popup("Таран · +%d" % bonus, GameConfig.ACCENT, 13)
	)
	traffic.capsule_collected.connect(_on_capsule_collected)
	traffic.question_resolved.connect(_on_question_resolved)
	traffic.question_cancelled.connect(hud.hide_question)


func _sync_debug_panel() -> void:
	if hud != null and hud.debug_panel != null:
		hud.debug_panel.sync_state(
			player.car_tier,
			_debug_biome_override,
			traffic.traffic_density_mode,
			player.god_mode,
			_cli_auto,
			_debug_telemetry
		)


func _launch_debug_scenario(kind: String) -> void:
	start_run()
	match kind:
		"question":
			traffic.trigger_question_now(player, question_bank, 82.0)
		"vice_city":
			_enter_vice_city(true)
		"vice_festival":
			_enter_vice_city(true, -1.0, "festival")
		"vice_slalom":
			_enter_vice_city(true, -1.0, "slalom")
			traffic.spawn_debug_vice_demo("slalom", player.position.z, player.lane)
		"vice_chase":
			_enter_vice_city(true, -1.0, "chase")
			traffic.spawn_debug_vice_demo("chase", player.position.z, player.lane)
		"nitro_ramp":
			player.grant_buff("nitro_ram")
			traffic.spawn_demo_nitro_ramp(player.position.z, player.lane)
		"flat_tire", "glitch_invert", "heavy_fog":
			player.apply_debuff(kind)
		"traffic_surge":
			player.apply_debuff("traffic_surge")
			traffic.trigger_traffic_surge()
		"nitro_ram", "shield", "magnet":
			player.grant_buff(kind)
		"camera", "emergency", "bus_lane", "fork", "light", "puddle", "ice", "powerup":
			if kind == "puddle":
				road_world.set_forced_weather("summer_rain")
			elif kind == "ice":
				road_world.set_forced_biome("winter")
				road_world.set_forced_weather("frost_sun")
			traffic.spawn_debug_event(kind, player.position.z, player.lane)
		"branch_express":
			_start_road_branch("express")
		"branch_detour":
			_start_road_branch("detour")


func _start_road_branch(branch_id: String) -> void:
	if _is_in_vice_city() or not GameConfig.ROAD_BRANCH_META.has(branch_id):
		return
	if not _branch_id.is_empty():
		_end_road_branch(false)
	var meta: Dictionary = GameConfig.ROAD_BRANCH_META[branch_id]
	_branch_id = branch_id
	_branch_total_dur = float(meta.get("dur", 12.0))
	_branch_time = _branch_total_dur
	_branch_clean = true
	player.express_branch_active = branch_id == "express"
	traffic.set_road_branch(branch_id, player.position.z)
	hud.update_branch_banner(true, _branch_time, _branch_total_dur, _branch_id)
	hud.spawn_popup("%s · %s" % [String(meta.short), String(meta.desc)], Color(String(meta.color)), 13)
	SoundFX.play_event("evolve" if branch_id != "detour" else "siren_chirp", 1.05)


func _end_road_branch(award_detour: bool = true) -> void:
	if _branch_id.is_empty():
		return
	var was_id := _branch_id
	var was_clean := _branch_clean
	_branch_id = ""
	_branch_time = 0.0
	_branch_total_dur = 0.0
	player.express_branch_active = false
	traffic.set_road_branch("", player.position.z)
	hud.update_branch_banner(false, 0.0, 1.0, "")
	if award_detour and was_id == "detour" and was_clean:
		coins_run += 25
		score += 250.0 * _score_multiplier()
		SoundFX.play_event("camera_ok")
		hud.spawn_popup("Чистый объезд · +25 ★", GameConfig.GREEN, 13)


func _advance_mission(event_type: String, amount: int = 1) -> void:
	var done_list := SaveData.advance_missions(event_type, amount)
	for m: Dictionary in done_list:
		SoundFX.play_event("mission_done")
		hud.spawn_popup("Задание выполнено! +%d ★" % int(m.get("reward", 40)), GameConfig.GREEN, 13)


func _show_first_hint(hint_id: String, text: String) -> void:
	if SaveData.mark_hint_seen(hint_id):
		hud.show_hint(text, 3.0)


func _is_in_vice_city() -> bool:
	return _vice_endless or vice_bonus_time > 0.0


func _enter_vice_city(endless: bool, custom_dur: float = -1.0, forced_scenario: String = "") -> void:
	SaveData.unlock_vice_city()
	if not _is_in_vice_city():
		_saved_pre_vice_biome = road_world.current_biome
	_vice_endless = endless
	var dur := GameConfig.VICE_BONUS_DURATION if custom_dur <= 0.0 else custom_dur
	_vice_total_dur = 0.0 if endless else dur
	vice_bonus_time = 0.0 if endless else dur

	# Clear all leftover debuffs, fog storm, road branch, flat tire SFX & forced zones (e.g. bridge/tunnel)!
	_end_road_branch(false)
	player.clear_debuffs()
	road_world.set_fog_debuff(false)
	SoundFX.flat_tire_active = false
	road_world.set_forced_zone("")
	road_world.set_forced_biome("vice_city")
	road_world.rebuild_around(player.position.z)

	# Ensure zero leftover PDD capsules, gates, events, or roadworks carry into Vice City!
	if hud.question_panel != null:
		hud.question_panel.visible = false
	traffic.clear_for_vice_city(player.position.z)
	traffic.vice_city_mode = true
	player.vice_city_boost = true
	SoundFX.vice_city_active = true
	SoundFX.play_event("portal")

	# Pick scenario: forced -> sprint starts at festival -> rotating without immediate repeat!
	if not forced_scenario.is_empty() and forced_scenario in GameConfig.VICE_SCENARIOS:
		_vice_scenario = forced_scenario
	elif vice_sprint_mode:
		_vice_scenario = "festival"
	else:
		var pool: Array[String] = []
		for s: String in GameConfig.VICE_SCENARIOS:
			if s != _last_vice_scenario:
				pool.append(s)
		_vice_scenario = pool[_rng.randi() % pool.size()]
	_last_vice_scenario = _vice_scenario
	_vice_mult = 2.0
	_vice_chase_streak = 0
	_vice_sprint_phase = 0
	traffic.set_vice_scenario(_vice_scenario, player.position.z)
	road_world.set_vice_chase_active(_vice_scenario == "chase")

	var meta: Dictionary = GameConfig.VICE_SCENARIO_META.get(_vice_scenario, GameConfig.VICE_SCENARIO_META.festival)
	hud.update_vice_banner(true, vice_bonus_time, _vice_total_dur, _vice_scenario, _vice_mult)
	hud.spawn_popup("%s · %s" % [String(meta.short), String(meta.hint)], Color(String(meta.color)), 13)
	if _vice_scenario == "chase":
		SoundFX.play_event("siren_chirp")


func _exit_vice_city() -> void:
	if vice_sprint_mode:
		vice_sprint_mode = false
		_vice_endless = false
		vice_bonus_time = 0.0
		_vice_total_dur = 0.0
		_vice_mult = 2.0
		traffic.vice_city_mode = false
		traffic.set_vice_scenario("festival", player.position.z)
		road_world.set_vice_chase_active(false)
		player.vice_city_boost = false
		SoundFX.vice_city_active = false
		SoundFX.driving_active = false
		state = GameState.GAMEOVER
		_complete_run_gameover(50, "Vice City: Финиш!")
		return
	_vice_endless = false
	vice_bonus_time = 0.0
	_vice_total_dur = 0.0
	_vice_mult = 2.0
	traffic.vice_city_mode = false
	traffic.set_vice_scenario("festival", player.position.z)
	player.vice_city_boost = false
	SoundFX.vice_city_active = false
	road_world.set_forced_biome(_debug_biome_override)
	if _debug_biome_override.is_empty():
		road_world.set_biome(_saved_pre_vice_biome if _saved_pre_vice_biome != "vice_city" else "summer", true)
	road_world.rebuild_around(player.position.z)
	hud.show_biome_toast("Возврат на трассу")


func start_run() -> void:
	score = 0.0
	coins_run = 0
	combo = 0
	max_combo = 0
	correct_count = 0
	answered_count = 0
	upgrade_progress = 0
	vice_bonus_time = 0.0
	_vice_total_dur = 0.0
	vice_sprint_mode = false
	_vice_endless = false
	_end_road_branch(false)
	_branch_q_counter = 0
	_stunt_slowmo_t = 0.0
	_last_mission_dist_step = 0
	exam_mode = SaveData.selected_mode == "exam"
	_pdd_auto_timer = 3.2 if exam_mode else 4.5
	_pdd_penalty_toggle = 0
	in_garage = false
	if showroom != null:
		showroom.visible = false
	road_world.set_showroom_mode(false)
	mistakes_run.clear()
	_cam_shake = 0.0
	_hitstop = 0.0
	_auto_lane_cd = 0.0
	_force_q_pending = _cli_force_question
	_force_q_timer = 0.0
	SoundFX.stop_voice()
	SoundFX.vice_city_active = false
	question_bank.reset_deck()
	question_bank.reset_run_history()
	player.reset_run()
	road_world.set_fog_debuff(false)
	road_world.set_forced_biome(_debug_biome_override)
	if _debug_biome_override.is_empty():
		road_world.set_biome("summer", true)
	road_world.rebuild_around(0.0)
	traffic.exam_mode = exam_mode
	traffic.suppress_auto_capsules = false
	traffic.reset_run(_cli_force_question)
	state = GameState.PLAYING
	SoundFX.driving_active = true
	SoundFX.fever_active = false
	SoundFX.nitro_active = false
	_stop_question_voice()
	Host.usage_start("drive")
	hud.show_playing()
	_show_first_hint("controls_intro", "Свайп ←/→ полосы • ↓ тормоз • ↑ турбо")


func go_to_title() -> void:
	state = GameState.TITLE
	SoundFX.driving_active = false
	SoundFX.vice_city_active = false
	_stop_question_voice()
	vice_bonus_time = 0.0
	_vice_total_dur = 0.0
	vice_sprint_mode = false
	_vice_endless = false
	player.vice_city_boost = false
	player.is_driving = false
	player.set_tier(SaveData.selected_car_tier, false)
	player.position = Vector3(GameConfig.lane_x(1), 0.0, 0.0)
	traffic.reset_run(false)
	road_world.set_fog_debuff(false)
	road_world.set_forced_biome(_debug_biome_override)
	if _debug_biome_override.is_empty():
		road_world.set_biome("summer", true)
	road_world.rebuild_around(0.0)
	hud.show_title()


func toggle_pause() -> void:
	if state == GameState.PLAYING:
		state = GameState.PAUSED
		player.brake_held = false
		SoundFX.driving_active = false
		if _shared_voice != null and not _voice_clip.is_empty():
			_voice_paused = true
			_shared_voice.apply(_voice_clip, "drive:%s" % _run_seq, true, 1.0)
		else:
			SoundFX.stop_voice()
		hud.show_pause(true)
	elif state == GameState.PAUSED:
		state = GameState.PLAYING
		SoundFX.driving_active = true
		if _shared_voice != null and not _voice_clip.is_empty() and _voice_paused:
			_voice_paused = false
			_shared_voice.apply(_voice_clip, "drive:%s" % _run_seq, false, 1.0)
		hud.show_pause(false)


func _score_multiplier() -> float:
	var base := GameConfig.get_drive_level_mult(player.drive_level) + float(mini(combo, 8)) * 0.15
	if player.fever_active:
		base *= 1.5
	return base


func _on_capsule_collected(q: Dictionary, answer_time: float, _gate_z: float) -> void:
	hud.show_question(q, answer_time)
	_play_question_voice(q)


func _on_question_resolved(is_correct: bool, chosen_idx: int, q: Dictionary) -> void:
	_stop_question_voice()
	answered_count += 1
	var correct_idx := int(q.correct_index)
	var qid := String(q.get("id", ""))
	hud.show_question_result(is_correct, chosen_idx, correct_idx)
	_pdd_auto_timer = _rng.randf_range(6.0, 8.0) if exam_mode else _rng.randf_range(9.5, 13.0)

	if is_correct:
		SaveData.clear_mistake(qid)
		correct_count += 1
		combo += 1
		upgrade_progress += 1
		max_combo = maxi(max_combo, combo)
		player.fever_active = combo >= 3
		var mastery_mult := GameConfig.get_pdd_mastery_mult(combo)
		score += 420.0 * mastery_mult * _score_multiplier()
		var pdd_stars := maxi(1, roundi(float(20 + combo * 6) * mastery_mult * (2.0 if _is_in_vice_city() else 1.0) * player.get_pdd_star_multiplier()))
		coins_run += pdd_stars
		player.add_turbo_charge(0.40)
		_advance_mission("answer_correct", 1)
		_advance_mission("collect_stars", pdd_stars)

		# Keep chosen garage car! Correct answers level up Drive multiplier instead of replacing the car!
		if upgrade_progress >= GameConfig.ANSWERS_PER_UPGRADE:
			upgrade_progress = 0
			player.upgrade_drive_level()
			SoundFX.play_event("evolve")
		else:
			SoundFX.play_event("correct")

		# Exclusive PDD Mastery rewards (no generic road pickups shield/nitro/magnet!)
		var healed := false
		if combo >= 3:
			traffic.ideal_driver_mode = true
			if combo % 3 == 0 and player.hp < player.max_hp:
				healed = player.heal_one()
		var m_str := str(snappedf(mastery_mult, 0.5))
		var p_msg := "ПДД ×%s · +%d ★" % [m_str, pdd_stars]
		if healed:
			p_msg = "Идеальный водитель! Зелёная волна +♥"
		elif combo >= 3:
			p_msg = "Идеальный водитель ×%s · +%d ★" % [m_str, pdd_stars]
		hud.spawn_popup(p_msg, GameConfig.GREEN, 13)

		# 5-streak unlocks & enters 30s Vice City bonus level!
		if combo > 0 and combo % GameConfig.VICE_STREAK_TRIGGER == 0 and not _is_in_vice_city():
			_enter_vice_city(false)
		elif not _is_in_vice_city() and _branch_id.is_empty():
			_branch_q_counter += 1
			if _branch_q_counter % 2 == 0 or bool(traffic.active_gate.get("is_branch_question", false)):
				var b_pick := _branch_next_reward
				_branch_next_reward = "star_lane" if b_pick == "express" else "express"
				_start_road_branch(b_pick)
	else:
		combo = 0
		upgrade_progress = 0
		player.fever_active = false
		traffic.ideal_driver_mode = false
		SaveData.record_mistake(qid)
		mistakes_run.append({"question": q, "chosen_idx": chosen_idx})
		player.take_penalty_damage()
		# Real PDD penalty scenarios (alternating construction detour & speed inspection check!)
		if not _is_in_vice_city():
			if _pdd_penalty_toggle % 2 == 0 and _branch_id.is_empty():
				_start_road_branch("detour")
				hud.spawn_popup("Штраф ПДД: объезд стройки!", GameConfig.RED, 13)
			else:
				var pen_lim := traffic.spawn_penalty_speed_check(player)
				hud.spawn_popup("Штраф ПДД: проверка скорости %d км/ч!" % pen_lim, GameConfig.RED, 13)
			_pdd_penalty_toggle += 1
		else:
			hud.spawn_popup("Ошибка ПДД · серия сброшена", GameConfig.RED, 13)

	if exam_mode and answered_count >= GameConfig.EXAM_QUESTIONS_TARGET and state == GameState.PLAYING:
		_finish_exam_run()


func _finish_exam_run() -> void:
	state = GameState.GAMEOVER
	SoundFX.driving_active = false
	SoundFX.stop_voice()
	var err_cnt := answered_count - correct_count
	var bonus := 40
	var header := "Экзамен сдан!"
	if err_cnt <= 1:
		bonus = 150
		header = "Экзамен на золото!"
	elif err_cnt <= 3:
		bonus = 80
		header = "Экзамен на серебро!"
	SoundFX.play_event("rank_up")
	_complete_run_gameover(bonus, header)


func _on_player_died() -> void:
	if _cli_showcase and _showcase_stage < 5:
		player.is_dead = false
		player.is_driving = true
		player.hp = player.max_hp
		return
	state = GameState.GAMEOVER
	SoundFX.driving_active = false
	SoundFX.stop_voice()
	_complete_run_gameover(0, "Заезд завершён")


func _complete_run_gameover(extra_bonus_stars: int, header_title: String) -> void:
	_stop_question_voice()
	var final_score := int(score)
	var dist_i := int(player.distance_m)
	_run_seq += 1
	_completed_runs.append({
		"id": "%s:%d" % [_session_id, _run_seq],
		"score": final_score,
		"solved": correct_count,
		"wrong": maxi(0, answered_count - correct_count),
		"combo": max_combo,
		"distance_m": dist_i,
		"mileage_mm": dist_i * 1000,
	})
	Host.send({"event": "run_finished", "summary": _build_summary()})
	var breakdown := SaveData.record_run_detailed(final_score, dist_i, coins_run, correct_count, answered_count, extra_bonus_stars)
	if int(breakdown.get("rank_up_stars", 0)) > 0:
		SoundFX.play_event("rank_up")
	hud.show_gameover(
		final_score,
		bool(breakdown.get("is_new_record", false)),
		dist_i,
		coins_run,
		correct_count,
		answered_count,
		max_combo,
		GameConfig.get_drive_level_title(player.peak_drive_level),
		mistakes_run,
		breakdown,
		header_title
	)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_ESCAPE, KEY_P]:
			if state == GameState.PLAYING or state == GameState.PAUSED:
				toggle_pause()
				return
		if state == GameState.TITLE and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_UP, KEY_W]:
			if SaveData.selected_mode == "vice":
				start_run()
				vice_sprint_mode = true
				_enter_vice_city(false, GameConfig.VICE_SPRINT_DURATION)
			else:
				start_run()
			return
		if state == GameState.GAMEOVER and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_R]:
			start_run()
			return
	if state == GameState.PLAYING:
		player.handle_input_event(event)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)

	if _hitstop > 0.0:
		_hitstop -= dt
		_update_camera(dt)
		return

	if _cli_record_duration > 0.0:
		_record_elapsed += dt
		if _record_elapsed >= _cli_record_duration:
			get_tree().quit(0)
			return

	if _cli_showcase:
		_tick_showcase(dt)
	if _cli_audit_showcase:
		_tick_audit_showcase(dt)
	if _cli_full_showcase:
		_tick_full_showcase(dt)
	if not _cli_promo.is_empty():
		_tick_promo_clip(dt)

	if state == GameState.TITLE:
		if in_garage and showroom != null:
			showroom.tick(dt)
		else:
			_title_orbit += dt * 0.45
			player.tick(dt)
			road_world.tick(dt, player.position.z, 0.0)
			player.set_headlights(road_world.get_headlight_strength())
		_update_camera(dt)
	elif state == GameState.GAMEOVER and in_garage and showroom != null:
		showroom.tick(dt)
		_update_camera(dt)
	elif state == GameState.PLAYING:
		if _cli_auto:
			_run_autopilot(dt)

		_stunt_slowmo_t = maxf(0.0, _stunt_slowmo_t - dt)
		var sim_dt := dt * (0.62 if _stunt_slowmo_t > 0.0 else 1.0)

		if not _vice_endless and vice_bonus_time > 0.0:
			vice_bonus_time = maxf(0.0, vice_bonus_time - sim_dt)
			if vice_sprint_mode:
				if _vice_sprint_phase == 0 and vice_bonus_time <= 40.0:
					_vice_sprint_phase = 1
					_vice_scenario = "slalom"
					traffic.set_vice_scenario("slalom", player.position.z)
					SoundFX.play_event("portal", 1.1)
					hud.spawn_popup("Фаза 2: Неоновый слалом · кольца ×4 ★!", Color("#00C4B4"), 13)
				elif _vice_sprint_phase == 1 and vice_bonus_time <= 20.0:
					_vice_sprint_phase = 2
					_vice_scenario = "chase"
					traffic.set_vice_scenario("chase", player.position.z)
					SoundFX.play_event("siren_chirp")
					hud.spawn_popup("Финал: Погоня в Майами!", GameConfig.RED, 13)
			if vice_bonus_time <= 0.0:
				_exit_vice_city()

		player.tick(sim_dt)
		road_world.set_fog_debuff(player.fog_debuff_time > 0.0)
		var chase_on := _is_in_vice_city() and _vice_scenario == "chase"
		road_world.set_vice_chase_active(chase_on)
		if chase_on:
			road_world.set_vice_heli_target_x(traffic.get_heli_world_x())
		road_world.tick(sim_dt, player.position.z, player.distance_m)
		# Update weather-gated surface hazard mode (ZERO puddles in dry weather or roofed tunnel!)
		var haz_mode := ""
		if road_world.current_biome == "vice_city" or road_world.is_in_tunnel():
			haz_mode = ""
		elif player.fog_debuff_time > 0.0 or road_world.current_weather in ["summer_rain", "autumn_drizzle", "neon_rain", "neon_mist"]:
			haz_mode = "puddle"
		elif road_world.current_biome == "winter" and road_world.current_weather in ["frost_sun", "blizzard"]:
			haz_mode = "ice"
		traffic.set_surface_hazard_mode(haz_mode)
		if not _branch_id.is_empty():
			_branch_time = maxf(0.0, _branch_time - sim_dt)
			if _branch_time <= 0.0:
				_end_road_branch(true)
		var night_s := road_world.get_headlight_strength()
		player.set_headlights(night_s)
		traffic.tick(sim_dt, player, question_bank, night_s)
		if chase_on:
			traffic.set_heli_source_pos(road_world.get_vice_heli_nose_pos())
		if _force_q_pending:
			_force_q_timer += dt
			if _force_q_timer >= 0.45:
				_force_q_pending = false
				traffic.trigger_question_now(player, question_bank, 82.0, false, SaveData.mistake_ids)
		elif not _cli_full_showcase and not _is_in_vice_city() and not traffic.has_active_question() and not traffic.suppress_auto_capsules:
			if _branch_id.is_empty() or _branch_time <= 3.0:
				_pdd_auto_timer -= sim_dt
				if _pdd_auto_timer <= 0.0:
					_pdd_auto_timer = _rng.randf_range(6.0, 8.0) if exam_mode else _rng.randf_range(9.5, 13.0)
					traffic.trigger_question_now(player, question_bank, -1.0, false, SaveData.mistake_ids)

		# Score ticks with distance
		score += player.speed * sim_dt * 0.85 * _score_multiplier()

		SoundFX.engine_speed = player.speed
		SoundFX.engine_tier_pitch = float(GameConfig.get_car_stats(player.car_tier).motor_pitch)
		SoundFX.nitro_active = player.nitro_time > 0.0 or player.turbo_time > 0.0
		SoundFX.fever_active = player.fever_active
		SoundFX.flat_tire_active = player.flat_tire_time > 0.0
		if player.flat_tire_time > 0.0:
			_cam_shake = maxf(_cam_shake, 0.24)

		var dist_step := int(player.distance_m / 100.0)
		if dist_step > _last_mission_dist_step:
			_advance_mission("distance_run", (dist_step - _last_mission_dist_step) * 100)
			_last_mission_dist_step = dist_step

		hud.update_stats(
			int(score),
			int(player.distance_m),
			combo,
			player.fever_active,
			coins_run,
			player.hp,
			player.max_hp,
			player.drive_level,
			roundi(player.speed * 3.6),
			("Экзамен %d/%d" % [answered_count, GameConfig.EXAM_QUESTIONS_TARGET]) if exam_mode else ""
		)
		hud.update_turbo(player.turbo_charge, player.turbo_time > 0.0)

		# Update question card timer, active lane highlight & 3D hood lane guide
		var gate := traffic.get_active_gate_progress()
		if not gate.is_empty() and not bool(gate.get("resolved", false)):
			var rem := maxf(0.0, float(gate.z) - player.position.z)
			var ratio := rem / maxf(1.0, float(gate.total_dist))
			var l2a: Array[int] = gate.lane_to_answer
			var cur_ans := l2a[player.lane] if player.lane < l2a.size() else -1
			hud.update_question_progress(ratio, cur_ans)
			if cur_ans >= 0:
				player.set_lane_guide(true, GameConfig.gate_color(cur_ans))
			else:
				player.set_lane_guide(true, GameConfig.RED)
		else:
			player.set_lane_guide(false)

		# Dedicated persistent Vice City banner OR Road Branch banner + combined active buff/debuff indicator
		if _is_in_vice_city():
			hud.update_vice_banner(true, vice_bonus_time, _vice_total_dur, _vice_scenario, _vice_mult)
		elif not _branch_id.is_empty():
			hud.update_branch_banner(true, _branch_time, _branch_total_dur, _branch_id)
		else:
			hud.update_vice_banner(false, 0.0, 1.0)

		var secondary: Array[String] = []
		if player.magnet_time > 0.0:
			secondary.append("Магнит")
		if player.shield_time > 0.0:
			secondary.append("Щит")
		if player.nitro_time > 0.0:
			secondary.append("Нитро")

		if player.invert_time > 0.0:
			hud.update_buff_indicator("Глитч управления · %.1f с" % player.invert_time, player.invert_time / 5.5, GameConfig.PURPLE)
		elif player.flat_tire_time > 0.0:
			hud.update_buff_indicator("Пробитое колесо · %.1f с" % player.flat_tire_time, player.flat_tire_time / 5.5, GameConfig.RED)
		elif player.fog_debuff_time > 0.0:
			hud.update_buff_indicator("Гроза и туман · %.1f с" % player.fog_debuff_time, player.fog_debuff_time / 5.5, GameConfig.RED)
		elif player.traffic_surge_time > 0.0:
			hud.update_buff_indicator("Шквал трафика · %.1f с" % player.traffic_surge_time, player.traffic_surge_time / 5.0, GameConfig.RED)
		elif player.nitro_time > 0.0:
			secondary.erase("Нитро")
			var extra_n := (" · +" + "/".join(secondary)) if not secondary.is_empty() else ""
			hud.update_buff_indicator("Нитро-таран · %.1f с%s" % [player.nitro_time, extra_n], player.nitro_time / 6.0, GameConfig.ACCENT)
		elif player.shield_time > 0.0:
			secondary.erase("Щит")
			var extra_s := (" · +" + "/".join(secondary)) if not secondary.is_empty() else ""
			hud.update_buff_indicator("Энергощит · %.1f с%s" % [player.shield_time, extra_s], player.shield_time / 12.0, GameConfig.ACCENT)
		elif player.magnet_time > 0.0:
			hud.update_buff_indicator("Магнит · %.1f с" % player.magnet_time, player.magnet_time / 10.0, GameConfig.GOLD)
		else:
			hud.update_buff_indicator("", 0.0, Color.WHITE)

		if _debug_telemetry:
			hud.update_telemetry(
				Engine.get_frames_per_second(),
				roundi(player.speed * 3.6),
				int(player.distance_m),
				GameConfig.get_car_name(player.car_tier),
				"%s · %s" % [String(GameConfig.BIOME_TITLES.get(road_world.current_biome, road_world.current_biome)), road_world.current_weather]
			)

		var spd_lines := clampf((player.speed - 36.0) / 30.0, 0.0, 1.0)
		if (player.nitro_time > 0.0 or player.turbo_time > 0.0) and player.speed >= 32.0:
			spd_lines = maxf(spd_lines, clampf((player.speed - 28.0) / 20.0, 0.0, 0.85))
		var glitch := 1.0 if player.invert_time > 0.0 else 0.0
		var fever := 1.0 if player.fever_active else 0.0
		var flat_fx := 1.0 if player.flat_tire_time > 0.0 else 0.0
		var surge_fx := 1.0 if player.traffic_surge_time > 0.0 else 0.0
		var lightning_fx := road_world.get_lightning_flash()
		hud.set_fx_levels(spd_lines, glitch, fever, flat_fx, surge_fx, lightning_fx)

		_update_camera(dt)

	# Screenshot CLI automation
	if not _cli_shot.is_empty() and not _shot_taken:
		_shot_elapsed += dt
		if _shot_elapsed >= _cli_wait:
			_shot_taken = true
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			if img != null:
				var abs_path := ProjectSettings.globalize_path(_cli_shot) if _cli_shot.begins_with("res://") else _cli_shot
				DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
				img.save_png(abs_path)
				print("[SHOT] Saved %s (%dx%d)" % [abs_path, img.get_width(), img.get_height()])
			get_tree().quit(0)


func _tick_showcase(dt: float) -> void:
	_showcase_clock += dt
	if _showcase_stage >= 1 and _showcase_stage < 5 and state == GameState.PLAYING:
		player.hp = 3
		if player.invuln_time > 0.25:
			player.invuln_time = 0.0
	if _showcase_stage == 0 and _showcase_clock >= 1.5:
		_showcase_stage = 1
		start_run()
		player.set_tier(3, false) # Coupe high-drive!
		player.grant_buff("shield")
		traffic._spawn_capsule(1, player.position.z + 65.0)
	elif _showcase_stage == 1 and _showcase_clock >= 6.0:
		# Stage 2: Question with Safe Gate Corridor + Magnet hi-tech field!
		_showcase_stage = 2
		_showcase_want_wrong = false
		player.shield_time = 0.0
		player.grant_buff("magnet")
		player.add_turbo_charge(0.75)
		traffic.trigger_question_now(player, question_bank, 160.0)
	elif _showcase_stage == 2 and _showcase_clock >= 11.5:
		# Stage 3: Night (neon_rain) with flush headlights & taillights on bus/truck/sedan!
		_showcase_stage = 3
		player.magnet_time = 0.0
		road_world.set_forced_biome("neon_rain")
		traffic._spawn_traffic_car(0, player.position.z + 55.0, "sedan")
		traffic._spawn_traffic_car(2, player.position.z + 82.0, "truck")
		traffic._spawn_traffic_car(3, player.position.z + 115.0, "bus")
	elif _showcase_stage == 3 and _showcase_clock >= 17.0:
		# Stage 4: Vice City Ocean Drive sunset at Cybercar top speed (~60+ m/s)!
		_showcase_stage = 4
		player.set_tier(7, true)
		_enter_vice_city(false)
	elif _showcase_stage == 4 and _showcase_clock >= 25.0:
		_showcase_stage = 5
		player.invuln_time = 0.0
		player.hp = 0
		_on_player_died()


func _setup_promo_clip(clip: String) -> void:
	_promo_clock = 0.0
	_promo_stage = 0
	match clip:
		"lobby":
			state = GameState.TITLE
			road_world.set_forced_biome("summer")
			player.set_tier(7, false)
			player.apply_skin(GameConfig.get_skin("pdd_blue"))
		"question":
			start_run()
			_cli_auto = true
			road_world.set_forced_biome("summer")
			player.set_tier(3, false)
			player.apply_skin(GameConfig.get_skin("pdd_blue"))
			player.god_mode = true
		"cars":
			start_run()
			_cli_auto = true
			road_world.set_forced_biome("summer")
			player.set_tier(0, false)
			player.apply_skin(GameConfig.get_skin("pdd_blue"))
			player.god_mode = true
		"stunt":
			start_run()
			_cli_auto = false
			road_world.set_forced_biome("summer")
			player.set_tier(7, false)
			player.apply_skin(GameConfig.get_skin("racing_red"))
			player.god_mode = true
			player.grant_buff("nitro_ram")
			traffic.spawn_demo_nitro_ramp(player.position.z, player.lane)
		"powerups":
			start_run()
			_cli_auto = true
			road_world.set_forced_biome("summer")
			player.set_tier(5, false)
			player.apply_skin(GameConfig.get_skin("stealth_black"))
			player.god_mode = true
			player.grant_buff("shield")
			traffic._spawn_traffic_car(player.lane, player.position.z + 68.0, "sedan")
			traffic._spawn_roadwork(mini(3, player.lane + 1), player.position.z + 92.0)
			traffic._spawn_traffic_car(player.lane, player.position.z + 115.0, "suv")
		"debuffs":
			start_run()
			_cli_auto = true
			road_world.set_forced_biome("summer")
			player.set_tier(3, false)
			player.apply_skin(GameConfig.get_skin("racing_red"))
			player.god_mode = true
			player.apply_debuff("flat_tire")
		"night":
			start_run()
			_cli_auto = true
			road_world.set_forced_biome("neon_rain")
			player.set_tier(5, false)
			player.apply_skin(GameConfig.get_skin("racing_red"))
			player.god_mode = true
			traffic._spawn_traffic_car(0, player.position.z + 48.0, "sedan")
			traffic._spawn_traffic_car(2, player.position.z + 76.0, "truck")
			traffic._spawn_traffic_car(3, player.position.z + 108.0, "bus")
		"vice":
			start_run()
			_cli_auto = true
			player.set_tier(7, false)
			player.apply_skin(GameConfig.get_skin("hot_pink"))
			player.god_mode = true
			_enter_vice_city(true)
			_spawn_promo_coin_waves(player.position.z + 32.0, 4, 8)
		"vice_chase":
			start_run()
			_cli_auto = true
			player.set_tier(7, false)
			player.apply_skin(GameConfig.get_skin("hot_pink"))
			player.god_mode = true
			_enter_vice_city(true, -1.0, "chase")
			traffic.spawn_debug_vice_demo("chase", player.position.z, player.lane)


func _clear_promo_capsules() -> void:
	for ci in range(traffic.capsules.size() - 1, -1, -1):
		var cd: Dictionary = traffic.capsules[ci]
		if is_instance_valid(cd.get("node")):
			(cd.node as Node3D).queue_free()
		traffic.capsules.remove_at(ci)


func _spawn_promo_coin_waves(start_z: float, waves: int, per_lane: int) -> void:
	for w in waves:
		var bz := start_z + float(w) * 44.0
		for l in GameConfig.LANE_COUNT:
			var cx := GameConfig.lane_x(l)
			for k in per_lane:
				traffic._spawn_coin(cx, 0.9, bz + float(k) * 4.4)


func _tick_promo_clip(dt: float) -> void:
	_promo_clock += dt
	if state == GameState.PLAYING:
		player.hp = 3
		if player.invuln_time > 0.2:
			player.invuln_time = 0.0
		if _cli_promo != "question":
			_clear_promo_capsules()
			_pdd_auto_timer = 99.0
	match _cli_promo:
		"lobby":
			if _promo_stage == 0 and _promo_clock >= 2.5:
				_promo_stage = 1
				start_run()
				player.set_tier(7, false)
				player.apply_skin(GameConfig.get_skin("pdd_blue"))
				player.god_mode = true
		"question":
			if _promo_stage == 0 and _promo_clock >= 0.35:
				_promo_stage = 1
				traffic._spawn_capsule(player.lane, player.position.z + 42.0)
			elif _promo_stage == 1 and _promo_clock >= 2.2:
				_promo_stage = 2
				if not traffic.has_active_question():
					traffic.trigger_question_now(player, question_bank, 145.0)
		"cars":
			if _promo_stage == 0 and _promo_clock >= 0.8:
				_promo_stage = 1
				player.set_tier(2, true)
				player.apply_skin(GameConfig.get_skin("racing_red"))
			elif _promo_stage == 1 and _promo_clock >= 1.6:
				_promo_stage = 2
				player.set_tier(4, true)
				player.apply_skin(GameConfig.get_skin("emerald"))
			elif _promo_stage == 2 and _promo_clock >= 2.4:
				_promo_stage = 3
				player.set_tier(6, true)
				player.apply_skin(GameConfig.get_skin("cyber_gold"))
			elif _promo_stage == 3 and _promo_clock >= 3.2:
				_promo_stage = 4
				player.set_tier(7, true)
				player.apply_skin(GameConfig.get_skin("hot_pink"))
		"stunt":
			if _promo_stage == 0 and _promo_clock >= 1.35:
				_promo_stage = 1
				if not player.is_airborne:
					player.trigger_jump()
			elif _promo_stage == 1 and _promo_clock >= 2.8:
				_promo_stage = 2
				player.add_turbo_charge(1.0)
		"powerups":
			if _promo_stage == 0 and _promo_clock >= 1.6 and player.shield_time <= 0.05:
				player.grant_buff("shield")
			if _promo_stage == 0 and _promo_clock >= 3.8:
				_promo_stage = 1
				_cli_auto = true
				player.shield_time = 0.0
				player.grant_buff("magnet")
				_spawn_promo_coin_waves(player.position.z + 24.0, 5, 8)
		"debuffs":
			if _promo_stage == 0 and _promo_clock >= 2.4:
				_promo_stage = 1
				player.flat_tire_time = 0.0
				player.apply_debuff("glitch_invert")
				road_world.trigger_lightning()
		"night":
			if _promo_stage == 0 and _promo_clock >= 2.2:
				_promo_stage = 1
				player.add_turbo_charge(1.0)
			if _promo_stage == 1 and _promo_clock >= 2.6:
				_promo_stage = 2
				traffic._spawn_traffic_car(1, player.position.z + 62.0, "sedan")
				traffic._spawn_traffic_car(3, player.position.z + 88.0, "truck")
		"vice":
			if _promo_stage == 0 and _promo_clock >= 3.6:
				_promo_stage = 1
				_cli_auto = false
				player.grant_buff("nitro_ram")
				traffic.spawn_demo_nitro_ramp(player.position.z, player.lane)
				_spawn_promo_coin_waves(player.position.z + 55.0, 3, 7)
			elif _promo_stage == 1 and _promo_clock >= 5.1:
				_promo_stage = 2
				if not player.is_airborne:
					player.trigger_jump()
		"vice_chase":
			if _promo_stage == 0 and _promo_clock >= 3.2:
				_promo_stage = 1
				traffic._spawn_police_roadblock(player.position.z + 62.0, 1)
				traffic._spawn_police_pursuer((player.lane + 1) % 4, player.position.z + 44.0)
			elif _promo_stage == 1 and _promo_clock >= 5.2:
				_promo_stage = 2
				player.grant_buff("nitro_ram")
				traffic._spawn_police_roadblock(player.position.z + 58.0, 1)
			elif _promo_stage == 2 and _promo_clock >= 7.8:
				_promo_stage = 3
				traffic._spawn_police_roadblock(player.position.z + 62.0, 1)
				traffic._spawn_police_pursuer((player.lane + 2) % 4, player.position.z + 46.0)


func _tick_audit_showcase(dt: float) -> void:
	_audit_clock += dt
	if state == GameState.PLAYING and _audit_stage < 8:
		player.hp = player.max_hp
		player.invuln_time = 0.0
	if _audit_stage == 0 and _audit_clock >= 1.5:
		_audit_stage = 1
		start_run()
		_cli_auto = true
		player.god_mode = true
		player.set_tier(3, false)
		road_world.set_forced_zone("bridge")
		road_world.rebuild_around(player.position.z)
		traffic.spawn_debug_event("powerup", player.position.z, 0)
	elif _audit_stage == 1 and _audit_clock >= 5.5:
		_audit_stage = 2
		road_world.set_forced_zone("city")
		road_world.set_forced_weather("summer_rain")
		traffic.spawn_debug_event("puddle", player.position.z, player.lane)
	elif _audit_stage == 2 and _audit_clock >= 9.5:
		_audit_stage = 3
		road_world.set_forced_weather("clear")
		traffic.spawn_debug_event("light", player.position.z, player.lane)
		traffic._spawn_traffic_car(0, player.position.z + 24.0, "sedan")
	elif _audit_stage == 3 and _audit_clock >= 14.0:
		_audit_stage = 4
		traffic.trigger_question_now(player, question_bank, 150.0, true)
	elif _audit_stage == 4 and _audit_clock >= 19.0:
		_audit_stage = 5
		_start_road_branch("express")
	elif _audit_stage == 5 and _audit_clock >= 23.0:
		_audit_stage = 6
		_enter_vice_city(false, 60.0, "slalom")
		player.set_tier(7, false)
		traffic.spawn_debug_vice_demo("slalom", player.position.z, player.lane)
	elif _audit_stage == 6 and _audit_clock >= 26.8:
		_audit_stage = 7
		_vice_scenario = "chase"
		traffic.spawn_debug_vice_demo("chase", player.position.z, player.lane)
		traffic._spawn_traffic_car(1, player.position.z + 18.0, "coupe")
		SoundFX.play_event("siren_chirp")
		hud.spawn_popup("Финал: Погоня в Майами!", GameConfig.RED, 13)
	elif _audit_stage == 7 and _audit_clock >= 31.6:
		_audit_stage = 8
		state = GameState.GAMEOVER
		SoundFX.driving_active = false
		SoundFX.vice_city_active = false
		_complete_run_gameover(50, "Vice City: Финиш!")


func _tick_full_showcase(dt: float) -> void:
	_full_clock += dt
	if state == GameState.PLAYING and _full_stage < 12:
		player.hp = player.max_hp
		player.invuln_time = 0.0
	if _full_stage == 0 and _full_clock >= 2.2:
		_full_stage = 1
		hud.open_garage("cars")
		hud._preview_tier = 0
		showroom.set_preview(0, SaveData.get_active_skin(), false)
		hud._refresh_garage_content()
		_update_camera(1.0)
	elif _full_stage == 1 and _full_clock >= 3.8:
		_full_stage = 2
		hud._preview_tier = 7 # Cybercar 360° dynamic zoom!
		showroom.set_preview(7, SaveData.get_active_skin(), true)
		showroom._yaw = 1.48
		hud._refresh_garage_content()
		_update_camera(1.0)
	elif _full_stage == 2 and _full_clock >= 6.2:
		_full_stage = 3
		hud.close_garage()
		start_run()
		_cli_auto = true
		player.god_mode = true
		player.set_tier(3, false)
		traffic.suppress_auto_capsules = true
		road_world.set_forced_biome("summer")
		road_world.set_forced_weather("clear")
		road_world.set_forced_zone("city")
		road_world.rebuild_around(player.position.z)
		traffic.spawn_debug_event("powerup", player.position.z, 0)
		traffic._spawn_roadwork(2, player.position.z + 58.0)
	elif _full_stage == 3 and _full_clock >= 11.2:
		_full_stage = 4
		road_world.set_forced_zone("park")
		road_world.rebuild_around(player.position.z)
		traffic.spawn_debug_event("light", player.position.z, player.lane)
		traffic._spawn_traffic_car(0, player.position.z + 24.0, "sedan")
	elif _full_stage == 4 and _full_clock >= 15.8:
		_full_stage = 5
		road_world.set_forced_zone("bridge")
		road_world.rebuild_around(player.position.z)
		traffic.spawn_debug_event("camera", player.position.z, player.lane)
	elif _full_stage == 5 and _full_clock >= 20.0:
		_full_stage = 6
		# Autumn showcase: golden trees, leaf piles, park benches, falling leaves & migrating geese!
		road_world.set_forced_zone("city")
		road_world.set_forced_biome("autumn")
		road_world.set_forced_weather("leaves")
		road_world.rebuild_around(player.position.z)
	elif _full_stage == 6 and _full_clock >= 23.6:
		_full_stage = 7
		road_world.set_forced_zone("city")
		road_world.set_forced_biome("summer")
		road_world.set_forced_weather("summer_rain")
		road_world.rebuild_around(player.position.z)
		traffic.spawn_debug_event("puddle", player.position.z, player.lane)
	elif _full_stage == 7 and _full_clock >= 26.2:
		_full_stage = 8
		# Tunnel DURING summer_rain -> MUST show ZERO rain drops inside tunnel!
		road_world.set_forced_zone("tunnel")
		road_world.set_forced_weather("summer_rain")
		road_world.rebuild_around(player.position.z)
	elif _full_stage == 8 and _full_clock >= 28.8:
		_full_stage = 9
		road_world.set_forced_zone("city")
		road_world.set_forced_biome("winter")
		road_world.set_forced_weather("frost_sun")
		road_world.rebuild_around(player.position.z)
		traffic.spawn_debug_event("ice", player.position.z, player.lane)
	elif _full_stage == 9 and _full_clock >= 31.8:
		_full_stage = 10
		road_world.set_forced_biome("neon_rain")
		road_world.set_forced_weather("neon_rain")
		road_world.rebuild_around(player.position.z)
	elif _full_stage == 10 and _full_clock >= 34.8:
		_full_stage = 11
		_showcase_want_wrong = true
		traffic.suppress_auto_capsules = false
		road_world.set_forced_biome("summer")
		road_world.set_forced_weather("clear")
		road_world.set_forced_zone("city")
		road_world.rebuild_around(player.position.z)
		traffic.trigger_question_now(player, question_bank, 145.0, false, SaveData.mistake_ids)
	elif _full_stage == 11 and _full_clock >= 39.2:
		_full_stage = 12
		_showcase_want_wrong = false
		_start_road_branch("express")
	elif _full_stage == 12 and _full_clock >= 42.4:
		_full_stage = 13
		_start_road_branch("detour")
	elif _full_stage == 13 and _full_clock >= 45.8:
		_full_stage = 14
		_enter_vice_city(false, 60.0, "festival")
		player.set_tier(7, false)
		traffic.spawn_demo_nitro_ramp(player.position.z, player.lane)
		_spawn_promo_coin_waves(player.position.z + 28.0, 3, 7)
	elif _full_stage == 14 and _full_clock >= 50.0:
		_full_stage = 15
		# Vice City Slalom -> MUST have ZERO police helicopter!
		_vice_scenario = "slalom"
		road_world.set_vice_chase_active(false)
		traffic.spawn_debug_vice_demo("slalom", player.position.z, player.lane)
		hud.update_vice_banner(true, 40.0, 60.0, "slalom", 2.0)
		hud.spawn_popup("СЛАЛОМ · Кольца дают ×4 ★!", Color("#00D6C6"), 13)
	elif _full_stage == 15 and _full_clock >= 54.4:
		_full_stage = 16
		# Vice City Chase -> Police helicopter appears overhead!
		_vice_scenario = "chase"
		road_world.set_vice_chase_active(true)
		traffic.spawn_debug_vice_demo("chase", player.position.z, player.lane)
		traffic._spawn_traffic_car(1, player.position.z + 18.0, "coupe")
		SoundFX.play_event("siren_chirp")
		hud.spawn_popup("Финал: Погоня в Майами!", GameConfig.RED, 13)
	elif _full_stage == 16 and _full_clock >= 59.2:
		_full_stage = 17
		state = GameState.GAMEOVER
		SoundFX.driving_active = false
		SoundFX.vice_city_active = false
		road_world.set_vice_chase_active(false)
		_complete_run_gameover(50, "Vice City: Финиш!")


func _run_autopilot(dt: float) -> void:
	# Smart autopilot: brake for speed cameras & red/yellow traffic lights!
	var cur_kmh := roundi(player.speed * 3.6)
	var need_brake := false
	for sc: Dictionary in traffic.speed_cameras:
		if not bool(sc.resolved):
			var dist := float(sc.z) - player.position.z
			if dist > 0.0 and dist < 85.0 and cur_kmh > int(sc.limit_kmh):
				need_brake = true
				break
	if not need_brake:
		for tl: Dictionary in traffic.traffic_lights:
			if not bool(tl.resolved):
				var dist := float(tl.z) - player.position.z
				if dist > 0.0 and dist < 95.0 and String(tl.phase) != "green":
					need_brake = true
					break
	if need_brake:
		player.trigger_brake(0.35)
	elif player.is_turbo_ready() and not traffic.has_active_question():
		player.try_activate_turbo()

	_auto_lane_cd = maxf(0.0, _auto_lane_cd - dt)
	if _auto_lane_cd > 0.0:
		return
	var target_ans_lane := -1
	var gate := traffic.get_active_gate_progress()
	if not gate.is_empty() and not bool(gate.get("resolved", false)):
		var correct_idx := int(gate.question.correct_index)
		var l2a: Array[int] = gate.lane_to_answer
		for l in l2a.size():
			if _showcase_want_wrong:
				if l2a[l] >= 0 and l2a[l] != correct_idx:
					target_ans_lane = l
					break
			else:
				if l2a[l] == correct_idx:
					target_ans_lane = l
					break
	elif not traffic.capsules.is_empty():
		var cap_pos: Vector3 = traffic.capsules[0].node.position
		if cap_pos.z - player.position.z < 55.0 and cap_pos.z - player.position.z > 4.0:
			var best_l := 0
			var best_d := 999.0
			for l in GameConfig.LANE_COUNT:
				var d := absf(cap_pos.x - GameConfig.lane_x(l))
				if d < best_d:
					best_d = d
					best_l = l
			target_ans_lane = best_l

	var safe := traffic.get_safe_lane_ahead(player.position.z, player.lane, target_ans_lane)
	# Vice City autopilot: steer into Slalom rings or open Police Roadblock escape lanes!
	if traffic.vice_city_mode and target_ans_lane < 0:
		if traffic.vice_scenario == "slalom":
			for vr: Dictionary in traffic.vice_rings:
				if not bool(vr.resolved):
					var rd := float(vr.z) - player.position.z
					if rd > 0.0 and rd < 58.0:
						safe = int(vr.lane)
						break
		elif traffic.vice_scenario == "chase":
			for rb: Dictionary in traffic.police_roadblocks:
				if not bool(rb.resolved):
					var rbd := float(rb.z) - player.position.z
					if rbd > -2.0 and rbd < 66.0:
						safe = int(rb.open_lane)
						break
	# Avoid bus lane 3 and active emergency vehicle lane when no PDD gate demands it
	if target_ans_lane < 0:
		if traffic._is_inside_bus_lane(safe, player.position.z + 25.0):
			safe = 2
		for ev: Dictionary in traffic.emergency_vehicles:
			if not bool(ev.resolved) and is_instance_valid(ev.get("node")):
				var dist := (ev.node as Node3D).position.z - player.position.z
				if dist > -4.0 and dist < 75.0 and safe == int(ev.lane):
					safe = 0 if int(ev.lane) >= 1 else 1
	if safe != player.lane:
		player.change_lane(1 if safe > player.lane else -1, false)
		_auto_lane_cd = 0.28


func _update_camera(dt: float) -> void:
	if camera == null or player == null:
		return
	_cam_shake = maxf(0.0, _cam_shake - dt * 2.6)
	var shake := Vector3(
		_rng.randf_range(-1.0, 1.0) * _cam_shake * 0.45,
		_rng.randf_range(-1.0, 1.0) * _cam_shake * 0.35,
		0.0
	)

	if in_garage and showroom != null:
		var fr := showroom.get_camera_framing()
		camera.position = fr.pos
		camera.look_at(fr.target, Vector3.UP)
		camera.fov = float(fr.fov)
		return

	if state == GameState.TITLE:
		var ang := sin(_title_orbit) * 0.38
		var dist := 9.2
		var cam_pos := player.position + Vector3(sin(ang) * dist, 3.6, -cos(ang) * dist)
		camera.position = cam_pos
		camera.look_at(player.position + Vector3(0.0, 1.25, 1.8), Vector3.UP)
		camera.fov = 56.0
		return

	var c_stats := GameConfig.get_car_stats(player.car_tier)
	var target_fov := 60.0 + float(c_stats.fov_add) + clampf((player.speed - 28.0) * 0.28, 0.0, 12.0)
	if player.nitro_time > 0.0 or player.turbo_time > 0.0:
		target_fov += 6.5
	if player.is_doing_stunt():
		target_fov += 4.0
	target_fov = minf(target_fov, 88.0)
	camera.fov = lerpf(camera.fov, target_fov, clampf(dt * 5.0, 0.0, 1.0))

	# Subtle high-speed micro camera vibration for unmistakable arcade rush!
	var vib := clampf((player.speed - 44.0) * 0.004, 0.0, 0.11)
	var speed_vib := Vector3(_rng.randf_range(-1.0, 1.0) * vib, _rng.randf_range(-1.0, 1.0) * vib, 0.0)
	var dyn_dist := lerpf(11.8, 13.4, clampf((player.speed - 28.0) / 36.0, 0.0, 1.0))

	var follow_x := lerpf(camera.position.x, player.position.x * 0.72, clampf(dt * 7.5, 0.0, 1.0))
	var cam_y := 6.6 + player.pos_y * 0.52
	var cam_z := player.position.z - dyn_dist
	camera.position = Vector3(follow_x, cam_y, cam_z) + shake + speed_vib
	var look_target := Vector3(player.position.x * 0.45, 1.65 + player.pos_y * 0.35, player.position.z + 24.0)
	camera.look_at(look_target, Vector3.UP)
