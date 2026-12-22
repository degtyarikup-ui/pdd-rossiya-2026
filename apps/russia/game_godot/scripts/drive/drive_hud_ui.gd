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
signal vice_mode_requested()
signal turbo_button_pressed()
signal brake_button_pressed()
signal reels_toggled(enabled: bool)
signal sound_toggled(enabled: bool)
signal voice_toggled(enabled: bool)
signal debug_unlocked()

const DEBUG_TAP_COUNT := 7
const DEBUG_TAP_GAP_MSEC := 3000

var _f_reg: Font
var _f_med: Font
var _f_semi: Font
var _f_bold: Font
var _f_extra: Font
var _tex_star: Texture2D
var _tex_loc: Texture2D

# Root overlays
var glitch_layer: CanvasLayer
var debug_panel: DebugPanel
var title_root: Control
var play_hud: Control
var question_panel: PanelContainer
var garage_overlay: Control
var missions_overlay: Control
var pause_overlay: Control
var gameover_overlay: Control
var mistakes_overlay: Control
var fx_layer: Control
var popups_root: Control

# Title widgets
var lbl_title_coins: Label
var lbl_title_best: Label
var lbl_rank_title: Label
var lbl_rank_reward: Label
var prog_rank: ProgressBar
var btn_title_missions: Button
var btn_title_sound: Button
var btn_title_voice: Button
var btn_title_reels: Button
var btn_title_debug: Button
var debug_mode_badge: Button
var btn_title_play: Button
var btn_title_garage: Button
var _mode_btns: Dictionary = {}
var _debug_tap_count := 0
var _debug_last_tap_msec := -1
var _debug_is_unlocked := false

# Play HUD widgets
var lbl_score: Label
var lbl_stars_run: Label
var lbl_tier: Label
var lbl_combo: Label
var tier_pill: PanelContainer
var combo_pill: PanelContainer
var hp_icons: Array[VectorIcon] = []
var btn_pause: Button
var btn_turbo: Button
var btn_brake: Button
var prog_turbo_btn: ProgressBar
var telemetry_pill: PanelContainer
var lbl_telemetry: Label
var buff_bar: PanelContainer
var lbl_buff: Label
var prog_buff: ProgressBar
var vice_pill: PanelContainer
var lbl_vice_timer: Label
var prog_vice_timer: ProgressBar
var event_banner: PanelContainer
var event_badge: PanelContainer
var lbl_event_badge: Label
var lbl_event_text: Label
var biome_toast: PanelContainer
var lbl_biome_toast: Label
var hint_banner: PanelContainer
var lbl_hint: Label
var _hint_t := 0.0
var _event_t := 0.0
var _turbo_is_ready := false

# Question widgets
var q_timer_bar: ProgressBar
var q_ticket_label: Label
var q_seconds_label: Label
var q_image_rect: TextureRect
var q_image_frame: PanelContainer
var q_text_label: Label
var q_answers_box: VBoxContainer
var q_answer_chips: Array[PanelContainer] = []
var q_answer_labels: Array[Label] = []
var q_feedback_banner: PanelContainer
var q_feedback_label: Label
var _current_q_data: Dictionary = {}
var _q_hide_timer := 0.0
var _q_shown_result := false
var _q_answer_time := 8.0

# 3D Showroom Garage widgets
var lbl_garage_coins: Label
var lbl_garage_car_title: Label
var lbl_garage_hint: PanelContainer
var btn_tab_cars: Button
var btn_tab_skins: Button
var btn_tab_tuning: Button
var garage_body: VBoxContainer
var _garage_tab := "cars"
var _preview_tier := 0
var _preview_skin := "pdd_blue"
var _garage_dragging := false
var _garage_last_x := 0.0

# Missions widgets
var missions_list: VBoxContainer
var btn_missions_refresh: Button

# Game Over widgets
var lbl_go_header: Label
var lbl_go_score: Label
var lbl_go_stars: Label
var lbl_go_badge: Label
var lbl_go_breakdown: Label
var lbl_go_rank: Label
var prog_go_rank: ProgressBar
var lbl_go_dist: Label
var lbl_go_correct: Label
var lbl_go_combo: Label
var lbl_go_car: Label
var btn_go_mistakes: Button
var btn_go_garage: Button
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
var _biome_toast_t := 0.0
var _active_popups: Array[Dictionary] = []
var _is_reels := false
var _last_mistakes: Array[Dictionary] = []
var _question_bank_ref: QuestionBank
var _safe_top := 0.0
var _safe_bottom := 0.0
var _title_top_m: MarginContainer
var _title_header_c: CenterContainer
var _title_bot_m: MarginContainer
var _play_top_m: MarginContainer
var _garage_top_m: MarginContainer
var _garage_drag_area: Control
var _garage_hint_c: CenterContainer
var _garage_sheet: PanelContainer
var _garage_sheet_m: MarginContainer
var _missions_sheet: PanelContainer
var _missions_m: MarginContainer
var _gameover_m: MarginContainer
var _mistakes_m: MarginContainer
var btn_title_close: Button


func _ready() -> void:
	layer = 10
	_f_reg = load(GameConfig.FONT_REGULAR)
	_f_med = load(GameConfig.FONT_MEDIUM)
	_f_semi = load(GameConfig.FONT_SEMIBOLD)
	_f_bold = load(GameConfig.FONT_BOLD)
	_f_extra = load(GameConfig.FONT_EXTRABOLD)
	if ResourceLoader.exists("res://icons/hud_star.svg"):
		_tex_star = load("res://icons/hud_star.svg")
	if ResourceLoader.exists("res://icons/hud_location.svg"):
		_tex_loc = load("res://icons/hud_location.svg")

	_is_reels = SaveData.reels_mode
	_preview_tier = SaveData.selected_car_tier
	_preview_skin = SaveData.selected_skin

	_build_fx_layer()
	_build_title_overlay()
	_build_play_hud()
	_build_question_panel()
	_build_garage_overlay()
	_build_missions_overlay()
	_build_pause_overlay()
	_build_gameover_overlay()
	_build_mistakes_overlay()
	_build_debug_panel()

	popups_root = Control.new()
	popups_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	popups_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(popups_root)

	show_title()


func apply_insets(top_px: float, bottom_px: float) -> void:
	_safe_top = maxf(0.0, top_px)
	_safe_bottom = maxf(0.0, bottom_px)
	var ti := roundi(_safe_top)
	var bi := roundi(_safe_bottom)
	if _title_top_m != null:
		_title_top_m.add_theme_constant_override("margin_top", 14 + ti)
	_update_title_header_offset()
	if debug_panel != null:
		debug_panel.apply_insets(_safe_top, _safe_bottom)
	if _title_bot_m != null:
		_title_bot_m.add_theme_constant_override("margin_bottom", 22 + bi)
	if _play_top_m != null:
		_play_top_m.add_theme_constant_override("margin_top", 12 + ti)
	if vice_pill != null:
		vice_pill.offset_top = 86 + ti
		vice_pill.offset_bottom = 118 + ti
	if event_banner != null:
		event_banner.offset_top = 86 + ti
		event_banner.offset_bottom = 128 + ti
	if biome_toast != null:
		biome_toast.offset_top = 136 + ti
		biome_toast.offset_bottom = 166 + ti
	if question_panel != null:
		question_panel.offset_top = 60 + ti
		question_panel.offset_bottom = 286 + ti
	if btn_brake != null:
		btn_brake.offset_top = -66 - bi
		btn_brake.offset_bottom = -20 - bi
	if btn_turbo != null:
		btn_turbo.offset_top = -66 - bi
		btn_turbo.offset_bottom = -20 - bi
	if buff_bar != null:
		buff_bar.offset_top = -122 - bi
		buff_bar.offset_bottom = -78 - bi
	if hint_banner != null:
		var stack_above := buff_bar != null and buff_bar.visible
		hint_banner.offset_top = (-168 if stack_above else -114) - bi
		hint_banner.offset_bottom = (-132 if stack_above else -78) - bi
	if _garage_top_m != null:
		_garage_top_m.add_theme_constant_override("margin_top", 16 + ti)
	if _garage_drag_area != null:
		_garage_drag_area.offset_bottom = -396 - bi
	if _garage_hint_c != null:
		_garage_hint_c.offset_top = -432 - bi
		_garage_hint_c.offset_bottom = -402 - bi
	if _garage_sheet != null:
		_garage_sheet.offset_top = -396 - bi
	if _garage_sheet_m != null:
		_garage_sheet_m.add_theme_constant_override("margin_bottom", 18 + bi)
	if _missions_sheet != null:
		_missions_sheet.offset_top = -380 - bi
	if _missions_m != null:
		_missions_m.add_theme_constant_override("margin_bottom", 22 + bi)
	if _gameover_m != null:
		_gameover_m.add_theme_constant_override("margin_top", 44 + ti)
		_gameover_m.add_theme_constant_override("margin_bottom", 26 + bi)
	if _mistakes_m != null:
		_mistakes_m.add_theme_constant_override("margin_top", 24 + ti)
		_mistakes_m.add_theme_constant_override("margin_bottom", 18 + bi)


func set_question_bank(qb: QuestionBank) -> void:
	_question_bank_ref = qb


# --- PDD Rossia UI primitives ---
func _box(color: Color, radius: int = 12, border_col: Color = Color.TRANSPARENT, border_w: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	if border_w > 0:
		s.set_border_width_all(border_w)
		s.border_color = border_col
	s.anti_aliasing = true
	return s


func _elevate(s: StyleBoxFlat, hairline: bool = true) -> StyleBoxFlat:
	s.shadow_color = Color(0.05, 0.08, 0.14, 0.14)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 2)
	if hairline:
		s.set_border_width_all(1)
		s.border_color = GameConfig.CHROME_BORDER
	return s


func _elevate_sheet(s: StyleBoxFlat) -> StyleBoxFlat:
	s.shadow_color = Color(0.05, 0.08, 0.14, 0.18)
	s.shadow_size = 16
	s.shadow_offset = Vector2(0, -3)
	s.border_width_left = 1
	s.border_width_top = 1
	s.border_width_right = 1
	s.border_width_bottom = 0
	s.border_color = GameConfig.CHROME_BORDER
	return s


func _make_label(text: String, font: Font, size: int, color: Color = GameConfig.TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _make_button(text: String, bg: Color, text_col: Color, font_size: int = 15, radius: int = 12, min_h: int = 46, elevated: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_h)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _f_bold if font_size >= 14 else _f_semi)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", text_col)
	b.add_theme_color_override("font_hover_color", text_col)
	b.add_theme_color_override("font_pressed_color", text_col)
	var norm := _box(bg, radius)
	var hov := _box(bg.darkened(0.05), radius)
	var prs := _box(bg.darkened(0.10), radius)
	if elevated:
		_elevate(norm, true)
		_elevate(hov, true)
		_elevate(prs, true)
	b.add_theme_stylebox_override("normal", norm)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", prs)
	return b


func _icon_tex(tex: Texture2D, fallback_kind: VectorIcon.Kind, size: float, color: Color) -> Control:
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(size, size)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.modulate = color
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	return VectorIcon.new(fallback_kind, color, Vector2(size, size))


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


func _update_title_header_offset() -> void:
	if _title_header_c != null:
		var dbg_extra := 34 if (btn_title_debug != null and btn_title_debug.visible) else 0
		_title_header_c.offset_top = 114 + roundi(_safe_top) + dbg_extra


func set_debug_mode_active(active: bool) -> void:
	_debug_is_unlocked = active
	if btn_title_debug != null:
		btn_title_debug.visible = active
	if debug_mode_badge != null:
		debug_mode_badge.visible = active
	_update_title_header_offset()


func is_debug_mode_active() -> bool:
	return _debug_is_unlocked


func open_debug_panel() -> void:
	set_debug_mode_active(true)
	if debug_panel != null:
		debug_panel.visible = true
		debug_panel._refresh()


func _handle_stars_tap() -> void:
	var now := Time.get_ticks_msec()
	if _debug_last_tap_msec < 0 or now - _debug_last_tap_msec > DEBUG_TAP_GAP_MSEC:
		_debug_tap_count = 1
	else:
		_debug_tap_count += 1
	_debug_last_tap_msec = now

	if _debug_tap_count >= DEBUG_TAP_COUNT:
		_debug_tap_count = 0
		_debug_is_unlocked = true
		SoundFX.play_event("correct", 1.15)
		open_debug_panel()
		debug_unlocked.emit()
	elif _debug_tap_count >= 5:
		var left := DEBUG_TAP_COUNT - _debug_tap_count
		spawn_popup("Отладка: ещё %d" % left, GameConfig.ACCENT, 14)


# --- Authentic PDD Rossia Title Lobby (Clear Stars vs Score + Rank + Missions + Modes) ---
func _build_title_overlay() -> void:
	title_root = Control.new()
	title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_root)

	var top_m := MarginContainer.new()
	_title_top_m = top_m
	top_m.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_m.add_theme_constant_override("margin_left", 14)
	top_m.add_theme_constant_override("margin_right", 14)
	top_m.add_theme_constant_override("margin_top", 14)
	title_root.add_child(top_m)

	var top_stack := VBoxContainer.new()
	top_stack.add_theme_constant_override("separation", 8)
	top_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_m.add_child(top_stack)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	top_stack.add_child(top_row)

	btn_title_close = _make_button("✕", GameConfig.CARD, GameConfig.TEXT, 14, 90, 36, true)
	btn_title_close.custom_minimum_size = Vector2(36, 36)
	btn_title_close.tooltip_text = "Закрыть"
	btn_title_close.pressed.connect(func(): exit_to_app_requested.emit())
	top_row.add_child(btn_title_close)

	# Gold STARS Pill (Currency for Garage! Tap 7× for Debug Mode)
	var stars_pill := PanelContainer.new()
	stars_pill.name = "StarsDebugTrigger"
	stars_pill.custom_minimum_size = Vector2(0, 36)
	stars_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	stars_pill.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.GOLD, 90), false))
	var sp_m := MarginContainer.new()
	sp_m.add_theme_constant_override("margin_left", 10)
	sp_m.add_theme_constant_override("margin_right", 12)
	sp_m.add_theme_constant_override("margin_top", 6)
	sp_m.add_theme_constant_override("margin_bottom", 6)
	stars_pill.add_child(sp_m)
	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 5)
	s_row.alignment = BoxContainer.ALIGNMENT_CENTER
	s_row.add_child(_icon_tex(_tex_star, VectorIcon.Kind.STAR, 15, Color.WHITE))
	lbl_title_coins = _make_label("0", _f_bold, 13, Color.WHITE)
	s_row.add_child(lbl_title_coins)
	sp_m.add_child(s_row)
	stars_pill.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			_handle_stars_tap()
	)
	top_row.add_child(stars_pill)

	# White Best SCORE Pill (Trophy = Rating/Ranks!)
	var best_pill := PanelContainer.new()
	best_pill.custom_minimum_size = Vector2(0, 36)
	best_pill.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.CARD, 90), true))
	var bp_m := MarginContainer.new()
	bp_m.add_theme_constant_override("margin_left", 10)
	bp_m.add_theme_constant_override("margin_right", 12)
	bp_m.add_theme_constant_override("margin_top", 6)
	bp_m.add_theme_constant_override("margin_bottom", 6)
	best_pill.add_child(bp_m)
	var b_row := HBoxContainer.new()
	b_row.add_theme_constant_override("separation", 5)
	b_row.alignment = BoxContainer.ALIGNMENT_CENTER
	b_row.add_child(VectorIcon.new(VectorIcon.Kind.TROPHY, GameConfig.ACCENT, Vector2(15, 15)))
	lbl_title_best = _make_label("0", _f_bold, 13, GameConfig.TEXT)
	b_row.add_child(lbl_title_best)
	bp_m.add_child(b_row)
	top_row.add_child(best_pill)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	btn_title_reels = _make_button("Reels", GameConfig.CARD, GameConfig.TEXT, 11, 90, 34, true)
	btn_title_reels.custom_minimum_size = Vector2(48, 34)
	btn_title_reels.pressed.connect(func():
		_is_reels = not _is_reels
		SaveData.reels_mode = _is_reels
		SaveData.save_data()
		_refresh_title_toggles()
		reels_toggled.emit(_is_reels)
	)
	top_row.add_child(btn_title_reels)

	btn_title_voice = _make_button("Голос", GameConfig.CARD, GameConfig.TEXT, 11, 90, 34, true)
	btn_title_voice.custom_minimum_size = Vector2(50, 34)
	btn_title_voice.pressed.connect(func():
		var next := not SaveData.voice_enabled
		SoundFX.set_voice_enabled(next)
		_refresh_title_toggles()
		voice_toggled.emit(next)
	)
	top_row.add_child(btn_title_voice)

	btn_title_sound = _make_button("Звук", GameConfig.CARD, GameConfig.TEXT, 11, 90, 34, true)
	btn_title_sound.custom_minimum_size = Vector2(46, 34)
	btn_title_sound.pressed.connect(func():
		var next := not SoundFX.is_sound_active()
		SoundFX.set_sound_enabled(next)
		_refresh_title_toggles()
		sound_toggled.emit(next)
	)
	top_row.add_child(btn_title_sound)

	# Row 2: Compact Driver Rank progress pill + Missions button
	var rank_row := HBoxContainer.new()
	rank_row.add_theme_constant_override("separation", 8)
	top_stack.add_child(rank_row)

	var rank_card := PanelContainer.new()
	rank_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rank_card.add_theme_stylebox_override("panel", _elevate(_box(Color(1, 1, 1, 0.94), 14), true))
	var rm := MarginContainer.new()
	rm.add_theme_constant_override("margin_left", 10)
	rm.add_theme_constant_override("margin_right", 10)
	rm.add_theme_constant_override("margin_top", 6)
	rm.add_theme_constant_override("margin_bottom", 6)
	rank_card.add_child(rm)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	rm.add_child(rv)
	var r_hdr := HBoxContainer.new()
	lbl_rank_title = _make_label("Новичок · 1/8", _f_bold, 11, GameConfig.TEXT)
	lbl_rank_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_rank_reward = _make_label("+60 ★", _f_bold, 11, GameConfig.GOLD)
	r_hdr.add_child(lbl_rank_title)
	r_hdr.add_child(lbl_rank_reward)
	rv.add_child(r_hdr)
	prog_rank = ProgressBar.new()
	prog_rank.show_percentage = false
	prog_rank.custom_minimum_size = Vector2(0, 5)
	prog_rank.max_value = 1.0
	prog_rank.value = 0.0
	prog_rank.add_theme_stylebox_override("background", _box(GameConfig.GRAY, 3))
	prog_rank.add_theme_stylebox_override("fill", _box(GameConfig.ACCENT, 3))
	rv.add_child(prog_rank)
	rank_row.add_child(rank_card)

	btn_title_missions = _make_button("Задания", GameConfig.CARD, GameConfig.TEXT, 12, 14, 42, true)
	btn_title_missions.custom_minimum_size = Vector2(96, 42)
	btn_title_missions.pressed.connect(open_missions)
	rank_row.add_child(btn_title_missions)

	var debug_sub_row := HBoxContainer.new()
	debug_sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_title_debug = _make_button("⚙ DEBUG", GameConfig.PURPLE, Color.WHITE, 11, 90, 28, true)
	btn_title_debug.custom_minimum_size = Vector2(86, 28)
	btn_title_debug.visible = false
	btn_title_debug.pressed.connect(open_debug_panel)
	debug_sub_row.add_child(btn_title_debug)
	top_stack.add_child(debug_sub_row)

	# Clean Brand Header Card (compact so the 3D car stays hero!)
	var header_center := CenterContainer.new()
	_title_header_c = header_center
	header_center.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header_center.offset_top = 114
	header_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_root.add_child(header_center)

	var header_card := PanelContainer.new()
	header_card.add_theme_stylebox_override("panel", _elevate(_box(Color(1.0, 1.0, 1.0, 0.92), 18), true))
	var hm := MarginContainer.new()
	hm.add_theme_constant_override("margin_left", 20)
	hm.add_theme_constant_override("margin_right", 20)
	hm.add_theme_constant_override("margin_top", 10)
	hm.add_theme_constant_override("margin_bottom", 10)
	header_card.add_child(hm)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 3)
	hm.add_child(hv)

	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 8)
	title_row.add_child(_make_label("ПДД Россия", _f_extra, 22, GameConfig.TEXT))
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", _box(GameConfig.ACCENT_LIGHT, 8))
	var tm := MarginContainer.new()
	tm.add_theme_constant_override("margin_left", 8)
	tm.add_theme_constant_override("margin_right", 8)
	tm.add_theme_constant_override("margin_top", 2)
	tm.add_theme_constant_override("margin_bottom", 2)
	tag.add_child(tm)
	tm.add_child(_make_label("Драйв", _f_bold, 11, GameConfig.ACCENT))
	title_row.add_child(tag)
	hv.add_child(title_row)
	hv.add_child(_make_label("Трофеи — в звания • Звёзды ★ — в гараж", _f_med, 11, GameConfig.SECONDARY, HORIZONTAL_ALIGNMENT_CENTER))
	header_center.add_child(header_card)

	# Bottom Actions + Mode Switcher
	var bot_m := MarginContainer.new()
	_title_bot_m = bot_m
	bot_m.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_m.offset_top = -200
	bot_m.add_theme_constant_override("margin_left", 18)
	bot_m.add_theme_constant_override("margin_right", 18)
	bot_m.add_theme_constant_override("margin_bottom", 22)
	title_root.add_child(bot_m)

	var bot_v := VBoxContainer.new()
	bot_v.add_theme_constant_override("separation", 9)
	bot_m.add_child(bot_v)

	# 3-segment mode selector
	var modes_box := PanelContainer.new()
	modes_box.add_theme_stylebox_override("panel", _elevate(_box(Color(1, 1, 1, 0.94), 12), true))
	var mm := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		mm.add_theme_constant_override("margin_" + side, 4)
	modes_box.add_child(mm)
	var m_row := HBoxContainer.new()
	m_row.add_theme_constant_override("separation", 4)
	mm.add_child(m_row)
	for m_info: Dictionary in GameConfig.GAME_MODES:
		var mid := String(m_info.id)
		var mb := _make_button(String(m_info.title), GameConfig.CARD, GameConfig.TEXT, 11, 9, 34)
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.pressed.connect(func():
			if mid == "vice" and not SaveData.vice_city_unlocked:
				SoundFX.play_event("wrong")
				spawn_popup("Vice City: соберите серию ×6 ответов ПДД", Color("#D81B60"), 12)
				return
			SaveData.set_selected_mode(mid)
			_refresh_title_toggles()
			mode_selected.emit(mid)
		)
		m_row.add_child(mb)
		_mode_btns[mid] = mb
	bot_v.add_child(modes_box)

	btn_title_play = _make_button("Новый заезд", GameConfig.ACCENT, Color.WHITE, 16, 12, 50)
	btn_title_play.pressed.connect(func():
		if SaveData.selected_mode == "vice" and SaveData.vice_city_unlocked:
			vice_mode_requested.emit()
		else:
			start_requested.emit()
	)
	bot_v.add_child(btn_title_play)

	btn_title_garage = _make_button("Гараж", GameConfig.CARD, GameConfig.TEXT, 15, 12, 44, true)
	btn_title_garage.pressed.connect(open_garage)
	bot_v.add_child(btn_title_garage)


func _style_toggle_pill(b: Button, active: bool) -> void:
	if b == null:
		return
	var norm := _box(GameConfig.ACCENT if active else GameConfig.CARD, 90)
	if not active:
		_elevate(norm, true)
	b.add_theme_stylebox_override("normal", norm)
	b.add_theme_color_override("font_color", Color.WHITE if active else GameConfig.TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE if active else GameConfig.TEXT)
	b.add_theme_color_override("font_pressed_color", Color.WHITE if active else GameConfig.TEXT)


func _refresh_title_toggles() -> void:
	if lbl_title_coins != null:
		lbl_title_coins.text = "%d" % SaveData.total_coins
	if lbl_title_best != null:
		lbl_title_best.text = "%d" % SaveData.best_score
	_style_toggle_pill(btn_title_sound, SoundFX.is_sound_active())
	_style_toggle_pill(btn_title_voice, SaveData.voice_enabled)
	_style_toggle_pill(btn_title_reels, _is_reels)
	if btn_title_debug != null:
		btn_title_debug.visible = _debug_is_unlocked
	_update_title_header_offset()

	# Rank progress
	var r_idx := GameConfig.get_rank_index(SaveData.total_score)
	var cur_r := GameConfig.get_rank(SaveData.total_score)
	var next_r := GameConfig.get_next_rank(SaveData.total_score)
	if lbl_rank_title != null:
		lbl_rank_title.text = "%s · %d/%d" % [String(cur_r.title), r_idx + 1, GameConfig.DRIVER_RANKS.size()]
	if next_r.is_empty():
		if lbl_rank_reward != null:
			lbl_rank_reward.text = "Макс."
		if prog_rank != null:
			prog_rank.value = 1.0
	else:
		var span := maxf(1.0, float(int(next_r.min_score) - int(cur_r.min_score)))
		var pct := clampf(float(SaveData.total_score - int(cur_r.min_score)) / span, 0.0, 1.0)
		if prog_rank != null:
			prog_rank.value = pct
		if lbl_rank_reward != null:
			lbl_rank_reward.text = "+%d ★" % int(next_r.reward_stars)

	# Missions badge
	if btn_title_missions != null:
		var done_c := 0
		for m in SaveData.active_missions:
			if m is Dictionary and bool(m.get("completed", false)):
				done_c += 1
		btn_title_missions.text = "Задания %d/3" % done_c if done_c > 0 else "Задания"
		btn_title_missions.add_theme_color_override("font_color", GameConfig.GREEN if done_c > 0 else GameConfig.TEXT)

	# Mode buttons
	for m_info: Dictionary in GameConfig.GAME_MODES:
		var mid := String(m_info.id)
		var b: Button = _mode_btns.get(mid)
		if b == null:
			continue
		var active := SaveData.selected_mode == mid
		var locked := mid == "vice" and not SaveData.vice_city_unlocked
		b.text = ("%s 🔒" % String(m_info.title)) if locked else String(m_info.title)
		var bg := GameConfig.ACCENT if active else (Color("#FFF0F7") if (mid == "vice" and not locked) else GameConfig.FIELD)
		if active and mid == "vice":
			bg = Color("#D81B60")
		var fg := Color.WHITE if active else (GameConfig.SECONDARY if locked else (Color("#D81B60") if mid == "vice" else GameConfig.TEXT))
		b.add_theme_stylebox_override("normal", _box(bg, 9))
		b.add_theme_color_override("font_color", fg)
		b.add_theme_color_override("font_hover_color", fg)
		b.add_theme_color_override("font_pressed_color", fg)
		if active and btn_title_play != null:
			btn_title_play.text = String(m_info.button)
			var pbg := Color("#D81B60") if mid == "vice" else GameConfig.ACCENT
			btn_title_play.add_theme_stylebox_override("normal", _box(pbg, 12))

	if btn_title_garage != null:
		var can_buy := SaveData.can_afford_anything_in_garage()
		btn_title_garage.text = "Гараж · Есть новое ★" if can_buy else "Гараж"
		btn_title_garage.add_theme_color_override("font_color", GameConfig.ACCENT if can_buy else GameConfig.TEXT)


# --- In-Run HUD (Clear Score 🏆 vs Stars ★, Speed, Drive Level, Event Banner, Turbo & Brake Controls) ---
func _build_play_hud() -> void:
	play_hud = Control.new()
	play_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	play_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_hud.visible = false
	add_child(play_hud)

	var top_m := MarginContainer.new()
	_play_top_m = top_m
	top_m.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_m.add_theme_constant_override("margin_left", 12)
	top_m.add_theme_constant_override("margin_right", 12)
	top_m.add_theme_constant_override("margin_top", 12)
	top_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_hud.add_child(top_m)

	var top_v := VBoxContainer.new()
	top_v.add_theme_constant_override("separation", 6)
	top_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_m.add_child(top_v)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_v.add_child(row)

	btn_pause = _make_button("", GameConfig.CARD, GameConfig.TEXT, 14, 21, 42, true)
	btn_pause.custom_minimum_size = Vector2(42, 42)
	var pause_ic := VectorIcon.new(VectorIcon.Kind.PAUSE, GameConfig.TEXT, Vector2(20, 20))
	pause_ic.set_anchors_preset(Control.PRESET_CENTER)
	pause_ic.offset_left = -10; pause_ic.offset_right = 10
	pause_ic.offset_top = -10; pause_ic.offset_bottom = 10
	btn_pause.add_child(pause_ic)
	btn_pause.pressed.connect(func(): pause_requested.emit())
	row.add_child(btn_pause)

	debug_mode_badge = _make_button("⚙ DEBUG", GameConfig.PURPLE, Color.WHITE, 10, 90, 28, true)
	debug_mode_badge.custom_minimum_size = Vector2(76, 28)
	debug_mode_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	debug_mode_badge.visible = _debug_is_unlocked
	debug_mode_badge.pressed.connect(open_debug_panel)
	row.add_child(debug_mode_badge)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(sp)

	# White Score Pill (Trophy = Rating/Rank!)
	var score_pill := PanelContainer.new()
	score_pill.custom_minimum_size = Vector2(0, 36)
	score_pill.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.CARD, 90), true))
	var scm := MarginContainer.new()
	scm.add_theme_constant_override("margin_left", 9); scm.add_theme_constant_override("margin_right", 10)
	scm.add_theme_constant_override("margin_top", 5); scm.add_theme_constant_override("margin_bottom", 5)
	score_pill.add_child(scm)
	var sc_row := HBoxContainer.new()
	sc_row.add_theme_constant_override("separation", 4)
	sc_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sc_row.add_child(VectorIcon.new(VectorIcon.Kind.TROPHY, GameConfig.ACCENT, Vector2(14, 14)))
	lbl_score = _make_label("0", _f_bold, 12, GameConfig.TEXT)
	sc_row.add_child(lbl_score)
	scm.add_child(sc_row)
	row.add_child(score_pill)

	# Gold Run Stars Pill (Star = Currency earned this run for Garage!)
	var stars_pill := PanelContainer.new()
	stars_pill.custom_minimum_size = Vector2(0, 36)
	stars_pill.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.GOLD, 90), false))
	var stm := MarginContainer.new()
	stm.add_theme_constant_override("margin_left", 9); stm.add_theme_constant_override("margin_right", 10)
	stm.add_theme_constant_override("margin_top", 5); stm.add_theme_constant_override("margin_bottom", 5)
	stars_pill.add_child(stm)
	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 4)
	st_row.alignment = BoxContainer.ALIGNMENT_CENTER
	st_row.add_child(_icon_tex(_tex_star, VectorIcon.Kind.STAR, 14, Color.WHITE))
	lbl_stars_run = _make_label("0", _f_bold, 12, Color.WHITE)
	st_row.add_child(lbl_stars_run)
	stm.add_child(st_row)
	row.add_child(stars_pill)

	# Lives pill (supports up to 4 hearts for SUV perk!)
	var hp_pill := PanelContainer.new()
	hp_pill.custom_minimum_size = Vector2(0, 36)
	hp_pill.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.CARD, 90), true))
	var hm := MarginContainer.new()
	hm.add_theme_constant_override("margin_left", 7); hm.add_theme_constant_override("margin_right", 7)
	hm.add_theme_constant_override("margin_top", 5); hm.add_theme_constant_override("margin_bottom", 5)
	hp_pill.add_child(hm)
	var hearts_row := HBoxContainer.new()
	hearts_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hearts_row.add_theme_constant_override("separation", 2)
	for i in 4:
		var hl := VectorIcon.new(VectorIcon.Kind.HEART, GameConfig.RED, Vector2(14, 14))
		hl.visible = i < 3
		hearts_row.add_child(hl)
		hp_icons.append(hl)
	hm.add_child(hearts_row)
	row.add_child(hp_pill)

	# Row 2: Drive level + Speed + Distance (left) & Streak combo (right)
	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 6)
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_v.add_child(sub_row)

	tier_pill = PanelContainer.new()
	tier_pill.add_theme_stylebox_override("panel", _elevate(_box(Color(1, 1, 1, 0.92), 90), true))
	var tm := MarginContainer.new()
	tm.add_theme_constant_override("margin_left", 9); tm.add_theme_constant_override("margin_right", 9)
	tm.add_theme_constant_override("margin_top", 3); tm.add_theme_constant_override("margin_bottom", 3)
	tier_pill.add_child(tm)
	lbl_tier = _make_label("Драйв ×1.0 · 100 км/ч · 0 м", _f_semi, 10, GameConfig.TEXT)
	tm.add_child(lbl_tier)
	sub_row.add_child(tier_pill)

	combo_pill = PanelContainer.new()
	combo_pill.visible = false
	combo_pill.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.ACCENT_LIGHT, 90), true))
	var cpm := MarginContainer.new()
	cpm.add_theme_constant_override("margin_left", 8); cpm.add_theme_constant_override("margin_right", 8)
	cpm.add_theme_constant_override("margin_top", 3); cpm.add_theme_constant_override("margin_bottom", 3)
	combo_pill.add_child(cpm)
	lbl_combo = _make_label("Серия ×2", _f_bold, 10, GameConfig.ACCENT)
	cpm.add_child(lbl_combo)
	sub_row.add_child(combo_pill)

	var ssp := Control.new()
	ssp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ssp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_child(ssp)

	telemetry_pill = PanelContainer.new()
	telemetry_pill.visible = false
	telemetry_pill.add_theme_stylebox_override("panel", _box(Color(0.07, 0.08, 0.11, 0.80), 90))
	var tel_m := MarginContainer.new()
	tel_m.add_theme_constant_override("margin_left", 8); tel_m.add_theme_constant_override("margin_right", 8)
	tel_m.add_theme_constant_override("margin_top", 3); tel_m.add_theme_constant_override("margin_bottom", 3)
	telemetry_pill.add_child(tel_m)
	lbl_telemetry = _make_label("60 FPS", _f_semi, 10, Color.WHITE)
	tel_m.add_child(lbl_telemetry)
	sub_row.add_child(telemetry_pill)

	# Persistent dedicated Vice City timer bar (never overwritten by Shield/Magnet/Nitro!)
	vice_pill = PanelContainer.new()
	vice_pill.set_anchors_preset(Control.PRESET_TOP_WIDE)
	vice_pill.offset_left = 48
	vice_pill.offset_right = -48
	vice_pill.offset_top = 86
	vice_pill.offset_bottom = 118
	vice_pill.visible = false
	vice_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vice_pill.add_theme_stylebox_override("panel", _elevate(_box(Color("#FFF0F7"), 14, Color("#FF4FA3"), 1), false))
	var vpm := MarginContainer.new()
	vpm.add_theme_constant_override("margin_left", 12); vpm.add_theme_constant_override("margin_right", 12)
	vpm.add_theme_constant_override("margin_top", 4); vpm.add_theme_constant_override("margin_bottom", 4)
	vice_pill.add_child(vpm)
	var vpv := VBoxContainer.new()
	vpv.add_theme_constant_override("separation", 3)
	vpm.add_child(vpv)
	lbl_vice_timer = _make_label("VICE CITY • ×2 ★ • 30 с", _f_bold, 10, Color("#D81B60"), HORIZONTAL_ALIGNMENT_CENTER)
	vpv.add_child(lbl_vice_timer)
	prog_vice_timer = ProgressBar.new()
	prog_vice_timer.show_percentage = false
	prog_vice_timer.custom_minimum_size = Vector2(0, 4)
	prog_vice_timer.max_value = 1.0
	prog_vice_timer.value = 1.0
	prog_vice_timer.add_theme_stylebox_override("background", _box(Color("#FFD6EA"), 2))
	prog_vice_timer.add_theme_stylebox_override("fill", _box(Color("#FF4FA3"), 2))
	vpv.add_child(prog_vice_timer)
	play_hud.add_child(vice_pill)

	# Context Road Event Banner (speed camera, emergency vehicle, bus lane, traffic light)
	event_banner = PanelContainer.new()
	event_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	event_banner.offset_left = 18
	event_banner.offset_right = -18
	event_banner.offset_top = 86
	event_banner.offset_bottom = 128
	event_banner.visible = false
	event_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	event_banner.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.CARD, 14), true))
	var ebm := MarginContainer.new()
	ebm.add_theme_constant_override("margin_left", 10); ebm.add_theme_constant_override("margin_right", 12)
	ebm.add_theme_constant_override("margin_top", 5); ebm.add_theme_constant_override("margin_bottom", 5)
	event_banner.add_child(ebm)
	var ebh := HBoxContainer.new()
	ebh.add_theme_constant_override("separation", 9)
	ebm.add_child(ebh)
	event_badge = PanelContainer.new()
	event_badge.custom_minimum_size = Vector2(36, 30)
	event_badge.add_theme_stylebox_override("panel", _box(GameConfig.RED, 15))
	lbl_event_badge = _make_label("70", _f_extra, 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	lbl_event_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	event_badge.add_child(lbl_event_badge)
	ebh.add_child(event_badge)
	lbl_event_text = _make_label("Камера · сбросьте скорость", _f_bold, 12, GameConfig.TEXT)
	lbl_event_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ebh.add_child(lbl_event_text)
	play_hud.add_child(event_banner)

	# Bottom left: Brake button (mirrors swipe down / S)
	btn_brake = _make_button("Тормоз ↓", Color(1, 1, 1, 0.92), GameConfig.TEXT, 12, 16, 46, true)
	btn_brake.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	btn_brake.offset_left = 14
	btn_brake.offset_right = 114
	btn_brake.offset_top = -66
	btn_brake.offset_bottom = -20
	btn_brake.pressed.connect(func(): brake_button_pressed.emit())
	play_hud.add_child(btn_brake)

	# Bottom right: Manual Turbo button (mirrors swipe up / Space)
	btn_turbo = _make_button("Турбо 0%", Color(1, 1, 1, 0.92), GameConfig.SECONDARY, 12, 16, 46, true)
	btn_turbo.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_turbo.offset_left = -128
	btn_turbo.offset_right = -14
	btn_turbo.offset_top = -66
	btn_turbo.offset_bottom = -20
	btn_turbo.pressed.connect(func(): turbo_button_pressed.emit())
	prog_turbo_btn = ProgressBar.new()
	prog_turbo_btn.show_percentage = false
	prog_turbo_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prog_turbo_btn.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	prog_turbo_btn.offset_left = 8; prog_turbo_btn.offset_right = -8
	prog_turbo_btn.offset_top = -7; prog_turbo_btn.offset_bottom = -3
	prog_turbo_btn.max_value = 1.0
	prog_turbo_btn.value = 0.0
	prog_turbo_btn.add_theme_stylebox_override("background", _box(GameConfig.GRAY, 2))
	prog_turbo_btn.add_theme_stylebox_override("fill", _box(GameConfig.ACCENT, 2))
	btn_turbo.add_child(prog_turbo_btn)
	play_hud.add_child(btn_turbo)

	# Compact center-bottom active buff/debuff pill (sits cleanly above brake/turbo buttons)
	buff_bar = PanelContainer.new()
	buff_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	buff_bar.offset_left = 48
	buff_bar.offset_right = -48
	buff_bar.offset_top = -122
	buff_bar.offset_bottom = -78
	buff_bar.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.CARD, 14), true))
	buff_bar.visible = false
	buff_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bb_m := MarginContainer.new()
	bb_m.add_theme_constant_override("margin_left", 12); bb_m.add_theme_constant_override("margin_right", 12)
	bb_m.add_theme_constant_override("margin_top", 6); bb_m.add_theme_constant_override("margin_bottom", 6)
	buff_bar.add_child(bb_m)
	var bb_v := VBoxContainer.new()
	bb_v.add_theme_constant_override("separation", 4)
	bb_m.add_child(bb_v)
	lbl_buff = _make_label("", _f_semi, 11, GameConfig.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	bb_v.add_child(lbl_buff)
	prog_buff = ProgressBar.new()
	prog_buff.show_percentage = false
	prog_buff.custom_minimum_size = Vector2(0, 4)
	prog_buff.max_value = 1.0
	prog_buff.value = 1.0
	prog_buff.add_theme_stylebox_override("background", _box(GameConfig.GRAY, 2))
	prog_buff.add_theme_stylebox_override("fill", _box(GameConfig.ACCENT, 2))
	bb_v.add_child(prog_buff)
	play_hud.add_child(buff_bar)

	# Calm season/zone toast
	biome_toast = PanelContainer.new()
	biome_toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	biome_toast.offset_left = 72
	biome_toast.offset_right = -72
	biome_toast.offset_top = 136
	biome_toast.offset_bottom = 166
	biome_toast.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.CARD, 90), true))
	biome_toast.visible = false
	biome_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_biome_toast = _make_label("", _f_semi, 11, GameConfig.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	lbl_biome_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	biome_toast.add_child(lbl_biome_toast)
	play_hud.add_child(biome_toast)

	# One-time gentle onboarding hint banner (clean light PDD Rossia style, sits cleanly below car!)
	hint_banner = PanelContainer.new()
	hint_banner.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint_banner.offset_left = 18
	hint_banner.offset_right = -18
	hint_banner.offset_top = -114
	hint_banner.offset_bottom = -78
	hint_banner.visible = false
	hint_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_banner.add_theme_stylebox_override("panel", _elevate(_box(Color(1, 1, 1, 0.94), 12, GameConfig.ACCENT, 1), true))
	lbl_hint = _make_label("", _f_semi, 11, GameConfig.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	lbl_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_banner.add_child(lbl_hint)
	play_hud.add_child(hint_banner)


# --- Authentic White PDD Rossia Question Card ---
func _build_question_panel() -> void:
	question_panel = PanelContainer.new()
	question_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	question_panel.offset_left = 12
	question_panel.offset_right = -12
	question_panel.offset_top = 60
	question_panel.offset_bottom = 286
	question_panel.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.CARD, 16), true))
	question_panel.visible = false
	question_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(question_panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12); m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 10); m.add_theme_constant_override("margin_bottom", 10)
	question_panel.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	m.add_child(v)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	var chip_p := PanelContainer.new()
	chip_p.add_theme_stylebox_override("panel", _box(GameConfig.FIELD, 8))
	var cm := MarginContainer.new()
	cm.add_theme_constant_override("margin_left", 8); cm.add_theme_constant_override("margin_right", 8)
	cm.add_theme_constant_override("margin_top", 3); cm.add_theme_constant_override("margin_bottom", 3)
	chip_p.add_child(cm)
	q_ticket_label = _make_label("Билет 1", _f_semi, 11, GameConfig.ACCENT)
	cm.add_child(q_ticket_label)
	top_h.add_child(chip_p)

	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(tsp)

	q_seconds_label = _make_label("8 с", _f_semi, 11, GameConfig.SECONDARY)
	top_h.add_child(q_seconds_label)
	v.add_child(top_h)

	q_timer_bar = ProgressBar.new()
	q_timer_bar.show_percentage = false
	q_timer_bar.custom_minimum_size = Vector2(0, 5)
	q_timer_bar.max_value = 1.0
	q_timer_bar.value = 1.0
	q_timer_bar.add_theme_stylebox_override("background", _box(GameConfig.GRAY, 3))
	q_timer_bar.add_theme_stylebox_override("fill", _box(GameConfig.ACCENT, 3))
	v.add_child(q_timer_bar)

	var body_h := HBoxContainer.new()
	body_h.add_theme_constant_override("separation", 10)
	v.add_child(body_h)

	q_image_frame = PanelContainer.new()
	q_image_frame.custom_minimum_size = Vector2(114, 70)
	q_image_frame.add_theme_stylebox_override("panel", _box(GameConfig.FIELD, 10))
	q_image_frame.clip_contents = true
	q_image_rect = TextureRect.new()
	q_image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	q_image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	q_image_rect.custom_minimum_size = Vector2(114, 70)
	q_image_frame.add_child(q_image_rect)
	body_h.add_child(q_image_frame)

	q_text_label = _make_label("", _f_semi, 12, GameConfig.TEXT)
	q_text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body_h.add_child(q_text_label)

	q_answers_box = VBoxContainer.new()
	q_answers_box.add_theme_constant_override("separation", 5)
	v.add_child(q_answers_box)

	for i in 4:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", _box(GameConfig.FIELD, 10))
		var ch_m := MarginContainer.new()
		ch_m.add_theme_constant_override("margin_left", 8); ch_m.add_theme_constant_override("margin_right", 8)
		ch_m.add_theme_constant_override("margin_top", 5); ch_m.add_theme_constant_override("margin_bottom", 5)
		chip.add_child(ch_m)
		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 8)
		ch_m.add_child(ch)

		var num_badge := PanelContainer.new()
		num_badge.custom_minimum_size = Vector2(20, 20)
		num_badge.add_theme_stylebox_override("panel", _box(GameConfig.gate_color(i), 6))
		num_badge.add_child(_make_label(str(i + 1), _f_bold, 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
		ch.add_child(num_badge)

		var albl := _make_label("", _f_med, 11, GameConfig.TEXT)
		albl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		albl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ch.add_child(albl)

		q_answers_box.add_child(chip)
		q_answer_chips.append(chip)
		q_answer_labels.append(albl)

	q_feedback_banner = PanelContainer.new()
	q_feedback_banner.visible = false
	q_feedback_banner.add_theme_stylebox_override("panel", _box(GameConfig.GREEN_LIGHT, 10))
	var fm := MarginContainer.new()
	fm.add_theme_constant_override("margin_left", 10); fm.add_theme_constant_override("margin_right", 10)
	fm.add_theme_constant_override("margin_top", 5); fm.add_theme_constant_override("margin_bottom", 5)
	q_feedback_banner.add_child(fm)
	q_feedback_label = _make_label("", _f_bold, 11, GameConfig.GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	q_feedback_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fm.add_child(q_feedback_label)
	v.add_child(q_feedback_banner)


# --- 3D Showroom Garage Overlay (NO dark veil! Upper half rotates the 3D car!) ---
func _build_garage_overlay() -> void:
	garage_overlay = Control.new()
	garage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	garage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	garage_overlay.visible = false
	add_child(garage_overlay)

	# Transparent interactive drag zone covering the 3D showroom viewport above the card
	var drag_area := Control.new()
	_garage_drag_area = drag_area
	drag_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	drag_area.offset_bottom = -396
	drag_area.mouse_filter = Control.MOUSE_FILTER_STOP
	drag_area.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_garage_dragging = e.pressed
			_garage_last_x = e.position.x
		elif e is InputEventMouseMotion and _garage_dragging:
			var dx: float = e.position.x - _garage_last_x
			_garage_last_x = e.position.x
			if absf(dx) > 0.5:
				garage_dragged.emit(dx)
				if lbl_garage_hint != null:
					lbl_garage_hint.visible = false
		elif e is InputEventScreenTouch:
			_garage_dragging = e.pressed
			_garage_last_x = e.position.x
		elif e is InputEventScreenDrag:
			var dx2: float = e.position.x - _garage_last_x
			_garage_last_x = e.position.x
			if absf(dx2) > 0.5:
				garage_dragged.emit(dx2)
				if lbl_garage_hint != null:
					lbl_garage_hint.visible = false
	)
	garage_overlay.add_child(drag_area)

	# Clean floating top bar over the bright showroom studio
	var top_m := MarginContainer.new()
	_garage_top_m = top_m
	top_m.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_m.add_theme_constant_override("margin_left", 14)
	top_m.add_theme_constant_override("margin_right", 14)
	top_m.add_theme_constant_override("margin_top", 16)
	garage_overlay.add_child(top_m)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	top_m.add_child(top_h)

	var btn_back := _make_button("← Назад", GameConfig.CARD, GameConfig.TEXT, 12, 90, 36, true)
	btn_back.custom_minimum_size = Vector2(88, 36)
	btn_back.pressed.connect(close_garage)
	top_h.add_child(btn_back)

	var sp1 := Control.new(); sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(sp1)

	var title_pill := PanelContainer.new()
	title_pill.add_theme_stylebox_override("panel", _elevate(_box(Color(1, 1, 1, 0.94), 90), true))
	var tpm := MarginContainer.new()
	tpm.add_theme_constant_override("margin_left", 12); tpm.add_theme_constant_override("margin_right", 12)
	tpm.add_theme_constant_override("margin_top", 6); tpm.add_theme_constant_override("margin_bottom", 6)
	title_pill.add_child(tpm)
	lbl_garage_car_title = _make_label("Мини · 1/8", _f_bold, 13, GameConfig.TEXT)
	tpm.add_child(lbl_garage_car_title)
	top_h.add_child(title_pill)

	var sp2 := Control.new(); sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(sp2)

	var coin_pill := PanelContainer.new()
	coin_pill.custom_minimum_size = Vector2(0, 36)
	coin_pill.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.GOLD, 90), false))
	var cm := MarginContainer.new()
	cm.add_theme_constant_override("margin_left", 10); cm.add_theme_constant_override("margin_right", 12)
	cm.add_theme_constant_override("margin_top", 6); cm.add_theme_constant_override("margin_bottom", 6)
	coin_pill.add_child(cm)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 4)
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crow.add_child(_icon_tex(_tex_star, VectorIcon.Kind.STAR, 14, Color.WHITE))
	lbl_garage_coins = _make_label("0", _f_bold, 13, Color.WHITE)
	crow.add_child(lbl_garage_coins)
	cm.add_child(crow)
	top_h.add_child(coin_pill)

	# Subtle rotate hint right above the bottom card
	var hint_c := CenterContainer.new()
	_garage_hint_c = hint_c
	hint_c.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint_c.offset_top = -432
	hint_c.offset_bottom = -402
	hint_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_garage_hint = PanelContainer.new()
	lbl_garage_hint.add_theme_stylebox_override("panel", _elevate(_box(Color(1, 1, 1, 0.90), 90), true))
	var hm := MarginContainer.new()
	hm.add_theme_constant_override("margin_left", 12); hm.add_theme_constant_override("margin_right", 12)
	hm.add_theme_constant_override("margin_top", 4); hm.add_theme_constant_override("margin_bottom", 4)
	lbl_garage_hint.add_child(hm)
	hm.add_child(_make_label("↻ Покрутите машину на 360°", _f_semi, 11, GameConfig.SECONDARY))
	hint_c.add_child(lbl_garage_hint)
	garage_overlay.add_child(hint_c)

	# Clean white elevated bottom sheet (394px tall)
	var sheet := PanelContainer.new()
	_garage_sheet = sheet
	sheet.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sheet.offset_top = -396
	var sh_box := _box(GameConfig.CARD, 24)
	sh_box.corner_radius_bottom_left = 0
	sh_box.corner_radius_bottom_right = 0
	_elevate_sheet(sh_box)
	sheet.add_theme_stylebox_override("panel", sh_box)
	garage_overlay.add_child(sheet)

	var m := MarginContainer.new()
	_garage_sheet_m = m
	m.add_theme_constant_override("margin_left", 16); m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 14); m.add_theme_constant_override("margin_bottom", 18)
	sheet.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	# 3 Tabs: Машины | Цвета | Тюнинг
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	btn_tab_cars = _make_button("Машины", GameConfig.ACCENT, Color.WHITE, 12, 90, 34)
	btn_tab_cars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_tab_cars.pressed.connect(func():
		_garage_tab = "cars"
		_refresh_garage_content()
	)
	btn_tab_skins = _make_button("Цвета", GameConfig.FIELD, GameConfig.TEXT, 12, 90, 34)
	btn_tab_skins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_tab_skins.pressed.connect(func():
		_garage_tab = "skins"
		_refresh_garage_content()
	)
	btn_tab_tuning = _make_button("Тюнинг", GameConfig.FIELD, GameConfig.TEXT, 12, 90, 34)
	btn_tab_tuning.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_tab_tuning.pressed.connect(func():
		_garage_tab = "tuning"
		_refresh_garage_content()
	)
	tabs.add_child(btn_tab_cars)
	tabs.add_child(btn_tab_skins)
	tabs.add_child(btn_tab_tuning)
	v.add_child(tabs)

	garage_body = VBoxContainer.new()
	garage_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	garage_body.add_theme_constant_override("separation", 9)
	v.add_child(garage_body)


func open_garage(initial_tab: String = "") -> void:
	if not initial_tab.is_empty():
		_garage_tab = initial_tab
	_preview_tier = SaveData.selected_car_tier
	_preview_skin = SaveData.selected_skin
	garage_overlay.visible = true
	if title_root != null:
		title_root.visible = false
	if gameover_overlay != null:
		gameover_overlay.visible = false
	if lbl_garage_hint != null:
		lbl_garage_hint.visible = true
	garage_opened.emit()
	garage_preview_changed.emit(_preview_tier, _preview_skin)
	_refresh_garage_content()


func close_garage() -> void:
	garage_overlay.visible = false
	if title_root != null:
		title_root.visible = true
	_refresh_title_toggles()
	garage_closed.emit()


func _make_stat_bar(title: String, val: float, col: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var lbl := _make_label(title, _f_semi, 11, GameConfig.SECONDARY)
	lbl.custom_minimum_size = Vector2(82, 0)
	row.add_child(lbl)
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pb.custom_minimum_size = Vector2(0, 7)
	pb.max_value = 1.0
	pb.value = clampf(val, 0.05, 1.0)
	pb.add_theme_stylebox_override("background", _box(GameConfig.GRAY, 4))
	pb.add_theme_stylebox_override("fill", _box(col, 4))
	row.add_child(pb)
	var pct_lbl := _make_label("%d" % roundi(clampf(val, 0.0, 1.0) * 100.0), _f_bold, 11, GameConfig.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	pct_lbl.custom_minimum_size = Vector2(28, 0)
	row.add_child(pct_lbl)
	return row


func _refresh_garage_content() -> void:
	lbl_garage_coins.text = "%d" % SaveData.total_coins
	lbl_garage_car_title.text = "%s · %d/%d" % [GameConfig.get_car_name(_preview_tier), _preview_tier + 1, GameConfig.CAR_TIERS.size()]
	_style_toggle_pill(btn_tab_cars, _garage_tab == "cars")
	_style_toggle_pill(btn_tab_skins, _garage_tab == "skins")
	_style_toggle_pill(btn_tab_tuning, _garage_tab == "tuning")

	for c in garage_body.get_children():
		c.queue_free()

	if _garage_tab == "cars":
		_build_garage_cars_tab()
	elif _garage_tab == "skins":
		_build_garage_skins_tab()
	else:
		_build_garage_tuning_tab()


func _build_garage_cars_tab() -> void:
	var stats := GameConfig.get_car_stats(_preview_tier)
	var owned := SaveData.is_car_unlocked(_preview_tier)
	var selected := SaveData.selected_car_tier == _preview_tier
	var price := int(stats.get("price", 0))

	# Carousel row: < | All 8 car chips in one crisp row | >
	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 4)
	var b_prev := _make_button("‹", GameConfig.FIELD, GameConfig.TEXT, 18, 10, 36)
	b_prev.custom_minimum_size = Vector2(30, 36)
	b_prev.pressed.connect(func():
		_preview_tier = posmod(_preview_tier - 1, GameConfig.CAR_TIERS.size())
		garage_preview_changed.emit(_preview_tier, _preview_skin)
		_refresh_garage_content()
	)
	nav_row.add_child(b_prev)

	var strip := HBoxContainer.new()
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.add_theme_constant_override("separation", 4)
	for i in GameConfig.CAR_TIERS.size():
		var idx := i
		var is_cur := idx == _preview_tier
		var is_own := SaveData.is_car_unlocked(idx)
		var is_sel := SaveData.selected_car_tier == idx
		var c_price := int(GameConfig.get_car_stats(idx).get("price", 999999))
		var can_buy := not is_own and SaveData.total_coins >= c_price
		var chip_txt := str(idx + 1)
		if is_sel:
			chip_txt += "✓"
		var cbg := GameConfig.ACCENT if is_cur else (GameConfig.ACCENT_LIGHT if is_own else (GameConfig.GOLD_SURFACE if can_buy else GameConfig.FIELD))
		var cfg := Color.WHITE if is_cur else (GameConfig.ACCENT if is_own else (GameConfig.GOLD if can_buy else GameConfig.SECONDARY))
		var cb := _make_button(chip_txt, cbg, cfg, 11, 9, 34)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.custom_minimum_size = Vector2(0, 34)
		if is_sel and not is_cur:
			cb.add_theme_stylebox_override("normal", _box(cbg, 9, GameConfig.GREEN, 2))
		elif can_buy and not is_cur:
			cb.add_theme_stylebox_override("normal", _box(cbg, 9, GameConfig.GOLD, 1))
		cb.pressed.connect(func():
			_preview_tier = idx
			garage_preview_changed.emit(_preview_tier, _preview_skin)
			_refresh_garage_content()
		)
		strip.add_child(cb)
	nav_row.add_child(strip)

	var b_next := _make_button("›", GameConfig.FIELD, GameConfig.TEXT, 18, 10, 36)
	b_next.custom_minimum_size = Vector2(30, 36)
	b_next.pressed.connect(func():
		_preview_tier = posmod(_preview_tier + 1, GameConfig.CAR_TIERS.size())
		garage_preview_changed.emit(_preview_tier, _preview_skin)
		_refresh_garage_content()
	)
	nav_row.add_child(b_next)
	garage_body.add_child(nav_row)

	# Perk highlight card
	var perk_card := PanelContainer.new()
	perk_card.add_theme_stylebox_override("panel", _box(GameConfig.ACCENT_LIGHT, 12, Color("#CFE4FF"), 1))
	var pm := MarginContainer.new()
	pm.add_theme_constant_override("margin_left", 12); pm.add_theme_constant_override("margin_right", 12)
	pm.add_theme_constant_override("margin_top", 8); pm.add_theme_constant_override("margin_bottom", 8)
	perk_card.add_child(pm)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 2)
	pm.add_child(pv)
	pv.add_child(_make_label("Перк: %s" % String(stats.get("perk_title", "")), _f_bold, 12, GameConfig.ACCENT))
	var pd := _make_label(String(stats.get("perk_desc", "")), _f_med, 11, GameConfig.TEXT)
	pd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pv.add_child(pd)
	garage_body.add_child(perk_card)

	# Stat bars (with tuning bonuses reflected!)
	var stats_card := PanelContainer.new()
	stats_card.add_theme_stylebox_override("panel", _box(GameConfig.FIELD, 12))
	var sm := MarginContainer.new()
	sm.add_theme_constant_override("margin_left", 12); sm.add_theme_constant_override("margin_right", 12)
	sm.add_theme_constant_override("margin_top", 8); sm.add_theme_constant_override("margin_bottom", 8)
	stats_card.add_child(sm)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	sm.add_child(sv)
	var eng_add := 0.04 * float(SaveData.get_tuning_level("engine"))
	var hnd_add := 0.06 * float(SaveData.get_tuning_level("handling"))
	var lck_add := 0.06 * float(SaveData.get_tuning_level("luck"))
	sv.add_child(_make_stat_bar("Скорость", float(stats.get("speed_rating", 0.5)) + eng_add, GameConfig.RED))
	sv.add_child(_make_stat_bar("Управление", float(stats.get("handling_rating", 0.5)) + hnd_add, GameConfig.ACCENT))
	sv.add_child(_make_stat_bar("Бонусы", float(stats.get("bonus_rating", 0.5)) + lck_add, GameConfig.GOLD))
	garage_body.add_child(stats_card)

	# Spacer
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	garage_body.add_child(sp)

	# Action button
	var kmh := roundi(float(stats.base_speed) * 3.6 * (1.0 + eng_add))
	var act_txt := ""
	var act_bg := GameConfig.ACCENT
	var act_fg := Color.WHITE
	if selected:
		act_txt = "Выбрана • %d км/ч" % kmh
		act_bg = GameConfig.GREEN_LIGHT
		act_fg = GameConfig.GREEN
	elif owned:
		act_txt = "Выбрать машину • %d км/ч" % kmh
		act_bg = GameConfig.ACCENT
		act_fg = Color.WHITE
	elif SaveData.total_coins >= price:
		act_txt = "Купить за %d ★" % price
		act_bg = GameConfig.GOLD
		act_fg = Color.WHITE
	else:
		act_txt = "Нужно %d ★ (не хватает %d ★)" % [price, price - SaveData.total_coins]
		act_bg = GameConfig.GRAY
		act_fg = GameConfig.SECONDARY

	var b_act := _make_button(act_txt, act_bg, act_fg, 14, 12, 48)
	b_act.pressed.connect(func():
		if selected:
			return
		if SaveData.buy_or_select_car(_preview_tier):
			SoundFX.play_event("evolve", 1.08)
			car_selected.emit(_preview_tier)
			_refresh_title_toggles()
			_refresh_garage_content()
		else:
			SoundFX.play_event("wrong")
			spawn_popup("Нужно ещё %d ★" % (price - SaveData.total_coins), GameConfig.RED, 13)
	)
	garage_body.add_child(b_act)


func _build_garage_skins_tab() -> void:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for skin: Dictionary in GameConfig.SKINS:
		var sid := String(skin.id)
		var owned := SaveData.is_skin_unlocked(sid)
		var is_prev := _preview_skin == sid
		var col := Color(String(skin.color))
		var fg := Color.BLACK if col.get_luminance() > 0.65 else Color.WHITE
		var txt := String(skin.name)
		if SaveData.selected_skin == sid:
			txt += "\n✓"
		elif not owned:
			txt += "\n%d ★" % int(skin.price)
		var b := _make_button(txt, col, fg, 10, 12, 62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if is_prev:
			b.add_theme_stylebox_override("normal", _box(col, 12, GameConfig.ACCENT, 3))
		b.pressed.connect(func():
			_preview_skin = sid
			garage_preview_changed.emit(_preview_tier, _preview_skin)
			_refresh_garage_content()
		)
		grid.add_child(b)
	garage_body.add_child(grid)

	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	garage_body.add_child(sp)

	var p_skin := GameConfig.get_skin(_preview_skin)
	var s_owned := SaveData.is_skin_unlocked(_preview_skin)
	var s_selected := SaveData.selected_skin == _preview_skin
	var s_price := int(p_skin.get("price", 0))
	var act_txt := "Применён: %s" % String(p_skin.name)
	var act_bg := GameConfig.GREEN_LIGHT
	var act_fg := GameConfig.GREEN
	if not s_selected and s_owned:
		act_txt = "Применить «%s»" % String(p_skin.name)
		act_bg = GameConfig.ACCENT
		act_fg = Color.WHITE
	elif not s_owned and SaveData.total_coins >= s_price:
		act_txt = "Купить «%s» за %d ★" % [String(p_skin.name), s_price]
		act_bg = GameConfig.GOLD
		act_fg = Color.WHITE
	elif not s_owned:
		act_txt = "Не хватает %d ★" % (s_price - SaveData.total_coins)
		act_bg = GameConfig.GRAY
		act_fg = GameConfig.SECONDARY

	var b_apply := _make_button(act_txt, act_bg, act_fg, 14, 12, 48)
	b_apply.pressed.connect(func():
		if s_selected:
			return
		if SaveData.buy_or_select_skin(_preview_skin):
			SoundFX.play_event("correct", 1.1)
			skin_selected.emit(_preview_skin)
			_refresh_title_toggles()
			_refresh_garage_content()
		else:
			SoundFX.play_event("wrong")
			spawn_popup("Недостаточно звёзд ★", GameConfig.RED, 13)
	)
	garage_body.add_child(b_apply)


func _build_garage_tuning_tab() -> void:
	for spec: Dictionary in GameConfig.TUNING_SPECS:
		var key := String(spec.key)
		var lvl := SaveData.get_tuning_level(key)
		var price := SaveData.get_tuning_price(key)
		var col := Color(String(spec.color))

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(GameConfig.FIELD, 14))
		var cm := MarginContainer.new()
		cm.add_theme_constant_override("margin_left", 12); cm.add_theme_constant_override("margin_right", 10)
		cm.add_theme_constant_override("margin_top", 10); cm.add_theme_constant_override("margin_bottom", 10)
		card.add_child(cm)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		cm.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		info.add_child(_make_label(String(spec.title), _f_bold, 13, GameConfig.TEXT))
		var desc := _make_label(String(spec.desc), _f_reg, 10, GameConfig.SECONDARY)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(desc)
		var segs := HBoxContainer.new()
		segs.add_theme_constant_override("separation", 4)
		for s_i in 3:
			var bar := ColorRect.new()
			bar.custom_minimum_size = Vector2(36, 5)
			bar.color = col if s_i < lvl else Color("#DCE2EA")
			segs.add_child(bar)
		info.add_child(segs)
		row.add_child(info)

		var btn_txt := "Макс." if price < 0 else "%d ★" % price
		var bbg := GameConfig.GREEN_LIGHT if price < 0 else (GameConfig.GOLD if SaveData.total_coins >= price else Color("#DFE6F0"))
		var bfg := GameConfig.GREEN if price < 0 else (Color.WHITE if SaveData.total_coins >= price else Color("#5F6A7D"))
		var b_up := _make_button(btn_txt, bbg, bfg, 12, 10, 42)
		b_up.custom_minimum_size = Vector2(78, 42)
		b_up.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b_up.pressed.connect(func():
			if price < 0:
				return
			if SaveData.buy_tuning(key):
				SoundFX.play_event("evolve", 1.12)
				tuning_bought.emit(key)
				_refresh_title_toggles()
				_refresh_garage_content()
			else:
				SoundFX.play_event("wrong")
				spawn_popup("Нужно %d ★" % price, GameConfig.RED, 13)
		)
		row.add_child(b_up)
		garage_body.add_child(card)

	var note := _make_label("Тюнинг действует на все ваши автомобили сразу", _f_med, 11, GameConfig.SECONDARY, HORIZONTAL_ALIGNMENT_CENTER)
	garage_body.add_child(note)


# --- Missions Sheet ---
func _build_missions_overlay() -> void:
	missions_overlay = Control.new()
	missions_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	missions_overlay.visible = false
	add_child(missions_overlay)

	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.05, 0.08, 0.14, 0.36)
	missions_overlay.add_child(veil)

	var sheet := PanelContainer.new()
	_missions_sheet = sheet
	sheet.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sheet.offset_top = -380
	var sh := _box(GameConfig.CARD, 24)
	sh.corner_radius_bottom_left = 0; sh.corner_radius_bottom_right = 0
	_elevate_sheet(sh)
	sheet.add_theme_stylebox_override("panel", sh)
	missions_overlay.add_child(sheet)

	var m := MarginContainer.new()
	_missions_m = m
	m.add_theme_constant_override("margin_left", 18); m.add_theme_constant_override("margin_right", 18)
	m.add_theme_constant_override("margin_top", 16); m.add_theme_constant_override("margin_bottom", 22)
	sheet.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_child(_make_label("Задания", _f_bold, 18, GameConfig.TEXT))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	var b_cl := _make_button("Закрыть", GameConfig.GRAY, GameConfig.TEXT, 12, 10, 32)
	b_cl.custom_minimum_size = Vector2(78, 32)
	b_cl.pressed.connect(func():
		missions_overlay.visible = false
		_refresh_title_toggles()
	)
	hdr.add_child(b_cl)
	v.add_child(hdr)

	missions_list = VBoxContainer.new()
	missions_list.add_theme_constant_override("separation", 9)
	v.add_child(missions_list)

	btn_missions_refresh = _make_button("Обновить выполненные", GameConfig.ACCENT, Color.WHITE, 13, 12, 42)
	btn_missions_refresh.pressed.connect(func():
		SaveData.refresh_completed_missions()
		open_missions()
		_refresh_title_toggles()
	)
	v.add_child(btn_missions_refresh)


func open_missions() -> void:
	SaveData.ensure_missions()
	missions_overlay.visible = true
	for c in missions_list.get_children():
		c.queue_free()
	var any_done := false
	for mi in SaveData.active_missions:
		if not (mi is Dictionary):
			continue
		var done := bool(mi.get("completed", false))
		if done:
			any_done = true
		var prog := int(mi.get("progress", 0))
		var target := maxi(1, int(mi.get("target", 1)))
		var reward := int(mi.get("reward", 40))

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(GameConfig.GREEN_LIGHT if done else GameConfig.FIELD, 14, GameConfig.GREEN if done else Color.TRANSPARENT, 1 if done else 0))
		var cm := MarginContainer.new()
		cm.add_theme_constant_override("margin_left", 12); cm.add_theme_constant_override("margin_right", 12)
		cm.add_theme_constant_override("margin_top", 10); cm.add_theme_constant_override("margin_bottom", 10)
		card.add_child(cm)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		cm.add_child(cv)

		var row := HBoxContainer.new()
		var tl := _make_label(String(mi.get("title", "")), _f_bold, 12, GameConfig.TEXT)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tl)
		row.add_child(_make_label("✓ +%d ★" % reward if done else "+%d ★" % reward, _f_bold, 12, GameConfig.GREEN if done else GameConfig.GOLD))
		cv.add_child(row)

		var pr_row := HBoxContainer.new()
		pr_row.add_theme_constant_override("separation", 8)
		var pb := ProgressBar.new()
		pb.show_percentage = false
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pb.custom_minimum_size = Vector2(0, 6)
		pb.max_value = float(target)
		pb.value = float(mini(prog, target))
		pb.add_theme_stylebox_override("background", _box(Color("#DCE2EA"), 3))
		pb.add_theme_stylebox_override("fill", _box(GameConfig.GREEN if done else GameConfig.ACCENT, 3))
		pr_row.add_child(pb)
		pr_row.add_child(_make_label("%d/%d" % [mini(prog, target), target], _f_semi, 10, GameConfig.SECONDARY))
		cv.add_child(pr_row)
		missions_list.add_child(card)
	btn_missions_refresh.visible = any_done


# --- Pause Dialog ---
func _build_pause_overlay() -> void:
	pause_overlay = Control.new()
	pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.visible = false
	add_child(pause_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.08, 0.14, 0.45)
	pause_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(300, 0)
	card.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.CARD, 20), true))
	center.add_child(card)

	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 20)
	card.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	v.add_child(_make_label("Пауза", _f_bold, 22, GameConfig.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var b_res := _make_button("Продолжить", GameConfig.ACCENT, Color.WHITE, 15, 12, 48)
	b_res.pressed.connect(func(): resume_requested.emit())
	v.add_child(b_res)
	var b_rst := _make_button("Начать заново", GameConfig.GRAY, GameConfig.TEXT, 14, 12, 44)
	b_rst.pressed.connect(func(): restart_requested.emit())
	v.add_child(b_rst)
	var b_mnu := _make_button("Выйти в меню", GameConfig.FIELD, GameConfig.SECONDARY, 14, 12, 42)
	b_mnu.pressed.connect(func(): exit_to_menu_requested.emit())
	v.add_child(b_mnu)


# --- Blue Hero Results Screen with Score + Star Breakdown + Rank Progress ---
func _build_gameover_overlay() -> void:
	gameover_overlay = Control.new()
	gameover_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	gameover_overlay.visible = false
	add_child(gameover_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = GameConfig.ACCENT
	gameover_overlay.add_child(bg)

	var m := MarginContainer.new()
	_gameover_m = m
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 20); m.add_theme_constant_override("margin_right", 20)
	m.add_theme_constant_override("margin_top", 44); m.add_theme_constant_override("margin_bottom", 26)
	gameover_overlay.add_child(m)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 14)
	m.add_child(root_v)

	lbl_go_header = _make_label("Заезд завершён", _f_bold, 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	root_v.add_child(lbl_go_header)

	# Dual hero pills: SCORE (Trophy) + TOTAL STARS EARNED (Gold Star)
	var pills_row := HBoxContainer.new()
	pills_row.add_theme_constant_override("separation", 10)
	pills_row.alignment = BoxContainer.ALIGNMENT_CENTER
	root_v.add_child(pills_row)

	var sc_pill := PanelContainer.new()
	sc_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_pill.add_theme_stylebox_override("panel", _box(Color.WHITE, 22))
	var scm := MarginContainer.new()
	scm.add_theme_constant_override("margin_left", 14); scm.add_theme_constant_override("margin_right", 14)
	scm.add_theme_constant_override("margin_top", 10); scm.add_theme_constant_override("margin_bottom", 10)
	sc_pill.add_child(scm)
	var sc_v := VBoxContainer.new()
	sc_v.add_theme_constant_override("separation", 2)
	var sc_h := HBoxContainer.new(); sc_h.alignment = BoxContainer.ALIGNMENT_CENTER; sc_h.add_theme_constant_override("separation", 6)
	sc_h.add_child(VectorIcon.new(VectorIcon.Kind.TROPHY, GameConfig.ACCENT, Vector2(22, 22)))
	lbl_go_score = _make_label("0", _f_extra, 28, GameConfig.TEXT)
	sc_h.add_child(lbl_go_score)
	sc_v.add_child(sc_h)
	sc_v.add_child(_make_label("Очки в звание", _f_med, 11, GameConfig.SECONDARY, HORIZONTAL_ALIGNMENT_CENTER))
	scm.add_child(sc_v)
	pills_row.add_child(sc_pill)

	var st_pill := PanelContainer.new()
	st_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_pill.add_theme_stylebox_override("panel", _box(GameConfig.GOLD, 22))
	var stm := MarginContainer.new()
	stm.add_theme_constant_override("margin_left", 14); stm.add_theme_constant_override("margin_right", 14)
	stm.add_theme_constant_override("margin_top", 10); stm.add_theme_constant_override("margin_bottom", 10)
	st_pill.add_child(stm)
	var st_v := VBoxContainer.new()
	st_v.add_theme_constant_override("separation", 2)
	var st_h := HBoxContainer.new(); st_h.alignment = BoxContainer.ALIGNMENT_CENTER; st_h.add_theme_constant_override("separation", 6)
	st_h.add_child(_icon_tex(_tex_star, VectorIcon.Kind.STAR, 22, Color.WHITE))
	lbl_go_stars = _make_label("+0", _f_extra, 28, Color.WHITE)
	st_h.add_child(lbl_go_stars)
	st_v.add_child(st_h)
	st_v.add_child(_make_label("Звёзды в гараж", _f_med, 11, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_CENTER))
	stm.add_child(st_v)
	pills_row.add_child(st_pill)

	lbl_go_badge = _make_label("", _f_semi, 13, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	root_v.add_child(lbl_go_badge)

	# Translucent breakdown & rank card
	var br_card := PanelContainer.new()
	br_card.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.14), 16))
	var brm := MarginContainer.new()
	brm.add_theme_constant_override("margin_left", 14); brm.add_theme_constant_override("margin_right", 14)
	brm.add_theme_constant_override("margin_top", 10); brm.add_theme_constant_override("margin_bottom", 10)
	br_card.add_child(brm)
	var brv := VBoxContainer.new()
	brv.add_theme_constant_override("separation", 6)
	brm.add_child(brv)
	lbl_go_breakdown = _make_label("Трасса и ПДД: +0 ★ • За очки: +0 ★", _f_semi, 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	lbl_go_breakdown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brv.add_child(lbl_go_breakdown)
	lbl_go_rank = _make_label("Звание: Новичок", _f_bold, 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	brv.add_child(lbl_go_rank)
	prog_go_rank = ProgressBar.new()
	prog_go_rank.show_percentage = false
	prog_go_rank.custom_minimum_size = Vector2(0, 7)
	prog_go_rank.max_value = 1.0
	prog_go_rank.value = 0.0
	prog_go_rank.add_theme_stylebox_override("background", _box(Color(1, 1, 1, 0.25), 4))
	prog_go_rank.add_theme_stylebox_override("fill", _box(GameConfig.GOLD, 4))
	brv.add_child(prog_go_rank)
	root_v.add_child(br_card)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	root_v.add_child(grid)

	lbl_go_dist = _add_result_stat(grid, "Дистанция")
	lbl_go_correct = _add_result_stat(grid, "Верных ответов")
	lbl_go_combo = _add_result_stat(grid, "Лучшая серия")
	lbl_go_car = _add_result_stat(grid, "Макс. драйв")

	var bot_sp := Control.new()
	bot_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(bot_sp)

	var actions_v := VBoxContainer.new()
	actions_v.add_theme_constant_override("separation", 8)
	root_v.add_child(actions_v)

	btn_go_mistakes = _make_button("Ошибки · 0", Color(1, 1, 1, 0.18), Color.WHITE, 14, 12, 44)
	btn_go_mistakes.pressed.connect(open_mistakes)
	actions_v.add_child(btn_go_mistakes)

	btn_go_garage = _make_button("В гараж", GameConfig.GOLD, Color.WHITE, 15, 12, 46)
	btn_go_garage.pressed.connect(func(): open_garage())
	actions_v.add_child(btn_go_garage)

	var b_again := _make_button("Ещё раз", Color.WHITE, GameConfig.ACCENT, 16, 12, 50)
	b_again.pressed.connect(func(): restart_requested.emit())
	actions_v.add_child(b_again)

	var b_menu := _make_button("В меню", Color(1, 1, 1, 0.14), Color.WHITE, 14, 12, 40)
	b_menu.pressed.connect(func(): exit_to_menu_requested.emit())
	actions_v.add_child(b_menu)


func _add_result_stat(parent: GridContainer, caption: String) -> Label:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	var val := _make_label("0", _f_extra, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(val)
	col.add_child(_make_label(caption, _f_med, 11, Color(1, 1, 1, 0.78), HORIZONTAL_ALIGNMENT_CENTER))
	parent.add_child(col)
	return val


# --- Mistakes Review ---
func _build_mistakes_overlay() -> void:
	mistakes_overlay = Control.new()
	mistakes_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	mistakes_overlay.visible = false
	add_child(mistakes_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = GameConfig.BACKGROUND
	mistakes_overlay.add_child(bg)

	var m := MarginContainer.new()
	_mistakes_m = m
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 16); m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 24); m.add_theme_constant_override("margin_bottom", 18)
	mistakes_overlay.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_child(_make_label("Разбор ошибок", _f_bold, 20, GameConfig.TEXT))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	var b_cl := _make_button("Закрыть", GameConfig.GRAY, GameConfig.TEXT, 13, 10, 34)
	b_cl.custom_minimum_size = Vector2(82, 34)
	b_cl.pressed.connect(func(): mistakes_overlay.visible = false)
	hdr.add_child(b_cl)
	v.add_child(hdr)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)

	mistakes_list = VBoxContainer.new()
	mistakes_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mistakes_list.add_theme_constant_override("separation", 12)
	scroll.add_child(mistakes_list)


func open_mistakes() -> void:
	mistakes_overlay.visible = true
	for c in mistakes_list.get_children():
		c.queue_free()
	for entry: Dictionary in _last_mistakes:
		var q: Dictionary = entry.question
		var chosen_idx: int = int(entry.chosen_idx)
		var correct_idx: int = int(q.correct_index)

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.CARD, 16), true))
		var cm := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			cm.add_theme_constant_override("margin_" + side, 14)
		card.add_child(cm)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)
		cm.add_child(cv)

		cv.add_child(_make_label("Билет %d • Вопрос %d" % [int(q.ticket), int(q.num)], _f_semi, 11, GameConfig.SECONDARY))
		if _question_bank_ref != null and q.get("image") != null:
			var tex := _question_bank_ref.get_image(q.image)
			if tex != null:
				var tr := TextureRect.new()
				tr.texture = tex
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.custom_minimum_size = Vector2(0, 120)
				cv.add_child(tr)

		var ql := _make_label(String(q.question), _f_bold, 13, GameConfig.TEXT)
		ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(ql)

		var wrong_box := PanelContainer.new()
		wrong_box.add_theme_stylebox_override("panel", _box(GameConfig.RED_LIGHT, 10))
		var wm := MarginContainer.new()
		wm.add_theme_constant_override("margin_left", 10); wm.add_theme_constant_override("margin_right", 10)
		wm.add_theme_constant_override("margin_top", 6); wm.add_theme_constant_override("margin_bottom", 6)
		wrong_box.add_child(wm)
		var wt := "Закрытая полоса"
		if chosen_idx >= 0 and chosen_idx < q.answers.size():
			wt = String(q.answers[chosen_idx].text)
		var wl := _make_label("Ваш ответ: %s" % wt, _f_semi, 12, GameConfig.RED)
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wm.add_child(wl)
		cv.add_child(wrong_box)

		var ok_box := PanelContainer.new()
		ok_box.add_theme_stylebox_override("panel", _box(GameConfig.GREEN_LIGHT, 10))
		var om := MarginContainer.new()
		om.add_theme_constant_override("margin_left", 10); om.add_theme_constant_override("margin_right", 10)
		om.add_theme_constant_override("margin_top", 6); om.add_theme_constant_override("margin_bottom", 6)
		ok_box.add_child(om)
		var cl := _make_label("Верно: %s" % String(q.answers[correct_idx].text), _f_semi, 12, GameConfig.GREEN)
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		om.add_child(cl)
		cv.add_child(ok_box)

		var comment := String(q.get("comment", ""))
		if not comment.is_empty():
			var cm_l := _make_label(comment, _f_reg, 12, Color("#4A5162"))
			cm_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cv.add_child(cm_l)

		mistakes_list.add_child(card)


# --- Public screen transitions & updates ---
func clear_transient_overlays() -> void:
	for p: Dictionary in _active_popups:
		if is_instance_valid(p.get("node")):
			(p.node as Node).queue_free()
	_active_popups.clear()
	if hint_banner != null:
		hint_banner.visible = false
	if biome_toast != null:
		biome_toast.visible = false
	if event_banner != null:
		event_banner.visible = false
	_hint_t = 0.0
	_biome_toast_t = 0.0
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
	missions_overlay.visible = false
	pause_overlay.visible = false
	gameover_overlay.visible = false
	mistakes_overlay.visible = false
	_refresh_title_toggles()


func show_playing() -> void:
	clear_transient_overlays()
	title_root.visible = false
	play_hud.visible = true
	garage_overlay.visible = false
	missions_overlay.visible = false
	pause_overlay.visible = false
	gameover_overlay.visible = false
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
	btn_pause.visible = not _is_reels
	btn_turbo.visible = not _is_reels
	btn_brake.visible = not _is_reels


func set_reels_mode(enabled: bool) -> void:
	_is_reels = enabled
	btn_pause.visible = not enabled
	btn_turbo.visible = not enabled
	btn_brake.visible = not enabled
	_refresh_title_toggles()


func set_telemetry_visible(enabled: bool) -> void:
	if telemetry_pill != null:
		telemetry_pill.visible = enabled


func update_telemetry(fps: int, speed_kmh: int, _dist_m: int, car_name: String, biome_name: String) -> void:
	if lbl_telemetry != null and telemetry_pill != null and telemetry_pill.visible:
		lbl_telemetry.text = "%d FPS · %d км/ч · %s · %s" % [fps, speed_kmh, car_name, biome_name]


func show_pause(paused: bool) -> void:
	pause_overlay.visible = paused


func show_gameover(score: int, is_new_record: bool, dist_m: int, stars_road: int, correct: int, total_q: int, max_combo: int, peak_drive: String, mistakes: Array[Dictionary], breakdown: Dictionary = {}, header_title: String = "Заезд завершён") -> void:
	clear_transient_overlays()
	play_hud.visible = false
	question_panel.visible = false
	if buff_bar != null:
		buff_bar.visible = false
	if vice_pill != null:
		vice_pill.visible = false
	event_banner.visible = false
	gameover_overlay.visible = true
	_last_mistakes = mistakes

	var total_stars := int(breakdown.get("total_stars_gained", stars_road))
	var stars_score := int(breakdown.get("stars_from_score", int(score / GameConfig.SCORE_PER_BONUS_STAR)))
	var rank_stars := int(breakdown.get("rank_up_stars", 0))
	var extra_stars := int(breakdown.get("extra_bonus_stars", 0))

	lbl_go_header.text = header_title
	lbl_go_score.text = str(score)
	lbl_go_stars.text = "+%d" % total_stars
	lbl_go_badge.text = "Новый рекорд!" if is_new_record else "Лучший результат: %d" % SaveData.best_score

	var line1 := "Трасса и ПДД: +%d ★  •  За очки: +%d ★" % [stars_road, stars_score]
	var extras: Array[String] = []
	if extra_stars > 0:
		extras.append("Медаль: +%d ★" % extra_stars)
	if rank_stars > 0:
		extras.append("Новое звание: +%d ★" % rank_stars)
	lbl_go_breakdown.text = line1 if extras.is_empty() else ("%s\n%s" % [line1, "  •  ".join(extras)])

	var cur_r := GameConfig.get_rank(SaveData.total_score)
	var next_r := GameConfig.get_next_rank(SaveData.total_score)
	if next_r.is_empty():
		lbl_go_rank.text = "Звание: %s (Макс.)" % String(cur_r.title)
		prog_go_rank.value = 1.0
	else:
		var span := maxf(1.0, float(int(next_r.min_score) - int(cur_r.min_score)))
		var pct := clampf(float(SaveData.total_score - int(cur_r.min_score)) / span, 0.0, 1.0)
		lbl_go_rank.text = "Звание: %s → %s (%d%%)" % [String(cur_r.title), String(next_r.title), roundi(pct * 100.0)]
		prog_go_rank.value = pct

	lbl_go_dist.text = "%d м" % dist_m
	lbl_go_correct.text = "%d / %d" % [correct, total_q]
	lbl_go_combo.text = "×%d" % max_combo
	lbl_go_car.text = peak_drive
	btn_go_mistakes.visible = not mistakes.is_empty()
	btn_go_mistakes.text = "Ошибки · %d" % mistakes.size()
	btn_go_garage.text = "В гараж · Можно улучшить!" if SaveData.can_afford_anything_in_garage() else "В гараж"


func update_stats(score: int, dist_m: int, combo: int, fever: bool, stars_run: int, hp: int, max_hp: int, drive_level: int = 1, speed_kmh: int = 0, exam_info: String = "") -> void:
	lbl_score.text = str(score)
	lbl_stars_run.text = str(stars_run)
	if combo >= 2:
		combo_pill.visible = true
		lbl_combo.text = "Серия ×%d" % combo
		lbl_combo.add_theme_color_override("font_color", GameConfig.GOLD if fever else GameConfig.ACCENT)
	else:
		combo_pill.visible = false

	var mult := GameConfig.get_drive_level_mult(drive_level)
	var mult_s := str(snappedf(mult, 0.05))
	if not exam_info.is_empty():
		lbl_tier.text = "%s · %d км/ч" % [exam_info, speed_kmh]
	else:
		lbl_tier.text = "×%s · %d км/ч · %d м" % [mult_s, speed_kmh, dist_m]

	for i in hp_icons.size():
		hp_icons[i].visible = i < max_hp
		if i < hp:
			hp_icons[i].set_icon(VectorIcon.Kind.HEART, GameConfig.RED)
		else:
			hp_icons[i].set_icon(VectorIcon.Kind.HEART_OFF, Color("#C8D1DC"))


func update_turbo(charge: float, active: bool) -> void:
	if btn_turbo == null or prog_turbo_btn == null:
		return
	var ready := charge >= 0.999 and not active
	_turbo_is_ready = ready
	if active:
		prog_turbo_btn.value = 1.0
		prog_turbo_btn.add_theme_stylebox_override("fill", _box(Color.WHITE, 2))
		btn_turbo.text = "ТУРБО!"
		btn_turbo.add_theme_stylebox_override("normal", _box(GameConfig.ACCENT, 16))
		btn_turbo.add_theme_color_override("font_color", Color.WHITE)
	elif ready:
		prog_turbo_btn.value = 1.0
		prog_turbo_btn.add_theme_stylebox_override("fill", _box(Color.WHITE, 2))
		btn_turbo.text = "ТУРБО ↑"
		btn_turbo.add_theme_stylebox_override("normal", _box(GameConfig.GOLD, 16))
		btn_turbo.add_theme_color_override("font_color", Color.WHITE)
	else:
		prog_turbo_btn.value = clampf(charge, 0.0, 1.0)
		prog_turbo_btn.add_theme_stylebox_override("fill", _box(GameConfig.ACCENT, 2))
		btn_turbo.text = "Турбо %d%%" % roundi(clampf(charge, 0.0, 1.0) * 100.0)
		btn_turbo.add_theme_stylebox_override("normal", _elevate(_box(Color(1, 1, 1, 0.92), 16), true))
		btn_turbo.add_theme_color_override("font_color", GameConfig.SECONDARY)


func show_event_banner(badge_txt: String, badge_col: Color, body_txt: String, duration: float = 0.65) -> void:
	if question_panel.visible:
		return
	lbl_event_badge.text = badge_txt
	lbl_event_badge.add_theme_font_size_override("font_size", 10 if badge_txt.length() >= 3 else 12)
	event_badge.add_theme_stylebox_override("panel", _box(badge_col, 15))
	lbl_event_text.text = body_txt
	event_banner.visible = true
	_event_t = duration


func show_hint(text: String, duration: float = 2.8) -> void:
	if lbl_hint == null or hint_banner == null or question_panel.visible:
		return
	lbl_hint.text = text
	hint_banner.visible = true
	_hint_t = duration


func update_vice_banner(active: bool, time_left: float, total_dur: float, scenario: String = "festival", mult: float = 2.0) -> void:
	if vice_pill == null:
		return
	vice_pill.visible = active
	if not active:
		return
	var meta: Dictionary = GameConfig.VICE_SCENARIO_META.get(scenario, GameConfig.VICE_SCENARIO_META.festival)
	var accent_col := Color(String(meta.get("color", "#FF4FA3")))
	var short_title := String(meta.get("short", "ФЕСТИВАЛЬ"))
	var mult_s := str(snappedf(mult, 0.5))
	vice_pill.add_theme_stylebox_override("panel", _elevate(_box(accent_col.lightened(0.88), 14, accent_col, 1), false))
	lbl_vice_timer.add_theme_color_override("font_color", accent_col.darkened(0.2))
	prog_vice_timer.add_theme_stylebox_override("fill", _box(accent_col, 2))
	prog_vice_timer.add_theme_stylebox_override("background", _box(accent_col.lightened(0.70), 2))
	if total_dur > 0.0:
		lbl_vice_timer.text = "%s • ×%s ★ • %d с" % [short_title, mult_s, ceili(time_left)]
		prog_vice_timer.value = clampf(time_left / total_dur, 0.0, 1.0)
	else:
		lbl_vice_timer.text = "%s • ×%s ★" % [short_title, mult_s]
		prog_vice_timer.value = 1.0


func update_buff_indicator(title: String, ratio: float, color: Color) -> void:
	if title.is_empty():
		buff_bar.visible = false
		return
	buff_bar.visible = true
	lbl_buff.text = title
	lbl_buff.add_theme_color_override("font_color", GameConfig.TEXT)
	prog_buff.value = clampf(ratio, 0.0, 1.0)
	prog_buff.add_theme_stylebox_override("fill", _box(color, 2))


func show_biome_toast(title: String) -> void:
	if question_panel.visible:
		return
	lbl_biome_toast.text = title
	biome_toast.visible = true
	_biome_toast_t = 2.6


# --- PDD Question Card ---
func update_branch_banner(active: bool, time_left: float, total_dur: float, branch_id: String) -> void:
	if vice_pill == null:
		return
	if question_panel != null and question_panel.visible:
		vice_pill.visible = false
		return
	vice_pill.visible = active
	if not active:
		return
	var meta: Dictionary = GameConfig.ROAD_BRANCH_META.get(branch_id, GameConfig.ROAD_BRANCH_META.express)
	var accent_col := Color(String(meta.get("color", "#FFA53C")))
	var short_title := String(meta.get("short", "ЭКСПРЕСС"))
	vice_pill.add_theme_stylebox_override("panel", _elevate(_box(accent_col.lightened(0.88), 14, accent_col, 1), false))
	lbl_vice_timer.add_theme_color_override("font_color", accent_col.darkened(0.22))
	prog_vice_timer.add_theme_stylebox_override("fill", _box(accent_col, 2))
	prog_vice_timer.add_theme_stylebox_override("background", _box(accent_col.lightened(0.70), 2))
	lbl_vice_timer.text = "%s • %d с" % [short_title, maxi(1, ceili(time_left))]
	prog_vice_timer.value = clampf(time_left / maxf(0.1, total_dur), 0.0, 1.0)


func show_question(q: Dictionary, answer_time: float = 8.0) -> void:
	_current_q_data = q
	_q_answer_time = answer_time
	_q_shown_result = false
	_q_hide_timer = 0.0
	question_panel.visible = true
	event_banner.visible = false
	if hint_banner != null:
		hint_banner.visible = false
		_hint_t = 0.0
	if tier_pill != null:
		tier_pill.visible = false
	if combo_pill != null:
		combo_pill.visible = false
	biome_toast.visible = false
	_biome_toast_t = 0.0
	q_feedback_banner.visible = false
	question_panel.add_theme_stylebox_override("panel", _elevate(_box(GameConfig.CARD, 16), true))

	var dbg_correct_idx := int(q.get("correct_index", -1))
	if _debug_is_unlocked and dbg_correct_idx >= 0:
		q_ticket_label.text = "Билет %d · DEBUG: ответ №%d" % [int(q.get("ticket", 0)), dbg_correct_idx + 1]
		q_ticket_label.add_theme_color_override("font_color", GameConfig.GREEN)
	else:
		q_ticket_label.text = "Билет %d" % int(q.get("ticket", 0))
		q_ticket_label.add_theme_color_override("font_color", GameConfig.ACCENT)
	q_text_label.text = String(q.get("question", ""))
	q_text_label.add_theme_font_size_override("font_size", 11 if q_text_label.text.length() > 82 else 12)

	var tex: Texture2D = null
	if _question_bank_ref != null:
		tex = _question_bank_ref.get_image(q.get("image"))
	if tex != null:
		q_image_rect.texture = tex
		q_image_frame.visible = true
	else:
		q_image_frame.visible = false
		if PackFiles.web() and _question_bank_ref != null and q.get("image") != null:
			var expected_qid := String(q.get("id", ""))
			_question_bank_ref.request_image(q.get("image"), func(loaded: Texture2D):
				if loaded != null and question_panel.visible and String(_current_q_data.get("id", "")) == expected_qid:
					q_image_rect.texture = loaded
					q_image_frame.visible = true
			)

	var answers: Array = q.get("answers", [])
	for i in 4:
		if i < answers.size():
			q_answer_chips[i].visible = true
			var txt := String(answers[i].text)
			if _debug_is_unlocked and i == dbg_correct_idx:
				q_answer_labels[i].text = txt + "  ✓"
				q_answer_chips[i].add_theme_stylebox_override("panel", _box(GameConfig.GREEN_LIGHT, 10, GameConfig.GREEN, 2))
			else:
				q_answer_labels[i].text = txt
				q_answer_chips[i].add_theme_stylebox_override("panel", _box(GameConfig.FIELD, 10))
			q_answer_labels[i].add_theme_font_size_override("font_size", 10 if txt.length() > 54 else 11)
		else:
			q_answer_chips[i].visible = false


func hide_question() -> void:
	if question_panel != null:
		question_panel.visible = false
	if tier_pill != null:
		tier_pill.visible = true
	_q_shown_result = false
	_q_hide_timer = 0.0


func update_question_progress(ratio: float, current_answer_idx: int) -> void:
	if not question_panel.visible or _q_shown_result:
		return
	var r := clampf(ratio, 0.0, 1.0)
	q_timer_bar.value = r
	var sec_left := ceili(r * _q_answer_time)
	q_seconds_label.text = "%d с" % maxi(0, sec_left)
	var bar_col := GameConfig.ACCENT
	if r < 0.30:
		bar_col = GameConfig.RED
		q_seconds_label.add_theme_color_override("font_color", GameConfig.RED)
	elif r < 0.55:
		bar_col = GameConfig.GOLD
		q_seconds_label.add_theme_color_override("font_color", GameConfig.GOLD)
	else:
		q_seconds_label.add_theme_color_override("font_color", GameConfig.SECONDARY)
	q_timer_bar.add_theme_stylebox_override("fill", _box(bar_col, 3))

	var answers: Array = _current_q_data.get("answers", [])
	var dbg_ok_idx := int(_current_q_data.get("correct_index", -1)) if _debug_is_unlocked else -1
	for i in answers.size():
		if i == current_answer_idx:
			q_answer_chips[i].add_theme_stylebox_override("panel", _box(GameConfig.ACCENT_LIGHT, 10, GameConfig.ACCENT, 2))
		elif i == dbg_ok_idx:
			q_answer_chips[i].add_theme_stylebox_override("panel", _box(GameConfig.GREEN_LIGHT, 10, GameConfig.GREEN, 2))
		else:
			q_answer_chips[i].add_theme_stylebox_override("panel", _box(GameConfig.FIELD, 10))


static func _extract_short_rule(comment: String, max_chars: int = 122) -> String:
	var clean := comment.strip_edges().replace("\n", " ")
	if clean.is_empty():
		return ""
	# Strip trailing official PDD topic parenthetical like («Дорожные знаки»).
	var p_idx := clean.rfind("(«")
	if p_idx > 12:
		clean = clean.substr(0, p_idx).strip_edges()
	# Find first real sentence boundary skipping Russian abbreviations (т.е., т.д., т.п., см., п., стр.)
	var search_from := 18
	var dot_idx := -1
	while search_from < mini(clean.length(), max_chars + 1):
		var cand := clean.find(". ", search_from)
		if cand < 0 or cand > max_chars:
			break
		var tail := clean.substr(maxi(0, cand - 5), mini(6, cand + 1)).to_lower()
		var is_abbr := tail.ends_with("т.е.") or tail.ends_with("т.д.") or tail.ends_with("т.п.") or tail.ends_with("см.") or tail.ends_with(" п.") or tail.ends_with("рис.") or tail.ends_with("стр.")
		if not is_abbr:
			dot_idx = cand
			break
		search_from = cand + 2
	if dot_idx > 18:
		clean = clean.substr(0, dot_idx + 1).strip_edges()
	elif clean.length() > max_chars:
		var cut := clean.substr(0, max_chars)
		var sp := cut.rfind(" ")
		if sp > 30:
			cut = cut.substr(0, sp)
		clean = cut.strip_edges().trim_suffix(",").trim_suffix(";") + "…"
	return clean


func show_question_result(correct: bool, chosen_idx: int, correct_idx: int) -> void:
	if not question_panel.visible:
		return
	_q_shown_result = true
	q_feedback_banner.visible = true
	if correct:
		_q_hide_timer = 1.75
		q_feedback_banner.add_theme_stylebox_override("panel", _box(GameConfig.GREEN_LIGHT, 10))
		q_feedback_label.text = "Верно · уровень драйва ↑"
		q_feedback_label.add_theme_color_override("font_color", GameConfig.GREEN)
		q_feedback_label.add_theme_font_size_override("font_size", 12)
	else:
		_q_hide_timer = 2.65
		q_feedback_banner.add_theme_stylebox_override("panel", _box(GameConfig.RED_LIGHT, 10))
		var short_rule := _extract_short_rule(String(_current_q_data.get("comment", "")))
		if short_rule.is_empty():
			q_feedback_label.text = "Ошибка · верный ответ №%d" % (correct_idx + 1)
			q_feedback_label.add_theme_font_size_override("font_size", 12)
		else:
			q_feedback_label.text = "Ошибка · верный №%d — %s" % [correct_idx + 1, short_rule]
			q_feedback_label.add_theme_font_size_override("font_size", 10)
		q_feedback_label.add_theme_color_override("font_color", GameConfig.RED)

	var answers: Array = _current_q_data.get("answers", [])
	for i in answers.size():
		if i == correct_idx:
			q_answer_chips[i].add_theme_stylebox_override("panel", _box(GameConfig.GREEN_LIGHT, 10, GameConfig.GREEN, 2))
		elif i == chosen_idx and not correct:
			q_answer_chips[i].add_theme_stylebox_override("panel", _box(GameConfig.RED_LIGHT, 10, GameConfig.RED, 2))


# --- Restrained event notice pill ---
func spawn_popup(text: String, color: Color = GameConfig.ACCENT, _font_size: int = 13) -> void:
	while _active_popups.size() >= 1:
		var oldest: Dictionary = _active_popups.pop_front()
		if is_instance_valid(oldest.get("node")):
			(oldest.node as Node).queue_free()
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _elevate(_box(color, 10), false))
	var pm := MarginContainer.new()
	pm.add_theme_constant_override("margin_left", 14); pm.add_theme_constant_override("margin_right", 14)
	pm.add_theme_constant_override("margin_top", 6); pm.add_theme_constant_override("margin_bottom", 6)
	pill.add_child(pm)
	pm.add_child(_make_label(text, _f_bold, 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_TOP_WIDE)
	c.offset_left = 14.0
	c.offset_right = -14.0
	var top_y := 92.0 + _safe_top
	if question_panel.visible:
		top_y = question_panel.position.y + question_panel.size.y + 8.0
	elif event_banner != null and event_banner.visible:
		top_y = 136.0 + _safe_top
	elif vice_pill != null and vice_pill.visible:
		top_y = 128.0 + _safe_top
	c.offset_top = top_y
	c.offset_bottom = top_y + 38.0
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(pill)
	popups_root.add_child(c)
	_active_popups.append({"node": c, "t": 0.0, "dur": 1.35})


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

	if _turbo_is_ready and btn_turbo != null:
		var pulse := 1.0 + sin(_fx_clock * 7.5) * 0.04
		btn_turbo.scale = Vector2(pulse, pulse)
		btn_turbo.pivot_offset = btn_turbo.size * 0.5
	elif btn_turbo != null:
		btn_turbo.scale = Vector2.ONE

	if _q_shown_result and _q_hide_timer > 0.0:
		_q_hide_timer -= delta
		if _q_hide_timer <= 0.0:
			question_panel.visible = false
			if tier_pill != null:
				tier_pill.visible = true
			_q_shown_result = false

	if _biome_toast_t > 0.0:
		_biome_toast_t -= delta
		biome_toast.modulate.a = clampf(_biome_toast_t * 2.0, 0.0, 1.0)
		if _biome_toast_t <= 0.0:
			biome_toast.visible = false

	if _event_t > 0.0:
		_event_t -= delta
		if _event_t <= 0.0:
			event_banner.visible = false

	if _hint_t > 0.0:
		_hint_t -= delta
		hint_banner.modulate.a = clampf(_hint_t * 2.0, 0.0, 1.0)
		var stack_above_buff := buff_bar != null and buff_bar.visible
		hint_banner.offset_top = (-168 if stack_above_buff else -114) - roundi(_safe_bottom)
		hint_banner.offset_bottom = (-132 if stack_above_buff else -78) - roundi(_safe_bottom)
		if _hint_t <= 0.0:
			hint_banner.visible = false

	var i := 0
	while i < _active_popups.size():
		var p: Dictionary = _active_popups[i]
		p.t = float(p.t) + delta
		var u := float(p.t) / float(p.dur)
		var n: Control = p.node
		if u >= 1.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_active_popups.remove_at(i)
			continue
		if question_panel.visible:
			var min_top := question_panel.position.y + question_panel.size.y + 8.0
			if n.offset_top < min_top:
				n.offset_top = min_top
				n.offset_bottom = min_top + 38.0
		elif event_banner != null and event_banner.visible:
			var min_top_e := 136.0 + _safe_top
			if n.offset_top < min_top_e:
				n.offset_top = min_top_e
				n.offset_bottom = min_top_e + 38.0
		elif vice_pill != null and vice_pill.visible:
			var min_top_v := 128.0 + _safe_top
			if n.offset_top < min_top_v:
				n.offset_top = min_top_v
				n.offset_bottom = min_top_v + 38.0
		n.modulate.a = clampf(1.0 - maxf(0.0, (u - 0.65) / 0.35), 0.0, 1.0)
		i += 1
