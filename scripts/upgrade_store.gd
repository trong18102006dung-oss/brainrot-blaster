extends RefCounted
class_name UpgradeStore

const BASE_FIRE_RATE: float = 0.16
const MAX_FIRE_RATE_LEVEL: int = 8
const MAX_DAMAGE_LEVEL: int = 8
const MAX_MULTI_SHOT_LEVEL: int = 3

var save_path: String = "user://player_save.cfg"
var coins: int = 0
var best_score: int = 0
var best_wave: int = 0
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
	cfg.set_value("player", "best_score", best_score)
	cfg.set_value("player", "best_wave", best_wave)
	cfg.set_value("player", "fire_rate_lv", fire_rate_level)
	cfg.set_value("player", "damage_lv", damage_level)
	cfg.set_value("player", "multi_lv", multi_shot_level)
	cfg.set_value("booster", "shield", start_shield)
	cfg.set_value("booster", "laser", start_laser)
	cfg.set_value("booster", "multi", start_multishot)
	cfg.save(save_path)

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	coins = int(cfg.get_value("player", "coins", 0))
	best_score = int(cfg.get_value("player", "best_score", 0))
	best_wave = int(cfg.get_value("player", "best_wave", 0))
	fire_rate_level = clampi(int(cfg.get_value("player", "fire_rate_lv", 0)), 0, MAX_FIRE_RATE_LEVEL)
	damage_level = clampi(int(cfg.get_value("player", "damage_lv", 0)), 0, MAX_DAMAGE_LEVEL)
	multi_shot_level = clampi(int(cfg.get_value("player", "multi_lv", 0)), 0, MAX_MULTI_SHOT_LEVEL)
	start_shield = bool(cfg.get_value("booster", "shield", false))
	start_laser = bool(cfg.get_value("booster", "laser", false))
	start_multishot = bool(cfg.get_value("booster", "multi", false))
