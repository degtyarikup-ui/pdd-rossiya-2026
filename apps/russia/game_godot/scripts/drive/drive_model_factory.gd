class_name ModelFactory
extends RefCounted

static var _scene_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}
static var _clearcoats := {}
static var _prop_material: StandardMaterial3D


static func load_scene(path: String) -> PackedScene:
	if not _scene_cache.has(path):
		var scene := load(path) as PackedScene
		if scene == null:
			push_warning("ModelFactory: failed to load scene %s" % path)
			return null
		_scene_cache[path] = scene
	return _scene_cache[path]


static func mesh_of(path: String) -> Mesh:
	if _mesh_cache.has(path):
		return _mesh_cache[path]
	var scene := load_scene(path)
	if scene == null:
		return null
	var root := scene.instantiate()
	var found: Mesh = null
	for node in root.find_children("*", "MeshInstance3D", true, false):
		found = (node as MeshInstance3D).mesh
		if found != null:
			break
	root.free()
	_mesh_cache[path] = found
	return found


static func _add_contact_shadow(parent: Node3D, hw: float, hl: float) -> void:
	var sh := MeshInstance3D.new()
	sh.name = "ContactShadow"
	sh.mesh = Models.contact_mesh()
	sh.material_override = Models.contact_material()
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sh.position = Vector3(0.0, 0.03, 0.0)
	sh.scale = Vector3(hw * 1.45, 1.0, hl * 1.32)
	parent.add_child(sh)


static func build_player_car(car_id: String, paint: Color, leopard: bool = false) -> Node3D:
	var holder := Node3D.new()
	holder.name = "CarModel_%s" % car_id
	holder.tree_exiting.connect(Models.release_geometry.bind(holder), CONNECT_ONE_SHOT)
	var car := Models.player_car(car_id, paint, leopard)
	holder.add_child(car)
	# Just the body gets the clear coat. Lenses, rubber and wheel hubs keep
	# their original materials. Cyber has separate solid and glass surfaces.
	for mesh: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		var kind := 0
		if mesh.name == "cyber_paint":
			kind = 1
		elif mesh.name == "cyber_glass":
			kind = 2
		elif mesh.name != "body":
			continue
		if not _clearcoats.has(kind):
			var coat := ShaderMaterial.new()
			coat.shader = preload("res://shaders/drive/car_finish.gdshader")
			coat.set_shader_parameter("surface_kind", kind)
			_clearcoats[kind] = coat
		mesh.material_overlay = _clearcoats[kind]
	var dims: Vector2 = GameConfig.CAR_DIMS.get(car_id, Vector2(0.9, 2.0))
	_add_contact_shadow(holder, dims.x, dims.y)
	return holder


static func repaint_vehicle(root: Node3D, paint: Color, leopard: bool = false) -> void:
	Models.repaint_player(root, paint, leopard)


static func build_traffic_vehicle(kind: String, paint: Color) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Traffic_%s" % kind
	# Use Live City's single-surface LOD mesh, including lamp roles and tyre pivots.
	var model := MeshInstance3D.new()
	model.name = "body"
	model.mesh = Models.traffic_mesh(kind) if kind in Models.CARS else Models.mesh_of("res://models/road/%s.glb" % kind)
	var mat := Models.vehicle_material(paint)
	mat.set_shader_parameter("animate_wheels", true)
	model.material_override = mat
	holder.add_child(model)
	var dims: Vector2 = GameConfig.TRAFFIC_DIMS.get(kind, Vector2(0.95, 2.2))
	_add_contact_shadow(holder, dims.x, dims.y)
	return holder


static func build_parking_prop(name: String) -> Node3D:
	var path := "res://scenery/parking/%s.glb" % name
	var scene := load_scene(path)
	if scene == null:
		return Node3D.new()
	var inst := scene.instantiate() as Node3D
	inst.name = "Prop_%s" % name
	# Safety colours are encoded on the parking props' vertices.
	if _prop_material == null:
		_prop_material = StandardMaterial3D.new()
		_prop_material.vertex_color_use_as_albedo = true
		_prop_material.roughness = 0.85
	for mesh: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(i)
			if source != null and source.resource_name == "scenery":
				mesh.set_surface_override_material(i, _prop_material)
	return inst


static func build_cone_mascot() -> Node3D:
	var path := "res://models/mascot/cone-mascot.glb"
	var scene := load_scene(path)
	if scene == null:
		return Node3D.new()
	var inst := scene.instantiate() as Node3D
	inst.name = "ConeMascot"
	return inst
