class_name GarageShowroom
extends Node3D

## A separate inspection turntable, clear of the active road.
const ORIGIN := Vector3(0.0, 0.0, -320.0)
const START_YAW := PI + 0.65

var turntable: Node3D
var car_holder: Node3D
var _car_model: Node3D
var _yaw := START_YAW
var _spin_vel := 0.0
var _auto_spin := true
var _pop_t := 0.0
var _cur_tier := -1
var _cur_skin_id := ""
var _deck: MeshInstance3D
var _reduce_motion := Host.user_args().has("--reduce-motion")
var _cam_dist := 13.4
var _target_cam_dist := 13.4


func _ready() -> void:
	position = ORIGIN
	visible = false
	_build_studio()
	reset_spin()


func _build_studio() -> void:
	# A single backdrop and one low plinth keep the silhouette visible in both themes.
	var backdrop := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 24.0
	dome.height = 48.0
	dome.radial_segments = 24
	dome.rings = 12
	backdrop.mesh = dome
	var studio := StandardMaterial3D.new()
	studio.albedo_color = Color("#252E3B") if Ui.dark else Color("#E4ECF7")
	studio.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	studio.cull_mode = BaseMaterial3D.CULL_FRONT
	backdrop.material_override = studio
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(backdrop)

	turntable = Node3D.new()
	turntable.name = "Turntable"
	turntable.rotation.y = _yaw
	add_child(turntable)

	_deck = MeshInstance3D.new()
	var plinth := CylinderMesh.new()
	plinth.top_radius = 1.0
	plinth.bottom_radius = 1.0
	plinth.height = 0.18
	plinth.radial_segments = 80
	_deck.mesh = plinth
	var finish := StandardMaterial3D.new()
	finish.albedo_color = Color("#586375") if Ui.dark else Color("#FFFFFF")
	finish.roughness = 0.92
	_deck.material_override = finish
	_deck.position.y = 0.09
	_deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_deck)

	car_holder = Node3D.new()
	car_holder.name = "PreviewCarHolder"
	car_holder.position = Vector3(0.0, 0.18, 0.0)
	turntable.add_child(car_holder)

	# The main road sun remains active. Keep the fill lights gentle on white paint.
	var top_light := OmniLight3D.new()
	top_light.light_color = Color("#FFFFFF")
	top_light.light_energy = 0.62
	top_light.omni_range = 20.0
	top_light.position = Vector3(0.0, 6.4, 0.5)
	add_child(top_light)

	var key_light := OmniLight3D.new()
	key_light.light_color = Color("#FFF7EC")
	key_light.light_energy = 0.58
	key_light.omni_range = 18.0
	key_light.position = Vector3(4.5, 3.8, -5.0)
	add_child(key_light)

	var rim_light := OmniLight3D.new()
	rim_light.light_color = Color("#CBE2FF")
	rim_light.light_energy = 0.68
	rim_light.omni_range = 18.0
	rim_light.position = Vector3(-4.8, 3.0, 4.2)
	add_child(rim_light)


func set_preview(tier: int, skin: Dictionary, animate: bool = true) -> void:
	animate = animate and not _reduce_motion
	var t := clampi(tier, 0, GameConfig.CAR_TIERS.size() - 1)
	var sid := String(skin.get("id", "pdd_blue"))
	var col := Color(String(skin.get("color", "#0574F8")))
	var leopard := bool(skin.get("leopard", false))

	if t == _cur_tier and _car_model != null:
		if sid != _cur_skin_id:
			_cur_skin_id = sid
			ModelFactory.repaint_vehicle(_car_model, col, leopard)
			if animate:
				_pop_t = 0.65
		return

	_cur_tier = t
	_cur_skin_id = sid
	if _car_model != null:
		_car_model.queue_free()
		_car_model = null

	_car_model = ModelFactory.build_player_car(GameConfig.get_car_id(t), col, leopard)
	car_holder.add_child(_car_model)
	var radius := _compute_model_radius(_car_model, GameConfig.get_car_dims(t))
	_target_cam_dist = clampf(radius * 6.35, 12.6, 19.6)
	# Start zooming out immediately when changing to a longer body.
	_cam_dist = maxf(_cam_dist, _target_cam_dist * 0.91) if animate else _target_cam_dist
	_pop_t = 1.0 if animate else 0.0
	_size_deck()


func _compute_model_radius(root: Node3D, fallback_dims: Vector2) -> float:
	var max_r := fallback_dims.length()
	if root == null:
		return max_r
	var inv_root := Transform3D.IDENTITY
	var stack: Array[Array] = [[root, inv_root]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node: Node = item[0]
		var acc_xf: Transform3D = item[1]
		if node is MeshInstance3D and node.name != "ContactShadow":
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var aabb := mi.mesh.get_aabb()
				for cx in 2:
					for cy in 2:
						for cz in 2:
							var corner := Vector3(
								aabb.position.x + aabb.size.x * float(cx),
								aabb.position.y + aabb.size.y * float(cy),
								aabb.position.z + aabb.size.z * float(cz)
							)
							var p := acc_xf * corner
							var r := sqrt(p.x * p.x + p.z * p.z)
							if r > max_r:
								max_r = r
		for child in node.get_children():
			var next_xf := acc_xf
			if child is Node3D:
				next_xf = acc_xf * (child as Node3D).transform
			stack.append([child, next_xf])
	return minf(max_r, 3.85)


func get_current_cam_dist() -> float:
	return _cam_dist


func get_target_cam_dist() -> float:
	return _target_cam_dist


func rotate_by_drag(dx: float) -> void:
	_auto_spin = false
	var step := dx * 0.012
	_yaw += step
	_spin_vel = 0.0 if _reduce_motion else clampf(step * 30.0, -5.0, 5.0)


func reset_spin() -> void:
	_auto_spin = not _reduce_motion
	_yaw = START_YAW
	turntable.rotation.y = _yaw
	_spin_vel = 0.0


func tick(delta: float) -> void:
	if not visible:
		return
	_cam_dist = lerpf(_cam_dist, _target_cam_dist, clampf(delta * 7.5, 0.0, 1.0))
	_size_deck()
	if _auto_spin:
		_yaw += delta * 0.23
	else:
		_yaw += _spin_vel * delta
		_spin_vel = lerpf(_spin_vel, 0.0, clampf(delta * 5.0, 0.0, 1.0))
	if turntable != null:
		turntable.rotation.y = _yaw

	if _pop_t > 0.0:
		_pop_t = maxf(0.0, _pop_t - delta * 4.0)
		var sc := lerpf(1.0, 0.89, _pop_t * _pop_t)
		car_holder.scale = Vector3(sc, sc, sc)
	else:
		car_holder.scale = Vector3.ONE


func _size_deck() -> void:
	# Hold the visible diameter steady while the camera fits different wheelbases.
	var radius := _cam_dist * 0.178
	_deck.scale = Vector3(radius, 1.0, radius)


func get_camera_framing() -> Dictionary:
	# Preserve the horizontal field of view on taller phones and keep the car
	# above the fixed action sheet. The reference canvas is 390 × 844.
	var view := get_viewport().get_visible_rect().size
	var half_fov := tan(deg_to_rad(23.0)) * maxf(1.0, (390.0 / 844.0) * view.y / maxf(view.x, 1.0))
	var eye_y := _cam_dist * 0.36
	var pitch := atan((eye_y - 0.95) / _cam_dist) + atan(half_fov * 344.0 / maxf(view.y, 1.0))
	return {
		"pos": ORIGIN + Vector3(0.0, eye_y, -_cam_dist),
		"target": ORIGIN + Vector3(0.0, eye_y - _cam_dist * tan(pitch), 0.0),
		"fov": rad_to_deg(2.0 * atan(half_fov)),
	}
