extends RefCounted
class_name AudioFxController

var bgm_lpf_idx: int = -1
var sfx_lpf_idx: int = -1
var sfx_reverb_idx: int = -1

var filter_tween: Tween = null
var overdrive_timer: float = 0.0
var env_state: String = "menu"

func ensure_bus_layout() -> void:
	_ensure_bus("BGM", "Master")
	_ensure_bus("SFX", "Master")
	_ensure_bus("UI", "Master")
	var bgm_i := AudioServer.get_bus_index("BGM")
	var sfx_i := AudioServer.get_bus_index("SFX")
	bgm_lpf_idx = _ensure_effect(bgm_i, AudioEffectLowPassFilter, func(fx): fx.cutoff_hz = 20000.0)
	sfx_lpf_idx = _ensure_effect(sfx_i, AudioEffectLowPassFilter, func(fx): fx.cutoff_hz = 20000.0)
	sfx_reverb_idx = _ensure_effect(sfx_i, AudioEffectReverb, func(fx):
		fx.room_size = 0.65
		fx.wet = 0.35
		AudioServer.set_bus_effect_enabled(sfx_i, AudioServer.get_bus_effect_count(sfx_i) - 1, false))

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
