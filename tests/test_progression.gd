extends RefCounted

func _mount_main(store) -> Node:
	var scn = load("res://scenes/main.tscn")
	if scn == null:
		return null
	var m = scn.instantiate()
	m.upgrade_store = store
	var loop = Engine.get_main_loop()
	if loop is SceneTree and (loop as SceneTree).root != null:
		(loop as SceneTree).root.add_child(m)
	else:
		if m.get_node_or_null("PlayerCannon"):
			m.get_node("PlayerCannon")._ready()
		var shop = m.get_node_or_null("CanvasLayer/UI/UpgradeShopPanel")
		if shop and shop.has_method("_ready"):
			shop._ready()
		m._ready()
	return m

func _cleanup(m: Node, save_file: String = "") -> void:
	if m:
		if m.get_parent():
			m.get_parent().remove_child(m)
		m.free()
	if save_file != "":
		var gpath = ProjectSettings.globalize_path(save_file)
		if FileAccess.file_exists(save_file):
			DirAccess.remove_absolute(gpath)

func test_fire_rate_and_upgrades_reset_after_win_and_home() -> String:
	var store_script = load("res://scripts/upgrade_store.gd")
	if store_script == null:
		return "Missing res://scripts/upgrade_store.gd"
	var save_file = "user://test_reset_save.cfg"
	_cleanup(null, save_file)
	var store = store_script.new()
	store.save_path = save_file
	var m = _mount_main(store)
	if m == null:
		return "Failed to load main.tscn"
	
	# Start run & stack temporary powerups
	m._on_play_pressed()
	m.player.collect_upgrade("FIRE_RATE")
	m.player.collect_upgrade("FIRE_RATE")
	m.player.collect_upgrade("DAMAGE")
	m.player.collect_upgrade("MULTI_SHOT")
	m.player.collect_upgrade("LASER")
	if m.player.fire_rate >= 0.14:
		_cleanup(m, save_file)
		return "Sanity failed: FIRE_RATE upgrades must speed up fire_rate < 0.14"
		
	# Simulate returning to Home Screen -> temporary fire_rate/damage/multi_shot must reset cleanly!
	m.show_home_screen()
	if absf(m.player.fire_rate - 0.16) > 0.002:
		var fr = m.player.fire_rate
		_cleanup(m, save_file)
		return "Returning to Home must reset fire_rate to 0.16, got %.3f" % fr
	if absf(m.player.shoot_timer.wait_time - 0.16) > 0.002:
		var wt = m.player.shoot_timer.wait_time
		_cleanup(m, save_file)
		return "Returning to Home must reset shoot_timer.wait_time to 0.16, got %.3f" % wt
	if m.player.bullet_damage != 1 or m.player.bullet_count != 1:
		_cleanup(m, save_file)
		return "Returning to Home must reset bullet_damage=1 & bullet_count=1"
	if not m.player.shoot_timer.is_stopped():
		_cleanup(m, save_file)
		return "Player ShootTimer must be stopped on Home Screen"
		
	# Verify starting a fresh run after old run also uses clean base rate (0.16)
	m._on_play_pressed()
	if absf(m.player.fire_rate - 0.16) > 0.002:
		_cleanup(m, save_file)
		return "New run after reset must start at base fire_rate 0.16"
		
	# Verify Victory stops firing immediately
	if not m.player.has_method("stop_combat"):
		_cleanup(m, save_file)
		return "PlayerCannon must define stop_combat() to halt firing on Victory"
	m.player.stop_combat()
	if not m.player.shoot_timer.is_stopped():
		_cleanup(m, save_file)
		return "stop_combat() must stop ShootTimer on Victory"
	_cleanup(m, save_file)
	return ""

func test_home_upgrade_shop_and_starting_boosters() -> String:
	var store_script = load("res://scripts/upgrade_store.gd")
	if store_script == null:
		return "Missing res://scripts/upgrade_store.gd"
	var save_file = "user://test_shop_save.cfg"
	_cleanup(null, save_file)
	var store = store_script.new()
	store.save_path = save_file
	store.coins = 100
	
	# Buy permanent upgrades: fire_rate (10), damage (12), multi_shot (25)
	# Buy starter boosters: start_shield (15), start_laser (20), start_multishot (15) -> Total = 97 coins!
	for item in ["fire_rate", "damage", "multi_shot", "start_shield", "start_laser", "start_multishot"]:
		if not store.buy_item(item):
			return "Failed to buy %s with sufficient coins" % item
	if store.coins != 3:
		return "Expected 3 coins remaining after 97g spend, got %d" % store.coins
	store.save_data()
	
	# Reload persistence
	var store2 = store_script.new()
	store2.save_path = save_file
	store2.load_data()
	if store2.coins != 3 or store2.fire_rate_level != 1 or store2.damage_level != 1 or store2.multi_shot_level != 1:
		return "UpgradeStore must persist coins & permanent upgrade levels"
	if not store2.start_shield or not store2.start_laser or not store2.start_multishot:
		return "UpgradeStore must persist armed starting boosters"
		
	# Apply to Main run
	var m = _mount_main(store2)
	if m == null:
		_cleanup(null, save_file)
		return "Failed to load main.tscn"
	if m.get_node_or_null("CanvasLayer/UI/UpgradeShopPanel") == null:
		_cleanup(m, save_file)
		return "main.tscn must contain CanvasLayer/UI/UpgradeShopPanel"
	if m.get_node_or_null("CanvasLayer/UI/HomePanel/HomeCoinsBadge/Label") == null:
		_cleanup(m, save_file)
		return "HomePanel must contain HomeCoinsBadge/Label displaying gold wallet"
		
	m._on_upgrade_pressed()
	if not m.get_node("CanvasLayer/UI/UpgradeShopPanel").visible:
		_cleanup(m, save_file)
		return "Clicking UpgradeButton on Home must open UpgradeShopPanel"
	m.get_node("CanvasLayer/UI/UpgradeShopPanel").visible = false
	
	m._on_play_pressed()
	if m.player.bullet_damage != 2 or m.player.fire_rate >= 0.16 or m.player.bullet_count != 3:
		var msg = "Expected shop stats + booster applied (dmg=2, rate<0.16, count=3), got dmg=%d rate=%.3f count=%d" % [m.player.bullet_damage, m.player.fire_rate, m.player.bullet_count]
		_cleanup(m, save_file)
		return msg
	if not m.player.has_shield or not m.player.is_laser_active:
		_cleanup(m, save_file)
		return "Starting Shield and Laser boosters must activate on match start"
	if store2.start_shield or store2.start_laser or store2.start_multishot:
		_cleanup(m, save_file)
		return "Single-run starter boosters must be consumed once match starts"
		
	# Next run keeps permanent upgrades only (no free shield/laser/extra starter bullet)
	m._on_play_pressed()
	if m.player.bullet_damage != 2 or m.player.bullet_count != 2 or m.player.has_shield or m.player.is_laser_active:
		_cleanup(m, save_file)
		return "Second run must keep permanent shop levels (dmg=2, base bullets=2) without consumed boosters"
	_cleanup(m, save_file)
	return ""

func _sim_rock_tree_coins(rock: BrainrotRock, m: Node, tier: int, custom_coins: int) -> int:
	rock.rock_tier = tier
	rock.custom_loot_coins = custom_coins
	var dropped: int = rock.compute_coin_drop(m)
	if tier > 1:
		for _i in range(2):
			dropped += _sim_rock_tree_coins(rock, m, tier - 1, -1)
	return dropped

func test_wave_coin_drop_strictly_under_five() -> String:
	var store = load("res://scripts/upgrade_store.gd").new()
	var save_file = "user://test_coin_cap_save.cfg"
	_cleanup(null, save_file)
	store.save_path = save_file
	var m = _mount_main(store)
	if m == null:
		return "Failed to load main.tscn"
	if not ("MAX_COINS_PER_WAVE" in m) or not m.has_method("claim_wave_coin_drop"):
		_cleanup(m, save_file)
		return "Main must define MAX_COINS_PER_WAVE (< 5) and claim_wave_coin_drop()"
	if m.MAX_COINS_PER_WAVE < 1 or m.MAX_COINS_PER_WAVE >= 5:
		var cap: int = m.MAX_COINS_PER_WAVE
		_cleanup(m, save_file)
		return "MAX_COINS_PER_WAVE must be between 1 and 4 (< 5), got %d" % cap

	var rock = load("res://scenes/brainrot_rock.tscn").instantiate()
	if not rock.has_method("compute_coin_drop"):
		rock.free()
		_cleanup(m, save_file)
		return "BrainrotRock must define compute_coin_drop(parent_node)"

	var level = m.current_level as LevelConfig
	for s in [101, 202, 303, 404, 505]:
		seed(s)
		for w_idx in range(level.waves.size()):
			m.start_wave(w_idx + 1)
			if m.wave_coins_dropped != 0:
				rock.free()
				_cleanup(m, save_file)
				return "start_wave() must reset wave_coins_dropped to 0"
			var wave_total := 0
			for e_cfg in level.waves[w_idx].enemies:
				wave_total += _sim_rock_tree_coins(rock, m, e_cfg.tier, e_cfg.custom_loot_coins)
			if wave_total < 1 or wave_total >= 5:
				rock.free()
				_cleanup(m, save_file)
				return "Wave %d dropped %d coins (seed=%d); expected 1..4 (< 5)" % [w_idx + 1, wave_total, s]
	rock.free()
	m.start_wave(1)
	if m.claim_wave_coin_drop(10) != m.MAX_COINS_PER_WAVE or m.claim_wave_coin_drop(1) != 0:
		_cleanup(m, save_file)
		return "claim_wave_coin_drop() must cap overflow requests at MAX_COINS_PER_WAVE"
	_cleanup(m, save_file)
	return ""

func test_powerup_drop_rate_unique_and_4s_duration() -> String:
	var rock_cls := load("res://scripts/brainrot_rock.gd")
	if not ("POWERUP_DROP_CHANCES" in rock_cls):
		return "BrainrotRock must define POWERUP_DROP_CHANCES constant"
	var ch: Dictionary = rock_cls.POWERUP_DROP_CHANCES
	if ch.get(4, 1.0) > 0.50 or ch.get(3, 1.0) > 0.25 or ch.get(2, 1.0) > 0.15 or ch.get(1, 1.0) > 0.10:
		return "Powerup drop chances must be reduced (T4<=0.50, T3<=0.25, T2<=0.15, T1<=0.10), got %s" % str(ch)

	var store = load("res://scripts/upgrade_store.gd").new()
	var save_file = "user://test_pup_rules_save.cfg"
	_cleanup(null, save_file)
	store.save_path = save_file
	store.multi_shot_level = 1
	var m = _mount_main(store)
	if m == null:
		return "Failed to load main.tscn"
	if not m.has_method("claim_powerup_drop_type"):
		_cleanup(m, save_file)
		return "Main must define claim_powerup_drop_type() so each powerup drops only once"

	var seen: Dictionary = {}
	for i in range(6):
		var picked: String = m.claim_powerup_drop_type(["MULTI_SHOT", "SHIELD", "LASER"])
		if i < 3:
			if picked == "" or seen.has(picked):
				_cleanup(m, save_file)
				return "First 3 powerup drops must each be unique non-empty, got '%s'" % picked
			seen[picked] = true
		elif picked != "":
			_cleanup(m, save_file)
			return "Each powerup can drop only once per run; 4th+ call returned '%s'" % picked

	m._on_play_pressed()
	var p = m.player
	if not ("POWERUP_DURATION" in p) or absf(p.POWERUP_DURATION - 4.0) > 0.05:
		_cleanup(m, save_file)
		return "PlayerCannon must define POWERUP_DURATION = 4.0s"

	p.collect_upgrade("LASER")
	p.collect_upgrade("SHIELD")
	p.collect_upgrade("MULTI_SHOT")
	if not ("shield_time_left" in p) or not ("multishot_time_left" in p):
		_cleanup(m, save_file)
		return "PlayerCannon must track shield_time_left and multishot_time_left"
	if absf(p.laser_time_left - 4.0) > 0.05 or absf(p.shield_time_left - 4.0) > 0.05 or absf(p.multishot_time_left - 4.0) > 0.05:
		_cleanup(m, save_file)
		return "All 3 powerups must start with 4.0s duration (laser=%.2f, shield=%.2f, multi=%.2f)" % [p.laser_time_left, p.shield_time_left, p.multishot_time_left]
	if p.bullet_count != 3 or not p.has_shield or not p.is_laser_active:
		_cleanup(m, save_file)
		return "Expected active laser, shield, and bullet_count=3 before expiry"

	p._physics_process(2.5)
	if p.bullet_count != 3 or not p.has_shield or not p.is_laser_active:
		_cleanup(m, save_file)
		return "All 3 powerups must remain active at 2.5s (< 4.0s)"

	p._physics_process(1.6)
	if p.is_laser_active or p.has_shield or p.bullet_count != 2:
		_cleanup(m, save_file)
		return "At 4.1s (> 4.0s), laser/shield must deactivate and multishot must revert to permanent base (2), got count=%d laser=%s shield=%s" % [p.bullet_count, str(p.is_laser_active), str(p.has_shield)]

	_cleanup(m, save_file)
	return ""
