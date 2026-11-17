extends Area2D
class_name PowerUpLoot

const MAGNET_RANGE: float = 120.0

@export var type: String = "MULTI_SHOT" # "MULTI_SHOT", "SHIELD", "LASER"

var velocity: Vector2 = Vector2.ZERO
var fall_gravity: float = 650.0
var is_collected: bool = false
var float_time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var label: Label = $Label

const ICONS = {
	"MULTI_SHOT": preload("res://assets/powerup_multishot.svg"),
	"SHIELD": preload("res://assets/powerup_shield.svg"),
	"LASER": preload("res://assets/powerup_laser.svg")
}

const TYPE_NAMES = {
	"MULTI_SHOT": "+BULLET",
	"SHIELD": "+SHIELD",
	"LASER": "+LASER"
}

func _ready() -> void:
	add_to_group("PowerUps")
	velocity = Vector2(randf_range(-70.0, 70.0), randf_range(-190.0, -110.0))
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	update_visual()

func init_type(new_type: String) -> void:
	type = new_type
	update_visual()

func update_visual() -> void:
	if sprite and ICONS.has(type):
		sprite.texture = ICONS[type]
	if label and TYPE_NAMES.has(type):
		label.text = TYPE_NAMES[type]

func _physics_process(delta: float) -> void:
	if is_collected:
		return
		
	var screen_size = get_viewport_rect().size if is_inside_tree() else Vector2(720, 1280)
	var ground_y = screen_size.y - 110.0
	var radius = 24.0
	
	velocity.y += fall_gravity * delta
	global_position += velocity * delta
	
	float_time += delta * 6.0
	if sprite:
		sprite.position.y = sin(float_time) * 3.0
	
	# Bật nảy tường
	if global_position.x - radius <= 8.0:
		global_position.x = 8.0 + radius
		velocity.x = abs(velocity.x) * 0.7
	elif global_position.x + radius >= screen_size.x - 8.0:
		global_position.x = screen_size.x - 8.0 - radius
		velocity.x = -abs(velocity.x) * 0.7
		
	# Bật nảy sàn
	if global_position.y >= ground_y:
		global_position.y = ground_y
		velocity.y = -abs(velocity.y) * 0.4
		velocity.x *= 0.8
		if abs(velocity.y) < 25.0:
			velocity.y = 0.0

	# Nam châm hút về xe tăng
	var player = get_tree().get_first_node_in_group("Player") if is_inside_tree() else null
	if player and is_instance_valid(player) and player.visible:
		var dist = global_position.distance_to(player.global_position)
		if dist <= MAGNET_RANGE:
			var dir = (player.global_position - global_position).normalized()
			velocity = velocity.move_toward(dir * 700.0, 2000.0 * delta)
			if dist < 36.0:
				collect(player)
				return

func _on_body_entered(body: Node2D) -> void:
	if is_collected:
		return
	if body.is_in_group("Player") or body.name == "PlayerCannon":
		collect(body)

func _on_area_entered(area: Area2D) -> void:
	if is_collected:
		return
	if area.is_in_group("Player"):
		var p = area.get_parent() if area.get_parent() and area.get_parent().is_in_group("Player") else area
		collect(p)

func collect(player: Node = null) -> void:
	if is_collected:
		return
	is_collected = true
	
	if player and player.has_method("collect_upgrade"):
		player.collect_upgrade(type)
	elif is_inside_tree():
		var p = get_tree().get_first_node_in_group("Player")
		if p and p.has_method("collect_upgrade"):
			p.collect_upgrade(type)
			
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "global_position:y", global_position.y - 60.0, 0.3)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_property(self, "scale", Vector2(1.8, 1.8), 0.3)
	tween.chain().tween_callback(queue_free)
