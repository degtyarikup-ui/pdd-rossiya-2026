## Shared meshes and a bounded batch of soft light on the road and around the models.
extends RefCounted

const Sculpt := preload("res://scripts/drive/drive_pickup_mesh.gd")
const TINT := {
	"star": Color("#ffb932"), "heart": Color("#ff2950"), "shield": Color("#279fff"),
	"nitro_ram": Color("#ff9a26"), "magnet": Color("#ff4434"), "question": Color("#45acff"),
	"portal": Color("#ff51af"), "slalom": Color("#14ffe2"),
}
const MAX_LIGHTS := 48
const MAX_SPARKS := 48
const RANGE := 62.0

var _models: Dictionary[String, ArrayMesh] = {}
var _finish := ShaderMaterial.new()
var _light := ShaderMaterial.new()
var _batch := MultiMesh.new()
var _stars := MultiMesh.new()
var _star_count := 0
var _sparks := MultiMesh.new()
var _streaks := 0
var _bursts: Array[Dictionary] = []
var _shown := 0
var _reduced := false
var _clock := 0.0
var _player_z := 0.0


func setup(parent: Node3D, reduced: bool) -> void:
	_reduced = reduced
	_finish.shader = preload("res://shaders/drive/pickup_finish.gdshader")
	for kind: String in ["star", "heart", "shield", "magnet", "nitro_ram", "portal", "slalom", "sunset"]:
		_models[kind] = Sculpt.new().build(kind, _finish)
	_stars.mesh = _models["star"]
	_attach(parent, _stars, null, "StarTrails", 64)
	_light.shader = preload("res://shaders/drive/pickup_light.gdshader")
	_light.set_shader_parameter("reduced", reduced)
	# Two quads per item. One lies on the road, the other sits behind the model.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for floor_patch: bool in [false, true]:
		for corner: Vector2 in [
			Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1),
			Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)
		]:
			st.set_uv(corner)
			if floor_patch:
				st.add_vertex(Vector3(corner.x * 1.55, 0.0, corner.y * 1.65))
			else:
				st.add_vertex(Vector3(corner.x * 1.52, corner.y * 1.52, 0.25))
	_batch.mesh = st.commit()
	_attach(parent, _batch, _light, "PickupLight", MAX_LIGHTS)
	var spark_mat := ShaderMaterial.new()
	spark_mat.shader = preload("res://shaders/drive/pickup_spark.gdshader")
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_sparks.mesh = quad
	_attach(parent, _sparks, spark_mat, "PickupSparks", MAX_SPARKS)


func _attach(parent: Node3D, batch: MultiMesh, material: Material, label: String, capacity: int) -> void:
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = material != null
	batch.instance_count = capacity
	batch.visible_instance_count = 0
	var lights := MultiMeshInstance3D.new()
	lights.name = label
	lights.multimesh = batch
	lights.material_override = material
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lights.extra_cull_margin = 2.0
	parent.add_child(lights)


func piece(kind: String) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = kind.capitalize().replace(" ", "")
	item.mesh = _models[kind]
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.rotation.y = PI
	return item


func begin_frame(dt: float, player_z: float, coin_count: int) -> void:
	if coin_count > _stars.instance_count:
		_stars.instance_count = maxi(coin_count, _stars.instance_count * 2)
	_player_z = player_z
	for i in range(_bursts.size() - 1, -1, -1):
		var b := _bursts[i]
		b.age += dt / float(b.duration)
		if b.age >= 1.0:
			_bursts.remove_at(i)
	_shown = 0
	_streaks = 0
	_star_count = 0
	if not _reduced:
		_clock = fmod(_clock + dt, TAU * 10.0)
		_light.set_shader_parameter("clock", _clock)
		_finish.set_shader_parameter("clock", _clock)


func end_frame() -> void:
	_batch.visible_instance_count = _shown
	_stars.visible_instance_count = _star_count
	var count := _streaks
	for b: Dictionary in _bursts:
		var center: Vector3 = b.pos
		# Carry sparks along briefly so they stay by the bonnet at high speed.
		center.z += (_player_z - float(b.start_z)) * 0.82
		var age: float = b.age
		var radius := 1.0 - (1.0 - age) * (1.0 - age)
		var tint: Color = b.tint
		tint.a = 1.0 - smoothstep(0.22, 1.0, age)
		for i in int(b.count):
			if count == MAX_SPARKS:
				break
			var angle := TAU * i / float(b.count) + float(b.spin)
			var ray := Vector3(cos(angle), sin(angle) * 0.78, 0.16 * cos(3.0 * angle))
			var reach := 0.94 + sin(7.3 * angle) * 0.18
			var pos := center + ray * float(b.width) * (0.23 + radius) * reach
			pos.y += age * 0.82
			var size := float(b.width) * (0.135 if i % 2 else 0.22) * (1.0 - age * 0.7)
			var spin := Basis(Vector3.BACK, angle + age * 0.72)
			_sparks.set_instance_transform(count, Transform3D(spin.scaled(Vector3.ONE * size), pos))
			_sparks.set_instance_custom_data(count, tint)
			count += 1
	_sparks.visible_instance_count = count


func collect(pos: Vector3, kind: String) -> void:
	if _reduced:
		return
	var is_star := kind == "star"
	_bursts.append({"pos": pos, "age": 0.0, "start_z": _player_z, "spin": fmod(pos.z, TAU),
		"duration": 0.21 if is_star else 0.34, "width": 0.86 if is_star else 1.44,
		"tint": TINT[kind], "count": 5 if is_star else 10})


func clear() -> void:
	_streaks = 0
	_shown = 0
	_batch.visible_instance_count = 0
	_star_count = 0
	_stars.visible_instance_count = 0
	_sparks.visible_instance_count = 0
	_bursts.clear()


func _illuminate(pos: Vector3, kind: String, scale: float, ground: bool) -> void:
	if _shown >= MAX_LIGHTS or pos.z - _player_z > RANGE:
		return
	var tint: Color = TINT[kind]
	tint.a = float(ground)
	_batch.set_instance_custom_data(_shown, tint)
	_batch.set_instance_transform(_shown, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale), pos))
	_shown += 1


# Keep collision nodes independent of the render batch. A trail of 40 stars
# uses one draw call even when some are in mid-air or following the magnet.
func star(pos: Vector3, phase: float, airborne: bool, pull: Vector3) -> void:
	var distance := pos.z - _player_z
	if distance >= 126.0 or distance < -8.0:
		return
	var swing := 0.0 if _reduced else sin(_clock * 2.8 + phase)
	var lift := 0.0 if _reduced else cos(_clock * 3.6 + phase)
	var face := Basis(Vector3.UP, PI + 0.35 * swing) * Basis(Vector3.RIGHT, -0.16)
	face *= Basis(Vector3.BACK, lift * 0.07)
	pos.y += 0.062 * lift
	if distance > 96.0:
		face = face.scaled(Vector3.ONE * (1.0 - smoothstep(96.0, 126.0, distance)))
	_stars.set_instance_transform(_star_count, Transform3D(face, pos))
	_star_count += 1
	_illuminate(pos, "star", 0.56, not airborne and pos.y < 1.4)
	if not _reduced and not pull.is_zero_approx() and _streaks < MAX_SPARKS / 2:
		# Stretch an existing glint along the pull. Reserve half the pool for impacts.
		var tail := -pull.normalized()
		var side := tail.cross(Vector3(0.0, 0.48, -1.0)).normalized()
		if not side.is_zero_approx():
			var axes := Basis(tail * 1.62, side * 0.19, tail.cross(side))
			_sparks.set_instance_transform(_streaks, Transform3D(axes, pos + tail * 0.88))
			_sparks.set_instance_custom_data(_streaks, Color(1.0, 0.52, 0.06, 0.88))
			_streaks += 1


func pose(root: Node3D, item: Node3D, kind: String, phase: float, base_y: float) -> void:
	var swing := 0.0 if _reduced else sin(_clock * 2.8 + phase)
	var lift := 0.0 if _reduced else cos(_clock * 3.6 + phase)
	var lean := 0.0
	if kind == "magnet":
		lean = -0.46
	elif kind == "nitro_ram":
		lean = -0.56
	var face := Basis(Vector3.UP, PI + swing * 0.30)
	item.basis = face * Basis(Vector3.RIGHT, -0.16) * Basis(Vector3.BACK, lean + lift * 0.07)
	item.position.y = base_y + lift * 0.10
	_illuminate(root.position + item.position, kind, 1.0, true)


func portal(root: Node3D, emblem: Node3D) -> void:
	if not _reduced:
		emblem.rotation.y = PI + sin(_clock * 2.3) * 0.24
		emblem.position.y = 1.63 + cos(_clock * 3.2) * 0.085
	_illuminate(root.position + emblem.position, "portal", 1.42, true)


func slalom(root: Node3D, star: Node3D) -> void:
	if not _reduced:
		star.rotation.y = PI + sin(_clock * 3.1) * 0.33
	_illuminate(root.position + Vector3.UP * 1.6, "slalom", 1.42, true)
