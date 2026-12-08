extends Node2D

@export var rock_scene: PackedScene
@export var player_scene: PackedScene
@export var current_level: LevelConfig

const MAX_COINS_PER_WAVE: int = 4

var current_wave: int = 1
var total_waves: int = 3
var total_coins: int = 0
var wave_coins_dropped: int = 0
var dropped_powerup_types: Array[String] = []
var wave_in_progress: bool = false
var has_revived_this_run: bool = false
var current_run_id: int = 1
var wave_announce_tween: Tween = null
var toast_tween: Tween = null
var is_sound_muted: bool = false
var is_game_paused: bool = false
var arcade_mode: bool = false
var run_coins_earned: int = 0
var run_score: int = 0
var _return_to_pause_after_audio: bool = false
var upgrade_store: UpgradeStore = null

@onready var player: PlayerCannon = $PlayerCannon
@onready var top_bar: HBoxContainer = $CanvasLayer/UI/TopBar
@onready var coins_label: Label = $CanvasLayer/UI/TopBar/CoinsLabel
@onready var wave_label: Label = $CanvasLayer/UI/TopBar/WaveLabel
@onready var hud_buffs: HudBuffsBar = $CanvasLayer/UI.get_node_or_null("HudBuffsBar")
@onready var modal_backdrop: ColorRect = $CanvasLayer/UI.get_node_or_null("ModalBackdrop")
@onready var toast_banner: Panel = $CanvasLayer/UI.get_node_or_null("ToastBanner")
@onready var toast_label: Label = $CanvasLayer/UI.get_node_or_null("ToastBanner/Label")
@onready var game_over_panel: Panel = $CanvasLayer/UI/GameOverPanel
@onready var victory_panel: Panel = $CanvasLayer/UI/VictoryPanel
@onready var pause_panel: Panel = $CanvasLayer/UI.get_node_or_null("PausePanel")
@onready var home_panel: Panel = $CanvasLayer/UI/HomePanel
@onready var home_coins_label: Label = $CanvasLayer/UI/HomePanel.get_node_or_null("HomeCoinsBadge/Label")
@onready var crown_label: Label = $CanvasLayer/UI/HomePanel.get_node_or_null("CrownBadge/Label")
@onready var revive_btn: Button = $CanvasLayer/UI/GameOverPanel/VBoxContainer/ReviveButton
@onready var sound_btn: TextureButton = $CanvasLayer/UI/HomePanel.get_node_or_null("SoundButton")
@onready var hud_sound_btn: TextureButton = $CanvasLayer/UI/TopBar.get_node_or_null("HudSoundButton")
@onready var audio_settings_panel: Panel = $CanvasLayer/UI.get_node_or_null("AudioSettingsPanel")
@onready var upgrade_shop_panel: Panel = $CanvasLayer/UI.get_node_or_null("UpgradeShopPanel")
@onready var game_over_summary: Label = $CanvasLayer/UI/GameOverPanel/VBoxContainer.get_node_or_null("SummaryLabel")
@onready var victory_summary: Label = $CanvasLayer/UI/VictoryPanel/VBoxContainer.get_node_or_null("SummaryLabel")
@onready var wave_announce_label: Label = $CanvasLayer/UI/WaveAnnounceLabel
@onready var background: ColorRect = $Background
@onready var ground: ColorRect = $Ground
@onready var ground_line: ColorRect = $GroundLine

func _sm() -> AudioSystem: return AudioSystem.get_instance(self)
func _all_modals() -> Array: return [game_over_panel, victory_panel, pause_panel, audio_settings_panel, upgrade_shop_panel]

func _ready() -> void:
	if _sm() == null:
		var sm := AudioSystem.new(); sm.name = "SoundManager"; add_child(sm)
		if not is_inside_tree(): sm._ready()
	if upgrade_store == null:
		upgrade_store = UpgradeStore.new(); upgrade_store.load_data()
	total_coins = upgrade_store.coins
	if rock_scene == null: rock_scene = load("res://scenes/brainrot_rock.tscn")
	if current_level == null and ResourceLoader.exists("res://data/levels/level_1.tres"):
		current_level = load("res://data/levels/level_1.tres")
	if current_level and current_level.waves.size() > 0: total_waves = current_level.waves.size()
	for p in _all_modals() + [wave_announce_label, modal_backdrop, toast_banner]:
		if p: p.visible = false
	if player:
		_connect_once(player.died, _on_player_died)
		player.stop_combat()
	_wire_buttons()
	var sm := _sm()
	if sm:
		is_sound_muted = sm.is_muted; _sync_sound_icons()
		_connect_once(sm.settings_changed, _on_sound_settings_changed)
	if is_inside_tree(): _connect_once(get_viewport().size_changed, _on_viewport_size_changed)
	update_layout(); update_ui(); show_home_screen()

func _wire_buttons() -> void:
	var ui := $CanvasLayer/UI
	for pair in [
		["GameOverPanel/VBoxContainer/RestartButton", _on_restart_pressed],
		["GameOverPanel/VBoxContainer/ReviveButton", _on_revive_pressed],
		["GameOverPanel/VBoxContainer/HomeButton", _on_home_pressed],
		["VictoryPanel/VBoxContainer/NextButton", _on_next_level_pressed],
		["VictoryPanel/VBoxContainer/HomeButton", _on_home_pressed],
		["HomePanel/VBoxContainer/PlayButton", _on_play_pressed],
		["HomePanel/VBoxContainer/ArcadeButton", _on_arcade_pressed],
		["HomePanel/VBoxContainer/UpgradeButton", _on_upgrade_pressed],
		["HomePanel/ShareButton", _on_share_pressed],
		["HomePanel/BadgeAds", func(): _show_toast("✨ Phiên bản sạch — Không quảng cáo!")],
		["HomePanel/BadgeRate", func(): _show_toast("⭐ Cảm ơn bạn đã ủng hộ Brainrot Blaster!")],
		["HomePanel/SoundButton", _toggle_sound], ["TopBar/HudSoundButton", _toggle_sound],
		["HomePanel/AudioSettingsButton", _on_audio_settings_pressed],
		["TopBar/HudSettingsButton", _on_audio_settings_pressed],
		["TopBar/HudPauseButton", _on_pause_pressed],
	]:
		var btn := ui.get_node_or_null(pair[0]) as BaseButton
		if btn: _connect_once(btn.pressed, pair[1])
	if audio_settings_panel and audio_settings_panel.has_signal("closed"): _connect_once(audio_settings_panel.closed, _on_audio_settings_closed)
	if upgrade_shop_panel and upgrade_shop_panel.has_signal("store_updated"):
		_connect_once(upgrade_shop_panel.store_updated, _on_store_updated); _connect_once(upgrade_shop_panel.closed, _on_upgrade_closed)
	if pause_panel and pause_panel.has_signal("resumed"):
		_connect_once(pause_panel.resumed, _on_pause_resume); _connect_once(pause_panel.restarted, _on_restart_pressed)
		_connect_once(pause_panel.audio_requested, _on_pause_audio_requested); _connect_once(pause_panel.home_requested, _on_home_pressed)

func _connect_once(sig: Signal, cb: Callable) -> void:
	if not sig.is_connected(cb): sig.connect(cb)

func _on_viewport_size_changed() -> void: update_layout()

func update_layout(custom_screen: Vector2 = Vector2.ZERO) -> void:
	var screen: Vector2 = custom_screen if custom_screen != Vector2.ZERO else (get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280))
	if background: background.position = Vector2.ZERO; background.size = screen
	if ground: ground.position = Vector2(0, screen.y - 100.0); ground.size = Vector2(screen.x, 100.0)
	if ground_line: ground_line.position = Vector2(0, screen.y - 104.0); ground_line.size = Vector2(screen.x, 4.0)
	if player: player.global_position.y = screen.y - 150.0

func update_ui() -> void:
	var c := upgrade_store.coins if upgrade_store else total_coins
	var best := upgrade_store.best_score if upgrade_store else 0
	if coins_label: coins_label.text = "🪙 " + str(c)
	if home_coins_label: home_coins_label.text = "🪙 " + str(c)
	if crown_label: crown_label.text = "BEST: %d" % best
	if wave_label:
		wave_label.text = "Wave: %d / %d%s" % [current_wave, total_waves, " ⚡" if arcade_mode else ""]

func add_coins(amount: int) -> void:
	total_coins += amount; run_coins_earned += amount
	run_score += amount * (20 if arcade_mode else 10)
	if upgrade_store: upgrade_store.add_coins(amount)
	update_ui()
	if player: UiFxHelper.spawn_floating_text(self, get_node_or_null("CanvasLayer/UI"), player.global_position, "+%d 🪙" % amount, Color(1.0, 0.90, 0.22))

func claim_wave_coin_drop(requested: int) -> int:
	if requested <= 0: return 0
	var granted := mini(requested, maxi(0, MAX_COINS_PER_WAVE - wave_coins_dropped))
	wave_coins_dropped += granted
	return granted

func claim_powerup_drop_type(candidates: Array) -> String:
	var available: Array[String] = []
	for t in candidates:
		var ts := str(t)
		if not dropped_powerup_types.has(ts): available.append(ts)
	if available.is_empty(): return ""
	var chosen: String = available[randi() % available.size()]
	dropped_powerup_types.append(chosen)
	return chosen

func set_game_paused(paused: bool) -> void:
	is_game_paused = paused
	if is_inside_tree(): get_tree().paused = paused
	var sm := _sm()
	if sm and (home_panel == null or not home_panel.visible):
		sm.set_environment_state("paused" if paused else "combat")

func _show_toast(msg: String) -> void:
	if _sm(): _sm().play_ui("click")
	toast_tween = UiFxHelper.show_toast(self, toast_banner, toast_label, msg, toast_tween)

func _on_store_updated() -> void:
	if upgrade_store: total_coins = upgrade_store.coins
	update_ui()

func _toggle_sound() -> void:
	is_sound_muted = not is_sound_muted
	var sm := _sm()
	if sm:
		sm.set_muted(is_sound_muted); sm.save_settings()
		if not is_sound_muted: sm.play_ui("click")
	_sync_sound_icons()

func _sync_sound_icons() -> void:
	var tex = load("res://assets/ui_btn_sound_mute.svg") if is_sound_muted else load("res://assets/ui_btn_sound.svg")
	if sound_btn: sound_btn.texture_normal = tex
	if hud_sound_btn: hud_sound_btn.texture_normal = tex

func _on_sound_settings_changed() -> void:
	if _sm(): is_sound_muted = _sm().is_muted; _sync_sound_icons()

func _on_pause_pressed() -> void:
	if (home_panel and home_panel.visible) or (game_over_panel and game_over_panel.visible) or (victory_panel and victory_panel.visible): return
	if _sm(): _sm().play_ui("click")
	set_game_paused(true)
	if pause_panel and pause_panel.has_method("open_popup"):
		pause_panel.open_popup(current_wave, total_waves, run_coins_earned)
	UiFxHelper.show_modal(self, modal_backdrop, pause_panel)

func _on_pause_resume() -> void:
	if _sm(): _sm().play_ui("click")
	_return_to_pause_after_audio = false
	UiFxHelper.hide_modal(modal_backdrop, pause_panel, _all_modals())
	set_game_paused(false)

func _on_pause_audio_requested() -> void:
	_return_to_pause_after_audio = true
	if pause_panel: pause_panel.visible = false
	if audio_settings_panel and audio_settings_panel.has_method("open_popup"): audio_settings_panel.open_popup()
	UiFxHelper.show_modal(self, modal_backdrop, audio_settings_panel)

func _on_audio_settings_pressed() -> void:
	if (home_panel == null or not home_panel.visible) and not is_game_paused: set_game_paused(true)
	if audio_settings_panel and audio_settings_panel.has_method("open_popup"): audio_settings_panel.open_popup()
	UiFxHelper.show_modal(self, modal_backdrop, audio_settings_panel)

func _on_audio_settings_closed() -> void:
	if _return_to_pause_after_audio and pause_panel:
		_return_to_pause_after_audio = false
		UiFxHelper.show_modal(self, modal_backdrop, pause_panel)
		return
	UiFxHelper.hide_modal(modal_backdrop, audio_settings_panel, _all_modals())
	if home_panel == null or not home_panel.visible: set_game_paused(false)
	elif _sm(): _sm().set_environment_state("menu")

func _on_share_pressed() -> void:
	var best := upgrade_store.best_score if upgrade_store else 0
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set("🔥 Brainrot Blaster — Kỷ lục của tôi: %d điểm!" % best)
	_show_toast("📋 Đã sao chép kỷ lục (%d điểm)!" % best)

func start_wave(wave_num: int) -> void:
	var this_run = current_run_id
	current_wave = wave_num; wave_in_progress = false; wave_coins_dropped = 0
	if current_level and current_level.waves.size() > 0: total_waves = current_level.waves.size()
	update_ui()
	var wave_cfg: WaveConfig = current_level.waves[wave_num - 1] if (current_level and wave_num <= current_level.waves.size()) else null
	var is_boss := (wave_num == total_waves) or (wave_cfg != null and wave_cfg.enemies.any(func(e): return e.tier >= 4))
	if _sm(): _sm().set_wave_intensity(wave_num, total_waves, is_boss, 1)
	if wave_announce_tween and wave_announce_tween.is_valid(): wave_announce_tween.kill()
	if wave_announce_label:
		wave_announce_label.text = wave_cfg.wave_title if (wave_cfg and wave_cfg.wave_title != "") else ("WAVE %d" % current_wave)
		wave_announce_label.visible = true; wave_announce_label.modulate.a = 1.0
		var delay_time := (wave_cfg.delay_before_start if wave_cfg else 1.0) * (0.75 if arcade_mode else 1.0)
		wave_announce_tween = create_tween()
		wave_announce_tween.tween_interval(max(0.4, delay_time * 0.7))
		wave_announce_tween.tween_property(wave_announce_label, "modulate:a", 0.0, 0.4)
		await wave_announce_tween.finished
		if this_run != current_run_id or not is_inside_tree(): return
		wave_announce_label.visible = false
	if this_run != current_run_id or not is_inside_tree(): return
	await WaveSpawner.spawn_wave(self, rock_scene, wave_num, wave_cfg, this_run, arcade_mode)
	if is_inside_tree(): await get_tree().process_frame
	if this_run != current_run_id or not is_inside_tree(): return
	wave_in_progress = true

func _process(_delta: float) -> void:
	if hud_buffs:
		if home_panel != null and home_panel.visible: hud_buffs.clear_all()
		else: hud_buffs.sync_from_player(player)
	if not wave_in_progress or is_game_paused: return
	var active_count := 0
	for e in get_tree().get_nodes_in_group("Enemies"):
		if is_instance_valid(e) and not e.is_queued_for_deletion(): active_count += 1
	if active_count == 0: wave_in_progress = false; _on_wave_cleared()

func _on_wave_cleared() -> void:
	var this_run = current_run_id
	run_score += current_wave * (100 if arcade_mode else 50)
	if current_wave < total_waves:
		await get_tree().create_timer(1.2, false).timeout
		if this_run != current_run_id or not is_inside_tree(): return
		start_wave(current_wave + 1)
	else:
		if player: player.stop_combat()
		if hud_buffs: hud_buffs.clear_all()
		if upgrade_store: upgrade_store.record_run_result(run_score, current_wave)
		update_ui()
		await get_tree().create_timer(0.8, false).timeout
		if this_run != current_run_id or not is_inside_tree(): return
		if _sm(): _sm().set_environment_state("victory"); _sm().play_ui("victory")
		if victory_summary: victory_summary.text = "Hoàn thành %d Wave  •  +%d 🪙  •  %d điểm" % [total_waves, run_coins_earned, run_score]
		UiFxHelper.show_modal(self, modal_backdrop, victory_panel)

func _on_player_died() -> void:
	if player: player.stop_combat()
	if hud_buffs: hud_buffs.clear_all()
	UiFxHelper.clear_group_nodes(self, ["Bullets"])
	if upgrade_store: upgrade_store.record_run_result(run_score, current_wave)
	update_ui()
	if _sm(): _sm().set_environment_state("gameover"); _sm().play_ui("gameover")
	if game_over_summary: game_over_summary.text = "Đạt Wave %d / %d  •  +%d 🪙  •  %d điểm" % [current_wave, total_waves, run_coins_earned, run_score]
	revive_btn.disabled = has_revived_this_run
	revive_btn.text = "Đã hồi sinh (Hết lượt)" if has_revived_this_run else "⚡ Hồi sinh (Miễn phí 1 lần)"
	UiFxHelper.show_modal(self, modal_backdrop, game_over_panel)

func _on_revive_pressed() -> void:
	if has_revived_this_run or not player: return
	if _sm(): _sm().play_ui("click"); _sm().set_environment_state("overdrive")
	has_revived_this_run = true; UiFxHelper.hide_modal(modal_backdrop, game_over_panel, _all_modals()); player.revive()

func show_home_screen() -> void:
	set_game_paused(false); _return_to_pause_after_audio = false; arcade_mode = false
	current_run_id += 1; has_revived_this_run = false; wave_in_progress = false; wave_coins_dropped = 0
	dropped_powerup_types.clear(); _clear_all_enemies_and_coins()
	if hud_buffs: hud_buffs.clear_all()
	if top_bar: top_bar.visible = false
	if home_panel: home_panel.visible = true
	for p in _all_modals() + [modal_backdrop]:
		if p: p.visible = false
	var screen = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	if player: player.reset_player(screen.x * 0.5, upgrade_store); player.stop_combat()
	update_ui()
	if _sm(): _sm().play_bgm("menu"); _sm().set_environment_state("menu")

func _reset_and_start_run() -> void:
	set_game_paused(false); _return_to_pause_after_audio = false
	current_run_id += 1; has_revived_this_run = false; wave_in_progress = false; wave_coins_dropped = 0
	run_coins_earned = 0; run_score = 0; dropped_powerup_types.clear()
	if top_bar: top_bar.visible = true
	for p in [home_panel] + _all_modals() + [modal_backdrop]:
		if p: p.visible = false
	_clear_all_enemies_and_coins()
	var screen = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	if player:
		player.reset_player(screen.x * 0.5, upgrade_store)
		if upgrade_store: upgrade_store.consume_run_boosters(player)
	if hud_buffs: hud_buffs.sync_from_player(player)
	update_ui()
	if _sm(): _sm().play_bgm("combat"); _sm().set_environment_state("combat")
	start_wave(1)

func _click() -> void:
	if _sm(): _sm().play_ui("click")

func _on_play_pressed() -> void: arcade_mode = false; _click(); _reset_and_start_run()
func _on_arcade_pressed() -> void: arcade_mode = true; _click(); _reset_and_start_run(); _show_toast("⚡ CHẾ ĐỘ ARCADE — TỐC ĐỘ CAO & ĐIỂM x2!")
func _on_restart_pressed() -> void: _click(); _reset_and_start_run()
func _on_next_level_pressed() -> void: _on_play_pressed()
func _on_home_pressed() -> void: _click(); show_home_screen()
func _on_upgrade_pressed() -> void:
	_click()
	if upgrade_shop_panel and upgrade_shop_panel.has_method("open_shop"): upgrade_shop_panel.open_shop(upgrade_store)
	UiFxHelper.show_modal(self, modal_backdrop, upgrade_shop_panel)
func _on_upgrade_closed() -> void: UiFxHelper.hide_modal(modal_backdrop, upgrade_shop_panel, _all_modals()); update_ui()

func _clear_all_enemies_and_coins() -> void:
	if wave_announce_tween and wave_announce_tween.is_valid(): wave_announce_tween.kill()
	if wave_announce_label: wave_announce_label.visible = false
	UiFxHelper.clear_group_nodes(self, ["Enemies", "Coins", "Bullets", "PowerUps"])
