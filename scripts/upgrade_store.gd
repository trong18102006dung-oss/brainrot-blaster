extends RefCounted
class_name UpgradeStore

const BASE_FIRE_RATE: float = 0.16
const MAX_FIRE_RATE_LEVEL: int = 8
const MAX_DAMAGE_LEVEL: int = 8
const MAX_MULTI_SHOT_LEVEL: int = 3

var save_path: String = "user://player_save.cfg"
var coins: int = 0
var diamonds: int = 0
var total_topup_vnd: int = 0
var owned_skins: Array[String] = ["classic"]
var equipped_skin: String = "classic"
var best_score: int = 0
var best_wave: int = 0
var unlocked_level: int = 1
var selected_level: int = 1
var level_stars: Dictionary = {}
var fire_rate_level: int = 0
var damage_level: int = 0
var multi_shot_level: int = 0

var start_shield: bool = false
var start_laser: bool = false
var start_multishot: bool = false

func get_fire_rate() -> float:
	return maxf(0.072, BASE_FIRE_RATE - float(fire_rate_level) * 0.011)

func get_damage() -> int:
	return 1 + damage_level

func get_base_bullets() -> int:
	return 1 + multi_shot_level

func get_cost(item_id: String) -> int:
	match item_id:
		"fire_rate":
			return -1 if fire_rate_level >= MAX_FIRE_RATE_LEVEL else 10 + fire_rate_level * 10
		"damage":
			return -1 if damage_level >= MAX_DAMAGE_LEVEL else 12 + damage_level * 12
		"multi_shot":
			return -1 if multi_shot_level >= MAX_MULTI_SHOT_LEVEL else 25 * (multi_shot_level + 1)
		"start_shield":
			return -1 if start_shield else 15
		"start_laser":
			return -1 if start_laser else 20
		"start_multishot":
			return -1 if start_multishot else 15
	return -1

func buy_item(item_id: String) -> bool:
	var cost := get_cost(item_id)
	if cost <= 0 or coins < cost:
		return false
	coins -= cost
	match item_id:
		"fire_rate": fire_rate_level += 1
		"damage": damage_level += 1
		"multi_shot": multi_shot_level += 1
		"start_shield": start_shield = true
		"start_laser": start_laser = true
		"start_multishot": start_multishot = true
	save_data()
	return true

func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	coins += amount
	save_data()

func purchase_topup_pack(pack_id: String) -> bool:
	var pack := SkinCatalog.get_topup_pack(pack_id)
	if pack.is_empty():
		return false
	# shortcut: sandbox top-up credits diamonds directly, replace with Google Play Billing verification on store release
	diamonds += int(pack["diamonds"])
	total_topup_vnd += int(pack["vnd"])
	save_data()
	return true

func is_skin_owned(skin_id: String) -> bool:
	return skin_id == "classic" or owned_skins.has(skin_id)

func buy_skin(skin_id: String) -> bool:
	var info := SkinCatalog.get_skin(skin_id)
	if info.is_empty() or is_skin_owned(skin_id):
		return false
	var curr := str(info["currency"])
	var price := int(info["price"])
	if curr == "coins":
		if coins < price:
			return false
		coins -= price
	elif curr == "diamonds":
		if diamonds < price:
			return false
		diamonds -= price
	elif curr != "free":
		return false
	owned_skins.append(skin_id)
	equipped_skin = skin_id
	save_data()
	return true

func equip_skin(skin_id: String) -> bool:
	if not is_skin_owned(skin_id):
		return false
	equipped_skin = skin_id
	save_data()
	return true

func record_run_result(score: int, wave: int) -> void:
	var changed := false
	if score > best_score:
		best_score = score
		changed = true
	if wave > best_wave:
		best_wave = wave
		changed = true
	if changed:
		save_data()

func get_level_stars(level_id: int) -> int:
	return int(level_stars.get(level_id, 0))

func get_total_stars() -> int:
	var total := 0
	for k in level_stars.keys():
		total += int(level_stars[k])
	return total

func complete_level(level_id: int, stars: int) -> void:
	var cid := clampi(level_id, 1, LevelCatalog.TOTAL_LEVELS)
	var s := clampi(stars, 1, 3)
	if s > get_level_stars(cid):
		level_stars[cid] = s
	if cid + 1 > unlocked_level:
		unlocked_level = mini(cid + 1, LevelCatalog.TOTAL_LEVELS)
	selected_level = mini(cid + 1, LevelCatalog.TOTAL_LEVELS)
	save_data()

func consume_run_boosters(player: PlayerCannon) -> void:
	if player == null:
		return
	var used := false
	if start_shield:
		player.collect_upgrade("SHIELD")
		start_shield = false
		used = true
	if start_laser:
		player.collect_upgrade("LASER")
		start_laser = false
		used = true
	if start_multishot:
		player.collect_upgrade("MULTI_SHOT")
		start_multishot = false
		used = true
	if used:
		save_data()

func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "coins", coins)
	cfg.set_value("player", "diamonds", diamonds)
	cfg.set_value("player", "total_topup_vnd", total_topup_vnd)
	cfg.set_value("player", "best_score", best_score)
	cfg.set_value("player", "best_wave", best_wave)
	cfg.set_value("player", "fire_rate_lv", fire_rate_level)
	cfg.set_value("player", "damage_lv", damage_level)
	cfg.set_value("player", "multi_lv", multi_shot_level)
	cfg.set_value("booster", "shield", start_shield)
	cfg.set_value("booster", "laser", start_laser)
	cfg.set_value("booster", "multi", start_multishot)
	cfg.set_value("campaign", "unlocked_level", unlocked_level)
	cfg.set_value("campaign", "selected_level", selected_level)
	cfg.set_value("skins", "owned", owned_skins)
	cfg.set_value("skins", "equipped", equipped_skin)
	for lvl_id in level_stars.keys():
		cfg.set_value("campaign_stars", "lv_%d" % int(lvl_id), int(level_stars[lvl_id]))
	cfg.save(save_path)

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	coins = int(cfg.get_value("player", "coins", 0))
	diamonds = int(cfg.get_value("player", "diamonds", 0))
	total_topup_vnd = int(cfg.get_value("player", "total_topup_vnd", 0))
	best_score = int(cfg.get_value("player", "best_score", 0))
	best_wave = int(cfg.get_value("player", "best_wave", 0))
	fire_rate_level = clampi(int(cfg.get_value("player", "fire_rate_lv", 0)), 0, MAX_FIRE_RATE_LEVEL)
	damage_level = clampi(int(cfg.get_value("player", "damage_lv", 0)), 0, MAX_DAMAGE_LEVEL)
	multi_shot_level = clampi(int(cfg.get_value("player", "multi_lv", 0)), 0, MAX_MULTI_SHOT_LEVEL)
	start_shield = bool(cfg.get_value("booster", "shield", false))
	start_laser = bool(cfg.get_value("booster", "laser", false))
	start_multishot = bool(cfg.get_value("booster", "multi", false))
	unlocked_level = clampi(int(cfg.get_value("campaign", "unlocked_level", 1)), 1, LevelCatalog.TOTAL_LEVELS)
	selected_level = clampi(int(cfg.get_value("campaign", "selected_level", unlocked_level)), 1, unlocked_level)
	level_stars.clear()
	if cfg.has_section("campaign_stars"):
		for i in range(1, LevelCatalog.TOTAL_LEVELS + 1):
			var st := int(cfg.get_value("campaign_stars", "lv_%d" % i, 0))
			if st > 0:
				level_stars[i] = clampi(st, 1, 3)
	owned_skins = ["classic"]
	var raw_owned: Variant = cfg.get_value("skins", "owned", ["classic"])
	if raw_owned is Array:
		for sid in raw_owned:
			var s := str(sid)
			if not owned_skins.has(s) and not SkinCatalog.get_skin(s).is_empty():
				owned_skins.append(s)
	var eq := str(cfg.get_value("skins", "equipped", "classic"))
	equipped_skin = eq if is_skin_owned(eq) else "classic"
