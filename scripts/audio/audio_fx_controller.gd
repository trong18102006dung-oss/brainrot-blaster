extends RefCounted
class_name AudioFxController

const BEAT_WINDOW_SEC: float = 0.24
const BEAT_COOLDOWN_SEC: float = 0.22

var bgm_lpf_idx: int = -1
var bgm_spectrum_idx: int = -1
var sfx_lpf_idx: int = -1
var sfx_reverb_idx: int = -1
var mic_capture_idx: int = -1

var spectrum_inst: AudioEffectSpectrumAnalyzerInstance = null
var mic_capture_inst: AudioEffectCapture = null
var filter_tween: Tween = null
var overdrive_timer: float = 0.0

var env_state: String = "menu"
var bass_energy: float = 0.0
var mid_energy: float = 0.0
var beat_count: int = 0
var _rolling_bass: float = 0.03
var _beat_window_left: float = 0.0
var _beat_cooldown_left: float = 0.0
var _mic_cooldown_left: float = 0.0

func ensure_bus_layout() -> void:
	_ensure_bus("BGM", "Master")
	_ensure_bus("SFX", "Master")
	_ensure_bus("UI", "Master")
	var bgm_i := AudioServer.get_bus_index("BGM")
	var sfx_i := AudioServer.get_bus_index("SFX")
	bgm_lpf_idx = _ensure_effect(bgm_i, AudioEffectLowPassFilter, func(fx): fx.cutoff_hz = 20000.0)
	bgm_spectrum_idx = _ensure_effect(bgm_i, AudioEffectSpectrumAnalyzer, func(_fx): pass)
	sfx_lpf_idx = _ensure_effect(sfx_i, AudioEffectLowPassFilter, func(fx): fx.cutoff_hz = 20000.0)
	sfx_reverb_idx = _ensure_effect(sfx_i, AudioEffectReverb, func(fx):
		fx.room_size = 0.65
		fx.wet = 0.35
		AudioServer.set_bus_effect_enabled(sfx_i, AudioServer.get_bus_effect_count(sfx_i) - 1, false))
	spectrum_inst = AudioServer.get_bus_effect_instance(bgm_i, bgm_spectrum_idx) as AudioEffectSpectrumAnalyzerInstance

func _ensure_bus(bus_name: String, send_to: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	var idx := AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, send_to)

func _ensure_effect(bus_idx: int, effect_cls: Variant, setup_cb: Callable) -> int:
	for i in range(AudioServer.get_bus_effect_count(bus_idx)):
		if is_instance_of(AudioServer.get_bus_effect(bus_idx, i), effect_cls):
			return i
	var fx: AudioEffect = effect_cls.new()
	AudioServer.add_bus_effect(bus_idx, fx)
	var new_idx := AudioServer.get_bus_effect_count(bus_idx) - 1
	setup_cb.call(fx)
	return new_idx

func get_bgm_lowpass() -> AudioEffectLowPassFilter:
	var bgm_i := AudioServer.get_bus_index("BGM")
	if bgm_i == -1 or bgm_lpf_idx == -1:
		return null
	return AudioServer.get_bus_effect(bgm_i, bgm_lpf_idx) as AudioEffectLowPassFilter

func apply_environment_state(host: Node, state: String, immediate: bool) -> void:
	env_state = state
	var target_hz := 20000.0
	var enable_reverb := false
	match state:
		"menu": target_hz = 2200.0
		"paused", "gameover": target_hz = 750.0
		"overdrive":
			target_hz = 20000.0
			enable_reverb = true
			overdrive_timer = 1.6
		"combat", "victory": target_hz = 20000.0
	var bgm_lpf := get_bgm_lowpass()
	var sfx_i := AudioServer.get_bus_index("SFX")
	var sfx_lpf := AudioServer.get_bus_effect(sfx_i, sfx_lpf_idx) as AudioEffectLowPassFilter if sfx_i != -1 and sfx_lpf_idx != -1 else null
	if sfx_i != -1 and sfx_reverb_idx != -1:
		AudioServer.set_bus_effect_enabled(sfx_i, sfx_reverb_idx, enable_reverb)
	if filter_tween and filter_tween.is_valid():
		filter_tween.kill()
	if immediate or not host.is_inside_tree():
		if bgm_lpf: bgm_lpf.cutoff_hz = target_hz
		if sfx_lpf: sfx_lpf.cutoff_hz = target_hz
	else:
		filter_tween = host.create_tween().set_parallel(true)
		if bgm_lpf: filter_tween.tween_property(bgm_lpf, "cutoff_hz", target_hz, 0.35)
		if sfx_lpf: filter_tween.tween_property(sfx_lpf, "cutoff_hz", target_hz, 0.35)

func decay_timers(delta: float) -> void:
	_beat_window_left = maxf(0.0, _beat_window_left - delta)
	_beat_cooldown_left = maxf(0.0, _beat_cooldown_left - delta)
	_mic_cooldown_left = maxf(0.0, _mic_cooldown_left - delta)
	bass_energy = maxf(0.0, bass_energy - delta * 2.5)

func process_spectrum(raw_bass: float, raw_mid: float, delta: float, beat_sync: bool, sensitivity: float) -> bool:
	decay_timers(delta)
	var norm_bass := clampf(raw_bass * 4.2, 0.0, 1.0)
	bass_energy = maxf(norm_bass, lerpf(bass_energy, norm_bass, minf(1.0, delta * 14.0)))
	mid_energy = clampf(raw_mid * 5.0, 0.0, 1.0)
	var prev_avg := _rolling_bass
	_rolling_bass = lerpf(_rolling_bass, maxf(0.012, raw_bass), minf(1.0, delta * 3.5))
	if beat_sync and _beat_cooldown_left <= 0.0 and raw_bass > prev_avg * sensitivity and raw_bass > 0.05:
		_beat_window_left = BEAT_WINDOW_SEC
		_beat_cooldown_left = BEAT_COOLDOWN_SEC
		beat_count += 1
		return true
	return false

func is_beat_window_active(beat_sync: bool) -> bool:
	return beat_sync and _beat_window_left > 0.0

func setup_mic(host: Node, existing_player: AudioStreamPlayer) -> AudioStreamPlayer:
	_ensure_bus("Mic", "Master")
	var mic_i := AudioServer.get_bus_index("Mic")
	AudioServer.set_bus_mute(mic_i, true)
	mic_capture_idx = _ensure_effect(mic_i, AudioEffectCapture, func(_fx): pass)
	mic_capture_inst = AudioServer.get_bus_effect(mic_i, mic_capture_idx) as AudioEffectCapture
	var p := existing_player
	if p == null:
		p = AudioStreamPlayer.new()
		p.name = "MicIn"
		p.bus = &"Mic"
		p.stream = AudioStreamMicrophone.new()
		host.add_child(p)
	if not p.playing:
		p.play()
	return p

func poll_mic_peak() -> bool:
	if mic_capture_inst == null or _mic_cooldown_left > 0.0:
		return false
	var frames := mic_capture_inst.get_frames_available()
	if frames <= 0:
		return false
	var buf := mic_capture_inst.get_buffer(mini(frames, 512))
	var peak := 0.0
	for s in buf:
		peak = maxf(peak, maxf(absf(s.x), absf(s.y)))
	if peak > 0.28:
		_mic_cooldown_left = 3.0
		return true
	return false

static func update_visuals(sm: AudioSystem, beat_badge: Control, bg_img: Control, eq_box: Control, eq_visible: bool) -> void:
	if beat_badge:
		beat_badge.visible = sm.is_beat_window_active()
	if bg_img:
		var glow := 1.0 + sm.bass_energy * 0.16
		bg_img.modulate = Color(glow, glow, glow + sm.mid_energy * 0.08, 1.0)
	if eq_box and eq_visible:
		var bars := eq_box.get_children()
		for i in range(bars.size()):
			var b := bars[i] as Control
			var e := sm.bass_energy if i < 2 else sm.mid_energy
			if b: b.custom_minimum_size.y = 10.0 + clampf(e * (1.0 + float(i) * 0.12), 0.0, 1.0) * 34.0
