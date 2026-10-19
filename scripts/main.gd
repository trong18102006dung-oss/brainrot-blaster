extends Node2D

@export var rock_scene: PackedScene
@export var player_scene: PackedScene

var current_wave: int = 1
var total_waves: int = 3
var total_coins: int = 0
var wave_in_progress: bool = false
var has_revived_this_run: bool = false

@onready var player: PlayerCannon = $PlayerCannon
@onready var coins_label: Label = $CanvasLayer/UI/TopBar/CoinsLabel
@onready var wave_label: Label = $CanvasLayer/UI/TopBar/WaveLabel
@onready var game_over_panel: Panel = $CanvasLayer/UI/GameOverPanel
@onready var victory_panel: Panel = $CanvasLayer/UI/VictoryPanel
@onready var home_panel: Panel = $CanvasLayer/UI/HomePanel
@onready var revive_btn: Button = $CanvasLayer/UI/GameOverPanel/VBoxContainer/ReviveButton
@onready var restart_btn: Button = $CanvasLayer/UI/GameOverPanel/VBoxContainer/RestartButton
@onready var next_level_btn: Button = $CanvasLayer/UI/VictoryPanel/VBoxContainer/NextButton
@onready var play_btn: Button = $CanvasLayer/UI/HomePanel/VBoxContainer/PlayButton
@onready var game_over_home_btn: Button = $CanvasLayer/UI/GameOverPanel/VBoxContainer/HomeButton
@onready var victory_home_btn: Button = $CanvasLayer/UI/VictoryPanel/VBoxContainer/HomeButton
@onready var wave_announce_label: Label = $CanvasLayer/UI/WaveAnnounceLabel

func _ready() -> void:
	if rock_scene == null:
		rock_scene = load("res://scenes/brainrot_rock.tscn")
	if game_over_panel:
		game_over_panel.visible = false
	if victory_panel:
		victory_panel.visible = false
	if wave_announce_label:
		wave_announce_label.visible = false
	
	if player:
		player.died.connect(_on_player_died)
		if player.shoot_timer:
			player.shoot_timer.stop()
		
	if restart_btn:
		restart_btn.pressed.connect(_on_restart_pressed)
	if revive_btn:
		revive_btn.pressed.connect(_on_revive_pressed)
	if next_level_btn:
		next_level_btn.pressed.connect(_on_next_level_pressed)
	if play_btn:
		play_btn.pressed.connect(_on_play_pressed)
	if game_over_home_btn:
		game_over_home_btn.pressed.connect(_on_home_pressed)
	if victory_home_btn:
		victory_home_btn.pressed.connect(_on_home_pressed)
		
	update_ui()
	show_home_screen()

func update_ui() -> void:
	if coins_label:
		coins_label.text = "🪙 " + str(total_coins)
	if wave_label:
		wave_label.text = "Wave: %d / %d" % [current_wave, total_waves]

func add_coins(amount: int) -> void:
	total_coins += amount
	update_ui()

func start_wave(wave_num: int) -> void:
	current_wave = wave_num
	wave_in_progress = false
	update_ui()
	
	# Thông báo Wave
	if wave_announce_label:
		wave_announce_label.text = "WAVE %d" % current_wave
		wave_announce_label.visible = true
		wave_announce_label.modulate.a = 1.0
		
		var tween = create_tween()
		tween.tween_interval(1.0)
		tween.tween_property(wave_announce_label, "modulate:a", 0.0, 0.5)
		await tween.finished
		wave_announce_label.visible = false
	
	# Spawn quái theo wave
	_spawn_wave_enemies(wave_num)
	if is_inside_tree():
		await get_tree().process_frame
	wave_in_progress = true

func _spawn_wave_enemies(wave: int) -> void:
	if rock_scene == null:
		return
		
	var screen = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	match wave:
		1:
			_spawn_rock(3, 16, Vector2(screen.x * 0.5, -60.0), Vector2(100.0, 50.0))
		2:
			_spawn_rock(3, 20, Vector2(screen.x * 0.3, -60.0), Vector2(-120.0, 50.0))
			_spawn_rock(3, 20, Vector2(screen.x * 0.7, -60.0), Vector2(120.0, 50.0))
		3:
			# Đợt Boss / Quái to Tier 4
			_spawn_rock(4, 40, Vector2(screen.x * 0.5, -80.0), Vector2(80.0, 40.0))

func _spawn_rock(tier: int, hp: int, pos: Vector2, initial_vel: Vector2) -> void:
	var rock = rock_scene.instantiate() as BrainrotRock
	rock.rock_tier = tier
	rock.max_hp = hp
	rock.global_position = pos
	rock.velocity = initial_vel
	rock.rock_scene = rock_scene
	add_child(rock)

func _process(_delta: float) -> void:
	if not wave_in_progress:
		return
		
	var enemies = get_tree().get_nodes_in_group("Enemies")
	var active_count: int = 0
	for e in enemies:
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			active_count += 1
			
	if active_count == 0:
		wave_in_progress = false
		_on_wave_cleared()

func _on_wave_cleared() -> void:
	if current_wave < total_waves:
		await get_tree().create_timer(1.2).timeout
		start_wave(current_wave + 1)
	else:
		# Chiến thắng cả màn!
		await get_tree().create_timer(1.0).timeout
		if victory_panel:
			victory_panel.visible = true

func _on_player_died() -> void:
	game_over_panel.visible = true
	# Chỉ cho phép hồi sinh 1 lần
	if has_revived_this_run:
		revive_btn.disabled = true
		revive_btn.text = "Đã hồi sinh (Hết lượt)"
	else:
		revive_btn.disabled = false
		revive_btn.text = "⚡ Hồi sinh (Xem Quảng cáo)"

func _on_revive_pressed() -> void:
	if has_revived_this_run or not player:
		return
	has_revived_this_run = true
	game_over_panel.visible = false
	player.revive()

func show_home_screen() -> void:
	wave_in_progress = false
	_clear_all_enemies_and_coins()
	if home_panel:
		home_panel.visible = true
	if game_over_panel:
		game_over_panel.visible = false
	if victory_panel:
		victory_panel.visible = false
	if player:
		player.visible = true
		player.set_physics_process(true)
		if player.shoot_timer:
			player.shoot_timer.stop()

func _on_play_pressed() -> void:
	if home_panel:
		home_panel.visible = false
	if player and player.shoot_timer:
		player.shoot_timer.start()
	start_wave(1)

func _on_home_pressed() -> void:
	show_home_screen()

func _on_next_level_pressed() -> void:
	if victory_panel:
		victory_panel.visible = false
	start_wave(1)

func _clear_all_enemies_and_coins() -> void:
	if not is_inside_tree():
		return
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		if is_instance_valid(enemy):
			enemy.queue_free()
	for coin in get_tree().get_nodes_in_group("Coins"):
		if is_instance_valid(coin):
			coin.queue_free()

func _on_restart_pressed() -> void:
	if game_over_panel:
		game_over_panel.visible = false
	if victory_panel:
		victory_panel.visible = false
	_clear_all_enemies_and_coins()
	if player:
		player.revive()
	start_wave(1)
