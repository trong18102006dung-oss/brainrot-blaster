extends Area2D
class_name Bullet

@export var speed: float = 1200.0
var damage: int = 1

func init_bullet(dmg: int) -> void:
	damage = dmg
	scale = Vector2.ONE
	modulate = Color.WHITE

func _ready() -> void:
	add_to_group("Bullets")
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	global_position.y -= speed * delta
	if global_position.y < -60.0:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("Enemies") and area.has_method("take_damage"):
		area.take_damage(damage)
		queue_free()
