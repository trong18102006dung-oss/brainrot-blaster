extends CharacterBody2D
class_name PlayerCannon

signal died
signal damaged

@export var move_speed: float = 700.0
@export var bullet_scene: PackedScene

# Sức mạnh & Chỉ số súng
const BASE_FIRE_RATE: float = 0.16
const BASE_DAMAGE: int = 1
const BASE_BULLETS: int = 1
const POWERUP_DURATION: float = 4.0

var fire_rate: float = BASE_FIRE_RATE
var bullet_damage: int = BASE_DAMAGE
var bullet_count: int = BASE_BULLETS
var has_shield: bool = false
var shield_time_left: float = 0.0
var multishot_time_left: float = 0.0
var _base_bullet_count: int = BASE_BULLETS
var _multishot_bonus: int = 0
var is_invulnerable: bool = false
var _invuln_gen: int = 0
var current_skin_id: String = "classic"

# Nâng cấp đặc biệt: Tia Laser
var is_laser_active: bool = false
var laser_time_left: float = 0.0
var laser_tick_timer: float = 0.0
const LASER_TICK_RATE: float = 0.08
var sound_manager_ref: AudioSystem = null

# Điều khiển Touch / Mouse Drag
var is_touching: bool = false
var touch_start_pos: Vector2 = Vector2.ZERO
var target_pos_x: float = 0.0

@onready var muzzle: Marker2D = $Marker2D
@onready var shoot_timer: Timer = $ShootTimer
@onready var body_sprite: AnimatedSprite2D = $BodySprite
@onready var left_wheel: Sprite2D = $LeftWheel
@onready var right_wheel: Sprite2D = $RightWheel
@onready var shield_fx: Sprite2D = $ShieldEffect
@onready var hurt_box: Area2D = $HurtBox
@onready var laser_beam: Area2D = get_node_or_null("LaserBeam")
@onready var laser_outer_line: Line2D = get_node_or_null("LaserBeam/BeamOuter")

func _ready() -> void:
	add_to_group("Player")
	target_pos_x = global_position.x
	shoot_timer.wait_time = fire_rate
	shoot_timer.timeout.connect(_on_shoot_timer_timeout)
	if is_inside_tree() and shoot_timer.is_stopped():
		shoot_timer.start()
	if body_sprite:
		body_sprite.play("idle")
	update_shield_visual()
	
	if hurt_box:
		hurt_box.area_entered.connect(_on_hurt_box_area_entered)

func _input(event: InputEvent) -> void:
	# Cảm ứng trên điện thoại hoặc chuột mô phỏng (Godot 4.7)
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		is_touching = event.pressed
		if is_touching:
			touch_start_pos = event.position
			target_pos_x = global_position.x
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and is_touching:
		target_pos_x += (event.position.x - touch_start_pos.x) * 1.25
		touch_start_pos = event.position

func _physics_process(delta: float) -> void:
	var screen_size = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	var half_width = 48.0
	global_position.y = screen_size.y - 150.0
	
	# Hỗ trợ điều khiển bàn phím PC (Phím mũi tên hoặc A / D)
	var key_dir = Input.get_axis("ui_left", "ui_right")
	if key_dir == 0.0:
		if Input.is_key_pressed(KEY_A):
			key_dir -= 1.0
		if Input.is_key_pressed(KEY_D):
			key_dir += 1.0
	if key_dir != 0.0:
		target_pos_x += key_dir * move_speed * delta
			
	# Trượt mượt về target_pos_x (Lerp)
	var prev_x: float = global_position.x
	global_position.x = lerp(global_position.x, target_pos_x, 24.0 * delta)
	global_position.x = clamp(global_position.x, half_width, screen_size.x - half_width)
	target_pos_x = clamp(target_pos_x, half_width, screen_size.x - half_width)
	
	# Chuyển động bánh xích vi sai (nghiêng góc bám đường thể thao khi rê xe)
	var moved_dist: float = global_position.x - prev_x
	var target_tilt: float = clampf(moved_dist * 0.012, -0.06, 0.06) if absf(moved_dist) > 0.05 else 0.0
	for w in [left_wheel, right_wheel]:
		if w:
			w.rotation = target_tilt if absf(moved_dist) > 0.05 else lerp(w.rotation, 0.0, 16.0 * delta)

	_tick_temp_powerups(delta)

func _tick_temp_powerups(delta: float) -> void:
	if is_laser_active:
		laser_time_left -= delta
		laser_tick_timer += delta
		if laser_outer_line:
			laser_outer_line.width = 20.0
		if laser_tick_timer >= LASER_TICK_RATE:
			laser_tick_timer = 0.0
			_tick_laser_damage()
		if laser_time_left <= 0.0:
			deactivate_laser()
	if has_shield and shield_time_left > 0.0:
		shield_time_left -= delta
		if shield_time_left <= 0.0:
			shield_time_left = 0.0
			has_shield = false
			update_shield_visual()
	if multishot_time_left > 0.0:
		multishot_time_left -= delta
		if multishot_time_left <= 0.0:
			multishot_time_left = 0.0
			_multishot_bonus = 0
			bullet_count = _base_bullet_count

func _sm() -> AudioSystem:
	return sound_manager_ref if sound_manager_ref != null else AudioSystem.get_instance(self)

func _fire_bullets() -> void:
	if bullet_scene == null:
		return
		
	if body_sprite:
		body_sprite.speed_scale = maxf(1.0, 0.20 / maxf(0.05, fire_rate))
		body_sprite.stop()
		body_sprite.play("fire")
		
	var parent_node = get_parent()
	if parent_node == null:
		return
		
	var sm := _sm()
	if sm:
		sm.play_shoot(global_position.x)
		
	var spread := minf(28.0, 72.0 / maxf(1.0, float(bullet_count - 1)))
	for i in range(bullet_count):
		var bullet = bullet_scene.instantiate()
		parent_node.add_child(bullet)
		
		# Tỏa đạn đều khớp 2 nòng pháo khi nâng cấp Multi-Shot
		var offset_x = (i - (bullet_count - 1) / 2.0) * spread
		bullet.global_position = muzzle.global_position + Vector2(offset_x, 0)
		if bullet.has_method("init_bullet"):
			bullet.init_bullet(bullet_damage)

func _on_shoot_timer_timeout() -> void:
	_fire_bullets()

func _on_hurt_box_area_entered(area: Area2D) -> void:
	if area.is_in_group("Enemies"):
		if "creature_id" in area and str(area.creature_id) != "" and _sm(): _sm().play_creature_voice(str(area.creature_id), "hit")
		take_hit()

func take_hit() -> void:
	if is_invulnerable:
		return
	var sm := _sm()
	if has_shield:
		has_shield = false
		shield_time_left = 0.0
		update_shield_visual()
		if sm:
			sm.play_sfx("shield_break", global_position.x)
			sm.set_environment_state("overdrive")
			sm.trigger_haptic(90, 0.90, 0)
		# Cho 0.5s miễn sát thương sau khi vỡ khiên
		grant_invulnerability(0.5)
		return
		
	# Bị đè trúng -> Chết
	if sm:
		sm.play_sfx("die", global_position.x)
		sm.trigger_haptic(140, 1.0, 0)
	if shoot_timer:
		shoot_timer.stop()
	_clear_temp_powerups()
	died.emit()
	visible = false
	set_physics_process(false)

func _clear_temp_powerups() -> void:
	has_shield = false
	shield_time_left = 0.0
	multishot_time_left = 0.0
	_multishot_bonus = 0
	bullet_count = _base_bullet_count
	update_shield_visual()
	deactivate_laser()

func stop_combat() -> void:
	is_touching = false
	if shoot_timer:
		shoot_timer.stop()
	_clear_temp_powerups()
	if body_sprite:
		body_sprite.speed_scale = 1.0
		body_sprite.play("idle")

func reset_player(center_x: float = 360.0, store: UpgradeStore = null) -> void:
	var screen_size = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	global_position.x = center_x
	global_position.y = screen_size.y - 150.0
	target_pos_x = center_x
	is_touching = false
	visible = true
	set_physics_process(true)
	_invuln_gen += 1
	is_invulnerable = false
	modulate.a = 1.0
	fire_rate = store.get_fire_rate() if store else BASE_FIRE_RATE
	bullet_damage = store.get_damage() if store else BASE_DAMAGE
	_base_bullet_count = store.get_base_bullets() if store else BASE_BULLETS
	_clear_temp_powerups()
	if left_wheel: left_wheel.rotation = 0.0
	if right_wheel: right_wheel.rotation = 0.0
	if body_sprite:
		body_sprite.speed_scale = 1.0
		body_sprite.play("idle")
	apply_skin(store.equipped_skin if store else "classic")
	if shoot_timer:
		shoot_timer.wait_time = fire_rate
		if is_inside_tree():
			shoot_timer.start()

func revive() -> void:
	visible = true
	set_physics_process(true)
	if shoot_timer and is_inside_tree():
		shoot_timer.start()
	# Đẩy lùi quái trong phạm vi xung quanh mà KHÔNG gây sát thương hay làm chết/tách quái
	if is_inside_tree():
		var enemies = get_tree().get_nodes_in_group("Enemies")
		for enemy in enemies:
			if is_instance_valid(enemy) and enemy is Area2D:
				var dist = global_position.distance_to(enemy.global_position)
				if dist < 320.0 and "velocity" in enemy:
					# Đẩy quái nảy ngược lên trần để tạo khoảng trống an toàn
					enemy.velocity.y = min(enemy.velocity.y, -600.0)
					var dir_x = sign(enemy.global_position.x - global_position.x)
					if dir_x == 0.0:
						dir_x = 1.0
					enemy.velocity.x = dir_x * max(abs(enemy.velocity.x), 160.0)
				
	grant_invulnerability(2.0)

func grant_invulnerability(duration: float) -> void:
	_invuln_gen += 1
	var my_gen := _invuln_gen
	is_invulnerable = true
	if is_inside_tree():
		var tween = create_tween().set_loops(int(duration / 0.16))
		tween.tween_property(self, "modulate:a", 0.3, 0.08)
		tween.tween_property(self, "modulate:a", 1.0, 0.08)
		
		await get_tree().create_timer(duration).timeout
		if my_gen == _invuln_gen:
			is_invulnerable = false
			modulate.a = 1.0

func collect_upgrade(type: String) -> void:
	var sm := _sm()
	if sm:
		sm.play_sfx("powerup", global_position.x)
		sm.trigger_haptic(22, 0.48, 30)
	match type:
		"DOUBLE_SHOT", "MULTI_SHOT":
			if bullet_count < 5:
				_multishot_bonus += 1
				bullet_count = mini(5, _base_bullet_count + _multishot_bonus)
			else:
				bullet_damage += 1
				fire_rate = max(0.06, fire_rate * 0.9)
				if shoot_timer:
					shoot_timer.wait_time = fire_rate
			multishot_time_left = POWERUP_DURATION
		"FIRE_RATE":
			fire_rate = max(0.06, fire_rate * 0.85)
			if shoot_timer:
				shoot_timer.wait_time = fire_rate
		"DAMAGE":
			bullet_damage += 1
		"SHIELD":
			has_shield = true
			shield_time_left = POWERUP_DURATION
			update_shield_visual()
		"LASER":
			activate_laser(POWERUP_DURATION)

func activate_laser(duration: float = POWERUP_DURATION) -> void:
	is_laser_active = true
	laser_time_left = duration
	if laser_beam:
		laser_beam.visible = true
		laser_beam.monitoring = true
	var sm := _sm()
	if sm:
		sm.set_laser_active(true)

func deactivate_laser() -> void:
	is_laser_active = false
	laser_time_left = 0.0
	if laser_beam:
		laser_beam.visible = false
		laser_beam.monitoring = false
	var sm := _sm()
	if sm:
		sm.set_laser_active(false)

func _tick_laser_damage() -> void:
	if laser_beam == null:
		return
	var targets = laser_beam.get_overlapping_areas()
	for target in targets:
		if target.is_in_group("Enemies") and target.has_method("take_damage"):
			target.take_damage(max(1, bullet_damage * 2))

func update_shield_visual() -> void:
	if shield_fx:
		shield_fx.visible = has_shield

func apply_skin(skin_id: String) -> void:
	current_skin_id = skin_id if not SkinCatalog.get_skin(skin_id).is_empty() else "classic"
	var mat := SkinCatalog.make_skin_material(current_skin_id)
	var bs := body_sprite if body_sprite else get_node_or_null("BodySprite")
	var lw := left_wheel if left_wheel else get_node_or_null("LeftWheel")
	var rw := right_wheel if right_wheel else get_node_or_null("RightWheel")
	if bs: bs.material = mat
	if lw: lw.material = mat
	if rw: rw.material = mat
