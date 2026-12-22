## Godot --headless --path game_godot --script res://tests/drive_vehicle_check.gd
extends SceneTree

var checks := 0
var failures := 0


func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.get_node("SaveData").ensure_loaded()
	var player = load("res://scripts/drive/drive_player_controller.gd").new()
	root.add_child(player)
	player.reset_run()
	for tier in GameConfig.CAR_TIERS.size():
		var id := GameConfig.get_car_id(tier)
		player.set_tier(tier, false)
		check(player.wheels.size() == 4 and player._front_axles.size() == 2, id + " has four wheel pivots, two steering axles")
		player.apply_skin({"color": "#FA9B33", "leopard": true})
		player.apply_skin({"color": "#0584FD"})
		player.tick(0.016)
		for wheel in player.wheels:
			check(wheel.get_parent().name.begins_with("axle_") and is_zero_approx(wheel.get_parent().rotation.x), id + " spins only the wheel")
		var glass := player.car_model.find_child("cyber_glass" if id == "cyber" else "body", true, false) as MeshInstance3D
		check(glass != null and glass.material_overlay is ShaderMaterial, id + " keeps the finish after a repaint")
	player.set_headlights(1.0)
	check(player.headlight_beams.visible and player.headlight_beams.get_child_count() == 2, "Dipped lights at night")
	check(player.headlight_beams.get_child(0) is SpotLight3D and not player.headlight_beams.get_child(0).shadow_enabled, "Headlamps add no shadow maps")
	check(player._stop_glows[0].visible and not player.is_braking(), "Tail lamps lit at night")
	player.set_headlights(0.0)
	check(not player.headlight_beams.visible and not player._stop_glows[0].visible, "Back to daylight")
	player.change_lane(1, true)
	player.tick(0.016)
	check(absf(player._front_axles[0].rotation.y) > 0.01, "Lane change steers the front axle")
	player.nitro_time = 2.0
	player.trigger_jump()
	for i in 80:
		player.tick(1.0 / 60.0)
		check(is_equal_approx(player._contact.global_position.y, 0.03) and player._contact.global_basis.y.is_equal_approx(Vector3.UP), "Contact stays on the road during takeoff and landing")
		check(player._nitro_ground_glow.visible != player.is_airborne, "Nitro reflection stays on the road")
	check(not player.is_airborne and not player.is_doing_stunt(), "Nitro stunt lands cleanly")
	player.free()
	for id: String in GameConfig.TRAFFIC_DIMS:
		var vehicle := ModelFactory.build_traffic_vehicle(id, Color.BLUE)
		var body := vehicle.get_node("body") as MeshInstance3D
		var mat := body.material_override as ShaderMaterial
		check(body.mesh.get_surface_count() == 1 and mat.get_shader_parameter("animate_wheels"), id + " uses a single animated mesh")
		var roles: PackedVector2Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		check(roles.has(Vector2(0, 1)) and (id == "tractor" or (roles.has(Vector2(0, 2)) and roles.has(Vector2(0, 3)))), id + " keeps lamp roles")
		vehicle.free()
	for id in ["cone", "roadworks_barrier"]:
		var prop := ModelFactory.build_parking_prop(id)
		var part := prop.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		check(part.get_active_material(0).vertex_color_use_as_albedo, id + " keeps its safety paint")
		prop.free()
	await process_frame
	print("Drive vehicles: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
