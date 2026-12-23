## Two recordings per vehicle. Native stream players do all sample-rate work.
extends RefCounted

const ROAD_BUS := &"DriveRoad"
const PASS_LEFT := &"DrivePassLeft"
const PASS_RIGHT := &"DrivePassRight"
const PREVIEW_SEC := 1.45
const SURFACES := ["rolling", "wind", "rain", "bridge", "rotor", "flat"]
# Shift points in m/s. The last gear is open-ended.
const UPSHIFT := [14.0, 24.0, 36.0, 51.0, 69.0]
const DOWN_SHIFT_RATIO := 0.78

var car_id := "mini"
var speed := 0.0
var braking := false
var airborne := false
var boost := false
var flat_tire := false
var rain := 0.0
var bridge := false
var tunnel := false
var chase := false

var _takes: Dictionary[String, AudioStreamOggVorbis] = {}
var _layers: Dictionary[String, AudioStreamPlayer] = {}
var _room: AudioEffectReverb
var _current_car := ""
var _gear := 0
var _speed := 0.0
var _pitch := 1.0
var _load := 0.0
var _shift_left := 0.0
var _in_tunnel := 0.0
var _preview_left := 0.0


static func _bus(bus_name: StringName, send: StringName) -> int:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		index = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, send)
	return index


func setup(host: Node) -> void:
	var bus := _bus(ROAD_BUS, &"Master")
	if AudioServer.get_bus_effect_count(bus) == 0:
		_room = AudioEffectReverb.new()
		_room.room_size = 0.47
		_room.damping = 0.69
		_room.predelay_msec = 32.0
		_room.dry = 1.0
		_room.wet = 0.0
		AudioServer.add_bus_effect(bus, _room)
		AudioServer.set_bus_effect_enabled(bus, 0, false)
	else:
		_room = AudioServer.get_bus_effect(bus, 0) as AudioEffectReverb
	for side: StringName in [PASS_LEFT, PASS_RIGHT]:
		var side_bus := _bus(side, ROAD_BUS)
		if AudioServer.get_bus_effect_count(side_bus) == 0:
			var pan := AudioEffectPanner.new()
			pan.pan = -0.57 if side == PASS_LEFT else 0.57
			AudioServer.add_bus_effect(side_bus, pan)
	for id: String in GameConfig.CAR_TIERS:
		for suffix: String in ["_coast", "_load"]:
			var key := id + suffix
			_takes[key] = load("res://drive_sfx/%s.ogg" % key)
	for key: String in SURFACES + ["coast", "load", "old_coast", "old_load"]:
		var player := AudioStreamPlayer.new()
		player.bus = ROAD_BUS
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		player.volume_db = -80.0
		host.add_child(player)
		if key in SURFACES:
			player.stream = load("res://drive_sfx/%s.ogg" % key)
		_layers[key] = player


func begin_run(id: String, initial_speed: float) -> void:
	_preview_left = 0.0
	car_id = id
	speed = initial_speed
	tunnel = false
	bridge = false
	chase = false
	airborne = false
	flat_tire = false
	braking = false
	boost = false
	rain = 0.0
	_current_car = ""


func preview(id: String) -> void:
	car_id = id
	_preview_left = PREVIEW_SEC


func cancel_preview() -> void:
	_preview_left = 0.0


func stop() -> void:
	_preview_left = 0.0
	for layer: AudioStreamPlayer in _layers.values():
		layer.stop()
		layer.volume_db = -80.0
	_set_room(0.0)
	_current_car = ""
	_shift_left = 0.0
	_load = 0.0


func _set_room(amount: float) -> void:
	if amount == _in_tunnel:
		return
	if (_in_tunnel > 0.0) != (amount > 0.0):
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(ROAD_BUS), 0, amount > 0.0)
	_room.wet = 0.32 * amount
	_in_tunnel = amount


func _select_car() -> void:
	for key: String in ["coast", "load"]:
		var old_key := "old_" + key
		var spare := _layers[old_key]
		_layers[old_key] = _layers[key]
		_layers[key] = spare
		spare.stop()
		spare.volume_db = -80.0
		spare.stream = _takes[car_id + "_" + key]
	_current_car = car_id
	_speed = speed
	_gear = 0
	if car_id != "cyber":
		while _gear < UPSHIFT.size() and _speed >= UPSHIFT[_gear]:
			_gear += 1
	_shift_left = 0.0
	_pitch = _target_pitch()


func _target_pitch() -> float:
	if car_id == "cyber":
		return 0.71 + 0.86 * (1.0 - exp(-_speed / 58.0))
	var ratio: float
	if _gear < UPSHIFT.size():
		ratio = minf(_speed / UPSHIFT[_gear], 1.06)
	else:
		ratio = 0.72 + 0.46 * (1.0 - exp(-maxf(0.0, _speed - UPSHIFT.back()) / 37.0))
	var revs := 0.48 + 0.76 * ratio
	if braking:
		revs *= 0.90
	elif airborne:
		revs += 0.10
	return revs


func _drivetrain(dt: float) -> bool:
	var accelerating := clampf((speed - _speed) / 5.0, 0.0, 1.0)
	_speed = lerpf(_speed, speed, 1.0 - exp(-6.5 * dt))
	_shift_left = maxf(0.0, _shift_left - dt)
	var shifted := false
	if car_id != "cyber" and not airborne and _shift_left <= 0.0:
		if _gear < UPSHIFT.size() and _speed >= UPSHIFT[_gear] and not braking:
			while _gear < UPSHIFT.size() and _speed >= UPSHIFT[_gear]:
				_gear += 1
			_shift_left = 0.23
			shifted = true
		elif _gear > 0 and _speed < UPSHIFT[_gear - 1] * DOWN_SHIFT_RATIO:
			_gear -= 1
	var demand := 0.26 + 0.56 * accelerating
	if braking:
		demand = 0.0
	elif boost:
		demand = 0.54 + 0.38 * accelerating
	elif _speed - speed > 1.0:
		demand = 0.07
	if _shift_left > 0.12:
		demand *= 0.24
	var response := 3.5 if boost and not braking and _shift_left <= 0.0 and demand < _load else 12.0
	_load = lerpf(_load, demand, 1.0 - exp(-response * dt))
	_pitch = lerpf(_pitch, _target_pitch(), 1.0 - exp(-10.0 * dt))
	return shifted


# Stop silent layers so clear weather and normal cruising don't decode unused takes.
func _mix(key: String, gain: float, pitch: float, fade: float) -> void:
	var layer := _layers[key]
	if gain <= 0.001 and not layer.playing:
		return
	var level := lerpf(layer.volume_linear, gain, fade)
	if level <= 0.001 and gain <= 0.001:
		layer.stop()
		layer.volume_db = -80.0
		return
	layer.volume_linear = level
	layer.pitch_scale = pitch
	if not layer.playing:
		layer.play()


func _motor(level: float, load_gain: float, pitch: float, fade: float) -> void:
	_mix("coast", level * (0.32 - 0.23 * load_gain), pitch, fade)
	_mix("load", level * 0.42 * load_gain, pitch, fade)
	_mix("old_coast", 0.0, _layers["old_coast"].pitch_scale, fade)
	_mix("old_load", 0.0, _layers["old_load"].pitch_scale, fade)


func update(dt: float, driving: bool, duck: float) -> bool:
	var fade := 1.0 - exp(-18.0 * dt)
	if not driving:
		if _preview_left > 0.0:
			if _current_car != car_id:
				_select_car()
			_preview_left = maxf(_preview_left - dt, 0.0)
			var t := PREVIEW_SEC - _preview_left
			var rev := smoothstep(0.08, 0.46, t) * (1.0 - smoothstep(0.48, 1.35, t))
			_motor(0.85 * smoothstep(0.0, 0.52, _preview_left), rev, 0.67 + 0.52 * rev, fade)
			for key: String in SURFACES:
				_mix(key, 0.0, _layers[key].pitch_scale, fade)
			_set_room(0.0)
			return false
		if not _current_car.is_empty():
			for key: String in _layers:
				_mix(key, 0.0, _layers[key].pitch_scale, fade)
			_set_room(move_toward(_in_tunnel, 0.0, 5.0 * dt))
			if not _layers["coast"].playing and not _layers["load"].playing:
				stop()
		return false

	if _current_car != car_id:
		_select_car()
	var shifted := _drivetrain(dt)
	_set_room(move_toward(_in_tunnel, float(tunnel), 3.0 * dt))
	var motor := duck * (0.67 if car_id == "cyber" else 1.0)
	_motor(motor, _load, _pitch, fade)

	var motion := 1.0 - exp(-_speed / 44.0)
	var tires := motion * duck * (0.08 if airborne else 1.0)
	var weather := 1.0 - 0.88 * _in_tunnel
	var slow := 1.0 - exp(-4.0 * dt)
	_mix("rolling", tires * (0.33 if braking else 0.25), 0.79 + 0.55 * motion, fade)
	_mix("wind", duck * motion * motion * (0.32 if boost else 0.22) * weather, 0.76 + 0.45 * motion, fade)
	_mix("rain", duck * rain * weather * 0.39, 1.0, slow)
	_mix("bridge", tires * 0.21 if bridge else 0.0, 0.92 + 0.23 * motion, slow)
	_mix("rotor", duck * 0.23 if chase else 0.0, 0.97 + 0.08 * motion, slow)
	_mix("flat", tires * 0.36 if flat_tire else 0.0, clampf(_speed / 28.0, 0.62, 2.0), fade)
	return shifted
