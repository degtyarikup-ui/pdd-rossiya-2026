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
const SCORE_PER_BONUS_STAR := 450
const EXAM_QUESTIONS_TARGET := 10
const DRIVE_LEVEL_MAX := 6
const DRIVE_LEVEL_TITLES: Array[String] = ["driveStart", "drivePace", "gamesDriveTitle", "driveBoost", "drivePro", "driveLegend"]
const DRIVE_LEVEL_MULTS: Array[float] = [1.0, 1.25, 1.5, 1.75, 2.0, 2.5]
const PDD_MASTERY_MULTS: Array[float] = [1.0, 1.25, 1.5, 1.8, 2.1, 2.5]
const TUNING_MAX_LEVEL := 5

## Driver ranks (links Score trophies to progression, car unlocks & Star rewards!)
const DRIVER_RANKS: Array[Dictionary] = [
	{"id": "novice", "title": "Новичок", "min_score": 0, "reward_stars": 0, "color": "#8E96A8"},
	{"id": "cadet", "title": "Курсант", "min_score": 4000, "reward_stars": 40, "color": "#0574F8"},
	{"id": "driver", "title": "Водитель", "min_score": 12000, "reward_stars": 60, "color": "#0097A7"},
	{"id": "experienced", "title": "Опытный", "min_score": 26000, "reward_stars": 85, "color": "#2BC280"},
	{"id": "pro", "title": "Профи", "min_score": 48000, "reward_stars": 110, "color": "#5856D6"},
	{"id": "instructor", "title": "Инструктор", "min_score": 80000, "reward_stars": 150, "color": "#FFA53C"},
	{"id": "expert", "title": "Эксперт ПДД", "min_score": 125000, "reward_stars": 200, "color": "#ED4621"},
	{"id": "master", "title": "Мастер ПДД", "min_score": 185000, "reward_stars": 300, "color": "#D81B60"},
]

## Global garage tuning upgrades (3 tracks × 5 levels)
const TUNING_SPECS: Array[Dictionary] = [
	{
		"key": "engine",
		"title": "Двигатель",
		"desc": "+2.5% скорость и +10% время Турбо за ур.",
		"prices": [180, 360, 620, 980, 1450],
		"color": "#ED4621",
	},
	{
		"key": "handling",
		"title": "Подвеска",
		"desc": "+7% руль, точнее тормоз, −10% занос",
		"prices": [160, 320, 560, 880, 1300],
		"color": "#0574F8",
	},
	{
		"key": "luck",
		"title": "Бонусы",
		"desc": "+6% звёзд и +12% длительность баффов",
		"prices": [220, 440, 760, 1180, 1700],
		"color": "#FFA53C",
	},
]

## Game modes (Vice City is a pure bonus level triggered by streak/portal)
const GAME_MODES := {
	"classic": {"title": "driveFree", "hint": "driveFreeHint", "icon": 0xf0377},
	"exam": {"title": "driveExam", "hint": "driveExamHint", "icon": 0xf012e},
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
	{"id": "stars_30", "type": "collect_stars", "title": "Соберите 30 ★ на трассе", "target": 30, "reward": 25},
	{"id": "stars_75", "type": "collect_stars", "title": "Соберите 75 ★ на трассе", "target": 75, "reward": 45},
	{"id": "ans_3", "type": "answer_correct", "title": "Ответьте верно на 3 вопроса", "target": 3, "reward": 30},
	{"id": "ans_7", "type": "answer_correct", "title": "Ответьте верно на 7 вопросов", "target": 7, "reward": 55},
	{"id": "near_3", "type": "near_miss", "title": "3 близких обгона", "target": 3, "reward": 25},
	{"id": "near_6", "type": "near_miss", "title": "6 близких обгонов", "target": 6, "reward": 40},
	{"id": "cam_2", "type": "speed_camera", "title": "Пройдите 2 камеры скорости", "target": 2, "reward": 35},
	{"id": "emerg_2", "type": "yield_emergency", "title": "Уступите спецтранспорту 2 раза", "target": 2, "reward": 35},
	{"id": "green_2", "type": "green_wave", "title": "2 зелёных светофора подряд", "target": 2, "reward": 30},
	{"id": "turbo_2", "type": "use_turbo", "title": "Активируйте Турбо 2 раза", "target": 2, "reward": 25},
	{"id": "dist_1500", "type": "distance_run", "title": "Проедьте 1500 м за все заезды", "target": 1500, "reward": 30},
	{"id": "dist_3500", "type": "distance_run", "title": "Проедьте 3500 м за все заезды", "target": 3500, "reward": 50},
	{"id": "fork_2", "type": "fork_choose", "title": "Выберите путь на 2 развилках", "target": 2, "reward": 25},
	{"id": "bus_2", "type": "bus_lane_clean", "title": "2 раза не заезжайте на полосу А", "target": 2, "reward": 30},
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

## Balanced arcade speed, handling, camera FOV, motor pitch, rank requirement, unlock price & unique perks per car (0..7)
const CAR_STATS: Array[Dictionary] = [
	{
		"base_speed": 27.0, "max_speed": 33.0, "lane_speed": 14.0, "fov_add": 0.0, "price": 0, "required_rank_idx": 0, "motor_pitch": 0.90, "engine_profile": "compact",
		"perk_id": "nimble", "perk_title": "Ловкий старт", "perk_desc": "+15% заряд Турбо, манёвренный руль",
		"speed_rating": 0.34, "handling_rating": 0.62, "bonus_rating": 0.30,
		"extra_hp": 0, "star_mult": 1.0, "pdd_star_mult": 1.0, "turbo_rate": 1.15, "buff_dur_mult": 1.0,
		"start_shield": false, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 29.5, "max_speed": 35.5, "lane_speed": 14.8, "fov_add": 1.5, "price": 250, "required_rank_idx": 1, "motor_pitch": 0.98, "engine_profile": "compact",
		"perk_id": "city_star", "perk_title": "Городской бонус", "perk_desc": "+20% ★ за звёзды на трассе",
		"speed_rating": 0.44, "handling_rating": 0.68, "bonus_rating": 0.48,
		"extra_hp": 0, "star_mult": 1.20, "pdd_star_mult": 1.0, "turbo_rate": 1.0, "buff_dur_mult": 1.0,
		"start_shield": false, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 32.0, "max_speed": 38.5, "lane_speed": 15.8, "fov_add": 3.0, "price": 600, "required_rank_idx": 2, "motor_pitch": 1.06, "engine_profile": "sedan",
		"perk_id": "pdd_scholar", "perk_title": "Знаток ПДД", "perk_desc": "+35% ★ за верные ответы ПДД",
		"speed_rating": 0.54, "handling_rating": 0.72, "bonus_rating": 0.62,
		"extra_hp": 0, "star_mult": 1.0, "pdd_star_mult": 1.35, "turbo_rate": 1.0, "buff_dur_mult": 1.0,
		"start_shield": false, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 35.0, "max_speed": 41.5, "lane_speed": 17.0, "fov_add": 4.5, "price": 1100, "required_rank_idx": 3, "motor_pitch": 1.16, "engine_profile": "sedan",
		"perk_id": "turbo_rush", "perk_title": "Турбо-драйв", "perk_desc": "Турбо заряжается на 35% быстрее",
		"speed_rating": 0.72, "handling_rating": 0.80, "bonus_rating": 0.58,
		"extra_hp": 0, "star_mult": 1.0, "pdd_star_mult": 1.0, "turbo_rate": 1.35, "buff_dur_mult": 1.0,
		"start_shield": false, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 37.5, "max_speed": 44.0, "lane_speed": 17.2, "fov_add": 6.0, "price": 1750, "required_rank_idx": 4, "motor_pitch": 1.04, "engine_profile": "sedan",
		"perk_id": "steady_shield", "perk_title": "Защищённый старт", "perk_desc": "Энергощит на 10 с в начале заезда",
		"speed_rating": 0.74, "handling_rating": 0.76, "bonus_rating": 0.72,
		"extra_hp": 0, "star_mult": 1.0, "pdd_star_mult": 1.0, "turbo_rate": 1.0, "buff_dur_mult": 1.10,
		"start_shield": true, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 40.0, "max_speed": 46.5, "lane_speed": 18.2, "fov_add": 7.5, "price": 2500, "required_rank_idx": 5, "motor_pitch": 0.90, "engine_profile": "truck",
		"perk_id": "reinforced", "perk_title": "Усиленный кузов", "perk_desc": "4 жизни вместо 3",
		"speed_rating": 0.82, "handling_rating": 0.82, "bonus_rating": 0.78,
		"extra_hp": 1, "star_mult": 1.0, "pdd_star_mult": 1.0, "turbo_rate": 1.0, "buff_dur_mult": 1.0,
		"start_shield": false, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 43.0, "max_speed": 49.5, "lane_speed": 19.0, "fov_add": 9.0, "price": 3400, "required_rank_idx": 6, "motor_pitch": 0.84, "engine_profile": "truck",
		"perk_id": "heavy_ram", "perk_title": "Тяжёлый таран", "perk_desc": "Баффы и Турбо длятся на 40% дольше",
		"speed_rating": 0.90, "handling_rating": 0.86, "bonus_rating": 0.86,
		"extra_hp": 0, "star_mult": 1.0, "pdd_star_mult": 1.0, "turbo_rate": 1.0, "buff_dur_mult": 1.40,
		"start_shield": false, "passive_magnet_r": 0.0,
	},
	{
		"base_speed": 46.0, "max_speed": 52.5, "lane_speed": 21.0, "fov_add": 11.0, "price": 4800, "required_rank_idx": 7, "motor_pitch": 1.35, "engine_profile": "electric",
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
	{"id": "neon_lime", "name": "Неон Лайм", "color": "#DFFF12", "price": 300, "leopard": false},
	{"id": "emerald", "name": "Изумруд", "color": "#2BC280", "price": 450, "leopard": false},
	{"id": "cyber_gold", "name": "Золотой", "color": "#FFA53C", "price": 700, "leopard": false},
	{"id": "hot_pink", "name": "Неон Пинк", "color": "#FF409A", "price": 950, "leopard": false},
	{"id": "stealth_black", "name": "Стелс", "color": "#222732", "price": 1300, "leopard": false},
	{"id": "leopard", "name": "Леопард", "color": "#E6B84C", "price": 1800, "leopard": true},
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
	"golden_sunset": {"title_ru": "Золотой закат", "rain": 0.0, "snow": 0.0, "leaves": 0.0, "wetness": 0.0, "cloud_add": 0.14, "sun_mult": 0.92, "fog_begin_mult": 0.92, "fog_end_mult": 0.92, "zenith_tint": Color("#5A518C"), "horizon_tint": Color("#FFAA72"), "tint_amt": 0.84, "headlights_min": 0.35},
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
		"zenith": Color("#2361A0"),
		"horizon": Color("#CFEBF4"),
		"cloud_coverage": 0.45,
		"sun_color": Color("#FFF0D7"),
		"sun_energy": 0.51,
		"ambient_color": Color("#C4DAF6"),
		"ambient_energy": 0.61,
		"fog_color": Color("#BEDAEA"),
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
		"zenith": Color("#4B76AF"),
		"horizon": Color("#FFE0AF"),
		"cloud_coverage": 0.52,
		"sun_color": Color("#FFE3B8"),
		"sun_energy": 0.48,
		"ambient_color": Color("#D6DEEB"),
		"ambient_energy": 0.52,
		"fog_color": Color("#E9CFAE"),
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
		"zenith": Color("#487AB6"),
		"horizon": Color("#DAEFFB"),
		"cloud_coverage": 0.66,
		"sun_color": Color("#EAF1FA"),
		"sun_energy": 0.44,
		"ambient_color": Color("#E4EEF8"),
		"ambient_energy": 0.56,
		"fog_color": Color("#C4DBF0"),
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
		"zenith": Color("#0C1234"),
		"horizon": Color("#514476"),
		"cloud_coverage": 0.72,
		"sun_color": Color("#89AEF5"),
		"sun_energy": 0.36,
		"ambient_color": Color("#829ACC"),
		"ambient_energy": 0.54,
		"fog_color": Color("#34396B"),
		"fog_begin": 95.0,
		"fog_end": 270.0,
		"snow": 0.0,
		"curb_glow": 1.0,
		"curb_color": Color("#52B3DE"),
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
		"ambient_color": Color("#D9CCEF"),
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
