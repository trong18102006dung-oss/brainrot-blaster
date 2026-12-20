extends Area2D
class_name BrainrotRock

@export var rock_tier: int = 3
@export var creature_id: String = ""
@export var max_hp: int = 20
@export var rock_scene: PackedScene
@export var loot_coin_scene: PackedScene
@export var power_up_scene: PackedScene

var current_hp: int
var velocity: Vector2 = Vector2.ZERO
var fall_gravity: float = 550.0
var bounce_force: float = -620.0
var radius: float = 36.0
var run_id: int = 0
var base_sprite_scale: Vector2 = Vector2.ONE
var bounce_multiplier: float = 1.0
var allow_split: bool = true
var custom_loot_coins: int = -1
var _fall_sfx_played: bool = false

@onready var hp_label: Label = $Label
@onready var visual_container: Node2D = $Visual
@onready var sprite: Sprite2D = $Visual/Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

# Bảng thông số vật lý & kích thước chuẩn (hitbox khớp 100% với sprite r=54.0)
const COIN_DROP_CHANCES: Dictionary = {4: 1.0, 3: 1.0, 2: 0.35, 1: 0.18}
const POWERUP_DROP_CHANCES: Dictionary = {4: 0.45, 3: 0.22, 2: 0.12, 1: 0.06}
const POWERUP_TYPES: Array[String] = ["MULTI_SHOT", "SHIELD", "LASER"]
const TIER_STATS = {
	1: {"name": "Tung Tung Sahur", "scale": 0.5, "gravity": 950.0, "bounce": -728.0, "radius": 27.0},
	2: {"name": "Chimpanzini Bananini", "scale": 0.8, "gravity": 750.0, "bounce": -901.0, "radius": 43.0},
	3: {"name": "Bombardino Crocodillo", "scale": 1.2, "gravity": 550.0, "bounce": -1075.0, "radius": 65.0},
	4: {"name": "Brr Brr Patapim", "scale": 1.8, "gravity": 400.0, "bounce": -945.0, "radius": 97.0}
}

const TIER_TEXTURES = {
	1: preload("res://assets/meme_tier1_tungtung.png"),
	2: preload("res://assets/meme_tier2_chimpanzini.png"),
	3: preload("res://assets/meme_tier3_bombardino.png"),
	4: preload("res://assets/meme_tier4_brrpatapim.png")
}

const CREATURE_TEXTURES = {
	"tungtung": preload("res://assets/meme_tier1_tungtung.png"),
	"chimpanzini": preload("res://assets/meme_tier2_chimpanzini.png"),
	"bombardino": preload("res://assets/meme_tier3_bombardino.png"),
	"brrpatapim": preload("res://assets/meme_tier4_brrpatapim.png"),
	"tralalero": preload("res://assets/meme_tralalero.png"),
	"cappuccino": preload("res://assets/meme_cappuccino.png"),
	"bombini": preload("res://assets/meme_bombini.png"),
	"boneca": preload("res://assets/meme_boneca.png"),
	"burbaloni": preload("res://assets/meme_burbaloni.png"),
	"frigo": preload("res://assets/meme_frigo.png"),
	"lirili": preload("res://assets/meme_lirili.png"),
	"orangutini": preload("res://assets/meme_orangutini.png"),
	"trippi": preload("res://assets/meme_trippi.png"),
	"udin": preload("res://assets/meme_udin.png")
}

const TIER_DEFAULT_CREATURE = {1: "tungtung", 2: "chimpanzini", 3: "bombardino", 4: "brrpatapim"}

const TIER_SPLIT_POOL = {
	1: ["tungtung", "trippi", "cappuccino", "burbaloni"],
	2: ["chimpanzini", "cappuccino", "boneca", "burbaloni", "orangutini"],
	3: ["bombardino", "bombini", "tralalero", "frigo", "orangutini"]
}

func _ready() -> void:
	if rock_scene == null:
		rock_scene = load("res://scenes/brainrot_rock.tscn")
	var parent_node = get_parent()
	if parent_node != null and "current_run_id" in parent_node:
		if run_id != 0 and run_id != parent_node.current_run_id:
			queue_free()
			return
		elif run_id == 0:
			run_id = parent_node.current_run_id
	if creature_id == "" and TIER_DEFAULT_CREATURE.has(rock_tier):
		creature_id = str(TIER_DEFAULT_CREATURE[rock_tier])
	add_to_group("Enemies")
	current_hp = max_hp
	apply_tier_config()
	update_ui()
	
	if velocity.x == 0:
		velocity.x = [-140.0, 140.0].pick_random()
	if is_inside_tree() and creature_id != "":
		var sm := AudioSystem.get_instance(self)
		if sm:
			sm.play_creature_voice(creature_id, "spawn")
			if global_position.y < 120.0:
				sm.play_rock_fall(rock_tier, global_position.x)
				_fall_sfx_played = true

func apply_tier_config() -> void:
	if TIER_STATS.has(rock_tier):
		var conf = TIER_STATS[rock_tier]
		fall_gravity = conf["gravity"]
		bounce_force = conf["bounce"] * bounce_multiplier
		radius = conf["radius"]
		
		# Gán texture riêng theo creature_id (14 nhân vật Brainrot) hoặc fallback theo Tier
		var chosen_tex: Texture2D = null
		if creature_id != "" and CREATURE_TEXTURES.has(creature_id):
			chosen_tex = CREATURE_TEXTURES[creature_id]
		elif TIER_TEXTURES.has(rock_tier):
			chosen_tex = TIER_TEXTURES[rock_tier]
		if sprite and chosen_tex != null:
			sprite.texture = chosen_tex
			if chosen_tex.get_width() > 0:
				base_sprite_scale = Vector2(128.0 / chosen_tex.get_width(), 128.0 / chosen_tex.get_height())
				sprite.scale = base_sprite_scale
		
		# Scale cụm visual độc lập để không ảnh hưởng Area2D gốc
		if visual_container:
			visual_container.scale = Vector2(conf["scale"], conf["scale"])
			
		if collision_shape and collision_shape.shape is CircleShape2D:
			collision_shape.shape = collision_shape.shape.duplicate() # Độc lập tài nguyên
			(collision_shape.shape as CircleShape2D).radius = radius

func _physics_process(delta: float) -> void:
	var screen = get_viewport_rect().size
	var ground_y = screen.y - 100.0
	
	velocity.y += fall_gravity * delta
	global_position += velocity * delta
	
	# Xoay nhẹ sprite khi bay
	if sprite:
		sprite.rotation += (velocity.x * 0.008) * delta
	
	# Âm thanh gió rơi khi quái bắt đầu lao xuống đất
	if velocity.y > 380.0 and not _fall_sfx_played and global_position.y < ground_y - 180.0:
		_fall_sfx_played = true
		var sm_fall := AudioSystem.get_instance(self)
		if sm_fall: sm_fall.play_rock_fall(rock_tier, global_position.x)

	# Đập trần phản xạ xuống nếu nảy quá cao
	var ceiling_y = 65.0
	if global_position.y - radius <= ceiling_y and velocity.y < 0:
		global_position.y = ceiling_y + radius
		velocity.y = abs(velocity.y) * 0.75
		var sm_ceil := AudioSystem.get_instance(self)
		if sm_ceil: sm_ceil.play_rock_bounce(maxi(1, rock_tier - 1), global_position.x)

	# Đập sàn: phát âm chạm đất nặng + âm nảy lên đàn hồi
	if global_position.y >= ground_y:
		global_position.y = ground_y
		velocity.y = bounce_force
		_fall_sfx_played = false
		_trigger_bounce_juice()
		var sm := AudioSystem.get_instance(self)
		if sm:
			sm.play_rock_land(rock_tier, global_position.x)
			sm.play_rock_bounce(rock_tier, global_position.x)

	if sprite:
		sprite.modulate = sprite.modulate.lerp(Color.WHITE, minf(1.0, delta * 12.0))
		
	# Đập tường phản xạ lại
	if global_position.x - radius <= 0:
		global_position.x = radius
		velocity.x = abs(velocity.x)
		var sm_wl := AudioSystem.get_instance(self)
		if sm_wl: sm_wl.play_rock_bounce(maxi(1, rock_tier - 1), global_position.x)
	elif global_position.x + radius >= screen.x:
		global_position.x = screen.x - radius
		velocity.x = -abs(velocity.x)
		var sm_wr := AudioSystem.get_instance(self)
		if sm_wr: sm_wr.play_rock_bounce(maxi(1, rock_tier - 1), global_position.x)

func trigger_collision_voice(action: String = "hit") -> void:
	if creature_id == "":
		return
	var sm := AudioSystem.get_instance(self)
	if sm:
		sm.play_creature_voice(creature_id, action)

func _trigger_bounce_juice() -> void:
	if not sprite:
		return
	var tween = create_tween()
	tween.tween_property(sprite, "scale", base_sprite_scale * Vector2(1.35, 0.65), 0.05)
	tween.tween_property(sprite, "scale", base_sprite_scale, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func take_damage(amount: int) -> void:
	current_hp -= amount
	update_ui()
	var sm := AudioSystem.get_instance(self)
	if sm and current_hp > 0:
		sm.play_hit(mini(12, max_hp - current_hp), global_position.x)
		trigger_collision_voice("hit")
	
	if sprite:
		var tween = create_tween()
		tween.tween_property(sprite, "scale", base_sprite_scale * 1.15, 0.03)
		tween.tween_property(sprite, "scale", base_sprite_scale, 0.03)
		
	if current_hp <= 0:
		destroy_and_split()

func update_ui() -> void:
	if hp_label:
		hp_label.text = str(max(0, current_hp))

func destroy_and_split() -> void:
	var sm := AudioSystem.get_instance(self)
	if sm:
		sm.play_rock_pop(rock_tier, global_position.x)
		if creature_id != "": sm.play_creature_voice(creature_id, "pop")
	# Phân tách thành 2 quái cấp thấp hơn nếu Tier > 1 và allow_split == true
	var parent_node = get_parent()
	var can_split = allow_split and rock_tier > 1 and rock_scene != null
	if parent_node != null and "current_run_id" in parent_node:
		if run_id != 0 and run_id != parent_node.current_run_id:
			can_split = false

	if can_split:
		var next_tier = rock_tier - 1
		var split_hp = max(1, int(max_hp * 0.55))
		
		var split_idx := 0
		for dir in [-1.0, 1.0]:
			var new_rock = rock_scene.instantiate() as BrainrotRock
			new_rock.rock_tier = next_tier
			if creature_id != "" and TIER_SPLIT_POOL.has(next_tier):
				var pool: Array = TIER_SPLIT_POOL[next_tier]
				new_rock.creature_id = str(pool[(absi(creature_id.hash()) + split_idx) % pool.size()])
			split_idx += 1
			new_rock.max_hp = split_hp
			new_rock.rock_scene = rock_scene
			new_rock.loot_coin_scene = loot_coin_scene
			new_rock.power_up_scene = power_up_scene
			new_rock.run_id = run_id
			new_rock.bounce_multiplier = bounce_multiplier
			new_rock.allow_split = allow_split
			new_rock.global_position = global_position
			new_rock.velocity = Vector2(dir * 160.0, -280.0)
			
			if parent_node != null:
				parent_node.call_deferred("add_child", new_rock)
			
	_drop_loot()
	queue_free()

func compute_coin_drop(parent_node: Node = null) -> int:
	var requested := custom_loot_coins
	if requested < 0:
		requested = 1 if randf() < float(COIN_DROP_CHANCES.get(rock_tier, 0.25)) else 0
	if requested > 0 and parent_node != null and parent_node.has_method("claim_wave_coin_drop"):
		return parent_node.claim_wave_coin_drop(requested)
	return requested

func _drop_loot() -> void:
	var parent_node = get_parent()
	if parent_node == null:
		return
		
	# Rơi tiền vàng (tỉ lệ thấp hơn & giới hạn < 5 xu / wave)
	if loot_coin_scene != null:
		var count := compute_coin_drop(parent_node)
		for i in range(count):
			var coin = loot_coin_scene.instantiate()
			coin.global_position = global_position + Vector2(randf_range(-15, 15), randf_range(-15, 15))
			parent_node.call_deferred("add_child", coin)
			
	# Rơi ngọc nâng cấp (mỗi phép tối đa 1 lần / trận, giảm tỉ lệ rơi)
	var pup_scene = power_up_scene
	if pup_scene == null:
		pup_scene = load("res://scenes/power_up.tscn")
	var chosen_type := compute_powerup_drop(parent_node)
	if chosen_type != "" and pup_scene != null:
		var pup = pup_scene.instantiate()
		if pup.has_method("init_type"):
			pup.init_type(chosen_type)
		elif "type" in pup:
			pup.type = chosen_type
		pup.global_position = global_position + Vector2(randf_range(-12, 12), randf_range(-12, 12))
		parent_node.call_deferred("add_child", pup)

func compute_powerup_drop(parent_node: Node = null) -> String:
	var chance := float(POWERUP_DROP_CHANCES.get(rock_tier, 0.08))
	if randf() >= chance:
		return ""
	if parent_node != null and parent_node.has_method("claim_powerup_drop_type"):
		return parent_node.claim_powerup_drop_type(POWERUP_TYPES)
	return POWERUP_TYPES[randi() % POWERUP_TYPES.size()]
