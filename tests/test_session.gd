extends RefCounted

func test_main_wave_lifecycle() -> String:
	var script = load("res://scripts/main.gd")
	if script == null:
		return "Failed to load main.gd"
	var m = script.new()
	if m.wave_in_progress != false:
		m.free()
		return "Initial wave_in_progress must be false before wave starts"
	m.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_session_audio_tmp.cfg"))
	return ""

func test_home_screen_presence_and_flow() -> String:
	var scn = load("res://scenes/main.tscn")
	if scn == null:
		return "Failed to load main.tscn"
	var m = scn.instantiate()
	var home_panel = m.get_node_or_null("CanvasLayer/UI/HomePanel")
	if home_panel == null:
		m.free()
		return "main.tscn must have CanvasLayer/UI/HomePanel for Home Screen"
	var play_btn = m.get_node_or_null("CanvasLayer/UI/HomePanel/VBoxContainer/PlayButton")
	if play_btn == null:
		m.free()
		return "HomePanel must contain PlayButton"
	m._ready()
	if not home_panel.visible:
		m.free()
		return "HomePanel must be visible on startup"
	if m.wave_in_progress:
		m.free()
		return "Wave must not be in progress while at Home Screen"
	m.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_session_audio_tmp.cfg"))
	return ""

func test_restart_clears_old_monsters_and_resets_run() -> String:
	var scn = load("res://scenes/main.tscn")
	if scn == null:
		return "Failed to load main.tscn"
	var m = scn.instantiate()
	var sm = AudioSystem.new()
	sm.name = "SoundManager"
	sm.settings_path = "user://test_session_audio_tmp.cfg"
	m.add_child(sm)
	sm._ready()
	m._ready()
	
	m.has_revived_this_run = true
	m.current_wave = 2
	if m.player:
		m.player.global_position.x = 100.0
		m.player.target_pos_x = 100.0
		m.player.take_hit()
	
	if not ("current_run_id" in m):
		m.free()
		return "Main must have current_run_id tracking active game session"
		
	var prev_run = m.get("current_run_id")
	
	var old_rock = m.rock_scene.instantiate() as BrainrotRock
	old_rock.run_id = prev_run
	m.add_child(old_rock)
	old_rock._ready()
	
	m._on_restart_pressed()
	
	if m.has_revived_this_run != false:
		m.free()
		return "Restart must reset has_revived_this_run to false"
		
	if m.current_wave != 1:
		m.free()
		return "Restart must reset current_wave to 1, got %d" % m.current_wave
		
	if m.get("current_run_id") <= prev_run:
		m.free()
		return "Restart must increment current_run_id"
		
	if m.player and abs(m.player.global_position.x - 360.0) > 1.0:
		var px = m.player.global_position.x
		m.free()
		return "Restart must reset player to screen center (x=360), got %.1f" % px
		
	if old_rock.is_in_group("Enemies"):
		m.free()
		return "Old rock must be removed from Enemies group upon restart"
		
	if not old_rock.is_queued_for_deletion():
		m.free()
		return "Old rock must be queued for deletion upon restart"
		
	var orphan_rock = m.rock_scene.instantiate() as BrainrotRock
	orphan_rock.run_id = prev_run
	m.add_child(orphan_rock)
	orphan_rock._ready()
	if not orphan_rock.is_queued_for_deletion():
		orphan_rock.free()
		m.free()
		return "Orphan/split rock from old run must self-destruct upon entering scene"
		
	m.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_session_audio_tmp.cfg"))
	return ""

func test_responsive_screen_adaptation() -> String:
	var scn = load("res://scenes/main.tscn")
	if scn == null:
		return "Failed to load main.tscn"
	var m = scn.instantiate()
	if not m.has_method("update_layout"):
		m.free()
		return "Main must have update_layout() method for responsive screen adaptation"
		
	var ground = m.get_node_or_null("Ground") as ColorRect
	var ground_line = m.get_node_or_null("GroundLine") as ColorRect
	var bg = m.get_node_or_null("Background") as ColorRect
	if ground == null or ground_line == null or bg == null:
		m.free()
		return "Main must have Ground, GroundLine, and Background nodes"
		
	m._ready()
	m.update_layout()
	
	if abs(ground.position.y - 1180.0) > 2.0:
		var err = "Initial ground position.y must be 1180.0, got %f" % ground.position.y
		m.free()
		return err
		
	var modern_phone_size = Vector2(720, 1560)
	m.update_layout(modern_phone_size)
	
	if abs(ground.position.y - 1460.0) > 2.0:
		var err = "On modern 19.5:9 phone, ground.position.y must be 1460.0, got %f" % ground.position.y
		m.free()
		return err
		
	if abs(ground.size.x - 720.0) > 2.0 or abs(ground.size.y - 100.0) > 2.0:
		var err = "Ground size must adapt to screen (720x100), got %s" % str(ground.size)
		m.free()
		return err
		
	if abs(ground_line.position.y - 1458.0) > 2.0:
		var err = "GroundLine must sit 2px above ground (1458.0), got %f" % ground_line.position.y
		m.free()
		return err
		
	if abs(bg.size.y - 1560.0) > 2.0 or abs(bg.size.x - 720.0) > 2.0:
		var err = "Background must stretch to full modern screen (720x1560), got %s" % str(bg.size)
		m.free()
		return err
		
	if m.player and abs(m.player.global_position.y - 1410.0) > 2.0:
		var err = "Player cannon must seat at 1410.0 on 1560h phone, got %f" % m.player.global_position.y
		m.free()
		return err
		
	m.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_session_audio_tmp.cfg"))
	return ""

func test_revive_does_not_damage_or_split_monsters() -> String:
	var scn = load("res://scenes/main.tscn")
	if scn == null:
		return "Failed to load main.tscn"
	var m = scn.instantiate()
	var sm = AudioSystem.new()
	sm.name = "SoundManager"
	sm.settings_path = "user://test_session_audio_tmp.cfg"
	m.add_child(sm)
	sm._ready()
	m._ready()
	var player = m.player
	if player == null:
		m.free()
		return "Main must have player"
		
	var t1 = m.rock_scene.instantiate() as BrainrotRock
	t1.rock_tier = 1
	t1.max_hp = 10
	t1.global_position = player.global_position + Vector2(50.0, -80.0)
	m.add_child(t1)
	t1._ready()
	
	var t3 = m.rock_scene.instantiate() as BrainrotRock
	t3.rock_tier = 3
	t3.max_hp = 30
	t3.global_position = player.global_position + Vector2(-60.0, -100.0)
	m.add_child(t3)
	t3._ready()
	
	player.revive()
	
	if t1.is_queued_for_deletion():
		m.free()
		return "Small monster must not die upon revive"
		
	if t1.current_hp < 10:
		var err = "Small monster must not take damage upon revive, hp was %d" % t1.current_hp
		m.free()
		return err
		
	if t3.is_queued_for_deletion():
		m.free()
		return "Large monster must not die/split upon revive"
		
	if t3.current_hp < 30:
		var err = "Large monster must not take damage upon revive, hp was %d" % t3.current_hp
		m.free()
		return err
		
	if not player.is_invulnerable:
		m.free()
		return "Player must be granted invulnerability upon revive"
		
	m.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_session_audio_tmp.cfg"))
	return ""


func test_custom_resource_level_loading_and_config() -> String:
	var level_path = "res://data/levels/level_1.tres"
	if not ResourceLoader.exists(level_path):
		return "Default level_1.tres must exist"
	var level = load(level_path) as LevelConfig
	if level == null:
		return "level_1.tres must be a valid LevelConfig"
	if level.waves.size() != 3:
		return "level_1.tres must have 3 waves, got %d" % level.waves.size()
		
	var w1 = level.waves[0]
	if w1.enemies.size() != 1:
		return "Wave 1 must have 1 enemy"
	if w1.enemies[0].tier != 3:
		return "Wave 1 enemy must be Tier 3"
		
	var w2 = level.waves[1]
	if w2.spawn_mode != 1:
		return "Wave 2 must have spawn_mode == 1 (Sequential)"
	if w2.enemies.size() != 2:
		return "Wave 2 must have 2 enemies"
		
	var w3 = level.waves[2]
	if w3.enemies.size() != 1 or w3.enemies[0].tier != 4:
		return "Wave 3 must have 1 Tier 4 Boss"
	if abs(w3.enemies[0].bounce_multiplier - 1.1) > 0.05:
		return "Wave 3 Boss must have custom bounce_multiplier ~ 1.1"
		
	var scn = load("res://scenes/main.tscn")
	var m = scn.instantiate()
	var sm = AudioSystem.new()
	sm.name = "SoundManager"
	sm.settings_path = "user://test_session_audio_tmp.cfg"
	m.add_child(sm)
	sm._ready()
	m._ready()
	if m.current_level == null:
		m.free()
		return "Main must automatically load level_1.tres if current_level is not set"
	if m.total_waves != 3:
		var tw = m.total_waves
		m.free()
		return "Main total_waves must match level waves count (3), got %d" % tw
	m.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_session_audio_tmp.cfg"))
	return ""

func test_ui_theme_and_buttons() -> String:
	var scn = load("res://scenes/main.tscn")
	if scn == null:
		return "Failed to load main.tscn"
	var m = scn.instantiate()
	var sm = AudioSystem.new()
	sm.name = "SoundManager"
	sm.settings_path = "user://test_session_audio_tmp.cfg"
	m.add_child(sm)
	sm._ready()
	m._ready()
	
	var bg_img = m.get_node_or_null("Background/BackgroundImage") as TextureRect
	if bg_img == null or bg_img.texture == null:
		m.free()
		return "Background must have BackgroundImage TextureRect with alien space texture"
		
	var sound_btn = m.get_node_or_null("CanvasLayer/UI/HomePanel/SoundButton")
	var share_btn = m.get_node_or_null("CanvasLayer/UI/HomePanel/ShareButton")
	var arcade_btn = m.get_node_or_null("CanvasLayer/UI/HomePanel/VBoxContainer/ArcadeButton")
	var upgrade_btn = m.get_node_or_null("CanvasLayer/UI/HomePanel/VBoxContainer/UpgradeButton")
	var badge_ads = m.get_node_or_null("CanvasLayer/UI/HomePanel/BadgeAds")
	var badge_rate = m.get_node_or_null("CanvasLayer/UI/HomePanel/BadgeRate")
	
	if sound_btn == null or share_btn == null or arcade_btn == null or upgrade_btn == null:
		m.free()
		return "HomePanel must contain SoundButton, ShareButton, ArcadeButton, and UpgradeButton"
		
	if badge_ads == null or badge_rate == null:
		m.free()
		return "HomePanel must contain crater badges: BadgeAds and BadgeRate"
		
	if m.is_sound_muted:
		m.free()
		return "Sound must be unmuted by default"
	m._toggle_sound()
	if not m.is_sound_muted:
		m.free()
		return "_toggle_sound() must toggle is_sound_muted to true"
	m._toggle_sound()
	if m.is_sound_muted:
		m.free()
		return "_toggle_sound() must toggle is_sound_muted back to false"
		
	m.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_session_audio_tmp.cfg"))
	return ""
