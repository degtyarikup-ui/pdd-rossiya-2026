## godot --headless --path game_godot --script res://tests/drive_performance_check.gd -- --quality=low
extends SceneTree

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	var prev_fps := Engine.max_fps
	Engine.max_fps = 90
	var prev_scale := root.scaling_3d_scale
	var prev_msaa := root.msaa_3d
	var game = load("res://drive.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	if "--quality=low" in OS.get_cmdline_user_args():
		_check(Engine.max_fps == 30, "Low must enforce its 30 FPS target")
		_check(is_equal_approx(root.scaling_3d_scale, 0.75), "Low must retain its normal render scale")
		_check(not game._adaptive_pacing, "Explicit quality selection is pinned")
	_check_warmup(game)
	_check_pacing(game)
	_check_traffic(game.traffic)
	_check_gates(game.traffic)
	game.queue_free()
	await process_frame
	_check(Engine.max_fps == 90, "Leave the shared engine at its previous frame rate")
	_check(root.msaa_3d == prev_msaa and is_equal_approx(root.scaling_3d_scale, prev_scale), "Restore the shared viewport")
	Engine.max_fps = 24
	var next = load("res://drive.tscn").instantiate()
	root.add_child(next)
	_check(Engine.max_fps == 24, "Respect a stricter host limit")
	next.queue_free()
	await process_frame
	Engine.max_fps = prev_fps
	print("Drive frame pacing, vehicles and gates: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _check_warmup(game) -> void:
	var traffic = game.traffic
	var saved_state: int = traffic._rng.state
	var deck = game.question_bank._deck.duplicate()
	var slots: Array = game.road_world.chunk_slots.duplicate()
	var sections: Node3D = game.road_world.warm_sections()
	_check(sections.get_child_count() >= 3 and game.road_world.chunk_slots == slots, "Warm road shaders independently of live sections")
	var shield_before: bool = game.player.shield_dome.visible
	game.player.warm_effects(sections)
	for source: MeshInstance3D in [game.player._wave_ring, game.player._spark_pool[0].node, game.player._smoke_pool[0].node, game.player._splash_pool[0].node]:
		var drawn := false
		for sample in sections.get_children():
			if sample is MeshInstance3D and sample.visible and sample.material_override == source.material_override:
				drawn = true
		_check(drawn and not source.visible, "Warm a copy of the effect without activating it")
	sections.free()
	_check(game.player.shield_dome.visible == shield_before and not game.player.nitro_flames.visible, "Effects warmup leaves the player unchanged")
	traffic.begin_render_warmup()
	game.hud.set_render_warmup(true)
	_check(traffic.vehicles.size() == 1 and traffic.active_gate.root.visible, "Warm actual car and gate materials")
	_check(game.hud.q_image_rect.texture != null, "Warm picture mask without loading a ticket")
	traffic.end_render_warmup()
	game.hud.set_render_warmup(false)
	_check(traffic.speed_cameras.is_empty() and traffic.emergency_vehicles.is_empty() and not traffic._burst_pool[0].node.visible, "Clear preview events and particles")
	_check(traffic.vehicles.is_empty() and traffic.active_gate.is_empty() and traffic.obstacles.is_empty() and traffic.hearts.is_empty() and traffic.capsules.is_empty() and traffic.portals.is_empty(), "No preview objects in play")
	_check(not game.hud.play_hud.visible and not game.hud.question_panel.visible and game.hud.q_image_rect.texture == null, "Restore the title")
	_check(traffic._rng.state == saved_state and game.question_bank._deck == deck and game.question_bank._asked_this_run.is_empty(), "Preview preserves random streams and question history")


func _check_pacing(game) -> void:
	# Simulate a phone whose initial target is 60. A long load and a pause
	# invalidate partial windows, including when the game clamps its physics dt.
	Engine.max_fps = 60
	game._adaptive_pacing = true
	var scale_before := root.scaling_3d_scale
	var msaa_before := root.msaa_3d
	var shadows_before: bool = game.sun.shadow_enabled
	game.state = game.GameState.PLAYING
	for i in 80:
		game._sample_frame_time(0.04)
	game._sample_frame_time(0.8)
	for i in 80:
		game._sample_frame_time(0.04)
	game.state = game.GameState.PAUSED
	for i in 120:
		game._sample_frame_time(0.04)
	game.state = game.GameState.PLAYING
	game._hitstop = 1.0
	for i in 120:
		game._sample_frame_time(0.04)
	game._hitstop = 0.0
	for i in 241:
		game._sample_frame_time(1.0 / 60.0)
	_check(Engine.max_fps == 60, "Ignore loads, pause and hit stop")
	for i in 160:
		game._sample_frame_time(1.0 / 36.0)
	_check(Engine.max_fps == 30 and not game._adaptive_pacing, "Select a sustainable cadence once")
	_check(is_equal_approx(scale_before, root.scaling_3d_scale) and msaa_before == root.msaa_3d and shadows_before == game.sun.shadow_enabled, "No mid-run graphics changes")
	game.state = game.GameState.TITLE


func _check_traffic(t) -> void:
	for kind: String in t.TRAFFIC_POOL_KINDS:
		_check(t._traffic_optics.has(kind), "Model and light positions prepared for " + kind)
		t._spawn_traffic_car(1, 20.0, kind)
		var first: Dictionary = t.vehicles[0]
		t._set_traffic_lights(first, true, true)
		first.body_mat.set_shader_parameter("left_on", true)
		for indicator in first.indicators:
			indicator.show()
		first.node.rotation.z = 1.25
		first.smashed = true
		first.near_missed = true
		first.pass_played = true
		t.reset_run()
		_check(not first.node.visible, "Inactive car must be hidden")
		t._spawn_traffic_car(3, 88.0, kind)
		var fresh: Dictionary = t.vehicles[0]
		_check(first.node == fresh.node and fresh.node.visible, "Reuse the same vehicle model")
		_check(fresh.node.transform.is_equal_approx(Transform3D(Basis.IDENTITY, Vector3(GameConfig.lane_x(3), 0, 88))), "Reset a crashed car's pose")
		_check(not fresh.smashed and not fresh.near_missed and not fresh.has("pass_played") and fresh.shift_target == 3, "Reset the AI and collision flags")
		_check(not fresh.braking and not fresh.head_lights.visible and not fresh.head_pool.visible and not fresh.stop_lamps.visible and not fresh.tail_glow.visible, "No leaked headlights or brake lights")
		_check(not fresh.body_mat.get_shader_parameter("left_on") and not fresh.body_mat.get_shader_parameter("braking"), "Clear shader state")
		for indicator in fresh.indicators:
			_check(not indicator.visible, "Reset tractor indicators")
		t.reset_run()
	for i in 6:
		t._spawn_traffic_car(0, 40.0 * i, "sedan")
	t.reset_run()
	_check(t._spare_cars.sedan.size() == t.SPARES_PER_KIND, "Never retain a traffic surge")


func _check_gates(t) -> void:
	_check(t._gate_visuals.size() == 4, "Prepare every answer layout only once")
	for count in [2, 3, 4]:
		for offset in (2 if count == 3 else 1):
			var layout: Array[int] = t.build_gate_layout(count, offset)
			t._spawn_gate_3d(45.0, count, layout, {"correct_index": 0}, 6.0, 45.0, true)
			var gate: Node3D = t.active_gate.root
			_check(gate.visible and t._gate_visuals[layout].badge.visible, "Special route visible")
			t._focus_gate(1, 0.05)
			var panel: Dictionary = t.active_gate.panels[0]
			panel.mat.albedo_color = Color.RED
			panel.mat.emission_energy_multiplier = 4.2
			t.active_gate.resolved = true
			t._clear_active_gate()
			_check(not gate.visible, "A retired gate must disappear")
			t._spawn_gate_3d(310.0, count, layout, {"correct_index": 1}, 9.0, 75.0)
			_check(gate == t.active_gate.root and gate.position.z == 310.0 and gate.visible, "Move the gantry to the new question")
			_check(not t._gate_visuals[layout].badge.visible and not t.active_gate.resolved and t.active_gate.question.correct_index == 1, "Reset route and answer")
			_check(panel.focus < 0.0 and panel.mat.albedo_color.is_equal_approx(Color(GameConfig.ACCENT, 0.24)) and is_equal_approx(panel.mat.emission_energy_multiplier, 1.35), "Reset answer colors")
			t.active_gate.resolved = true
			t._clear_active_gate()
