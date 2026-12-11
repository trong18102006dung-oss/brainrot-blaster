extends RefCounted
class_name SkinCatalog

const SHADER_PATH := "res://assets/cannon_skin.gdshader"

const SKINS: Array[Dictionary] = [
	{
		"id": "classic",
		"name": "Classic Espresso",
		"desc": "Pháo 3D nguyên bản Brainrot",
		"currency": "free",
		"price": 0,
		"vip": false,
		"hue": 0.0, "sat": 1.0, "val": 1.0, "tint": Color(1.0, 1.0, 1.0), "tint_str": 0.0, "rainbow": 0.0, "sheen": 0.0,
	},
	{
		"id": "gold_tung",
		"name": "Tung Tung Hoàng Kim",
		"desc": "Lớp sơn vàng 24K lấp lánh",
		"currency": "coins",
		"price": 150,
		"vip": false,
		"hue": 0.03, "sat": 1.35, "val": 1.25, "tint": Color(1.0, 0.86, 0.18), "tint_str": 0.68, "rainbow": 0.0, "sheen": 0.65,
	},
	{
		"id": "neon_meme",
		"name": "Neon Synthwave",
		"desc": "Phối tím-hồng nổi bật sàn nhảy",
		"currency": "coins",
		"price": 300,
		"vip": false,
		"hue": 0.68, "sat": 1.40, "val": 1.20, "tint": Color(0.76, 0.24, 1.0), "tint_str": 0.72, "rainbow": 0.0, "sheen": 0.55,
	},
	{
		"id": "cyber_plasma",
		"name": "Cyber Plasma",
		"desc": "VIP Nạp • Lam điện cao áp phát sáng",
		"currency": "diamonds",
		"price": 80,
		"vip": true,
		"hue": 0.45, "sat": 1.35, "val": 1.26, "tint": Color(0.14, 0.88, 1.0), "tint_str": 0.78, "rainbow": 0.0, "sheen": 0.75,
	},
	{
		"id": "royal_patapim",
		"name": "Patapim Hoàng Gia",
		"desc": "VIP Nạp • Đỏ rực lửa + hào quang vàng",
		"currency": "diamonds",
		"price": 180,
		"vip": true,
		"hue": -0.06, "sat": 1.50, "val": 1.18, "tint": Color(1.0, 0.16, 0.24), "tint_str": 0.72, "rainbow": 0.0, "sheen": 0.80,
	},
	{
		"id": "galaxy_brainrot",
		"name": "Galaxy Brainrot",
		"desc": "VIP Nạp • Cầu vồng vũ trụ đổi sắc liên tục",
		"currency": "diamonds",
		"price": 350,
		"vip": true,
		"hue": 0.22, "sat": 1.45, "val": 1.26, "tint": Color(1.0, 0.95, 1.0), "tint_str": 0.0, "rainbow": 0.35, "sheen": 0.85,
	},
]

const TOPUP_PACKS: Array[Dictionary] = [
	{"id": "pack_starter", "name": "Gói Khởi Đầu", "vnd": 25000, "price_label": "25.000đ", "diamonds": 60, "badge": ""},
	{"id": "pack_popular", "name": "Gói Phổ Biến", "vnd": 49000, "price_label": "49.000đ", "diamonds": 130, "badge": "🔥 HOT"},
	{"id": "pack_pro", "name": "Gói Đại Gia", "vnd": 99000, "price_label": "99.000đ", "diamonds": 300, "badge": "⭐ +25%"},
	{"id": "pack_king", "name": "Gói Trùm Brainrot", "vnd": 199000, "price_label": "199.000đ", "diamonds": 700, "badge": "👑 BEST"},
]

static func get_skin(skin_id: String) -> Dictionary:
	for s in SKINS:
		if s["id"] == skin_id:
			return s
	return {}

static func get_topup_pack(pack_id: String) -> Dictionary:
	for p in TOPUP_PACKS:
		if p["id"] == pack_id:
			return p
	return {}

static func make_skin_material(skin_id: String) -> ShaderMaterial:
	if skin_id == "" or skin_id == "classic":
		return null
	var info := get_skin(skin_id)
	if info.is_empty():
		return null
	var sh := load(SHADER_PATH) as Shader
	if sh == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("hue_shift", float(info["hue"]))
	mat.set_shader_parameter("sat_boost", float(info["sat"]))
	mat.set_shader_parameter("val_boost", float(info["val"]))
	var tc := info["tint"] as Color
	mat.set_shader_parameter("tint_color", Vector3(tc.r, tc.g, tc.b))
	mat.set_shader_parameter("tint_strength", float(info["tint_str"]))
	mat.set_shader_parameter("rainbow_speed", float(info["rainbow"]))
	mat.set_shader_parameter("sheen_strength", float(info["sheen"]))
	return mat
