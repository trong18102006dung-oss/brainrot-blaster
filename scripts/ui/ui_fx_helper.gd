extends RefCounted
class_name UiFxHelper

static func show_modal(host: Node, backdrop: Control, panel: Control) -> void:
	if backdrop:
		backdrop.visible = true
	if panel == null:
		return
	panel.visible = true
	if host.is_inside_tree():
		panel.pivot_offset = panel.size * 0.5
		panel.scale = Vector2(0.86, 0.86)
		var tw := host.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func hide_modal(backdrop: Control, panel: Control, all_modals: Array) -> void:
	if panel:
		panel.visible = false
	if backdrop == null:
		return
	var any_open := false
	for p in all_modals:
		if p and p.visible:
			any_open = true
			break
	backdrop.visible = any_open

static func show_toast(host: Node, banner: Control, lbl: Label, msg: String, prev_tween: Tween) -> Tween:
	if banner == null or lbl == null:
		return prev_tween
	lbl.text = msg
	banner.visible = true
	banner.modulate.a = 1.0
	if not host.is_inside_tree():
		return prev_tween
	if prev_tween and prev_tween.is_valid():
		prev_tween.kill()
	var tw := host.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_interval(1.6)
	tw.tween_property(banner, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func(): banner.visible = false)
	return tw

static func spawn_floating_text(host: Node, ui_root: Node, world_pos: Vector2, txt: String, col: Color) -> void:
	if not host.is_inside_tree() or ui_root == null:
		return
	var lbl := Label.new()
	lbl.text = txt
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.16))
	lbl.add_theme_constant_override("outline_size", 6)
	lbl.position = world_pos + Vector2(-36.0, -135.0)
	ui_root.add_child(lbl)
	var tw := host.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 64.0, 0.65).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.65)
	tw.chain().tween_callback(lbl.queue_free)

static func safe_clean_node(node: Node, group: String = "") -> void:
	if not is_instance_valid(node):
		return
	if group != "":
		node.remove_from_group(group)
	if node is Area2D:
		node.set_deferred("monitoring", false)
		node.set_deferred("monitorable", false)
	node.set_physics_process(false)
	node.set_process(false)
	node.queue_free()

static func clear_group_nodes(host: Node, groups: Array[String]) -> void:
	if host.is_inside_tree():
		for g in groups:
			for node in host.get_tree().get_nodes_in_group(g):
				safe_clean_node(node, g)
	for child in host.get_children():
		for g in groups:
			if child.is_in_group(g) or (g == "Enemies" and child is BrainrotRock) or (g == "Bullets" and child is Bullet):
				safe_clean_node(child, g)
				break

static func connect_once(sig: Signal, cb: Callable) -> void:
	if not sig.is_connected(cb):
		sig.connect(cb)

static func hide_all(nodes: Array) -> void:
	for n in nodes:
		if n:
			n.visible = false

static func apply_viewport_layout(screen: Vector2, bg: Control, ground: Control, line: Control, player: Node2D) -> void:
	if bg:
		bg.position = Vector2.ZERO
		bg.size = screen
	if ground:
		ground.position = Vector2(0, screen.y - 100.0)
		ground.size = Vector2(screen.x, 100.0)
	if line:
		line.position = Vector2(0, screen.y - 104.0)
		line.size = Vector2(screen.x, 4.0)
	if player:
		player.global_position.y = screen.y - 150.0

static func wire_main_ui(main: Node) -> void:
	var ui := main.get_node_or_null("CanvasLayer/UI")
	if ui == null:
		return
	var bindings := [
		["GameOverPanel/VBoxContainer/RestartButton", main._on_restart_pressed],
		["GameOverPanel/VBoxContainer/ReviveButton", main._on_revive_pressed],
		["GameOverPanel/VBoxContainer/HomeButton", main._on_home_pressed],
		["VictoryPanel/VBoxContainer/NextButton", main._on_next_level_pressed],
		["VictoryPanel/VBoxContainer/MapButton", main._on_map_pressed],
		["VictoryPanel/VBoxContainer/HomeButton", main._on_home_pressed],
		["HomePanel/VBoxContainer/PlayButton", main._on_play_pressed],
		["HomePanel/VBoxContainer/MapButton", main._on_map_pressed],
		["HomePanel/VBoxContainer/ArcadeButton", main._on_arcade_pressed],
		["HomePanel/VBoxContainer/UpgradeButton", main._on_upgrade_pressed],
		["HomePanel/ShareButton", main._on_share_pressed],
		["HomePanel/BadgeAds", func(): main._show_toast("✨ Phiên bản sạch — Không quảng cáo!")],
		["HomePanel/BadgeRate", func(): main._show_toast("⭐ Cảm ơn bạn đã ủng hộ Brainrot Blaster!")],
		["HomePanel/SoundButton", main._toggle_sound],
		["TopBar/HudSoundButton", main._toggle_sound],
		["HomePanel/AudioSettingsButton", main._on_audio_settings_pressed],
		["TopBar/HudSettingsButton", main._on_audio_settings_pressed],
		["TopBar/HudPauseButton", main._on_pause_pressed],
	]
	for pair in bindings:
		var btn := ui.get_node_or_null(pair[0]) as BaseButton
		if btn:
			connect_once(btn.pressed, pair[1])
	if main.audio_settings_panel and main.audio_settings_panel.has_signal("closed"):
		connect_once(main.audio_settings_panel.closed, main._on_audio_settings_closed)
	if main.upgrade_shop_panel and main.upgrade_shop_panel.has_signal("store_updated"):
		connect_once(main.upgrade_shop_panel.store_updated, main._on_store_updated)
		connect_once(main.upgrade_shop_panel.closed, main._on_upgrade_closed)
	if main.pause_panel and main.pause_panel.has_signal("resumed"):
		connect_once(main.pause_panel.resumed, main._on_pause_resume)
		connect_once(main.pause_panel.restarted, main._on_restart_pressed)
		connect_once(main.pause_panel.audio_requested, main._on_pause_audio_requested)
		connect_once(main.pause_panel.home_requested, main._on_home_pressed)
	if main.level_map_panel:
		connect_once(main.level_map_panel.closed, main.show_home_screen)
		connect_once(main.level_map_panel.shop_requested, main._on_upgrade_pressed)
		connect_once(main.level_map_panel.level_play_requested, main.select_and_start_level)
		connect_once(main.level_map_panel.locked_level_tapped, func(lid): main._show_toast("🔒 Hoàn thành Màn %d để mở khóa Màn %d!" % [lid - 1, lid]))
