extends Area2D
class_name CoinLoot

@export var value: int = 1
var velocity: Vector2 = Vector2.ZERO
var fall_gravity: float = 700.0
var is_collected: bool = false

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	# Bay nhẹ lên rồi rơi xuống
	velocity = Vector2(randf_range(-80.0, 80.0), randf_range(-180.0, -90.0))
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	if is_collected:
		return
		
	var screen_size = get_viewport_rect().size
	var ground_y = screen_size.y - 100.0
	
	velocity.y += fall_gravity * delta
	global_position += velocity * delta
	
	# Chạm sàn nảy nhẹ rồi nằm yên
	if global_position.y >= ground_y:
		global_position.y = ground_y
		velocity.y = -abs(velocity.y) * 0.35
		velocity.x *= 0.8
		if abs(velocity.y) < 20.0:
			velocity = Vector2.ZERO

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
	is_collected = true
	# Báo cho Game Manager hoặc Player
	var main = get_tree().root.get_node_or_null("Main")
	if main and main.has_method("add_coins"):
		main.add_coins(value)
		
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "global_position:y", global_position.y - 50.0, 0.25)
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.25)
	tween.chain().tween_callback(queue_free)
