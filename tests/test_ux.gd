extends RefCounted

func _mount_main(store) -> Node:
	var scn = load("res://scenes/main.tscn")
	if scn == null:
		return null
	var m = scn.instantiate()
	m.upgrade_store = store
	if m.get_node_or_null("PlayerCannon"):
		m.get_node("PlayerCannon")._ready()
	for p_path in ["CanvasLayer/UI/UpgradeShopPanel", "CanvasLayer/UI/AudioSettingsPanel", "CanvasLayer/UI/PausePanel"]:
		var n = m.get_node_or_null(p_path)
		if n and n.has_method("_ready"):
			n._ready()
	m._ready()
	return m

func _cleanup(m: Node, save_file: String = "") -> void:
	if m:
		m.free()
	if save_file != "" and FileAccess.file_exists(save_file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_file))

func test_hud_buff_timers_4s_countdown() -> String:
	var save_file = "user://test_ux_buffs.cfg"
	_cleanup(null, save_file)
	var store = load("res://scripts/upgrade_store.gd").new()
	store.save_path = save_file
	var m = _mount_main(store)
	var buffs = m.get_node_or_null("CanvasLayer/UI/HudBuffsBar")
	if buffs == null or not buffs.has_method("get_active_buff_count"):
		_cleanup(m, save_file)
		return "main.tscn must include CanvasLayer/UI/HudBuffsBar with 4s countdown script"
	m._on_play_pressed()
	m.player.collect_upgrade("LASER")
	m.player.collect_upgrade("SHIELD")
	m.player.collect_upgrade("MULTI_SHOT")
	m._process(0.05)
	if buffs.get_active_buff_count() != 3:
		var c: int = buffs.get_active_buff_count()
		_cleanup(m, save_file)
		return "Expected 3 active 4s buff pills on HUD, got %d" % c
	var txt: String = buffs.get_buff_text("laser")
	if not txt.contains("4.0s") and not txt.contains("3.9s"):
		_cleanup(m, save_file)
		return "Laser HUD pill must show ~4.0s remaining, got '%s'" % txt
	m.player._physics_process(4.1)
	m._process(0.05)
	if buffs.get_active_buff_count() != 0:
		var c2: int = buffs.get_active_buff_count()
		_cleanup(m, save_file)
		return "Expired 4s buffs must hide from HUD, still showing %d" % c2
	_cleanup(m, save_file)
	return ""

func test_real_pause_and_settings_pause_in_combat() -> String:
	var save_file = "user://test_ux_pause.cfg"
	_cleanup(null, save_file)
	var store = load("res://scripts/upgrade_store.gd").new()
	store.save_path = save_file
	var m = _mount_main(store)
	if m.get_node_or_null("CanvasLayer/UI/TopBar/HudPauseButton") == null:
		_cleanup(m, save_file)
		return "TopBar must include HudPauseButton"
	var pause_panel = m.get_node_or_null("CanvasLayer/UI/PausePanel")
	var backdrop = m.get_node_or_null("CanvasLayer/UI/ModalBackdrop")
	if pause_panel == null or backdrop == null:
		_cleanup(m, save_file)
		return "UI must include PausePanel and ModalBackdrop"
	if not ("is_game_paused" in m) or not m.has_method("_on_pause_pressed"):
		_cleanup(m, save_file)
		return "Main must track is_game_paused and implement _on_pause_pressed()"
	m._on_play_pressed()
	m._on_pause_pressed()
	if not m.is_game_paused or not pause_panel.visible or not backdrop.visible:
		_cleanup(m, save_file)
		return "Pressing Pause during combat must pause game and reveal PausePanel + ModalBackdrop"
	m._on_pause_resume()
	if m.is_game_paused or pause_panel.visible or backdrop.visible:
		_cleanup(m, save_file)
		return "Resuming must unpause game and hide PausePanel + ModalBackdrop"
	m._on_audio_settings_pressed()
	if not m.is_game_paused or not backdrop.visible:
		_cleanup(m, save_file)
		return "Opening AudioSettingsPanel mid-combat must pause game and show ModalBackdrop"
	m._on_audio_settings_closed()
	if m.is_game_paused or backdrop.visible:
		_cleanup(m, save_file)
		return "Closing AudioSettingsPanel must unpause game and hide ModalBackdrop"
	_cleanup(m, save_file)
	return ""

func test_backdrop_gameover_clean_and_real_best_score() -> String:
	var save_file = "user://test_ux_summary.cfg"
	_cleanup(null, save_file)
	var store = load("res://scripts/upgrade_store.gd").new()
	store.save_path = save_file
	if not ("best_score" in store) or not store.has_method("record_run_result"):
		return "UpgradeStore must persist real best_score & implement record_run_result()"
	var m = _mount_main(store)
	var backdrop = m.get_node_or_null("CanvasLayer/UI/ModalBackdrop") as Control
	if backdrop == null or backdrop.mouse_filter != Control.MOUSE_FILTER_STOP:
		_cleanup(m, save_file)
		return "ModalBackdrop must block background input with MOUSE_FILTER_STOP"
	var crown_lbl = m.get_node_or_null("CanvasLayer/UI/HomePanel/CrownBadge/Label") as Label
	if crown_lbl == null or crown_lbl.text == "BEST: 9999":
		_cleanup(m, save_file)
		return "CrownBadge must display real best_score instead of hardcoded 'BEST: 9999'"
	m._on_play_pressed()
	m.add_coins(3)
	m.player.collect_upgrade("LASER")
	m._on_player_died()
	var sum_lbl = m.get_node_or_null("CanvasLayer/UI/GameOverPanel/VBoxContainer/SummaryLabel") as Label
	if sum_lbl == null or not sum_lbl.text.contains("3"):
		_cleanup(m, save_file)
		return "GameOverPanel must display SummaryLabel with earned run coins"
	if m.player.is_laser_active or not backdrop.visible:
		_cleanup(m, save_file)
		return "GameOver must stop active laser and show ModalBackdrop"
	store.record_run_result(42, 3)
	var store2 = load("res://scripts/upgrade_store.gd").new()
	store2.save_path = save_file
	store2.load_data()
	if store2.best_score != 42 or store2.best_wave != 3:
		_cleanup(m, save_file)
		return "UpgradeStore must save & reload best_score=42 and best_wave=3"
	_cleanup(m, save_file)
	return ""

func test_brainrot_meme_pop_theme_and_3d_cannon() -> String:
	var m = load("res://scenes/main.tscn").instantiate()
	var bg = m.get_node_or_null("Background/BackgroundImage") as TextureRect
	var title = m.get_node_or_null("CanvasLayer/UI/HomePanel/TitleBox/TitleImage") as TextureRect
	if bg == null or bg.texture == null or not bg.texture.resource_path.ends_with("brainrot_bg.png"):
		m.free()
		return "BackgroundImage must use Surreal Brainrot theme 'brainrot_bg.png'"
	if title == null or title.texture == null or not title.texture.resource_path.ends_with("brainrot_title.png"):
		m.free()
		return "TitleImage must use approved Surreal Meme Pop title logo 'brainrot_title.png'"
	if not FileAccess.file_exists(ProjectSettings.globalize_path("res://assets/app_icon.png")):
		m.free()
		return "Missing approved game app icon 'res://assets/app_icon.png'"
	var ads = m.get_node_or_null("CanvasLayer/UI/HomePanel/BadgeAds") as Control
	var rate = m.get_node_or_null("CanvasLayer/UI/HomePanel/BadgeRate") as Control
	if ads == null or rate == null or ads.anchor_top < 0.99 or rate.anchor_top < 0.99:
		m.free()
		return "BadgeAds and BadgeRate must anchor to bottom (anchor_top=1.0) so tall 20:9 phones never crowd center buttons"
	m.free()
	var p = load("res://scenes/player_cannon.tscn").instantiate()
	var body = p.get_node("BodySprite") as AnimatedSprite2D
	var lw = p.get_node("LeftWheel") as Sprite2D
	var rw = p.get_node("RightWheel") as Sprite2D
	var idle_tex = body.sprite_frames.get_frame_texture("idle", 0)
	if idle_tex == null or not idle_tex.resource_path.ends_with("brainrot_cannon_fx_1.png"):
		p.free()
		return "PlayerCannon BodySprite idle frame must use synced 3D 'brainrot_cannon_fx_1.png'"
	if lw.texture == null or not lw.texture.resource_path.ends_with("brainrot_wheel_left.png") or rw.texture == null or not rw.texture.resource_path.ends_with("brainrot_wheel_right.png"):
		p.free()
		return "PlayerCannon wheels must use synced 3D 'brainrot_wheel_left/right.png'"
	p.free()
	return ""

func test_mobile_popups_enlarged_readable_dimensions() -> String:
	var save_file = "user://test_ux_popup_scale.cfg"
	_cleanup(null, save_file)
	var store = load("res://scripts/upgrade_store.gd").new()
	store.save_path = save_file
	var m = _mount_main(store)
	var checks := [
		["CanvasLayer/UI/UpgradeShopPanel", 660.0, 1020.0],
		["CanvasLayer/UI/PausePanel", 630.0, 700.0],
		["CanvasLayer/UI/AudioSettingsPanel", 630.0, 660.0],
		["CanvasLayer/UI/GameOverPanel", 630.0, 680.0],
		["CanvasLayer/UI/VictoryPanel", 630.0, 700.0],
	]
	for c in checks:
		var p = m.get_node_or_null(c[0]) as Control
		if p == null:
			_cleanup(m, save_file)
			return "Missing popup node: " + str(c[0])
		var w: float = p.offset_right - p.offset_left
		var h: float = p.offset_bottom - p.offset_top
		if w < float(c[1]) or h < float(c[2]):
			_cleanup(m, save_file)
			return "%s too small for mobile (%.0fx%.0f < %.0fx%.0f)" % [c[0], w, h, c[1], c[2]]
	var shop = m.get_node("CanvasLayer/UI/UpgradeShopPanel")
	shop.open_shop(store)
	var tab_btn := shop.tab_buttons.get("upgrades", null) as Button
	var item_btn := shop.item_buttons.get("fire_rate", null) as Button
	if tab_btn == null or tab_btn.custom_minimum_size.y < 56.0:
		_cleanup(m, save_file)
		return "Shop tab buttons must be >= 56px tall for comfortable phone touch"
	if item_btn == null or item_btn.custom_minimum_size.y < 58.0 or item_btn.get_theme_font_size("font_size") < 19:
		_cleanup(m, save_file)
		return "Shop buy buttons must be >= 58px tall with >= 19px font"
	var pause_p = m.get_node("CanvasLayer/UI/PausePanel")
	var resume_btn := pause_p.find_child("ResumeButton", true, false) as Button
	if resume_btn == null or resume_btn.custom_minimum_size.y < 84.0 or resume_btn.get_theme_font_size("font_size") < 26:
		_cleanup(m, save_file)
		return "PausePanel buttons must be >= 84px tall with >= 26px font"
	var audio_p = m.get_node("CanvasLayer/UI/AudioSettingsPanel")
	if audio_p.master_slider == null or audio_p.master_slider.custom_minimum_size.y < 42.0:
		_cleanup(m, save_file)
		return "AudioSettingsPanel sliders must be >= 42px tall for mobile drag"
	var map_p = m.get_node("CanvasLayer/UI/LevelMapPanel")
	map_p.open_map(store)
	var card := map_p.preview_card as Control
	var cw: float = card.offset_right - card.offset_left if card else 0.0
	var ch: float = card.offset_bottom - card.offset_top if card else 0.0
	if card == null or cw < 650.0 or ch < 390.0 or map_p.preview_play_btn.custom_minimum_size.y < 82.0:
		_cleanup(m, save_file)
		return "LevelPreviewCard too small for mobile (%.0fx%.0f)" % [cw, ch]
	_cleanup(m, save_file)
	return ""
