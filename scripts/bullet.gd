extends Area2D
class_name Bullet

@export var speed: float = 1200.0
var damage: int = 1
var is_beat_boosted: bool = false

func init_bullet(dmg: int, beat_boosted: bool = false) -> void:
	damage = dmg * 2 if beat_boosted else dmg
	is_beat_boosted = beat_boosted
	scale = Vector2.ONE
	# Keep uniform bullet shape/size; Beat Boost adds subtle electric brightness without visual desync
	modulate = Color(1.18, 1.32, 1.45, 1.0) if beat_boosted else Color.WHITE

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
