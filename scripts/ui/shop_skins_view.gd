extends RefCounted
class_name ShopSkinsView

const INK := Color(0.086, 0.067, 0.157, 1.0)

var skin_buttons: Dictionary = {}
var topup_status_lbl: Label = null

func build_skins_tab(parent: VBoxContainer, on_skin_action: Callable) -> void:
	var note := Label.new()
	note.text = "✨ Chọn skin pháo — Skin VIP 💎 mở bằng kim cương nạp"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 17)
	note.add_theme_color_override("font_color", Color(0.78, 0.92, 1.0))
	parent.add_child(note)

	for s in SkinCatalog.SKINS:
		var sid: String = s["id"]
		var is_vip: bool = bool(s["vip"])
		var card := PanelContainer.new()
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.18, 0.11, 0.34, 0.92) if is_vip else Color(0.13, 0.11, 0.27, 0.90)
		csb.border_color = Color(0.24, 0.92, 1.0, 0.75) if is_vip else Color(0.32, 0.28, 0.54, 0.75)
		csb.set_border_width_all(3)
		csb.set_corner_radius_all(16)
		csb.content_margin_left = 12; csb.content_margin_right = 12
		csb.content_margin_top = 10; csb.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", csb)
		parent.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var thumb := TextureRect.new()
		thumb.texture = load("res://assets/brainrot_cannon_fx_1.png")
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.custom_minimum_size = Vector2(72, 72)
		thumb.material = SkinCatalog.make_skin_material(sid)
		row.add_child(thumb)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 3)
		row.add_child(col)

		var name_lbl := Label.new()
		name_lbl.text = (("💎 " if is_vip else "🎨 ") + str(s["name"]))
		name_lbl.add_theme_font_size_override("font_size", 21)
		name_lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0) if is_vip else Color.WHITE)
		col.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(s["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 15)
		desc_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95))
		col.add_child(desc_lbl)

		var btn := Button.new()
		btn.name = "SkinBtn_" + sid
		btn.custom_minimum_size = Vector2(162, 62)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 19)
		btn.pressed.connect(func(): on_skin_action.call(sid))
		row.add_child(btn)
		skin_buttons[sid] = btn

func refresh_skins(store: UpgradeStore) -> void:
	if store == null:
		return
	for s in SkinCatalog.SKINS:
		var sid: String = s["id"]
		var btn := skin_buttons.get(sid, null) as Button
		if btn == null:
			continue
		var owned := store.is_skin_owned(sid)
		var equipped := store.equipped_skin == sid
		var curr: String = str(s["currency"])
		var price: int = int(s["price"])
		if equipped:
			btn.text = "✓ ĐANG DÙNG"
			btn.disabled = true
			_style_btn(btn, "res://assets/ui_btn_green.svg", Color.WHITE)
		elif owned:
			btn.text = "TRANG BỊ"
			btn.disabled = false
			_style_btn(btn, "res://assets/ui_btn_blue.svg", Color.WHITE)
		elif curr == "diamonds":
			btn.text = "%d 💎" % price
			btn.disabled = false
			_style_btn(btn, "res://assets/ui_btn_pink.svg", Color.WHITE)
		else:
			btn.text = "%d 🪙" % price
			btn.disabled = store.coins < price
			_style_btn(btn, "res://assets/ui_btn_orange.svg", Color.WHITE)

func build_topup_tab(parent: VBoxContainer, on_topup: Callable) -> void:
	var hero := PanelContainer.new()
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.14, 0.24, 0.44, 0.95)
	hsb.border_color = Color(0.28, 0.94, 1.0)
	hsb.set_border_width_all(2)
	hsb.set_corner_radius_all(12)
	hsb.content_margin_left = 14; hsb.content_margin_right = 14
	hsb.content_margin_top = 12; hsb.content_margin_bottom = 12
	hero.add_theme_stylebox_override("panel", hsb)
	parent.add_child(hero)

	var h_lbl := Label.new()
	h_lbl.text = "💳 NẠP TIỀN QUY ĐỔI KIM CƯƠNG 💎\nDùng Kim cương để mở khóa Skin Pháo VIP độc quyền!"
	h_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h_lbl.add_theme_font_size_override("font_size", 18)
	h_lbl.add_theme_color_override("font_color", Color(0.88, 0.97, 1.0))
	hero.add_child(h_lbl)

	for p in SkinCatalog.TOPUP_PACKS:
		var pid: String = p["id"]
		var badge: String = str(p["badge"])
		var card := PanelContainer.new()
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.16, 0.12, 0.32, 0.95)
		csb.border_color = Color(1.0, 0.84, 0.22) if badge != "" else Color(0.35, 0.30, 0.58)
		csb.set_border_width_all(3)
		csb.set_corner_radius_all(16)
		csb.content_margin_left = 14; csb.content_margin_right = 14
		csb.content_margin_top = 12; csb.content_margin_bottom = 12
		card.add_theme_stylebox_override("panel", csb)
		parent.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 4)
		row.add_child(col)

		var title := Label.new()
		title.text = "💎 +%d Kim cương%s" % [int(p["diamonds"]), ("  " + badge) if badge != "" else ""]
		title.add_theme_font_size_override("font_size", 23)
		title.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0))
		col.add_child(title)

		var sub := Label.new()
		sub.text = "%s  •  Quy đổi từ %s" % [str(p["name"]), str(p["price_label"])]
		sub.add_theme_font_size_override("font_size", 16)
		sub.add_theme_color_override("font_color", Color(0.78, 0.84, 0.96))
		col.add_child(sub)

		var buy_btn := Button.new()
		buy_btn.name = "TopupBtn_" + pid
		buy_btn.text = str(p["price_label"])
		buy_btn.custom_minimum_size = Vector2(166, 64)
		buy_btn.focus_mode = Control.FOCUS_NONE
		buy_btn.add_theme_font_size_override("font_size", 21)
		_style_btn(buy_btn, "res://assets/ui_btn_green.svg", Color.WHITE)
		buy_btn.pressed.connect(func(): on_topup.call(pid))
		row.add_child(buy_btn)

	topup_status_lbl = Label.new()
	topup_status_lbl.text = "Chế độ nạp thử nghiệm (Sandbox) — bấm gói để nhận ngay 💎"
	topup_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	topup_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	topup_status_lbl.add_theme_font_size_override("font_size", 16)
	topup_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	parent.add_child(topup_status_lbl)

func set_topup_status(msg: String, col: Color = Color(0.42, 1.0, 0.56)) -> void:
	if topup_status_lbl:
		topup_status_lbl.text = msg
		topup_status_lbl.add_theme_color_override("font_color", col)

func _style_btn(b: Button, tex_path: String, font_col: Color) -> void:
	b.add_theme_color_override("font_color", font_col)
	b.add_theme_color_override("font_hover_color", font_col)
	b.add_theme_color_override("font_pressed_color", font_col)
	b.add_theme_color_override("font_outline_color", Color(0.06, 0.18, 0.42, 0.88))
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
