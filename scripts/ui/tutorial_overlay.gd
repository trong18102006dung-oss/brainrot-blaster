extends Control
class_name TutorialOverlay

const INK := Color(0.086, 0.067, 0.157, 1.0)
const MOVE_THRESHOLD: float = 55.0

const STEPS: Array[Dictionary] = [
	{
		"title": "👆 KÉO TRÁI / PHẢI ĐỂ DI CHUYỂN",
		"sub": "Pháo tự động bắn — kéo thử sang hai bên để né và ngắm!",
	},
	{
		"title": "🎯 BẮN HẠ QUÁI PHÍA TRÊN",
		"sub": "Đứng thẳng bên dưới quái để đạn plasma trúng liên tục!",
	},
	{
		"title": "💥 QUÁI LỚN SẼ TÁCH NHỎ & RƠI XU",
		"sub": "Né quái đang nảy xuống và chạy lại gần để hút Xu 🪙!",
	},
	{
		"title": "🏆 HẠ NỐT QUÁI ĐỂ QUA MÀN 1!",
		"sub": "Nhặt ngọc Khiên 🛡️ • Laser 🔦 • Đa tia 🚀 khi rơi (hiệu lực 4s)!",
	},
]

var active: bool = false
var current_step: int = 0
var _start_x: float = 360.0
var _hand_t: float = 0.0
var _built: bool = false

var step_lbl: Label
var title_lbl: Label
var sub_lbl: Label
var hand_panel: PanelContainer

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_if_needed()
	visible = false

func start_tutorial(player_x: float) -> void:
	_build_if_needed()
	active = true
	current_step = 0
	_start_x = player_x
	_hand_t = 0.0
	visible = true
	_refresh_ui()

func stop_tutorial() -> void:
	active = false
	visible = false

func track_player(player_x: float) -> void:
	if not active or not visible:
		return
	if current_step == 0 and absf(player_x - _start_x) >= MOVE_THRESHOLD:
		_advance_to(1)

func on_wave_started(wave_num: int) -> void:
	if not active or not visible:
		return
	if wave_num >= 2 and current_step < 2:
		_advance_to(2)

func on_coin_collected() -> void:
	if not active or not visible:
		return
	if current_step >= 1 and current_step < 3:
		_advance_to(current_step + 1)

func _advance_to(next_step: int) -> void:
	current_step = clampi(next_step, 0, STEPS.size() - 1)
	_refresh_ui()
	var sm := AudioSystem.get_instance(self)
	if sm:
		sm.play_ui("click")

func _process(delta: float) -> void:
	if not active or not visible or hand_panel == null or not hand_panel.visible:
		return
	_hand_t += delta * 3.4
	var w := size.x if size.x >= 320.0 else 720.0
	hand_panel.position.x = (w - hand_panel.size.x) * 0.5 + sin(_hand_t) * 115.0

func _refresh_ui() -> void:
	var info := STEPS[current_step]
	var dots := ""
	for i in range(STEPS.size()):
		dots += "● " if i <= current_step else "○ "
	if step_lbl:
		step_lbl.text = "📘 HƯỚNG DẪN %d/%d   %s" % [current_step + 1, STEPS.size(), dots.strip_edges()]
	if title_lbl:
		title_lbl.text = info["title"]
	if sub_lbl:
		sub_lbl.text = info["sub"]
	if hand_panel:
		hand_panel.visible = (current_step == 0)

func _build_if_needed() -> void:
	if _built:
		return
	_built = true
	var card := PanelContainer.new()
	card.name = "TutorialCard"
	card.anchor_left = 0.5; card.anchor_right = 0.5
	card.offset_left = -310.0; card.offset_right = 310.0
	card.offset_top = 152.0; card.offset_bottom = 252.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.07, 0.22, 0.90)
	sb.border_color = Color(1.0, 0.88, 0.18)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	sb.shadow_color = INK
	sb.shadow_offset = Vector2(4, 5)
	sb.content_margin_left = 18; sb.content_margin_right = 14
	sb.content_margin_top = 10; sb.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", sb)
	add_child(card)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 4)
	card.add_child(vbox)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top)

	step_lbl = Label.new()
	step_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	step_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	step_lbl.add_theme_font_size_override("font_size", 13)
	step_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.24))
	top.add_child(step_lbl)

	var skip := Button.new()
	skip.name = "SkipTutorialButton"
	skip.text = "Bỏ qua ✕"
	skip.focus_mode = Control.FOCUS_NONE
	skip.mouse_filter = Control.MOUSE_FILTER_STOP
	skip.add_theme_font_size_override("font_size", 12)
	skip.add_theme_color_override("font_color", Color(0.84, 0.86, 0.96))
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.24, 0.20, 0.42, 0.9)
	ssb.set_corner_radius_all(8)
	ssb.content_margin_left = 8; ssb.content_margin_right = 8
	ssb.content_margin_top = 2; ssb.content_margin_bottom = 2
	skip.add_theme_stylebox_override("normal", ssb)
	skip.add_theme_stylebox_override("hover", ssb)
	skip.add_theme_stylebox_override("pressed", ssb)
	skip.pressed.connect(stop_tutorial)
	top.add_child(skip)

	title_lbl = Label.new()
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_lbl.add_theme_color_override("font_outline_color", INK)
	title_lbl.add_theme_constant_override("outline_size", 5)
	vbox.add_child(title_lbl)

	sub_lbl = Label.new()
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.add_theme_color_override("font_color", Color(0.84, 0.93, 1.0))
	vbox.add_child(sub_lbl)

	hand_panel = PanelContainer.new()
	hand_panel.name = "DragHandHint"
	hand_panel.anchor_top = 1.0; hand_panel.anchor_bottom = 1.0
	hand_panel.offset_left = 240.0; hand_panel.offset_right = 480.0
	hand_panel.offset_top = -310.0; hand_panel.offset_bottom = -256.0
	hand_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.09, 0.07, 0.20, 0.85)
	hsb.border_color = Color(0.32, 0.96, 1.0)
	hsb.set_border_width_all(3)
	hsb.set_corner_radius_all(22)
	hsb.content_margin_left = 18; hsb.content_margin_right = 18
	hsb.content_margin_top = 8; hsb.content_margin_bottom = 8
	hand_panel.add_theme_stylebox_override("panel", hsb)
	add_child(hand_panel)

	var hlbl := Label.new()
	hlbl.text = "◄━━  👆 KÉO  ━━►"
	hlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hlbl.add_theme_font_size_override("font_size", 20)
	hlbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.42))
	hand_panel.add_child(hlbl)
