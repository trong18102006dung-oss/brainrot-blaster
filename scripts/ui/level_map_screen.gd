extends Panel
class_name LevelMapScreen

signal closed
signal shop_requested
signal level_play_requested(level_id: int)
signal locked_level_tapped(level_id: int)

const INK := Color(0.086, 0.067, 0.157, 1.0)

var store: UpgradeStore = null
var scroll: ScrollContainer
var canvas: LevelMapCanvas
var stars_lbl: Label
var coins_lbl: Label
var preview_card: Panel
var preview_zone_lbl: Label
var preview_title_lbl: Label
var preview_info_lbl: Label
var preview_play_btn: Button
var preview_level_id: int = 1
var _built: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_if_needed()

func open_map(target_store: UpgradeStore) -> void:
	store = target_store
	_build_if_needed()
	refresh_map()
	if preview_card:
		preview_card.visible = false
	visible = true
	if is_inside_tree():
		call_deferred("_scroll_to_current_level")

func refresh_map() -> void:
	_build_if_needed()
	var unlocked := store.unlocked_level if store else 1
	var stars_dict := store.level_stars if store else {}
	var total_stars := store.get_total_stars() if store else 0
	var coins := store.coins if store else 0
	var gems := store.diamonds if store else 0
	var eq_skin := store.equipped_skin if store else "classic"
	if stars_lbl:
		stars_lbl.text = "⭐ %d / %d" % [total_stars, LevelCatalog.TOTAL_LEVELS * 3]
	if coins_lbl:
		coins_lbl.text = "🪙 %d  💎 %d" % [coins, gems]
	if canvas:
		canvas.sync_progress(unlocked, stars_dict, eq_skin)

func get_level_button(level_id: int) -> Button:
	_build_if_needed()
	return canvas.get_level_button(level_id) if canvas else null

func select_level_node(level_id: int) -> void:
	var unlocked := store.unlocked_level if store else 1
	if level_id > unlocked:
		if preview_card:
			preview_card.visible = false
		locked_level_tapped.emit(level_id)
		return
	preview_level_id = level_id
	var cfg := LevelCatalog.load_level(level_id)
	var z := LevelCatalog.get_zone_for_level(level_id)
	var best_s := store.get_level_stars(level_id) if store else 0
	var star_txt := ("★".repeat(best_s) + "☆".repeat(3 - best_s)) if best_s > 0 else "Chưa hoàn thành"
	var waves_n := cfg.waves.size() if cfg else 3
	var total_hp := LevelCatalog.compute_level_total_hp(cfg)
	var boss_tag := "  •  👑 BOSS" if LevelCatalog.is_boss_level(level_id) else ""
	if preview_zone_lbl:
		preview_zone_lbl.text = z["name"]
		preview_zone_lbl.add_theme_color_override("font_color", z["accent"])
	if preview_title_lbl:
		preview_title_lbl.text = cfg.level_name if cfg else ("Màn %d" % level_id)
	if preview_info_lbl:
		preview_info_lbl.text = "%d Wave  •  Tổng HP: %d%s\nKỷ lục: %s" % [waves_n, total_hp, boss_tag, star_txt]
	if preview_play_btn:
		preview_play_btn.text = "▶ PLAY (MÀN %d)" % level_id
	if preview_card:
		preview_card.visible = true
	var sm := AudioSystem.get_instance(self)
	if sm:
		sm.play_ui("click")

func confirm_play_selected() -> void:
	if preview_card:
		preview_card.visible = false
	visible = false
	level_play_requested.emit(preview_level_id)

func _scroll_to_current_level() -> void:
	if scroll == null or canvas == null:
		return
	var target_lv := store.unlocked_level if store else 1
	var c := canvas.get_node_center(target_lv)
	var view_h := scroll.size.y if scroll.size.y > 100.0 else 1100.0
	var target_scroll := int(clampf(c.y - view_h * 0.56, 0.0, maxf(0.0, LevelMapCanvas.MAP_HEIGHT - view_h)))
	scroll.scroll_vertical = target_scroll

func _build_if_needed() -> void:
	if _built:
		return
	_built = true
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.08, 0.06, 0.16, 1.0)
	add_theme_stylebox_override("panel", bg_sb)

	scroll = ScrollContainer.new()
	scroll.name = "MapScroll"
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 104.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(scroll)

	canvas = LevelMapCanvas.new()
	canvas.name = "MapRoadCanvas"
	canvas.node_clicked.connect(select_level_node)
	scroll.add_child(canvas)

	_build_top_header()
	_build_preview_card()

func _build_top_header() -> void:
	var header := Panel.new()
	header.name = "MapHeader"
	header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header.offset_bottom = 104.0
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.11, 0.08, 0.23, 0.98)
	hsb.border_color = INK
	hsb.border_width_bottom = 5
	header.add_theme_stylebox_override("panel", hsb)
	add_child(header)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 18; row.offset_right = -18; row.offset_top = 18; row.offset_bottom = -14
	row.add_theme_constant_override("separation", 10)
	header.add_child(row)

	var back_btn := _make_pill_btn("←", Color(0.95, 0.34, 0.44), Color.WHITE, Vector2(64, 58), 26)
	back_btn.name = "BackButton"
	back_btn.pressed.connect(func():
		visible = false
		closed.emit()
	)
	row.add_child(back_btn)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 0)
	row.add_child(title_box)

	var title := Label.new()
	title.text = "🗺️ LEVEL"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.22))
	title.add_theme_color_override("font_outline_color", INK)
	title.add_theme_constant_override("outline_size", 5)
	title_box.add_child(title)

	stars_lbl = Label.new()
	stars_lbl.text = "⭐ 0 / %d" % (LevelCatalog.TOTAL_LEVELS * 3)
	stars_lbl.add_theme_font_size_override("font_size", 15)
	stars_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0))
	title_box.add_child(stars_lbl)

	coins_lbl = Label.new()
	coins_lbl.text = "🪙 0"
	coins_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coins_lbl.add_theme_font_size_override("font_size", 20)
	coins_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.22))
	row.add_child(coins_lbl)

	var shop_btn := _make_pill_btn("🛒", Color(0.96, 0.30, 0.68), Color.WHITE, Vector2(60, 58), 24)
	shop_btn.name = "MapShopButton"
	shop_btn.pressed.connect(func(): shop_requested.emit())
	row.add_child(shop_btn)

func _build_preview_card() -> void:
	preview_card = Panel.new()
	preview_card.name = "LevelPreviewCard"
	preview_card.visible = false
	preview_card.anchor_left = 0.5; preview_card.anchor_right = 0.5
	preview_card.anchor_top = 1.0; preview_card.anchor_bottom = 1.0
	preview_card.offset_left = -334.0; preview_card.offset_right = 334.0
	preview_card.offset_top = -440.0; preview_card.offset_bottom = -30.0
	var card_sb := StyleBoxTexture.new()
	card_sb.texture = load("res://assets/ui_panel_card.svg")
	card_sb.texture_margin_left = 36.0; card_sb.texture_margin_top = 36.0
	card_sb.texture_margin_right = 36.0; card_sb.texture_margin_bottom = 36.0
	preview_card.add_theme_stylebox_override("panel", card_sb)
	add_child(preview_card)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 36; box.offset_top = 42; box.offset_right = -38; box.offset_bottom = -32
	box.add_theme_constant_override("separation", 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	preview_card.add_child(box)

	var top_row := HBoxContainer.new()
	box.add_child(top_row)
	preview_zone_lbl = Label.new()
	preview_zone_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_zone_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	preview_zone_lbl.add_theme_font_size_override("font_size", 20)
	top_row.add_child(preview_zone_lbl)

	var close_x := _make_pill_btn("✕", Color(0.32, 0.26, 0.50), Color.WHITE, Vector2(58, 54), 24)
	close_x.pressed.connect(func(): preview_card.visible = false)
	top_row.add_child(close_x)

	preview_title_lbl = Label.new()
	preview_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_title_lbl.add_theme_font_size_override("font_size", 32)
	preview_title_lbl.add_theme_color_override("font_color", Color.WHITE)
	preview_title_lbl.add_theme_color_override("font_outline_color", INK)
	preview_title_lbl.add_theme_constant_override("outline_size", 7)
	box.add_child(preview_title_lbl)

	preview_info_lbl = Label.new()
	preview_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_info_lbl.add_theme_font_size_override("font_size", 21)
	preview_info_lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	box.add_child(preview_info_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	box.add_child(btn_row)

	preview_play_btn = _make_tex_btn("▶ PLAY", "res://assets/ui_btn_green.svg", "res://assets/ui_btn_green_pressed.svg", Color.WHITE, 30)
	preview_play_btn.name = "PreviewPlayButton"
	preview_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_play_btn.pressed.connect(func(): confirm_play_selected())
	btn_row.add_child(preview_play_btn)

func _make_pill_btn(txt: String, col: Color, font_col: Color, sz: Vector2, fs: int) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", col.darkened(0.65))
	b.add_theme_constant_override("outline_size", 3)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col; sb.border_color = col.lightened(0.68); sb.set_border_width_all(3); sb.border_width_bottom = 6; sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0.03, 0.08, 0.25, 0.55); sb.shadow_size = 4; sb.shadow_offset = Vector2(0, 4)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	return b

func _make_tex_btn(txt: String, norm_p: String, press_p: String, col: Color, fs: int) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 88)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_hover_color", col)
	b.add_theme_color_override("font_pressed_color", col)
	b.add_theme_color_override("font_outline_color", Color(0.05, 0.34, 0.09, 0.9))
	b.add_theme_constant_override("outline_size", 4)
	var sn := StyleBoxTexture.new(); sn.texture = load(norm_p)
	sn.texture_margin_left = 36.0; sn.texture_margin_right = 36.0; sn.texture_margin_top = 10.0; sn.texture_margin_bottom = 14.0
	sn.content_margin_top = 2.0; sn.content_margin_bottom = 12.0
	var sp := StyleBoxTexture.new(); sp.texture = load(press_p)
	sp.texture_margin_left = 36.0; sp.texture_margin_right = 36.0; sp.texture_margin_top = 12.0; sp.texture_margin_bottom = 12.0
	sp.content_margin_top = 4.0; sp.content_margin_bottom = 4.0
	b.add_theme_stylebox_override("normal", sn)
	b.add_theme_stylebox_override("hover", sn)
	b.add_theme_stylebox_override("pressed", sp)
	return b
