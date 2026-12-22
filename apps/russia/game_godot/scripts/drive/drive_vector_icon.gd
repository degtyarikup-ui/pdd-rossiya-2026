class_name VectorIcon
extends Control

enum Kind { HEART, HEART_OFF, STAR, TROPHY, PAUSE, SOUND_ON, SOUND_OFF, SHIELD, BOLT, CHECK, LOCK, WRENCH, LIST, BRAKE }

var kind: Kind = Kind.HEART
var color: Color = Color.WHITE


func _init(p_kind: Kind = Kind.HEART, p_color: Color = Color.WHITE, p_size: Vector2 = Vector2(18, 18)) -> void:
	kind = p_kind
	color = p_color
	custom_minimum_size = p_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_icon(p_kind: Kind, p_color: Color) -> void:
	if kind != p_kind or color != p_color:
		kind = p_kind
		color = p_color
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var cx := w * 0.5
	var cy := h * 0.5
	match kind:
		Kind.HEART, Kind.HEART_OFF:
			var pts := PackedVector2Array()
			for i in 24:
				var t := float(i) / 24.0 * TAU
				var x := 16.0 * pow(sin(t), 3.0)
				var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
				pts.append(Vector2(cx + x * w * 0.028, cy + y * h * 0.028 + h * 0.03))
			if kind == Kind.HEART:
				draw_colored_polygon(pts, color)
			else:
				pts.append(pts[0])
				draw_polyline(pts, color, 1.8, true)
		Kind.STAR:
			var pts := PackedVector2Array()
			var r_out := minf(w, h) * 0.46
			var r_in := r_out * 0.44
			for i in 10:
				var a := -PI * 0.5 + float(i) * PI * 0.2
				var r := r_out if i % 2 == 0 else r_in
				pts.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
			draw_colored_polygon(pts, color)
		Kind.TROPHY:
			var cup := PackedVector2Array([
				Vector2(w * 0.22, h * 0.16), Vector2(w * 0.78, h * 0.16),
				Vector2(w * 0.68, h * 0.56), Vector2(w * 0.32, h * 0.56),
			])
			draw_colored_polygon(cup, color)
			draw_rect(Rect2(w * 0.43, h * 0.56, w * 0.14, h * 0.18), color, true)
			draw_rect(Rect2(w * 0.28, h * 0.74, w * 0.44, h * 0.14), color, true)
		Kind.PAUSE:
			var bw := w * 0.20
			var bh := h * 0.52
			var top := (h - bh) * 0.5
			draw_rect(Rect2(cx - bw * 1.4, top, bw, bh), color, true)
			draw_rect(Rect2(cx + bw * 0.4, top, bw, bh), color, true)
		Kind.SOUND_ON, Kind.SOUND_OFF:
			var poly := PackedVector2Array([
				Vector2(w * 0.18, h * 0.38), Vector2(w * 0.38, h * 0.38),
				Vector2(w * 0.62, h * 0.18), Vector2(w * 0.62, h * 0.82),
				Vector2(w * 0.38, h * 0.62), Vector2(w * 0.18, h * 0.62),
			])
			draw_colored_polygon(poly, color)
			if kind == Kind.SOUND_ON:
				draw_arc(Vector2(w * 0.64, cy), w * 0.18, -0.75, 0.75, 10, color, 1.8)
			else:
				draw_line(Vector2(w * 0.70, h * 0.34), Vector2(w * 0.90, h * 0.66), color, 1.8)
				draw_line(Vector2(w * 0.90, h * 0.34), Vector2(w * 0.70, h * 0.66), color, 1.8)
		Kind.SHIELD:
			var sh := PackedVector2Array([
				Vector2(cx, h * 0.10), Vector2(w * 0.84, h * 0.24),
				Vector2(w * 0.78, h * 0.62), Vector2(cx, h * 0.90),
				Vector2(w * 0.22, h * 0.62), Vector2(w * 0.16, h * 0.24),
			])
			draw_colored_polygon(sh, color)
		Kind.BOLT:
			var bt := PackedVector2Array([
				Vector2(w * 0.56, h * 0.08), Vector2(w * 0.20, h * 0.54),
				Vector2(w * 0.48, h * 0.54), Vector2(w * 0.42, h * 0.92),
				Vector2(w * 0.80, h * 0.44), Vector2(w * 0.52, h * 0.44),
			])
			draw_colored_polygon(bt, color)
		Kind.CHECK:
			draw_polyline(PackedVector2Array([
				Vector2(w * 0.18, h * 0.52),
				Vector2(w * 0.42, h * 0.76),
				Vector2(w * 0.84, h * 0.24),
			]), color, maxf(2.0, w * 0.14), true)
		Kind.LOCK:
			draw_arc(Vector2(cx, h * 0.38), w * 0.22, PI, TAU, 12, color, maxf(1.8, w * 0.11))
			draw_rect(Rect2(w * 0.22, h * 0.42, w * 0.56, h * 0.44), color, true)
		Kind.WRENCH:
			draw_line(Vector2(w * 0.22, h * 0.78), Vector2(w * 0.70, h * 0.30), color, maxf(2.2, w * 0.16))
			draw_circle(Vector2(w * 0.72, h * 0.28), w * 0.20, color)
		Kind.LIST:
			for ry: float in [0.26, 0.50, 0.74]:
				draw_rect(Rect2(w * 0.16, h * (ry - 0.06), w * 0.68, h * 0.12), color, true)
		Kind.BRAKE:
			draw_arc(Vector2(cx, cy), w * 0.32, 0.0, TAU, 16, color, maxf(1.8, w * 0.12))
			draw_circle(Vector2(cx, cy), w * 0.16, color)
