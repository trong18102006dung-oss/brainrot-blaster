extends Panel
class_name PausePopup

signal resumed
signal restarted
signal audio_requested
signal home_requested

var subtitle_lbl: Label
var _built: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_if_needed()

func open_popup(wave_num: int, total_waves: int, run_coins: int) -> void:
	_build_if_needed()
	if subtitle_lbl:
		subtitle_lbl.text = "Wave %d / %d  •  +%d 🪙 trận này" % [wave_num, total_waves, run_coins]
	visible = true

func _build_if_needed() -> void:
	if _built:
		return
	_built = true
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 34; root.offset_top = 34; root.offset_right = -34; root.offset_bottom = -34
	root.add_theme_constant_override("separation", 14)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(root)

	var title := Label.new()
	title.text = "⏸ TẠM DỪNG"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.18))
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.16))
	title.add_theme_constant_override("outline_size", 7)
	root.add_child(title)

	subtitle_lbl = Label.new()
	subtitle_lbl.text = "Wave 1 / 3  •  +0 🪙"
	subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_lbl.add_theme_font_size_override("font_size", 16)
	subtitle_lbl.add_theme_color_override("font_color", Color(0.86, 0.93, 1.0))
	root.add_child(subtitle_lbl)

	var resume_btn := _make_btn("▶ TIẾP TỤC", "res://assets/ui_btn_green.svg", "res://assets/ui_btn_green_pressed.svg", Color.WHITE, true)
	resume_btn.name = "ResumeButton"
	resume_btn.pressed.connect(func(): resumed.emit())
	root.add_child(resume_btn)

	var restart_btn := _make_btn("🔄 CHƠI LẠI", "res://assets/ui_btn_blue.svg", "res://assets/ui_btn_blue_pressed.svg", Color.WHITE, true)
	restart_btn.name = "RestartButton"
	restart_btn.pressed.connect(func(): restarted.emit())
	root.add_child(restart_btn)

	var audio_btn := _make_btn("🎵 ÂM THANH", "res://assets/ui_btn_orange.svg", "res://assets/ui_btn_orange_pressed.svg", Color.WHITE, true)
	audio_btn.name = "AudioButton"
	audio_btn.pressed.connect(func(): audio_requested.emit())
	root.add_child(audio_btn)

	var home_btn := _make_btn("🏠 VỀ TRANG CHỦ", "res://assets/ui_btn_slate.svg", "res://assets/ui_btn_slate_pressed.svg", Color(0.96, 0.96, 1.0), true)
	home_btn.name = "HomeButton"
	home_btn.pressed.connect(func(): home_requested.emit())
	root.add_child(home_btn)

func _make_btn(lbl: String, norm_path: String, press_path: String, font_col: Color, with_outline: bool) -> Button:
	var b := Button.new()
	b.text = lbl
	b.custom_minimum_size = Vector2(0, 62)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", font_col)
	b.add_theme_color_override("font_hover_color", font_col)
	b.add_theme_color_override("font_pressed_color", font_col)
	if with_outline:
		b.add_theme_color_override("font_outline_color", Color(0.05, 0.18, 0.44, 0.88))
		b.add_theme_constant_override("outline_size", 3)
	var sb_n := _tex_box(norm_path, 10, 14)
	sb_n.content_margin_top = 2.0; sb_n.content_margin_bottom = 12.0
	var sb_p := _tex_box(press_path, 12, 12)
	sb_p.content_margin_top = 4.0; sb_p.content_margin_bottom = 4.0
	b.add_theme_stylebox_override("normal", sb_n)
	b.add_theme_stylebox_override("hover", sb_n)
	b.add_theme_stylebox_override("pressed", sb_p)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

func _tex_box(path: String, m_top: float, m_bot: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.texture_margin_left = 36; sb.texture_margin_right = 36; sb.texture_margin_top = m_top; sb.texture_margin_bottom = m_bot
	return sb
