extends RefCounted
class_name LevelCatalog

const TOTAL_LEVELS: int = 14

# Thứ tự 14 con Brainrot từ nhỏ nhất (stt=1, HP=10) -> to nhất (stt=14, HP=140)
const CREATURE_ROSTER: Array[Dictionary] = [
	{"stt": 1, "id": "tungtung", "name": "Tung Tung Sahur", "tier": 1, "hp": 10},
	{"stt": 2, "id": "trippi", "name": "Trippi Troppi", "tier": 1, "hp": 20},
	{"stt": 3, "id": "burbaloni", "name": "Burbaloni Luliloli", "tier": 1, "hp": 30},
	{"stt": 4, "id": "cappuccino", "name": "Cappuccino Assassino", "tier": 2, "hp": 40},
	{"stt": 5, "id": "boneca", "name": "Boneca Ambalabu", "tier": 2, "hp": 50},
	{"stt": 6, "id": "chimpanzini", "name": "Chimpanzini Bananini", "tier": 2, "hp": 60},
	{"stt": 7, "id": "orangutini", "name": "Orangutini Ananasini", "tier": 2, "hp": 70},
	{"stt": 8, "id": "tralalero", "name": "Tralalero Tralala", "tier": 3, "hp": 80},
	{"stt": 9, "id": "bombini", "name": "Bombini Gusini", "tier": 3, "hp": 90},
	{"stt": 10, "id": "frigo", "name": "Frigo Camelo", "tier": 3, "hp": 100},
	{"stt": 11, "id": "bombardino", "name": "Bombardino Crocodillo", "tier": 3, "hp": 110},
	{"stt": 12, "id": "lirili", "name": "Lirili Larila", "tier": 4, "hp": 120},
	{"stt": 13, "id": "udin", "name": "Udin Din Din Dun", "tier": 4, "hp": 130},
	{"stt": 14, "id": "brrpatapim", "name": "Brr Brr Patapim", "tier": 4, "hp": 140},
]

const ZONES: Array[Dictionary] = [
	{
		"id": 1,
		"name": "CHƯƠNG 1: THUNG LŨNG PASTA",
		"range": Vector2i(1, 3),
		"bg_top": Color(0.24, 0.56, 0.96),
		"bg_bottom": Color(0.99, 0.78, 0.52),
		"accent": Color(1.0, 0.85, 0.18),
		"node_color": Color(0.24, 0.86, 0.34),
	},
	{
		"id": 2,
		"name": "CHƯƠNG 2: ĐẤU TRƯỜNG LA MÃ",
		"range": Vector2i(4, 7),
		"bg_top": Color(0.86, 0.36, 0.44),
		"bg_bottom": Color(0.99, 0.66, 0.32),
		"accent": Color(1.0, 0.54, 0.16),
		"node_color": Color(0.18, 0.78, 0.98),
	},
	{
		"id": 3,
		"name": "CHƯƠNG 3: THÀNH PHỐ NEON MEME",
		"range": Vector2i(8, 11),
		"bg_top": Color(0.30, 0.14, 0.66),
		"bg_bottom": Color(0.88, 0.24, 0.64),
		"accent": Color(1.0, 0.28, 0.74),
		"node_color": Color(0.74, 0.34, 1.0),
	},
	{
		"id": 4,
		"name": "CHƯƠNG 4: VŨ TRỤ BRAINROT",
		"range": Vector2i(12, 14),
		"bg_top": Color(0.08, 0.09, 0.28),
		"bg_bottom": Color(0.24, 0.15, 0.54),
		"accent": Color(0.24, 0.94, 1.0),
		"node_color": Color(1.0, 0.72, 0.14),
	},
]

static func get_level_path(level_id: int) -> String:
	var cid := clampi(level_id, 1, TOTAL_LEVELS)
	return "res://data/levels/level_%d.tres" % cid

static func load_level(level_id: int) -> LevelConfig:
	var path := get_level_path(level_id)
	if not ResourceLoader.exists(path):
		return null
	return load(path) as LevelConfig

static func is_boss_level(level_id: int) -> bool:
	for z in ZONES:
		var r: Vector2i = z["range"]
		if level_id == r.y:
			return true
	return false

static func get_zone_index_for_level(level_id: int) -> int:
	var cid := clampi(level_id, 1, TOTAL_LEVELS)
	for i in range(ZONES.size()):
		var r: Vector2i = ZONES[i]["range"]
		if cid >= r.x and cid <= r.y:
			return i
	return ZONES.size() - 1

static func get_zone_for_level(level_id: int) -> Dictionary:
	return ZONES[get_zone_index_for_level(level_id)]

static func compute_level_total_hp(cfg: LevelConfig) -> int:
	if cfg == null:
		return 0
	var total := 0
	for w in cfg.waves:
		for e in w.enemies:
			total += e.hp
	return total

static func calculate_stars(has_revived: bool, shield_breaks: int = 0) -> int:
	if has_revived:
		return 1
	if shield_breaks > 0:
		return 2
	return 3
