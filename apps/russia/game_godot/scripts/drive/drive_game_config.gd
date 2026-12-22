class_name GameConfig
extends RefCounted

## Coordinate system (matches PDD Rossia GLB orientation):
## Cars face and drive along +Z.
## Camera sits BEHIND player at (cam_x, cam_y, player_z - cam_dist) looking toward +Z.
## Therefore +X is screen-LEFT and -X is screen-RIGHT.

const LANE_WIDTH := 3.2
const LANE_COUNT := 4
const LANE_X: Array[float] = [4.8, 1.6, -1.6, -4.8] # 0=far left, 3=far right
const ROAD_HALF := 6.6
const SIDEWALK_WIDTH := 3.5

const CHUNK_LENGTH := 60.0
const CHUNKS_AHEAD := 7
const CHUNKS_BEHIND := 2
const BIOME_DISTANCE := 3800.0
const ZONE_DISTANCE := 900.0
const ANSWERS_PER_UPGRADE := 2
const VICE_STREAK_TRIGGER := 5
const VICE_BONUS_DURATION := 30.0
const VICE_SPRINT_DURATION := 60.0
const VICE_SPRINT_PHASE_DUR := 20.0
const VICE_SCENARIOS: Array[String] = ["festival", "slalom", "chase"]
const VICE_SCENARIO_META: Dictionary = {
	"festival": {
		"title": "ФЕСТИВАЛЬ СКОРОСТИ",
		"short": "ФЕСТИВАЛЬ",
		"hint": "Волны ★ и неон-таран!",
		"color": "#FF4FA3",
	},
	"slalom": {
		"title": "НЕОНОВЫЙ СЛАЛОМ",
		"short": "СЛАЛОМ",
		"hint": "Кольца дают ×4 ★!",
		"color": "#00D6C6",
	},
	"chase": {
		"title": "ПОГОНЯ В МАЙАМИ",
		"short": "ПОГОНЯ",
		"hint": "Объезд или Турбо-таран!",
		"color": "#ED4621",
	},
}
const VICE_CAR_COLORS: Array[String] = ["#FF6BB5", "#00E5D4", "#FFD166", "#B388FF", "#FF8A65", "#4FC3F7", "#FFFFFF"]
const VICE_TRAFFIC_KINDS: Array[String] = ["coupe", "sedan", "hatch", "suv"]
const SCORE_PER_BONUS_STAR := 120
const EXAM_QUESTIONS_TARGET := 10
const DRIVE_LEVEL_MAX := 6
const DRIVE_LEVEL_TITLES: Array[String] = ["driveStart", "drivePace", "gamesDriveTitle", "driveBoost", "drivePro", "driveLegend"]
const DRIVE_LEVEL_MULTS: Array[float] = [1.0, 1.25, 1.5, 1.75, 2.0, 2.5]
const PDD_MASTERY_MULTS: Array[float] = [1.0, 1.5, 2.0, 2.5, 3.0, 4.0]

## Driver ranks (links Score trophies to progression & Star rewards!)
const DRIVER_RANKS: Array[Dictionary] = [
	{"id": "novice", "title": "Новичок", "min_score": 0, "reward_stars": 0, "color": "#8E96A8"},
	{"id": "cadet", "title": "Курсант", "min_score": 2500, "reward_stars": 60, "color": "#0574F8"},
	{"id": "driver", "title": "Водитель", "min_score": 8000, "reward_stars": 100, "color": "#0097A7"},
	{"id": "experienced", "title": "Опытный", "min_score": 18000, "reward_stars": 150, "color": "#2BC280"},
	{"id": "pro", "title": "Профи", "min_score": 35000, "reward_stars": 220, "color": "#5856D6"},
	{"id": "instructor", "title": "Инструктор", "min_score": 60000, "reward_stars": 300, "color": "#FFA53C"},
	{"id": "expert", "title": "Эксперт ПДД", "min_score": 100000, "reward_stars": 450, "color": "#ED4621"},
	{"id": "master", "title": "Мастер ПДД", "min_score": 160000, "reward_stars": 650, "color": "#D81B60"},
]

## Global garage tuning upgrades (3 tracks × 3 levels)
const TUNING_SPECS: Array[Dictionary] = [
	{
		"key": "engine",
		"title": "Двигатель",
		"desc": "+4% скорость и +15% время Турбо за ур.",
		"prices": [120, 280, 520],
		"color": "#ED4621",
	},
	{
		"key": "handling",
		"title": "Подвеска",
		"desc": "+10% руль, точнее тормоз, мягче лужи",
		"prices": [100, 240, 460],
		"color": "#0574F8",
	},
	{
		"key": "luck",
		"title": "Бонусы",
		"desc": "+15% звёзд и +18% длительность баффов",
		"prices": [140, 320, 600],
		"color": "#FFA53C",
	},
]

## Game modes
const GAME_MODES := {
	"classic": {"title": "driveFree", "hint": "driveFreeHint", "icon": 0xf0377},
	"exam": {"title": "driveExam", "hint": "driveExamHint", "icon": 0xf012e},
	"vice": {"title": "driveSprint", "hint": "driveSprintHint", "icon": 0xf023c},
}

## Temporary unique road branches triggered by special PDD answers
const ROAD_BRANCH_META: Dictionary = {
	"express": {
		"title": "ЭКСПРЕСС-КОРИДОР",
		"short": "ЭКСПРЕСС",
		"desc": "+18% скорость, заряд Турбо и ×1.5 ★",
		"color": "#FFA53C",
		"dur": 9.0,
		"star_mult": 1.5,
	},
	"star_lane": {
		"title": "БОНУСНАЯ ПОЛОСА ★",
		"short": "БОНУС ×2",
		"desc": "Двойные звёзды ×2 ★ и бонусы",
		"color": "#2BC280",
		"dur": 9.0,
		"star_mult": 2.0,
	},
	"detour": {
		"title": "ОБЪЕЗД СТРОЙКИ",
		"short": "ОБЪЕЗД",
		"desc": "Без аварий — бонус +25 ★!",
		"color": "#ED4621",
		"dur": 8.5,
		"star_mult": 1.0,
	},
}

## Active mission templates (3 active slots refreshed upon completion)
const MISSION_POOL: Array[Dictionary] = [
	{"id": "stars_30", "type": "collect_stars", "title": "Соберите 30 ★ на трассе", "target": 30, "reward": 45},
	{"id": "stars_75", "type": "collect_stars", "title": "Соберите 75 ★ на трассе", "target": 75, "reward": 85},
	{"id": "ans_3", "type": "answer_correct", "title": "Ответьте верно на 3 вопроса", "target": 3, "reward": 50},
	{"id": "ans_7", "type": "answer_correct", "title": "Ответьте верно на 7 вопросов", "target": 7, "reward": 95},
	{"id": "near_3", "type": "near_miss", "title": "3 близких обгона", "target": 3, "reward": 45},
	{"id": "near_6", "type": "near_miss", "title": "6 близких обгонов", "target": 6, "reward": 75},
	{"id": "cam_2", "type": "speed_camera", "title": "Пройдите 2 камеры скорости", "target": 2, "reward": 60},
	{"id": "emerg_2", "type": "yield_emergency", "title": "Уступите спецтранспорту 2 раза", "target": 2, "reward": 65},
	{"id": "green_2", "type": "green_wave", "title": "2 зелёных светофора подряд", "target": 2, "reward": 55},
	{"id": "turbo_2", "type": "use_turbo", "title": "Активируйте Турбо 2 раза", "target": 2, "reward": 50},
	{"id": "dist_1500", "type": "distance_run", "title": "Проедьте 1500 м за все заезды", "target": 1500, "reward": 55},
	{"id": "dist_3500", "type": "distance_run", "title": "Проедьте 3500 м за все заезды", "target": 3500, "reward": 95},
	{"id": "fork_2", "type": "fork_choose", "title": "Выберите путь на 2 развилках", "target": 2, "reward": 45},
	{"id": "bus_2", "type": "bus_lane_clean", "title": "2 раза не заезжайте на полосу А", "target": 2, "reward": 50},
]

## Architectural road zones (independent from weather/seasons)
const ROAD_ZONES: Array[String] = ["city", "park", "bridge", "tunnel"]
const ZONE_TITLES: Dictionary = {
	"city": "Городской проспект",
	"park": "Парковая аллея",
	"bridge": "Набережная и мост",
	"tunnel": "Городской тоннель",
}

## Brand palette strictly matching PDD Rossia Ui.LIGHT / AppColors (no neuroslop neon!)
const ACCENT := Color("#0574F8")
const ACCENT_LIGHT := Color("#E8F2FE")
const LIGHT_ACCENT := Color("#E8F2FE")
const TEXT := Color("#121212")
const SECONDARY := Color("#A1A6B7")
const CARD := Color("#FFFFFF")
const BACKGROUND := Color("#F8F8FA")
const GRAY := Color("#EFF0F4")
const FIELD := Color("#F2F2F7")
const DIVIDER := Color("#E8E8E8")
const CHROME_BORDER := Color("#C8D1DC")
const CHROME_BORDER_SOFT := Color("#DCE2EA")
const LIME := Color("#DFFF12") # kept only as optional garage car paint
const GREEN := Color("#2BC280")
const GREEN_LIGHT := Color("#E8F8F0")
const RED := Color("#ED4621")
const RED_LIGHT := Color("#FFECE8")
const GOLD := Color("#FFA53C")
const GOLD_SURFACE := Color("#FFF7ED")
const PURPLE := Color("#5856D6")
const TEAL := Color("#0097A7")
const DARK_BG := Color("#121214")
const DARK_CARD := Color("#1C1D22")
const LIGHT_TEXT := Color("#F2F3F7")
const SUB_TEXT := Color("#A1A6B7")

## Harmonious color-matched 3D gate & answer chip colors (1..4)
## Green is strictly reserved for "correct answer" feedback.
const GATE_COLORS: Array[Color] = [
	Color("#0574F8"), # 1 - PDD Blue
	Color("#FFA53C"), # 2 - PDD Gold
	Color("#5856D6"), # 3 - Indigo
	Color("#0097A7"), # 4 - Teal
]

## 8-tier car evolution ladder (all 8 models from PDD Rossia)
const CAR_TIERS: Array[String] = [
	"mini", "hatch", "sedan", "coupe", "wagon", "suv", "pickup", "cyber"
]

const CAR_NAMES: Dictionary = {
	"mini": "Мини",
	"hatch": "Хэтчбек",
	"sedan": "Седан",
	"coupe": "Купе",
	"wagon": "Универсал",
	"suv": "Кроссовер",
	"pickup": "Пикап",
	"cyber": "Киберкар",
}

const CAR_DIMS: Dictionary = {
	"mini": Vector2(0.86, 1.71),
	"hatch": Vector2(0.98, 1.87),
	"sedan": Vector2(1.02, 2.22),
	"coupe": Vector2(1.02, 2.27),
	"wagon": Vector2(1.02, 2.37),
	"suv": Vector2(1.07, 2.25),
	"pickup": Vector2(1.07, 2.42),
	"cyber": Vector2(1.02, 2.71),
}

## Balanced arcade speed, handling, camera FOV, motor pitch, unlock price & unique perks per car (0..7)
const CAR_STATS: Array[Dictionary] = [
	{
		"base_speed": 28.0, "max_speed": 35.0, "lane_speed": 13.8, "fov_add": 0.0, "price": 0, "motor_pitch": 0.90,
		"perk_id": "nimble", "perk_title": "Ловкий старт", "perk_desc": "+15% заряд Турбо, манёвренный руль",
		"speed_rating": 0.34, "handling_rating": 0.62, "bonus_rating": 0.30,
		"extra_hp": 0, "star_mult": 1.0, "pdd_star_mult": 1.0, "turbo_rate": 1.15, "buff_dur_mult": 1.0,
		"start_shield": false, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 32.0, "max_speed": 39.5, "lane_speed": 14.8, "fov_add": 2.0, "price": 150, "motor_pitch": 0.98,
		"perk_id": "city_star", "perk_title": "Городской бонус", "perk_desc": "+20% ★ за звёзды на трассе",
		"speed_rating": 0.44, "handling_rating": 0.68, "bonus_rating": 0.48,
		"extra_hp": 0, "star_mult": 1.20, "pdd_star_mult": 1.0, "turbo_rate": 1.0, "buff_dur_mult": 1.0,
		"start_shield": false, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 36.0, "max_speed": 44.0, "lane_speed": 16.0, "fov_add": 4.0, "price": 350, "motor_pitch": 1.06,
		"perk_id": "pdd_scholar", "perk_title": "Знаток ПДД", "perk_desc": "+35% ★ за верные ответы ПДД",
		"speed_rating": 0.54, "handling_rating": 0.72, "bonus_rating": 0.62,
		"extra_hp": 0, "star_mult": 1.0, "pdd_star_mult": 1.35, "turbo_rate": 1.0, "buff_dur_mult": 1.0,
		"start_shield": false, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 40.5, "max_speed": 49.0, "lane_speed": 17.5, "fov_add": 6.0, "price": 600, "motor_pitch": 1.15,
		"perk_id": "turbo_rush", "perk_title": "Турбо-драйв", "perk_desc": "Турбо заряжается на 35% быстрее",
		"speed_rating": 0.72, "handling_rating": 0.80, "bonus_rating": 0.58,
		"extra_hp": 0, "star_mult": 1.0, "pdd_star_mult": 1.0, "turbo_rate": 1.35, "buff_dur_mult": 1.0,
		"start_shield": false, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 44.5, "max_speed": 53.0, "lane_speed": 17.2, "fov_add": 7.5, "price": 900, "motor_pitch": 1.22,
		"perk_id": "steady_shield", "perk_title": "Защищённый старт", "perk_desc": "Энергощит на 10 с в начале заезда",
		"speed_rating": 0.74, "handling_rating": 0.76, "bonus_rating": 0.72,
		"extra_hp": 0, "star_mult": 1.0, "pdd_star_mult": 1.0, "turbo_rate": 1.0, "buff_dur_mult": 1.10,
		"start_shield": true, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 49.0, "max_speed": 57.5, "lane_speed": 18.5, "fov_add": 9.0, "price": 1250, "motor_pitch": 1.30,
		"perk_id": "reinforced", "perk_title": "Усиленный кузов", "perk_desc": "4 жизни вместо 3",
		"speed_rating": 0.82, "handling_rating": 0.82, "bonus_rating": 0.78,
		"extra_hp": 1, "star_mult": 1.0, "pdd_star_mult": 1.0, "turbo_rate": 1.0, "buff_dur_mult": 1.0,
		"start_shield": false, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 53.5, "max_speed": 62.0, "lane_speed": 19.2, "fov_add": 10.5, "price": 1700, "motor_pitch": 1.38,
		"perk_id": "heavy_ram", "perk_title": "Тяжёлый таран", "perk_desc": "Баффы и Турбо длятся на 40% дольше",
		"speed_rating": 0.90, "handling_rating": 0.86, "bonus_rating": 0.86,
		"extra_hp": 0, "star_mult": 1.0, "pdd_star_mult": 1.0, "turbo_rate": 1.0, "buff_dur_mult": 1.40,
		"start_shield": false, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 58.0, "max_speed": 68.0, "lane_speed": 21.5, "fov_add": 13.0, "price": 2500, "motor_pitch": 1.50,
		"perk_id": "cyber_core", "perk_title": "Кибер-ядро", "perk_desc": "Пассивный магнит (7 м) и +25% ★",
		"speed_rating": 1.0, "handling_rating": 1.0, "bonus_rating": 1.0,
		"extra_hp": 0, "star_mult": 1.25, "pdd_star_mult": 1.15, "turbo_rate": 1.20, "buff_dur_mult": 1.20,
		"start_shield": false, "passive_magnet_r": 7.0,
	},
]

## Traffic dimensions (exact half_width, half_length measured from GLBs)
const TRAFFIC_DIMS: Dictionary = {
	"hatch": Vector2(0.98, 1.87),
	"sedan": Vector2(1.02, 2.22),
	"coupe": Vector2(1.02, 2.27),
	"wagon": Vector2(1.02, 2.37),
	"suv": Vector2(1.07, 2.25),
	"pickup": Vector2(1.07, 2.42),
	"van": Vector2(1.09, 2.46),
	"bus": Vector2(1.16, 3.52),
	"truck": Vector2(1.12, 3.40),
	"tanker": Vector2(1.12, 3.40),
	"tractor": Vector2(0.94, 1.88),
	"motorcycle": Vector2(0.32, 1.02),
}

## Exact rear/front Z bounds (min_z, max_z) per traffic GLB so headlights & taillights sit flush!
const TRAFFIC_Z_BOUNDS: Dictionary = {
	"hatch": Vector2(-1.87, 1.87),
	"sedan": Vector2(-2.22, 2.22),
	"coupe": Vector2(-2.27, 2.27),
	"wagon": Vector2(-2.37, 2.37),
	"suv": Vector2(-2.25, 2.25),
	"pickup": Vector2(-2.42, 2.42),
	"van": Vector2(-2.45, 2.47),
	"bus": Vector2(-3.52, 3.52),
	"truck": Vector2(-3.64, 3.17),
	"tanker": Vector2(-3.64, 3.17),
	"tractor": Vector2(-1.83, 1.94),
	"motorcycle": Vector2(-1.00, 1.05),
}

const TRAFFIC_SPEEDS: Dictionary = {
	"hatch": Vector2(12.0, 17.5),
	"sedan": Vector2(13.0, 18.5),
	"coupe": Vector2(14.5, 19.5),
	"wagon": Vector2(12.0, 16.5),
	"suv": Vector2(12.5, 17.5),
	"pickup": Vector2(11.5, 16.0),
	"van": Vector2(10.0, 14.5),
	"bus": Vector2(8.5, 12.0),
	"truck": Vector2(8.0, 11.5),
	"tanker": Vector2(7.5, 11.0),
	"tractor": Vector2(6.5, 9.0),
	"motorcycle": Vector2(15.0, 20.5),
}

## Unlockable garage paint skins
const SKINS: Array[Dictionary] = [
	{"id": "pdd_blue", "name": "ПДД Синий", "color": "#0574F8", "price": 0, "leopard": false},
	{"id": "racing_red", "name": "Гоночный", "color": "#ED4621", "price": 0, "leopard": false},
	{"id": "neon_lime", "name": "Неон Лайм", "color": "#DFFF12", "price": 150, "leopard": false},
	{"id": "emerald", "name": "Изумруд", "color": "#2BC280", "price": 250, "leopard": false},
	{"id": "cyber_gold", "name": "Золотой", "color": "#FFA53C", "price": 400, "leopard": false},
	{"id": "hot_pink", "name": "Неон Пинк", "color": "#FF409A", "price": 500, "leopard": false},
	{"id": "stealth_black", "name": "Стелс", "color": "#222732", "price": 650, "leopard": false},
	{"id": "leopard", "name": "Леопард", "color": "#E6B84C", "price": 900, "leopard": true},
]

const BIOMES: Array[String] = ["summer", "autumn", "winter", "neon_rain"]

const BIOME_TITLES: Dictionary = {
	"summer": "СОЛНЕЧНЫЙ ГОРОД",
	"autumn": "ЗОЛОТАЯ ОСЕНЬ",
	"winter": "ЗИМНЯЯ ТРАССА",
	"neon_rain": "НОЧНОЙ НЕОН",
	"vice_city": "VICE CITY • ×2 ЗВЁЗД",
}

## Dynamic weather presets decoupled from long seasons (9 atmospheric states!)
const SEASON_WEATHERS: Dictionary = {
	"summer": ["clear", "golden_sunset", "summer_rain"],
	"autumn": ["leaves", "autumn_drizzle"],
	"winter": ["frost_sun", "blizzard"],
	"neon_rain": ["neon_clear", "neon_rain", "neon_mist"],
}

const WEATHER_CONFIG: Dictionary = {
	"clear": {"title_ru": "Ясная погода", "rain": 0.0, "snow": 0.0, "leaves": 0.0, "wetness": 0.0, "cloud_add": 0.0, "sun_mult": 1.0, "fog_begin_mult": 1.0, "fog_end_mult": 1.0, "zenith_tint": Color.WHITE, "horizon_tint": Color.WHITE, "tint_amt": 0.0, "headlights_min": 0.0},
	"golden_sunset": {"title_ru": "Золотой закат", "rain": 0.0, "snow": 0.0, "leaves": 0.0, "wetness": 0.0, "cloud_add": 0.14, "sun_mult": 0.92, "fog_begin_mult": 0.92, "fog_end_mult": 0.92, "zenith_tint": Color("#4C3870"), "horizon_tint": Color("#FFB07C"), "tint_amt": 0.55, "headlights_min": 0.35},
	"summer_rain": {"title_ru": "Летний ливень", "rain": 1.0, "snow": 0.0, "leaves": 0.0, "wetness": 0.72, "cloud_add": 0.36, "sun_mult": 0.68, "fog_begin_mult": 0.65, "fog_end_mult": 0.68, "zenith_tint": Color("#46556B"), "horizon_tint": Color("#8B9CAE"), "tint_amt": 0.62, "headlights_min": 0.65},
	"leaves": {"title_ru": "Осенний листопад", "rain": 0.0, "snow": 0.0, "leaves": 1.0, "wetness": 0.0, "cloud_add": 0.05, "sun_mult": 1.0, "fog_begin_mult": 1.0, "fog_end_mult": 1.0, "zenith_tint": Color.WHITE, "horizon_tint": Color.WHITE, "tint_amt": 0.0, "headlights_min": 0.12},
	"autumn_drizzle": {"title_ru": "Осенняя морось", "rain": 0.65, "snow": 0.0, "leaves": 0.45, "wetness": 0.65, "cloud_add": 0.28, "sun_mult": 0.72, "fog_begin_mult": 0.68, "fog_end_mult": 0.72, "zenith_tint": Color("#4B5563"), "horizon_tint": Color("#9BA2AA"), "tint_amt": 0.55, "headlights_min": 0.55},
	"frost_sun": {"title_ru": "Ясный мороз", "rain": 0.0, "snow": 0.35, "leaves": 0.0, "wetness": 0.0, "cloud_add": -0.22, "sun_mult": 1.12, "fog_begin_mult": 1.12, "fog_end_mult": 1.15, "zenith_tint": Color("#386CA8"), "horizon_tint": Color("#DDEBF8"), "tint_amt": 0.35, "headlights_min": 0.20},
	"blizzard": {"title_ru": "Зимняя метель", "rain": 0.0, "snow": 1.45, "leaves": 0.0, "wetness": 0.15, "cloud_add": 0.28, "sun_mult": 0.70, "fog_begin_mult": 0.48, "fog_end_mult": 0.52, "zenith_tint": Color("#64768A"), "horizon_tint": Color("#D2DCE6"), "tint_amt": 0.52, "headlights_min": 0.70},
	"neon_clear": {"title_ru": "Ясная ночь", "rain": 0.0, "snow": 0.0, "leaves": 0.0, "wetness": 0.25, "cloud_add": -0.25, "sun_mult": 1.05, "fog_begin_mult": 1.18, "fog_end_mult": 1.20, "zenith_tint": Color("#050A22"), "horizon_tint": Color("#20245C"), "tint_amt": 0.30, "headlights_min": 1.0},
	"neon_rain": {"title_ru": "Ночной ливень", "rain": 1.1, "snow": 0.0, "leaves": 0.0, "wetness": 0.85, "cloud_add": 0.12, "sun_mult": 0.92, "fog_begin_mult": 0.92, "fog_end_mult": 0.95, "zenith_tint": Color.WHITE, "horizon_tint": Color.WHITE, "tint_amt": 0.0, "headlights_min": 1.0},
	"neon_mist": {"title_ru": "Ночной туман", "rain": 0.35, "snow": 0.0, "leaves": 0.0, "wetness": 0.55, "cloud_add": 0.22, "sun_mult": 0.85, "fog_begin_mult": 0.55, "fog_end_mult": 0.62, "zenith_tint": Color("#14193A"), "horizon_tint": Color("#383E6B"), "tint_amt": 0.48, "headlights_min": 1.0},
}

const BIOME_CONFIG: Dictionary = {
	"summer": {
		"scenery_season": "summer",
		"zenith": Color("#165DB5"),
		"horizon": Color("#7BB4E4"),
		"cloud_coverage": 0.45,
		"sun_color": Color("#FFF6E8"),
		"sun_energy": 0.52,
		"ambient_color": Color("#FFFFFF"),
		"ambient_energy": 0.54,
		"fog_color": Color("#8AC0EA"),
		"fog_begin": 110.0,
		"fog_end": 280.0,
		"snow": 0.0,
		"curb_glow": 0.0,
		"curb_color": Color("#0574F8"),
		"headlights": 0.0,
		"tonemap_exposure": 1.0,
	},
	"autumn": {
		"scenery_season": "autumn",
		"zenith": Color("#335584"),
		"horizon": Color("#D8A473"),
		"cloud_coverage": 0.52,
		"sun_color": Color("#FFE3B8"),
		"sun_energy": 0.48,
		"ambient_color": Color("#FFF1DE"),
		"ambient_energy": 0.52,
		"fog_color": Color("#D4AC86"),
		"fog_begin": 105.0,
		"fog_end": 260.0,
		"snow": 0.0,
		"curb_glow": 0.0,
		"curb_color": Color("#FFA53C"),
		"headlights": 0.12,
		"tonemap_exposure": 1.0,
	},
	"winter": {
		"scenery_season": "winter",
		"zenith": Color("#4E729E"),
		"horizon": Color("#C2D2E0"),
		"cloud_coverage": 0.66,
		"sun_color": Color("#EAF1FA"),
		"sun_energy": 0.44,
		"ambient_color": Color("#E4EEF8"),
		"ambient_energy": 0.56,
		"fog_color": Color("#C6D5E2"),
		"fog_begin": 95.0,
		"fog_end": 240.0,
		"snow": 1.0,
		"curb_glow": 0.0,
		"curb_color": Color("#5EC8FF"),
		"headlights": 0.25,
		"tonemap_exposure": 1.0,
	},
	"neon_rain": {
		"scenery_season": "summer",
		"zenith": Color("#06091A"),
		"horizon": Color("#1B1848"),
		"cloud_coverage": 0.72,
		"sun_color": Color("#6E98FF"),
		"sun_energy": 0.36,
		"ambient_color": Color("#2E346E"),
		"ambient_energy": 0.50,
		"fog_color": Color("#11132B"),
		"fog_begin": 95.0,
		"fog_end": 270.0,
		"snow": 0.0,
		"curb_glow": 1.0,
		"curb_color": Color("#00F0FF"),
		"headlights": 1.0,
		"tonemap_exposure": 1.08,
	},
	"vice_city": {
		"scenery_season": "summer",
		"zenith": Color("#23144F"),
		"horizon": Color("#FFA86B"),
		"mid_sky": Color("#F05A98"),
		"cloud_coverage": 0.44,
		"sun_color": Color("#FFC88A"),
		"sun_energy": 0.58,
		"ambient_color": Color("#FFE0EC"),
		"ambient_energy": 0.52,
		"fog_color": Color("#E8929E"),
		"fog_begin": 125.0,
		"fog_end": 340.0,
		"snow": 0.0,
		"curb_glow": 1.0,
		"curb_color": Color("#00F0E0"),
		"curb_color_alt": Color("#FF4FA3"),
		"headlights": 0.45,
		"tonemap_exposure": 1.02,
		"vice_sun": 1.0,
		"vice_sand": 1.0,
	},
}

const FONT_REGULAR := "res://fonts/Onest-Regular.ttf"
const FONT_MEDIUM := "res://fonts/Onest-Medium.ttf"
const FONT_SEMIBOLD := "res://fonts/Onest-SemiBold.ttf"
const FONT_BOLD := "res://fonts/Onest-Bold.ttf"
const FONT_EXTRABOLD := "res://fonts/Onest-ExtraBold.ttf"


static func lane_x(index: int) -> float:
	return LANE_X[clampi(index, 0, LANE_COUNT - 1)]


static func get_skin(skin_id: String) -> Dictionary:
	for s: Dictionary in SKINS:
		if s.id == skin_id:
			return s
	return SKINS[0]


static func get_car_id(tier: int) -> String:
	return CAR_TIERS[clampi(tier, 0, CAR_TIERS.size() - 1)]


static func get_car_name(tier: int) -> String:
	var cid := get_car_id(tier)
	return String(CAR_NAMES.get(cid, cid))


static func get_car_dims(tier: int) -> Vector2:
	var cid := get_car_id(tier)
	return CAR_DIMS.get(cid, Vector2(0.9, 2.0))


static func get_car_stats(tier: int) -> Dictionary:
	return CAR_STATS[clampi(tier, 0, CAR_STATS.size() - 1)]


static func gate_color(index: int) -> Color:
	return GATE_COLORS[posmod(index, GATE_COLORS.size())]


static func rank_name(rank: Dictionary) -> String:
	return Ui.t("driveRank" + String(rank.id).capitalize())


static func branch_name(branch_id: String) -> String:
	return Ui.t({"express": "driveExpress", "star_lane": "driveStarLane"}.get(branch_id, "driveDetour"))


static func vice_name(scenario: String) -> String:
	return Ui.t({"slalom": "driveSlalom", "chase": "driveChase"}.get(scenario, "driveFestival"))


static func get_rank_index(total_score: int) -> int:
	var idx := 0
	for i in DRIVER_RANKS.size():
		if total_score >= int(DRIVER_RANKS[i].min_score):
			idx = i
	return idx


static func get_rank(total_score: int) -> Dictionary:
	return DRIVER_RANKS[get_rank_index(total_score)]


static func get_next_rank(total_score: int) -> Dictionary:
	var idx := get_rank_index(total_score)
	if idx + 1 < DRIVER_RANKS.size():
		return DRIVER_RANKS[idx + 1]
	return {}


static func get_tuning_spec(key: String) -> Dictionary:
	for s: Dictionary in TUNING_SPECS:
		if String(s.key) == key:
			return s
	return {}


static func get_drive_level_title(level: int) -> String:
	return Ui.t(DRIVE_LEVEL_TITLES[clampi(level - 1, 0, DRIVE_LEVEL_TITLES.size() - 1)])


static func get_drive_level_mult(level: int) -> float:
	return DRIVE_LEVEL_MULTS[clampi(level - 1, 0, DRIVE_LEVEL_MULTS.size() - 1)]


static func get_pdd_mastery_mult(streak: int) -> float:
	return PDD_MASTERY_MULTS[clampi(streak, 0, PDD_MASTERY_MULTS.size() - 1)]
