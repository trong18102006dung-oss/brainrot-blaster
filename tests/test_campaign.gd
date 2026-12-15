extends RefCounted

func _make_store(save_file: String) -> UpgradeStore:
	var store := UpgradeStore.new()
	store.save_path = save_file
	return store

func _mount_main(store: UpgradeStore, audio_file: String) -> Node:
	var m: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var sm := AudioSystem.new()
	sm.name = "SoundManager"
	sm.settings_path = audio_file
	m.add_child(sm)
	sm._ready()
	m.upgrade_store = store
	m._ready()
	return m

func _cleanup(m: Node, files: Array[String]) -> void:
	if m:
		m.free()
	for f in files:
		var abs_p := ProjectSettings.globalize_path(f)
		if FileAccess.file_exists(abs_p):
			DirAccess.remove_absolute(abs_p)

func test_14_levels_waves_descending_size_and_hp_formula() -> String:
	if LevelCatalog.TOTAL_LEVELS != 14:
		return "LevelCatalog.TOTAL_LEVELS must equal 14, got %d" % LevelCatalog.TOTAL_LEVELS
	for extra in range(15, 21):
		if ResourceLoader.exists("res://data/levels/level_%d.tres" % extra):
			return "Obsolete level_%d.tres must be removed (only 14 levels allowed)" % extra
	var expected_order := [
		"tungtung", "trippi", "burbaloni",
		"cappuccino", "boneca", "chimpanzini", "orangutini",
		"tralalero", "bombini", "frigo", "bombardino",
		"lirili", "udin", "brrpatapim"
	]
	var prev_hp := 0
	for i in range(1, 15):
		var cfg := LevelCatalog.load_level(i)
		if cfg == null:
			return "Missing or invalid level_%d.tres" % i
		if cfg.level_id != i or cfg.level_name.strip_edges() == "":
			return "Level %d must have level_id=%d and non-empty level_name" % [i, i]
		if cfg.waves.size() != i:
			return "Level %d must have exactly %d waves, got %d" % [i, i, cfg.waves.size()]
		var prev_wave_hp := 999999
		var prev_wave_tier := 99
		for wi in range(i):
			var w := cfg.waves[wi]
			if w.enemies.size() != 1:
				return "Level %d Wave %d must have exactly 1 creature, got %d" % [i, wi + 1, w.enemies.size()]
			var stt := i - wi # Biggest first: Lv i Wave 1 -> stt=i ... Wave i -> stt=1
			var e := w.enemies[0]
			var expect_hp := stt * 10
			if e.hp != expect_hp:
				return "Level %d Wave %d (stt=%d) HP must be %d, got %d" % [i, wi + 1, stt, expect_hp, e.hp]
			if e.creature_id != expected_order[stt - 1]:
				return "Level %d Wave %d (stt=%d) must be '%s', got '%s'" % [i, wi + 1, stt, expected_order[stt - 1], e.creature_id]
			if e.hp >= prev_wave_hp or e.tier > prev_wave_tier:
				return "Level %d Wave %d must spawn biggest-to-smallest (hp=%d prev=%d, tier=%d prev=%d)" % [i, wi + 1, e.hp, prev_wave_hp, e.tier, prev_wave_tier]
			prev_wave_hp = e.hp
			prev_wave_tier = e.tier
		var total_hp := LevelCatalog.compute_level_total_hp(cfg)
		var expect_total := 5 * i * (i + 1)
		if total_hp != expect_total or total_hp <= prev_hp:
			return "Level %d total_hp must equal %d, got %d" % [i, expect_total, total_hp]
		prev_hp = total_hp
		var expect_boss := (i == 3 or i == 7 or i == 11 or i == 14)
		if LevelCatalog.is_boss_level(i) != expect_boss:
			return "Level %d boss flag mismatch" % i
	return ""

func test_campaign_unlock_stars_and_persistence() -> String:
	var save_file := "user://test_campaign_store.cfg"
	var store := _make_store(save_file)
	if not ("unlocked_level" in store) or not store.has_method("complete_level") or not store.has_method("get_level_stars"):
		_cleanup(null, [save_file])
		return "UpgradeStore must support unlocked_level, complete_level(), and get_level_stars()"
	if store.unlocked_level != 1 or store.get_level_stars(1) != 0:
		_cleanup(null, [save_file])
		return "Fresh store must start at unlocked_level=1 with 0 stars"
	store.complete_level(1, 2)
	if store.unlocked_level != 2 or store.get_level_stars(1) != 2:
		_cleanup(null, [save_file])
		return "Completing Lv1 with 2 stars must unlock Lv2 and record 2 stars"
	store.complete_level(1, 1)
	if store.get_level_stars(1) != 2:
		_cleanup(null, [save_file])
		return "Lower star replay must never overwrite higher best star count"
	store.complete_level(1, 3)
	store.complete_level(14, 3)
	if store.unlocked_level != 14 or store.get_total_stars() != 6:
		_cleanup(null, [save_file])
		return "unlocked_level must clamp at 14 and total stars must equal 6"
	var store2 := _make_store(save_file)
	store2.load_data()
	if store2.unlocked_level != 14 or store2.get_level_stars(1) != 3 or store2.get_level_stars(14) != 3:
		_cleanup(null, [save_file])
		return "Campaign unlock & star progress must persist across save/load"
	_cleanup(null, [save_file])
	return ""

func test_candy_crush_level_map_nodes_and_selection() -> String:
	var save_file := "user://test_campaign_map.cfg"
	var audio_file := "user://test_campaign_map_audio.cfg"
	var store := _make_store(save_file)
	if not store.has_method("complete_level"):
		_cleanup(null, [save_file, audio_file])
		return "UpgradeStore missing complete_level() required for Saga Map test"
	store.complete_level(1, 3)
	store.complete_level(2, 2)
	var m := _mount_main(store, audio_file)
	var map_btn := m.get_node_or_null("CanvasLayer/UI/HomePanel/VBoxContainer/MapButton") as BaseButton
	var map_panel := m.get_node_or_null("CanvasLayer/UI/LevelMapPanel") as Control
	if map_btn == null or map_panel == null or not m.has_method("_on_map_pressed"):
		_cleanup(m, [save_file, audio_file])
		return "Main must include HomePanel MapButton, LevelMapPanel, and _on_map_pressed()"
	m._on_map_pressed()
	if not map_panel.visible or m.home_panel.visible:
		_cleanup(m, [save_file, audio_file])
		return "Opening Saga Map must show LevelMapPanel and hide HomePanel"
	var nodes: Array[Control] = []
	for i in range(1, 15):
		var btn := map_panel.get_level_button(i) as Control
		if btn == null:
			_cleanup(m, [save_file, audio_file])
			return "LevelMapPanel must render 14 level buttons (missing Level %d)" % i
		nodes.append(btn)
	if nodes[0].position.y <= nodes[13].position.y:
		_cleanup(m, [save_file, audio_file])
		return "Candy Crush Saga Map must climb bottom-to-top (Lv1.y > Lv14.y)"
	var min_x := 99999.0
	var max_x := -99999.0
	for n in nodes:
		min_x = minf(min_x, n.position.x)
		max_x = maxf(max_x, n.position.x)
	if (max_x - min_x) < 180.0:
		_cleanup(m, [save_file, audio_file])
		return "Saga Map nodes must wind horizontally in an S-curve (spread >= 180px), got %.1f" % (max_x - min_x)
	map_panel.select_level_node(4)
	if map_panel.preview_card.visible:
		_cleanup(m, [save_file, audio_file])
		return "Tapping locked Level 4 must not open play preview card"
	map_panel.select_level_node(2)
	if not map_panel.preview_card.visible or map_panel.preview_level_id != 2:
		_cleanup(m, [save_file, audio_file])
		return "Tapping unlocked Level 2 must open preview card for Level 2"
	map_panel.confirm_play_selected()
	if m.current_level_id != 2 or m.current_level == null or m.current_level.level_id != 2:
		_cleanup(m, [save_file, audio_file])
		return "Confirming play on Level 2 must start Level 2 config"
	if map_panel.visible or not m.top_bar.visible:
		_cleanup(m, [save_file, audio_file])
		return "Starting level from map must hide LevelMapPanel and show TopBar"
	_cleanup(m, [save_file, audio_file])
	return ""

func test_victory_unlocks_next_level_and_next_button_advances() -> String:
	var save_file := "user://test_campaign_victory.cfg"
	var audio_file := "user://test_campaign_victory_audio.cfg"
	var store := _make_store(save_file)
	var m := _mount_main(store, audio_file)
	if not m.has_method("select_and_start_level") or not m.has_method("_finalize_level_victory"):
		_cleanup(m, [save_file, audio_file])
		return "Main must expose select_and_start_level() and _finalize_level_victory()"
	m.select_and_start_level(1)
	m.has_revived_this_run = false
	m._finalize_level_victory()
	if store.unlocked_level != 2 or store.get_level_stars(1) != 3:
		_cleanup(m, [save_file, audio_file])
		return "Clean victory on Lv1 must unlock Lv2 and award 3 stars"
	m._on_next_level_pressed()
	if m.current_level_id != 2 or m.current_level == null or m.current_level.level_id != 2:
		_cleanup(m, [save_file, audio_file])
		return "Victory NextButton must advance directly to Level 2"
	if not m.wave_label.text.contains("M2") and not m.wave_label.text.contains("Màn 2") and not m.wave_label.text.contains("Lv.2"):
		var wt: String = str(m.wave_label.text)
		_cleanup(m, [save_file, audio_file])
		return "TopBar WaveLabel must display current level indicator, got: " + wt
	_cleanup(m, [save_file, audio_file])
	return ""

func test_level1_is_1_wave_interactive_tutorial() -> String:
	var save_file := "user://test_lv1_tut.cfg"
	var audio_file := "user://test_lv1_tut_audio.cfg"
	var store := _make_store(save_file)
	var m := _mount_main(store, audio_file)
	var tut = m.get_node_or_null("CanvasLayer/UI/TutorialOverlay")
	if tut == null or not tut.has_method("track_player"):
		_cleanup(m, [save_file, audio_file])
		return "Main must include CanvasLayer/UI/TutorialOverlay with track_player()"
	m.select_and_start_level(1)
	if m.total_waves != 1:
		var tw: int = m.total_waves
		_cleanup(m, [save_file, audio_file])
		return "Level 1 must have total_waves == 1, got %d" % tw
	if not tut.visible or tut.current_step != 0:
		_cleanup(m, [save_file, audio_file])
		return "Starting Level 1 must show TutorialOverlay at step 0 (drag to move)"
	tut.track_player(m.player.global_position.x + 85.0)
	if tut.current_step != 1:
		_cleanup(m, [save_file, audio_file])
		return "Moving cannon >= 55px must advance tutorial from step 0 to step 1"
	m.add_coins(1)
	if tut.current_step < 2:
		_cleanup(m, [save_file, audio_file])
		return "Collecting coin in Level 1 must advance tutorial past step 1"
	m.select_and_start_level(2)
	if tut.visible:
		_cleanup(m, [save_file, audio_file])
		return "TutorialOverlay must be hidden on Level 2+"
	_cleanup(m, [save_file, audio_file])
	return ""

func test_all_14_brainrot_creatures_loaded_and_assigned() -> String:
	var expected := [
		"tungtung", "chimpanzini", "bombardino", "brrpatapim",
		"tralalero", "cappuccino", "bombini", "boneca",
		"burbaloni", "frigo", "lirili", "orangutini", "trippi", "udin"
	]
	var rock_scr: GDScript = load("res://scripts/brainrot_rock.gd")
	var dict_v: Variant = rock_scr.get_script_constant_map().get("CREATURE_TEXTURES", null)
	if not (dict_v is Dictionary):
		return "BrainrotRock must define CREATURE_TEXTURES dictionary for all 14 creatures"
	var dict: Dictionary = dict_v
	for cid in expected:
		if not dict.has(cid) or dict[cid] == null:
			return "Missing or null BrainrotRock.CREATURE_TEXTURES entry for: " + cid
	var rock := (load("res://scenes/brainrot_rock.tscn") as PackedScene).instantiate() as BrainrotRock
	rock.rock_tier = 3
	rock.set("creature_id", "tralalero")
	rock._ready()
	var sp := rock.get_node("Visual/Sprite2D") as Sprite2D
	if sp.texture != dict["tralalero"]:
		rock.free()
		return "BrainrotRock with creature_id='tralalero' must assign tralalero texture"
	rock.free()
	var used: Dictionary = {}
	for i in range(1, 15):
		var cfg := LevelCatalog.load_level(i)
		for w in cfg.waves:
			for e in w.enemies:
				if "creature_id" in e and str(e.creature_id) != "":
					used[str(e.creature_id)] = true
	for cid in expected:
		if not used.has(cid):
			return "Creature '%s' is not placed in any of the 14 levels" % cid
	return ""

func test_wave_titles_show_only_wave_number() -> String:
	for i in range(1, 15):
		var cfg := LevelCatalog.load_level(i)
		for wi in range(cfg.waves.size()):
			var expect_t := "WAVE %d" % (wi + 1)
			if cfg.waves[wi].wave_title != expect_t:
				return "Level %d wave %d title must be '%s' without explanation, got '%s'" % [i, wi + 1, expect_t, cfg.waves[wi].wave_title]
	var save_file := "user://test_wave_title_clean.cfg"
	var audio_file := "user://test_wave_title_audio.cfg"
	var store := _make_store(save_file)
	var m := _mount_main(store, audio_file)
	var custom_cfg := LevelConfig.new()
	var w := WaveConfig.new()
	w.wave_title = "WAVE 1: VERBOSE SUBTITLE SHOULD BE IGNORED"
	custom_cfg.waves = [w]
	m.current_level = custom_cfg
	m.start_wave(1)
	if m.wave_announce_label.text != "WAVE 1":
		var got := str(m.wave_announce_label.text)
		_cleanup(m, [save_file, audio_file])
		return "wave_announce_label must show ONLY 'WAVE 1', got '%s'" % got
	_cleanup(m, [save_file, audio_file])
	return ""
