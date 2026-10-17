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
