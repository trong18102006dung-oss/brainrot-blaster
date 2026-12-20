extends RefCounted
class_name AudioSynth

const SAMPLE_RATE: int = 22050
const AUDIO_EXTS: Array[String] = ["ogg", "mp3", "wav"]

static func load_custom_stream(folder: String, key: String) -> AudioStream:
	for ext in AUDIO_EXTS:
		var path := "res://assets/audio/%s/%s.%s" % [folder, key, ext]
		if ResourceLoader.exists(path):
			var res := ResourceLoader.load(path)
			if res is AudioStream:
				return res
	return null

static func build_default_streams(rng: RandomNumberGenerator) -> Dictionary:
	return {
		"bgm_menu": _load_or("bgm", "menu", func(): return _make_menu_bgm()),
		"bgm_combat": _load_or("bgm", "combat", func(): return _make_combat_bgm(false)),
		"bgm_boss": _load_or("bgm", "boss", func(): return _make_combat_bgm(true)),
		"shoot": _load_or("sfx", "shoot", func(): return _make_sweep(0.075, 760.0, 260.0, 0.34, false)),
		"hit": _load_or("sfx", "hit", func(): return _make_bup_hit()),
		"pop": _load_or("sfx", "pop", func(): return _make_noise_pop(0.16, 0.65, rng)),
		"fall": _load_or("sfx", "fall", func(): return _make_rock_fall(rng)),
		"land": _load_or("sfx", "land", func(): return _make_rock_land(rng)),
		"bounce": _load_or("sfx", "bounce", func(): return _make_rock_bounce()),
		"coin": _load_or("sfx", "coin", func(): return _make_coin_collect()),
		"powerup": _load_or("sfx", "powerup", func(): return _make_arp(0.28, [523.25, 659.25, 783.99, 1046.5], 0.52)),
		"shield_break": _load_or("sfx", "shield_break", func(): return _make_noise_pop(0.26, 0.75, rng)),
		"laser": _load_or("sfx", "laser", func(): return _make_laser_loop()),
		"die": _load_or("sfx", "die", func(): return _make_sweep(0.36, 280.0, 42.0, 0.72, false)),
		"click": _load_or("ui", "click", func(): return _make_sweep(0.045, 720.0, 980.0, 0.38, false)),
		"victory": _load_or("ui", "victory", func(): return _make_arp(0.48, [523.25, 659.25, 783.99, 1046.5], 0.58)),
		"gameover": _load_or("ui", "gameover", func(): return _make_arp(0.45, [392.0, 349.23, 311.13, 261.63], 0.55)),
	}

static func _load_or(folder: String, key: String, fallback: Callable) -> AudioStream:
	var custom := load_custom_stream(folder, key)
	return custom if custom != null else fallback.call()

static func _pack_wav(samples_f: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples_f.size())
	for i in range(samples_f.size()):
		data[i] = clampi(int(samples_f[i] * 127.0 + 128.0), 0, 255)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples_f.size()
	return wav

static func _make_bup_hit() -> AudioStreamWAV:
	# Soft rounded bubble-thud ("bup"): fast convex drop 195Hz -> 58Hz in 68ms
	var dur := 0.068
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var freq := lerpf(58.0, 195.0, pow(1.0 - t, 2.3))
		phase += TAU * freq / float(SAMPLE_RATE)
		var att := minf(1.0, t / 0.05)
		var env := att * pow(1.0 - t, 1.25)
		var body := sin(phase) + sin(phase * 2.0) * 0.16 * (1.0 - t)
		buf[i] = clampf(body * env * 0.62, -0.95, 0.95)
	return _pack_wav(buf, false)

static func _make_coin_collect() -> AudioStreamWAV:
	# Bright metallic coin collect ("kling-ting!"): 42ms B5 grace note into crystalline E6+E7 shimmer
	var dur := 0.25
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	var over_p := 0.0
	for i in range(n):
		var t_sec := float(i) / float(SAMPLE_RATE)
		var in_ring := t_sec >= 0.042
		var base_f := 1318.51 if in_ring else 987.77
		phase += TAU * base_f / float(SAMPLE_RATE)
		over_p += TAU * (base_f * 2.0) / float(SAMPLE_RATE)
		var att := minf(1.0, t_sec / 0.004)
		var decay := exp(-((t_sec - 0.042) if in_ring else t_sec) * 9.5) * (1.0 - pow(t_sec / dur, 4.0))
		var tone := sin(phase) + sin(over_p) * (0.30 if in_ring else 0.18)
		buf[i] = clampf(tone * att * decay * 0.52, -0.95, 0.95)
	return _pack_wav(buf, false)

static func _make_rock_fall(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# Aerodynamic downward drop whoosh (540Hz -> 145Hz + soft air rush, 220ms)
	var dur := 0.22
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var freq := lerpf(540.0, 145.0, pow(t, 0.85))
		phase += TAU * freq / float(SAMPLE_RATE)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.16)
		var env := sin(PI * t) * (1.0 - t * 0.25)
		buf[i] = clampf((sin(phase) * 0.36 + lp * 0.44) * env * 0.65, -0.95, 0.95)
	return _pack_wav(buf, false)

static func _make_rock_land(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# Heavy ground impact thud (145Hz -> 36Hz convex sub-punch + earthy hit transient, 150ms)
	var dur := 0.15
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var freq := lerpf(36.0, 145.0, pow(1.0 - t, 3.0))
		phase += TAU * freq / float(SAMPLE_RATE)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.28)
		var thud := sin(phase) * pow(1.0 - t, 1.4)
		var grit := lp * exp(-t * 22.0) * 0.55
		buf[i] = clampf((thud * 0.78 + grit) * 0.88, -0.95, 0.95)
	return _pack_wav(buf, false)

static func _make_rock_bounce() -> AudioStreamWAV:
	# Springy upward elastic boing (135Hz -> 385Hz -> 240Hz with warm harmonic, 175ms)
	var dur := 0.175
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var rise := sin(minf(1.0, t * 1.55) * PI * 0.5)
		var freq := 135.0 + 250.0 * rise - 110.0 * maxf(0.0, t - 0.55)
		phase += TAU * freq / float(SAMPLE_RATE)
		var att := minf(1.0, t / 0.04)
		var env := att * pow(1.0 - t, 1.15)
		var tone := sin(phase) + sin(phase * 2.0) * 0.22 * (1.0 - t)
		buf[i] = clampf(tone * env * 0.68, -0.95, 0.95)
	return _pack_wav(buf, false)

static func _make_sweep(dur: float, f0: float, f1: float, vol: float, loop: bool) -> AudioStreamWAV:
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		phase += TAU * lerpf(f0, f1, t) / float(SAMPLE_RATE)
		buf[i] = sin(phase) * (1.0 - t) * vol
	return _pack_wav(buf, loop)

static func _make_arp(dur: float, notes: Array, vol: float) -> AudioStreamWAV:
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	var count := notes.size()
	for i in range(n):
		var t := float(i) / float(n)
		var idx := mini(int(t * count), count - 1)
		var local_t := fmod(t * count, 1.0)
		phase += TAU * float(notes[idx]) / float(SAMPLE_RATE)
		buf[i] = sin(phase) * (1.0 - local_t * 0.6) * (1.0 - t * 0.4) * vol
	return _pack_wav(buf)

static func _make_noise_pop(dur: float, vol: float, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp := 0.0
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), lerpf(0.75, 0.2, t))
		phase += TAU * lerpf(240.0, 65.0, t) / float(SAMPLE_RATE)
		buf[i] = (lp * 0.65 + sin(phase) * 0.35) * (1.0 - t) * vol
	return _pack_wav(buf)

static func _make_laser_loop() -> AudioStreamWAV:
	# Seamless 1.0s warm crystalline plasma hum (integer cycles = zero loop click)
	var dur := 1.0
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var shimmer := 0.75 + 0.25 * sin(TAU * 3.0 * t)
		var tone := sin(TAU * 110.0 * t) * 0.65 + sin(TAU * 220.0 * t) * 0.20
		buf[i] = tone * shimmer * 0.14
	return _pack_wav(buf, true)

static func _make_menu_bgm() -> AudioStreamWAV:
	# 110 BPM chill 4-beat arcade puzzle loop
	var dur := (60.0 / 110.0) * 4.0
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var chords := [261.63, 329.63, 392.0, 329.63, 293.66, 349.23, 440.0, 392.0]
	var phase := 0.0
	var bass_p := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var step := int(t / (dur / 8.0)) % 8
		var local := fmod(t, dur / 8.0) / (dur / 8.0)
		phase += TAU * chords[step] / float(SAMPLE_RATE)
		bass_p += TAU * (chords[step] * 0.5) / float(SAMPLE_RATE)
		buf[i] = (sin(phase) * 0.14 * (1.0 - local * 0.7) + sin(bass_p) * 0.11)
	return _pack_wav(buf, true)

static func _make_combat_bgm(intense: bool) -> AudioStreamWAV:
	# 128 BPM (or 140 BPM boss) loop with clear 55-120 Hz bass kick at moderate background gain
	var bpm := 140.0 if intense else 128.0
	var beat_sec := 60.0 / bpm
	var dur := beat_sec * 4.0
	var n := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var bass_notes := [110.0, 110.0, 130.81, 146.83] if not intense else [98.0, 116.54, 130.81, 146.83]
	var lead_notes := [440.0, 523.25, 659.25, 587.33, 440.0, 523.25, 783.99, 659.25]
	var kick_p := 0.0
	var lead_p := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var beat_pos := fmod(t, beat_sec) / beat_sec
		var beat_idx := int(t / beat_sec) % 4
		var kick_freq := lerpf(135.0, 52.0, clampf(beat_pos * 4.5, 0.0, 1.0))
		kick_p += TAU * kick_freq / float(SAMPLE_RATE)
		var kick_env := exp(-beat_pos * 8.0) * 0.36
		var lead_idx := int(t / (beat_sec * 0.5)) % 8
		lead_p += TAU * lead_notes[lead_idx] / float(SAMPLE_RATE)
		var bass_p := sin(TAU * bass_notes[beat_idx] * t) * 0.11
		var lead_env := (1.0 - fmod(t, beat_sec * 0.5) / (beat_sec * 0.5)) * (0.14 if intense else 0.10)
		buf[i] = clampf(sin(kick_p) * kick_env + bass_p + sin(lead_p) * lead_env, -0.75, 0.75)
	return _pack_wav(buf, true)
