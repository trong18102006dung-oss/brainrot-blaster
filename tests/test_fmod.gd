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
