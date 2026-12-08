extends HBoxContainer
class_name HudBuffsBar

const BUFF_SPECS := [
	{"key": "shield", "icon": "🛡️", "color": Color(0.24, 0.90, 1.0)},
	{"key": "laser", "icon": "🔦", "color": Color(1.0, 0.26, 0.66)},
	{"key": "multishot", "icon": "🚀", "color": Color(1.0, 0.88, 0.18)},
]

var _pills: Dictionary = {}
var _bars: Dictionary = {}
var _labels: Dictionary = {}
var _built: bool = false

func _ready() -> void:
	_build_if_needed()

func _build_if_needed() -> void:
	if _built:
		return
	_built = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 12)
	for spec in BUFF_SPECS:
		var k: String = spec["key"]
		var col: Color = spec["color"]
		var pill := PanelContainer.new()
		pill.name = k.capitalize() + "Pill"
		pill.visible = false
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.custom_minimum_size = Vector2(138, 42)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.11, 0.08, 0.22, 0.94)
		sb.border_width_left = 3; sb.border_width_top = 3; sb.border_width_right = 3; sb.border_width_bottom = 5
		sb.border_color = Color(0.08, 0.06, 0.16, 1.0)
		sb.corner_radius_top_left = 14; sb.corner_radius_top_right = 14
		sb.corner_radius_bottom_left = 14; sb.corner_radius_bottom_right = 14
		sb.content_margin_left = 10; sb.content_margin_right = 10; sb.content_margin_top = 4; sb.content_margin_bottom = 4
		pill.add_theme_stylebox_override("panel", sb)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 3)
		pill.add_child(vbox)

		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", col)
		lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.16, 1.0))
		lbl.add_theme_constant_override("outline_size", 4)
		lbl.text = "%s 4.0s" % spec["icon"]
		vbox.add_child(lbl)

		var bar := ProgressBar.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.show_percentage = false
		bar.max_value = 4.0
		bar.value = 4.0
		bar.custom_minimum_size = Vector2(114, 7)
		var bg_sb := StyleBoxFlat.new()
		bg_sb.bg_color = Color(0.22, 0.18, 0.36, 0.9)
		bg_sb.corner_radius_top_left = 4; bg_sb.corner_radius_top_right = 4
		bg_sb.corner_radius_bottom_left = 4; bg_sb.corner_radius_bottom_right = 4
		var fg_sb := StyleBoxFlat.new()
		fg_sb.bg_color = col
		fg_sb.corner_radius_top_left = 4; fg_sb.corner_radius_top_right = 4
		fg_sb.corner_radius_bottom_left = 4; fg_sb.corner_radius_bottom_right = 4
		bar.add_theme_stylebox_override("background", bg_sb)
		bar.add_theme_stylebox_override("fill", fg_sb)
		vbox.add_child(bar)

		add_child(pill)
		_pills[k] = pill
		_bars[k] = bar
		_labels[k] = lbl

func sync_from_player(player: PlayerCannon) -> void:
	_build_if_needed()
	if player == null:
		clear_all()
		return
	var max_dur: float = player.POWERUP_DURATION if "POWERUP_DURATION" in player else 4.0
	_update_one("shield", "🛡️", player.shield_time_left if player.has_shield else 0.0, max_dur)
	_update_one("laser", "🔦", player.laser_time_left if player.is_laser_active else 0.0, max_dur)
	_update_one("multishot", "🚀", player.multishot_time_left, max_dur)

func _update_one(key: String, icon: String, time_left: float, max_dur: float) -> void:
	var pill: Control = _pills[key]
	var bar: ProgressBar = _bars[key]
	var lbl: Label = _labels[key]
	var active := time_left > 0.01
	pill.visible = active
	if not active:
		return
	bar.max_value = max_dur
	bar.value = clampf(time_left, 0.0, max_dur)
	lbl.text = "%s %.1fs" % [icon, maxf(0.0, time_left)]
	if time_left <= 1.2:
		var pulse := 0.65 + 0.35 * sin(float(Time.get_ticks_msec()) * 0.025)
		pill.modulate = Color(1.0, pulse, pulse, 1.0)
	else:
		pill.modulate = Color.WHITE

func clear_all() -> void:
	_build_if_needed()
	for pill in _pills.values():
		pill.visible = false

func get_active_buff_count() -> int:
	_build_if_needed()
	var cnt := 0
	for pill in _pills.values():
		if pill.visible:
			cnt += 1
	return cnt

func get_buff_text(key: String) -> String:
	_build_if_needed()
	return (_labels[key] as Label).text if _labels.has(key) else ""
