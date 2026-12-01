extends Node
class_name AudioSystem

signal beat_triggered(energy: float)
signal sonic_shockwave_triggered
signal settings_changed

const SFX_POOL_SIZE: int = 12
const UI_POOL_SIZE: int = 4

static var active_instance: AudioSystem = null

@export var bgm_menu_override: AudioStream
@export var bgm_combat_override: AudioStream
@export var bgm_boss_override: AudioStream

var settings_path: String = "user://audio_settings.cfg"
var master_volume: float = 1.0
var bgm_volume: float = 0.22
var sfx_volume: float = 0.85
var is_muted: bool = false
var beat_sync_enabled: bool = true
var mic_enabled: bool = false
var beat_sensitivity: float = 1.45
var haptics_enabled: bool = true

var streams: Dictionary = {}
var sfx_pool: Array[AudioStreamPlayer2D] = []
var ui_pool: Array[AudioStreamPlayer] = []
var bgm_player_a: AudioStreamPlayer
var bgm_player_b: AudioStreamPlayer
var active_bgm_is_a: bool = true
var current_bgm_key: String = ""
var laser_player: AudioStreamPlayer
var mic_player: AudioStreamPlayer

var fx: AudioFxController = AudioFxController.new()
var sfx_reverb_idx: int = -1
var env_state: String = "menu"
var bgm_pitch_target: float = 1.0
var bass_energy: float = 0.0
var mid_energy: float = 0.0
var beat_count: int = 0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _sfx_cursor: int = 0
var _ui_cursor: int = 0
var _is_ready_done: bool = false
var _last_haptic_tick_ms: int = -1000
var last_haptic_ms: int = 0
var last_haptic_amp: float = 0.0
var haptic_trigger_count: int = 0
var _coin_streak: int = -1
var _last_coin_tick_ms: int = -2000
var last_coin_pitch: float = 1.0

static func get_instance(caller: Node = null) -> AudioSystem:
	if caller and caller.is_inside_tree():
		var root_sm := caller.get_tree().root.get_node_or_null("SoundManager")
		if root_sm is AudioSystem:
			return root_sm
	if active_instance == null:
		var tree := Engine.get_main_loop() as SceneTree
		if tree and tree.root:
			var autoload_sm := tree.root.get_node_or_null("SoundManager")
			if autoload_sm is AudioSystem:
				return autoload_sm
	return active_instance

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and active_instance == self:
		active_instance = null

func _ready() -> void:
	active_instance = self
	if _is_ready_done:
		return
	_is_ready_done = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 424242
	fx.ensure_bus_layout()
	sfx_reverb_idx = fx.sfx_reverb_idx
	_setup_players()
	streams = AudioSynth.build_default_streams(_rng)
	if bgm_menu_override: streams["bgm_menu"] = bgm_menu_override
	if bgm_combat_override: streams["bgm_combat"] = bgm_combat_override
	if bgm_boss_override: streams["bgm_boss"] = bgm_boss_override
	load_settings()

func _setup_players() -> void:
	bgm_player_a = _make_player("BGM", "BGMA")
	bgm_player_b = _make_player("BGM", "BGMB")
	laser_player = _make_player("SFX", "LaserLoop")
	laser_player.volume_db = -8.0
	for i in range(SFX_POOL_SIZE):
		var p2d := AudioStreamPlayer2D.new()
		p2d.bus = &"SFX"
		p2d.max_distance = 1600.0
		p2d.panning_strength = 1.4
		add_child(p2d)
		sfx_pool.append(p2d)
	for i in range(UI_POOL_SIZE):
		ui_pool.append(_make_player("UI", "UI%d" % i))

func _make_player(bus_name: String, node_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = node_name
	p.bus = StringName(bus_name)
	add_child(p)
	return p

func get_bgm_stream(key: String) -> AudioStream: return streams.get("bgm_" + key, null)
func get_sfx_stream(key: String) -> AudioStream: return streams.get(key, null)
func get_bgm_lowpass_effect() -> AudioEffectLowPassFilter: return fx.get_bgm_lowpass()
func get_tier_pitch(tier: int) -> float: return {4: 0.65, 3: 0.90, 2: 1.15, 1: 1.45}.get(tier, 1.0)
func get_combo_pitch(combo_step: int) -> float: return clampf(0.90 + float(combo_step) * 0.045, 0.90, 1.45)

func set_bus_volume(bus_name: String, linear_val: float) -> void:
	var clamped := clampf(linear_val, 0.0001, 1.0)
	match bus_name:
		"Master": master_volume = clampf(linear_val, 0.0, 1.0)
		"BGM": bgm_volume = clampf(linear_val, 0.0, 1.0)
		"SFX": sfx_volume = clampf(linear_val, 0.0, 1.0)
	var idx := AudioServer.get_bus_index(bus_name)
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, -80.0 if linear_val <= 0.001 else linear_to_db(clamped))
		if bus_name == "SFX" and AudioServer.get_bus_index("UI") != -1:
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index("UI"), AudioServer.get_bus_volume_db(idx))
	settings_changed.emit()

func set_muted(muted: bool) -> void:
	is_muted = muted
	AudioServer.set_bus_mute(0, is_muted)
	settings_changed.emit()

func set_beat_sync_enabled(enabled: bool) -> void:
	beat_sync_enabled = enabled
	if not enabled: fx._beat_window_left = 0.0
	settings_changed.emit()

func set_beat_sensitivity(val: float) -> void:
	beat_sensitivity = clampf(val, 1.05, 2.5)
	settings_changed.emit()

func set_mic_enabled(enabled: bool) -> void:
	mic_enabled = enabled
	if enabled and ProjectSettings.get_setting("audio/driver/enable_input", false):
		mic_player = fx.setup_mic(self, mic_player)
	elif mic_player:
		mic_player.stop()
	settings_changed.emit()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "cfg_ver", 2)
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "bgm", bgm_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "muted", is_muted)
	cfg.set_value("audio", "beat_sync", beat_sync_enabled)
	cfg.set_value("audio", "mic", mic_enabled)
	cfg.set_value("audio", "beat_sens", beat_sensitivity)
	cfg.save(settings_path)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) == OK:
		var ver := int(cfg.get_value("audio", "cfg_ver", 1))
		master_volume = float(cfg.get_value("audio", "master", 1.0))
		bgm_volume = float(cfg.get_value("audio", "bgm", 0.22))
		if ver < 2 and bgm_volume > 0.30:
			bgm_volume = 0.22
		sfx_volume = float(cfg.get_value("audio", "sfx", 0.85))
		is_muted = bool(cfg.get_value("audio", "muted", false))
		beat_sync_enabled = bool(cfg.get_value("audio", "beat_sync", true))
		mic_enabled = bool(cfg.get_value("audio", "mic", false))
		beat_sensitivity = float(cfg.get_value("audio", "beat_sens", 1.45))
	set_bus_volume("Master", master_volume)
	set_bus_volume("BGM", bgm_volume)
	set_bus_volume("SFX", sfx_volume)
	set_muted(is_muted)

func play_bgm(key: String, fade_sec: float = 0.5) -> void:
	if current_bgm_key == key and _active_bgm().playing:
		return
	var st := get_bgm_stream(key)
	if st == null:
		return
	current_bgm_key = key
	var incoming := bgm_player_b if active_bgm_is_a else bgm_player_a
	var outgoing := bgm_player_a if active_bgm_is_a else bgm_player_b
	active_bgm_is_a = not active_bgm_is_a
	incoming.stream = st
	incoming.pitch_scale = bgm_pitch_target
	if is_inside_tree() and fade_sec > 0.05:
		incoming.volume_db = -40.0
		incoming.play()
		var tw := create_tween().set_parallel(true)
		tw.tween_property(incoming, "volume_db", 0.0, fade_sec)
		if outgoing.playing:
			tw.tween_property(outgoing, "volume_db", -40.0, fade_sec)
			tw.chain().tween_callback(outgoing.stop)
	else:
		if outgoing.playing: outgoing.stop()
		incoming.volume_db = 0.0
		if incoming.is_inside_tree(): incoming.play()

func _active_bgm() -> AudioStreamPlayer:
	return bgm_player_a if active_bgm_is_a else bgm_player_b

func play_sfx(key: String, pos_x: float = 360.0, pitch: float = 1.0, vol_db: float = 0.0) -> void:
	var st := get_sfx_stream(key)
	if st == null or sfx_pool.is_empty():
		return
	var p := sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % sfx_pool.size()
	p.stop()
	p.stream = st
	p.global_position = Vector2(clampf(pos_x, 0.0, 720.0), 640.0)
	p.pitch_scale = clampf(pitch * _rng.randf_range(0.95, 1.05), 0.4, 2.2)
	p.volume_db = vol_db
	if p.is_inside_tree(): p.play()

func play_ui(key: String) -> void:
	var st := get_sfx_stream(key)
	if st == null or ui_pool.is_empty():
		return
	var p := ui_pool[_ui_cursor]
	_ui_cursor = (_ui_cursor + 1) % ui_pool.size()
	p.stop()
	p.stream = st
	if p.is_inside_tree(): p.play()

func play_shoot(is_beat_boost: bool = false, pos_x: float = 360.0) -> void:
	play_sfx("beat_shot" if is_beat_boost else "shoot", pos_x, 1.08 if is_beat_boost else 1.0, 0.0 if is_beat_boost else -4.0)

func play_hit(combo_step: int, pos_x: float = 360.0) -> void:
	play_sfx("hit", pos_x, get_combo_pitch(combo_step), -2.0)
	trigger_haptic(14, 0.34, 65)

func play_rock_bounce(tier: int, pos_x: float = 360.0) -> void:
	play_sfx("bounce", pos_x, get_tier_pitch(tier), -2.0 if tier >= 3 else -7.0)

func play_rock_pop(tier: int, pos_x: float = 360.0) -> void:
	play_sfx("pop", pos_x, get_tier_pitch(tier), 1.0 if tier >= 3 else -2.0)
	trigger_haptic(45 if tier >= 3 else 28, 0.80 if tier >= 3 else 0.58, 40)

func play_coin(pos_x: float = 360.0) -> void:
	var now_ms := Time.get_ticks_msec()
	_coin_streak = mini(_coin_streak + 1, 8) if (now_ms - _last_coin_tick_ms) <= 950 else 0
	_last_coin_tick_ms = now_ms
	last_coin_pitch = clampf(1.0 + float(_coin_streak) * 0.045, 1.0, 1.36)
	play_sfx("coin", pos_x, last_coin_pitch, -1.5)
	trigger_haptic(10, 0.24, 45)

func trigger_haptic(duration_ms: int = 16, amplitude: float = 0.35, min_cooldown_ms: int = 65) -> bool:
	if not haptics_enabled or duration_ms <= 0:
		return false
	var now_ms := Time.get_ticks_msec()
	var clamped_amp := clampf(amplitude, 0.0, 1.0)
	var override := clamped_amp > last_haptic_amp + 0.15
	if not override and (now_ms - _last_haptic_tick_ms) < min_cooldown_ms:
		return false
	_last_haptic_tick_ms = now_ms
	last_haptic_ms = duration_ms
	last_haptic_amp = clamped_amp
	haptic_trigger_count += 1
	Input.vibrate_handheld(duration_ms, clamped_amp)
	return true

func set_laser_active(active: bool) -> void:
	if laser_player == null:
		return
	if active:
		if not laser_player.playing:
			laser_player.stream = get_sfx_stream("laser")
			if laser_player.is_inside_tree(): laser_player.play()
		set_environment_state("overdrive")
	else:
		laser_player.stop()
		if env_state == "overdrive": set_environment_state("combat")

func set_environment_state(state: String, immediate: bool = false) -> void:
	env_state = state
	fx.apply_environment_state(self, state, immediate)

func set_wave_intensity(wave_num: int, total_waves: int, is_boss: bool, active_enemies: int) -> void:
	var progress := clampf(float(maxi(0, wave_num - 1)) / float(maxi(1, total_waves)), 0.0, 1.0)
	bgm_pitch_target = 1.0 + progress * 0.07 + (0.05 if is_boss else 0.0) + clampf(float(active_enemies) * 0.008, 0.0, 0.06)
	if _active_bgm(): _active_bgm().pitch_scale = bgm_pitch_target
	if is_boss and env_state == "combat":
		play_bgm("boss", 0.6)

func _process(delta: float) -> void:
	if fx.overdrive_timer > 0.0 and env_state == "overdrive":
		fx.overdrive_timer -= delta
		if fx.overdrive_timer <= 0.0: set_environment_state("combat")
	if fx.spectrum_inst and _active_bgm().playing:
		var bass := fx.spectrum_inst.get_magnitude_for_frequency_range(20.0, 180.0).length()
		var mid := fx.spectrum_inst.get_magnitude_for_frequency_range(200.0, 2000.0).length()
		process_spectrum_energy(bass, mid, delta)
	else:
		fx.decay_timers(delta)
		bass_energy = fx.bass_energy
	if mic_enabled and fx.poll_mic_peak():
		trigger_sonic_shockwave()

func process_spectrum_energy(raw_bass: float, raw_mid: float, delta: float) -> void:
	var hit_beat := fx.process_spectrum(raw_bass, raw_mid, delta, beat_sync_enabled, beat_sensitivity)
	bass_energy = fx.bass_energy
	mid_energy = fx.mid_energy
	beat_count = fx.beat_count
	if hit_beat:
		beat_triggered.emit(bass_energy)

func is_beat_window_active() -> bool:
	return fx.is_beat_window_active(beat_sync_enabled)

func trigger_sonic_shockwave() -> void:
	play_sfx("powerup", 360.0, 0.75, 2.0)
	set_environment_state("overdrive")
	sonic_shockwave_triggered.emit()
