extends RefCounted

func test_level1_bus_layout_and_pools() -> String:
	var sm_script = load("res://scripts/sound_manager.gd")
	if sm_script == null:
		return "Missing res://scripts/sound_manager.gd"
	var sm = sm_script.new()
	if sm == null:
		return "Failed to instantiate sound_manager.gd"
	sm._ready()
	for bus_name in ["Master", "BGM", "SFX", "UI"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			sm.free()
			return "Missing AudioServer bus: " + bus_name
	if sm.sfx_pool.size() < 8:
		sm.free()
		return "SFX pool must have >= 8 AudioStreamPlayer2D channels, got %d" % sm.sfx_pool.size()
	if sm.ui_pool.size() < 2:
		sm.free()
		return "UI pool must have >= 2 AudioStreamPlayer channels, got %d" % sm.ui_pool.size()
	for key in ["menu", "combat", "boss"]:
		if sm.get_bgm_stream(key) == null:
			sm.free()
			return "Missing fallback/loaded BGM stream for key: " + key
	for key in ["shoot", "hit", "pop", "bounce", "coin", "powerup", "shield_break", "laser", "die", "beat_shot", "click", "victory", "gameover"]:
		if sm.get_sfx_stream(key) == null:
			sm.free()
			return "Missing fallback/loaded SFX/UI stream for key: " + key
	sm.free()
	return ""

func test_level1_settings_persistence_and_real_mute() -> String:
	var sm_script = load("res://scripts/sound_manager.gd")
	if sm_script == null:
		return "Missing res://scripts/sound_manager.gd"
	var cfg_path = "user://test_audio_settings.cfg"
	var sm = sm_script.new()
	if sm == null:
		return "Failed to instantiate sound_manager.gd"
	sm.settings_path = cfg_path
	sm._ready()
	sm.set_bus_volume("BGM", 0.35)
	sm.set_bus_volume("SFX", 0.60)
	sm.set_muted(true)
	sm.save_settings()
	
	if not AudioServer.is_bus_mute(0):
		sm.set_muted(false)
		sm.free()
		return "set_muted(true) must actually mute AudioServer Master bus 0"
	var bgm_idx = AudioServer.get_bus_index("BGM")
	if abs(AudioServer.get_bus_volume_db(bgm_idx) - linear_to_db(0.35)) > 0.1:
		sm.set_muted(false)
		sm.free()
		return "BGM bus dB did not match linear_to_db(0.35)"
	sm.free()
	
	var sm2 = sm_script.new()
	sm2.settings_path = cfg_path
	sm2._ready()
	if abs(sm2.bgm_volume - 0.35) > 0.01 or abs(sm2.sfx_volume - 0.60) > 0.01 or not sm2.is_muted:
		var msg = "Loaded settings mismatch: bgm=%.2f sfx=%.2f muted=%s" % [sm2.bgm_volume, sm2.sfx_volume, str(sm2.is_muted)]
		sm2.set_muted(false)
		sm2.free()
		return msg
	sm2.set_muted(false)
	sm2.set_bus_volume("BGM", 0.85)
	sm2.set_bus_volume("SFX", 0.90)
	sm2.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg_path))
	return ""

func test_level2_dsp_filters_and_environment_state() -> String:
	var sm_script = load("res://scripts/sound_manager.gd")
	if sm_script == null:
		return "Missing res://scripts/sound_manager.gd"
	var sm = sm_script.new()
	if sm == null:
		return "Failed to instantiate sound_manager.gd"
	sm._ready()
	
	sm.set_environment_state("paused", true)
	var bgm_lpf = sm.get_bgm_lowpass_effect()
	if bgm_lpf == null or bgm_lpf.cutoff_hz > 950.0:
		sm.free()
		return "Paused environment must lower BGM LowPass cutoff <= 950 Hz"
		
	sm.set_environment_state("combat", true)
	if bgm_lpf.cutoff_hz < 18000.0:
		sm.free()
		return "Combat environment must open BGM LowPass cutoff >= 18000 Hz"
		
	sm.set_environment_state("overdrive", true)
	var sfx_idx = AudioServer.get_bus_index("SFX")
	if not AudioServer.is_bus_effect_enabled(sfx_idx, sm.sfx_reverb_idx):
		sm.free()
		return "Overdrive environment must enable SFX AudioEffectReverb"
		
	sm.set_wave_intensity(3, 3, true, 6)
	if sm.bgm_pitch_target < 1.05:
		sm.free()
		return "Boss wave intensity must raise bgm_pitch_target >= 1.05, got %.2f" % sm.bgm_pitch_target
		
	if sm.get_tier_pitch(4) >= sm.get_tier_pitch(1):
		sm.free()
		return "Boss Tier 4 bounce pitch must be lower than Tier 1"
	if sm.get_combo_pitch(8) <= sm.get_combo_pitch(0):
		sm.free()
		return "Combo hit pitch must climb as combo increases"
	sm.set_environment_state("combat", true)
	sm.free()
	return ""

func test_level3_spectrum_beat_and_gameplay_binding() -> String:
	var sm_script = load("res://scripts/sound_manager.gd")
	if sm_script == null:
		return "Missing res://scripts/sound_manager.gd"
	var sm = sm_script.new()
	if sm == null:
		return "Failed to instantiate sound_manager.gd"
	sm._ready()
	sm.beat_sync_enabled = true
	
	# Feed quiet baseline then strong bass transient
	for i in range(5):
		sm.process_spectrum_energy(0.02, 0.01, 0.05)
	sm.process_spectrum_energy(0.40, 0.15, 0.05)
	if not sm.is_beat_window_active():
		sm.free()
		return "Bass peak must activate is_beat_window_active()"
	if sm.bass_energy < 0.5:
		sm.free()
		return "Bass peak must set bass_energy >= 0.5, got %.2f" % sm.bass_energy
		
	# Verify Beat Boost affects Cannon bullets
	var cannon_scn = load("res://scenes/player_cannon.tscn")
	var host = Node2D.new()
	var p = cannon_scn.instantiate() as PlayerCannon
	host.add_child(p)
	p._ready()
	p.sound_manager_ref = sm
	p._fire_bullets()
	var spawned_bullet: Bullet = null
	for c in host.get_children():
		if c is Bullet:
			spawned_bullet = c as Bullet
			break
	if spawned_bullet == null or spawned_bullet.damage != p.bullet_damage * 2:
		host.free()
		sm.free()
		return "Beat window must spawn 2x damage Beat-Boosted bullet"
		
	# Verify Spectrum drives LaserBeam width
	p.activate_laser(5.0)
	sm.bass_energy = 0.85
	p._physics_process(0.05)
	if p.laser_outer_line == null or p.laser_outer_line.width <= 28.0:
		var w = p.laser_outer_line.width if p.laser_outer_line else 0.0
		host.free()
		sm.free()
		return "Spectrum bass_energy=0.85 must expand LaserBeam width > 28px, got %.1f" % w
		
	host.free()
	sm.free()
	return ""

func test_audio_settings_ui_in_main_scene() -> String:
	var scn = load("res://scenes/main.tscn")
	if scn == null:
		return "Failed to load main.tscn"
	var m = scn.instantiate()
	m._ready()
	if m.get_node_or_null("CanvasLayer/UI/HomePanel/AudioSettingsButton") == null:
		m.free()
		return "HomePanel must contain AudioSettingsButton"
	if m.get_node_or_null("CanvasLayer/UI/AudioSettingsPanel") == null:
		m.free()
		return "UI must contain AudioSettingsPanel popup"
	var was_muted = AudioServer.is_bus_mute(0)
	m._toggle_sound()
	var now_muted = AudioServer.is_bus_mute(0)
	if now_muted == was_muted:
		m.free()
		return "Main._toggle_sound() must toggle real AudioServer Master bus mute"
	m._toggle_sound()
	m.free()
	return ""

func test_bgm_default_volume_balanced() -> String:
	var sm_script = load("res://scripts/sound_manager.gd")
	var sm = sm_script.new()
	sm.settings_path = "user://nonexistent_default_check.cfg"
	sm._ready()
	if sm.bgm_volume > 0.30:
		var v = sm.bgm_volume
		sm.free()
		return "Default bgm_volume must be <= 0.30 so BGM is not overpowering, got %.2f" % v
	sm.free()
	return ""

func test_laser_sound_smooth_and_quiet() -> String:
	var sm_script = load("res://scripts/sound_manager.gd")
	var sm = sm_script.new()
	sm._ready()
	if sm.laser_player == null or sm.laser_player.volume_db > -6.0:
		var vdb = sm.laser_player.volume_db if sm.laser_player else 0.0
		sm.free()
		return "Laser AudioStreamPlayer volume_db must be <= -6.0 dB for smooth non-harsh hum, got %.1f" % vdb
	var laser_wav = sm.get_sfx_stream("laser") as AudioStreamWAV
	if laser_wav == null:
		sm.free()
		return "Missing laser AudioStreamWAV"
	var peak := 0.0
	for b in laser_wav.data:
		peak = maxf(peak, absf((float(b) - 128.0) / 127.0))
	if peak > 0.22:
		sm.free()
		return "Synthesized laser loop peak must be gentle (<= 0.22), got %.2f" % peak
	if laser_wav.data.size() < 20000:
		var n = laser_wav.data.size()
		sm.free()
		return "Laser loop must be >= 20000 samples (seamless 1s harmonic cycle), got %d" % n
	sm.free()
	return ""
