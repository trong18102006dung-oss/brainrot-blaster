extends Area2D
class_name CoinLoot

const MAGNET_RANGE: float = 76.0 # Cự ly 1 lốp xe quanh khẩu pháo (~76px tính từ tâm)

@export var value: int = 1
var velocity: Vector2 = Vector2.ZERO
var fall_gravity: float = 700.0
var is_collected: bool = false

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("Coins")
	# Bay nhẹ lên rồi rơi xuống
	velocity = Vector2(randf_range(-80.0, 80.0), randf_range(-180.0, -90.0))
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	if is_collected:
		return
		
	var screen_size = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	var ground_y = screen_size.y - 100.0
	var coin_radius = 22.0
	
	velocity.y += fall_gravity * delta
	global_position += velocity * delta
	
	# Đập tường phản xạ lại (không bị kẹt ở góc mép màn hình)
	if global_position.x - coin_radius <= 8.0:
		global_position.x = 8.0 + coin_radius
		velocity.x = abs(velocity.x) * 0.6
	elif global_position.x + coin_radius >= screen_size.x - 8.0:
		global_position.x = screen_size.x - 8.0 - coin_radius
		velocity.x = -abs(velocity.x) * 0.6
	
	# Chạm sàn nảy nhẹ rồi nằm yên
	if global_position.y >= ground_y:
		global_position.y = ground_y
		velocity.y = -abs(velocity.y) * 0.35
		velocity.x *= 0.8
		if abs(velocity.y) < 20.0:
			velocity.y = 0.0

	# Nam châm hút vật phẩm từ xa trong cự ly 1 chiếc lốp xe
	var player = get_tree().get_first_node_in_group("Player") if is_inside_tree() else null
	if player and is_instance_valid(player) and player.visible:
		var dist = global_position.distance_to(player.global_position)
		if dist <= MAGNET_RANGE:
			var dir = (player.global_position - global_position).normalized()
			velocity = velocity.move_toward(dir * 650.0, 1800.0 * delta)
			if dist < 32.0:
				collect()
				return

func _on_body_entered(body: Node2D) -> void:
	if is_collected:
		return
	if body.is_in_group("Player") or body.name == "PlayerCannon":
		collect()

func _on_area_entered(area: Area2D) -> void:
	if is_collected:
		return
	if area.is_in_group("Player"):
		collect()

func collect() -> void:
	if is_collected:
		return
	is_collected = true
	var sm := AudioSystem.get_instance(self)
	if sm:
		sm.play_coin(global_position.x)
	# Báo cho Game Manager hoặc Player
	if is_inside_tree():
		var main = get_tree().root.get_node_or_null("Main")
		if main and main.has_method("add_coins"):
			main.add_coins(value)
		var tween = create_tween().set_parallel(true)
		tween.tween_property(self, "global_position:y", global_position.y - 50.0, 0.25)
		tween.tween_property(self, "modulate:a", 0.0, 0.25)
		tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.25)
		tween.chain().tween_callback(queue_free)
