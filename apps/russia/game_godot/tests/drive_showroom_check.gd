## Run with godot --headless --script res://tests/drive_showroom_check.gd
extends SceneTree

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var studio := GarageShowroom.new()
	root.add_child(studio)
	studio.show()
	var camera := Camera3D.new()
	root.add_child(camera)
	var blue := GameConfig.get_skin("pdd_blue")
	# Header bottom and sheet top from normal, large-text and tall phone layouts.
	for layout in [Vector4i(390, 844, 104, 454), Vector4i(390, 844, 113, 372), Vector4i(390, 930, 120, 472)]:
		root.size = Vector2i(layout.x, layout.y)
		await process_frame
		for tier in GameConfig.CAR_TIERS.size():
			studio.set_preview(tier, blue, true)
			for elapsed in [0.0, 0.5]:
				studio.tick(elapsed)
				var view := studio.get_camera_framing(layout.z, layout.w)
				camera.position = view.pos
				camera.fov = view.fov
				camera.look_at(view.target)
				var rim := studio.to_global(Vector3(0.0, 0.0, -studio._deck.scale.x))
				_check(camera.unproject_position(rim).y <= layout.w - 48, "Deck overlaps rotation hint")
				var car := studio._car_model
				for yaw in [0.0, 0.7, PI / 2, PI]:
					studio.turntable.rotation.y = yaw
					for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
						if part.name == "ContactShadow":
							continue
						for i in 8:
							var point := part.to_global(part.get_aabb().get_endpoint(i))
							var pos := camera.unproject_position(point)
							_check(pos.y >= layout.z and pos.y <= layout.w - 48 and pos.x >= 0 and pos.x <= layout.x,
								"%s outside %s at %s" % [car.name, layout, pos])
	studio._reduce_motion = true
	studio.reset_spin()
	studio.set_preview(0, blue, true)
	var start := studio.turntable.rotation.y
	studio.tick(0.1)
	_check(studio.turntable.rotation.y == start and studio.car_holder.rotation.y == 0.0, "Reduced motion must stay still")
	studio.rotate_by_drag(12.0)
	studio.tick(0.1)
	var dragged := studio.turntable.rotation.y
	studio.tick(0.1)
	_check(dragged != start and studio.turntable.rotation.y == dragged, "Manual drag stays available without inertia")
	studio.free()
	camera.free()
	print("Drive showroom failures: ", failures)
	quit(0 if failures == 0 else 1)
