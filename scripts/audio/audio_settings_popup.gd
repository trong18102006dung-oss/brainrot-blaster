extends Panel
class_name AudioSettingsPopup

signal closed

var master_slider: HSlider
var bgm_slider: HSlider
var sfx_slider: HSlider
var mute_check: CheckButton
var close_btn: Button
var _built: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui_if_needed()
	_sync_from_manager()

func open_popup() -> void:
	_build_ui_if_needed()
	_sync_from_manager()
	visible = true
	var sm := AudioSystem.get_instance(self)
	if sm:
		sm.play_ui("click")
		if sm.env_state == "combat":
			sm.set_environment_state("paused")

func _build_ui_if_needed() -> void:
	if _built:
		return
	_built = true
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 38
	root.offset_top = 42
	root.offset_right = -38
	root.offset_bottom = -36
	root.add_theme_constant_override("separation", 18)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(root)

	var title := Label.new()
	title.text = "🎵 CÀI ĐẶT ÂM THANH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.18))
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.16))
	title.add_theme_constant_override("outline_size", 8)
	root.add_child(title)

	master_slider = _add_slider_row(root, "Âm lượng tổng (Master)", 0.0, 1.0, 0.05, func(v): _on_vol("Master", v))
	bgm_slider = _add_slider_row(root, "Nhạc nền (BGM)", 0.0, 1.0, 0.05, func(v): _on_vol("BGM", v))
	sfx_slider = _add_slider_row(root, "Hiệu ứng (SFX / UI)", 0.0, 1.0, 0.05, func(v): _on_vol("SFX", v))

	mute_check = _add_toggle_row(root, "Tắt toàn bộ âm thanh (Mute)", _on_mute_toggled)

	close_btn = Button.new()
	close_btn.text = "✔ LƯU & ĐÓNG"
	close_btn.custom_minimum_size = Vector2(360, 84)
	close_btn.add_theme_font_size_override("font_size", 28)
	close_btn.add_theme_color_override("font_color", Color.WHITE)
	close_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	close_btn.add_theme_color_override("font_pressed_color", Color(0.95, 1.0, 0.85))
	close_btn.add_theme_color_override("font_outline_color", Color(0.05, 0.36, 0.08, 0.9))
	close_btn.add_theme_constant_override("outline_size", 4)
	var sb_n := StyleBoxTexture.new()
	sb_n.texture = load("res://assets/ui_btn_green.svg")
	sb_n.texture_margin_left = 36
	sb_n.texture_margin_right = 36
	sb_n.texture_margin_top = 10
	sb_n.texture_margin_bottom = 14
	sb_n.content_margin_top = 2.0
	sb_n.content_margin_bottom = 12.0
	var sb_p := StyleBoxTexture.new()
	sb_p.texture = load("res://assets/ui_btn_green_pressed.svg")
	sb_p.texture_margin_left = 36
	sb_p.texture_margin_right = 36
	sb_p.texture_margin_top = 12
	sb_p.texture_margin_bottom = 12
	sb_p.content_margin_top = 4.0
	sb_p.content_margin_bottom = 2.0
	close_btn.add_theme_stylebox_override("normal", sb_n)
	close_btn.add_theme_stylebox_override("hover", sb_n)
	close_btn.add_theme_stylebox_override("pressed", sb_p)
	close_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	close_btn.pressed.connect(_on_close_pressed)
	root.add_child(close_btn)

func _add_slider_row(parent: Control, label_text: String, min_v: float, max_v: float, step_v: float, cb: Callable) -> HSlider:
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	parent.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.custom_minimum_size = Vector2(0, 48)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.14, 0.18, 0.36)
	track.set_corner_radius_all(8)
	track.content_margin_top = 8; track.content_margin_bottom = 8
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.24, 0.86, 1.0)
	fill.set_corner_radius_all(8)
	fill.content_margin_top = 8; fill.content_margin_bottom = 8
	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)
	sl.value_changed.connect(cb)
	parent.add_child(sl)
	return sl

func _add_toggle_row(parent: Control, label_text: String, cb: Callable) -> CheckButton:
	var btn := CheckButton.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, 56)
	btn.add_theme_font_size_override("font_size", 24)
	btn.toggled.connect(cb)
	parent.add_child(btn)
	return btn

func _sync_from_manager() -> void:
	var sm := AudioSystem.get_instance(self)
	if sm == null:
		return
	if master_slider: master_slider.set_value_no_signal(sm.master_volume)
	if bgm_slider: bgm_slider.set_value_no_signal(sm.bgm_volume)
	if sfx_slider: sfx_slider.set_value_no_signal(sm.sfx_volume)
	if mute_check: mute_check.set_pressed_no_signal(sm.is_muted)

func _on_vol(bus: String, val: float) -> void:
	var sm := AudioSystem.get_instance(self)
	if sm: sm.set_bus_volume(bus, val)

func _on_mute_toggled(on: bool) -> void:
	var sm := AudioSystem.get_instance(self)
	if sm: sm.set_muted(on)

func _on_close_pressed() -> void:
	var sm := AudioSystem.get_instance(self)
	if sm:
		sm.play_ui("click")
		sm.save_settings()
	visible = false
	closed.emit()
