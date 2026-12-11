extends RefCounted
class_name LevelCatalog

const TOTAL_LEVELS: int = 20

const ZONES: Array[Dictionary] = [
	{
		"id": 1,
		"name": "CHƯƠNG 1: THUNG LŨNG PASTA",
		"range": Vector2i(1, 5),
		"bg_top": Color(0.24, 0.56, 0.96),
		"bg_bottom": Color(0.99, 0.78, 0.52),
		"accent": Color(1.0, 0.85, 0.18),
		"node_color": Color(0.24, 0.86, 0.34),
	},
	{
		"id": 2,
		"name": "CHƯƠNG 2: ĐẤU TRƯỜNG LA MÃ",
		"range": Vector2i(6, 10),
		"bg_top": Color(0.86, 0.36, 0.44),
		"bg_bottom": Color(0.99, 0.66, 0.32),
		"accent": Color(1.0, 0.54, 0.16),
		"node_color": Color(0.18, 0.78, 0.98),
	},
	{
		"id": 3,
		"name": "CHƯƠNG 3: THÀNH PHỐ NEON MEME",
		"range": Vector2i(11, 15),
		"bg_top": Color(0.30, 0.14, 0.66),
		"bg_bottom": Color(0.88, 0.24, 0.64),
		"accent": Color(1.0, 0.28, 0.74),
		"node_color": Color(0.74, 0.34, 1.0),
	},
	{
		"id": 4,
		"name": "CHƯƠNG 4: VŨ TRỤ BRAINROT",
		"range": Vector2i(16, 20),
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
	return level_id > 0 and level_id % 5 == 0

static func get_zone_for_level(level_id: int) -> Dictionary:
	var idx := clampi((level_id - 1) / 5, 0, ZONES.size() - 1)
	return ZONES[idx]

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
