extends Panel
class_name UpgradeShopPopup

signal closed
signal store_updated

var store: UpgradeStore = null
var coins_lbl: Label
var stats_lbl: Label
var rows_box: VBoxContainer
var item_buttons: Dictionary = {}
var item_labels: Dictionary = {}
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

func open_shop(target_store: UpgradeStore) -> void:
	store = target_store
	_build_ui_if_needed()
	refresh_ui()
	visible = true
	var sm := AudioSystem.get_instance(self)
	if sm: sm.play_ui("click")

func _build_ui_if_needed() -> void:
	if _built: return
	_built = true
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 34; root.offset_top = 48; root.offset_right = -38; root.offset_bottom = -34
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = "🔧 NÂNG CẤP PHÁO"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.25, 0.9, 1.0))
	header.add_child(title)

	coins_lbl = Label.new()
	coins_lbl.add_theme_font_size_override("font_size", 24)
	coins_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	header.add_child(coins_lbl)

	stats_lbl = Label.new()
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_lbl.add_theme_font_size_override("font_size", 15)
	stats_lbl.add_theme_color_override("font_color", Color(0.8, 0.92, 1.0))
	root.add_child(stats_lbl)

	rows_box = VBoxContainer.new()
	rows_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows_box.add_theme_constant_override("separation", 8)
	root.add_child(rows_box)

	for i in range(ITEMS.size()):
		if i == 3:
			var sep := Label.new()
			sep.text = "━━━ ✨ PHÉP BỔ TRỢ ĐẦU TRẬN ━━━"
			sep.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sep.add_theme_font_size_override("font_size", 14)
			sep.add_theme_color_override("font_color", Color(1.0, 0.78, 0.2))
			rows_box.add_child(sep)
		_add_item_row(ITEMS[i])

	var close_btn := _make_styled_btn("✔ XONG", "res://assets/ui_btn_green.svg", Vector2(240, 56), 22)
	close_btn.add_theme_color_override("font_color", Color(0.08, 0.06, 0.16))
	close_btn.add_theme_color_override("font_hover_color", Color(0.08, 0.06, 0.16))
	close_btn.add_theme_color_override("font_pressed_color", Color(0.08, 0.06, 0.16))
	close_btn.pressed.connect(_on_close_pressed)
	root.add_child(close_btn)

func _add_item_row(item: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	rows_box.add_child(row)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_col)

	var name_lbl := Label.new()
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	text_col.add_child(name_lbl)
	item_labels[item["id"]] = name_lbl

	var desc_lbl := Label.new()
	desc_lbl.text = item["desc"]
	desc_lbl.add_theme_font_size_override("font_size", 12)
	desc_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.92))
	text_col.add_child(desc_lbl)

	var btn := _make_styled_btn("10 🪙", "res://assets/ui_btn_blue.svg", Vector2(138, 48), 16)
	btn.pressed.connect(func(): _on_buy_pressed(item["id"]))
	row.add_child(btn)
	item_buttons[item["id"]] = btn

func _make_styled_btn(text_str: String, tex_path: String, min_sz: Vector2, font_sz: int) -> Button:
	var b := Button.new()
	b.text = text_str
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color.WHITE)
	var sb := StyleBoxTexture.new()
	sb.texture = load(tex_path)
	sb.texture_margin_left = 26; sb.texture_margin_right = 26; sb.texture_margin_top = 8; sb.texture_margin_bottom = 12
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	return b

func refresh_ui() -> void:
	if store == null or coins_lbl == null: return
	coins_lbl.text = "🪙 %d" % store.coins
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

func _on_buy_pressed(item_id: String) -> void:
	if store and store.buy_item(item_id):
		var sm := AudioSystem.get_instance(self)
		if sm: sm.play_sfx("powerup", 360.0)
		refresh_ui()
		store_updated.emit()

func _on_close_pressed() -> void:
	var sm := AudioSystem.get_instance(self)
	if sm: sm.play_ui("click")
	visible = false
	closed.emit()
