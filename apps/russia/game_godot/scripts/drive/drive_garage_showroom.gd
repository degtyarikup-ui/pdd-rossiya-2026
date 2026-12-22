class_name GarageShowroom
extends Node3D

## Light modern PDD Rossia automotive showroom placed off the main road.
const ORIGIN := Vector3(0.0, 0.0, -320.0)

var turntable: Node3D
var car_holder: Node3D
var _car_model: Node3D
var _yaw := 0.58 # Hero 3/4 front-left angle facing camera
var _spin_vel := 0.0
var _auto_spin := true
var _pop_t := 0.0
var _cur_tier := -1
var _cur_skin_id := ""
var _ring_mat: StandardMaterial3D
var _clock := 0.0
var _cam_dist := 13.4
var _target_cam_dist := 13.4


func _ready() -> void:
	position = ORIGIN
	visible = false
	_build_studio()


func _build_studio() -> void:
	# Bright circular studio floor (soft cool-blue tint so white podium pops!)
	var floor_mi := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 22.0
	fm.bottom_radius = 22.0
	fm.height = 0.2
	fm.radial_segments = 48
	floor_mi.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color("#CFDCEE")
	fmat.roughness = 0.85
	fmat.metallic = 0.05
	floor_mi.material_override = fmat
	floor_mi.position = Vector3(0.0, -0.10, 0.0)
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mi)

	# Curved light cyclorama backdrop dome (no harsh horizon line!)
	var dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 21.0
	dm.height = 24.0
	dm.radial_segments = 32
	dm.rings = 16
	dome.mesh = dm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color("#DCE7F5")
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.cull_mode = BaseMaterial3D.CULL_FRONT
	dome.material_override = dmat
	dome.position = Vector3(0.0, 2.5, 0.0)
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)

	# Soft decorative studio wall rings for depth
	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_color = Color("#BACCE3")
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for r_data: Array in [[6.2, 0.015], [9.4, 0.012]]:
		var floor_ring := MeshInstance3D.new()
		var frm := TorusMesh.new()
		frm.inner_radius = float(r_data[0]) - 0.08
		frm.outer_radius = float(r_data[0])
		frm.rings = 48
		frm.ring_segments = 6
		floor_ring.mesh = frm
		floor_ring.material_override = halo_mat
		floor_ring.position = Vector3(0.0, float(r_data[1]), 0.0)
		floor_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(floor_ring)

	# Lower podium step
	var step := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 4.25
	sm.bottom_radius = 4.45
	sm.height = 0.14
	sm.radial_segments = 48
	step.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color("#DCE5F0")
	smat.roughness = 0.65
	smat.metallic = 0.08
	step.material_override = smat
	step.position = Vector3(0.0, 0.07, 0.0)
	step.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(step)

	# Upper rotating white turntable podium
	turntable = Node3D.new()
	turntable.name = "Turntable"
	turntable.position = Vector3(0.0, 0.14, 0.0)
	turntable.rotation.y = _yaw
	add_child(turntable)

	var deck := MeshInstance3D.new()
	var pkm := CylinderMesh.new()
	pkm.top_radius = 3.65
	pkm.bottom_radius = 3.80
	pkm.height = 0.18
	pkm.radial_segments = 48
	deck.mesh = pkm
	var pkmat := StandardMaterial3D.new()
	pkmat.albedo_color = Color("#FFFFFF")
	pkmat.roughness = 0.36
	pkmat.metallic = 0.08
	deck.material_override = pkmat
	deck.position = Vector3(0.0, 0.09, 0.0)
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	turntable.add_child(deck)

	# Crisp PDD Blue accent LED ring around podium lip
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 3.62
	tm.outer_radius = 3.74
	tm.rings = 48
	tm.ring_segments = 10
	ring.mesh = tm
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = GameConfig.ACCENT
	_ring_mat.emission_enabled = true
	_ring_mat.emission = GameConfig.ACCENT
	_ring_mat.emission_energy_multiplier = 1.65
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = _ring_mat
	ring.position = Vector3(0.0, 0.17, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	turntable.add_child(ring)

	# Subtle inner white-blue trim ring
	var inner_ring := MeshInstance3D.new()
	var itm := TorusMesh.new()
	itm.inner_radius = 3.05
	itm.outer_radius = 3.10
	itm.rings = 48
	itm.ring_segments = 6
	inner_ring.mesh = itm
	var imat := StandardMaterial3D.new()
	imat.albedo_color = GameConfig.ACCENT_LIGHT
	imat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	inner_ring.material_override = imat
	inner_ring.position = Vector3(0.0, 0.185, 0.0)
	inner_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	turntable.add_child(inner_ring)

	car_holder = Node3D.new()
	car_holder.name = "PreviewCarHolder"
	car_holder.position = Vector3(0.0, 0.18, 0.0)
	turntable.add_child(car_holder)

	# Clean 3-point soft studio lighting (balanced so white podium stays crisp, never blown out)
	var top_light := OmniLight3D.new()
	top_light.light_color = Color("#FFFFFF")
	top_light.light_energy = 1.05
	top_light.omni_range = 20.0
	top_light.position = Vector3(0.0, 6.4, 0.5)
	add_child(top_light)

	var key_light := OmniLight3D.new()
	key_light.light_color = Color("#FFF7EC")
	key_light.light_energy = 0.85
	key_light.omni_range = 18.0
	key_light.position = Vector3(4.5, 3.8, -5.0)
	add_child(key_light)

	var rim_light := OmniLight3D.new()
	rim_light.light_color = Color("#CBE2FF")
	rim_light.light_energy = 0.78
	rim_light.omni_range = 18.0
	rim_light.position = Vector3(-4.8, 3.0, 4.2)
	add_child(rim_light)


func set_preview(tier: int, skin: Dictionary, animate: bool = true) -> void:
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
	if not animate:
		_cam_dist = _target_cam_dist
	if animate:
		_pop_t = 1.0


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
		if node is MeshInstance3D:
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
	_spin_vel = clampf(step * 42.0, -7.0, 7.0)


func reset_spin() -> void:
	_auto_spin = true
	_spin_vel = 0.0


func tick(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	_cam_dist = lerpf(_cam_dist, _target_cam_dist, clampf(delta * 7.5, 0.0, 1.0))
	if _auto_spin:
		_yaw += delta * 0.38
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

	if _ring_mat != null:
		_ring_mat.emission_energy_multiplier = 1.45 + sin(_clock * 2.6) * 0.25


func get_camera_framing() -> Dictionary:
	## Positions camera dynamically so every car (Mini -> Cybertruck) fits cleanly at 360° above the bottom sheet.
	return {
		"pos": ORIGIN + Vector3(0.0, _cam_dist * 0.34, -_cam_dist),
		"target": ORIGIN + Vector3(0.0, -_cam_dist * 0.145, 0.0),
		"fov": 46.0,
	}
