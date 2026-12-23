extends Node

const RATE := 22050.0
const SFX_POOL_SIZE := 10
const SFX_FILES := {
	"swipe": "res://drive_sfx/drive_swipe.wav",
	"star": "res://drive_sfx/star.wav",
	"near_miss": "res://drive_sfx/near_miss.wav",
	"turbo": "res://drive_sfx/turbo.wav",
	"turbo_ready": "res://drive_sfx/turbo_ready.wav",
	"brake": "res://drive_sfx/brake.wav",
	"jump": "res://drive_sfx/jump.wav",
	"stunt": "res://drive_sfx/stunt.wav",
	"stunt_land": "res://drive_sfx/stunt_land.wav",
	"crash": "res://drive_sfx/crash.wav",
	"smash": "res://drive_sfx/smash.wav",
	"roadblock_bump": "res://drive_sfx/roadblock_bump.wav",
	"shield_on": "res://drive_sfx/shield_on.wav",
	"shield_break": "res://drive_sfx/shield_break.wav",
	"blowout": "res://drive_sfx/blowout.wav",
	"glitch": "res://drive_sfx/glitch.wav",
	"thunder": "res://drive_sfx/thunder.wav",
	"siren_chirp": "res://drive_sfx/siren_chirp.wav",
	"camera_flash": "res://drive_sfx/camera_flash.wav",
	"camera_ok": "res://drive_sfx/camera_ok.wav",
	"correct": "res://drive_sfx/correct.wav",
	"wrong": "res://drive_sfx/wrong.wav",
	"evolve": "res://drive_sfx/evolve.wav",
	"portal": "res://drive_sfx/portal.wav",
	"splash": "res://drive_sfx/splash.wav",
	"heart": "res://drive_sfx/heart.wav",
	"tick": "res://drive_sfx/tick.wav",
	"mission_done": "res://drive_sfx/mission_done.wav",
	"rank_up": "res://drive_sfx/rank_up.wav",
	"streak_wav": "res://drive_sfx/streak.wav",
	"swipe_wav": "res://drive_sfx/swipe.wav",
	"message_wav": "res://drive_sfx/message.wav",
}

const BGM_TRACKS := {
	"summer": "res://drive_sfx/drive_bgm_summer.ogg",
	"autumn": "res://drive_sfx/drive_bgm_autumn.ogg",
	"winter": "res://drive_sfx/drive_bgm_winter.ogg",
	"neon_rain": "res://drive_sfx/drive_bgm_night.ogg",
	"vice_city": "res://drive_sfx/drive_bgm_vice.ogg",
}
const BGM_BASE_DB := -10.5
const COIN_MIN_INTERVAL_SEC := 0.085
const COIN_STREAK_RESET_SEC := 0.75
const COIN_PENTATONIC_PITCHES: Array[float] = [0.94, 1.0, 1.06, 1.12, 1.19, 1.26]
const BGM_XFADE_SEASON_SEC := 2.8
const BGM_XFADE_VICE_IN_SEC := 0.85
const BGM_XFADE_VICE_OUT_SEC := 1.6
const BGM_LPF_OPEN_HZ := 20500.0
const BGM_LPF_CLOSED_HZ := 260.0
const BGM_BUS_NAMES: Array[StringName] = [&"DriveBgmA", &"DriveBgmB"]

const ENGINE_PROFILES := {
	"compact": {"lo": 68.0, "hi": 168.0, "h2": 0.30, "h3": 0.12, "lp": 520.0, "gain": 0.075},
	"sedan": {"lo": 58.0, "hi": 152.0, "h2": 0.34, "h3": 0.16, "lp": 600.0, "gain": 0.082},
	"truck": {"lo": 42.0, "hi": 106.0, "h2": 0.42, "h3": 0.22, "lp": 420.0, "gain": 0.095},
	"electric": {"lo": 115.0, "hi": 340.0, "h2": 0.20, "h3": 0.08, "lp": 1200.0, "gain": 0.055},
}

var _is_headless := false
var _active := false
var _initialized := false
var _host_muted := false
var _no_haptics := false
var _gen_player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _voice_player: AudioStreamPlayer
var _bgm_streams: Dictionary = {}
var _bgm_decks: Array[AudioStreamPlayer] = []
var _bgm_lpf_effects: Array[AudioEffectLowPassFilter] = []
var _bgm_deck_biomes: Array[String] = ["", ""]
var _bgm_saved_pos: Dictionary = {}
var _bgm_active_deck := 0
var _bgm_biome := "summer"
var _bgm_gain := 0.0
var _bgm_xfade := 1.0
var _bgm_xfade_dur := BGM_XFADE_SEASON_SEC
var _bgm_transition_mode := "season"
var _bgm_active_cutoff_hz := BGM_LPF_OPEN_HZ
var _bgm_outgoing_cutoff_hz := BGM_LPF_OPEN_HZ
var _bgm_outgoing_pitch := 1.0
var _sfx_streams: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_idx := 0
var _coin_player: AudioStreamPlayer
var _coin_cooldown := 0.0
var _coin_idle_t := 0.0
var _coin_step := 0
var _buffer := PackedVector2Array()

var engine_speed := 0.0
var engine_tier_pitch := 1.0
var engine_profile := "compact"
var driving_active := false
var nitro_active := false
var fever_active := false
var vice_city_active := false
var flat_tire_active := false
var rain_level := 0.0
var in_tunnel := false
var on_bridge := false
var voice_duck_active := false

var _duck_gain := 1.0
var _drive_env := 0.0
var _tunnel_mix := 0.0
var _bridge_mix := 0.0
var _rain_mix := 0.0
var _vice_mix := 0.0
var _engine_phase := 0.0
var _engine_phase2 := 0.0
var _engine_lp := 0.0
var _engine_lp2 := 0.0
var _road_lp := 0.0
var _road_lp2 := 0.0
var _rain_lp := 0.0
var _wind_lp := 0.0
var _tunnel_delay_buf := PackedFloat32Array()
var _tunnel_delay_idx := 0
var _flap_phase := 0.0
var _flap_env := 0.0
var _rng := RandomNumberGenerator.new()
var _tts_used := false


func _ready() -> void:
	_rng.randomize()
	_is_headless = DisplayServer.get_name() == "headless"
	_tunnel_delay_buf.resize(int(RATE * 0.065))
	_tunnel_delay_buf.fill(0.0)
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _active and not _is_headless:
		if _gen_player != null and _gen_player.playing:
			_gen_player.stop()
		_playback = null


func activate(muted_by_host: bool = false, no_haptics_by_host: bool = false) -> void:
	_host_muted = muted_by_host
	_no_haptics = no_haptics_by_host
	_active = true
	if _is_headless:
		set_process(false)
		return
	if not _initialized:
		_initialized = true
		for key: String in SFX_FILES:
			var path: String = SFX_FILES[key]
			if ResourceLoader.exists(path):
				var stream := load(path) as AudioStream
				if stream != null:
					_sfx_streams[key] = stream

		for i in SFX_POOL_SIZE:
			var p := AudioStreamPlayer.new()
			p.volume_db = -3.0
			add_child(p)
			_sfx_pool.append(p)

		_voice_player = AudioStreamPlayer.new()
		_voice_player.volume_db = 1.5
		add_child(_voice_player)

		_coin_player = AudioStreamPlayer.new()
		_coin_player.volume_db = -12.5
		add_child(_coin_player)

		_bgm_streams.clear()
		for biome_id: String in BGM_TRACKS:
			var bpath: String = BGM_TRACKS[biome_id]
			if ResourceLoader.exists(bpath):
				var bgm_stream := load(bpath) as AudioStream
				if bgm_stream is AudioStreamOggVorbis:
					(bgm_stream as AudioStreamOggVorbis).loop = true
				if bgm_stream != null:
					_bgm_streams[biome_id] = bgm_stream

		_ensure_bgm_buses()
		_bgm_decks.clear()
		for i in 2:
			var deck := AudioStreamPlayer.new()
			deck.bus = BGM_BUS_NAMES[i]
			deck.volume_db = -80.0
			deck.pitch_scale = 1.0
			add_child(deck)
			_bgm_decks.append(deck)
		_bgm_active_deck = 0
		_bgm_deck_biomes = [_bgm_biome, ""]
		if _bgm_streams.has(_bgm_biome):
			_bgm_decks[0].stream = _bgm_streams[_bgm_biome]

		var gen := AudioStreamGenerator.new()
		gen.mix_rate = RATE
		gen.buffer_length = 0.22
		_gen_player = AudioStreamPlayer.new()
		_gen_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		_gen_player.stream = gen
		_gen_player.volume_db = -4.0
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
	voice_duck_active = false
	rain_level = 0.0
	in_tunnel = false
	on_bridge = false
	stop_voice()
	for deck in _bgm_decks:
		if is_instance_valid(deck):
			if deck.playing:
				deck.stop()
			deck.pitch_scale = 1.0
	for lpf in _bgm_lpf_effects:
		if lpf != null:
			lpf.cutoff_hz = BGM_LPF_OPEN_HZ
	_bgm_gain = 0.0
	_bgm_xfade = 1.0
	_bgm_active_cutoff_hz = BGM_LPF_OPEN_HZ
	_bgm_outgoing_cutoff_hz = BGM_LPF_OPEN_HZ
	_bgm_outgoing_pitch = 1.0
	for p in _sfx_pool:
		if is_instance_valid(p) and p.playing:
			p.stop()
	if _coin_player != null and _coin_player.playing:
		_coin_player.stop()
	_coin_cooldown = 0.0
	_coin_idle_t = 0.0
	_coin_step = 0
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
	if _coin_player != null:
		_coin_player.stop()
		_coin_player.stream = null
	for deck in _bgm_decks:
		if is_instance_valid(deck):
			deck.stop()
			deck.stream = null
	_bgm_decks.clear()
	_bgm_streams.clear()
	for p in _sfx_pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_sfx_pool.clear()
	_sfx_streams.clear()
	_playback = null


func is_sound_active() -> bool:
	return SaveData.sound_enabled and not _host_muted


func set_sound_enabled(val: bool) -> void:
	if val:
		_host_muted = false
	SaveData.sound_enabled = val
	SaveData.save_data()
	if not val or _host_muted:
		for p in _sfx_pool:
			if is_instance_valid(p) and p.playing:
				p.stop()
		if _coin_player != null and _coin_player.playing:
			_coin_player.stop()
		for deck in _bgm_decks:
			if is_instance_valid(deck) and deck.playing:
				deck.stop()
		_bgm_gain = 0.0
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
		_tts_used = false
		DisplayServer.tts_stop()


func get_duck_gain() -> float:
	return _duck_gain


func _update_duck_step(dt: float) -> void:
	var voice_playing := voice_duck_active or (_voice_player != null and _voice_player.playing)
	var target := 0.30 if voice_playing else 1.0
	var rate := 8.0 if voice_playing else 3.2
	_duck_gain = move_toward(_duck_gain, target, dt * rate)


func _update_coin_sfx_step(delta: float) -> void:
	_coin_cooldown = maxf(0.0, _coin_cooldown - delta)
	_coin_idle_t += delta
	if _coin_idle_t >= COIN_STREAK_RESET_SEC:
		_coin_step = 0


func consume_coin_sfx_pitch() -> float:
	if _coin_cooldown > 0.0:
		return -1.0
	_coin_cooldown = COIN_MIN_INTERVAL_SEC
	_coin_idle_t = 0.0
	var pitch: float = COIN_PENTATONIC_PITCHES[_coin_step % COIN_PENTATONIC_PITCHES.size()]
	_coin_step = mini(_coin_step + 1, COIN_PENTATONIC_PITCHES.size() - 1)
	return pitch


func play_event(kind: String, pitch: float = 1.0) -> void:
	if not _active or _is_headless or _host_muted or not SaveData.sound_enabled:
		return
	var p := clampf(pitch, 0.65, 1.45)
	match kind:
		"swipe":
			_play_sfx("swipe", p * randf_range(0.96, 1.04), -10.5)
		"coin":
			var cp := consume_coin_sfx_pitch()
			if cp < 0.0:
				return
			var star_stream: AudioStream = _sfx_streams.get("star")
			if _coin_player != null and star_stream != null:
				_coin_player.stream = star_stream
				_coin_player.pitch_scale = cp
				_coin_player.volume_db = -12.5
				_coin_player.play()
			else:
				_play_sfx("star", cp, -12.5)
		"near_miss":
			_play_sfx("near_miss", p * randf_range(0.94, 1.06), -8.0)
			buzz(10)
		"correct":
			_play_sfx("correct", p, -6.5)
			buzz(18)
		"evolve":
			_play_sfx("evolve", p, -5.5)
			buzz(32)
		"question_pickup":
			_play_sfx("message_wav", 1.0, -7.5)
			buzz(20)
		"jump":
			_play_sfx("jump", p, -7.5)
			buzz(20)
		"nitro":
			_play_sfx("turbo", p, -5.5)
			buzz(40)
		"stunt":
			_play_sfx("stunt", p, -6.5)
			buzz(28)
		"stunt_land":
			_play_sfx("stunt_land", p, -5.5)
			buzz(45)
		"portal":
			_play_sfx("portal", p, -5.0)
			buzz(36)
		"shield_on":
			_play_sfx("shield_on", p, -7.0)
			buzz(16)
		"shield_break":
			_play_sfx("shield_break", p, -5.5)
			buzz(35)
		"smash":
			_play_sfx("smash", p * randf_range(0.92, 1.06), -5.0)
			buzz(30)
		"crash":
			_play_sfx("crash", p, -4.5)
			buzz(60)
		"wrong":
			_play_sfx("wrong", p, -7.0)
			buzz(70)
		"tick":
			_play_sfx("tick", p, -11.0)
		"heart":
			_play_sfx("heart", p, -7.5)
			buzz(18)
		"blowout":
			_play_sfx("blowout", p, -4.5)
			buzz(95)
		"glitch":
			_play_sfx("glitch", p, -8.0)
			buzz(50)
		"thunder":
			_play_sfx("thunder", randf_range(0.90, 1.06), -5.0)
			buzz(65)
		"siren_chirp":
			_play_sfx("siren_chirp", p, -9.5)
			buzz(40)
		"camera_flash":
			_play_sfx("camera_flash", p, -7.5)
			buzz(55)
		"camera_ok":
			_play_sfx("camera_ok", p, -7.5)
			buzz(18)
		"brake":
			_play_sfx("brake", randf_range(0.94, 1.05), -10.5)
		"mission_done":
			_play_sfx("mission_done", p, -6.0)
			buzz(30)
		"rank_up":
			_play_sfx("rank_up", p, -5.0)
			buzz(45)
		"splash":
			_play_sfx("splash", randf_range(0.92, 1.08), -8.0)
			buzz(16)
		"turbo_ready":
			_play_sfx("turbo_ready", p, -7.0)
			buzz(24)
		"slalom_ring":
			_play_sfx("star", clampf(pitch, 0.95, 1.28), -8.5)
			buzz(18)
		"roadblock_bump":
			_play_sfx("roadblock_bump", p, -5.0)
			buzz(55)


func _play_sfx(key: String, pitch: float = 1.0, volume_db: float = -3.0) -> void:
	if _sfx_pool.is_empty():
		return
	var stream: AudioStream = _sfx_streams.get(key)
	if stream == null:
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_pool_idx]
	_sfx_pool_idx = (_sfx_pool_idx + 1) % _sfx_pool.size()
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()


func buzz(ms: int) -> void:
	if not _active or _is_headless or _no_haptics or _host_muted or not SaveData.sound_enabled:
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _process(delta: float) -> void:
	_update_coin_sfx_step(delta)
	_update_duck_step(delta)
	_update_bgm(delta)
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
	var prof: Dictionary = ENGINE_PROFILES.get(engine_profile, ENGINE_PROFILES.sedan)
	var lo_hz: float = float(prof.lo)
	var hi_hz: float = float(prof.hi)
	var h2: float = float(prof.h2)
	var h3: float = float(prof.h3)
	var lp_base: float = float(prof.lp)
	var eng_gain: float = float(prof.gain)
	var is_ev := engine_profile == "electric"
	var speed_norm := clampf(engine_speed / 54.0, 0.0, 1.35)
	# Gentle simulated 4-speed gear modulation for combustion engines
	var rpm := speed_norm
	if not is_ev:
		var gear_pos := fmod(clampf(engine_speed, 0.0, 58.0) / 14.5, 1.0)
		rpm = clampf(speed_norm * 0.55 + gear_pos * 0.45, 0.0, 1.15)
	var base_hz := lerpf(lo_hz, hi_hz, rpm) * clampf(engine_tier_pitch, 0.80, 1.45) + (28.0 if nitro_active else 0.0)
	var lp_hz := clampf(lp_base + rpm * (720.0 if not is_ev else 600.0) + (380.0 if nitro_active else 0.0), 220.0, 2400.0)
	var lp_alpha := 1.0 - exp(-TAU * lp_hz / RATE)
	var dt := 1.0 / RATE
	var drive_target := 1.0 if driving_active else 0.0
	var tun_target := 1.0 if in_tunnel else 0.0
	var br_target := 1.0 if on_bridge else 0.0
	var rain_target := clampf(rain_level, 0.0, 1.0) * (0.30 if in_tunnel else 1.0)
	var vice_target := 1.0 if vice_city_active else 0.0
	var ramp_k := 1.0 / (RATE * 0.14)
	var delay_len := _tunnel_delay_buf.size()

	for i in frames:
		_drive_env = move_toward(_drive_env, drive_target, ramp_k)
		_tunnel_mix = move_toward(_tunnel_mix, tun_target, ramp_k * 0.5)
		_bridge_mix = move_toward(_bridge_mix, br_target, ramp_k * 0.4)
		_rain_mix = move_toward(_rain_mix, rain_target, ramp_k * 0.35)
		_vice_mix = move_toward(_vice_mix, vice_target, ramp_k * 0.35)

		var out := 0.0
		if _drive_env > 0.001:
			# 1. Warm class-appropriate motor
			_engine_phase = fmod(_engine_phase + base_hz * dt, 1.0)
			var eng_raw := 0.0
			if is_ev:
				_engine_phase2 = fmod(_engine_phase2 + base_hz * 1.498 * dt, 1.0)
				eng_raw = sin(TAU * _engine_phase) * 0.56 + sin(TAU * _engine_phase2) * h2 + sin(TAU * _engine_phase * 2.0) * h3
			else:
				var saw := 2.0 * _engine_phase - 1.0
				eng_raw = sin(TAU * _engine_phase) * 0.50 + saw * h2 + sin(TAU * _engine_phase * 2.0) * h3
			_engine_lp += (eng_raw - _engine_lp) * lp_alpha
			_engine_lp2 += (_engine_lp - _engine_lp2) * lp_alpha
			var turbo_boost := 1.42 if nitro_active else (1.12 if fever_active else 1.0)
			var eng_sample := _engine_lp2 * eng_gain * turbo_boost

			# 2. Road tire roll + open bridge wind hush
			var wn := _rng.randf_range(-1.0, 1.0)
			_road_lp += (wn - _road_lp) * 0.045
			_road_lp2 += (_road_lp - _road_lp2) * 0.08
			var road_sample := _road_lp2 * clampf(speed_norm, 0.0, 1.2) * 0.055

			_wind_lp += (wn - _wind_lp) * 0.025
			var wind_sample := (_wind_lp * 0.6 + _road_lp * 0.4) * (0.015 + _bridge_mix * 0.048) * clampf(speed_norm, 0.2, 1.2)

			var mix := eng_sample + road_sample + wind_sample

			# 3. Subtle tunnel comb-delay resonance (gives unmistakable enclosed acoustics)
			if _tunnel_mix > 0.01 and delay_len > 0:
				var delayed := _tunnel_delay_buf[_tunnel_delay_idx]
				_tunnel_delay_buf[_tunnel_delay_idx] = mix + delayed * 0.34
				_tunnel_delay_idx = (_tunnel_delay_idx + 1) % delay_len
				mix = mix + delayed * 0.42 * _tunnel_mix
			elif delay_len > 0:
				_tunnel_delay_buf[_tunnel_delay_idx] = 0.0
				_tunnel_delay_idx = (_tunnel_delay_idx + 1) % delay_len

			# 4. Soft rhythmic tire-flap when flat tire debuff is active
			if flat_tire_active:
				var prev_flap := _flap_phase
				_flap_phase = fmod(_flap_phase + clampf(engine_speed / 4.2, 4.0, 10.5) * dt, 1.0)
				if _flap_phase < prev_flap:
					_flap_env = 1.0
				if _flap_env > 0.008:
					mix += (sin(TAU * _flap_phase * 85.0) * 0.11 + _road_lp * 0.08) * _flap_env
					_flap_env *= 0.992

			out += mix * _drive_env

		# 6. Soft steady rain ambience (muted under tunnel roof)
		if _rain_mix > 0.01:
			var rn := _rng.randf_range(-1.0, 1.0)
			_rain_lp += (rn - _rain_lp) * 0.14
			out += (rn * 0.12 + _rain_lp * 0.88) * 0.055 * _rain_mix

		var s := clampf(out * _duck_gain, -0.92, 0.92)
		_buffer[i] = Vector2(s, s)
	_playback.push_buffer(_buffer)


func _ensure_bgm_buses() -> void:
	_bgm_lpf_effects.clear()
	for bus_name: StringName in BGM_BUS_NAMES:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx < 0:
			idx = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")
		var lpf: AudioEffectLowPassFilter = null
		for ei in AudioServer.get_bus_effect_count(idx):
			var eff := AudioServer.get_bus_effect(idx, ei)
			if eff is AudioEffectLowPassFilter:
				lpf = eff as AudioEffectLowPassFilter
				break
		if lpf == null:
			lpf = AudioEffectLowPassFilter.new()
			lpf.cutoff_hz = BGM_LPF_OPEN_HZ
			lpf.resonance = 0.5
			lpf.db = AudioEffectFilter.FILTER_12DB
			AudioServer.add_bus_effect(idx, lpf)
		else:
			lpf.cutoff_hz = BGM_LPF_OPEN_HZ
		_bgm_lpf_effects.append(lpf)


func _compute_crossfade_mix(t: float, mode: String) -> Dictionary:
	var u := clampf(t, 0.0, 1.0)
	if mode == "vice_in":
		# Dramatic radio/tape-stop drop into Drift Phonk
		var out_t := clampf(u / 0.52, 0.0, 1.0)
		var in_t := clampf((u - 0.25) / 0.50, 0.0, 1.0)
		var in_flt := clampf((u - 0.20) / 0.60, 0.0, 1.0)
		return {
			"active_vol": sin(in_t * PI * 0.5),
			"old_vol": cos(out_t * PI * 0.5),
			"active_hz": exp(lerpf(log(2400.0), log(BGM_LPF_OPEN_HZ), in_flt)),
			"old_hz": exp(lerpf(log(18000.0), log(200.0), out_t)),
			"old_pitch": lerpf(1.0, 0.52, out_t),
		}
	# Smooth LPF filter-sweep crossfade for different genres & tempos ("season" / "vice_out")
	var out_vol_t := clampf(u / 0.62, 0.0, 1.0)
	var out_flt_t := clampf(u / 0.58, 0.0, 1.0)
	var in_vol_t := clampf((u - 0.28) / 0.72, 0.0, 1.0)
	var in_flt_t := clampf((u - 0.24) / 0.76, 0.0, 1.0)
	return {
		"active_vol": sin(in_vol_t * PI * 0.5),
		"old_vol": cos(out_vol_t * PI * 0.5),
		"active_hz": exp(lerpf(log(320.0), log(BGM_LPF_OPEN_HZ), in_flt_t)),
		"old_hz": exp(lerpf(log(18000.0), log(BGM_LPF_CLOSED_HZ), out_flt_t)),
		"old_pitch": 1.0,
	}


func set_bgm_biome(biome_id: String, immediate: bool = false) -> void:
	var target := biome_id if BGM_TRACKS.has(biome_id) else "summer"
	if immediate:
		_bgm_biome = target
		_bgm_xfade = 1.0
		_bgm_transition_mode = "season"
		_bgm_xfade_dur = BGM_XFADE_SEASON_SEC
		_bgm_saved_pos.clear()
		_bgm_active_cutoff_hz = BGM_LPF_OPEN_HZ
		_bgm_outgoing_cutoff_hz = BGM_LPF_OPEN_HZ
		_bgm_outgoing_pitch = 1.0
		_bgm_deck_biomes[_bgm_active_deck] = target
		_bgm_deck_biomes[1 - _bgm_active_deck] = ""
		if not _is_headless and _bgm_decks.size() == 2:
			var other_deck := _bgm_decks[1 - _bgm_active_deck]
			if other_deck.playing:
				other_deck.stop()
			other_deck.pitch_scale = 1.0
			var active_deck := _bgm_decks[_bgm_active_deck]
			active_deck.pitch_scale = 1.0
			for lpf in _bgm_lpf_effects:
				if lpf != null:
					lpf.cutoff_hz = BGM_LPF_OPEN_HZ
			var next_stream: AudioStream = _bgm_streams.get(target)
			if active_deck.stream != next_stream:
				var was_playing := active_deck.playing
				active_deck.stream = next_stream
				if was_playing and next_stream != null:
					active_deck.play(0.0)
		return
	if target == _bgm_biome:
		return
	var prev_biome := _bgm_biome
	if target == "vice_city":
		_bgm_transition_mode = "vice_in"
		_bgm_xfade_dur = BGM_XFADE_VICE_IN_SEC
	elif prev_biome == "vice_city":
		_bgm_transition_mode = "vice_out"
		_bgm_xfade_dur = BGM_XFADE_VICE_OUT_SEC
	else:
		_bgm_transition_mode = "season"
		_bgm_xfade_dur = BGM_XFADE_SEASON_SEC
	var old_idx := _bgm_active_deck
	var new_idx := 1 - _bgm_active_deck
	if not _is_headless and _bgm_decks.size() == 2 and _bgm_decks[old_idx].playing and prev_biome != "vice_city":
		_bgm_saved_pos[prev_biome] = _bgm_decks[old_idx].get_playback_position()
	var can_resume_other := (not _is_headless and _bgm_decks.size() == 2 and _bgm_deck_biomes[new_idx] == target and _bgm_decks[new_idx].playing)
	if can_resume_other:
		_bgm_xfade = clampf(1.0 - _bgm_xfade, 0.0, 1.0)
	else:
		_bgm_xfade = 0.0
		_bgm_deck_biomes[new_idx] = target
		if not _is_headless and _bgm_decks.size() == 2:
			var next_deck := _bgm_decks[new_idx]
			var next_stream: AudioStream = _bgm_streams.get(target)
			next_deck.stream = next_stream
			next_deck.pitch_scale = 1.0
			if _bgm_gain > 0.01 and next_stream != null:
				var start_pos := 0.0
				if target != "vice_city" and prev_biome == "vice_city" and _bgm_saved_pos.has(target):
					var stream_len := maxf(0.2, next_stream.get_length())
					start_pos = clampf(float(_bgm_saved_pos[target]), 0.0, stream_len - 0.1)
				next_deck.play(start_pos)
	_bgm_active_deck = new_idx
	_bgm_biome = target
	var init_mix := _compute_crossfade_mix(_bgm_xfade, _bgm_transition_mode)
	_bgm_active_cutoff_hz = float(init_mix.active_hz)
	_bgm_outgoing_cutoff_hz = float(init_mix.old_hz)
	_bgm_outgoing_pitch = float(init_mix.old_pitch)


func get_active_bgm_biome() -> String:
	return _bgm_biome


func get_bgm_xfade() -> float:
	return _bgm_xfade


func get_bgm_xfade_duration() -> float:
	return _bgm_xfade_dur


func get_bgm_transition_mode() -> String:
	return _bgm_transition_mode


func get_bgm_active_cutoff() -> float:
	return _bgm_active_cutoff_hz


func get_bgm_outgoing_cutoff() -> float:
	return _bgm_outgoing_cutoff_hz


func get_bgm_outgoing_pitch() -> float:
	return _bgm_outgoing_pitch


func _update_bgm(delta: float) -> void:
	if _bgm_xfade < 1.0:
		_bgm_xfade = minf(1.0, _bgm_xfade + delta / maxf(0.1, _bgm_xfade_dur))
	var mix := _compute_crossfade_mix(_bgm_xfade, _bgm_transition_mode)
	_bgm_active_cutoff_hz = float(mix.active_hz)
	_bgm_outgoing_cutoff_hz = float(mix.old_hz)
	_bgm_outgoing_pitch = float(mix.old_pitch)
	if _is_headless or _bgm_decks.size() < 2:
		return
	var should_play := _active and driving_active and not _host_muted and SaveData.sound_enabled
	var target_gain := (1.14 if _bgm_biome == "vice_city" else 1.0) if should_play else 0.0
	var rate := 2.4 if should_play else 4.0
	_bgm_gain = move_toward(_bgm_gain, target_gain, delta * rate)
	var active_w := float(mix.active_vol)
	var old_w := float(mix.old_vol)

	if _bgm_lpf_effects.size() == 2:
		if _bgm_lpf_effects[_bgm_active_deck] != null:
			_bgm_lpf_effects[_bgm_active_deck].cutoff_hz = _bgm_active_cutoff_hz
		if _bgm_lpf_effects[1 - _bgm_active_deck] != null:
			_bgm_lpf_effects[1 - _bgm_active_deck].cutoff_hz = _bgm_outgoing_cutoff_hz

	var active_deck := _bgm_decks[_bgm_active_deck]
	var desired_stream: AudioStream = _bgm_streams.get(_bgm_biome)
	if active_deck.stream != desired_stream:
		active_deck.stream = desired_stream
	var eff_a := _bgm_gain * _duck_gain * active_w
	if eff_a > 0.005 and active_deck.stream != null:
		if not active_deck.playing:
			active_deck.play()
		active_deck.volume_db = BGM_BASE_DB + linear_to_db(clampf(eff_a, 0.0001, 1.25))
		active_deck.pitch_scale = 1.0
	elif active_deck.playing and _bgm_gain <= 0.005:
		active_deck.stop()

	var old_deck := _bgm_decks[1 - _bgm_active_deck]
	var eff_o := _bgm_gain * _duck_gain * old_w
	if eff_o > 0.005 and _bgm_xfade < 0.999 and old_deck.playing:
		old_deck.volume_db = BGM_BASE_DB + linear_to_db(clampf(eff_o, 0.0001, 1.25))
		old_deck.pitch_scale = _bgm_outgoing_pitch
	elif old_deck.playing:
		old_deck.stop()
		old_deck.pitch_scale = 1.0
