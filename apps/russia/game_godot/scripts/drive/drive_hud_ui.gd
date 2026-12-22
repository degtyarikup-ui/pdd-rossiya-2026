class_name HudUI
extends CanvasLayer

signal start_requested()
signal restart_requested()
signal resume_requested()
signal pause_requested()
signal exit_to_menu_requested()
signal exit_to_app_requested()
signal skin_selected(skin_id: String)
signal car_selected(tier: int)
signal tuning_bought(key: String)
signal garage_opened()
signal garage_closed()
signal garage_preview_changed(tier: int, skin_id: String)
signal garage_dragged(dx: float)
signal mode_selected(mode_id: String)
signal turbo_button_pressed()
signal brake_button_pressed()
signal sound_toggled(enabled: bool)
signal voice_toggled(enabled: bool)
signal debug_unlocked()

const DEBUG_TAP_COUNT := 7
const DEBUG_TAP_GAP_MSEC := 3000

var _f_med: Font
var _f_semi: Font
var _f_bold: Font
var _f_extra: Font

# Root overlays
var glitch_layer: CanvasLayer
var debug_panel: DebugPanel
var title_root: Control
var play_hud: Control
var question_panel: PanelContainer
var garage_overlay: Control
var menu_overlay: Control
var pause_overlay: Control
var gameover_overlay: Control
var mistakes_overlay: Control
var fx_layer: Control

# Title and sheets
var _reduce_motion := Host.user_args().has("--reduce-motion")
var _text_scale := Ui.text_scale()
var lbl_title_coins: Label
var btn_title_missions: Button
var btn_title_sound: Button
var btn_title_voice: Button
var btn_title_debug: Button
var btn_title_play: Button
var btn_title_garage: Button
var btn_settings: Button
var btn_mode: Button
var lbl_mode: Label
var _mission_dot: Panel
var _debug_tap_count := 0
var _debug_last_tap_msec := -1
var _debug_is_unlocked := false
var debug_tools_available := false
var _sheet: PanelContainer
var _sheet_padding: MarginContainer
var _sheet_heading: Label
var _sheet_scroll: ScrollContainer
var _sheet_content: VBoxContainer
var _settings: VBoxContainer
var _sheet_id := ""
var _sheet_anim: Tween

var _controls: VBoxContainer
var _modes: VBoxContainer
const MISSIONS := {
	"collect_stars": "driveCollectStars", "answer_correct": "driveCorrect",
	"near_miss": "driveOvertake", "speed_camera": "driveCameras",
	"yield_emergency": "driveYield", "green_wave": "driveGreen",
	"use_turbo": "driveUseTurbo", "distance_run": "driveTravel",
	"fork_choose": "driveFork", "bus_lane_clean": "driveBus",
}

# Play HUD widgets
var lbl_score: Label
var lbl_stars_run: Label
var lbl_tier: Label
var lbl_combo: Label
var tier_pill: PanelContainer
var combo_pill: PanelContainer
var hp_icons: Array[Label] = []
var _health_count: Label
var _ride_hp := -1
var _ride_max_hp := -1
var _ride_top: VBoxContainer
var _ride_bottom: MarginContainer
var _ride_streak: HBoxContainer
var _speed_value: Label
var _exam: Label
var _turbo_icon: TextureRect
var _turbo_ring: MeterArc
var _effects: Dictionary = {}
var _bonus: PanelContainer
var _bonus_icon: Label
var _bonus_points: Label
var _bonus_left := 0.0
var _turbo_active := false
var btn_pause: Button
var btn_turbo: Button
var btn_brake: Button
var telemetry_pill: PanelContainer
var lbl_telemetry: Label
var buff_bar: GridContainer
var vice_pill: PanelContainer
var lbl_vice_timer: Label
var prog_vice_timer: ProgressBar
var event_banner: PanelContainer
var event_badge: PanelContainer
var lbl_event_badge: Label
var lbl_event_text: Label
var hint_banner: PanelContainer
var lbl_hint: Label
var _hint_t := 0.0
var _event_t := 0.0
var _turbo_is_ready := false

# Question widgets
var _lane_header: HBoxContainer
var _lane_indicator: Label
var _feedback_icon: Label
var _question_rewards: HBoxContainer
var _mission_stars := 0
var _question_stars := 0
var _question_healed := false
var _answer_icons: Array[Label] = []
var _selected_answer := -2
var _physical_lane := -1
var _lane_map: HBoxContainer
var _lane_cells: Array[Label] = []
var _lane_answers: Array[int] = []
var _lane_prompt: Label
var _answer_sheet: PanelContainer
var _answer_motion: Tween
var q_image_rect: TextureRect
var _answer_numbers: Array[Label] = []
var q_text_label: Label
var q_answers_box: VBoxContainer
var q_answer_chips: Array[PanelContainer] = []
var q_answer_labels: Array[Label] = []
var q_feedback_banner: PanelContainer
var q_feedback_label: Label
var _current_q_data: Dictionary = {}
var _q_hide_timer := 0.0
var _q_shown_result := false

# 3D Showroom Garage widgets
var lbl_garage_coins: Label
var garage_body: VBoxContainer
var _garage_tab := "cars"
var _garage_tabs: Dictionary = {}
var _garage_return_to_results := false
var _preview_tier := 0
var _preview_skin := "pdd_blue"
var _garage_dragging := false
var _garage_last_x := 0.0
var _garage_rotate_hint: Label
var _garage_swipe_start := Vector2.ZERO


# Missions widgets
var missions_list: VBoxContainer

# Game Over widgets
var _results: DriveResults
var _mistake_scroll: ScrollContainer
var mistakes_list: VBoxContainer

# FX state
var glitch_rect: ColorRect
var glitch_mat: ShaderMaterial
var _speed_lines_alpha := 0.0
var _damage_flash := 0.0
var _glitch_alpha := 0.0
var _fever_alpha := 0.0
var _flat_alpha := 0.0
var _surge_alpha := 0.0
var _lightning_alpha := 0.0
var _splash_alpha := 0.0
var _splash_is_ice := false
var _fx_clock := 0.0
var _active_popups: Array[Dictionary] = []
var _last_mistakes: Array[Dictionary] = []
var _question_bank_ref: QuestionBank
var _safe_top := 0.0
var _safe_bottom := 0.0
var _title_top_m: MarginContainer
var _title_bot_m: MarginContainer
var _play_top_m: MarginContainer
var _garage_top_m: MarginContainer
var _garage_drag_area: Control
var _garage_sheet: PanelContainer
var _garage_sheet_m: MarginContainer
var _mistakes_m: MarginContainer
var btn_title_close: Button


func _ready() -> void:
	layer = 10
	_f_med = Ui.font(500)
	_f_semi = Ui.font(600)
	_f_bold = Ui.font(700)
	_f_extra = Ui.font(800)

	_preview_tier = SaveData.selected_car_tier
	_preview_skin = SaveData.selected_skin

	_build_fx_layer()
	_build_title_overlay()
	_build_play_hud()
	_build_question_panel()
	_build_garage_overlay()
	_build_menu_sheet()
	_build_gameover_overlay()
	_build_mistakes_overlay()
	_build_debug_panel()

	get_viewport().size_changed.connect(func(): apply_insets(_safe_top, _safe_bottom))
	apply_insets(0, 0)
	show_title()


func apply_insets(top_px: float, bottom_px: float) -> void:
	_safe_top = maxf(0.0, top_px)
	_safe_bottom = maxf(0.0, bottom_px)
	var ti := roundi(_safe_top)
	var bi := roundi(_safe_bottom)
	var gutter := _menu_gutter()
	_title_top_m.add_theme_constant_override("margin_top", 12 + ti)
	for side in ["left", "right"]:
		_title_top_m.add_theme_constant_override("margin_" + side, gutter + 20)
		_title_bot_m.add_theme_constant_override("margin_" + side, gutter + 20)
	_title_bot_m.add_theme_constant_override("margin_bottom", 16 + bi)
	if debug_panel != null:
		debug_panel.apply_insets(_safe_top, _safe_bottom)
	_layout_menu_sheet()
	_layout_play(ti, bi)
	_layout_garage(ti, bi)
	_layout_results(ti, bi)


func set_question_bank(qb: QuestionBank) -> void:
	_question_bank_ref = qb


func _box(color: Color, radius: int = 12, border_col: Color = Color.TRANSPARENT, border_w: int = 0) -> StyleBoxFlat:
	var s := Ui.box(color, radius)
	if border_w > 0:
		s.set_border_width_all(border_w)
		s.border_color = border_col
	return s


func _make_label(text: String, font: Font, size: int, color: Color = GameConfig.TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _make_button(text: String, bg: Color, text_col: Color, font_size: int = 15, radius: int = 12, min_h: int = 46) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_h)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _f_bold if font_size >= 14 else _f_semi)
	b.add_theme_font_size_override("font_size", font_size)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var ink := text_col if state != "disabled" else Ui.c("secondary")
		var tone := bg
		if state != "normal" and state != "disabled":
			var amount := 0.045 if state == "hover" else 0.1
			tone = bg.lerp(text_col, amount) if bg.a > 0.0 else Color(text_col, amount)
		b.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", ink)
		b.add_theme_stylebox_override(state, Ui.box(tone, radius))
	if radius > 0 and not _reduce_motion:
		MiniGameResults._connect_button_feedback(b)
	return b


func _icon_button(code: int, title: String, bg: Color, fg: Color, side: int = 44) -> Button:
	var button := MiniGameResults.chrome_button(code, title, fg, bg, side, 24)
	button.focus_mode = Control.FOCUS_NONE
	return button


func _balance_pill(amount: Label) -> PanelContainer:
	var pill := PanelContainer.new()
	var box := Ui.box(Ui.c("card"), MiniGameHud.RADIUS)
	box.content_margin_left = 10
	box.content_margin_right = 14
	pill.add_theme_stylebox_override("panel", box)
	pill.custom_minimum_size.y = 44
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	row.add_child(_symbol(MiniGameHud.ICON_STAR, 22, Ui.c("gold")))
	row.add_child(amount)
	pill.add_child(row)
	return pill


func _symbol(code: int, size: int, color: Color) -> Label:
	var glyph := Ui.icon(code, size, color)
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return glyph


# --- Restrained screen-space FX layer ---
class FxCanvas:
	extends Control
	var speed_alpha := 0.0
	var damage_alpha := 0.0
	var glitch_alpha := 0.0
	var fever_alpha := 0.0
	var flat_alpha := 0.0
	var surge_alpha := 0.0
	var lightning_alpha := 0.0
	var splash_alpha := 0.0
	var splash_is_ice := false
	var clock := 0.0

	func _draw() -> void:
		var s := size
		var center := s * 0.5
		if speed_alpha > 0.05:
			var count := 14
			var half := s * 0.5
			for i in count:
				var ang := (float(i) + 0.5) / float(count) * TAU
				var dir := Vector2(cos(ang), sin(ang))
				# Skip the narrow top/bottom vertical corridor so lines never slice the sky or horizon
				if absf(dir.x) < 0.28:
					continue
				var pulse := fmod(clock * 3.6 + float(i) * 0.37, 0.16)
				var start_pt := center + Vector2(dir.x * half.x * (0.80 + pulse), dir.y * half.y * (0.82 + pulse))
				var end_pt := center + Vector2(dir.x * half.x * 1.18, dir.y * half.y * 1.18)
				draw_line(start_pt, end_pt, Color(1.0, 1.0, 1.0, speed_alpha * 0.22), 1.5)
		if flat_alpha > 0.02:
			var fp := 0.45 + absf(sin(clock * 9.0)) * 0.55
			draw_rect(Rect2(Vector2.ZERO, s), Color(0.93, 0.27, 0.13, flat_alpha * fp * 0.24), false, 8.0)
		if surge_alpha > 0.02:
			var flip := fmod(clock * 5.0, 1.0) > 0.5
			draw_rect(Rect2(0, 0, 10, s.y), Color(0.93, 0.27, 0.13, surge_alpha * (0.35 if flip else 0.08)), true)
			draw_rect(Rect2(s.x - 10, 0, 10, s.y), Color(0.02, 0.45, 0.97, surge_alpha * (0.08 if flip else 0.35)), true)
		if lightning_alpha > 0.02:
			draw_rect(Rect2(Vector2.ZERO, s), Color(0.94, 0.96, 1.0, lightning_alpha * 0.36), true)
		if damage_alpha > 0.02:
			draw_rect(Rect2(Vector2.ZERO, s), Color(0.93, 0.27, 0.13, damage_alpha * 0.28), true)
		if splash_alpha > 0.02:
			var sc := Color(0.86, 0.96, 1.0, splash_alpha * 0.52) if splash_is_ice else Color(0.55, 0.84, 1.0, splash_alpha * 0.48)
			for di in 12:
				var side_x := (0.04 + fmod(float(di) * 0.13, 0.20)) if di % 2 == 0 else (0.96 - fmod(float(di) * 0.11, 0.20))
				var dy := 0.18 + fmod(float(di) * 0.19, 0.68)
				var rad := 7.0 + float(di % 4) * 5.0
				draw_circle(Vector2(s.x * side_x, s.y * dy), rad, sc)
				draw_circle(Vector2(s.x * side_x - rad * 0.25, s.y * dy - rad * 0.25), rad * 0.32, Color(1.0, 1.0, 1.0, splash_alpha * 0.42))


func _build_fx_layer() -> void:
	glitch_layer = CanvasLayer.new()
	glitch_layer.name = "GlitchWorldLayer"
	glitch_layer.layer = 5
	add_child(glitch_layer)

	glitch_rect = ColorRect.new()
	glitch_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	glitch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glitch_mat = ShaderMaterial.new()
	glitch_mat.shader = load("res://shaders/drive/glitch_overlay.gdshader")
	glitch_mat.set_shader_parameter("strength", 0.0)
	glitch_rect.material = glitch_mat
	glitch_rect.visible = false
	glitch_layer.add_child(glitch_rect)

	var canvas := FxCanvas.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	fx_layer = canvas


func _build_debug_panel() -> void:
	debug_panel = DebugPanel.new()
	debug_panel.visible = false
	debug_panel.closed.connect(func(): debug_panel.visible = false)
	debug_panel.debug_exited.connect(func():
		set_debug_mode_active(false)
		debug_panel.visible = false
	)
	add_child(debug_panel)


func set_debug_mode_active(active: bool) -> void:
	_debug_is_unlocked = active
	btn_title_debug.visible = active or debug_tools_available


func is_debug_mode_active() -> bool:
	return _debug_is_unlocked


func open_debug_panel() -> void:
	if not pause_overlay.visible:
		_close_sheet()
	set_debug_mode_active(true)
	debug_panel.visible = true
	debug_panel._refresh()


func _handle_stars_tap() -> void:
	var now := Time.get_ticks_msec()
	if _debug_last_tap_msec < 0 or now - _debug_last_tap_msec > DEBUG_TAP_GAP_MSEC:
		_debug_tap_count = 0
	_debug_last_tap_msec = now
	_debug_tap_count += 1
	if _debug_tap_count >= DEBUG_TAP_COUNT:
		_debug_tap_count = 0
		SoundFX.play_event("correct", 1.15)
		open_debug_panel()
		debug_unlocked.emit()


func _menu_gutter() -> int:
	return maxi(0, roundi((get_viewport().get_visible_rect().size.x - 520) * 0.5))


func _space() -> Control:
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return spacer


func _menu_button(code: int, caption: String, color: Color, bg: Color, height := 48) -> Button:
	var b := _make_button("", bg, color, 16, 12, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.accessibility_name = caption
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_child(_symbol(code, 22, color))
	row.add_child(_make_label(caption, _f_bold, _menu_size(15), color))
	return b


func _menu_size(base: int) -> int:
	# Keep action labels on a single row at the narrowest canvas width (390).
	return roundi(base * clampf(_text_scale, 0.95, 1.2))


func _build_title_overlay() -> void:
	title_root = Control.new()
	add_child(title_root)
	title_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_title_top_m = MarginContainer.new()
	title_root.add_child(_title_top_m)
	_title_top_m.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	_title_top_m.add_child(header)
	btn_title_close = _icon_button(MiniGameHud.ICON_CLOSE, Ui.t("close"), Ui.c("card"), Ui.c("text"))
	btn_title_close.pressed.connect(func(): exit_to_app_requested.emit())
	header.add_child(btn_title_close)
	header.add_child(_space())

	lbl_title_coins = _make_label("0", _f_bold, _menu_size(16), Ui.c("text"))
	var coins := _balance_pill(lbl_title_coins)
	coins.name = "StarsDebugTrigger"
	coins.gui_input.connect(func(event: InputEvent):
		# Godot also emits mouse events for touches. Count each tap just once.
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_handle_stars_tap()
	)
	header.add_child(coins)
	btn_settings = _icon_button(0xf0164, Ui.t("settings"), Ui.c("card"), Ui.c("text"))
	btn_settings.pressed.connect(open_settings)
	header.add_child(btn_settings)

	var dock := PanelContainer.new()
	title_root.add_child(dock)
	dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dock.add_theme_stylebox_override("panel", Ui.box(Ui.c("card"), 24, true))
	_title_bot_m = MarginContainer.new()
	_title_bot_m.add_theme_constant_override("margin_top", 12)
	dock.add_child(_title_bot_m)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	_title_bot_m.add_child(body)
	var row := HBoxContainer.new()
	row.add_child(_make_label(Ui.t("gamesDriveTitle"), _f_extra, _menu_size(26), Ui.c("text")))
	row.add_child(_space())
	btn_mode = _make_button("", Color.TRANSPARENT, Ui.c("accent"), 15, 12, 44)
	btn_mode.pressed.connect(open_modes)
	row.add_child(btn_mode)
	var mode_row := HBoxContainer.new()
	mode_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_row.add_theme_constant_override("separation", 3)
	btn_mode.add_child(mode_row)
	mode_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mode_row.alignment = BoxContainer.ALIGNMENT_END
	lbl_mode = _make_label("", _f_bold, _menu_size(15), Ui.c("accent"))
	mode_row.add_child(lbl_mode)
	mode_row.add_child(_symbol(0xf720, 22, Ui.c("accent")))
	body.add_child(row)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	body.add_child(actions)
	btn_title_garage = _menu_button(0xf6b3, Ui.t("driveGarageTitle"), Ui.c("text"), Ui.c("gray"))
	btn_title_garage.pressed.connect(open_garage)
	actions.add_child(btn_title_garage)
	btn_title_missions = _menu_button(0xf637, Ui.t("driveMissions"), Ui.c("text"), Ui.c("gray"))
	btn_title_missions.pressed.connect(open_missions)
	actions.add_child(btn_title_missions)
	_mission_dot = Panel.new()
	_mission_dot.add_theme_stylebox_override("panel", Ui.box(Ui.c("green"), 5))
	_mission_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_title_missions.add_child(_mission_dot)
	_mission_dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_mission_dot.offset_top = 8
	_mission_dot.offset_bottom = 17
	_mission_dot.offset_left = -18
	_mission_dot.offset_right = -9

	btn_title_play = _make_button("", Ui.c("accent"), Color.WHITE, _menu_size(17), 12, 56)
	btn_title_play.pressed.connect(func(): start_requested.emit())
	body.add_child(btn_title_play)


func _available_mode() -> String:
	if SaveData.selected_mode == "vice" and not SaveData.vice_city_unlocked:
		return "classic"
	return SaveData.selected_mode


func _refresh_title_toggles() -> void:
	lbl_title_coins.text = str(SaveData.total_coins)
	_mission_dot.visible = SaveData.has_completed_missions()
	var mode := _available_mode()
	lbl_mode.text = Ui.t(GameConfig.GAME_MODES[mode].title)
	btn_mode.accessibility_name = Ui.t("driveMode") + ", " + lbl_mode.text
	btn_mode.custom_minimum_size.x = lbl_mode.get_combined_minimum_size().x + 36
	btn_title_play.text = Ui.t("driveStartExam" if mode == "exam" else "gameLobbyStart")
	_refresh_audio()


func _build_play_hud() -> void:
	play_hud = Control.new()
	play_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	play_hud.visible = false
	add_child(play_hud)

	# One stack for the safe-area header and the active road information.
	# All transient messages live here too and cannot float over the answers.
	_play_top_m = MarginContainer.new()
	_play_top_m.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	play_hud.add_child(_play_top_m)
	_ride_top = VBoxContainer.new()
	_ride_top.add_theme_constant_override("separation", 8)
	_play_top_m.add_child(_ride_top)

	var row := _ride_row(_ride_top, 8)
	btn_pause = _icon_button(0xf0056, Ui.t("gamePause"), Ui.c("card"), Ui.c("text"))
	btn_pause.pressed.connect(func(): pause_requested.emit())
	row.add_child(btn_pause)

	var stats := _ride_panel(row, 12, 0)
	stats.custom_minimum_size.y = 44
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var counters := _ride_row(stats, 4)
	# Each counter starts at a fixed third of the bar. Onest digits are proportional.
	lbl_score = _ride_counter(counters, 0xf707, Ui.c("accent"))
	lbl_stars_run = _ride_counter(counters, MiniGameHud.ICON_STAR, Ui.c("gold"))
	var hearts := _ride_row(counters, MiniGameHud.HEART_GAP)
	hearts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hearts.alignment = BoxContainer.ALIGNMENT_END
	for i in 4:
		var heart := _symbol(MiniGameHud.ICON_HEART, MiniGameHud.HEART_SIZE, Ui.c("red"))
		heart.visible = i < 3
		hearts.add_child(heart)
		hp_icons.append(heart)
	_health_count = MiniGameHud.lives_count()
	hearts.add_child(_health_count)

	_ride_streak = _ride_row(_ride_top, 8)
	_ride_streak.visible = false
	_exam = _make_label("", _f_bold, 13, Ui.c("text"))
	_exam.add_theme_stylebox_override("normal", _padded_box(Ui.c("card"), 10, 4))
	_ride_streak.add_child(_exam)
	tier_pill = _ride_panel(_ride_streak, 10, 4)
	var level := _ride_row(tier_pill, 4)
	level.add_child(_symbol(0xf0254, 16, Ui.c("accent")))
	lbl_tier = _make_label("", _f_bold, 13, Ui.c("text"))
	level.add_child(lbl_tier)
	combo_pill = _ride_panel(_ride_streak, 10, 4)
	var streak := _ride_row(combo_pill, 3)
	streak.add_child(_symbol(0xf86b, 16, Ui.c("gold")))
	lbl_combo = _make_label("", _f_bold, 13, Ui.c("text"))
	streak.add_child(lbl_combo)

	telemetry_pill = _ride_panel(_ride_top, 10, 4)
	telemetry_pill.visible = false
	lbl_telemetry = _make_label("", _f_semi, 11, Ui.c("text"), HORIZONTAL_ALIGNMENT_CENTER)
	telemetry_pill.add_child(lbl_telemetry)

	vice_pill = _ride_panel(_ride_top, 12, 7)
	vice_pill.visible = false
	var phase := _ride_row(vice_pill, 10)
	lbl_vice_timer = _make_label("", _f_bold, 13, Ui.c("text"))
	phase.add_child(lbl_vice_timer)
	prog_vice_timer = _ride_progress(phase)
	prog_vice_timer.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	event_banner = _ride_panel(_ride_top, 8, 6)
	event_banner.visible = false
	var notice := _ride_row(event_banner, 10)
	event_badge = _ride_panel(notice, 0, 0)
	event_badge.custom_minimum_size = Vector2(36, 32)
	event_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl_event_badge = _make_label("", _f_extra, 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	event_badge.add_child(lbl_event_badge)
	lbl_event_text = Ui.label("", 14, 600, Ui.c("text"), true)
	notice.add_child(lbl_event_text)

	_ride_bottom = MarginContainer.new()
	_ride_bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_ride_bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	play_hud.add_child(_ride_bottom)
	var lower := VBoxContainer.new()
	lower.add_theme_constant_override("separation", 10)
	_ride_bottom.add_child(lower)

	# This layer grows upwards, never moving either pedal or changing its hit area.
	lower.alignment = BoxContainer.ALIGNMENT_END
	var dock := _ride_row(lower, 0)
	var above_brake := CenterContainer.new()
	above_brake.custom_minimum_size.x = 76
	dock.add_child(above_brake)
	buff_bar = GridContainer.new()
	buff_bar.columns = 1
	buff_bar.add_theme_constant_override("h_separation", 5)
	buff_bar.add_theme_constant_override("v_separation", 6)
	above_brake.add_child(buff_bar)
	buff_bar.hide()
	for id: String in EFFECTS:
		var spec: Array = EFFECTS[id]
		var badge := MeterArc.new()
		badge.custom_minimum_size = Vector2(42, 42)
		badge.track_color = Ui.c("gray")
		badge.fill_color = Ui.c("red")
		badge.background = Ui.c("card")
		badge.accessibility_name = Ui.t(spec[1])
		if id == "magnet":
			badge.magnet = true
		else:
			var glyph := _symbol(spec[0], 24, Ui.c("accent" if spec[2] else "text"))
			badge.add_child(glyph)
			glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		badge.hide()
		buff_bar.add_child(badge)
		_effects[id] = badge
	dock.add_child(_space())
	_bonus = _ride_panel(dock, 10, 6)
	_bonus.size_flags_vertical = Control.SIZE_SHRINK_END
	var amount := _ride_row(_bonus, 4)
	_bonus_icon = _symbol(0xf707, 19, Ui.c("accent"))
	amount.add_child(_bonus_icon)
	_bonus_points = _make_label("", _f_bold, 15, Ui.c("text"))
	amount.add_child(_bonus_points)
	_bonus.hide()

	hint_banner = _ride_panel(_ride_top, 12, 9)
	hint_banner.visible = false
	lbl_hint = Ui.label("", 14, 600, Ui.c("text"), true)
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_banner.add_child(lbl_hint)

	var controls := _ride_row(lower, 8)
	btn_brake = _pedal(controls, false)
	btn_brake.pressed.connect(func(): brake_button_pressed.emit())
	_speed_value = _make_label("0", _f_extra, 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_speed_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(_speed_value)
	btn_turbo = _pedal(controls, true)
	btn_turbo.pressed.connect(func(): turbo_button_pressed.emit())
	_turbo_ring = MeterArc.new()
	btn_turbo.add_child(_turbo_ring)
	_turbo_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_turbo_ring.fill_color = Ui.c("accent")
	_turbo_ring.track_color = Ui.c("gray")
	update_turbo(0.0, false)
	_layout_play(0, 0)


# Same artwork and press states as Live City, with a charge ring around turbo.
func _pedal(parent: Control, turbo: bool) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(76, 76)
	button.focus_mode = Control.FOCUS_NONE
	button.accessibility_name = Ui.t("drivePlayTurbo" if turbo else "drivePlayBrake")
	var radius := 38 if turbo else 18
	var normal := Ui.c("accent" if turbo else "card")
	for state in ["normal", "hover", "focus"]:
		button.add_theme_stylebox_override(state, Ui.box(normal, radius))
	button.add_theme_stylebox_override("pressed", Ui.box(Ui.c("accent").darkened(0.15) if turbo else Ui.c("red"), radius))
	button.add_theme_stylebox_override("disabled", Ui.box(Ui.c("card"), radius))
	var icon := TextureRect.new()
	icon.texture = preload("res://icons/pedal_gas.svg") if turbo else preload("res://icons/pedal_brake.svg")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	button.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset := 10 if turbo else 16
	icon.offset_left = inset
	icon.offset_top = inset
	icon.offset_right = -inset
	icon.offset_bottom = -inset
	icon.modulate = Ui.c("text")
	if turbo:
		_turbo_icon = icon
	else:
		button.button_down.connect(func(): icon.modulate = Color.WHITE)
		button.button_up.connect(func(): icon.modulate = Ui.c("text"))
	parent.add_child(button)
	return button


const EFFECTS := {
	"shield": [0xf016b, "driveShield", true],
	"magnet": [0, "driveMagnet", true],
	"nitro_ram": [0xf0372, "driveNitro", true],
	"turbo": [0xf5ca, "drivePlayTurbo", true],
	"glitch_invert": [0xf01fa, "driveReverse", false],
	"flat_tire": [0xf06d1, "driveFlat", false],
	"heavy_fog": [0xf650, "driveFog", false],
	"traffic_surge": [0xf0249, "driveTraffic", false],
}


class MeterArc extends Control:
	var background := Color.TRANSPARENT
	var fill_color: Color
	var track_color: Color
	var duration := 0.0
	var magnet := false
	var fraction := 0.0:
		set(value):
			value = clampf(value, 0.0, 1.0)
			if fraction != value:
				fraction = value
				queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var radius := center.x - 2.0
		if background.a > 0:
			draw_circle(center, center.x, background, true, -1, true)
		draw_arc(center, radius, 0, TAU, 80, track_color, 3.0, true)
		if fraction > 0:
			draw_arc(center, radius, -PI * 0.5, TAU * fraction - PI * 0.5, 80, fill_color, 3.0, true)
		if magnet:
			var ink := Ui.c("accent")
			draw_arc(center, 7, 0, PI, 24, ink, 5, true)
			for x: int in [-7, 7]:
				draw_line(center + Vector2(x, 0), center + Vector2(x, -6), ink, 5, true)
				draw_line(center + Vector2(x, -7), center + Vector2(x, -10), Ui.c("text"), 5, true)


func _layout_play(ti: int, bi: int) -> void:
	if _play_top_m == null or _ride_bottom == null:
		return
	var side := _menu_gutter() + 16
	for margin in [_play_top_m, _ride_bottom]:
		margin.add_theme_constant_override("margin_left", side)
		margin.add_theme_constant_override("margin_right", side)
	_play_top_m.add_theme_constant_override("margin_top", 12 + ti)
	_ride_bottom.add_theme_constant_override("margin_bottom", 16 + bi)


func _padded_box(color: Color, px: int, py: int) -> StyleBoxFlat:
	var style := Ui.box(color, MiniGameHud.RADIUS)
	style.content_margin_left = px
	style.content_margin_right = px
	style.content_margin_top = py
	style.content_margin_bottom = py
	return style


func _ride_panel(parent: Control, px: int, py: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _padded_box(Ui.c("card"), px, py))
	parent.add_child(panel)
	return panel


func _ride_row(parent: Control, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(row)
	return row


func _ride_counter(parent: Control, code: int, color: Color) -> Label:
	var group := _ride_row(parent, 4)
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group.alignment = BoxContainer.ALIGNMENT_BEGIN
	group.add_child(_symbol(code, MiniGameHud.STAR_SIZE, color))
	var value := _make_label("0", _f_bold, 16, Ui.c("text"))
	group.add_child(value)
	return value


func _ride_progress(parent: Control) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(0, 4)
	bar.max_value = 1.0
	bar.add_theme_stylebox_override("background", Ui.box(Ui.c("gray"), 2))
	bar.add_theme_stylebox_override("fill", Ui.box(Ui.c("accent"), 2))
	parent.add_child(bar)
	return bar


# Steering uses _unhandled_input. A card must not swallow swipes across the road.
func _pass_steering(node: Control) -> void:
	if not node is Button:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control:
			_pass_steering(child)


func _build_question_panel() -> void:
	question_panel = PanelContainer.new()
	question_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	question_panel.hide()
	_ride_top.add_child(question_panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	question_panel.add_child(stack)

	# Match the city's picture mask and preserve the whole source including edge signs.
	q_image_rect = TextureRect.new()
	q_image_rect.expand_mode = TextureRect.EXPAND_FIT_HEIGHT_PROPORTIONAL
	q_image_rect.stretch_mode = TextureRect.STRETCH_SCALE
	var mask := ShaderMaterial.new()
	mask.shader = preload("res://shaders/question_picture.gdshader")
	mask.set_shader_parameter("corner_radius", float(MiniGameHud.RADIUS))
	q_image_rect.material = mask
	q_image_rect.resized.connect(func(): mask.set_shader_parameter("image_size", q_image_rect.size))
	stack.add_child(q_image_rect)

	var reveal := MarginContainer.new()
	reveal.clip_contents = true
	stack.add_child(reveal)
	_answer_sheet = _ride_panel(reveal, 12, 10)
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 8)
	_answer_sheet.add_child(card)
	q_text_label = Ui.label("", 16, 700, Ui.c("text"), true)
	q_text_label.add_theme_constant_override("line_spacing", 0)
	card.add_child(q_text_label)

	q_answers_box = VBoxContainer.new()
	q_answers_box.add_theme_constant_override("separation", 5)
	card.add_child(q_answers_box)
	for i in 4:
		var chip := _ride_panel(q_answers_box, 9, 6)
		var line := _ride_row(chip, 8)
		var number := _make_label(str(i + 1), _f_bold, 14, _muted(), HORIZONTAL_ALIGNMENT_CENTER)
		number.custom_minimum_size.x = 16
		line.add_child(number)
		_answer_numbers.append(number)
		var answer := Ui.label("", 14, 500, Ui.c("text"), true)
		answer.add_theme_constant_override("line_spacing", 0)
		line.add_child(answer)
		var indicator := _symbol(0xf6b3, 19, Ui.c("accent"))
		line.add_child(indicator)
		q_answer_chips.append(chip)
		q_answer_labels.append(answer)
		_answer_icons.append(indicator)

	_lane_header = _ride_row(card, 5)
	_lane_indicator = _symbol(0xf01fa, 18, _muted())
	_lane_header.add_child(_lane_indicator)
	_lane_prompt = _make_label("", _f_semi, 13, _muted())
	_lane_header.add_child(_lane_prompt)
	_lane_header.add_child(_space())
	_lane_map = _ride_row(_lane_header, 3)
	for i in GameConfig.LANE_COUNT:
		var lane := _make_label("", _f_bold, 13, Ui.c("text"), HORIZONTAL_ALIGNMENT_CENTER)
		lane.custom_minimum_size = Vector2(26, 21)
		lane.add_theme_stylebox_override("normal", Ui.box(Ui.c("gray"), 6))
		_lane_map.add_child(lane)
		_lane_cells.append(lane)

	q_feedback_banner = _ride_panel(card, 0, 0)
	q_feedback_banner.hide()
	var feedback := _ride_row(q_feedback_banner, 5)
	_feedback_icon = _symbol(0xf635, 19, Ui.c("green"))
	feedback.add_child(_feedback_icon)
	q_feedback_label = _make_label("", _f_bold, 14, Ui.c("text"))
	feedback.add_child(q_feedback_label)
	feedback.add_child(_space())
	_question_rewards = _ride_row(feedback, 6)
	_ride_top.move_child(event_banner, -1)
	_pass_steering(play_hud)


func _attach_picture(texture: Texture2D) -> void:
	q_image_rect.texture = texture
	q_image_rect.visible = texture != null
	var style := _answer_sheet.get_theme_stylebox("panel") as StyleBoxFlat
	style.corner_radius_top_left = 0 if texture != null else MiniGameHud.RADIUS
	style.corner_radius_top_right = style.corner_radius_top_left


func _reveal_answers() -> void:
	if is_instance_valid(_answer_motion):
		_answer_motion.kill()
	_answer_sheet.position.y = 0
	_answer_sheet.modulate.a = 1
	if _reduce_motion:
		return
	_answer_sheet.modulate.a = 0.0
	_answer_motion = create_tween()
	_answer_motion.tween_method(func(t: float):
		_answer_sheet.position.y = -minf(52, _answer_sheet.size.y) * (1.0 - t)
		_answer_sheet.modulate.a = t
	, 0.0, 1.0, 0.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _build_garage_overlay() -> void:
	garage_overlay = Control.new()
	garage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	garage_overlay.visible = false
	add_child(garage_overlay)

	_garage_drag_area = Control.new()
	_garage_drag_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	_garage_drag_area.accessibility_name = Ui.t("driveGarageRotate")
	_garage_drag_area.gui_input.connect(_rotate_car)
	garage_overlay.add_child(_garage_drag_area)

	_garage_rotate_hint = _symbol(0xf4f7, 32, Color(Ui.c("text"), 0.62))
	_garage_rotate_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_garage_rotate_hint.offset_top = -48
	_garage_rotate_hint.offset_bottom = -12
	_garage_drag_area.add_child(_garage_rotate_hint)

	_garage_top_m = MarginContainer.new()
	_garage_top_m.set_anchors_preset(Control.PRESET_TOP_WIDE)
	garage_overlay.add_child(_garage_top_m)

	var head := HBoxContainer.new()
	_garage_top_m.add_child(head)
	var back := _icon_button(0xf572, Ui.t("driveGarageBack"), Ui.c("card"), Ui.c("text"))
	back.pressed.connect(close_garage)
	head.add_child(back)
	head.add_child(_space())
	lbl_garage_coins = _make_label("0", _f_bold, _menu_size(16), Ui.c("text"))
	head.add_child(_balance_pill(lbl_garage_coins))
	var title := _make_label(Ui.t("driveGarageTitle"), _f_bold, _menu_size(19), Ui.c("text"), HORIZONTAL_ALIGNMENT_CENTER)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_garage_top_m.add_child(title)

	_garage_sheet = PanelContainer.new()
	_garage_sheet.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_garage_sheet.add_theme_stylebox_override("panel", Ui.box(Ui.c("card"), 24, true))
	garage_overlay.add_child(_garage_sheet)
	_garage_sheet_m = MarginContainer.new()
	_garage_sheet_m.add_theme_constant_override("margin_top", 16)
	_garage_sheet.add_child(_garage_sheet_m)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 16)
	_garage_sheet_m.add_child(stack)
	var tabs_panel := PanelContainer.new()
	var surface := Ui.box(Ui.c("field"), 14)
	surface.set_content_margin_all(4)
	tabs_panel.add_theme_stylebox_override("panel", surface)
	stack.add_child(tabs_panel)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 0)
	tabs_panel.add_child(tabs)
	var labels := {"cars": "driveGarageCars", "skins": "driveGaragePaint", "tuning": "driveGarageTuning"}
	for tab: String in labels:
		var button := _make_button(Ui.t(labels[tab]), Color.TRANSPARENT, Ui.c("text"), _menu_size(14), 10, 44)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_switch_garage_tab.bind(tab))
		_garage_tabs[tab] = button
		tabs.add_child(button)

	garage_body = VBoxContainer.new()
	garage_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	garage_body.add_theme_constant_override("separation", 10)
	garage_body.gui_input.connect(_swipe_car)
	stack.add_child(garage_body)
	garage_overlay.resized.connect(func(): _layout_garage(roundi(_safe_top), roundi(_safe_bottom)))
	_layout_garage(roundi(_safe_top), roundi(_safe_bottom))


func _layout_garage(ti: int, bi: int) -> void:
	if _garage_sheet_m == null:
		return
	var side := _menu_gutter() + 20
	_garage_top_m.add_theme_constant_override("margin_left", side)
	_garage_top_m.add_theme_constant_override("margin_right", side)
	_garage_top_m.add_theme_constant_override("margin_top", 12 + ti)
	_garage_sheet_m.add_theme_constant_override("margin_bottom", 16 + bi)
	_garage_sheet_m.add_theme_constant_override("margin_left", side)
	_garage_sheet_m.add_theme_constant_override("margin_right", side)
	_garage_sheet.offset_top = -356 - bi - (_menu_size(16) - 16) * 12
	_garage_drag_area.offset_bottom = _garage_sheet.offset_top


func _rotate_car(event: InputEvent) -> void:
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		_garage_dragging = event.pressed
		_garage_last_x = event.position.x
	elif _garage_dragging and (event is InputEventMouseMotion or event is InputEventScreenDrag):
		var dx: float = event.position.x - _garage_last_x
		if absf(dx) > 0.5:
			_garage_last_x = event.position.x
			_garage_rotate_hint.visible = false
			garage_dragged.emit(dx)


func open_garage(initial_tab: String = "") -> void:
	_garage_return_to_results = gameover_overlay.visible
	_garage_tab = initial_tab if _garage_tabs.has(initial_tab) else "cars"
	_preview_tier = SaveData.selected_car_tier
	_preview_skin = SaveData.selected_skin
	_garage_dragging = false
	_garage_rotate_hint.visible = true
	title_root.visible = false
	gameover_overlay.hide()
	garage_overlay.visible = true
	garage_opened.emit()
	garage_preview_changed.emit(_preview_tier, _preview_skin)
	_refresh_garage_content()


func close_garage() -> void:
	garage_overlay.visible = false
	title_root.visible = not _garage_return_to_results
	gameover_overlay.visible = _garage_return_to_results
	_refresh_title_toggles()
	garage_closed.emit()


func _switch_garage_tab(tab: String) -> void:
	if _garage_tab != tab:
		# Uncommitted previews belong to their tab, including locked paint.
		if _preview_tier != SaveData.selected_car_tier or _preview_skin != SaveData.selected_skin:
			_preview_tier = SaveData.selected_car_tier
			_preview_skin = SaveData.selected_skin
			garage_preview_changed.emit(_preview_tier, _preview_skin)
		_garage_tab = tab
		_refresh_garage_content()


func _refresh_garage_content() -> void:
	lbl_garage_coins.text = str(SaveData.total_coins)
	for tab: String in _garage_tabs:
		var active := tab == _garage_tab
		var button: Button = _garage_tabs[tab]
		var bg := Ui.c("accent") if active else Color.TRANSPARENT
		var fg := Color.WHITE if active else Ui.c("text")
		button.add_theme_stylebox_override("normal", Ui.box(bg, 10))
		button.add_theme_stylebox_override("hover", Ui.box(bg, 10))
		for state in ["pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(state, Ui.box(Ui.c("accent").darkened(0.1), 10))
			button.add_theme_color_override("font_" + state + "_color", Color.WHITE)
		button.add_theme_color_override("font_color", fg)
		button.add_theme_color_override("font_hover_color", fg)
	for child in garage_body.get_children():
		garage_body.remove_child(child)
		child.queue_free()
	match _garage_tab:
		"cars": _build_garage_cars_tab()
		"skins": _build_garage_skins_tab()
		"tuning": _build_garage_tuning_tab()


func _car_name(tier: int) -> String:
	return Ui.t("driveGarage" + GameConfig.get_car_id(tier).capitalize())


func _step_car(step: int) -> void:
	_preview_tier = posmod(_preview_tier + step, GameConfig.CAR_TIERS.size())
	garage_preview_changed.emit(_preview_tier, _preview_skin)
	_refresh_garage_content()


func _swipe_car(event: InputEvent) -> void:
	if _garage_tab != "cars":
		return
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		if event.pressed:
			_garage_swipe_start = event.position
		elif not event.canceled:
			var delta: Vector2 = event.position - _garage_swipe_start
			if absf(delta.x) >= 32.0 and absf(delta.x) > absf(delta.y):
				_step_car(-1 if delta.x > 0.0 else 1)


func _build_garage_cars_tab() -> void:
	var car := GameConfig.get_car_stats(_preview_tier)
	var nav := HBoxContainer.new()
	garage_body.add_child(nav)
	var prev := _icon_button(0xf63a, Ui.t("driveGaragePrev"), Ui.c("field"), Ui.c("text"))
	prev.pressed.connect(_step_car.bind(-1))
	nav.add_child(prev)
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 6)
	nav.add_child(center)
	var name_row := HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(name_row)
	var name_label := _make_label(_car_name(_preview_tier), _f_bold, _menu_size(21), Ui.c("text"), HORIZONTAL_ALIGNMENT_CENTER)
	name_row.add_child(name_label)
	if SaveData.selected_car_tier == _preview_tier:
		name_row.add_child(_symbol(0xf636, 22, Ui.c("accent")))
	var pages := HBoxContainer.new()
	pages.alignment = BoxContainer.ALIGNMENT_CENTER
	pages.add_theme_constant_override("separation", 5)
	center.add_child(pages)
	for i in GameConfig.CAR_TIERS.size():
		var active := i == _preview_tier
		var mark := Panel.new()
		mark.custom_minimum_size = Vector2(16 if active else 6, 6)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.add_theme_stylebox_override("panel", Ui.box(Ui.c("accent" if active else "gray"), 3))
		pages.add_child(mark)
	var next := _icon_button(0xf63b, Ui.t("driveGarageNext"), Ui.c("field"), Ui.c("text"))
	next.pressed.connect(_step_car.bind(1))
	nav.add_child(next)

	var perk := Ui.t("driveGarage" + GameConfig.get_car_id(_preview_tier).capitalize() + "Perk")
	var benefit := _make_label(perk, _f_semi, _menu_size(14), Ui.c("accent"), HORIZONTAL_ALIGNMENT_CENTER)
	benefit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	garage_body.add_child(benefit)
	var stats := VBoxContainer.new()
	stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 8)
	garage_body.add_child(stats)
	var engine := 0.04 * SaveData.get_tuning_level("engine")
	var handling := float(car.handling_rating) + 0.06 * SaveData.get_tuning_level("handling")
	var bonus := float(car.bonus_rating) + 0.06 * SaveData.get_tuning_level("luck")
	var kmh := roundi(float(car.base_speed) * (1.0 + engine) * 3.6)
	stats.add_child(_garage_stat(Ui.t("driveGarageSpeed"), float(car.speed_rating) + engine, "%d %s" % [kmh, Ui.t("gameSpeedUnit")]))
	stats.add_child(_garage_stat(Ui.t("driveGarageControl"), handling))
	stats.add_child(_garage_stat(Ui.t("driveGarageBonus"), bonus))
	_add_garage_action(_preview_tier == SaveData.selected_car_tier, SaveData.is_car_unlocked(_preview_tier), int(car.price))


func _garage_stat(caption: String, rating: float, value: String = "") -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var caption_label := _make_label(caption, _f_med, _menu_size(14), Ui.c("text"))
	caption_label.custom_minimum_size.x = _menu_size(94)
	row.add_child(caption_label)
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 6
	bar.max_value = 1.0
	bar.step = 0.01
	bar.value = clampf(rating, 0.0, 1.0)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", Ui.box(Ui.c("gray"), 3))
	bar.add_theme_stylebox_override("fill", Ui.box(Ui.c("accent"), 3))
	row.add_child(bar)
	var number := "%d/100" % roundi(bar.value * 100.0) if value.is_empty() else value
	var measured := _make_label(number, _f_semi, _menu_size(14), Ui.c("text"), HORIZONTAL_ALIGNMENT_RIGHT)
	measured.custom_minimum_size.x = _menu_size(82)
	row.add_child(measured)
	return row


func _build_garage_skins_tab() -> void:
	var selected := GameConfig.get_skin(_preview_skin)
	var name_label := Ui.t("driveGarage" + _preview_skin.to_pascal_case())
	garage_body.add_child(_make_label(name_label, _f_bold, _menu_size(20), Ui.c("text"), HORIZONTAL_ALIGNMENT_CENTER))
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	garage_body.add_child(center)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	center.add_child(grid)
	for skin: Dictionary in GameConfig.SKINS:
		var sid := String(skin.id)
		var colour := Color(String(skin.color))
		var preview := _preview_skin == sid
		var owned := SaveData.is_skin_unlocked(sid)
		var edge := Ui.c("accent") if preview else Color.TRANSPARENT
		var cell := _make_button("", Color.TRANSPARENT, Ui.c("text"), 14, 14, 58)
		cell.custom_minimum_size.x = 58
		cell.accessibility_name = Ui.t("driveGarage" + sid.to_pascal_case())
		if not owned:
			cell.accessibility_name += " · %d ★" % int(skin.price)
		cell.tooltip_text = cell.accessibility_name
		var ring := _box(Color.TRANSPARENT, 14, edge, 2)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			cell.add_theme_stylebox_override(state, ring)
		var fill := Panel.new()
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fill.add_theme_stylebox_override("panel", Ui.box(colour, 11))
		cell.add_child(fill)
		fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fill.offset_left = 5 if preview else 1
		fill.offset_top = fill.offset_left
		fill.offset_right = -fill.offset_left
		fill.offset_bottom = -fill.offset_left
		if bool(skin.leopard):
			fill.draw.connect(func():
				for p: Vector2 in [Vector2(0.25, 0.28), Vector2(0.74, 0.22), Vector2(0.22, 0.71), Vector2(0.77, 0.72)]:
					fill.draw_circle(fill.size * p, 4, Color("#36261D")))
		if sid == SaveData.selected_skin or not owned:
			var ink := Color(Ui.LIGHT.text) if colour.get_luminance() > 0.5 else Color.WHITE
			var icon := _symbol(0xf636 if owned else 0xf889, 24 if owned else 18, ink)
			fill.add_child(icon)
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cell.pressed.connect(_preview_paint.bind(sid))
		grid.add_child(cell)
	_add_garage_action(_preview_skin == SaveData.selected_skin, SaveData.is_skin_unlocked(_preview_skin), int(selected.price))


func _preview_paint(sid: String) -> void:
	_preview_skin = sid
	garage_preview_changed.emit(_preview_tier, _preview_skin)
	_refresh_garage_content()


func _add_garage_action(selected: bool, owned: bool, price: int) -> void:
	var action: Button
	if owned:
		var label := Ui.t("driveGarageChoose" if _garage_tab == "cars" else "driveGarageApply")
		action = _make_button(Ui.t("driveGarageDone") if selected else label, Ui.c("accent"), Color.WHITE, _menu_size(17), 12, 52)
	else:
		action = _garage_price_button(price, Ui.t("driveGarageBuy"))
	if selected:
		action.pressed.connect(close_garage)
	else:
		action.pressed.connect(_equip_garage_preview)
	garage_body.add_child(action)


func _equip_garage_preview() -> void:
	if _garage_tab == "cars":
		if not SaveData.buy_or_select_car(_preview_tier):
			return
		SoundFX.play_event("evolve", 1.08)
		car_selected.emit(_preview_tier)
	else:
		if not SaveData.buy_or_select_skin(_preview_skin):
			return
		SoundFX.play_event("correct", 1.1)
		skin_selected.emit(_preview_skin)
	_refresh_title_toggles()
	_refresh_garage_content()


func _garage_price_button(price: int, label: String = "") -> Button:
	var available := SaveData.total_coins >= price
	var colour := Color.WHITE if available else Ui.c("text")
	var text := str(price) if label.is_empty() else "%s  %d" % [label, price]
	var compact := label.is_empty()
	var button := _make_button("", Ui.c("accent"), colour, 16, 12, 46 if compact else 52)
	button.accessibility_name = "%s ★" % text
	button.disabled = not available
	button.add_theme_stylebox_override("disabled", Ui.box(Ui.c("field"), 12))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not available and not compact:
		row.add_child(_symbol(0xf889, 18, Ui.c("secondary")))
	row.add_child(_make_label(text, _f_bold, _menu_size(15 if compact else 17), colour))
	row.add_child(_symbol(MiniGameHud.ICON_STAR, 20, Color.WHITE if available else Ui.c("gold")))
	return button


func _build_garage_tuning_tab() -> void:
	var titles := {"engine": "driveGarageEngine", "handling": "driveGarageSuspension", "luck": "driveGarageBonus"}
	garage_body.add_child(_make_label(Ui.t("driveGarageAll"), _f_semi, _menu_size(15), Ui.c("text"), HORIZONTAL_ALIGNMENT_CENTER))
	for spec: Dictionary in GameConfig.TUNING_SPECS:
		var key := String(spec.key)
		var level := SaveData.get_tuning_level(key)
		var price := SaveData.get_tuning_price(key)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		garage_body.add_child(row)
		var content := VBoxContainer.new()
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(content)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 10)
		var title := Ui.t(titles[key])
		head.add_child(_make_label(title, _f_bold, _menu_size(16), Ui.c("text")))
		var steps := HBoxContainer.new()
		steps.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for i in spec.prices.size():
			var step := Panel.new()
			step.custom_minimum_size = Vector2(16, 5)
			step.add_theme_stylebox_override("panel", Ui.box(Ui.c("accent" if i < level else "gray"), 3))
			steps.add_child(step)
		head.add_child(steps)
		content.add_child(head)
		var note := _make_label(Ui.t(titles[key] + "Info"), _f_med, _menu_size(13), Color(Ui.c("text"), 0.70))
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(note)
		if price < 0:
			var full := _make_label(Ui.t("driveGarageMax"), _f_bold, _menu_size(15), Ui.c("accent"), HORIZONTAL_ALIGNMENT_CENTER)
			full.custom_minimum_size.x = 90
			full.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(full)
		else:
			var upgrade := _garage_price_button(price)
			upgrade.accessibility_name = "%s · %s" % [title, upgrade.accessibility_name]
			upgrade.custom_minimum_size.x = 90
			upgrade.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			upgrade.pressed.connect(_upgrade_car.bind(key))
			row.add_child(upgrade)


func _upgrade_car(key: String) -> void:
	if SaveData.buy_tuning(key):
		SoundFX.play_event("evolve", 1.12)
		tuning_bought.emit(key)
		_refresh_garage_content()



# One sheet for the lobby and pause. The header and close action never scroll.
func _build_menu_sheet() -> void:
	menu_overlay = Control.new()
	add_child(menu_overlay)
	menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_overlay.hide()
	var veil := _make_button("", Color(0.02, 0.04, 0.09, 0.48), Color(0.02, 0.04, 0.09, 0.48), 14, 0)
	veil.accessibility_name = Ui.t("close")
	veil.pressed.connect(dismiss_menu)
	menu_overlay.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet = PanelContainer.new()
	menu_overlay.add_child(_sheet)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sheet.add_theme_stylebox_override("panel", Ui.box(Ui.c("card"), 24, true))
	_sheet_padding = MarginContainer.new()
	_sheet_padding.add_theme_constant_override("margin_top", 12)
	_sheet.add_child(_sheet_padding)
	var sheet_body := VBoxContainer.new()
	sheet_body.add_theme_constant_override("separation", 12)
	_sheet_padding.add_child(sheet_body)
	var header := HBoxContainer.new()
	_sheet_heading = _make_label("", _f_extra, _menu_size(22), Ui.c("text"))
	_sheet_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_child(_sheet_heading)
	var sheet_close := _icon_button(MiniGameHud.ICON_CLOSE, Ui.t("close"), Ui.c("gray"), Ui.c("text"))
	sheet_close.pressed.connect(dismiss_menu)
	header.add_child(sheet_close)
	sheet_body.add_child(header)
	_sheet_scroll = ScrollContainer.new()
	_sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_sheet_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sheet_body.add_child(_sheet_scroll)
	_sheet_content = VBoxContainer.new()
	_sheet_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_content.add_theme_constant_override("separation", 12)
	_sheet_scroll.add_child(_sheet_content)
	_sheet_content.minimum_size_changed.connect(_layout_menu_sheet)

	_settings = VBoxContainer.new()
	_settings.add_theme_constant_override("separation", 2)
	_sheet_content.add_child(_settings)
	btn_title_sound = _toggle(0xf029a, Ui.t("gamePauseSound"), func():
		var enabled := not SoundFX.is_sound_active()
		SoundFX.set_sound_enabled(enabled)
		sound_toggled.emit(enabled)
		_refresh_audio()
	)
	btn_title_voice = _toggle(0xf00e5, Ui.t("driveVoice"), func():
		SoundFX.set_voice_enabled(not SaveData.voice_enabled)
		voice_toggled.emit(SaveData.voice_enabled)
		_refresh_audio()
	)
	btn_title_debug = _make_button(Ui.t("driveDebug"), Ui.c("gray"), Ui.c("text"))
	btn_title_debug.pressed.connect(open_debug_panel)
	btn_title_debug.hide()
	_settings.add_child(btn_title_debug)
	_controls = VBoxContainer.new()
	_controls.add_theme_constant_override("separation", 10)
	_sheet_content.add_child(_controls)
	_controls.add_child(_make_label(Ui.t("driveGestures"), _f_bold, _menu_size(17), Ui.c("text")))
	for info in [[0xf01fa, "driveChangeLane"], [0xf575, "drivePlayBrake"], [0xf57e, "drivePlayTurbo"]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		line.add_child(_symbol(info[0], 24, Ui.c("accent")))
		line.add_child(Ui.label(Ui.t(info[1]), _menu_size(15), 500, Ui.c("text"), true))
		_controls.add_child(line)

	_modes = VBoxContainer.new()
	_modes.add_theme_constant_override("separation", 8)
	_sheet_content.add_child(_modes)
	missions_list = VBoxContainer.new()
	missions_list.add_theme_constant_override("separation", 20)
	_sheet_content.add_child(missions_list)
	pause_overlay = VBoxContainer.new()
	pause_overlay.add_theme_constant_override("separation", 8)
	_sheet_content.add_child(pause_overlay)
	var resume := _make_button(Ui.t("gameLobbyContinue"), Ui.c("accent"), Color.WHITE, _menu_size(16), 12, 54)
	resume.pressed.connect(func(): resume_requested.emit())
	pause_overlay.add_child(resume)
	var restart := _make_button(Ui.t("gameLobbyNewRunConfirm"), Ui.c("gray"), Ui.c("text"), _menu_size(15), 12, 50)
	restart.pressed.connect(func(): restart_requested.emit())
	pause_overlay.add_child(restart)
	var exit := _make_button(Ui.t("gameExitToMenu"), Ui.c("red_light"), Ui.c("red"), _menu_size(15), 12, 50)
	exit.pressed.connect(func(): exit_to_menu_requested.emit())
	pause_overlay.add_child(exit)
	pause_overlay.hide()


func _muted() -> Color:
	return Color("#A9B0BE") if Ui.dark else Color("#646D80")


func _toggle(code: int, title: String, action: Callable) -> Button:
	var b := _make_button("", Color.TRANSPARENT, Ui.c("text"), 16, 12, 52)
	b.accessibility_name = title
	b.pressed.connect(action)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_child(_symbol(code, 24, Ui.c("text")))
	var label := _make_label(title, _f_semi, _menu_size(16), Ui.c("text"))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var state := _symbol(0xf0240, 42, Ui.c("secondary"))
	b.set_meta("switch", state)
	row.add_child(state)
	_settings.add_child(b)
	return b


func _set_toggle(b: Button, active: bool) -> void:
	var state: Label = b.get_meta("switch")
	state.text = char(0xf0241 if active else 0xf0240)
	state.add_theme_color_override("font_color", Ui.c("accent" if active else "secondary"))
	b.accessibility_description = Ui.t("driveEnabled" if active else "driveDisabled")


func _refresh_audio() -> void:
	var sound := SoundFX.is_sound_active()
	_set_toggle(btn_title_sound, sound)
	_set_toggle(btn_title_voice, sound and SaveData.voice_enabled)
	btn_title_voice.disabled = not sound
	btn_title_voice.modulate.a = 1.0 if sound else 0.46


func _layout_menu_sheet() -> void:
	if not menu_overlay.visible:
		return
	for side in ["left", "right"]:
		_sheet_padding.add_theme_constant_override("margin_" + side, _menu_gutter() + 20)
	_sheet_padding.add_theme_constant_override("margin_bottom", 20 + roundi(_safe_bottom))
	var room := get_viewport().get_visible_rect().size.y - _safe_top - _safe_bottom - 64 - maxf(44, _sheet_heading.get_combined_minimum_size().y)
	_sheet_scroll.custom_minimum_size.y = minf(_sheet_content.get_combined_minimum_size().y, maxf(64, room))
	_sheet.offset_top = 0
	_sheet.offset_bottom = 0


func _open_sheet(id: String, heading: String) -> void:
	_sheet_id = id
	_sheet_heading.text = heading
	_settings.visible = id in ["settings", "pause"]
	_controls.visible = id == "settings"
	btn_title_debug.visible = _debug_is_unlocked or (debug_tools_available and id == "settings")
	_modes.visible = id == "modes"
	missions_list.visible = id == "missions"
	pause_overlay.visible = id == "pause"
	_refresh_audio()
	_sheet_scroll.scroll_vertical = 0
	var animate := not menu_overlay.visible and not _reduce_motion
	menu_overlay.show()
	_layout_menu_sheet()
	if animate:
		menu_overlay.modulate.a = 0.0
		_sheet_anim = menu_overlay.create_tween()
		_sheet_anim.tween_property(menu_overlay, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _close_sheet() -> void:
	if is_instance_valid(_sheet_anim):
		_sheet_anim.kill()
	menu_overlay.modulate.a = 1.0
	menu_overlay.hide()
	pause_overlay.hide()
	_sheet_id = ""


func dismiss_menu() -> void:
	if _sheet_id == "pause":
		resume_requested.emit()
	else:
		_close_sheet()


func open_settings() -> void:
	_open_sheet("settings", Ui.t("settings"))


func _clear_rows(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


func open_modes() -> void:
	_clear_rows(_modes)
	for id: String in GameConfig.GAME_MODES:
		var info: Dictionary = GameConfig.GAME_MODES[id]
		var locked := id == "vice" and not SaveData.vice_city_unlocked
		var selected := id == _available_mode()
		var tint := Ui.c("accent") if selected else Ui.c("text")
		var label := Ui.t(info.title)
		var hint := Ui.t("driveLocked" if locked else info.hint, {
			"streak": GameConfig.VICE_STREAK_TRIGGER, "count": GameConfig.EXAM_QUESTIONS_TARGET,
			"seconds": int(GameConfig.VICE_SPRINT_DURATION)})
		var option := _make_button("", Ui.c("accent_light" if selected else "field"), tint, 16, 14, 76)
		option.accessibility_name = label
		option.accessibility_description = hint
		option.disabled = locked
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 12)
		option.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 14
		row.offset_right = -14
		row.add_child(_symbol(info.icon, 26, tint))
		var lines := VBoxContainer.new()
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.alignment = BoxContainer.ALIGNMENT_CENTER
		lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lines.add_theme_constant_override("separation", 3)
		lines.add_child(_make_label(label, _f_bold, _menu_size(16), Ui.c("text")))
		var detail := Ui.label(hint, _menu_size(14), 500, _muted(), true)
		detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_child(detail)
		row.add_child(lines)
		lines.minimum_size_changed.connect(func(): option.custom_minimum_size.y = maxf(76, lines.get_combined_minimum_size().y + 22))
		if locked or selected:
			row.add_child(_symbol(0xf889 if locked else 0xf635, 22, _muted() if locked else tint))
		option.pressed.connect(func():
			SaveData.set_selected_mode(id)
			_refresh_title_toggles()
			_close_sheet()
			mode_selected.emit(id)
		)
		_modes.add_child(option)
	_open_sheet("modes", Ui.t("driveMode"))


func _progress_bar(progress: int, target: int, complete: bool) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 7
	bar.max_value = maxi(target, 1)
	bar.value = progress
	bar.add_theme_stylebox_override("background", Ui.box(Ui.c("gray"), 4))
	bar.add_theme_stylebox_override("fill", Ui.box(Ui.c("green" if complete else "accent"), 4))
	return bar


func _objective(title: String, progress: int, target: int, reward: int, done: bool, rank := false, start := 0) -> VBoxContainer:
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	if done or rank:
		header.add_child(_symbol(0xf707 if rank else 0xf635, 21, Ui.c("accent" if rank else "green")))
	header.add_child(Ui.label(title, _menu_size(16), 700 if rank else 600, Ui.c("text"), true))
	if reward > 0:
		header.add_child(_make_label("+%d" % reward, _f_bold, _menu_size(15), Ui.c("text")))
		header.add_child(_symbol(MiniGameHud.ICON_STAR, 19, Ui.c("gold")))
	body.add_child(header)
	if target > 0:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		var bar := _progress_bar(progress, target, done)
		bar.min_value = start
		line.add_child(bar)
		line.add_child(_make_label("%d / %d" % [mini(progress, target), target], _f_semi, 13, _muted()))
		body.add_child(line)
	return body


func open_missions() -> void:
	SaveData.ensure_missions()
	_clear_rows(missions_list)
	var rank := GameConfig.get_rank(SaveData.total_score)
	var next := GameConfig.get_next_rank(SaveData.total_score)
	var rank_name := GameConfig.rank_name(rank)
	if not next.is_empty():
		rank_name += " → " + GameConfig.rank_name(next)
	var rank_row := _objective(rank_name, SaveData.total_score, int(next.get("min_score", 0)), int(next.get("reward_stars", 0)), next.is_empty(), true, rank.min_score)
	if SaveData.best_score > 0:
		rank_row.add_child(_make_label(Ui.t("gameBestScore", {"score": SaveData.best_score}), _f_med, 14, _muted()))
	missions_list.add_child(rank_row)
	var line := ColorRect.new()
	line.custom_minimum_size.y = 1
	line.color = Ui.c("divider")
	missions_list.add_child(line)
	for m in SaveData.active_missions:
		if m is Dictionary:
			var caption := Ui.t(MISSIONS.get(m.type, "driveMissions"))
			missions_list.add_child(_objective(caption, m.progress, m.target, m.reward, m.completed))
	if SaveData.has_completed_missions():
		var refresh := _make_button(Ui.t("driveNewMissions"), Ui.c("accent"), Color.WHITE, 16, 12, 52)
		refresh.pressed.connect(func():
			SaveData.refresh_completed_missions()
			open_missions()
			_refresh_title_toggles()
		)
		missions_list.add_child(refresh)
	_open_sheet("missions", Ui.t("driveMissions"))


# Shared result screen. Drive uses trophies for score and stars for the garage.
class DriveResults extends MiniGameResults:
	var garage_button: Button
	var _reward_count: Label
	var _reward_label: Label

	func _init() -> void:
		super()
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		content.add_theme_constant_override("separation", 12)
		content.size_flags_vertical = SIZE_EXPAND | SIZE_SHRINK_CENTER
		score_icon.text = char(0xf707)
		# The shared card reads the labels directly, even during the count-up.
		share_pressed.connect(func():
			if is_instance_valid(_numbers):
				_numbers.kill()
			_update_count(1.0)
		)
		score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		exit_button.accessibility_name = Ui.t("gameExitToMenu")
		exit_button.tooltip_text = exit_button.accessibility_name
		garage_button = _button(Ui.t("driveGarageTitle"), false)
		garage_button.accessibility_name = garage_button.text
		_action_icon(garage_button, 0xf6b3)
		_actions.add_child(garage_button)
		_build_rewards()
		# Wrapped titles and action rows can briefly grow the card before the
		# first container pass. Return the surplus height to the safe area.
		card.minimum_size_changed.connect(_fit_card)

	func _fit_card() -> void:
		if _bounds.has_area() and card.size.y > _bounds.size.y:
			card.size.y = _bounds.size.y

	func _exit_tree() -> void:
		if is_instance_valid(_car):
			Models.release_geometry(_car)

	func set_car() -> void:
		if is_instance_valid(_car):
			Models.release_geometry(_car)
		var skin := SaveData.get_active_skin()
		var tier := SaveData.selected_car_tier
		set_vehicle(GameConfig.get_car_id(tier), Color(String(skin.color)), bool(skin.get("leopard", false)))
		_camera.size = maxf(3.2, GameConfig.get_car_dims(tier).y * 1.5)
		set_game_mode("drive")

	func hide_results() -> void:
		super()
		_reset_button(garage_button)

	func respect_reduced_motion() -> void:
		for tween: Tween in [_arrival, _reveal, _numbers]:
			if is_instance_valid(tween):
				tween.custom_step(1.0)
		_rays.set_process(false)

	func _game_title() -> String:
		return Ui.t("gamesDriveTitle")

	# On short runs whole metres are more useful than a rounded 0.0 km.
	func _distance_text(km: float) -> String:
		if _distance_m >= 0 and _distance_m < 1000:
			return "%d %s" % [roundi(_distance_m * _count_progress), Ui.t("gameMeters")]
		return super(km)

	func layout(bounds: Rect2) -> void:
		super(bounds)
		var scale_limit := minf(1.5, maxf(1.0, bounds.size.x / 260.0))
		var caption_scale := clampf(Ui.text_scale(), 0.9, scale_limit)
		title_label.add_theme_font_size_override("font_size", roundi(20 * caption_scale))
		_reward_count.add_theme_font_size_override("font_size", stat_values[0].get_theme_font_size("font_size"))
		_reward_label.add_theme_font_size_override("font_size", stat_captions[0].get_theme_font_size("font_size"))
		cover.custom_minimum_size.y = clampf(bounds.size.y - 380 * caption_scale, 110, 260)
		_actions.visible = true
		restart_button.add_theme_font_size_override("font_size", roundi(16 * caption_scale))
		var room := minf(bounds.size.x, 520) - _actions.get_theme_constant("h_separation")
		var required := 0.0
		for button: Button in [garage_button, mistakes_button]:
			var caption := button.get_meta("caption") as Label
			caption.add_theme_font_size_override("font_size", roundi(14 * caption_scale))
			var caption_width := caption.get_theme_font("font").get_string_size(
				caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, caption.get_theme_font_size("font_size")
			).x
			required = maxf(required, caption_width + 52)
		_actions.columns = 2 if mistakes_button.visible and room >= required * 2 else 1
		for button: Button in [garage_button, mistakes_button, restart_button]:
			button.custom_minimum_size.y = maxf(52, roundf(32 * caption_scale + 16))

	func _build_rewards() -> void:
		# A third value on the same row as accuracy and distance.
		var column := VBoxContainer.new()
		column.size_flags_horizontal = SIZE_EXPAND_FILL
		stat_values[1].get_parent().get_parent().add_child(column)
		_reward_count = Ui.scaled_label("", 24, 800, Color.WHITE, true)
		_reward_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(_reward_count)
		_reward_label = Ui.scaled_label(Ui.t("driveStars"), 12, 500, Color(1, 1, 1, 0.65), true)
		_reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(_reward_label)

	func set_rewards(earned: int) -> void:
		_reward_count.text = "+%d" % earned
		_reward_count.accessibility_name = Ui.t("driveResultRewards", {"count": earned})


func _build_gameover_overlay() -> void:
	_results = DriveResults.new()
	gameover_overlay = _results
	_results.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_results.exit_pressed.connect(func(): exit_to_menu_requested.emit())
	_results.restart_pressed.connect(func(): restart_requested.emit())
	_results.mistakes_pressed.connect(open_mistakes)
	_results.garage_button.pressed.connect(func(): open_garage())
	add_child(_results)
	_results.resized.connect(func(): _layout_results(roundi(_safe_top), roundi(_safe_bottom)))


func _layout_results(ti: int, bi: int) -> void:
	if _results == null:
		return
	var viewport := get_viewport().get_visible_rect().size
	var inset := maxf(16, (viewport.x - 520) * 0.5)
	_results.layout(Rect2(inset, ti + 8, viewport.x - inset * 2, viewport.y - ti - bi - 24))
	if _mistakes_m != null:
		_mistakes_m.add_theme_constant_override("margin_left", roundi(inset))
		_mistakes_m.add_theme_constant_override("margin_right", roundi(inset))
		_mistakes_m.add_theme_constant_override("margin_top", 8 + ti)
		_mistakes_m.add_theme_constant_override("margin_bottom", 12 + bi)


func _build_mistakes_overlay() -> void:
	mistakes_overlay = ColorRect.new()
	(mistakes_overlay as ColorRect).color = Ui.c("background")
	mistakes_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mistakes_overlay.visible = false
	add_child(mistakes_overlay)
	_mistakes_m = MarginContainer.new()
	_mistakes_m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mistakes_overlay.add_child(_mistakes_m)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_mistakes_m.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Ui.label(Ui.t("gameMistakesReview"), roundi(20 * clampf(Ui.text_scale(), 0.9, 1.5)), 700, Ui.c("text"), true)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)
	var close := _icon_button(MiniGameHud.ICON_CLOSE, Ui.t("close"), Ui.c("card"), Ui.c("text"))
	close.pressed.connect(func(): mistakes_overlay.hide())
	header.add_child(close)
	_mistake_scroll = ScrollContainer.new()
	_mistake_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mistake_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_mistake_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	column.add_child(_mistake_scroll)
	mistakes_list = VBoxContainer.new()
	mistakes_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mistakes_list.add_theme_constant_override("separation", 14)
	_mistake_scroll.add_child(mistakes_list)


func _review_answer(text: String, correct: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := Ui.box(Ui.c("green_light" if correct else "red_light"), 12)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var status := Ui.icon(0xf635 if correct else 0xf616, 20, Ui.c("green" if correct else "red"))
	status.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	status.accessibility_name = Ui.t("gameCorrect" if correct else "gameMistake")
	row.add_child(status)
	row.add_child(Ui.scaled_label(text, 15, 600, Ui.c("text"), true))
	return panel


func open_mistakes() -> void:
	if _last_mistakes.is_empty():
		return
	mistakes_overlay.show()
	_mistake_scroll.scroll_vertical = 0
	if mistakes_list.get_child_count() > 0:
		return
	for entry: Dictionary in _last_mistakes:
		var q: Dictionary = entry.question
		var card := PanelContainer.new()
		var style := Ui.box(Ui.c("card"), 16)
		style.set_content_margin_all(14)
		card.add_theme_stylebox_override("panel", style)
		mistakes_list.add_child(card)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 10)
		card.add_child(column)
		column.add_child(Ui.scaled_label(Ui.t("driveResultQuestion", {
			"ticket": int(q.ticket), "number": int(q.num)
		}), 13, 600, Ui.c("accent"), true))
		if _question_bank_ref != null and q.get("image") != null:
			var image := TextureRect.new()
			image.expand_mode = TextureRect.EXPAND_FIT_HEIGHT_PROPORTIONAL
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			image.hide()
			column.add_child(image)
			_question_bank_ref.request_image(q.image, func(texture: Texture2D):
				if texture != null and is_instance_valid(image):
					image.texture = texture
					image.show()
			)
		column.add_child(Ui.scaled_label(String(q.question), 17, 700, Ui.c("text"), true))
		var chosen := int(entry.chosen_idx)
		var answer := String(q.answers[chosen].text) if chosen >= 0 and chosen < q.answers.size() else Ui.t("driveResultClosedLane")
		column.add_child(_review_answer(answer, false))
		column.add_child(_review_answer(String(q.answers[int(q.correct_index)].text), true))
		var comment := String(q.get("comment", "")).strip_edges()
		if not comment.is_empty():
			column.add_child(Ui.scaled_label(comment, 15, 400, Ui.c("text"), true))


# --- Public screen transitions & updates ---
func clear_transient_overlays() -> void:
	_bonus.hide()
	_bonus_left = 0.0
	for id: String in EFFECTS:
		update_effect(id, 0.0)
	for p: Dictionary in _active_popups:
		if is_instance_valid(p.get("node")):
			(p.node as Node).queue_free()
	_active_popups.clear()
	if hint_banner != null:
		hint_banner.visible = false
	if event_banner != null:
		event_banner.visible = false
	_hint_t = 0.0
	_event_t = 0.0
	_damage_flash = 0.0
	_splash_alpha = 0.0
	set_fx_levels(0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
	if glitch_rect != null:
		glitch_rect.visible = false


func show_title() -> void:
	clear_transient_overlays()
	title_root.visible = true
	play_hud.visible = false
	question_panel.visible = false
	garage_overlay.visible = false
	_close_sheet()
	_results.hide_results()
	mistakes_overlay.visible = false
	_refresh_title_toggles()


func show_playing() -> void:
	clear_transient_overlays()
	title_root.visible = false
	play_hud.visible = true
	garage_overlay.visible = false
	_close_sheet()
	_results.hide_results()
	mistakes_overlay.visible = false
	if debug_panel != null:
		debug_panel.visible = false
	question_panel.visible = false
	if buff_bar != null:
		buff_bar.visible = false
	if vice_pill != null:
		vice_pill.visible = false
	event_banner.visible = false
	if tier_pill != null:
		tier_pill.visible = true


func set_telemetry_visible(enabled: bool) -> void:
	if telemetry_pill != null:
		telemetry_pill.visible = enabled


func update_telemetry(fps: int, speed_kmh: int, _dist_m: int, car_name: String, biome_name: String) -> void:
	if lbl_telemetry != null and telemetry_pill != null and telemetry_pill.visible:
		lbl_telemetry.text = "%d FPS · %d %s · %s · %s" % [fps, speed_kmh, Ui.t("gameSpeedUnit"), car_name, biome_name]


func show_pause(paused: bool) -> void:
	if paused:
		_open_sheet("pause", Ui.t("gamePause"))
	else:
		_close_sheet()


func show_gameover(score: int, is_new_record: bool, dist_m: int, stars_earned: int, correct: int, total_q: int, mistakes: Array[Dictionary], header_title: String = "") -> void:
	clear_transient_overlays()
	title_root.hide()
	play_hud.hide()
	_close_sheet()
	question_panel.hide()
	mistakes_overlay.hide()
	for child in mistakes_list.get_children():
		mistakes_list.remove_child(child)
		child.queue_free()
	_last_mistakes = mistakes.duplicate()
	_results.set_car()
	_results.title_label.text = header_title if not header_title.is_empty() else Ui.t("gameOver")
	_results.show_results(score, correct, maxi(0, total_q - correct), 0, is_new_record, SaveData.best_score)
	_results.set_distance(dist_m)
	if _reduce_motion:
		_results.respect_reduced_motion()
	_results.stat_values[0].get_parent().visible = total_q > 0
	_results.mistakes_button.visible = not mistakes.is_empty()
	_results.mistakes_button.disabled = mistakes.is_empty()
	var errors := Ui.t("gameRunMistakesButton", {"count": mistakes.size()})
	(_results.mistakes_button.get_meta("caption") as Label).text = errors
	_results.mistakes_button.accessibility_name = errors
	_results.set_rewards(stars_earned)
	_layout_results(roundi(_safe_top), roundi(_safe_bottom))


func update_stats(score: int, combo: int, fever: bool, stars_run: int, hp: int, max_hp: int, drive_level: int = 1, speed_kmh: int = 0, exam_info: String = "") -> void:
	lbl_score.text = str(score)
	lbl_stars_run.text = str(stars_run)
	_speed_value.text = str(speed_kmh)
	_exam.text = exam_info
	_exam.visible = not exam_info.is_empty()

	var compact := lbl_score.text.length() > 7 or lbl_stars_run.text.length() > 6
	if _ride_hp != hp or _ride_max_hp != max_hp or _health_count.visible != compact:
		_ride_hp = hp
		_ride_max_hp = max_hp
		MiniGameHud.paint_lives(hp_icons, _health_count, hp, compact)
		if not compact:
			for i in hp_icons.size():
				hp_icons[i].visible = i < max_hp

	tier_pill.visible = drive_level > 1
	combo_pill.visible = combo >= 2
	_ride_streak.visible = not question_panel.visible and (_exam.visible or tier_pill.visible or combo_pill.visible)
	if tier_pill.visible:
		lbl_tier.text = "×%s" % str(GameConfig.get_drive_level_mult(drive_level))
	if combo_pill.visible:
		lbl_combo.text = MiniGameHud.combo_text(combo, true)
		var color := Ui.c("gold") if fever else Ui.c("text")
		if lbl_combo.get_theme_color("font_color") != color:
			lbl_combo.add_theme_color_override("font_color", color)


func update_turbo(charge: float, active: bool) -> void:
	var ready := charge >= 0.999 and not active
	_turbo_ring.fraction = charge
	if _turbo_is_ready == ready and _turbo_active == active and btn_turbo.disabled == (not ready):
		return
	_turbo_is_ready = ready
	_turbo_active = active
	btn_turbo.disabled = not ready
	btn_turbo.mouse_filter = Control.MOUSE_FILTER_STOP if ready else Control.MOUSE_FILTER_IGNORE
	_turbo_ring.visible = not ready and not active
	_turbo_icon.modulate = Color.WHITE if ready else Ui.c("accent" if active else "secondary")
	btn_turbo.add_theme_stylebox_override("disabled", Ui.box(Ui.c("accent_light" if active else "card"), 38))


func show_event_banner(badge_txt: String, badge_col: Color, body_txt: String, duration: float = 0.65) -> void:
	if question_panel.visible and not _q_shown_result:
		return
	lbl_event_badge.text = badge_txt
	var badge_style := event_badge.get_theme_stylebox("panel") as StyleBoxFlat
	badge_style.bg_color = badge_col
	lbl_event_text.text = body_txt
	event_banner.visible = true
	_event_t = duration
	_update_notices()


func show_hint(text: String, duration: float = 2.8) -> void:
	if question_panel.visible:
		return
	lbl_hint.text = text
	_hint_t = duration
	hint_banner.modulate.a = 1.0
	hint_banner.visible = not event_banner.visible


func _ride_bar_value(bar: ProgressBar, ratio: float, color: Color) -> void:
	bar.value = clampf(ratio, 0.0, 1.0)
	var fill := bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill.bg_color != color:
		fill.bg_color = color


func update_vice_banner(active: bool, time_left: float, total_dur: float, scenario: String = "festival", mult: float = 2.0) -> void:
	vice_pill.visible = active and not question_panel.visible
	if not vice_pill.visible:
		return
	var meta: Dictionary = GameConfig.VICE_SCENARIO_META.get(scenario, GameConfig.VICE_SCENARIO_META.festival)
	var title := "%s  ×%s" % [GameConfig.vice_name(scenario), str(snappedf(mult, 0.5))]
	if total_dur > 0.0:
		title += "  ·  " + Ui.t("gameSecondsLeft", {"seconds": ceili(time_left)})
	lbl_vice_timer.text = title
	prog_vice_timer.visible = total_dur > 0.0
	_ride_bar_value(prog_vice_timer, time_left / maxf(total_dur, 0.1), Color(String(meta.color)))


func update_branch_banner(active: bool, time_left: float, total_dur: float, branch_id: String) -> void:
	vice_pill.visible = active and not question_panel.visible
	if not vice_pill.visible:
		return
	var meta: Dictionary = GameConfig.ROAD_BRANCH_META.get(branch_id, GameConfig.ROAD_BRANCH_META.express)
	lbl_vice_timer.text = "%s  ·  %s" % [GameConfig.branch_name(branch_id), Ui.t("gameSecondsLeft", {"seconds": maxi(1, ceili(time_left))})]
	prog_vice_timer.visible = true
	_ride_bar_value(prog_vice_timer, time_left / maxf(0.1, total_dur), Color(String(meta.color)))


# Use the granted duration, including car and tuning modifiers. The remaining
# time comes from the simulation so pauses, slow motion and early loss agree.
func begin_effect(id: String, seconds: float) -> void:
	if _effects.has(id):
		_effects[id].duration = seconds


func update_effect(id: String, seconds: float) -> void:
	var badge: MeterArc = _effects[id]
	var active := seconds > 0.0
	if badge.visible != active:
		badge.visible = active
		var count := 0
		for item: MeterArc in _effects.values():
			if item.visible:
				count += 1
		buff_bar.columns = 2 if count > 4 else 1
		buff_bar.visible = count > 0
	if active:
		badge.duration = maxf(badge.duration, seconds)
		badge.fraction = seconds / badge.duration
	else:
		badge.duration = 0.0


func show_bonus(glyph: int, points: int, caption: String) -> void:
	if not play_hud.visible:
		return
	_bonus_icon.text = char(glyph)
	_bonus_points.text = "+%d" % points
	_bonus.accessibility_name = caption + " " + _bonus_points.text
	_bonus_left = 0.95
	_bonus.modulate.a = 1.0
	_bonus.show()


func show_question(q: Dictionary, lanes: Array = []) -> void:
	_current_q_data = q
	_q_shown_result = false
	_q_hide_timer = 0.0
	_mission_stars = 0
	_question_stars = 0
	_question_healed = false
	_question_rewards.hide()
	question_panel.visible = true
	_lane_header.visible = true
	q_feedback_banner.visible = false
	_event_t = 0.0
	_hint_t = 0.0
	for item in [event_banner, hint_banner, _ride_streak, vice_pill]:
		item.visible = false
	_update_notices()

	q_text_label.text = String(q.get("question", ""))
	_attach_picture(null)
	if _question_bank_ref != null and q.get("image") != null:
		var expected_qid := String(q.get("id", ""))
		_question_bank_ref.request_image(q.image, func(loaded: Texture2D):
			if loaded != null and question_panel.visible and String(_current_q_data.get("id", "")) == expected_qid:
				_attach_picture(loaded)
		)

	var answers: Array = q.get("answers", [])
	var total := 0
	for i in q_answer_chips.size():
		q_answer_chips[i].visible = i < answers.size()
		if i < answers.size():
			q_answer_labels[i].text = String(answers[i].text)
			total += q_answer_labels[i].text.length()
	var dense := total > 125 or (answers.size() == 4 and total > 88) or q_text_label.text.length() > 90
	q_text_label.add_theme_font_size_override("font_size", 15 if dense else 16)
	for i in q_answer_labels.size():
		q_answer_labels[i].add_theme_font_size_override("font_size", 13 if dense else 14)
		var style := q_answer_chips[i].get_theme_stylebox("panel") as StyleBoxFlat
		style.content_margin_top = 4 if dense else 6
		style.content_margin_bottom = style.content_margin_top
	_selected_answer = -2
	_physical_lane = -1
	_lane_answers.assign(lanes)
	_lane_map.visible = _lane_answers.size() == GameConfig.LANE_COUNT
	_paint_gate_map()
	_paint_lane(-2)
	_reveal_answers()


func hide_question() -> void:
	question_panel.visible = false
	_q_shown_result = false
	_q_hide_timer = 0.0


func update_question_lane(current_answer_idx: int, lane: int) -> void:
	if not question_panel.visible or _q_shown_result:
		return
	if _physical_lane != lane:
		_physical_lane = lane
		_paint_gate_map()
	if _selected_answer != current_answer_idx:
		_selected_answer = current_answer_idx
		_paint_lane(current_answer_idx)


# Numbers map choices to the four actual lanes, including duplicated or closed ones.
func _paint_gate_map() -> void:
	if not _lane_map.visible:
		return
	for i in _lane_cells.size():
		var answer := _lane_answers[i]
		var cell := _lane_cells[i]
		var selected := i == _physical_lane
		cell.text = "×" if answer < 0 else str(answer + 1)
		var style := cell.get_theme_stylebox("normal") as StyleBoxFlat
		style.bg_color = Ui.c("red" if answer < 0 else "accent") if selected else Ui.c("gray")
		cell.add_theme_color_override("font_color", Color.WHITE if selected else _muted())


func _paint_lane(index: int) -> void:
	var blocked := index == -1
	var tone := Ui.c("red") if blocked else _muted()
	_lane_indicator.text = char(0xf02a1 if blocked else 0xf01fa)
	_lane_indicator.add_theme_color_override("font_color", tone)
	_lane_prompt.text = Ui.t("drivePlayBlocked" if blocked else "drivePlayLane")
	_lane_prompt.add_theme_color_override("font_color", tone)
	for i in q_answer_chips.size():
		var selected := i == index
		_paint_answer(i, Ui.c("accent_light" if selected else "field"), Ui.c("accent") if selected else _muted(), 0xf6b3 if selected else 0)


func _paint_answer(index: int, fill: Color, ink: Color, icon: int) -> void:
	var style := q_answer_chips[index].get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = fill
	var indicator := _answer_icons[index]
	_answer_numbers[index].add_theme_color_override("font_color", ink)
	indicator.modulate.a = 0.0 if icon == 0 else 1.0
	if icon != 0:
		indicator.text = char(icon)
		indicator.add_theme_color_override("font_color", ink)


func show_question_result(correct: bool, chosen_idx: int, correct_idx: int) -> void:
	if not question_panel.visible:
		return
	_q_shown_result = true
	_q_hide_timer = 1.75 if correct else 2.65
	_lane_header.visible = false
	q_feedback_banner.visible = true
	q_feedback_label.text = Ui.t("gameCorrect" if correct else "gameMistake")
	_feedback_icon.text = char(0xf635 if correct else 0xf616)
	_feedback_icon.add_theme_color_override("font_color", Ui.c("green" if correct else "red"))
	if _mission_stars > 0:
		_refresh_question_rewards()
	# Keep the question in place and compare only the two relevant answers.
	# Explanations are available without a time limit in the review.
	for i in q_answer_chips.size():
		q_answer_chips[i].visible = i == correct_idx or i == chosen_idx
		if i == correct_idx:
			_paint_answer(i, Ui.c("green_light"), Ui.c("green"), 0xf6d4)
		elif i == chosen_idx:
			_paint_answer(i, Ui.c("red_light"), Ui.c("red"), 0xf647)


func show_question_bonus(stars: int, healed: bool) -> void:
	_question_stars = stars
	_question_healed = healed
	_refresh_question_rewards()


func show_mission_reward(stars: int) -> void:
	if question_panel.visible:
		_mission_stars += stars
		if _q_shown_result:
			_refresh_question_rewards()
	else:
		if not _active_popups.is_empty():
			stars += int(_active_popups[0].get("mission", 0))
		spawn_popup(Ui.t("drivePlayMissionDone"), GameConfig.GREEN, 14, stars)


func _refresh_question_rewards() -> void:
	for item in _question_rewards.get_children():
		_question_rewards.remove_child(item)
		item.queue_free()
	if _question_healed:
		_question_rewards.add_child(_symbol(MiniGameHud.ICON_HEART, 17, Ui.c("red")))
	if _question_stars > 0:
		_add_star_amount(_question_rewards, _question_stars)
	if _mission_stars > 0:
		var task := _symbol(0xf637, 18, Ui.c("green"))
		task.accessibility_name = Ui.t("drivePlayMissionDone")
		_question_rewards.add_child(task)
		_add_star_amount(_question_rewards, _mission_stars)
	_question_rewards.show()


func _add_star_amount(row: HBoxContainer, amount: int) -> void:
	row.add_child(_make_label("+%d" % amount, _f_bold, 14, Ui.c("text")))
	row.add_child(_symbol(MiniGameHud.ICON_STAR, 18, Ui.c("gold")))


# Road safety messages take precedence over transient rewards and scenery.
func _update_notices() -> void:
	var free_slot := not question_panel.visible and not event_banner.visible
	hint_banner.visible = _hint_t > 0.0 and free_slot and _active_popups.is_empty()
	for popup in _active_popups:
		popup.node.visible = free_slot


func spawn_popup(text: String, color: Color = GameConfig.ACCENT, _font_size: int = 13, mission_stars := 0) -> void:
	if question_panel.visible or not play_hud.visible:
		return
	for popup in _active_popups:
		popup.node.hide()
		popup.node.queue_free()
	_active_popups.clear()
	var notice := _ride_panel(_ride_top, 10, 6)
	notice.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := _ride_row(notice, 6)
	var icon := 0xf816
	if color == GameConfig.GREEN:
		icon = 0xf635
	elif color == GameConfig.RED:
		icon = 0xf02a1
	elif color == GameConfig.GOLD:
		icon = MiniGameHud.ICON_STAR
	row.add_child(_symbol(icon, 18, color))
	var label := Ui.label(text, 14, 600, Ui.c("text"), true)
	row.add_child(label)
	if mission_stars > 0:
		_add_star_amount(row, mission_stars)
	_pass_steering(notice)
	_active_popups.append({"node": notice, "t": 0.0, "dur": 1.35, "mission": mission_stars})
	_update_notices()


func trigger_damage_flash() -> void:
	_damage_flash = 1.0


func trigger_splash_fx(is_ice: bool = false) -> void:
	_splash_alpha = 1.0
	_splash_is_ice = is_ice


func set_fx_levels(speed_lines: float, glitch: float, fever: float, flat_tire: float = 0.0, surge: float = 0.0, lightning: float = 0.0) -> void:
	_speed_lines_alpha = speed_lines
	_glitch_alpha = glitch
	_fever_alpha = fever
	_flat_alpha = flat_tire
	_surge_alpha = surge
	_lightning_alpha = lightning


func _process(delta: float) -> void:
	if pause_overlay.visible:
		return
	_fx_clock += delta
	_damage_flash = maxf(0.0, _damage_flash - delta * 2.8)
	_splash_alpha = maxf(0.0, _splash_alpha - delta * 1.15)
	var fx := fx_layer as FxCanvas
	if fx != null:
		fx.speed_alpha = _speed_lines_alpha
		fx.damage_alpha = _damage_flash
		fx.glitch_alpha = _glitch_alpha
		fx.fever_alpha = _fever_alpha
		fx.flat_alpha = _flat_alpha
		fx.surge_alpha = _surge_alpha
		fx.lightning_alpha = _lightning_alpha
		fx.splash_alpha = _splash_alpha
		fx.splash_is_ice = _splash_is_ice
		fx.clock = _fx_clock
		fx.queue_redraw()
	if glitch_rect != null and glitch_mat != null:
		glitch_rect.visible = _glitch_alpha > 0.02
		if glitch_rect.visible:
			glitch_mat.set_shader_parameter("strength", _glitch_alpha * 0.65)
			glitch_mat.set_shader_parameter("clock", _fx_clock)

	if not play_hud.visible:
		return

	if _bonus_left > 0.0:
		_bonus_left = maxf(0, _bonus_left - delta)
		_bonus.modulate.a = minf(1.0, _bonus_left * 4.0)
		_bonus.visible = _bonus_left > 0.0

	if question_panel.visible and _q_shown_result:
		_q_hide_timer -= delta
		if _q_hide_timer <= 0.0:
			hide_question()

	if _event_t > 0.0:
		_event_t -= delta
		if _event_t <= 0.0:
			event_banner.visible = false
			_update_notices()

	if _hint_t > 0.0:
		_hint_t -= delta
		hint_banner.modulate.a = clampf(_hint_t * 2.0, 0.0, 1.0)
		if _hint_t <= 0.0:
			hint_banner.visible = false

	if not _active_popups.is_empty():
		var popup := _active_popups[0]
		popup.t += delta
		var remaining := float(popup.dur) - float(popup.t)
		popup.node.modulate.a = clampf(remaining * 3.0, 0.0, 1.0)
		if remaining <= 0.0:
			popup.node.queue_free()
			_active_popups.clear()
			_update_notices()
