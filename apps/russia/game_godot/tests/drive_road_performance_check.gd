## Run with godot --headless --path game_godot --script res://tests/drive_road_performance_check.gd
## Without --headless the same check also reads back every packed transform.
extends SceneTree

var _road
var _failures := 0
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("[FAIL] ", message)


func _run() -> void:
	_road = load("res://scripts/drive/drive_road_world.gd").new()
	root.add_child(_road)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.shadow_enabled = false
	_road.set_lightweight_scenery(true)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	_road.add_child(environment)
	var camera := Camera3D.new()
	_road.add_child(camera)
	camera.position = Vector3(0.0, 6.0, -13.0)
	camera.look_at(Vector3(0.0, 0.0, 24.0), Vector3.UP)
	_road.setup(environment.environment, sun)
	await process_frame
	await process_frame
	_check_camera_margin(camera)
	_check_shared_meshes()
	_check_streaming()
	_check_profiles(sun)
	_check_restart()
	_road.queue_free()
	sun.queue_free()
	await process_frame
	await process_frame
	print("Drive road performance: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


# Check the rear guard against actual camera planes, including a wider
# field of view and more retreat than the question/boost camera needs.
func _check_camera_margin(camera: Camera3D) -> void:
	for side in [-1.0, 1.0]:
		camera.position = Vector3(4.8 * side, 7.0, -26.0)
		camera.fov = 88.0
		camera.look_at(Vector3(-4.8 * side, 17.0, 24.0), Vector3.UP)
		var planes := camera.get_frustum()
		var safe := true
		var rejected := 0
		for batch: Dictionary in _road._scenery_batches.values():
			for items: Array in batch.placements:
				for item: Array in items:
					var bounds: AABB = item[0] * batch.bounds
					if bounds.end.z >= -32.0:
						continue
					rejected += 1
					var outside := false
					for plane: Plane in planes:
						var radius := plane.normal.abs().dot(bounds.size) * 0.5
						if plane.distance_to(bounds.get_center()) > radius + 0.5:
							outside = true
							break
					safe = safe and outside
		_check(rejected > 0 and safe, "Camera retreat never reveals removed objects")


func _check_shared_meshes() -> void:
	var bridge: Node3D = _road.zone_bridge_nodes[0]
	var faces := 0
	for part: MeshInstance3D in bridge.get_children():
		var material := part.material_override as StandardMaterial3D
		if material and material.albedo_color.is_equal_approx(Color("#FF3B30")):
			faces += part.mesh.surface_get_array_index_len(0) / 3
	_check(faces > 0 and faces <= 576, "One pair of compact bridge beacons per deck")
	for group: Array in [_road.zone_bridge_nodes, _road.zone_country_nodes,
			_road.zone_country_plot_nodes, _road.zone_tunnel_portal_in_nodes, _road.zone_tunnel_portal_out_nodes]:
		_check(group[0].get_child(0).mesh == group[1].get_child(0).mesh,
				"%s shares geometry across even and odd slots" % group[0].name)
	for group: Array in [_road.zone_country_field_nodes, _road.zone_tunnel_nodes]:
		_check(group[0].get_child(0).mesh == group[2].get_child(0).mesh and
				group[0].get_child(0).mesh != group[1].get_child(0).mesh,
				"%s keeps both alternating templates" % group[0].name)


func _check_batches(trim: bool) -> int:
	var omitted := 0
	var read_back := DisplayServer.get_name() != "headless"
	var start_z: float = _road._last_center_chunk * GameConfig.CHUNK_LENGTH
	for batch: Dictionary in _road._scenery_batches.values():
		var multi: MultiMesh = batch.multi
		var expected := 0
		var valid := true
		for slot in _road.TOTAL_CHUNKS:
			var items: Array = batch.placements[slot]
			valid = valid and items.size() == batch.counts[slot]
			for item: Array in items:
				var xf: Transform3D = item[0]
				var bounds: AABB = xf * multi.mesh.get_aabb()
				if trim and bounds.end.z < start_z - 32.0:
					omitted += 1
					continue
				# The dummy renderer returns identity for every instance.
				if read_back:
					valid = valid and multi.get_instance_transform(expected).is_equal_approx(xf)
				expected += 1
		_check(valid and multi.visible_instance_count == expected and expected <= multi.instance_count,
				"%s packed instances at %d m" % [batch.node.name, int(start_z)])
	return omitted


func _check_streaming() -> void:
	_check(not _road.get_node("Pool_VicePalms").visible, "Empty tropical pool hidden on first entry")
	_check(_check_batches(true) > 0, "Cull only props safely behind every driving camera")
	var original: Array = _road.prop_pools["street/lamp"].placements[0][0]
	for z in [0.5, 25.0, 59.9]:
		_road.update_for_player(z)
	_check(_road._next_chunk_prepared and _road._last_center_chunk == 0, "Stage a distant section before uploading it")
	_road.rebuild_around(59.9)
	_check(not _road._next_chunk_prepared, "An explicit rebuild invalidates a staged section")
	_road.set_biome("summer", true)
	_check(is_same(original, _road.prop_pools["street/lamp"].placements[0][0]), "Same road keeps its existing placements")
	# Wrap the ring repeatedly across all four zones, then cross a season change.
	for center in 68:
		var z := center * GameConfig.CHUNK_LENGTH
		if center > 0:
			_road.update_for_player(z - 10.0)
			_check(_road._next_chunk_prepared, "Prepare the incoming road ahead of the boundary")
		_road.tick(1.0 / 30.0, z, z)
		_check(not _road._next_chunk_prepared, "Publish the incoming section on time")
		_check_batches(true)
	_check(_road.current_biome == "autumn", "Streaming preserves automatic season changes")


func _check_profiles(sun: DirectionalLight3D) -> void:
	_road.set_forced_zone("city")
	for climate in ["summer", "winter", "neon_rain", "vice_city"]:
		_road.set_forced_biome(climate)
		var omitted := _check_batches(true)
		_check(omitted > 0, "Rear guard is active in " + climate)
		_road.set_lightweight_scenery(false)
		_check_batches(false)
		_road.set_lightweight_scenery(true)
		_check(_check_batches(true) == omitted, "Returning to low preserves bounds in " + climate)
	_check(_road._palm_multi.visible_instance_count > 0 and
			_road._palm_multi.visible_instance_count < _road._palm_multi.instance_count, "Unused palm slots stay out of the draw")
	_road.set_lightweight_scenery(false)
	sun.shadow_enabled = true
	_road.set_lightweight_scenery(true)
	_check_batches(false)
	_road.set_lightweight_scenery(false)
	sun.shadow_enabled = false
	_road.set_lightweight_scenery(true)


func _check_restart() -> void:
	_road.set_forced_zone("")
	_road.reset_for_run("winter")
	_check(_road.current_biome == "winter" and _road._winter_drift_multi.visible_instance_count > 0,
			"Forced season survives a retry")
	_check(not _road.get_node("Pool_VicePalms").visible, "No stale palms after leaving the bonus")
	var z := 3.0 * GameConfig.ZONE_DISTANCE + 50.0
	_road.tick(1.0 / 30.0, z, z)
	_check(_road.is_in_tunnel(), "Setup reached the tunnel")
	_road.reset_for_run("")
	_check(_road.current_biome == "summer" and _road.current_zone == "city" and
			_road._last_center_chunk == 0 and is_zero_approx(_road.weather_root.position.z),
			"Restart restores the correct light and road at the starting line")
	_check_batches(true)
	var first: Array = _road.prop_pools["street/lamp"].placements[0][0]
	_road.reset_for_run("")
	_check(is_same(first, _road.prop_pools["street/lamp"].placements[0][0]), "First start reuses the title road")
