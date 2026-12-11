extends RefCounted

func test_level1_bus_layout_and_pools() -> String:
	var sm := _new_sm()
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
	for key in ["shoot", "hit", "pop", "bounce", "coin", "powerup", "shield_break", "laser", "die", "click", "victory", "gameover"]:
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

func test_beat_boost_and_mic_shockwave_removed() -> String:
	var sm := _new_sm()
	for prop in ["beat_sync_enabled", "mic_enabled", "beat_sensitivity"]:
		if prop in sm:
			sm.free()
			return "AudioSystem must remove deprecated property: " + prop
	for method_name in ["trigger_sonic_shockwave", "process_spectrum_energy", "is_beat_window_active"]:
		if sm.has_method(method_name):
			sm.free()
			return "AudioSystem must remove deprecated method: " + method_name
	sm.free()

	var scn = load("res://scenes/main.tscn")
	var m = scn.instantiate()
	var shop = m.get_node_or_null("CanvasLayer/UI/AudioSettingsPanel")
	if shop == null:
		m.free()
		return "Missing AudioSettingsPanel"
	shop._ready()
	if m.get_node_or_null("CanvasLayer/UI/TopBar/BeatBadge") != null:
		m.free()
		return "TopBar must remove BeatBadge"
	if shop.get("beat_sync_check") != null or shop.get("mic_check") != null or shop.get("beat_sens_slider") != null:
		m.free()
		return "AudioSettingsPopup must remove Beat Boost, Beat Sensitivity, and Mic Sonic Shockwave controls"
	var p = m.get_node("PlayerCannon")
	p._ready()
	p.activate_laser(4.0)
	p._physics_process(0.05)
	if p.laser_outer_line and absf(p.laser_outer_line.width - 20.0) > 0.1:
		var lw: float = p.laser_outer_line.width
		m.free()
		return "LaserBeam outer width must stay fixed (20.0px) without spectrum modulation, got %.1f" % lw
	m.free()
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

func _new_sm(cfg: String = "") -> Node:
	var sm = load("res://scripts/sound_manager.gd").new()
	if cfg != "":
		sm.settings_path = cfg
	sm._ready()
	return sm

func _wav_peak(wav: AudioStreamWAV) -> float:
	var peak := 0.0
	for b in wav.data:
		peak = maxf(peak, absf((float(b) - 128.0) / 127.0))
	return peak

func test_bgm_default_volume_balanced() -> String:
	var sm := _new_sm("user://nonexistent_default_check.cfg")
	if sm.bgm_volume > 0.30:
		var v: float = sm.bgm_volume
		sm.free()
		return "Default bgm_volume must be <= 0.30 so BGM is not overpowering, got %.2f" % v
	sm.free()
	return ""

func test_laser_sound_smooth_and_quiet() -> String:
	var sm := _new_sm()
	if sm.laser_player == null or sm.laser_player.volume_db > -6.0:
		var vdb: float = sm.laser_player.volume_db if sm.laser_player else 0.0
		sm.free()
		return "Laser AudioStreamPlayer volume_db must be <= -6.0 dB for smooth non-harsh hum, got %.1f" % vdb
	var laser_wav := sm.get_sfx_stream("laser") as AudioStreamWAV
	if laser_wav == null:
		sm.free()
		return "Missing laser AudioStreamWAV"
	var peak := _wav_peak(laser_wav)
	if peak > 0.22:
		sm.free()
		return "Synthesized laser loop peak must be gentle (<= 0.22), got %.2f" % peak
	if laser_wav.data.size() < 20000:
		var n := laser_wav.data.size()
		sm.free()
		return "Laser loop must be >= 20000 samples (seamless 1s harmonic cycle), got %d" % n
	sm.free()
	return ""

func _estimate_zero_cross_hz(wav: AudioStreamWAV, t0: float, t1: float) -> float:
	var n := wav.data.size()
	var i0 := clampi(int(t0 * float(n)), 1, n - 2)
	var i1 := clampi(int(t1 * float(n)), i0 + 1, n - 1)
	var crossings := 0
	var prev := float(wav.data[i0]) - 128.0
	for i in range(i0 + 1, i1 + 1):
		var cur := float(wav.data[i]) - 128.0
		if (prev < 0.0 and cur >= 0.0) or (prev >= 0.0 and cur < 0.0):
			crossings += 1
		prev = cur
	return (float(crossings) * 0.5) / maxf(0.001, float(i1 - i0) / float(wav.mix_rate))

func test_hit_sound_is_punchy_bup() -> String:
	var sm := _new_sm()
	var hit_wav := sm.get_sfx_stream("hit") as AudioStreamWAV
	if hit_wav == null:
		sm.free()
		return "Missing hit AudioStreamWAV"
	var peak := _wav_peak(hit_wav)
	if peak < 0.52:
		sm.free()
		return "Hit sound 'bup' needs meaty thud peak >= 0.52, got %.2f" % peak
	var tail_hz := _estimate_zero_cross_hz(hit_wav, 0.40, 0.85)
	if tail_hz > 110.0:
		sm.free()
		return "Hit sound 'bup' body tail frequency must drop <= 110 Hz (warm thud), got %.1f Hz" % tail_hz
	sm.free()
	return ""

func test_phone_haptics_on_hit_and_cooldown() -> String:
	var sm := _new_sm()
	if not sm.has_method("trigger_haptic") or not ("haptic_trigger_count" in sm):
		sm.free()
		return "AudioSystem must implement trigger_haptic() and track haptic_trigger_count"
	sm.play_hit(0, 360.0)
	if sm.haptic_trigger_count != 1 or sm.last_haptic_ms < 8 or sm.last_haptic_ms > 25:
		var cnt = sm.haptic_trigger_count
		var ms = sm.last_haptic_ms
		sm.free()
		return "play_hit must trigger light mobile haptic (8-25ms), got count=%d ms=%d" % [cnt, ms]
	# Rapid repeat bullet hit inside cooldown must be throttled
	sm.play_hit(1, 360.0)
	if sm.haptic_trigger_count != 1:
		var cnt2 = sm.haptic_trigger_count
		sm.free()
		return "Rapid bullet hits inside cooldown must throttle haptics to 1, got %d" % cnt2
	# Heavy rock pop (tier 4) must override light cooldown with stronger vibration
	sm.play_rock_pop(4, 360.0)
	if sm.haptic_trigger_count != 2 or sm.last_haptic_ms < 35:
		var cnt3 = sm.haptic_trigger_count
		var ms3 = sm.last_haptic_ms
		sm.free()
		return "Heavy rock pop must vibrate strongly (>=35ms), got count=%d ms=%d" % [cnt3, ms3]
	# Reset cooldown to test real gameplay callers: BrainrotRock.take_damage & PlayerCannon.take_hit
	sm._last_haptic_tick_ms = -1000
	var rock_scn = load("res://scenes/brainrot_rock.tscn")
	var rock = rock_scn.instantiate()
	rock.current_hp = 10
	rock.max_hp = 10
	rock.take_damage(1)
	if sm.haptic_trigger_count != 3 or sm.last_haptic_ms > 25:
		var cnt4 = sm.haptic_trigger_count
		rock.free()
		sm.free()
		return "Bullet damaging BrainrotRock must fire light 'bup' haptic, got count=%d" % cnt4
	rock.free()
	var player_scn = load("res://scenes/player_cannon.tscn")
	var p = player_scn.instantiate()
	p.sound_manager_ref = sm
	p.has_shield = true
	p.take_hit()
	if sm.haptic_trigger_count != 4 or sm.last_haptic_ms < 60:
		var ms4 = sm.last_haptic_ms
		p.free()
		sm.free()
		return "Shield break must trigger heavy warning vibration (>=60ms), got %dms" % ms4
	p.free()
	sm.free()
	if FileAccess.file_exists("res://export_presets.cfg"):
		var cfg_text := FileAccess.get_file_as_string("res://export_presets.cfg")
		if not cfg_text.contains("permissions/vibrate=true"):
			return "export_presets.cfg must enable permissions/vibrate=true for Android haptics"
	return ""

func test_coin_collect_sound_and_streak() -> String:
	var sm := _new_sm()
	var coin_wav := sm.get_sfx_stream("coin") as AudioStreamWAV
	if coin_wav == null:
		sm.free()
		return "Missing coin AudioStreamWAV"
	var min_samples := int(0.22 * float(coin_wav.mix_rate))
	if coin_wav.data.size() < min_samples:
		var n := coin_wav.data.size()
		sm.free()
		return "Coin collect shimmer must ring >= 0.22s (%d samples), got %d" % [min_samples, n]
	var ring_hz := _estimate_zero_cross_hz(coin_wav, 0.25, 0.75)
	if ring_hz < 1250.0:
		sm.free()
		return "Coin collect ring must have crisp crystal shimmer >= 1250 Hz, got %.1f Hz" % ring_hz
	if not sm.has_method("play_coin") or not ("last_coin_pitch" in sm):
		sm.free()
		return "AudioSystem must implement play_coin() with ascending collecting streak pitch"
	sm.play_coin(360.0); var p1: float = sm.last_coin_pitch
	sm.play_coin(360.0); var p2: float = sm.last_coin_pitch
	sm.play_coin(360.0); var p3: float = sm.last_coin_pitch
	if p2 <= p1 or p3 <= p2 or p3 < 1.08:
		sm.free()
		return "Consecutive play_coin() pickups must escalate pitch (got %.3f -> %.3f -> %.3f)" % [p1, p2, p3]
	var coin_scn = load("res://scenes/coin.tscn")
	if coin_scn != null:
		var coin = coin_scn.instantiate()
		coin.collect()
		var p4: float = sm.last_coin_pitch
		coin.free()
		if p4 <= p3:
			sm.free()
			return "CoinLoot.collect() must invoke sm.play_coin() escalating streak"
	sm.free()
	return ""

func test_bgm_disabled_and_shoot_sfx_halved() -> String:
	var sm := _new_sm("user://test_bgm_off_shoot_half.cfg")
	if not ("bgm_enabled" in sm) or sm.bgm_enabled:
		sm.free()
		return "Current BGM must be disabled by default (bgm_enabled == false)"
	sm.play_bgm("menu", 0.0); sm.play_bgm("combat", 0.0); sm.play_bgm("boss", 0.0)
	if sm.current_bgm_key != "" or sm.bgm_player_a.playing or sm.bgm_player_b.playing:
		sm.free(); return "play_bgm must stay silent when bgm_enabled is false"
	sm.play_shoot(360.0)
	var shoot_db: float = sm.sfx_pool[0].volume_db
	if shoot_db > -15.9:
		sm.free()
		return "Shoot SFX must be reduced another 50%% (<= -16.0 dB), got %.2f dB" % shoot_db
	if sm.laser_player == null or sm.laser_player.volume_db > -13.9:
		var ldb: float = sm.laser_player.volume_db if sm.laser_player else 0.0
		sm.free()
		return "Laser SFX must be reduced by 50%% (-6 dB from -8.0 dB => <= -14.0 dB), got %.2f dB" % ldb
	sm.free()
	return ""
