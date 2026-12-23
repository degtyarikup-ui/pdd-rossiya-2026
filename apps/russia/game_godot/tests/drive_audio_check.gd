## godot --headless --path game_godot --script res://tests/drive_audio_check.gd
extends SceneTree

const DT := 1.0 / 60.0
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	# Exercise native players on the dummy output, without writing user settings.
	var fx := root.get_node("SoundFX")
	var save := root.get_node("SaveData")
	var was_enabled: bool = save.sound_enabled
	save.sound_enabled = true
	fx._is_headless = false
	fx.activate(false, true)
	fx.set_process(false)
	var mix = fx.road
	var children := fx.get_child_count()
	_check(fx._sfx_streams.size() == fx.SFX_FILES.size(), "All one-shots imported")
	_check(mix._takes.size() == GameConfig.CAR_TIERS.size() * 2, "Two takes per car")
	var paths := {}
	for take: AudioStreamOggVorbis in mix._takes.values():
		_check(take.loop and take.get_length() > 0.45, "Looping motor " + take.resource_path)
		paths[take.resource_path] = true
	_check(paths.size() == mix._takes.size(), "No shared motor files")
	for key: String in mix.SURFACES:
		_check(mix._layers[key].stream.loop, "Looping ambience " + key)

	for id: String in GameConfig.CAR_TIERS:
		mix.begin_run(id, 22.0)
		mix.boost = true
		var shifts := 0
		var stable := true
		var last_pitch := 0.0
		for i in 900:
			mix.speed = minf(104.0, 22.0 + i * 0.5)
			var shift: bool = mix.update(DT, true, 1.0)
			if shift:
				shifts += 1
			if i >= 300:
				stable = stable and not shift and absf(mix._pitch - last_pitch) < 0.0001
			last_pitch = mix._pitch
		_check(stable and last_pitch < 1.65, id + " holds top speed for ten seconds")
		_check(shifts == 0 if id == "cyber" else shifts == 4, id + " shift count")
		_check(mix._layers.load.stream == mix._takes[id + "_load"], id + " load selected")
		_check(mix._layers.coast.stream == mix._takes[id + "_coast"], id + " coast selected")
		_check(not mix._layers.old_load.playing, id + " previous car faded out")
		mix.braking = true
		mix.speed = 18.0
		for i in 80:
			mix.update(DT, true, 1.0)
		_check(mix._load < 0.01 and mix._pitch < last_pitch, id + " brakes override boost")

	mix.begin_run("mini", 35.0)
	for i in 180:
		mix.speed = 36.0 + (1.0 if i % 60 < 30 else -1.0)
		mix.update(DT, true, 1.0)
	_check(mix._gear == 3 and mix._shift_left == 0.0, "No gear hunting at 36 m/s")
	_check(not mix._layers.rotor.playing and not mix._layers.rain.playing, "Idle ambience stops")
	mix.tunnel = true
	mix.rain = 1.0
	mix.chase = true
	mix.flat_tire = true
	for i in 60:
		mix.update(DT, true, 1.0)
	_check(mix._room.wet > 0.25 and mix._layers.rain.playing, "Tunnel with sheltered rain")
	_check(mix._layers.flat.playing and mix._layers.rotor.playing, "Flat tire and chase")
	var road_level: float = mix._layers.rolling.volume_linear
	mix.airborne = true
	for i in 30:
		mix.update(DT, true, 1.0)
	_check(mix._layers.rolling.volume_linear < road_level * 0.1, "No tire rumble in the air")
	fx.driving_active = true
	fx.pass_vehicle(-1.0, 20.0, true)
	_check(fx._sfx_pool[0].bus == mix.PASS_LEFT, "Left pass")
	fx.pass_vehicle(1.0, 20.0, true)
	_check(fx._sfx_pool_idx == 1, "Traffic cooldown")
	fx.voice_duck_active = true
	var motor_level: float = mix._layers.coast.volume_linear
	for i in 40:
		fx._process(DT)
	_check(mix._layers.coast.volume_linear < motor_level * 0.4, "Narration ducks engine")
	fx.pass_vehicle(1.0, 20.0, false)
	_check(fx._sfx_pool[1].bus == mix.PASS_RIGHT, "Right pass")
	fx.driving_active = false
	for i in 60:
		fx._process(DT)
	for layer: AudioStreamPlayer in mix._layers.values():
		_check(not layer.playing, "Paused layer stopped")
	_check(mix._room.wet == 0.0, "No tunnel tail on pause")
	mix.preview("coupe")
	for i in 24:
		fx._process(DT)
	_check(mix._layers.load.playing and not mix._layers.rolling.playing, "Garage rev only")
	fx.deactivate()
	fx.activate(true, true)
	fx.driving_active = true
	fx.play_event("coin")
	fx._process(DT)
	_check(not mix._layers.load.playing and not fx._coin_player.playing, "Host mute")
	_check(children == fx.get_child_count(), "No duplicate players after reentry")
	fx.deactivate()
	save.sound_enabled = was_enabled
	print("Drive audio checks: %d, failures: %d" % [checks, failures])
	quit(1 if failures else 0)
