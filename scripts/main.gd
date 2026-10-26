extends Node2D

@export var rock_scene: PackedScene
@export var player_scene: PackedScene

var current_wave: int = 1
var total_waves: int = 3
var total_coins: int = 0
var wave_in_progress: bool = false
var has_revived_this_run: bool = false
var current_run_id: int = 1
var wave_announce_tween: Tween = null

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
@onready var background: ColorRect = $Background
@onready var ground: ColorRect = $Ground
@onready var ground_line: ColorRect = $GroundLine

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
		
	if is_inside_tree():
		get_viewport().size_changed.connect(_on_viewport_size_changed)
	update_layout()
	update_ui()
	show_home_screen()

func _on_viewport_size_changed() -> void:
	update_layout()

func update_layout(custom_screen: Vector2 = Vector2.ZERO) -> void:
	var screen: Vector2 = custom_screen
	if screen == Vector2.ZERO:
		screen = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
		
	if background:
		background.position = Vector2.ZERO
		background.size = screen
	if ground:
		ground.position = Vector2(0, screen.y - 100.0)
		ground.size = Vector2(screen.x, 100.0)
	if ground_line:
		ground_line.position = Vector2(0, screen.y - 102.0)
		ground_line.size = Vector2(screen.x, 2.0)
	if player:
		player.global_position.y = screen.y - 150.0

func update_ui() -> void:
	if coins_label:
		coins_label.text = "🪙 " + str(total_coins)
	if wave_label:
		wave_label.text = "Wave: %d / %d" % [current_wave, total_waves]

func add_coins(amount: int) -> void:
	total_coins += amount
	update_ui()

func start_wave(wave_num: int) -> void:
	var this_run = current_run_id
	current_wave = wave_num
	wave_in_progress = false
	update_ui()
	
	# Hủy tween thông báo cũ nếu có
	if wave_announce_tween and wave_announce_tween.is_valid():
		wave_announce_tween.kill()
		
	# Thông báo Wave
	if wave_announce_label:
		wave_announce_label.text = "WAVE %d" % current_wave
		wave_announce_label.visible = true
		wave_announce_label.modulate.a = 1.0
		
		wave_announce_tween = create_tween()
		wave_announce_tween.tween_interval(1.0)
		wave_announce_tween.tween_property(wave_announce_label, "modulate:a", 0.0, 0.5)
		await wave_announce_tween.finished
		if this_run != current_run_id or not is_inside_tree():
			return
		wave_announce_label.visible = false
	
	if this_run != current_run_id or not is_inside_tree():
		return
		
	# Spawn quái theo wave
	_spawn_wave_enemies(wave_num)
	if is_inside_tree():
		await get_tree().process_frame
	if this_run != current_run_id or not is_inside_tree():
		return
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
	rock.run_id = current_run_id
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
	var this_run = current_run_id
	if current_wave < total_waves:
		await get_tree().create_timer(1.2).timeout
		if this_run != current_run_id or not is_inside_tree():
			return
		start_wave(current_wave + 1)
	else:
		# Chiến thắng cả màn!
		await get_tree().create_timer(1.0).timeout
		if this_run != current_run_id or not is_inside_tree():
			return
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
	current_run_id += 1
	has_revived_this_run = false
	wave_in_progress = false
	_clear_all_enemies_and_coins()
	if home_panel:
		home_panel.visible = true
	if game_over_panel:
		game_over_panel.visible = false
	if victory_panel:
		victory_panel.visible = false
	var screen = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	if player:
		player.reset_player(screen.x * 0.5)
		if player.shoot_timer:
			player.shoot_timer.stop()

func _on_play_pressed() -> void:
	current_run_id += 1
	has_revived_this_run = false
	wave_in_progress = false
	if home_panel:
		home_panel.visible = false
	_clear_all_enemies_and_coins()
	var screen = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	if player:
		player.reset_player(screen.x * 0.5)
	start_wave(1)

func _on_home_pressed() -> void:
	show_home_screen()

func _on_next_level_pressed() -> void:
	current_run_id += 1
	has_revived_this_run = false
	wave_in_progress = false
	if victory_panel:
		victory_panel.visible = false
	_clear_all_enemies_and_coins()
	var screen = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	if player:
		player.reset_player(screen.x * 0.5)
	start_wave(1)

func _clear_all_enemies_and_coins() -> void:
	if wave_announce_tween and wave_announce_tween.is_valid():
		wave_announce_tween.kill()
	if wave_announce_label:
		wave_announce_label.visible = false
		
	if is_inside_tree():
		for enemy in get_tree().get_nodes_in_group("Enemies"):
			if is_instance_valid(enemy):
				enemy.remove_from_group("Enemies")
				if enemy is Area2D:
					enemy.set_deferred("monitoring", false)
					enemy.set_deferred("monitorable", false)
				enemy.set_physics_process(false)
				enemy.set_process(false)
				enemy.queue_free()
				
		for coin in get_tree().get_nodes_in_group("Coins"):
			if is_instance_valid(coin):
				coin.remove_from_group("Coins")
				if coin is Area2D:
					coin.set_deferred("monitoring", false)
					coin.set_deferred("monitorable", false)
				coin.set_physics_process(false)
				coin.queue_free()
				
		for bullet in get_tree().get_nodes_in_group("Bullets"):
			if is_instance_valid(bullet):
				bullet.remove_from_group("Bullets")
				if bullet is Area2D:
					bullet.set_deferred("monitoring", false)
					bullet.set_deferred("monitorable", false)
				bullet.set_physics_process(false)
				bullet.queue_free()

	# Quét trực tiếp các children của Main để dọn sạch triệt để mọi thực thể chiến đấu
	for child in get_children():
		if child is BrainrotRock or child.is_in_group("Enemies"):
			child.remove_from_group("Enemies")
			if child is Area2D:
				child.set_deferred("monitoring", false)
				child.set_deferred("monitorable", false)
			child.set_physics_process(false)
			child.set_process(false)
			child.queue_free()
		elif child.is_in_group("Coins"):
			child.remove_from_group("Coins")
			if child is Area2D:
				child.set_deferred("monitoring", false)
				child.set_deferred("monitorable", false)
			child.set_physics_process(false)
			child.queue_free()
		elif child is Bullet or child.is_in_group("Bullets"):
			child.remove_from_group("Bullets")
			if child is Area2D:
				child.set_deferred("monitoring", false)
				child.set_deferred("monitorable", false)
			child.set_physics_process(false)
			child.queue_free()

func _on_restart_pressed() -> void:
	current_run_id += 1
	has_revived_this_run = false
	wave_in_progress = false
	if game_over_panel:
		game_over_panel.visible = false
	if victory_panel:
		victory_panel.visible = false
	_clear_all_enemies_and_coins()
	var screen = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	if player:
		player.reset_player(screen.x * 0.5)
	start_wave(1)
