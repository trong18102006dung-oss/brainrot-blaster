extends RefCounted
class_name FmodBridge

const VOICE_COOLDOWN_MS: int = 600
const SPAWN_SAME_COOLDOWN_MS: int = 150
const COLLISION_VOICE_COOLDOWN_MS: int = 1400
const SFX_VOICE_GAIN: float = 3.50

var banks_loaded: bool = false
var loaded_banks: Array = []
var voice_play_count: int = 0
var last_played_event: String = ""
var _last_voice_ms: int = -10000
var _last_spawn_id: String = ""
var _last_spawn_ms: int = -10000
var _active_voice_inst: Object = null

func reset_voice_cooldown() -> void:
	_last_voice_ms = -10000
	_last_spawn_id = ""
	_last_spawn_ms = -10000

func _stop_active_voice() -> void:
	if _active_voice_inst != null and is_instance_valid(_active_voice_inst):
		if _active_voice_inst.has_method("stop"):
			_active_voice_inst.call("stop", 1) # FMOD_STUDIO_STOP_IMMEDIATE
		if _active_voice_inst.has_method("release"):
			_active_voice_inst.call("release")
	_active_voice_inst = null

func _server() -> Object:
	return Engine.get_singleton("FmodServer") if Engine.has_singleton("FmodServer") else null

func is_available() -> bool:
	return _server() != null

func get_default_banks_dir() -> String:
	var cfg_path: String = str(ProjectSettings.get_setting("Fmod/General/banks_path", ""))
	if OS.get_name() == "Android":
		return "res://fmod_banks/Mobile"
	return cfg_path if cfg_path != "" else "res://fmod_banks/Desktop"

func load_default_banks() -> bool:
	return load_banks_from_dir(get_default_banks_dir())

func load_banks_from_dir(banks_dir: String) -> bool:
	var fs := _server()
	if fs == null or banks_dir == "":
		banks_loaded = false
		return false
	var strings_p := "%s/Master.strings.bank" % banks_dir
	var master_p := "%s/Master.bank" % banks_dir
	if not FileAccess.file_exists(strings_p) or not FileAccess.file_exists(master_p):
		if OS.get_name() == "Android":
			print("[FmodBridge] Bank missing: strings=%s master=%s" % [str(FileAccess.file_exists(strings_p)), str(FileAccess.file_exists(master_p))])
		banks_loaded = false
		return false
	loaded_banks.clear()
	loaded_banks.append(fs.call("load_bank", strings_p, 0))
	loaded_banks.append(fs.call("load_bank", master_p, 0))
	var dir := DirAccess.open(banks_dir)
	if dir:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if not dir.current_is_dir() and fname.ends_with(".bank") and fname != "Master.bank" and fname != "Master.strings.bank":
				loaded_banks.append(fs.call("load_bank", "%s/%s" % [banks_dir, fname], 0))
			fname = dir.get_next()
	banks_loaded = true
	if OS.get_name() == "Android":
		print("[FmodBridge] Loaded %d banks from %s | sample_event=%s" % [loaded_banks.size(), banks_dir, str(fs.call("check_event_path", "event:/Creatures/chimpanzini"))])
	return true

func get_creature_event_path(creature_id: String, action: String = "spawn") -> String:
	if creature_id == "":
		return ""
	return ("event:/Creatures/%s_pop" % creature_id) if action == "pop" else ("event:/Creatures/%s" % creature_id)

func play_creature_voice(creature_id: String, action: String = "spawn") -> bool:
	var fs := _server()
	if fs == null or not banks_loaded or creature_id == "":
		return false
	var now_ms := Time.get_ticks_msec()
	if action == "spawn":
		# Always announce newly spawned creature's full name; only dedup identical creature within 150ms
		if creature_id == _last_spawn_id and (now_ms - _last_spawn_ms) < SPAWN_SAME_COOLDOWN_MS:
			return false
	else:
		var min_cd := COLLISION_VOICE_COOLDOWN_MS if (action == "hit" or action == "bounce") else VOICE_COOLDOWN_MS
		if (now_ms - _last_voice_ms) < min_cd:
			return false
	var ev_path := get_creature_event_path(creature_id, action)
	var base_path := "event:/Creatures/%s" % creature_id
	var resolved := ""
	if bool(fs.call("check_event_path", ev_path)):
		resolved = ev_path
	elif ev_path != base_path and bool(fs.call("check_event_path", base_path)):
		resolved = base_path
	if resolved != "":
		if action == "spawn":
			_stop_active_voice()
			_last_spawn_id = creature_id
			_last_spawn_ms = now_ms
		if fs.has_method("create_event_instance"):
			var inst: Object = fs.call("create_event_instance", resolved)
			if inst != null:
				inst.call("start")
				_active_voice_inst = inst
			else:
				fs.call("play_one_shot", resolved)
		else:
			fs.call("play_one_shot", resolved)
		_last_voice_ms = now_ms
		voice_play_count += 1
		last_played_event = resolved
		if OS.get_name() == "Android":
			print("[FmodBridge] Play ", action, " -> ", resolved)
		return true
	if bool(fs.call("check_event_path", "event:/Creatures/Voice")):
		fs.call("play_one_shot_with_params", "event:/Creatures/Voice", {"creature": creature_id})
		_last_voice_ms = now_ms
		voice_play_count += 1
		last_played_event = "event:/Creatures/Voice"
		return true
	return false

func play_event(event_path: String) -> bool:
	var fs := _server()
	if fs == null or not banks_loaded or event_path == "":
		return false
	if bool(fs.call("check_event_path", event_path)):
		fs.call("play_one_shot", event_path)
		return true
	return false

func sync_volumes(master_vol: float, bgm_vol: float, sfx_vol: float, muted: bool) -> void:
	var fs := _server()
	if fs == null:
		return
	if muted:
		fs.call("mute_all_events")
	else:
		fs.call("unmute_all_events")
	if not banks_loaded:
		return
	_set_fmod_bus_vol(fs, "bus:/", clampf(master_vol, 0.0, 1.0))
	_set_fmod_bus_vol(fs, "bus:/BGM", clampf(bgm_vol, 0.0, 1.0))
	_set_fmod_bus_vol(fs, "bus:/SFX", clampf(sfx_vol * SFX_VOICE_GAIN, 0.0, 4.0))

func _set_fmod_bus_vol(fs: Object, bus_path: String, vol: float) -> void:
	if bool(fs.call("check_bus_path", bus_path)):
		var b: Object = fs.call("get_bus", bus_path)
		if b != null:
			b.set("volume", clampf(vol, 0.0, 4.0))
