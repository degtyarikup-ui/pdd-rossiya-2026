extends Button

# Floor-hinged pedal in a fixed thumb target. The hinge and each layer of
# the pad use one rigid transform, projected into the HUD without a viewport.
const SIDE := 90
const DOWN := 0.09
const HOLD := 0.055
const RETURN := 0.26
const BOLT := [Vector2(0, -20), Vector2(-14, 3), Vector2(-2, 3),
		Vector2(-5, 20), Vector2(14, -6), Vector2(2, -6), Vector2(9, -20)]

var turbo: bool
var charge := 0.0
var active := false
var travel := 0.0
var _held := false
var _elapsed := 0.0
var _reduce_motion: bool
var _face: PackedVector2Array
var _pose: Transform3D
var _tread := _plate(21, 6, 2.5)


func _init(is_turbo: bool, reduce_motion: bool) -> void:
	turbo = is_turbo
	_reduce_motion = reduce_motion
	custom_minimum_size = Vector2.ONE * SIDE
	focus_mode = Control.FOCUS_NONE
	accessibility_name = Ui.t("drivePlayTurbo" if turbo else "drivePlayBrake")
	var empty := StyleBoxEmpty.new()
	for style in ["normal", "hover", "focus", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(style, empty)
	_face = _plate(56, 82, 11, 5) if turbo else _plate(82, 56, 11, -3)
	button_down.connect(func():
		_held = true
		_start_stroke()
	)
	button_up.connect(func(): _held = false)
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			_reset_stroke()
	)
	set_process(false)


func set_active(value: bool) -> void:
	if active == value:
		return
	active = value
	# Swipes and taps share the stroke. A tap already started it on touch-down.
	if active and not is_processing():
		_start_stroke()
	queue_redraw()


func set_charge(value: float, boosting: bool) -> void:
	var ready := value >= 0.999 and not boosting
	# One update per visible step, even if the simulation adds charge every frame.
	var level := 1.0 if ready or boosting else floorf(clampf(value, 0.0, 1.0) * 82.0) / 82.0
	if charge != level:
		charge = level
		queue_redraw()
	if disabled != (not ready):
		disabled = not ready
		mouse_filter = MOUSE_FILTER_STOP if ready else MOUSE_FILTER_IGNORE
	set_active(boosting)


func _start_stroke() -> void:
	_elapsed = 0.0
	set_process(true)


func _reset_stroke() -> void:
	set_process(false)
	_elapsed = 0.0
	_held = false
	travel = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if _held and _elapsed >= DOWN + HOLD:
		return
	_elapsed += delta
	# A quick tap still completes the stroke. A held pedal waits at its stop.
	if _held:
		_elapsed = minf(_elapsed, DOWN + HOLD)
	if _elapsed < DOWN:
		travel = 1.0 - pow(1.0 - _elapsed / DOWN, 2)
	elif _elapsed <= DOWN + HOLD:
		travel = 1.0
	else:
		var t := (_elapsed - DOWN - HOLD) / RETURN
		if t >= 1.0:
			_reset_stroke()
			return
		# One small overshoot, then settle with zero velocity.
		travel = (1.0 - t) * (1.0 - t) * (1.0 - 2.6 * t)
	queue_redraw()


# Four rounded corners, with a slightly narrower heel or toe.
static func _plate(w: float, h: float, radius: float, taper: float = 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 4:
		var lower := i < 2
		var half_width := w * 0.5 + minf(0.0, taper if lower else -taper)
		var x := (half_width - radius) * (1 if i == 0 or i == 3 else -1)
		var y := (h * 0.5 - radius) * (1 if lower else -1)
		for j in 5:
			points.append(Vector2(x, y) + Vector2.from_angle((i + j * 0.25) * PI * 0.5) * radius)
	return points


func _layer(points: PackedVector2Array, color: Color, z: float, offset := Vector2.ZERO) -> void:
	var polygon := PackedVector2Array()
	for v in points:
		var p := _pose * Vector3(v.x + offset.x, v.y + offset.y, z)
		polygon.append(size * 0.5 + Vector2(p.x, p.y) * (340.0 / (340.0 - p.z)))
	draw_colored_polygon(polygon, color)
	polygon.append(polygon[0])
	draw_polyline(polygon, color, 0.8, true)


# On release, a brief rim passes beyond the thumb while the pad springs back.
func _release_rim(color: Color) -> void:
	if _reduce_motion or _elapsed <= DOWN + HOLD:
		return
	var t := (_elapsed - DOWN - HOLD) / RETURN
	var edge := PackedVector2Array()
	for v in _face:
		edge.append(size * 0.5 + v + v.normalized() * (2.0 + 12.0 * t))
	edge.append(edge[0])
	draw_polyline(edge, Color(color, 0.82 * (1.0 - t)), 3.0 - 2.0 * t, true)


func _draw() -> void:
	var depth := 0.0 if _reduce_motion else travel
	var rotation_x := Basis(Vector3.RIGHT, deg_to_rad(22.0 + depth * 22.0))
	var half_h := 41.0 if turbo else 28.0
	var pivot := Vector3(0, half_h * 0.93 + 1.5, -6.0 * depth)
	_pose = Transform3D(rotation_x, pivot - rotation_x.y * half_h)
	var press := clampf(travel, 0.0, 1.0)
	var ink := Color("#182436")
	_release_rim(Color("#59c9ff") if turbo else Color("#ff5943"))
	_layer(_face, ink, -8.0)
	if turbo:
		var blue := Ui.c("accent")
		_layer(_face, Color("#104999").lerp(blue, press), -3.0)
		if charge < 1.0:
			_layer(_face, Color("#536882"), 7.0)
		if charge > 0.0:
			var fill := blue.lerp(Color("#43baff"), press)
			if charge >= 1.0:
				_layer(_face, fill, 7.0)
			else:
				var y := half_h * (1.0 - 2.0 * charge)
				var mask := PackedVector2Array([Vector2(-32, y), Vector2(32, y), Vector2(32, 42), Vector2(-32, 42)])
				for part in Geometry2D.intersect_polygons(_face, mask):
					_layer(part, fill, 7.0)
		_layer(PackedVector2Array(BOLT), Color("#ffdc54") if active else Color.WHITE, 8.0)
	else:
		var red := Color("#ff4736")
		_layer(_face, red if active else Color("#acbecf"), -3.0)
		_layer(_face, Color("#f4f7fb").lerp(Color("#ffdbce"), press), 7.0)
		for i in 3:
			var lit := active or press > 0.25 * (3 - i)
			for x in [-13, 13]:
				_layer(_tread, red if lit else ink, 8.5, Vector2(x, (i - 1) * 13))
