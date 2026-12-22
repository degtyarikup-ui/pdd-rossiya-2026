extends Node

const RATE := 22050.0

var _is_headless := false
var _active := false
var _initialized := false
var _host_muted := false
var _no_haptics := false
var _gen_player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _voice_player: AudioStreamPlayer
var _sfx_players: Dictionary = {}
var _buffer := PackedVector2Array()
var _events: Array[Dictionary] = []

var engine_speed := 0.0
var engine_tier_pitch := 1.0
var driving_active := false
var nitro_active := false
var fever_active := false
var vice_city_active := false
var flat_tire_active := false
var _arp_phase := 0.0
var _arp_step := 0
var _scrape_phase := 0.0
var _flap_phase := 0.0
var _flap_env := 0.0
var _engine_phase := 0.0
var _beat_phase := 0.0
var _beat_step := 0
var _bass_phase := 0.0
var _bass_env := 0.0
var _kick_env := 0.0
var _kick_phase := 0.0
var _hat_env := 0.0
var _lp_noise := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_is_headless = DisplayServer.get_name() == "headless"
	set_process(false)


func activate(muted_by_host: bool = false, no_haptics_by_host: bool = false) -> void:
	_host_muted = muted_by_host
	_no_haptics = no_haptics_by_host
	_active = true
	if _is_headless:
		set_process(false)
		return
	if not _initialized:
		_initialized = true
		var sfx_map := {
			"streak_wav": "res://drive_sfx/streak.wav",
			"swipe_wav": "res://drive_sfx/swipe.wav",
			"message_wav": "res://drive_sfx/message.wav",
		}
		for key in sfx_map:
			var path: String = sfx_map[key]
			if ResourceLoader.exists(path):
				var p := AudioStreamPlayer.new()
				p.stream = load(path)
				p.volume_db = -5.0
				add_child(p)
				_sfx_players[key] = p

		_voice_player = AudioStreamPlayer.new()
		_voice_player.volume_db = 1.5
		add_child(_voice_player)

		var gen := AudioStreamGenerator.new()
		gen.mix_rate = RATE
		gen.buffer_length = 0.20
		_gen_player = AudioStreamPlayer.new()
		_gen_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		_gen_player.stream = gen
		_gen_player.volume_db = -5.0
		add_child(_gen_player)
	set_process(true)
	if not _host_muted and SaveData.sound_enabled:
		_start_gen()


func deactivate() -> void:
	_active = false
	driving_active = false
	nitro_active = false
	fever_active = false
	vice_city_active = false
	flat_tire_active = false
	_events.clear()
	stop_voice()
	if _gen_player != null and _gen_player.playing:
		_gen_player.stop()
	_playback = null
	set_process(false)


func _start_gen() -> void:
	if _gen_player == null:
		return
	_gen_player.play()
	_playback = _gen_player.get_stream_playback() as AudioStreamGeneratorPlayback


func _exit_tree() -> void:
	if _gen_player != null:
		_gen_player.stop()
		_gen_player.stream = null
	if _voice_player != null:
		_voice_player.stop()
		_voice_player.stream = null
	for p in _sfx_players.values():
		if is_instance_valid(p):
			(p as AudioStreamPlayer).stop()
			(p as AudioStreamPlayer).stream = null
	_sfx_players.clear()
	_playback = null


func is_sound_active() -> bool:
	return SaveData.sound_enabled and not _host_muted


func set_sound_enabled(val: bool) -> void:
	if val:
		_host_muted = false
	SaveData.sound_enabled = val
	SaveData.save_data()
	if not val or _host_muted:
		_events.clear()
		if _gen_player != null and _gen_player.playing:
			_gen_player.stop()
		_playback = null
	elif _active and not _is_headless:
		_start_gen()


func set_voice_enabled(val: bool) -> void:
	SaveData.voice_enabled = val
	SaveData.save_data()
	if not val:
		stop_voice()


var _tts_used := false


func play_voice(stream: AudioStream, fallback_text: String = "") -> void:
	if not _active or _is_headless or _host_muted or not SaveData.voice_enabled or not SaveData.sound_enabled:
		return
	stop_voice()
	if stream != null and _voice_player != null:
		_voice_player.stream = stream
		_voice_player.play()
	elif not fallback_text.is_empty() and OS.get_name() != "Linux":
		var voices := DisplayServer.tts_get_voices_for_language("ru")
		if not voices.is_empty():
			_tts_used = true
			DisplayServer.tts_speak(fallback_text, voices[0], 70, 1.05, 1.18)


func stop_voice() -> void:
	if _is_headless:
		return
	if _voice_player != null and _voice_player.playing:
		_voice_player.stop()
	if _tts_used:
		DisplayServer.tts_stop()


func play_event(kind: String, pitch: float = 1.0) -> void:
	if not _active or _is_headless or _host_muted or not SaveData.sound_enabled:
		return
	match kind:
		"swipe":
			_play_wav("swipe_wav", randf_range(0.95, 1.12))
			_queue(kind, 0.11, pitch)
		"correct":
			_play_wav("streak_wav", 1.0)
			_queue("correct", 0.45, pitch)
			buzz(18)
		"evolve":
			_play_wav("streak_wav", 1.18)
			_queue("evolve", 0.55, pitch)
			buzz(32)
		"question_pickup":
			_play_wav("message_wav", 1.08)
			_queue("pickup", 0.30, 1.2)
			buzz(20)
		"coin":
			_queue("coin", 0.16, pitch)
		"near_miss":
			_queue("near_miss", 0.22, pitch)
			buzz(10)
		"jump":
			_queue("jump", 0.34, pitch)
			buzz(20)
		"nitro":
			_queue("nitro", 0.55, pitch)
			buzz(40)
		"stunt":
			_queue("stunt", 0.48, pitch)
			buzz(28)
		"stunt_land":
			_queue("stunt_land", 0.42, pitch)
			buzz(45)
		"portal":
			_play_wav("streak_wav", 0.92)
			_queue("portal", 0.75, pitch)
			buzz(36)
		"shield_break":
			_queue("shield_break", 0.36, pitch)
			buzz(35)
		"smash":
			_queue("smash", 0.32, pitch)
			buzz(30)
		"crash":
			_queue("crash", 0.40, pitch)
			buzz(60)
		"wrong":
			_queue("wrong", 0.45, pitch)
			buzz(70)
		"tick":
			_queue("tick", 0.08, pitch)
		"heart":
			_queue("coin", 0.28, 1.35)
			buzz(18)
		"blowout":
			_queue("blowout", 0.55, pitch)
			buzz(95)
		"glitch":
			_queue("glitch", 0.42, pitch)
			buzz(50)
		"thunder":
			_queue("thunder", 1.15, pitch)
			buzz(65)
		"siren_chirp":
			_queue("siren_chirp", 0.72, pitch)
			buzz(40)
		"camera_flash":
			_queue("tick", 0.18, 1.8)
			buzz(55)
		"camera_ok":
			_play_wav("streak_wav", 1.06)
			_queue("coin", 0.28, 1.25)
			buzz(18)
		"brake":
			_queue("near_miss", 0.18, 0.68)
		"mission_done":
			_play_wav("streak_wav", 1.15)
			_queue("evolve", 0.42, 1.12)
			buzz(30)
		"rank_up":
			_play_wav("streak_wav", 1.25)
			_queue("portal", 0.65, 1.18)
			buzz(45)
		"splash":
			_queue("blowout", 0.24, 1.4)
			buzz(16)
		"turbo_ready":
			_play_wav("message_wav", 1.22)
			_queue("correct", 0.30, 1.32)
			buzz(24)
		"slalom_ring":
			_play_wav("streak_wav", clampf(pitch, 0.9, 1.45))
			_queue("coin", 0.24, clampf(pitch, 0.9, 1.5))
			buzz(18)
		"roadblock_bump":
			_queue("smash", 0.36, 0.78)
			buzz(55)


func _play_wav(key: String, pitch: float = 1.0) -> void:
	var p: AudioStreamPlayer = _sfx_players.get(key)
	if p != null and p.stream != null:
		p.pitch_scale = pitch
		p.play()


func _queue(kind: String, dur: float, pitch: float = 1.0) -> void:
	if _events.size() > 16:
		_events.pop_front()
	_events.append({"kind": kind, "t": 0.0, "dur": dur, "pitch": pitch})


func buzz(ms: int) -> void:
	if not _active or _is_headless or _no_haptics or _host_muted or not SaveData.sound_enabled:
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _process(_delta: float) -> void:
	if not _active or _is_headless or _host_muted or not SaveData.sound_enabled or _gen_player == null:
		return
	if _playback == null or not _gen_player.playing:
		_start_gen()
	if _playback == null:
		return
	var frames := _playback.get_frames_available()
	if frames <= 0:
		return
	frames = mini(frames, 2048)
	_buffer.resize(frames)
	for i in frames:
		var s := _sample()
		_buffer[i] = Vector2(s, s)
	_playback.push_buffer(_buffer)


func _sample() -> float:
	var dt := 1.0 / RATE
	var out := 0.0

	# Soft engine hum scaled by car tier & speed!
	if driving_active:
		var norm := clampf(engine_speed / 68.0, 0.0, 1.4)
		var base_hz := lerpf(56.0, 198.0, norm) * clampf(engine_tier_pitch, 0.85, 1.60) + (48.0 if nitro_active else 0.0)
		_engine_phase = fmod(_engine_phase + base_hz * dt, 1.0)
		var eng := sin(TAU * _engine_phase) * 0.56 + sin(TAU * _engine_phase * 2.0) * 0.28 + sin(TAU * _engine_phase * 3.0) * (0.18 if (engine_tier_pitch > 1.15 or nitro_active) else 0.05)
		out += eng * (0.054 if nitro_active else 0.032)

		# Retro synthwave arpeggio layer during Vice City bonus!
		if vice_city_active:
			var arp_notes := [293.66, 349.23, 440.0, 587.33, 233.08, 293.66, 349.23, 466.16, 174.61, 220.0, 261.63, 349.23, 261.63, 329.63, 392.0, 523.25]
			var arp_hz := (128.0 / 60.0) * 4.0
			var prev_a := _arp_phase
			_arp_phase = fmod(_arp_phase + arp_hz * dt, 1.0)
			if _arp_phase < prev_a:
				_arp_step = (_arp_step + 1) % arp_notes.size()
			var af: float = arp_notes[_arp_step]
			var a_env := (1.0 - _arp_phase) * 0.85
			var tri := absf(fmod(_arp_phase * af * 0.04, 1.0) * 4.0 - 2.0) - 1.0
			out += (sin(TAU * fmod(_beat_phase * af * 0.25, 1.0)) * 0.55 + tri * 0.25) * a_env * 0.022

		# Subtle energetic arcade/phonk pulse beat
		var bpm := 124.0 + (14.0 if fever_active else 0.0) + (10.0 if nitro_active else 0.0)
		var step_hz := (bpm / 60.0) * 2.0 # eighth notes
		var prev_beat := _beat_phase
		_beat_phase = fmod(_beat_phase + step_hz * dt, 1.0)
		if _beat_phase < prev_beat:
			_beat_step = (_beat_step + 1) % 8
			if _beat_step in [0, 3, 4]:
				_kick_env = 1.0
				_kick_phase = 0.0
			if _beat_step % 2 == 1:
				_hat_env = 0.55
			if _beat_step in [0, 2, 4, 6]:
				_bass_env = 0.85

		if _kick_env > 0.002:
			var k_freq := lerpf(48.0, 140.0, _kick_env)
			_kick_phase = fmod(_kick_phase + k_freq * dt, 1.0)
			out += sin(TAU * _kick_phase) * _kick_env * (0.14 if fever_active else 0.09)
			_kick_env *= 0.9962

		if _hat_env > 0.002:
			var n := _rng.randf_range(-1.0, 1.0)
			out += (n - _lp_noise) * _hat_env * (0.04 if fever_active else 0.024)
			_lp_noise = lerpf(_lp_noise, n, 0.25)
			_hat_env *= 0.985

		if _bass_env > 0.002:
			var notes := [55.0, 55.0, 65.4, 73.4, 49.0, 49.0, 55.0, 82.4]
			var f: float = notes[_beat_step] * (1.12 if fever_active else 1.0)
			_bass_phase = fmod(_bass_phase + f * dt, 1.0)
			var sq := 1.0 if _bass_phase < 0.5 else -1.0
			out += (sq * 0.4 + sin(TAU * _bass_phase) * 0.6) * _bass_env * 0.045
			_bass_env *= 0.9980

		# Continuous metallic rim scrape + rhythmic tire-flap thump while flat tire is active!
		if flat_tire_active:
			var scrape_n := _rng.randf_range(-1.0, 1.0)
			_scrape_phase = fmod(_scrape_phase + 285.0 * dt, 1.0)
			var metallic := (scrape_n * 0.45 + sin(TAU * _scrape_phase * 5.2) * 0.25)
			out += metallic * 0.085
			var prev_flap := _flap_phase
			_flap_phase = fmod(_flap_phase + clampf(engine_speed / 4.2, 4.0, 11.0) * dt, 1.0)
			if _flap_phase < prev_flap:
				_flap_env = 1.0
			if _flap_env > 0.01:
				out += sin(TAU * _flap_phase * 90.0) * _flap_env * 0.14
				_flap_env *= 0.994

	# One-shot procedural effects
	var i := 0
	while i < _events.size():
		var e: Dictionary = _events[i]
		e.t = float(e.t) + dt
		if float(e.t) >= float(e.dur):
			_events.remove_at(i)
			continue
		out += _render_one_shot(e)
		i += 1

	return clampf(out, -0.95, 0.95)


func _render_one_shot(e: Dictionary) -> float:
	var t: float = e.t
	var u: float = t / float(e.dur)
	var p: float = e.pitch
	var env := exp(-4.8 * u)
	match e.kind:
		"swipe":
			return sin(TAU * lerpf(260.0, 580.0, u) * p * t) * 0.09 * (1.0 - u)
		"coin":
			var f := (880.0 if u < 0.4 else 1318.0) * p
			return sin(TAU * f * t) * 0.16 * env
		"near_miss":
			var noise := _rng.randf_range(-1.0, 1.0)
			return (sin(TAU * lerpf(900.0, 220.0, u) * t) * 0.12 + noise * 0.08) * (1.0 - u)
		"jump":
			return sin(TAU * lerpf(180.0, 720.0, u) * t) * 0.18 * (1.0 - u)
		"nitro":
			var noise := _rng.randf_range(-1.0, 1.0)
			return (sin(TAU * lerpf(90.0, 320.0, u) * t) * 0.18 + noise * 0.15) * (1.0 - u * 0.8)
		"correct":
			var freq := 523.25 if u < 0.33 else (659.25 if u < 0.66 else 783.99)
			return sin(TAU * freq * p * t) * 0.18 * (1.0 - u * 0.5)
		"evolve":
			var freq := 523.25 if u < 0.25 else (659.25 if u < 0.5 else (783.99 if u < 0.75 else 1046.5))
			return (sin(TAU * freq * t) + 0.3 * sin(TAU * freq * 2.0 * t)) * 0.17 * (1.0 - u * 0.4)
		"pickup":
			return sin(TAU * lerpf(440.0, 990.0, u) * t) * 0.14 * (1.0 - u * 0.6)
		"shield_break":
			return (sin(TAU * lerpf(1200.0, 200.0, u) * t) * 0.2 + _rng.randf_range(-0.18, 0.18)) * env
		"smash":
			return (_rng.randf_range(-0.32, 0.32) + sin(TAU * lerpf(180.0, 60.0, u) * t) * 0.25) * env
		"crash":
			return (_rng.randf_range(-0.36, 0.36) + sin(TAU * lerpf(140.0, 40.0, u) * t) * 0.28) * env
		"wrong":
			var f := 220.0 if u < 0.45 else 160.0
			var sq := 1.0 if fmod(t * f, 1.0) < 0.5 else -1.0
			return sq * 0.14 * (1.0 - u * 0.6)
		"tick":
			return sin(TAU * 1100.0 * p * t) * 0.16 * env
		"blowout":
			var pop := sin(TAU * lerpf(150.0, 32.0, u) * t) * exp(-10.0 * u) * 0.42
			var hiss := _rng.randf_range(-1.0, 1.0) * exp(-3.2 * u) * 0.34
			return pop + hiss
		"glitch":
			var freq := 180.0 + sin(t * 140.0) * 90.0 + (420.0 if fmod(u * 9.0, 1.0) < 0.45 else -80.0)
			return (1.0 if sin(TAU * freq * t) > 0.0 else -1.0) * 0.16 * (1.0 - u * 0.7)
		"thunder":
			var rumble := _rng.randf_range(-1.0, 1.0) * 0.28 * (1.0 - u * 0.85)
			var sub := sin(TAU * lerpf(62.0, 28.0, u) * t) * 0.22 * (1.0 - u * 0.8)
			return rumble + sub
		"siren_chirp":
			var f_s := lerpf(620.0, 1180.0, absf(sin(u * PI * 3.0)))
			return sin(TAU * f_s * t) * 0.16 * (1.0 - u * 0.35)
		"stunt":
			var f_st := lerpf(260.0, 980.0, u * u)
			return (sin(TAU * f_st * t) * 0.17 + sin(TAU * f_st * 1.5 * t) * 0.09) * (1.0 - u * 0.4)
		"stunt_land":
			var boom := sin(TAU * lerpf(130.0, 42.0, u) * t) * exp(-6.5 * u) * 0.32
			var chime := sin(TAU * 784.0 * t) * exp(-4.0 * u) * 0.14
			return boom + chime
		"portal":
			var f1 := 293.66
			var f2 := 440.0 if u < 0.4 else 587.33
			var f3 := 349.23 if u < 0.6 else 523.25
			return (sin(TAU * f1 * t) + sin(TAU * f2 * t) + sin(TAU * f3 * t)) * 0.09 * (1.0 - u * 0.45)
	return 0.0
