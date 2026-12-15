extends Panel
class_name UpgradeShopPopup

signal closed
signal store_updated

const INK := Color(0.086, 0.067, 0.157, 1.0)

var store: UpgradeStore = null
var coins_lbl: Label
var diamonds_lbl: Label
var stats_lbl: Label
var upgrades_container: VBoxContainer
var skins_container: VBoxContainer
var topup_container: VBoxContainer
var tab_buttons: Dictionary = {}
var item_buttons: Dictionary = {}
var item_labels: Dictionary = {}
var skins_view: ShopSkinsView = ShopSkinsView.new()
var active_tab: String = "upgrades"
var _built: bool = false

const ITEMS := [
	{"id": "fire_rate", "title": "⚡ Tốc độ bắn", "desc": "Giảm thời gian giãn cách đạn"},
	{"id": "damage", "title": "💥 Sát thương (Dame)", "desc": "Tăng sát thương mỗi viên đạn"},
	{"id": "multi_shot", "title": "🔫 Nòng đạn cơ bản", "desc": "Tăng số tia bắn mặc định"},
	{"id": "start_shield", "title": "🛡️ Khiên Đầu Trận", "desc": "Bổ trợ: Khiên 4s (chặn 1 đòn)"},
	{"id": "start_laser", "title": "🔦 Tia Laser Đầu Trận", "desc": "Bổ trợ: Laser 4s ngay Wave 1"},
	{"id": "start_multishot", "title": "🚀 +1 Tia Đầu Trận", "desc": "Bổ trợ: +1 tia trong 4s"}
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui_if_needed()
	refresh_ui()

func open_shop(target_store: UpgradeStore, initial_tab: String = "upgrades") -> void:
	store = target_store
	_build_ui_if_needed()
	set_active_tab(initial_tab)
	refresh_ui()
	visible = true
	var sm := AudioSystem.get_instance(self)
	if sm: sm.play_ui("click")

func set_active_tab(tab_id: String) -> void:
	_build_ui_if_needed()
	active_tab = tab_id
	if upgrades_container: upgrades_container.visible = (tab_id == "upgrades")
	if skins_container: skins_container.visible = (tab_id == "skins")
	if topup_container: topup_container.visible = (tab_id == "topup")
	for tid in tab_buttons.keys():
		var b := tab_buttons[tid] as Button
		var selected: bool = (str(tid) == tab_id)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.16, 0.72, 1.0) if selected else Color(0.15, 0.24, 0.56)
		sb.border_color = Color(0.84, 0.98, 1.0) if selected else Color(0.45, 0.68, 0.98, 0.75)
		sb.set_border_width_all(3)
		sb.border_width_bottom = 6 if selected else 4
		sb.set_corner_radius_all(18)
		sb.shadow_color = Color(0.03, 0.08, 0.25, 0.45); sb.shadow_size = 3; sb.shadow_offset = Vector2(0, 3)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		var col := Color.WHITE if selected else Color(0.84, 0.93, 1.0)
		b.add_theme_color_override("font_color", col)
		b.add_theme_color_override("font_hover_color", col)
		b.add_theme_color_override("font_pressed_color", col)
		b.add_theme_color_override("font_outline_color", Color(0.04, 0.22, 0.56, 0.9))
		b.add_theme_constant_override("outline_size", 3)

func _build_ui_if_needed() -> void:
	if _built: return
	_built = true
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 32; root.offset_top = 42; root.offset_right = -34; root.offset_bottom = -32
	root.add_theme_constant_override("separation", 14)
	add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	root.add_child(header)

	var title := Label.new()
	title.text = "🛒 SHOP"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.22))
	title.add_theme_color_override("font_outline_color", INK)
	title.add_theme_constant_override("outline_size", 6)
	header.add_child(title)

	coins_lbl = Label.new()
	coins_lbl.add_theme_font_size_override("font_size", 26)
	coins_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.22))
	header.add_child(coins_lbl)

	diamonds_lbl = Label.new()
	diamonds_lbl.add_theme_font_size_override("font_size", 26)
	diamonds_lbl.add_theme_color_override("font_color", Color(0.36, 0.96, 1.0))
	header.add_child(diamonds_lbl)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	root.add_child(tabs)
	for td in [["upgrades", "🔧 Nâng cấp"], ["skins", "🎨 Skin pháo"], ["topup", "💎 Nạp tiền"]]:
		var tb := Button.new()
		tb.name = "Tab_" + td[0]
		tb.text = td[1]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 60)
		tb.focus_mode = Control.FOCUS_NONE
		tb.add_theme_font_size_override("font_size", 20)
		var target_id: String = td[0]
		tb.pressed.connect(func():
			var sm := AudioSystem.get_instance(self)
			if sm: sm.play_ui("click")
			set_active_tab(target_id)
		)
		tabs.add_child(tb)
		tab_buttons[target_id] = tb

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)

	upgrades_container = VBoxContainer.new()
	upgrades_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrades_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upgrades_container.add_theme_constant_override("separation", 12)
	body.add_child(upgrades_container)
	_build_upgrades_tab()

	skins_container = VBoxContainer.new()
	skins_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skins_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skins_container.add_theme_constant_override("separation", 10)
	skins_container.visible = false
	body.add_child(skins_container)
	skins_view.build_skins_tab(skins_container, _on_skin_action)

	topup_container = VBoxContainer.new()
	topup_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topup_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	topup_container.add_theme_constant_override("separation", 14)
	topup_container.visible = false
	body.add_child(topup_container)
	skins_view.build_topup_tab(topup_container, _on_topup_pressed)

	var close_btn := _make_styled_btn("✔ XONG", "res://assets/ui_btn_green.svg", Vector2(320, 76), 28)
	close_btn.add_theme_color_override("font_outline_color", Color(0.05, 0.36, 0.08, 0.9))
	close_btn.add_theme_constant_override("outline_size", 4)
	close_btn.pressed.connect(_on_close_pressed)
	root.add_child(close_btn)
	set_active_tab(active_tab)

func _build_upgrades_tab() -> void:
	stats_lbl = Label.new()
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_lbl.add_theme_font_size_override("font_size", 19)
	stats_lbl.add_theme_color_override("font_color", Color(0.8, 0.92, 1.0))
	upgrades_container.add_child(stats_lbl)
	for i in range(ITEMS.size()):
		if i == 3:
			var sep := Label.new()
			sep.text = "━━━ ✨ PHÉP BỔ TRỢ ĐẦU TRẬN ━━━"
			sep.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sep.add_theme_font_size_override("font_size", 18)
			sep.add_theme_color_override("font_color", Color(1.0, 0.78, 0.2))
			upgrades_container.add_child(sep)
		_add_item_row(ITEMS[i])

func _add_item_row(item: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	upgrades_container.add_child(row)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(text_col)

	var name_lbl := Label.new()
	name_lbl.add_theme_font_size_override("font_size", 22)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	text_col.add_child(name_lbl)
	item_labels[item["id"]] = name_lbl

	var desc_lbl := Label.new()
	desc_lbl.text = item["desc"]
	desc_lbl.add_theme_font_size_override("font_size", 16)
	desc_lbl.add_theme_color_override("font_color", Color(0.72, 0.82, 0.95))
	text_col.add_child(desc_lbl)

	var btn := _make_styled_btn("10 🪙", "res://assets/ui_btn_blue.svg", Vector2(168, 62), 20)
	btn.pressed.connect(func(): _on_buy_pressed(item["id"]))
	row.add_child(btn)
	item_buttons[item["id"]] = btn

func _make_styled_btn(text_str: String, tex_path: String, min_sz: Vector2, font_sz: int) -> Button:
	var b := Button.new()
	b.text = text_str
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(0.04, 0.22, 0.56, 0.88))
	b.add_theme_constant_override("outline_size", 3)
	var sb := StyleBoxTexture.new()
	sb.texture = load(tex_path)
	sb.texture_margin_left = 36; sb.texture_margin_right = 36; sb.texture_margin_top = 10; sb.texture_margin_bottom = 14
	sb.content_margin_top = 2.0; sb.content_margin_bottom = 10.0
	var sp := StyleBoxTexture.new()
	var press_path := tex_path.replace(".svg", "_pressed.svg")
	sp.texture = load(press_path if ResourceLoader.exists(press_path) else tex_path)
	sp.texture_margin_left = 36; sp.texture_margin_right = 36; sp.texture_margin_top = 12; sp.texture_margin_bottom = 12
	sp.content_margin_top = 4.0; sp.content_margin_bottom = 2.0
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sp)
	return b

func refresh_ui() -> void:
	if store == null or coins_lbl == null: return
	coins_lbl.text = "🪙 %d" % store.coins
	if diamonds_lbl: diamonds_lbl.text = "💎 %d" % store.diamonds
	var shots_per_sec := 1.0 / store.get_fire_rate()
	stats_lbl.text = "Dame: %d  |  Tốc độ: %.1f phát/s  |  Số tia: %d" % [store.get_damage(), shots_per_sec, store.get_base_bullets()]
	for item in ITEMS:
		var id: String = item["id"]
		var lbl: Label = item_labels[id]
		var btn: Button = item_buttons[id]
		var cost := store.get_cost(id)
		match id:
			"fire_rate": lbl.text = "%s (Lv.%d/%d)" % [item["title"], store.fire_rate_level, UpgradeStore.MAX_FIRE_RATE_LEVEL]
			"damage": lbl.text = "%s (Lv.%d/%d)" % [item["title"], store.damage_level, UpgradeStore.MAX_DAMAGE_LEVEL]
			"multi_shot": lbl.text = "%s (Lv.%d/%d)" % [item["title"], store.multi_shot_level, UpgradeStore.MAX_MULTI_SHOT_LEVEL]
			_: lbl.text = item["title"]
		if cost < 0:
			btn.text = "MAX ✔" if id in ["fire_rate", "damage", "multi_shot"] else "ĐÃ MANG ✔"
			btn.disabled = true
		else:
			btn.text = "%d 🪙" % cost
			btn.disabled = store.coins < cost
	skins_view.refresh_skins(store)

func _on_buy_pressed(item_id: String) -> void:
	if store and store.buy_item(item_id):
		var sm := AudioSystem.get_instance(self)
		if sm: sm.play_sfx("powerup", 360.0)
		refresh_ui()
		store_updated.emit()

func _on_skin_action(skin_id: String) -> void:
	if store == null: return
	var sm := AudioSystem.get_instance(self)
	if store.is_skin_owned(skin_id):
		if store.equip_skin(skin_id):
			if sm: sm.play_ui("click")
			refresh_ui()
			store_updated.emit()
		return
	var info := SkinCatalog.get_skin(skin_id)
	if str(info.get("currency", "")) == "diamonds" and store.diamonds < int(info.get("price", 0)):
		if sm: sm.play_ui("click")
		skins_view.set_topup_status("💎 Cần %d Kim cương để mở '%s' — hãy chọn gói nạp bên trên!" % [int(info["price"]), str(info["name"])], Color(1.0, 0.78, 0.35))
		set_active_tab("topup")
		return
	if store.buy_skin(skin_id):
		if sm: sm.play_sfx("powerup", 360.0)
		refresh_ui()
		store_updated.emit()

func _on_topup_pressed(pack_id: String) -> void:
	if store == null: return
	var pack := SkinCatalog.get_topup_pack(pack_id)
	if store.purchase_topup_pack(pack_id):
		var sm := AudioSystem.get_instance(self)
		if sm: sm.play_sfx("coin", 360.0)
		skins_view.set_topup_status("✔ Nạp thành công %s → +%d 💎! Chuyển sang tab Skin để mua ngay!" % [str(pack["price_label"]), int(pack["diamonds"])])
		refresh_ui()
		store_updated.emit()

func _on_close_pressed() -> void:
	var sm := AudioSystem.get_instance(self)
	if sm: sm.play_ui("click")
	visible = false
	closed.emit()
