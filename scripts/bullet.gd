extends Area2D
class_name Bullet

@export var speed: float = 1200.0
var damage: int = 1
var is_beat_boosted: bool = false

func init_bullet(dmg: int, beat_boosted: bool = false) -> void:
	damage = dmg * 2 if beat_boosted else dmg
	is_beat_boosted = beat_boosted
	if beat_boosted:
		modulate = Color(1.0, 0.9, 0.25, 1.0)
		scale = Vector2(1.35, 1.35)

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
