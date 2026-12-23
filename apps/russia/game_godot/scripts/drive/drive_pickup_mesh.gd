## One indexed surface per collectible, including its different finishes.
## Authored facing +Z. The player approaches along +Z, so turn it around on placement.
extends RefCounted

const GOLD := Color("#ffbd19")
const RED := Color("#ff2d29")
const ICE := Color("#e7f5ff")
const BLUE := Color("#178aff")
const INK := Color("#192852")
const STEEL := Color("#939fc0")

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uv := PackedVector2Array()
var _indices := PackedInt32Array()


func build(kind: String, finish: Material) -> ArrayMesh:
	match kind:
		"star": _star()
		"heart": _heart()
		"shield": _shield()
		"magnet": _magnet()
		"nitro_ram": _rocket()
		"portal", "slalom": _hoop(kind == "portal")
		"sunset": _sunset()
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _vertices
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	data[Mesh.ARRAY_TEX_UV] = _uv
	data[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	mesh.surface_set_material(0, finish)
	return mesh


func _point(pos: Vector3, normal: Vector3, tint: Color, glow := 0.0, flame := 0.0) -> void:
	_vertices.append(pos)
	_normals.append(normal.normalized())
	_colors.append(tint)
	_uv.append(Vector2(glow, flame))


func _triangle(a: int, b: int, c: int) -> void:
	# Godot uses clockwise winding. Sweeps may run in either direction.
	var cross := (_vertices[b] - _vertices[a]).cross(_vertices[c] - _vertices[a])
	var flip := cross.dot(_normals[a] + _normals[b] + _normals[c]) > 0.0
	_indices.append(a)
	_indices.append(c if flip else b)
	_indices.append(b if flip else c)


func _join(count: int) -> void:
	var start := _vertices.size() - 2 * count
	for i in count:
		var a := start + i
		var b := start + (i + 1) % count
		_triangle(a, b, a + count)
		_triangle(b, b + count, a + count)


func _cap(count: int, center: Vector3, normal: Vector3, tint: Color, glow := 0.0) -> void:
	var end := _vertices.size()
	_point(center, normal, tint, glow)
	for i in count:
		_triangle(end, end - count + i, end - count + (i + 1) % count)


func _rounded(points: PackedVector2Array, inset: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in points.size():
		var a := points[i].lerp(points[i - 1], inset)
		var b := points[i].lerp(points[(i + 1) % points.size()], inset)
		for j in 4:
			var t := float(j) / 3.0
			outline.append(a.lerp(points[i], t).lerp(points[i].lerp(b, t), t))
	return outline


# Stations run from back to front: outline scale, depth, normal angle, enamel colour.
func _shell(outline: PackedVector2Array, stations: Array, crown: float, center: Color,
		offset := Vector3.ZERO, glow := 0.0) -> void:
	var count := outline.size()
	var directions := PackedVector2Array()
	for i in count:
		var tangent := (outline[i] - outline[i - 1]).normalized() + (outline[(i + 1) % count] - outline[i]).normalized()
		directions.append(Vector2(tangent.y, -tangent.x).normalized())
	var first := _vertices.size()
	for station: Array in stations:
		var angle := deg_to_rad(station[2])
		for j in count:
			var v := outline[j] * float(station[0])
			var side := directions[j] * sin(angle)
			_point(offset + Vector3(v.x, v.y, station[1]), Vector3(side.x, side.y, cos(angle)), station[3], glow)
		if _vertices.size() > first + count:
			_join(count)
	_cap(count, offset + Vector3.BACK * crown, Vector3.BACK, center, glow)
	var back := Geometry2D.triangulate_polygon(outline)
	for i in range(0, back.size(), 3):
		_triangle(first + back[i], first + back[i + 1], first + back[i + 2])


func _star() -> void:
	var shape := PackedVector2Array()
	for i in 10:
		shape.append(Vector2.from_angle(PI * 0.5 + PI * 0.2 * i) * (0.62 if i % 2 == 0 else 0.327))
	_shell(_rounded(shape, 0.16), [
		[0.87, -0.12, 165, Color("#e77406")], [1.0, -0.056, 98, GOLD],
		[1.0, 0.057, 78, Color("#ff9e05")], [0.91, 0.118, 36, Color("#fff58f")],
		[0.82, 0.128, 19, Color("#ffca14")],
	], 0.186, Color("#ffe13d"), Vector3.ZERO, 0.23)


func _heart() -> void:
	var shape := PackedVector2Array()
	for i in 40:
		var t := -TAU * float(i) / 40.0
		shape.append(Vector2(16.0 * sin(t) * sin(t) * sin(t),
				13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t) + 2.0) * 0.056)
	_shell(shape, [
		[0.68, -0.32, 158, Color("#c00a42")], [0.94, -0.19, 122, RED],
		[1.0, 0.0, 90, Color("#fe1742")], [0.94, 0.18, 55, Color("#ff2450")],
		[0.75, 0.312, 31, Color("#ff2842")], [0.5, 0.378, 15, Color("#ff233b")],
	], 0.41, Color("#ff2035"))


func _shield() -> void:
	var outline := _rounded(PackedVector2Array([
		Vector2(0, 0.96), Vector2(-0.43, 0.77), Vector2(-0.85, 0.68), Vector2(-0.81, 0.09),
		Vector2(-0.69, -0.29), Vector2(-0.43, -0.63), Vector2(0, -0.96),
		Vector2(0.43, -0.63), Vector2(0.69, -0.29), Vector2(0.81, 0.09), Vector2(0.85, 0.68), Vector2(0.43, 0.77)
	]), 0.18)
	_shell(outline, [
		[0.93, -0.18, 161, INK], [1.0, -0.10, 108, STEEL], [1.0, 0.07, 82, STEEL],
		[0.94, 0.155, 38, Color.WHITE], [0.83, 0.174, 14, ICE],
		[0.77, 0.112, -42, STEEL], [0.75, 0.052, -56, INK],
	], 0.06, INK)
	# Two blue enamel facets with a clean centre ridge and no seam at the rim.
	for side: float in [-1.0, 1.0]:
		var start := _vertices.size()
		for i in range(25):
			var a := outline[i + 1].lerp(outline[i + 2], 0.5)
			var edge := Vector2(absf(a.x) * side, a.y) * 0.775
			var z := 0.128 + 0.11 * (1.0 - absf(edge.x) / 0.66)
			var tint := Color("#1248ff").lerp(Color("#26baff"), clampf(edge.y + 0.34, 0.0, 1.0))
			_point(Vector3(edge.x, edge.y, z), Vector3(side * 0.44, edge.y * 0.47, 1.0), tint)
		_point(Vector3(0, 0, 0.34), Vector3(side * 0.34, 0.04, 1.0), BLUE if side < 0 else Color("#0965ff"))
		for i in 24:
			_triangle(start + 25, start + i, start + i + 1)


func _magnet() -> void:
	# A continuous U bent from rounded square stock with capped metal pole pieces.
	var section := _rounded(PackedVector2Array([Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]), 0.28)
	var path := []
	for sign_x: float in [-1.0, 1.0]:
		var arm := [
			[0.72, 0.16, ICE], [0.68, 0.207, Color.WHITE], [0.42, 0.207, ICE],
			[0.39, 0.19, STEEL], [0.374, 0.192, Color("#ae1734")], [0.35, 0.21, RED],
		]
		if sign_x > 0:
			arm.reverse()
		for p: Array in arm:
			path.append([Vector2(sign_x * 0.54, p[0]), Vector2(sign_x, 0.0), p[1], p[2]])
		if sign_x < 0:
			for i in 17:
				var dir := Vector2.from_angle(PI + PI * i / 16.0)
				path.append([Vector2(0, -0.11) + dir * 0.54, dir, 0.21, RED])
	for i in path.size():
		var seg: Array = path[i]
		for j in section.size():
			var v := section[j]
			var xy: Vector2 = seg[0] + seg[1] * v.x * seg[2]
			var face := (section[(j + 1) % section.size()] - section[j]).normalized()
			face += (section[j] - section[j - 1]).normalized()
			_point(Vector3(xy.x, xy.y, v.y * seg[2]), Vector3(seg[1].x * face.y, seg[1].y * face.y, -face.x), seg[3])
		if i > 0:
			_join(section.size())
		if i == 0 or i == path.size() - 1:
			var end_start := _vertices.size() - section.size()
			for k in section.size():
				_normals[end_start + k] = Vector3.UP

	# Cap both flat ends after the sweep so the index offsets stay contiguous.
	for first: int in [0, _vertices.size() - section.size()]:
		for k in range(1, section.size() - 1):
			_triangle(first, first + k, first + k + 1)


# A turned profile around Y, or around Z for windows and hoops.
# Each row specifies radius, axial offset, normal slope and colour. Optional
# fields control emission, animated flame displacement and the top gradient.
func _lathe(stations: Array, sides: int, facing := false, offset := Vector3.ZERO) -> void:
	for i in stations.size():
		var row: Array = stations[i]
		var slope := deg_to_rad(row[2])
		var glow := float(row[4]) if row.size() > 4 else 0.0
		var plume := float(row[5]) if row.size() > 5 else 0.0
		for j in sides:
			var dir := Vector2.from_angle(TAU * j / float(sides))
			var q := dir * float(row[0])
			var n := dir * cos(slope)
			var pos := Vector3(q.x, q.y, row[1]) if facing else Vector3(q.x, row[1], q.y)
			var norm := Vector3(n.x, n.y, sin(slope)) if facing else Vector3(n.x, sin(slope), n.y)
			var tint: Color = row[3]
			if row.size() > 6:
				tint = tint.lerp(row[6], 0.5 + dir.y * 0.5)
			_point(pos + offset, norm, tint, glow, plume)
		if i > 0:
			_join(sides)


func _rocket() -> void:
	_lathe([
		[0, -0.74, -90, INK], [0.215, -0.74, -65, INK], [0.244, -0.7, 0, BLUE],
		[0.23, -0.57, 0, BLUE], [0.317, -0.54, -38, Color("#0645da")], [0.34, -0.36, -12, BLUE],
		[0.342, -0.351, -12, ICE], [0.385, 0, 0, ICE], [0.35, 0.36, 12, Color.WHITE],
		[0.348, 0.38, 12, RED], [0.28, 0.59, 25, RED], [0.16, 0.79, 38, RED],
		[0.057, 0.91, 55, RED], [0.0, 0.93, 90, RED],
	], 20)
	for side: float in [-1.0, 1.0]:
		var fin := PackedVector2Array([Vector2(0.23, 0.06), Vector2(0.54, -0.19),
			Vector2(0.65, -0.70), Vector2(0.24, -0.5)])
		for i in fin.size():
			fin[i] = Vector2((fin[i].x - 0.41) * side, fin[i].y + 0.34)
		if side > 0:
			fin.reverse()
		_shell(_rounded(fin, 0.14), [[0.84, -0.1, 155, RED], [1.0, 0, 90, RED], [0.88, 0.10, 38, RED]],
				0.13, RED, Vector3(side * 0.41, -0.34, 0.0))
	_lathe([[0.183, 0, 0, STEEL], [0.195, 0.062, 0, STEEL], [0.165, 0.09, 68, Color.WHITE],
		[0.135, 0.09, 84, ICE], [0.13, 0.081, 33, INK], [0.115, 0.10, 53, Color("#074bc9")],
		[0, 0.135, 90, BLUE]], 16, true, Vector3(0, 0.055, 0.32))
	_lathe([[0, -1.26, -60, Color("#ff8312"), 1.0, 1.0], [0.13, -1.03, -26, GOLD, 1.0, 0.42],
		[0.166, -0.87, 0, Color("#fff759"), 1.0, 0.23], [0.125, -0.735, 10, Color("#ffffe0"), 1.0]], 12)


func _hoop(portal: bool) -> void:
	var aqua := Color("#18ffe7")
	var pink := Color("#ff3688")
	var base := Color("#6531de") if portal else Color("#0356aa")
	var top := pink if portal else Color("#2bcbff")
	_lathe([
		[1.24, -0.16, -170, INK], [1.50, -0.16, -20, base], [1.54, -0.09, 0, base],
		[1.54, 0.06, 0, base], [1.50, 0.13, 50, aqua, 0.92, 0, top],
		[1.43, 0.15, 90, aqua, 1.0, 0, top], [1.397, 0.12, 112, base, 0.6],
		[1.32, 0.12, 90, INK], [1.29, 0.13, 120, ICE, 0.96],
		[1.25, 0.12, 141, top, 1.0, 0, aqua], [1.22, 0.06, 180, base], [1.24, -0.16, 180, INK],
	], 48, true)


func _sunset() -> void:
	# Slatted sunset. Each strip has real depth and follows the circular horizon.
	for band in [Vector2(-0.60, -0.495), Vector2(-0.395, -0.29), Vector2(-0.19, -0.085), Vector2(0.01, 0.646)]:
		var count := 22 if band.y > 0 else 4
		for i in count + 1:
			var y := lerpf(band.x, band.y, float(i) / count)
			var x := sqrt(0.65 * 0.65 - y * y)
			var tint := Color("#ff245b").lerp(Color("#fff77b"), (y + 0.55) * 0.88)
			for side: Vector2 in [Vector2(-x, 0.048), Vector2(x, 0.048), Vector2(x, -0.048), Vector2(-x, -0.048)]:
				_point(Vector3(side.x, y, side.y), Vector3(side.x, 0, side.y * 12.0), tint, 0.85)
			if i > 0:
				_join(4)
			if i == 0 or i == count:
				var k := _vertices.size() - 4
				var normal := Vector3.DOWN if i == 0 else Vector3.UP
				for j in 4:
					_normals[k + j] = normal
				_triangle(k, k + 1, k + 2)
				_triangle(k + 2, k + 3, k)
