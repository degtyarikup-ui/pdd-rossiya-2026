class_name DebugPanel
extends Control

signal closed()
signal debug_exited()
signal car_tier_selected(tier: int)
signal skin_selected(skin_id: String)
signal coins_added(amount: int)
signal score_added(amount: int)
signal all_skins_unlocked()
signal progress_reset()
signal biome_selected(biome_id: String)
signal weather_selected(weather_id: String)
signal density_selected(mode: String)
signal god_mode_toggled(enabled: bool)
signal autopilot_toggled(enabled: bool)
signal telemetry_toggled(enabled: bool)
signal scenario_requested(kind: String)
signal zone_selected(zone_id: String)

var _f_reg: Font
var _f_semi: Font
var _f_bold: Font

var _selected_tier := 0
var _selected_biome := "" # "" = auto
var _selected_weather := "" # "" = auto
var _selected_zone := "" # "" = auto
var _selected_density := "normal"
var _god_mode := false
var _autopilot := false
var _telemetry := false

var _car_btns: Array[Button] = []
var _biome_btns: Dictionary = {}
var _weather_btns: Dictionary = {}
var _zone_btns: Dictionary = {}
var _density_btns: Dictionary = {}
var _btn_god: Button
var _btn_auto: Button
var _btn_tel: Button
var _lbl_coins: Label
var _sheet: PanelContainer
var _scroll: ScrollContainer
var _touch_active := false
var _touch_id := -1
var _touch_start_y := 0.0
var _touch_last_y := 0.0
var _touch_dragged := false
var _scroll_start_v := 0


func _ready() -> void:
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	_f_reg = load(GameConfig.FONT_REGULAR)
	_f_semi = load(GameConfig.FONT_SEMIBOLD)
	_f_bold = load(GameConfig.FONT_BOLD)
	_build_ui()
	_refresh()


func _style(bg: Color, radius: int = 12, border_col: Color = Color.TRANSPARENT, border_w: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border_w > 0:
		s.set_border_width_all(border_w)
		s.border_color = border_col
	s.anti_aliasing = true
	return s


func _lbl(text: String, font: Font, size: int, col: Color = GameConfig.TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _btn(text: String, bg: Color, fg: Color, height: int = 36, fsize: int = 12, in_scroll: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.focus_mode = Control.FOCUS_NONE
	if in_scroll:
		b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_font_override("font", _f_semi)
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_stylebox_override("normal", _style(bg, 10))
	b.add_theme_stylebox_override("hover", _style(bg.darkened(0.05), 10))
	b.add_theme_stylebox_override("pressed", _style(bg.darkened(0.10), 10))
	return b


func _connect_scroll_safe(b: Button, cb: Callable) -> void:
	b.pressed.connect(func():
		if _touch_dragged:
			return
		cb.call()
	)


func _input(event: InputEvent) -> void:
	if not visible or _scroll == null:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and not _touch_active:
			if _scroll.get_global_rect().has_point(touch.position):
				_touch_active = true
				_touch_id = touch.index
				_touch_start_y = touch.position.y
				_touch_last_y = touch.position.y
				_touch_dragged = false
				_scroll_start_v = _scroll.scroll_vertical
		elif not touch.pressed and touch.index == _touch_id:
			_touch_active = false
			_touch_id = -1
			if _touch_dragged:
				# Clear flag after current frame's button release event finishes
				call_deferred("_clear_touch_dragged")
	elif event is InputEventScreenDrag and _touch_active and (event as InputEventScreenDrag).index == _touch_id:
		var drag := event as InputEventScreenDrag
		var total_dy := drag.position.y - _touch_start_y
		if absf(total_dy) > 10.0:
			_touch_dragged = true
			_scroll.scroll_vertical = maxi(0, _scroll_start_v - int(round(total_dy)))
			get_viewport().set_input_as_handled()
		_touch_last_y = drag.position.y


func _clear_touch_dragged() -> void:
	_touch_dragged = false


func _section(parent: VBoxContainer, title: String) -> void:
	var l := _lbl(title, _f_bold, 12, GameConfig.SECONDARY)
	parent.add_child(l)


func _build_ui() -> void:
	var veil := ColorRect.new()
	veil.color = Color(0.05, 0.08, 0.14, 0.44)
	add_child(veil)
	veil.anchor_left = 0.0
	veil.anchor_top = 0.0
	veil.anchor_right = 1.0
	veil.anchor_bottom = 1.0
	veil.offset_left = 0.0
	veil.offset_top = 0.0
	veil.offset_right = 0.0
	veil.offset_bottom = 0.0

	var sheet := PanelContainer.new()
	_sheet = sheet
	var sbox := _style(GameConfig.CARD, 20, GameConfig.CHROME_BORDER, 1)
	sbox.shadow_color = Color(0.05, 0.08, 0.14, 0.22)
	sbox.shadow_size = 16
	sbox.shadow_offset = Vector2(0, 4)
	sheet.add_theme_stylebox_override("panel", sbox)
	add_child(sheet)
	sheet.anchor_left = 0.0
	sheet.anchor_top = 0.0
	sheet.anchor_right = 1.0
	sheet.anchor_bottom = 1.0
	sheet.offset_left = 14.0
	sheet.offset_right = -14.0
	sheet.offset_top = 42.0
	sheet.offset_bottom = -28.0
	sheet.clip_contents = true

	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 16)
	sheet.add_child(m)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	m.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	var title_v := VBoxContainer.new()
	title_v.add_theme_constant_override("separation", 0)
	title_v.add_child(_lbl("DEBUG", _f_bold, 16, GameConfig.PURPLE))
	title_v.add_child(_lbl("Режим отладки", _f_reg, 10, GameConfig.SECONDARY))
	hdr.add_child(title_v)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	var btn_exit := _btn("Выйти", GameConfig.RED_LIGHT, GameConfig.RED, 32, 11, false)
	btn_exit.custom_minimum_size = Vector2(64, 32)
	btn_exit.pressed.connect(func(): debug_exited.emit())
	hdr.add_child(btn_exit)
	var btn_close := _btn("Закрыть", GameConfig.GRAY, GameConfig.TEXT, 32, 11, false)
	btn_close.custom_minimum_size = Vector2(72, 32)
	btn_close.pressed.connect(func(): closed.emit())
	hdr.add_child(btn_close)
	root_v.add_child(hdr)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 1)
	div.color = GameConfig.DIVIDER
	root_v.add_child(div)

	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.scroll_deadzone = 12
	scroll.follow_focus = false
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)

	# 1. Car selector (all 8 models!)
	_section(box, "Автомобиль")
	var car_grid := GridContainer.new()
	car_grid.columns = 2
	car_grid.add_theme_constant_override("h_separation", 8)
	car_grid.add_theme_constant_override("v_separation", 8)
	for i in GameConfig.CAR_TIERS.size():
		var idx := i
		var b := _btn("%d. %s" % [i + 1, GameConfig.get_car_name(i)], GameConfig.FIELD, GameConfig.TEXT, 38, 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_connect_scroll_safe(b, func():
			_selected_tier = idx
			_refresh()
			car_tier_selected.emit(idx)
		)
		car_grid.add_child(b)
		_car_btns.append(b)
	box.add_child(car_grid)

	# 2. Paint preview & economy
	_section(box, "Цвет и звёзды")
	var paint_grid := GridContainer.new()
	paint_grid.columns = 4
	paint_grid.add_theme_constant_override("h_separation", 6)
	paint_grid.add_theme_constant_override("v_separation", 6)
	for skin: Dictionary in GameConfig.SKINS:
		var sid := String(skin.id)
		var scol := Color(String(skin.color))
		var sb := _btn(String(skin.name), scol, Color.BLACK if scol.get_luminance() > 0.65 else Color.WHITE, 30, 10)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_connect_scroll_safe(sb, func(): skin_selected.emit(sid))
		paint_grid.add_child(sb)
	box.add_child(paint_grid)

	var econ_row := HBoxContainer.new()
	econ_row.add_theme_constant_override("separation", 6)
	_lbl_coins = _lbl("0", _f_bold, 12, GameConfig.GOLD)
	var b_add := _btn("+500 звёзд", GameConfig.GOLD_SURFACE, GameConfig.GOLD, 34, 12)
	b_add.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_connect_scroll_safe(b_add, func():
		coins_added.emit(500)
		_refresh()
	)
	var b_score := _btn("+10k очков", GameConfig.ACCENT_LIGHT, GameConfig.ACCENT, 34, 11)
	b_score.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_connect_scroll_safe(b_score, func():
		score_added.emit(10000)
		_refresh()
	)
	var b_all := _btn("Всё открыть", GameConfig.ACCENT_LIGHT, GameConfig.ACCENT, 34, 11)
	b_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_connect_scroll_safe(b_all, func(): all_skins_unlocked.emit())
	var b_rst := _btn("Сброс", GameConfig.RED_LIGHT, GameConfig.RED, 34, 12)
	b_rst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_connect_scroll_safe(b_rst, func():
		progress_reset.emit()
		_refresh()
	)
	econ_row.add_child(b_add)
	econ_row.add_child(b_score)
	econ_row.add_child(b_all)
	econ_row.add_child(b_rst)
	box.add_child(econ_row)
	box.add_child(_lbl_coins)

	# 3. Season selector
	_section(box, "Сезон")
	var b_grid := GridContainer.new()
	b_grid.columns = 3
	b_grid.add_theme_constant_override("h_separation", 6)
	b_grid.add_theme_constant_override("v_separation", 6)
	var biomes := [
		["", "Авто"],
		["summer", "Лето"],
		["autumn", "Осень"],
		["winter", "Зима"],
		["neon_rain", "Ночь"],
		["vice_city", "Vice City"],
	]
	for pair: Array in biomes:
		var bid := String(pair[0])
		var bb := _btn(String(pair[1]), GameConfig.FIELD, GameConfig.TEXT, 34, 12)
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_connect_scroll_safe(bb, func():
			_selected_biome = bid
			_refresh()
			biome_selected.emit(bid)
		)
		b_grid.add_child(bb)
		_biome_btns[bid] = bb
	box.add_child(b_grid)

	# 3b. Weather selector
	_section(box, "Погода")
	var w_grid := GridContainer.new()
	w_grid.columns = 3
	w_grid.add_theme_constant_override("h_separation", 6)
	w_grid.add_theme_constant_override("v_separation", 6)
	var weathers := [
		["", "Авто"],
		["clear", "Ясно"],
		["golden_sunset", "Закат"],
		["summer_rain", "Ливень"],
		["blizzard", "Метель"],
		["neon_mist", "Туман"],
	]
	for pair: Array in weathers:
		var wid := String(pair[0])
		var wb := _btn(String(pair[1]), GameConfig.FIELD, GameConfig.TEXT, 32, 11)
		wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_connect_scroll_safe(wb, func():
			_selected_weather = wid
			_refresh()
			weather_selected.emit(wid)
		)
		w_grid.add_child(wb)
		_weather_btns[wid] = wb
	box.add_child(w_grid)

	# 4. Traffic density
	_section(box, "Плотность трафика")
	var d_row := HBoxContainer.new()
	d_row.add_theme_constant_override("separation", 6)
	for pair: Array in [["low", "Мало"], ["normal", "Норма"], ["high", "Много"]]:
		var mid := String(pair[0])
		var db := _btn(String(pair[1]), GameConfig.FIELD, GameConfig.TEXT, 34, 12)
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_connect_scroll_safe(db, func():
			_selected_density = mid
			_refresh()
			density_selected.emit(mid)
		)
		d_row.add_child(db)
		_density_btns[mid] = db
	box.add_child(d_row)

	# 5. Debug toggles
	_section(box, "Режимы")
	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 6)
	_btn_god = _btn("Бессмертие", GameConfig.FIELD, GameConfig.TEXT, 36, 11)
	_btn_god.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_connect_scroll_safe(_btn_god, func():
		_god_mode = not _god_mode
		_refresh()
		god_mode_toggled.emit(_god_mode)
	)
	_btn_auto = _btn("Автопилот", GameConfig.FIELD, GameConfig.TEXT, 36, 11)
	_btn_auto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_connect_scroll_safe(_btn_auto, func():
		_autopilot = not _autopilot
		_refresh()
		autopilot_toggled.emit(_autopilot)
	)
	_btn_tel = _btn("FPS / инфо", GameConfig.FIELD, GameConfig.TEXT, 36, 11)
	_btn_tel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_connect_scroll_safe(_btn_tel, func():
		_telemetry = not _telemetry
		_refresh()
		telemetry_toggled.emit(_telemetry)
	)
	t_row.add_child(_btn_god)
	t_row.add_child(_btn_auto)
	t_row.add_child(_btn_tel)
	box.add_child(t_row)

	# 6. Scenario launchers
	_section(box, "Быстрый запуск сценария")
	var sc_grid := GridContainer.new()
	sc_grid.columns = 2
	sc_grid.add_theme_constant_override("h_separation", 8)
	sc_grid.add_theme_constant_override("v_separation", 8)
	var scenarios := [
		["question", "С вопросом ПДД"],
		["vice_city", "Бонус Vice City"],
		["vice_festival", "Vice: Фестиваль"],
		["vice_slalom", "Vice: Слалом"],
		["vice_chase", "Vice: Погоня"],
		["nitro_ramp", "Нитро + Трамплин"],
		["flat_tire", "Пробитое колесо"],
		["glitch_invert", "Глитч управления"],
		["heavy_fog", "Гроза и туман"],
		["nitro_ram", "Нитро-таран"],
		["shield", "Энергощит"],
		["magnet", "Магнит"],
		["traffic_surge", "Шквал трафика"],
		["camera", "Камера скорости"],
		["emergency", "Спецтранспорт"],
		["bus_lane", "Полоса А"],
		["fork", "Развилка"],
		["light", "Светофор"],
		["puddle", "Ливень + Лужи"],
		["ice", "Зима + Гололёд"],
		["branch_express", "Экспресс-коридор"],
		["branch_detour", "Объезд стройки"],
		["powerup", "3D Бонусы (все 4)"],
	]
	for pair: Array in scenarios:
		var sid := String(pair[0])
		var sb := _btn(String(pair[1]), GameConfig.ACCENT_LIGHT, GameConfig.ACCENT, 36, 12)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_connect_scroll_safe(sb, func(): scenario_requested.emit(sid))
		sc_grid.add_child(sb)
	box.add_child(sc_grid)

	# 7. Road zone selector
	_section(box, "Зона трассы")
	var z_grid := GridContainer.new()
	z_grid.columns = 3
	z_grid.add_theme_constant_override("h_separation", 6)
	z_grid.add_theme_constant_override("v_separation", 6)
	for zpair: Array in [["", "Авто"], ["city", "Город"], ["bridge", "Мост"], ["park", "Загород"], ["tunnel", "Тоннель"]]:
		var zid := String(zpair[0])
		var zb := _btn(String(zpair[1]), GameConfig.FIELD, GameConfig.TEXT, 32, 11)
		zb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_connect_scroll_safe(zb, func():
			_selected_zone = zid
			_refresh()
			zone_selected.emit(zid)
		)
		z_grid.add_child(zb)
		_zone_btns[zid] = zb
	box.add_child(z_grid)


func sync_state(tier: int, biome: String, density: String, god: bool, auto: bool, tel: bool, zone: String = "") -> void:
	_selected_tier = tier
	_selected_biome = biome
	_selected_density = density
	_god_mode = god
	_autopilot = auto
	_telemetry = tel
	_selected_zone = zone
	_refresh()


func _set_toggle_style(b: Button, active: bool) -> void:
	if b == null:
		return
	b.add_theme_stylebox_override("normal", _style(GameConfig.ACCENT if active else GameConfig.FIELD, 10))
	b.add_theme_color_override("font_color", Color.WHITE if active else GameConfig.TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE if active else GameConfig.TEXT)
	b.add_theme_color_override("font_pressed_color", Color.WHITE if active else GameConfig.TEXT)


func _refresh() -> void:
	for i in _car_btns.size():
		_set_toggle_style(_car_btns[i], i == _selected_tier)
	for bid: String in _biome_btns:
		_set_toggle_style(_biome_btns[bid], bid == _selected_biome)
	for wid: String in _weather_btns:
		_set_toggle_style(_weather_btns[wid], wid == _selected_weather)
	for zid: String in _zone_btns:
		_set_toggle_style(_zone_btns[zid], zid == _selected_zone)
	for mid: String in _density_btns:
		_set_toggle_style(_density_btns[mid], mid == _selected_density)
	_set_toggle_style(_btn_god, _god_mode)
	_set_toggle_style(_btn_auto, _autopilot)
	_set_toggle_style(_btn_tel, _telemetry)
	if _lbl_coins != null:
		var r_title := GameConfig.rank_name(GameConfig.get_rank(SaveData.total_score))
		_lbl_coins.text = "Баланс: %d ★  ·  Очки: %d (%s)" % [SaveData.total_coins, SaveData.total_score, r_title]


func apply_insets(top_px: float, bottom_px: float) -> void:
	if _sheet != null:
		_sheet.offset_top = 42.0 + maxf(0.0, top_px)
		_sheet.offset_bottom = -28.0 - maxf(0.0, bottom_px)
