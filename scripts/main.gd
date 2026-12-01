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
var is_sound_muted: bool = false
var upgrade_store: UpgradeStore = null

@onready var player: PlayerCannon = $PlayerCannon
@onready var top_bar: HBoxContainer = $CanvasLayer/UI/TopBar
@onready var coins_label: Label = $CanvasLayer/UI/TopBar/CoinsLabel
@onready var wave_label: Label = $CanvasLayer/UI/TopBar/WaveLabel
@onready var beat_badge: Label = $CanvasLayer/UI/TopBar.get_node_or_null("BeatBadge")
@onready var game_over_panel: Panel = $CanvasLayer/UI/GameOverPanel
@onready var victory_panel: Panel = $CanvasLayer/UI/VictoryPanel
@onready var home_panel: Panel = $CanvasLayer/UI/HomePanel
@onready var home_coins_label: Label = $CanvasLayer/UI/HomePanel.get_node_or_null("HomeCoinsBadge/Label")
@onready var revive_btn: Button = $CanvasLayer/UI/GameOverPanel/VBoxContainer/ReviveButton
@onready var restart_btn: Button = $CanvasLayer/UI/GameOverPanel/VBoxContainer/RestartButton
@onready var next_level_btn: Button = $CanvasLayer/UI/VictoryPanel/VBoxContainer/NextButton
@onready var play_btn: Button = $CanvasLayer/UI/HomePanel/VBoxContainer/PlayButton
@onready var arcade_btn: Button = $CanvasLayer/UI/HomePanel.get_node_or_null("VBoxContainer/ArcadeButton")
@onready var upgrade_btn: Button = $CanvasLayer/UI/HomePanel.get_node_or_null("VBoxContainer/UpgradeButton")
@onready var sound_btn: TextureButton = $CanvasLayer/UI/HomePanel.get_node_or_null("SoundButton")
@onready var hud_sound_btn: TextureButton = $CanvasLayer/UI/TopBar.get_node_or_null("HudSoundButton")
@onready var settings_btn: TextureButton = $CanvasLayer/UI/HomePanel.get_node_or_null("AudioSettingsButton")
@onready var hud_settings_btn: TextureButton = $CanvasLayer/UI/TopBar.get_node_or_null("HudSettingsButton")
@onready var audio_settings_panel: Panel = $CanvasLayer/UI.get_node_or_null("AudioSettingsPanel")
@onready var upgrade_shop_panel: Panel = $CanvasLayer/UI.get_node_or_null("UpgradeShopPanel")
@onready var equalizer_box: HBoxContainer = $CanvasLayer/UI/HomePanel.get_node_or_null("EqualizerBox")
@onready var game_over_home_btn: Button = $CanvasLayer/UI/GameOverPanel/VBoxContainer/HomeButton
@onready var victory_home_btn: Button = $CanvasLayer/UI/VictoryPanel/VBoxContainer/HomeButton
@onready var wave_announce_label: Label = $CanvasLayer/UI/WaveAnnounceLabel
@onready var background: ColorRect = $Background
@onready var bg_image: TextureRect = $Background.get_node_or_null("BackgroundImage")
@onready var ground: ColorRect = $Ground
@onready var ground_line: ColorRect = $GroundLine

func _sm() -> AudioSystem: return AudioSystem.get_instance(self)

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
	for p in [game_over_panel, victory_panel, wave_announce_label, audio_settings_panel, upgrade_shop_panel]:
		if p: p.visible = false
	if player:
		_connect_once(player.died, _on_player_died)
		player.stop_combat()
	_wire_buttons()
	var sm := _sm()
	if sm:
		is_sound_muted = sm.is_muted; _sync_sound_icons()
		_connect_once(sm.sonic_shockwave_triggered, _on_sonic_shockwave)
		_connect_once(sm.settings_changed, _on_sound_settings_changed)
	if is_inside_tree(): _connect_once(get_viewport().size_changed, _on_viewport_size_changed)
	update_layout(); update_ui(); show_home_screen()

func _wire_buttons() -> void:
	_wire_btn(restart_btn, _on_restart_pressed)
	_wire_btn(revive_btn, _on_revive_pressed)
	_wire_btn(next_level_btn, _on_next_level_pressed)
	_wire_btn(play_btn, _on_play_pressed)
	_wire_btn(arcade_btn, _on_play_pressed)
	_wire_btn(upgrade_btn, _on_upgrade_pressed)
	_wire_btn(sound_btn, _toggle_sound)
	_wire_btn(hud_sound_btn, _toggle_sound)
	_wire_btn(settings_btn, _on_audio_settings_pressed)
	_wire_btn(hud_settings_btn, _on_audio_settings_pressed)
	_wire_btn(game_over_home_btn, _on_home_pressed)
	_wire_btn(victory_home_btn, _on_home_pressed)
	if audio_settings_panel and audio_settings_panel.has_signal("closed"):
		_connect_once(audio_settings_panel.closed, _on_audio_settings_closed)
	if upgrade_shop_panel and upgrade_shop_panel.has_signal("store_updated"):
		_connect_once(upgrade_shop_panel.store_updated, _on_store_updated)
		_connect_once(upgrade_shop_panel.closed, update_ui)

func _wire_btn(btn: BaseButton, cb: Callable) -> void:
	if btn: _connect_once(btn.pressed, cb)

func _connect_once(sig: Signal, cb: Callable) -> void:
	if not sig.is_connected(cb): sig.connect(cb)

func _on_viewport_size_changed() -> void: update_layout()

func update_layout(custom_screen: Vector2 = Vector2.ZERO) -> void:
	var screen: Vector2 = custom_screen if custom_screen != Vector2.ZERO else (get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280))
	if background: background.position = Vector2.ZERO; background.size = screen
	if ground: ground.position = Vector2(0, screen.y - 100.0); ground.size = Vector2(screen.x, 100.0)
	if ground_line: ground_line.position = Vector2(0, screen.y - 102.0); ground_line.size = Vector2(screen.x, 2.0)
	if player: player.global_position.y = screen.y - 150.0

func update_ui() -> void:
	var c := upgrade_store.coins if upgrade_store else total_coins
	if coins_label: coins_label.text = "🪙 " + str(c)
	if home_coins_label: home_coins_label.text = "🪙 " + str(c)
	if wave_label: wave_label.text = "Wave: %d / %d" % [current_wave, total_waves]

func add_coins(amount: int) -> void:
	total_coins += amount
	if upgrade_store: upgrade_store.add_coins(amount)
	update_ui()

func claim_wave_coin_drop(requested: int) -> int:
	if requested <= 0:
		return 0
	var remaining := maxi(0, MAX_COINS_PER_WAVE - wave_coins_dropped)
	var granted := mini(requested, remaining)
	wave_coins_dropped += granted
	return granted

func claim_powerup_drop_type(candidates: Array) -> String:
	var available: Array[String] = []
	for t in candidates:
		var ts := str(t)
		if not dropped_powerup_types.has(ts):
			available.append(ts)
	if available.is_empty():
		return ""
	var chosen: String = available[randi() % available.size()]
	dropped_powerup_types.append(chosen)
	return chosen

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

func _on_audio_settings_pressed() -> void:
	if audio_settings_panel and audio_settings_panel.has_method("open_popup"): audio_settings_panel.open_popup()

func _on_audio_settings_closed() -> void:
	if _sm(): _sm().set_environment_state("menu" if (home_panel and home_panel.visible) else "combat")

func _on_sonic_shockwave() -> void:
	if not is_inside_tree(): return
	for e in get_tree().get_nodes_in_group("Enemies"):
		if is_instance_valid(e) and "velocity" in e: e.velocity.y = minf(e.velocity.y, -560.0)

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
		var delay_time = wave_cfg.delay_before_start if wave_cfg else 1.0
		wave_announce_tween = create_tween()
		wave_announce_tween.tween_interval(max(0.4, delay_time * 0.7))
		wave_announce_tween.tween_property(wave_announce_label, "modulate:a", 0.0, 0.4)
		await wave_announce_tween.finished
		if this_run != current_run_id or not is_inside_tree(): return
		wave_announce_label.visible = false
	if this_run != current_run_id or not is_inside_tree(): return
	await _spawn_wave_enemies(wave_num, wave_cfg)
	if is_inside_tree(): await get_tree().process_frame
	if this_run != current_run_id or not is_inside_tree(): return
	wave_in_progress = true

func _spawn_wave_enemies(wave: int, wave_cfg: WaveConfig = null) -> void:
	if rock_scene == null: return
	var screen = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	var this_run = current_run_id
	if wave_cfg and wave_cfg.enemies.size() > 0:
		if wave_cfg.spawn_mode == 1:
			for i in range(wave_cfg.enemies.size()):
				if this_run != current_run_id or not is_inside_tree(): return
				_spawn_rock_from_config(wave_cfg.enemies[i], screen)
				if i < wave_cfg.enemies.size() - 1: await get_tree().create_timer(wave_cfg.sequence_interval).timeout
		else:
			for e_cfg in wave_cfg.enemies: _spawn_rock_from_config(e_cfg, screen)
	else:
		match wave:
			1: _spawn_rock(3, 16, Vector2(screen.x * 0.5, -60.0), Vector2(100.0, 50.0))
			2:
				_spawn_rock(3, 20, Vector2(screen.x * 0.3, -60.0), Vector2(-120.0, 50.0))
				_spawn_rock(3, 20, Vector2(screen.x * 0.7, -60.0), Vector2(120.0, 50.0))
			3: _spawn_rock(4, 40, Vector2(screen.x * 0.5, -80.0), Vector2(80.0, 40.0))

func _spawn_rock_from_config(cfg: EnemyConfig, screen: Vector2) -> void:
	var rock = rock_scene.instantiate() as BrainrotRock
	rock.rock_tier = cfg.tier; rock.max_hp = cfg.hp
	rock.global_position = Vector2(screen.x * cfg.x_ratio, -60.0)
	rock.velocity = Vector2(cfg.initial_vx, cfg.initial_vy)
	rock.bounce_multiplier = cfg.bounce_multiplier; rock.allow_split = cfg.can_split
	rock.custom_loot_coins = cfg.custom_loot_coins; rock.rock_scene = rock_scene; rock.run_id = current_run_id
	add_child(rock)

func _spawn_rock(tier: int, hp: int, pos: Vector2, initial_vel: Vector2) -> void:
	var rock = rock_scene.instantiate() as BrainrotRock
	rock.rock_tier = tier; rock.max_hp = hp; rock.global_position = pos; rock.velocity = initial_vel
	rock.rock_scene = rock_scene; rock.run_id = current_run_id
	add_child(rock)

func _unhandled_input(event: InputEvent) -> void:
	if wave_in_progress and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_B:
		if _sm(): _sm().trigger_sonic_shockwave()

func _process(_delta: float) -> void:
	var sm := _sm()
	if sm: AudioFxController.update_visuals(sm, beat_badge, bg_image, equalizer_box, home_panel != null and home_panel.visible)
	if not wave_in_progress: return
	var active_count := 0
	for e in get_tree().get_nodes_in_group("Enemies"):
		if is_instance_valid(e) and not e.is_queued_for_deletion(): active_count += 1
	if active_count == 0: wave_in_progress = false; _on_wave_cleared()

func _on_wave_cleared() -> void:
	var this_run = current_run_id
	if current_wave < total_waves:
		await get_tree().create_timer(1.2).timeout
		if this_run != current_run_id or not is_inside_tree(): return
		start_wave(current_wave + 1)
	else:
		if player: player.stop_combat()
		await get_tree().create_timer(1.0).timeout
		if this_run != current_run_id or not is_inside_tree(): return
		if _sm(): _sm().set_environment_state("victory"); _sm().play_ui("victory")
		if victory_panel: victory_panel.visible = true

func _on_player_died() -> void:
	if _sm(): _sm().set_environment_state("gameover"); _sm().play_ui("gameover")
	game_over_panel.visible = true
	revive_btn.disabled = has_revived_this_run
	revive_btn.text = "Đã hồi sinh (Hết lượt)" if has_revived_this_run else "⚡ Hồi sinh (Xem Quảng cáo)"

func _on_revive_pressed() -> void:
	if has_revived_this_run or not player: return
	if _sm(): _sm().play_ui("click"); _sm().set_environment_state("overdrive")
	has_revived_this_run = true; game_over_panel.visible = false; player.revive()

func show_home_screen() -> void:
	current_run_id += 1; has_revived_this_run = false; wave_in_progress = false; wave_coins_dropped = 0
	dropped_powerup_types.clear()
	_clear_all_enemies_and_coins()
	if top_bar: top_bar.visible = false
	if home_panel: home_panel.visible = true
	for p in [game_over_panel, victory_panel, upgrade_shop_panel]:
		if p: p.visible = false
	var screen = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	if player:
		player.reset_player(screen.x * 0.5, upgrade_store)
		player.stop_combat()
	update_ui()
	if _sm(): _sm().play_bgm("menu"); _sm().set_environment_state("menu")

func _reset_and_start_run() -> void:
	current_run_id += 1; has_revived_this_run = false; wave_in_progress = false; wave_coins_dropped = 0
	dropped_powerup_types.clear()
	if top_bar: top_bar.visible = true
	for p in [home_panel, game_over_panel, victory_panel, upgrade_shop_panel]:
		if p: p.visible = false
	_clear_all_enemies_and_coins()
	var screen = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	if player:
		player.reset_player(screen.x * 0.5, upgrade_store)
		if upgrade_store: upgrade_store.consume_run_boosters(player)
	update_ui()
	if _sm(): _sm().play_bgm("combat"); _sm().set_environment_state("combat")
	start_wave(1)

func _on_play_pressed() -> void:
	if _sm(): _sm().play_ui("click")
	_reset_and_start_run()

func _on_restart_pressed() -> void: _on_play_pressed()
func _on_next_level_pressed() -> void: _on_play_pressed()

func _on_home_pressed() -> void:
	if _sm(): _sm().play_ui("click")
	show_home_screen()

func _on_upgrade_pressed() -> void:
	if _sm(): _sm().play_ui("click")
	if upgrade_shop_panel and upgrade_shop_panel.has_method("open_shop"):
		upgrade_shop_panel.open_shop(upgrade_store)

func _safe_clean_node(node: Node, group: String = "") -> void:
	if not is_instance_valid(node): return
	if group != "": node.remove_from_group(group)
	if node is Area2D: node.set_deferred("monitoring", false); node.set_deferred("monitorable", false)
	node.set_physics_process(false); node.set_process(false); node.queue_free()

func _clear_all_enemies_and_coins() -> void:
	if wave_announce_tween and wave_announce_tween.is_valid(): wave_announce_tween.kill()
	if wave_announce_label: wave_announce_label.visible = false
	if is_inside_tree():
		for g in ["Enemies", "Coins", "Bullets", "PowerUps"]:
			for node in get_tree().get_nodes_in_group(g): _safe_clean_node(node, g)
	for child in get_children():
		for g in ["Enemies", "Coins", "PowerUps", "Bullets"]:
			if child.is_in_group(g) or (g == "Enemies" and child is BrainrotRock) or (g == "Bullets" and child is Bullet):
				_safe_clean_node(child, g); break
