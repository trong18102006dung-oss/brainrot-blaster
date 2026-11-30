extends Panel
class_name AudioSettingsPopup

signal closed

var master_slider: HSlider
var bgm_slider: HSlider
var sfx_slider: HSlider
var beat_sens_slider: HSlider
var mute_check: CheckButton
var beat_sync_check: CheckButton
var mic_check: CheckButton
var close_btn: Button
var _built: bool = false

func _ready() -> void:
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
	root.offset_left = 30
	root.offset_top = 26
	root.offset_right = -30
	root.offset_bottom = -26
	root.add_theme_constant_override("separation", 12)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(root)

	var title := Label.new()
	title.text = "🎵 CÀI ĐẶT ÂM THANH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.25, 0.9, 1.0))
	root.add_child(title)

	master_slider = _add_slider_row(root, "Âm lượng tổng (Master)", 0.0, 1.0, 0.05, func(v): _on_vol("Master", v))
	bgm_slider = _add_slider_row(root, "Nhạc nền (BGM)", 0.0, 1.0, 0.05, func(v): _on_vol("BGM", v))
	sfx_slider = _add_slider_row(root, "Hiệu ứng (SFX / UI)", 0.0, 1.0, 0.05, func(v): _on_vol("SFX", v))
	beat_sens_slider = _add_slider_row(root, "Độ nhạy bắt Beat (Mức 3)", 1.1, 2.2, 0.05, _on_sens_changed)

	mute_check = _add_toggle_row(root, "Tắt toàn bộ âm thanh (Mute)", _on_mute_toggled)
	beat_sync_check = _add_toggle_row(root, "Beat Boost + Laser Phổ Âm (Mức 3)", _on_beat_sync_toggled)
	mic_check = _add_toggle_row(root, "Mic Sonic Shockwave (Hét đẩy quái)", _on_mic_toggled)

	close_btn = Button.new()
	close_btn.text = "✔ LƯU & ĐÓNG"
	close_btn.custom_minimum_size = Vector2(260, 62)
	close_btn.add_theme_font_size_override("font_size", 22)
	close_btn.add_theme_color_override("font_color", Color(1, 1, 1))
	var sb_n := StyleBoxTexture.new()
	sb_n.texture = load("res://assets/ui_btn_green.svg")
	sb_n.texture_margin_left = 36
	sb_n.texture_margin_right = 36
	sb_n.texture_margin_top = 10
	sb_n.texture_margin_bottom = 14
	close_btn.add_theme_stylebox_override("normal", sb_n)
	close_btn.add_theme_stylebox_override("hover", sb_n)
	close_btn.pressed.connect(_on_close_pressed)
	root.add_child(close_btn)

func _add_slider_row(parent: Control, label_text: String, min_v: float, max_v: float, step_v: float, cb: Callable) -> HSlider:
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	parent.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.custom_minimum_size = Vector2(0, 26)
	sl.value_changed.connect(cb)
	parent.add_child(sl)
	return sl

func _add_toggle_row(parent: Control, label_text: String, cb: Callable) -> CheckButton:
	var btn := CheckButton.new()
	btn.text = label_text
	btn.add_theme_font_size_override("font_size", 16)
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
	if beat_sens_slider: beat_sens_slider.set_value_no_signal(sm.beat_sensitivity)
	if mute_check: mute_check.set_pressed_no_signal(sm.is_muted)
	if beat_sync_check: beat_sync_check.set_pressed_no_signal(sm.beat_sync_enabled)
	if mic_check: mic_check.set_pressed_no_signal(sm.mic_enabled)

func _on_vol(bus: String, val: float) -> void:
	var sm := AudioSystem.get_instance(self)
	if sm: sm.set_bus_volume(bus, val)

func _on_sens_changed(val: float) -> void:
	var sm := AudioSystem.get_instance(self)
	if sm: sm.set_beat_sensitivity(val)

func _on_mute_toggled(on: bool) -> void:
	var sm := AudioSystem.get_instance(self)
	if sm: sm.set_muted(on)

func _on_beat_sync_toggled(on: bool) -> void:
	var sm := AudioSystem.get_instance(self)
	if sm: sm.set_beat_sync_enabled(on)

func _on_mic_toggled(on: bool) -> void:
	var sm := AudioSystem.get_instance(self)
	if sm: sm.set_mic_enabled(on)

func _on_close_pressed() -> void:
	var sm := AudioSystem.get_instance(self)
	if sm:
		sm.play_ui("click")
		sm.save_settings()
	visible = false
	closed.emit()
