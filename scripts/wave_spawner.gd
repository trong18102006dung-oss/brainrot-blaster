extends RefCounted
class_name WaveSpawner

static func spawn_wave(host: Node2D, rock_scene: PackedScene, wave: int, wave_cfg: WaveConfig, run_id: int, arcade_mode: bool) -> void:
	if rock_scene == null:
		return
	var screen: Vector2 = host.get_viewport_rect().size if host.is_inside_tree() else Vector2(720, 1280)
	if wave_cfg and wave_cfg.enemies.size() > 0:
		if wave_cfg.spawn_mode == 1:
			for i in range(wave_cfg.enemies.size()):
				if run_id != host.current_run_id or not host.is_inside_tree():
					return
				_spawn_from_cfg(host, rock_scene, wave_cfg.enemies[i], screen, run_id, arcade_mode)
				if i < wave_cfg.enemies.size() - 1:
					var wait_s := wave_cfg.sequence_interval * (0.75 if arcade_mode else 1.0)
					await host.get_tree().create_timer(wait_s, false).timeout
		else:
			for e_cfg in wave_cfg.enemies:
				_spawn_from_cfg(host, rock_scene, e_cfg, screen, run_id, arcade_mode)
	else:
		match wave:
			1: _spawn_raw(host, rock_scene, 3, 16, Vector2(screen.x * 0.5, -60.0), Vector2(100.0, 50.0), run_id)
			2:
				_spawn_raw(host, rock_scene, 3, 20, Vector2(screen.x * 0.3, -60.0), Vector2(-120.0, 50.0), run_id)
				_spawn_raw(host, rock_scene, 3, 20, Vector2(screen.x * 0.7, -60.0), Vector2(120.0, 50.0), run_id)
			3: _spawn_raw(host, rock_scene, 4, 40, Vector2(screen.x * 0.5, -80.0), Vector2(80.0, 40.0), run_id)

static func _spawn_from_cfg(host: Node, rock_scene: PackedScene, cfg: EnemyConfig, screen: Vector2, run_id: int, arcade_mode: bool) -> void:
	var rock := rock_scene.instantiate() as BrainrotRock
	rock.rock_tier = cfg.tier
	rock.max_hp = int(round(cfg.hp * (1.2 if arcade_mode else 1.0)))
	rock.global_position = Vector2(screen.x * cfg.x_ratio, -60.0)
	rock.velocity = Vector2(cfg.initial_vx, cfg.initial_vy)
	rock.bounce_multiplier = cfg.bounce_multiplier
	rock.allow_split = cfg.can_split
	rock.custom_loot_coins = cfg.custom_loot_coins
	rock.rock_scene = rock_scene
	rock.run_id = run_id
	host.add_child(rock)

static func _spawn_raw(host: Node, rock_scene: PackedScene, tier: int, hp: int, pos: Vector2, vel: Vector2, run_id: int) -> void:
	var rock := rock_scene.instantiate() as BrainrotRock
	rock.rock_tier = tier
	rock.max_hp = hp
	rock.global_position = pos
	rock.velocity = vel
	rock.rock_scene = rock_scene
	rock.run_id = run_id
	host.add_child(rock)
