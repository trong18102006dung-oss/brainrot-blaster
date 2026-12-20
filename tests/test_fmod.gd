extends RefCounted

func test_fmod_addon_installed_and_singleton_active() -> String:
	if not FileAccess.file_exists(ProjectSettings.globalize_path("res://addons/fmod/fmod.gdextension")):
		return "Missing res://addons/fmod/fmod.gdextension"
	if not FileAccess.file_exists(ProjectSettings.globalize_path("res://addons/fmod/plugin.cfg")):
		return "Missing res://addons/fmod/plugin.cfg"
	if not Engine.has_singleton("FmodServer"):
		return "FmodServer GDExtension singleton must be active in Godot 4.7.2"
	var banks_path: String = str(ProjectSettings.get_setting("Fmod/General/banks_path", ""))
	if banks_path != "res://fmod_banks/Desktop":
		return "Fmod/General/banks_path must be 'res://fmod_banks/Desktop', got: " + banks_path
	return ""

func test_fmod_bridge_event_paths_and_safe_fallback() -> String:
	if not ResourceLoader.exists("res://scripts/audio/fmod_bridge.gd"):
		return "Missing res://scripts/audio/fmod_bridge.gd"
	var bridge_scr: GDScript = load("res://scripts/audio/fmod_bridge.gd")
	var bridge = bridge_scr.new()
	var creatures := [
		"tungtung", "chimpanzini", "bombardino", "brrpatapim",
		"tralalero", "cappuccino", "bombini", "boneca",
		"burbaloni", "frigo", "lirili", "orangutini", "trippi", "udin"
	]
	for cid in creatures:
		var sp_path: String = bridge.get_creature_event_path(cid, "spawn")
		var pop_path: String = bridge.get_creature_event_path(cid, "pop")
		if sp_path != "event:/Creatures/" + cid:
			return "Expected spawn event path 'event:/Creatures/%s', got '%s'" % [cid, sp_path]
		if pop_path != "event:/Creatures/%s_pop" % cid:
			return "Expected pop event path 'event:/Creatures/%s_pop', got '%s'" % [cid, pop_path]
	if bridge.load_banks_from_dir("res://fmod_banks/__nonexistent__"):
		return "load_banks_from_dir must return false when Master.bank does not exist"
	if bridge.banks_loaded:
		return "banks_loaded must stay false when no .bank files were loaded"
	if bridge.play_creature_voice("tralalero", "spawn"):
		return "play_creature_voice must return false cleanly when banks are not loaded yet"
	bridge.sync_volumes(0.8, 0.3, 0.9, true)
	bridge.sync_volumes(0.8, 0.3, 0.9, false)
	return ""

func test_sound_manager_integrates_fmod_bridge() -> String:
	var sm := AudioSystem.new()
	sm.settings_path = "user://test_fmod_sm.cfg"
	sm._ready()
	if not ("fmod" in sm) or sm.get("fmod") == null:
		sm.free()
		return "AudioSystem must initialize fmod: FmodBridge"
	if not sm.has_method("play_creature_voice"):
		sm.free()
		return "AudioSystem must expose play_creature_voice(creature_id, action)"
	var fmod_bridge: Object = sm.get("fmod")
	if not bool(fmod_bridge.get("banks_loaded")):
		sm.free()
		return "FmodBridge must load real Master.bank + Master.strings.bank on _ready()"
	var fs: Object = Engine.get_singleton("FmodServer")
	var creatures := [
		"tungtung", "chimpanzini", "bombardino", "brrpatapim",
		"tralalero", "cappuccino", "bombini", "boneca",
		"burbaloni", "frigo", "lirili", "orangutini", "trippi", "udin"
	]
	for cid: String in creatures:
		var ev_path: String = "event:/Creatures/" + cid
		if not bool(fs.call("check_event_path", ev_path)):
			sm.free()
			return "Compiled Master.bank missing event: " + ev_path
	for bus_path: String in ["bus:/", "bus:/BGM", "bus:/SFX"]:
		if not bool(fs.call("check_bus_path", bus_path)):
			sm.free()
			return "Compiled Master.bank missing bus: " + bus_path
	for sub: String in ["Desktop", "Mobile"]:
		for bfile: String in ["Master.bank", "Master.strings.bank"]:
			var p: String = ProjectSettings.globalize_path("res://fmod_banks/%s/%s" % [sub, bfile])
			if not FileAccess.file_exists(p):
				sm.free()
				return "Missing compiled bank file: res://fmod_banks/%s/%s" % [sub, bfile]
	var played: bool = sm.call("play_creature_voice", "tralalero", "spawn")
	if not played:
		sm.free()
		return "play_creature_voice('tralalero', 'spawn') must return true with compiled Master.bank"
	sm.free()
	var abs_p := ProjectSettings.globalize_path("user://test_fmod_sm.cfg")
	if FileAccess.file_exists(abs_p):
		DirAccess.remove_absolute(abs_p)
	return ""

func test_creature_voice_triggers_on_collisions_and_pop_fallback() -> String:
	var sm := AudioSystem.new()
	sm.settings_path = "user://test_fmod_coll.cfg"
	sm._ready()
	var fs: Object = Engine.get_singleton("FmodServer")
	var sfx_bus: Object = fs.call("get_bus", "bus:/SFX")
	var sfx_bus_vol: float = float(sfx_bus.get("volume"))
	if sfx_bus_vol < 2.8:
		sm.free()
		return "FMOD bus:/SFX must double monster voice volume (>= 2.8 at default sfx=0.85), got: " + str(sfx_bus_vol)

	# 1. Pop action must fall back to base event:/Creatures/<id> when <id>_pop is absent
	if sm.fmod.COLLISION_VOICE_COOLDOWN_MS < 1100:
		sm.free()
		return "COLLISION_VOICE_COOLDOWN_MS must be >= 1100ms so collision voices play clearly without rushing, got %d" % sm.fmod.COLLISION_VOICE_COOLDOWN_MS
	if not sm.play_creature_voice("chimpanzini", "pop"):
		sm.free()
		return "play_creature_voice('chimpanzini', 'pop') must fall back to event:/Creatures/chimpanzini"
	# Immediate repeat within cooldown must be throttled
	if sm.play_creature_voice("chimpanzini", "hit"):
		sm.free()
		return "Rapid collision voice within cooldown must be throttled to prevent garbled overlap"

	# 2. Bullet hit collision (BrainrotRock.take_damage) must trigger creature voice
	sm.fmod.reset_voice_cooldown()
	var before_count: int = sm.fmod.voice_play_count
	var rock_scene: PackedScene = load("res://scenes/brainrot_rock.tscn")
	var rock := rock_scene.instantiate() as BrainrotRock
	rock.creature_id = "bombardino"
	rock.rock_tier = 2
	rock.max_hp = 20
	rock.current_hp = 20
	rock.allow_split = false
	rock.take_damage(1)
	if sm.fmod.voice_play_count != before_count + 1 or sm.fmod.last_played_event != "event:/Creatures/bombardino":
		rock.free()
		sm.free()
		return "Bullet hit take_damage must play creature voice, got count=%d ev=%s" % [sm.fmod.voice_play_count, sm.fmod.last_played_event]

	# 3. Ground/wall bounce collision helper must trigger creature voice
	sm.fmod.reset_voice_cooldown()
	before_count = sm.fmod.voice_play_count
	rock.trigger_collision_voice("bounce")
	if sm.fmod.voice_play_count != before_count + 1:
		rock.free()
		sm.free()
		return "Bounce collision must trigger creature voice"

	# 4. Destroy/pop collision must trigger creature voice via fallback
	sm.fmod.reset_voice_cooldown()
	before_count = sm.fmod.voice_play_count
	rock.destroy_and_split()
	if sm.fmod.voice_play_count != before_count + 1:
		rock.free()
		sm.free()
		return "destroy_and_split pop must trigger creature voice via fallback"
	rock.free()

	# 5. PlayerCannon hurt_box collision with Enemy must trigger creature voice
	var cannon_scene: PackedScene = load("res://scenes/player_cannon.tscn")
	var cannon := cannon_scene.instantiate() as PlayerCannon
	var rock2 := rock_scene.instantiate() as BrainrotRock
	rock2.creature_id = "tralalero"
	rock2.add_to_group("Enemies")
	sm.fmod.reset_voice_cooldown()
	before_count = sm.fmod.voice_play_count
	cannon._on_hurt_box_area_entered(rock2)
	if sm.fmod.voice_play_count != before_count + 1 or sm.fmod.last_played_event != "event:/Creatures/tralalero":
		rock2.free()
		cannon.free()
		sm.free()
		return "Player collision with BrainrotRock must trigger creature voice, got ev=" + sm.fmod.last_played_event
	rock2.free()
	cannon.free()
	sm.free()
	var abs_p := ProjectSettings.globalize_path("user://test_fmod_coll.cfg")
	if FileAccess.file_exists(abs_p):
		DirAccess.remove_absolute(abs_p)
	return ""

func test_spawn_voice_overrides_cooldown_and_never_mismatches() -> String:
	var sm := AudioSystem.new()
	sm.settings_path = "user://test_fmod_spawn_sync.cfg"
	sm._ready()
	# Previous creature pops -> sets cooldown
	if not sm.play_creature_voice("chimpanzini", "pop"):
		sm.free()
		return "Prior pop voice must succeed"
	# New creature spawns immediately -> MUST override cooldown and speak its exact full name
	if not sm.play_creature_voice("tralalero", "spawn"):
		sm.free()
		return "New creature spawn voice must override prior creature cooldown instead of being dropped"
	if sm.fmod.last_played_event != "event:/Creatures/tralalero":
		var got := str(sm.fmod.last_played_event)
		sm.free()
		return "Spawn voice must match newly spawned creature 'event:/Creatures/tralalero', got: " + got
	# Fallback creature_id derivation when rock spawns with empty creature_id
	var rock_scene: PackedScene = load("res://scenes/brainrot_rock.tscn")
	var rock := rock_scene.instantiate() as BrainrotRock
	rock.rock_tier = 4
	rock.creature_id = ""
	rock._ready()
	var derived := rock.creature_id
	rock.free()
	sm.free()
	var abs_p := ProjectSettings.globalize_path("user://test_fmod_spawn_sync.cfg")
	if FileAccess.file_exists(abs_p):
		DirAccess.remove_absolute(abs_p)
	if derived != "brrpatapim":
		return "Tier 4 rock with empty creature_id must auto-assign 'brrpatapim', got: " + derived
	return ""

func test_rock_fall_land_and_bounce_sfx_exist_and_trigger() -> String:
	var sm := AudioSystem.new()
	sm.settings_path = "user://test_fall_land_bounce.cfg"
	sm._ready()
	for key in ["fall", "land", "bounce"]:
		if not (sm.get_sfx_stream(key) is AudioStreamWAV):
			sm.free()
			return "AudioSystem missing AudioStreamWAV for '%s' SFX" % key
	if not sm.has_method("play_rock_fall") or not sm.has_method("play_rock_land") or not sm.has_method("play_rock_bounce"):
		sm.free()
		return "AudioSystem must expose play_rock_fall(), play_rock_land(), and play_rock_bounce()"
	sm.play_rock_fall(4, 360.0)
	if str(sm.get("last_sfx_key")) != "fall":
		var g1 := str(sm.get("last_sfx_key"))
		sm.free()
		return "play_rock_fall must play 'fall' SFX, got: " + g1
	sm.play_rock_land(4, 360.0)
	if str(sm.get("last_sfx_key")) != "land" or sm.haptic_trigger_count < 1:
		var g2 := str(sm.get("last_sfx_key"))
		sm.free()
		return "play_rock_land(4) must play 'land' SFX and trigger ground haptic, got key=" + g2
	sm.play_rock_bounce(4, 360.0)
	if str(sm.get("last_sfx_key")) != "bounce":
		var g3 := str(sm.get("last_sfx_key"))
		sm.free()
		return "play_rock_bounce must play 'bounce' SFX, got: " + g3
	sm.free()
	var abs_p := ProjectSettings.globalize_path("user://test_fall_land_bounce.cfg")
	if FileAccess.file_exists(abs_p):
		DirAccess.remove_absolute(abs_p)
	return ""
