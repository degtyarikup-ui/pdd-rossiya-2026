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
var _reveal := 0.0
var _reveal_yaw := 0.0
var _cur_tier := -1
var _cur_skin_id := ""
var _deck: MeshInstance3D
var _floor: MeshInstance3D
var _model_height := 1.6
var _model_radius := 2.0
var _reduce_motion := Host.user_args().has("--reduce-motion")
var _cam_dist := 13.4
var _target_cam_dist := 13.4


func _ready() -> void:
	position = ORIGIN
	visible = false
	_build_studio()
	reset_spin()


func _build_studio() -> void:
	# The lit floor and curved wall share a seamless studio background.
	_floor = MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 32.0
	dome.height = 64.0
	dome.radial_segments = 24
	dome.rings = 12
	_floor.mesh = dome
	var studio := ShaderMaterial.new()
	studio.shader = preload("res://shaders/drive/studio_backdrop.gdshader")
	studio.set_shader_parameter("dark", Ui.dark)
	_floor.material_override = studio
	_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor)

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
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://shaders/drive/studio_plinth.gdshader")
	finish.set_shader_parameter("dark", Ui.dark)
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
	top_light.light_energy = 0.24
	top_light.omni_range = 20.0
	top_light.position = Vector3(0.0, 6.4, 0.5)
	add_child(top_light)

	var key_light := OmniLight3D.new()
	key_light.light_color = Color("#FFF7EC")
	key_light.light_energy = 0.46
	key_light.omni_range = 18.0
	key_light.position = Vector3(4.5, 3.8, -5.0)
	add_child(key_light)

	var rim_light := OmniLight3D.new()
	rim_light.light_color = Color("#CBE2FF")
	rim_light.light_energy = 0.62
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
		return

	_cur_tier = t
	_cur_skin_id = sid
	if _car_model != null:
		_car_model.queue_free()
		_car_model = null

	_car_model = ModelFactory.build_player_car(GameConfig.get_car_id(t), col, leopard)
	car_holder.add_child(_car_model)
	_measure_car(GameConfig.get_car_dims(t))
	_target_cam_dist = clampf(_model_radius * 6.35, 12.6, 19.6)
	# Ease into the new view without stretching the car or letting a long body clip.
	_reveal = 1.0 if animate else 0.0
	_reveal_yaw = 0.14 if animate else 0.0
	_cam_dist = _target_cam_dist * (1.0 + 0.055 * _reveal)
	car_holder.rotation.y = _reveal_yaw
	_size_deck()


func _measure_car(fallback_dims: Vector2) -> void:
	# The floor contact quad is wider than the car and must not affect the camera.
	_model_radius = fallback_dims.length()
	_model_height = 0.0
	var inverse := _car_model.global_transform.affine_inverse()
	for part: MeshInstance3D in _car_model.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null or part.name == "ContactShadow":
			continue
		var local := inverse * part.global_transform
		var bounds := part.get_aabb()
		for i in 8:
			var corner := local * bounds.get_endpoint(i)
			_model_height = maxf(_model_height, corner.y)
			_model_radius = maxf(_model_radius, Vector2(corner.x, corner.z).length())


func get_current_cam_dist() -> float:
	return _cam_dist


func get_target_cam_dist() -> float:
	return _target_cam_dist


func rotate_by_drag(dx: float) -> void:
	_auto_spin = false
	_yaw += car_holder.rotation.y
	car_holder.rotation.y = 0.0
	_reveal_yaw = 0.0
	var step := dx * 0.012
	_yaw += step
	_spin_vel = 0.0 if _reduce_motion else clampf(step * 30.0, -5.0, 5.0)


func reset_spin() -> void:
	_auto_spin = not _reduce_motion
	_reveal = 0.0
	_cam_dist = _target_cam_dist
	car_holder.rotation.y = 0.0
	_yaw = START_YAW
	turntable.rotation.y = _yaw
	_spin_vel = 0.0


func tick(delta: float) -> void:
	if not visible:
		return
	if _reveal > 0.0:
		_reveal = maxf(0.0, _reveal - delta / 0.38)
		var ease := _reveal * _reveal * _reveal
		_cam_dist = _target_cam_dist * (1.0 + 0.055 * ease)
		car_holder.rotation.y = _reveal_yaw * ease
	if _auto_spin:
		_yaw += delta * 0.23
	else:
		var decay := exp(-delta * 6.5)
		_yaw += _spin_vel * (1.0 - decay) / 6.5
		_spin_vel *= decay
	if turntable != null:
		turntable.rotation.y = _yaw


func _size_deck() -> void:
	# Hold the visible diameter steady while the camera fits different wheelbases.
	var radius := _target_cam_dist * 0.178
	_deck.scale = Vector3(radius, 1.0, radius)
	_floor.scale = Vector3.ONE * (radius / 2.4)


func get_camera_framing(view_top := 0.0, view_bottom := 0.0) -> Dictionary:
	# The whole turntable fits between the header and the rotation hint at any yaw.
	var view := get_viewport().get_visible_rect().size
	if view_bottom <= view_top:
		view_top = 104.0
		view_bottom = view.y - 390.0
	var space := maxf(120.0, view_bottom - 48.0 - view_top)
	var centre := view_top + space * 0.5
	var half_fov := tan(deg_to_rad(23.0)) * maxf(1.0, (390.0 / 844.0) * view.y / maxf(view.x, 1.0))
	var eye_y := _cam_dist * 0.36
	var top := atan2(eye_y - car_holder.position.y - _model_height, _cam_dist + _model_radius)
	var bottom := atan2(eye_y, _cam_dist - _deck.scale.x)
	half_fov = maxf(half_fov, tan(0.5 * (bottom - top)) * view.y / space * 1.1)
	var pitch := (top + bottom) * 0.5 + atan(half_fov * (1.0 - 2.0 * centre / view.y))
	return {
		"pos": ORIGIN + Vector3(0.0, eye_y, -_cam_dist),
		"target": ORIGIN + Vector3(0.0, eye_y - _cam_dist * tan(pitch), 0.0),
		"fov": rad_to_deg(2.0 * atan(half_fov)),
	}
