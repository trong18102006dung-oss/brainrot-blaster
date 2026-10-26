extends RefCounted

func test_tier_stats() -> String:
	var script = load("res://scripts/brainrot_rock.gd")
	if script == null:
		return "Failed to load brainrot_rock.gd"
	var stats = script.TIER_STATS
	if stats.size() != 4:
		return "TIER_STATS must have 4 tiers, got %d" % stats.size()
	for tier in [1, 2, 3, 4]:
		if not stats.has(tier):
			return "Missing tier %d in TIER_STATS" % tier
		if not stats[tier].has("gravity") or not stats[tier].has("bounce") or not stats[tier].has("radius"):
			return "Tier %d missing required physical properties" % tier
	return ""

func test_bullet_damage_init() -> String:
	var script = load("res://scripts/bullet.gd")
	if script == null:
		return "Failed to load bullet.gd"
	var b = script.new()
	b.init_bullet(5)
	var err := ""
	if b.damage != 5:
		err = "Expected bullet damage to be 5, got %d" % b.damage
	b.free()
	return err

func test_player_cannon_upgrades() -> String:
	var script = load("res://scripts/player_cannon.gd")
	if script == null:
		return "Failed to load player_cannon.gd"
	var p = script.new()
	p.collect_upgrade("DAMAGE")
	var err := ""
	if p.bullet_damage != 2:
		err = "Expected bullet_damage == 2, got %d" % p.bullet_damage
	elif p.has_shield:
		err = "Expected has_shield initially false before shield upgrade"
	else:
		p.collect_upgrade("SHIELD")
		if not p.has_shield:
			err = "Expected has_shield == true after SHIELD upgrade"
	p.free()
	return err

func test_player_cannon_wheel_rotation() -> String:
	var scn = load("res://scenes/player_cannon.tscn")
	if scn == null:
		return "Failed to load player_cannon.tscn"
	var p = scn.instantiate()
	if not p.has_node("LeftWheel") or not p.has_node("RightWheel"):
		p.free()
		return "PlayerCannon must have dedicated LeftWheel and RightWheel nodes"
	var left_w = p.get_node("LeftWheel") as Sprite2D
	var right_w = p.get_node("RightWheel") as Sprite2D
	var body_s = p.get_node_or_null("BodySprite") as Sprite2D
	if body_s == null:
		p.free()
		return "PlayerCannon must have dedicated BodySprite node"
	p._ready()
	p.global_position.x = 200.0
	p.target_pos_x = 300.0
	p._physics_process(0.1)
	if body_s.rotation != 0.0:
		var err = "BodySprite must stay upright (rotation == 0.0), got %f" % body_s.rotation
		p.free()
		return err
	if is_zero_approx(left_w.rotation) or is_zero_approx(right_w.rotation):
		var err = "Wheels must rotate when cannon moves horizontally"
		p.free()
		return err
	p.free()
	return ""

func test_player_cannon_autofire_idle() -> String:
	var scn = load("res://scenes/player_cannon.tscn")
	if scn == null:
		return "Failed to load player_cannon.tscn"
	var p = scn.instantiate()
	var timer = p.get_node_or_null("ShootTimer") as Timer
	if timer == null or not timer.autostart:
		p.free()
		return "PlayerCannon ShootTimer must exist and have autostart enabled for continuous firing"
	p._ready()
	p._physics_process(0.1)
	p.free()
	return ""

func test_main_wave_lifecycle() -> String:
	var script = load("res://scripts/main.gd")
	if script == null:
		return "Failed to load main.gd"
	var m = script.new()
	if m.wave_in_progress != false:
		m.free()
		return "Initial wave_in_progress must be false before wave starts"
	m.free()
	return ""

func test_tier_bounce_doubled() -> String:
	var script = load("res://scripts/brainrot_rock.gd")
	if script == null:
		return "Failed to load brainrot_rock.gd"
	var stats = script.TIER_STATS
	var expected_bounces = {
		1: -728.0,
		2: -901.0,
		3: -1075.0,
		4: -945.0
	}
	for tier in expected_bounces:
		if abs(stats[tier]["bounce"] - expected_bounces[tier]) > 2.0:
			return "Tier %d bounce should be approx %.1f for doubled height, got %.1f" % [tier, expected_bounces[tier], stats[tier]["bounce"]]
	return ""

func test_coin_bounds_and_magnet() -> String:
	var script = load("res://scripts/coin.gd")
	if script == null:
		return "Failed to load coin.gd"
	var coin = script.new()
	if not ("MAGNET_RANGE" in coin):
		coin.free()
		return "CoinLoot must define MAGNET_RANGE constant"
	if abs(coin.get("MAGNET_RANGE") - 76.0) > 5.0:
		var r = coin.get("MAGNET_RANGE")
		coin.free()
		return "MAGNET_RANGE must be approx 76.0 px (1 tire from cannon), got %.1f" % r
	coin.global_position = Vector2(0.0, 500.0)
	coin.velocity = Vector2(-50.0, 0.0)
	coin._physics_process(0.1)
	if coin.global_position.x < 20.0:
		var x_pos = coin.global_position.x
		coin.free()
		return "Coin must stay within screen bounds (x >= 20.0), got %.1f" % x_pos
	coin.free()
	return ""

func test_monster_hitbox_matches_visual() -> String:
	var script = load("res://scripts/brainrot_rock.gd")
	if script == null:
		return "Failed to load brainrot_rock.gd"
	var stats = script.TIER_STATS
	var expected_radii = {
		1: 27.0,
		2: 43.0,
		3: 65.0,
		4: 97.0
	}
	for tier in expected_radii:
		if not stats.has(tier) or not stats[tier].has("radius"):
			return "Tier %d missing radius" % tier
		if abs(stats[tier]["radius"] - expected_radii[tier]) > 1.5:
			return "Tier %d hitbox radius must match visual sprite (~%.1f px), got %.1f px" % [tier, expected_radii[tier], stats[tier]["radius"]]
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
	return ""

func test_restart_clears_old_monsters_and_resets_run() -> String:
	var scn = load("res://scenes/main.tscn")
	if scn == null:
		return "Failed to load main.tscn"
	var m = scn.instantiate()
	m._ready()
	
	# Simulate prior run with modified state
	m.has_revived_this_run = true
	m.current_wave = 2
	if m.player:
		m.player.global_position.x = 100.0
		m.player.target_pos_x = 100.0
		m.player.take_hit()
	
	# Check property current_run_id exists
	if not ("current_run_id" in m):
		m.free()
		return "Main must have current_run_id tracking active game session"
		
	var prev_run = m.get("current_run_id")
	
	# Spawn a test enemy from the prior run
	var old_rock = m.rock_scene.instantiate() as BrainrotRock
	old_rock.run_id = prev_run
	m.add_child(old_rock)
	old_rock._ready()
	
	# Trigger restart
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
		
	# Test orphan/split rock arriving late from old run
	var orphan_rock = m.rock_scene.instantiate() as BrainrotRock
	orphan_rock.run_id = prev_run
	m.add_child(orphan_rock)
	orphan_rock._ready()
	if not orphan_rock.is_queued_for_deletion():
		orphan_rock.free()
		m.free()
		return "Orphan/split rock from old run must self-destruct upon entering scene"
		
	m.free()
	return ""







func test_tier_textures_loaded_and_assigned() -> String:
	var script = load("res://scripts/brainrot_rock.gd")
	if script == null:
		return "Failed to load brainrot_rock.gd"
	if not ("TIER_TEXTURES" in script):
		return "TIER_TEXTURES dictionary must exist in brainrot_rock.gd"
	var tex_map = script.TIER_TEXTURES
	if tex_map.size() != 4:
		return "TIER_TEXTURES must define textures for all 4 tiers"
	for tier in [1, 2, 3, 4]:
		if not tex_map.has(tier) or tex_map[tier] == null:
			return "Tier %d missing texture" % tier
		if not (tex_map[tier] is Texture2D):
			return "Tier %d texture must be a valid Texture2D" % tier
			
	var scn = load("res://scenes/brainrot_rock.tscn")
	if scn == null:
		return "Failed to load brainrot_rock.tscn"
	for tier in [1, 2, 3, 4]:
		var rock = scn.instantiate() as BrainrotRock
		rock.rock_tier = tier
		rock._ready()
		var spr = rock.get_node_or_null("Visual/Sprite2D") as Sprite2D
		if spr == null or spr.texture != tex_map[tier]:
			rock.free()
			return "Rock tier %d must apply its designated TIER_TEXTURE" % tier
		rock.free()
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
	
	# Kiểm tra tỉ lệ chuẩn ban đầu (1280)
	if abs(ground.position.y - 1180.0) > 2.0:
		var err = "Initial ground position.y must be 1180.0, got %f" % ground.position.y
		m.free()
		return err
		
	# Kiểm tra thích ứng màn hình dài hiện đại (19.5:9, ví dụ 720 x 1560)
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
	return ""
