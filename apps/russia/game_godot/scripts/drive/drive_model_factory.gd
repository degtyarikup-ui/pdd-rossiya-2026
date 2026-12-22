class_name ModelFactory
extends RefCounted

static var _scene_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}
static var _npc_shader: Shader
static var _baked_material: ShaderMaterial
static var _contact_mesh: PlaneMesh
static var _contact_mat: ShaderMaterial


static func _get_npc_shader() -> Shader:
	if _npc_shader == null:
		_npc_shader = load("res://shaders/npc_vehicle.gdshader")
	return _npc_shader


static func make_vehicle_material(paint: Color, leopard: bool = false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _get_npc_shader()
	mat.set_shader_parameter("paint_colour", Vector3(paint.r, paint.g, paint.b))
	mat.set_shader_parameter("cab_colour", Vector3(paint.r, paint.g, paint.b))
	mat.set_shader_parameter("leopard", leopard)
	return mat


static func baked_material() -> ShaderMaterial:
	if _baked_material == null:
		_baked_material = ShaderMaterial.new()
		_baked_material.shader = load("res://shaders/baked.gdshader")
	return _baked_material


static func contact_mesh() -> PlaneMesh:
	if _contact_mesh == null:
		_contact_mesh = PlaneMesh.new()
		_contact_mesh.size = Vector2(2.0, 2.0)
	return _contact_mesh


static func contact_material() -> ShaderMaterial:
	if _contact_mat == null:
		_contact_mat = ShaderMaterial.new()
		_contact_mat.shader = load("res://shaders/contact.gdshader")
	return _contact_mat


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
	sh.mesh = contact_mesh()
	sh.material_override = contact_material()
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sh.position = Vector3(0.0, 0.03, 0.0)
	sh.scale = Vector3(hw * 1.45, 1.0, hl * 1.32)
	parent.add_child(sh)


static func build_player_car(car_id: String, paint: Color, leopard: bool = false) -> Node3D:
	var path := "res://models/vehicles/%s.glb" % car_id
	var scene := load_scene(path)
	var holder := Node3D.new()
	holder.name = "CarModel_%s" % car_id
	if scene == null:
		return holder
	var car := scene.instantiate() as Node3D
	repaint_vehicle(car, paint, leopard)
	holder.add_child(car)
	var dims: Vector2 = GameConfig.CAR_DIMS.get(car_id, Vector2(0.9, 2.0))
	_add_contact_shadow(holder, dims.x, dims.y)
	return holder


static func repaint_vehicle(root: Node3D, paint: Color, leopard: bool = false) -> void:
	var shared: ShaderMaterial = null
	var legacy: ShaderMaterial = null
	var tint := Vector3(paint.r, paint.g, paint.b)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var source := mi.mesh.surface_get_material(i)
			var current := mi.get_surface_override_material(i)
			if source == null:
				continue
			if source.resource_name == "baked":
				if shared == null:
					shared = current as ShaderMaterial if current is ShaderMaterial else make_vehicle_material(paint, leopard)
					shared.set_shader_parameter("paint_colour", tint)
					shared.set_shader_parameter("cab_colour", tint)
					shared.set_shader_parameter("leopard", leopard)
				if current != shared:
					mi.set_surface_override_material(i, shared)
			elif source.resource_name == "paint":
				if leopard:
					if legacy == null:
						legacy = current as ShaderMaterial if current is ShaderMaterial else make_vehicle_material(paint, true)
						legacy.set_shader_parameter("paint_colour", tint)
						legacy.set_shader_parameter("legacy_body", true)
						legacy.set_shader_parameter("leopard", true)
					if current != legacy:
						mi.set_surface_override_material(i, legacy)
				else:
					var own := current as BaseMaterial3D if current is BaseMaterial3D else source.duplicate() as BaseMaterial3D
					if own != null:
						own.albedo_color = paint
						if current != own:
							mi.set_surface_override_material(i, own)
			elif current == null and source is BaseMaterial3D and source.resource_name == "lens":
				var arrays := mi.mesh.surface_get_arrays(i)
				if arrays.size() > Mesh.ARRAY_COLOR and arrays[Mesh.ARRAY_COLOR] != null:
					var lens := source.duplicate() as BaseMaterial3D
					lens.vertex_color_use_as_albedo = true
					mi.set_surface_override_material(i, lens)


static func build_traffic_vehicle(kind: String, paint: Color) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Traffic_%s" % kind
	var is_passenger := kind in ["hatch", "sedan", "coupe", "wagon", "suv", "pickup"]
	var path := "res://models/vehicles/%s.glb" % kind if is_passenger else "res://models/road/%s.glb" % kind
	var scene := load_scene(path)
	if scene != null:
		var model := scene.instantiate() as Node3D
		if is_passenger:
			repaint_vehicle(model, paint, false)
		else:
			# Road models use baked vertex colors; apply slight paint tint on baked surface if present
			var mat := make_vehicle_material(paint, false)
			for node in model.find_children("*", "MeshInstance3D", true, false):
				var mi := node as MeshInstance3D
				if mi.mesh == null:
					continue
				for i in mi.mesh.get_surface_count():
					var src := mi.mesh.surface_get_material(i)
					if src != null and src.resource_name == "baked":
						mi.set_surface_override_material(i, mat)
					elif src != null and src.resource_name == "paint":
						var own := src.duplicate() as BaseMaterial3D
						if own != null:
							own.albedo_color = paint
							mi.set_surface_override_material(i, own)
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
	return inst


static func build_cone_mascot() -> Node3D:
	var path := "res://models/mascot/cone-mascot.glb"
	var scene := load_scene(path)
	if scene == null:
		return Node3D.new()
	var inst := scene.instantiate() as Node3D
	inst.name = "ConeMascot"
	return inst
