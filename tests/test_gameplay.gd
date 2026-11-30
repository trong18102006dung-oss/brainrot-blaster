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
	var body_s = p.get_node_or_null("BodySprite") as Node2D
	if body_s == null:
		p.free()
		return "PlayerCannon must have dedicated BodySprite node"
	if not (body_s is AnimatedSprite2D):
		p.free()
		return "BodySprite must be an AnimatedSprite2D with recoil animation"
	var anim_s = body_s as AnimatedSprite2D
	if not anim_s.sprite_frames.has_animation("fire") or not anim_s.sprite_frames.has_animation("idle"):
		p.free()
		return "BodySprite must have both 'idle' and 'fire' animations"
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

func test_player_cannon_recoil_animation() -> String:
	var scn = load("res://scenes/player_cannon.tscn")
	if scn == null:
		return "Failed to load player_cannon.tscn"
	var p = scn.instantiate()
	p._ready()
	var anim = p.get_node_or_null("BodySprite") as AnimatedSprite2D
	if anim == null:
		p.free()
		return "BodySprite must be an AnimatedSprite2D node"
	if anim.animation != "idle":
		var err = "Initial animation must be 'idle', got '%s'" % anim.animation
		p.free()
		return err
	p._fire_bullets()
	if anim.animation != "fire":
		var err = "Firing bullets must trigger 'fire' recoil animation, got '%s'" % anim.animation
		p.free()
		return err
	p.free()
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

func test_power_up_types_and_collection() -> String:
	var pup_scn = load("res://scenes/power_up.tscn")
	if pup_scn == null:
		return "Failed to load power_up.tscn"
	var pup = pup_scn.instantiate() as PowerUpLoot
	pup._ready()
	if not pup.is_in_group("PowerUps"):
		pup.free()
		return "PowerUp must belong to group 'PowerUps'"
		
	var cannon_scn = load("res://scenes/player_cannon.tscn")
	var p = cannon_scn.instantiate() as PlayerCannon
	p._ready()
	
	# Test MULTI_SHOT
	p.collect_upgrade("MULTI_SHOT")
	if p.bullet_count != 2:
		p.free()
		pup.free()
		return "MULTI_SHOT upgrade must increase bullet_count to 2, got %d" % p.bullet_count
		
	# Test SHIELD
	p.collect_upgrade("SHIELD")
	if not p.has_shield:
		p.free()
		pup.free()
		return "SHIELD upgrade must set has_shield = true"
		
	# Test LASER
	p.collect_upgrade("LASER")
	if not p.is_laser_active or p.laser_time_left <= 0.0:
		p.free()
		pup.free()
		return "LASER upgrade must activate laser beam"
		
	p.free()
	pup.free()
	return ""

func test_laser_beam_node_and_pierce() -> String:
	var cannon_scn = load("res://scenes/player_cannon.tscn")
	var p = cannon_scn.instantiate() as PlayerCannon
	p._ready()
	
	var laser = p.get_node_or_null("LaserBeam") as Area2D
	if laser == null:
		p.free()
		return "PlayerCannon must contain a LaserBeam Area2D node"
		
	p.activate_laser(5.0)
	if not laser.visible or not laser.monitoring:
		p.free()
		return "Activating laser must make LaserBeam visible and monitoring"
		
	p.deactivate_laser()
	if laser.visible or laser.monitoring or p.is_laser_active:
		p.free()
		return "Deactivating laser must hide beam and reset active state"
		
	p.free()
	return ""

func test_bullet_visual_uniformity_and_recoil_sync() -> String:
	var b_scn = load("res://scenes/bullet.tscn")
	var b1 = b_scn.instantiate() as Bullet
	b1.init_bullet(1, false)
	var b2 = b_scn.instantiate() as Bullet
	b2.init_bullet(1, true)
	if not b1.scale.is_equal_approx(b2.scale):
		var msg = "Normal and Beat bullets must stay uniform scale, got %s vs %s" % [str(b1.scale), str(b2.scale)]
		b1.free()
		b2.free()
		return msg
	b1.free()
	b2.free()
	
	var cannon_scn = load("res://scenes/player_cannon.tscn")
	var p = cannon_scn.instantiate() as PlayerCannon
	p._ready()
	p._fire_bullets()
	if p.muzzle.position.y > -80.0:
		var my = p.muzzle.position.y
		p.free()
		return "Muzzle Marker2D must clear barrel tips (y <= -80.0), got %.1f" % my
	if p.body_sprite.speed_scale < 1.2:
		var ss = p.body_sprite.speed_scale
		p.free()
		return "BodySprite recoil speed_scale must sync with fire_rate (>= 1.2), got %.2f" % ss
	p.free()
	return ""
