extends Node

const SAVE_PATH := "user://pdd_road_save.json"
var _legacy_path := SAVE_PATH
var _save_path := SAVE_PATH

var best_score: int = 0
var total_score: int = 0
var claimed_rank_idx: int = 0
var best_distance: int = 0
var total_coins: int = 0
var unlocked_skins: Array[String] = ["pdd_blue", "racing_red"]
var selected_skin: String = "pdd_blue"
var unlocked_cars: Array[int] = [0]
var selected_car_tier: int = 0
var tuning: Dictionary = {"engine": 0, "handling": 0, "luck": 0}
var active_missions: Array = []
var completed_missions_count: int = 0
var seen_hints: Array[String] = []
var selected_mode: String = "classic"
var vice_city_unlocked: bool = false
var sound_enabled: bool = true
var voice_enabled: bool = true
var total_correct: int = 0
var total_answered: int = 0
var mistake_ids: Array[String] = []

var _is_headless := false
var _loaded := false
var _dirty := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_is_headless = DisplayServer.get_name() == "headless"


func ensure_loaded(args: Array = []) -> void:
	# iOS can keep this autoload alive when the next player signs in.
	var path := Host.profile_path(_legacy_path, args)
	if _loaded and not path.is_empty() and path == _save_path: return
	if _loaded: flush_if_dirty()
	_save_path = path
	_dirty = false
	_loaded = true
	if path.is_empty():
		_apply_save({})
		return
	if path != _legacy_path and not FileAccess.file_exists(path) and _import_legacy_garage(): return
	load_data(path)


func _import_legacy_garage() -> bool:
	# The old device save has no verified owner. Preserve the first player's
	# purchases once, never import their answer history or record by guesswork.
	if not FileAccess.file_exists(_legacy_path): return false
	var claim := _legacy_path + ".garage-claim"
	var owner := _save_path.get_file()
	if FileAccess.file_exists(claim) and FileAccess.get_file_as_string(claim) != owner: return false
	var old = JSON.parse_string(FileAccess.get_file_as_string(_legacy_path))
	if not old is Dictionary: return false
	# Claim first. If writing the new save fails, only this same profile can retry.
	if not FileAccess.file_exists(claim):
		var marker := FileAccess.open(claim + ".tmp", FileAccess.WRITE)
		if marker == null: return false
		marker.store_string(owner)
		marker.flush()
		var ok := marker.get_error() == OK
		marker.close()
		if not ok or DirAccess.rename_absolute(claim + ".tmp", claim) != OK: return false
	var garage := {}
	for key in ["unlocked_skins", "unlocked_cars", "selected_skin", "selected_car_tier", "tuning", "total_coins", "vice_city_unlocked"]:
		if old.has(key): garage[key] = old[key]
	_apply_save(garage)
	_dirty = not save_data()
	return true


func load_data(path := "") -> void:
	if path.is_empty(): path = _save_path
	var data = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	_apply_save(data if data is Dictionary else {})


func _apply_save(d: Dictionary) -> void:
	best_score = int(d.get("best_score", 0))
	total_score = int(d.get("total_score", best_score))
	claimed_rank_idx = clampi(int(d.get("claimed_rank_idx", GameConfig.get_rank_index(total_score))), 0, GameConfig.DRIVER_RANKS.size() - 1)
	best_distance = int(d.get("best_distance", 0))
	total_coins = int(d.get("total_coins", 0))
	selected_skin = String(d.get("selected_skin", "pdd_blue"))
	selected_car_tier = clampi(int(d.get("selected_car_tier", 0)), 0, GameConfig.CAR_TIERS.size() - 1)
	selected_mode = String(d.get("selected_mode", "classic"))
	if not (selected_mode in ["classic", "exam"]):
		selected_mode = "classic"
	vice_city_unlocked = bool(d.get("vice_city_unlocked", false))
	sound_enabled = bool(d.get("sound_enabled", true))
	voice_enabled = bool(d.get("voice_enabled", true))
	total_correct = int(d.get("total_correct", 0))
	total_answered = int(d.get("total_answered", 0))
	completed_missions_count = int(d.get("completed_missions_count", 0))
	mistake_ids.clear()
	var mk_arr = d.get("mistake_ids", [])
	if mk_arr is Array:
		for mk in mk_arr:
			var mks := String(mk)
			if not mks.is_empty() and not mistake_ids.has(mks) and mistake_ids.size() < 40:
				mistake_ids.append(mks)

	tuning = {"engine": 0, "handling": 0, "luck": 0}
	var t_raw = d.get("tuning", {})
	if t_raw is Dictionary:
		for k in ["engine", "handling", "luck"]:
			tuning[k] = clampi(int(t_raw.get(k, 0)), 0, GameConfig.TUNING_MAX_LEVEL)

	unlocked_skins.clear()
	var arr = d.get("unlocked_skins", ["pdd_blue", "racing_red"])
	if arr is Array:
		for item in arr:
			var s := String(item)
			if not unlocked_skins.has(s):
				unlocked_skins.append(s)
	if not unlocked_skins.has("pdd_blue"):
		unlocked_skins.append("pdd_blue")
	if not unlocked_skins.has("racing_red"):
		unlocked_skins.append("racing_red")
	if not unlocked_skins.has(selected_skin):
		selected_skin = "pdd_blue"

	unlocked_cars.clear()
	var c_arr = d.get("unlocked_cars", [0])
	if c_arr is Array:
		for ci in c_arr:
			var t := clampi(int(ci), 0, GameConfig.CAR_TIERS.size() - 1)
			if not unlocked_cars.has(t):
				unlocked_cars.append(t)
	if not unlocked_cars.has(0):
		unlocked_cars.append(0)
	if not unlocked_cars.has(selected_car_tier):
		selected_car_tier = 0

	seen_hints.clear()
	var h_arr = d.get("seen_hints", [])
	if h_arr is Array:
		for hi in h_arr:
			var hs := String(hi)
			if not hs.is_empty() and not seen_hints.has(hs):
				seen_hints.append(hs)

	active_missions.clear()
	var m_arr = d.get("active_missions", [])
	if m_arr is Array:
		for mi in m_arr:
			if mi is Dictionary and mi.has("id") and mi.has("type") and mi.has("target"):
				active_missions.append({
					"id": String(mi.get("id", "")),
					"type": String(mi.get("type", "")),
					"title": String(mi.get("title", "")),
					"target": maxi(1, int(mi.get("target", 1))),
					"progress": maxi(0, int(mi.get("progress", 0))),
					"reward": maxi(10, int(mi.get("reward", 40))),
					"completed": bool(mi.get("completed", false)),
				})
	ensure_missions()


func save_data(path := "") -> bool:
	if path.is_empty(): path = _save_path
	if path.is_empty(): return false
	var payload := {
		"best_score": best_score,
		"total_score": total_score,
		"claimed_rank_idx": claimed_rank_idx,
		"best_distance": best_distance,
		"total_coins": total_coins,
		"unlocked_skins": unlocked_skins,
		"selected_skin": selected_skin,
		"unlocked_cars": unlocked_cars,
		"selected_car_tier": selected_car_tier,
		"tuning": tuning,
		"active_missions": active_missions,
		"completed_missions_count": completed_missions_count,
		"seen_hints": seen_hints,
		"selected_mode": selected_mode,
		"vice_city_unlocked": vice_city_unlocked,
		"sound_enabled": sound_enabled,
		"voice_enabled": voice_enabled,
		"total_correct": total_correct,
		"total_answered": total_answered,
		"mistake_ids": mistake_ids,
	}
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok or DirAccess.rename_absolute(path + ".tmp", path) != OK: return false
	_dirty = false
	return true


func flush_if_dirty() -> void:
	if _dirty: save_data()


func is_skin_unlocked(skin_id: String) -> bool:
	return unlocked_skins.has(skin_id)


func record_mistake(qid: String) -> void:
	if qid.is_empty():
		return
	if mistake_ids.has(qid):
		return
	mistake_ids.append(qid)
	while mistake_ids.size() > 40:
		mistake_ids.pop_front()
	save_data()


func clear_mistake(qid: String) -> void:
	if qid.is_empty() or not mistake_ids.has(qid):
		return
	mistake_ids.erase(qid)
	save_data()


func buy_or_select_skin(skin_id: String) -> bool:
	var skin := GameConfig.get_skin(skin_id)
	if skin.is_empty():
		return false
	if is_skin_unlocked(skin_id):
		selected_skin = skin_id
		save_data()
		return true
	var price := int(skin.get("price", 0))
	if total_coins >= price:
		total_coins -= price
		unlocked_skins.append(skin_id)
		selected_skin = skin_id
		save_data()
		return true
	return false


func record_run_detailed(score: int, distance_m: int, stars_road: int, correct_cnt: int, answered_cnt: int, extra_bonus_stars: int = 0) -> Dictionary:
	var safe_score := maxi(0, score)
	var is_new_record := safe_score > best_score
	if is_new_record:
		best_score = safe_score
	if distance_m > best_distance:
		best_distance = distance_m

	var old_rank_idx := GameConfig.get_rank_index(total_score)
	total_score += safe_score
	var new_rank_idx := GameConfig.get_rank_index(total_score)
	var rank_up_stars := 0
	if new_rank_idx > claimed_rank_idx:
		for r in range(claimed_rank_idx + 1, new_rank_idx + 1):
			rank_up_stars += int(GameConfig.DRIVER_RANKS[r].reward_stars)
		claimed_rank_idx = new_rank_idx

	var safe_stars_road := maxi(0, stars_road)
	var stars_from_score := int(safe_score / GameConfig.SCORE_PER_BONUS_STAR)
	var safe_extra := maxi(0, extra_bonus_stars)
	var total_stars_gained := safe_stars_road + stars_from_score + rank_up_stars + safe_extra

	total_coins += total_stars_gained
	total_correct += maxi(0, correct_cnt)
	total_answered += maxi(0, answered_cnt)
	save_data()

	var new_rank := GameConfig.get_rank(total_score)
	return {
		"is_new_record": is_new_record,
		"stars_road": safe_stars_road,
		"stars_from_score": stars_from_score,
		"rank_up_stars": rank_up_stars,
		"extra_bonus_stars": safe_extra,
		"total_stars_gained": total_stars_gained,
		"old_rank_idx": old_rank_idx,
		"new_rank_idx": new_rank_idx,
		"new_rank_title": String(new_rank.get("title", "Новичок")),
		"total_score": total_score,
	}


func record_run(score: int, distance_m: int, coins_earned: int, correct_cnt: int, answered_cnt: int) -> bool:
	var res := record_run_detailed(score, distance_m, coins_earned, correct_cnt, answered_cnt, 0)
	return bool(res.is_new_record)


func get_active_skin() -> Dictionary:
	return GameConfig.get_skin(selected_skin)


func add_coins(amount: int) -> void:
	total_coins = maxi(0, total_coins + amount)
	save_data()


func unlock_all_skins() -> void:
	for s: Dictionary in GameConfig.SKINS:
		var sid := String(s.id)
		if not unlocked_skins.has(sid):
			unlocked_skins.append(sid)
	save_data()


func is_car_unlocked(tier: int) -> bool:
	return unlocked_cars.has(clampi(tier, 0, GameConfig.CAR_TIERS.size() - 1))


func is_car_rank_met(tier: int) -> bool:
	var stats := GameConfig.get_car_stats(tier)
	var req := int(stats.get("required_rank_idx", clampi(tier, 0, GameConfig.DRIVER_RANKS.size() - 1)))
	return GameConfig.get_rank_index(total_score) >= req


func buy_or_select_car(tier: int) -> bool:
	var t := clampi(tier, 0, GameConfig.CAR_TIERS.size() - 1)
	if is_car_unlocked(t):
		selected_car_tier = t
		save_data()
		return true
	if not is_car_rank_met(t):
		return false
	var stats := GameConfig.get_car_stats(t)
	var price := int(stats.get("price", 0))
	if total_coins >= price:
		total_coins -= price
		unlocked_cars.append(t)
		selected_car_tier = t
		save_data()
		return true
	return false


func unlock_all_cars() -> void:
	for i in GameConfig.CAR_TIERS.size():
		if not unlocked_cars.has(i):
			unlocked_cars.append(i)
	save_data()


func get_tuning_level(key: String) -> int:
	return clampi(int(tuning.get(key, 0)), 0, GameConfig.TUNING_MAX_LEVEL)


func get_tuning_price(key: String) -> int:
	var spec := GameConfig.get_tuning_spec(key)
	if spec.is_empty():
		return -1
	var lvl := get_tuning_level(key)
	var prices: Array = spec.get("prices", [])
	if lvl >= prices.size():
		return -1
	return int(prices[lvl])


func buy_tuning(key: String) -> bool:
	var price := get_tuning_price(key)
	if price < 0 or total_coins < price:
		return false
	total_coins -= price
	tuning[key] = get_tuning_level(key) + 1
	save_data()
	return true


func can_afford_anything_in_garage() -> bool:
	for i in GameConfig.CAR_TIERS.size():
		if not is_car_unlocked(i) and is_car_rank_met(i) and total_coins >= int(GameConfig.get_car_stats(i).get("price", 999999)):
			return true
	for s: Dictionary in GameConfig.SKINS:
		if not is_skin_unlocked(String(s.id)) and total_coins >= int(s.get("price", 999999)):
			return true
	for spec: Dictionary in GameConfig.TUNING_SPECS:
		var p := get_tuning_price(String(spec.key))
		if p >= 0 and total_coins >= p:
			return true
	return false


func _pick_new_mission(exclude_types: Array[String], exclude_ids: Array[String]) -> Dictionary:
	var candidates: Array[Dictionary] = []
	for tpl: Dictionary in GameConfig.MISSION_POOL:
		if not exclude_ids.has(String(tpl.id)) and not exclude_types.has(String(tpl.type)):
			candidates.append(tpl)
	if candidates.is_empty():
		for tpl: Dictionary in GameConfig.MISSION_POOL:
			if not exclude_ids.has(String(tpl.id)):
				candidates.append(tpl)
	if candidates.is_empty():
		candidates = GameConfig.MISSION_POOL.duplicate()
	var pick: Dictionary = candidates[_rng.randi() % candidates.size()]
	return {
		"id": String(pick.id),
		"type": String(pick.type),
		"title": String(pick.title),
		"target": int(pick.target),
		"progress": 0,
		"reward": int(pick.reward),
		"completed": false,
	}


func ensure_missions() -> void:
	while active_missions.size() > 3:
		active_missions.pop_back()
	while active_missions.size() < 3:
		var ex_types: Array[String] = []
		var ex_ids: Array[String] = []
		for m in active_missions:
			if m is Dictionary:
				ex_types.append(String(m.get("type", "")))
				ex_ids.append(String(m.get("id", "")))
		active_missions.append(_pick_new_mission(ex_types, ex_ids))


func advance_missions(event_type: String, amount: int = 1) -> Array[Dictionary]:
	ensure_missions()
	var just_completed: Array[Dictionary] = []
	if amount <= 0:
		return just_completed
	var changed := false
	for m in active_missions:
		if not (m is Dictionary):
			continue
		if bool(m.get("completed", false)):
			continue
		if String(m.get("type", "")) == event_type:
			var target := maxi(1, int(m.get("target", 1)))
			m["progress"] = mini(target, int(m.get("progress", 0)) + amount)
			changed = true
			if int(m["progress"]) >= target:
				m["completed"] = true
				var reward := int(m.get("reward", 40))
				total_coins += reward
				completed_missions_count += 1
				just_completed.append(m.duplicate())
	if not just_completed.is_empty():
		save_data()
	elif changed:
		_dirty = true
	return just_completed


func has_completed_missions() -> bool:
	for m in active_missions:
		if m is Dictionary and bool(m.get("completed", false)):
			return true
	return false


func refresh_completed_missions() -> int:
	var replaced := 0
	for i in active_missions.size():
		var m = active_missions[i]
		if m is Dictionary and bool(m.get("completed", false)):
			var ex_types: Array[String] = []
			var ex_ids: Array[String] = []
			for j in active_missions.size():
				if j == i:
					continue
				var other = active_missions[j]
				if other is Dictionary:
					ex_types.append(String(other.get("type", "")))
					ex_ids.append(String(other.get("id", "")))
			active_missions[i] = _pick_new_mission(ex_types, ex_ids)
			replaced += 1
	if replaced > 0:
		save_data()
	return replaced


func mark_hint_seen(hint_id: String) -> bool:
	if hint_id.is_empty() or seen_hints.has(hint_id):
		return false
	seen_hints.append(hint_id)
	if not _is_headless:
		save_data()
	return true


func set_selected_mode(mode_id: String) -> void:
	if mode_id in ["classic", "exam"]:
		selected_mode = mode_id
		save_data()


func unlock_vice_city() -> void:
	if not vice_city_unlocked:
		vice_city_unlocked = true
		save_data()


func reset_progress() -> void:
	best_score = 0
	total_score = 0
	claimed_rank_idx = 0
	best_distance = 0
	total_coins = 0
	unlocked_skins = ["pdd_blue", "racing_red"]
	selected_skin = "pdd_blue"
	unlocked_cars = [0]
	selected_car_tier = 0
	tuning = {"engine": 0, "handling": 0, "luck": 0}
	active_missions.clear()
	completed_missions_count = 0
	seen_hints.clear()
	selected_mode = "classic"
	vice_city_unlocked = false
	total_correct = 0
	total_answered = 0
	mistake_ids.clear()
	ensure_missions()
	save_data()
