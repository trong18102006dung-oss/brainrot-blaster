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
