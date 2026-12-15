extends Control
class_name LevelMapCanvas

signal node_clicked(level_id: int)

const MAP_HEIGHT: float = 2420.0
const STEP_Y: float = 132.0
const ZONE_GAP_Y: float = 82.0
const BOTTOM_PAD: float = 175.0
const INK := Color(0.086, 0.067, 0.157, 1.0)

var unlocked_level: int = 1
var level_stars: Dictionary = {}
var level_buttons: Dictionary = {}
var star_labels: Dictionary = {}
var zone_banners: Array[Control] = []
var avatar_pin: TextureRect
var _pulse_t: float = 0.0
var _built: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(720.0, MAP_HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build_nodes_if_needed()
	resized.connect(_layout_all)
	_layout_all()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pulse_t += delta * 3.8
	if avatar_pin:
		var c := get_node_center(unlocked_level)
		var side := -1.0 if c.x > _canvas_width() * 0.5 else 1.0
		avatar_pin.position = Vector2(c.x + side * 66.0 - 30.0, c.y - 38.0 + sin(_pulse_t) * 6.0)
	queue_redraw()

func _canvas_width() -> float:
	return size.x if size.x >= 320.0 else 720.0

func get_node_center(level_id: int) -> Vector2:
	var cid := clampi(level_id, 1, LevelCatalog.TOTAL_LEVELS)
	var idx := cid - 1
	var zone_idx := LevelCatalog.get_zone_index_for_level(cid)
	var y := MAP_HEIGHT - BOTTOM_PAD - float(idx) * STEP_Y - float(zone_idx) * ZONE_GAP_Y
	var w := _canvas_width()
	var amp := minf(w * 0.27, 195.0)
	var x := w * 0.5 + sin(float(idx) * 0.96 + 0.45) * amp
	return Vector2(x, y)

func sync_progress(p_unlocked: int, p_stars: Dictionary, equipped_skin: String = "classic") -> void:
	unlocked_level = clampi(p_unlocked, 1, LevelCatalog.TOTAL_LEVELS)
	level_stars = p_stars.duplicate()
	_build_nodes_if_needed()
	_refresh_node_styles()
	if avatar_pin:
		avatar_pin.material = SkinCatalog.make_skin_material(equipped_skin)
	_layout_all()
	queue_redraw()

func get_level_button(level_id: int) -> Button:
	_build_nodes_if_needed()
	return level_buttons.get(level_id, null) as Button

func _build_nodes_if_needed() -> void:
	if _built:
		return
	_built = true
	for z in LevelCatalog.ZONES:
		var banner := _make_zone_banner(z)
		add_child(banner)
		zone_banners.append(banner)

	for i in range(1, LevelCatalog.TOTAL_LEVELS + 1):
		var btn := Button.new()
		btn.name = "LevelNode_%d" % i
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_filter = Control.MOUSE_FILTER_STOP
		var lid := i
		btn.pressed.connect(func(): node_clicked.emit(lid))
		add_child(btn)
		level_buttons[i] = btn

		var st := Label.new()
		st.name = "LevelStars_%d" % i
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st.add_theme_font_size_override("font_size", 18)
		st.add_theme_color_override("font_outline_color", INK)
		st.add_theme_constant_override("outline_size", 5)
		add_child(st)
		star_labels[i] = st

	avatar_pin = TextureRect.new()
	avatar_pin.name = "PlayerAvatarPin"
	avatar_pin.texture = load("res://assets/brainrot_cannon_fx_1.png")
	avatar_pin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar_pin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar_pin.custom_minimum_size = Vector2(62, 62)
	avatar_pin.size = Vector2(62, 62)
	avatar_pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(avatar_pin)

func _make_zone_banner(z: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.08, 0.22, 0.92)
	sb.border_color = z["accent"]
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	sb.shadow_color = INK
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(4, 5)
	sb.content_margin_left = 18; sb.content_margin_right = 18
	sb.content_margin_top = 6; sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = z["name"]
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", z["accent"])
	p.add_child(lbl)
	return p

func _refresh_node_styles() -> void:
	for i in range(1, LevelCatalog.TOTAL_LEVELS + 1):
		var btn := level_buttons[i] as Button
		var st_lbl := star_labels[i] as Label
		var is_boss := LevelCatalog.is_boss_level(i)
		var is_locked := i > unlocked_level
		var is_current := i == unlocked_level
		var stars := int(level_stars.get(i, 0))
		var z := LevelCatalog.get_zone_for_level(i)

		var sz := Vector2(92, 92) if is_boss else Vector2(78, 78)
		btn.size = sz
		btn.custom_minimum_size = sz
		var bg: Color
		var border := INK
		if is_locked:
			bg = Color(0.22, 0.19, 0.34, 0.95)
			btn.text = "🔒\n%d" % i
			btn.add_theme_font_size_override("font_size", 17)
			btn.add_theme_color_override("font_color", Color(0.68, 0.66, 0.80))
		elif is_current:
			bg = Color(1.0, 0.62, 0.14) if not is_boss else Color(1.0, 0.28, 0.24)
			border = Color(1.0, 0.96, 0.55)
			btn.text = ("👑\n%d" % i) if is_boss else str(i)
			btn.add_theme_font_size_override("font_size", 22 if is_boss else 28)
			btn.add_theme_color_override("font_color", Color.WHITE)
		else:
			bg = Color(0.95, 0.30, 0.38) if is_boss else z["node_color"]
			btn.text = ("👑\n%d" % i) if is_boss else str(i)
			btn.add_theme_font_size_override("font_size", 22 if is_boss else 27)
			btn.add_theme_color_override("font_color", Color.WHITE)

		btn.add_theme_color_override("font_outline_color", INK)
		btn.add_theme_constant_override("outline_size", 6)
		var norm := _make_node_box(bg, border, int(sz.x * 0.5), 4 if not is_current else 5)
		var press := _make_node_box(bg.darkened(0.16), border, int(sz.x * 0.5), 4)
		press.shadow_offset = Vector2(2, 2)
		btn.add_theme_stylebox_override("normal", norm)
		btn.add_theme_stylebox_override("hover", norm)
		btn.add_theme_stylebox_override("pressed", press)

		if is_locked:
			st_lbl.text = ""
		elif stars > 0:
			st_lbl.text = "★".repeat(stars) + "☆".repeat(3 - stars)
			st_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.18))
		else:
			st_lbl.text = "▶ CHƠI" if is_current else "☆☆☆"
			st_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.55) if is_current else Color(0.75, 0.78, 0.9))

func _make_node_box(fill: Color, border: Color, rad: int, bw: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.shadow_color = INK
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(4, 6)
	return sb

func _layout_all() -> void:
	if not _built:
		return
	var w := _canvas_width()
	for zi in range(zone_banners.size()):
		var first_lv: int = (LevelCatalog.ZONES[zi]["range"] as Vector2i).x
		var c := get_node_center(first_lv)
		var b := zone_banners[zi]
		b.size = Vector2(minf(w - 64.0, 440.0), 40.0)
		var by := c.y + 78.0 if zi == 0 else ((c.y + get_node_center(first_lv - 1).y) * 0.5 - 10.0)
		b.position = Vector2((w - b.size.x) * 0.5, by)

	for i in range(1, LevelCatalog.TOTAL_LEVELS + 1):
		var c := get_node_center(i)
		var btn := level_buttons[i] as Button
		btn.position = c - btn.size * 0.5
		var st := star_labels[i] as Label
		st.size = Vector2(120.0, 26.0)
		st.position = Vector2(c.x - 60.0, c.y + btn.size.y * 0.5 + 2.0)

	if avatar_pin:
		var cc := get_node_center(unlocked_level)
		var side := -1.0 if cc.x > w * 0.5 else 1.0
		avatar_pin.position = Vector2(cc.x + side * 66.0 - 30.0, cc.y - 38.0)

func _draw() -> void:
	var w := _canvas_width()
	_draw_zone_backdrops(w)
	_draw_saga_road()
	var curr := get_node_center(unlocked_level)
	var pulse_r := 56.0 + sin(_pulse_t) * 8.0
	draw_circle(curr, pulse_r, Color(1.0, 0.88, 0.22, 0.26))
	draw_arc(curr, pulse_r + 3.0, 0.0, TAU, 36, Color(1.0, 0.92, 0.38, 0.72), 4.0)

func _draw_zone_backdrops(w: float) -> void:
	var band_h := MAP_HEIGHT / 4.0
	for zi in range(4):
		var z := LevelCatalog.ZONES[3 - zi]
		var y0 := float(zi) * band_h
		var y1 := y0 + band_h + 2.0
		var c_top := z["bg_top"] as Color
		var c_bot := z["bg_bottom"] as Color
		draw_polygon(
			PackedVector2Array([Vector2(0.0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0.0, y1)]),
			PackedColorArray([c_top, c_top, c_bot, c_bot])
		)
		for k in range(7):
			var px := fmod(float((zi * 13 + k * 7) * 97), w - 80.0) + 40.0
			var py := y0 + 55.0 + float(k) * (band_h / 7.5)
			if zi == 0:
				draw_circle(Vector2(px, py), 4.0 + float(k % 3) * 2.5, Color(1.0, 0.96, 0.72, 0.55))
			elif zi == 1:
				draw_arc(Vector2(px, py), 24.0 + float(k % 3) * 10.0, 0.0, TAU, 24, Color(1.0, 0.45, 0.85, 0.16), 3.0)
			else:
				draw_circle(Vector2(px, py), 34.0 + float(k % 3) * 14.0, Color(1.0, 1.0, 1.0, 0.12))

func _draw_saga_road() -> void:
	for i in range(1, LevelCatalog.TOTAL_LEVELS):
		var p1 := get_node_center(i)
		var p2 := get_node_center(i + 1)
		var p0 := get_node_center(maxi(1, i - 1))
		var p3 := get_node_center(mini(LevelCatalog.TOTAL_LEVELS, i + 2))
		var pts := PackedVector2Array()
		for s in range(17):
			pts.append(_catmull(p0, p1, p2, p3, float(s) / 16.0))
		var cleared := i < unlocked_level
		draw_polyline(pts, INK, 24.0, true)
		draw_polyline(pts, Color(1.0, 0.86, 0.22) if cleared else Color(0.32, 0.28, 0.48), 14.0, true)
		for s in range(2, pts.size() - 1, 3):
			draw_circle(pts[s], 3.2, Color(1.0, 0.98, 0.78) if cleared else Color(0.56, 0.52, 0.74))

func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
