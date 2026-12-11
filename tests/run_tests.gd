extends SceneTree

func _init() -> void:
	print("=== Running Headless Unit Tests (Brainrot Blaster) ===")
	var passed: int = 0
	var failed: int = 0
	
	var test_files: Array[String] = [
		"res://tests/test_gameplay.gd",
		"res://tests/test_session.gd",
		"res://tests/test_audio.gd",
		"res://tests/test_progression.gd",
		"res://tests/test_ux.gd",
		"res://tests/test_campaign.gd",
		"res://tests/test_shop_skins.gd",
		"res://tests/test_fmod.gd"
	]
	
	for test_path in test_files:
		var script = load(test_path)
		if script == null:
			print("  [FAIL] Cannot load: ", test_path)
			failed += 1
			continue
		var instance = script.new()
		for method in instance.get_method_list():
			var m_name: String = method["name"]
			if m_name.begins_with("test_"):
				var err: String = instance.call(m_name)
				if err == "":
					print("  [PASS] ", test_path, " -> ", m_name)
					passed += 1
				else:
					print("  [FAIL] ", test_path, " -> ", m_name, ": ", err)
					failed += 1
		if instance is Object and not (instance is RefCounted):
			instance.free()
	
	print("=== Test Results: %d Passed, %d Failed ===" % [passed, failed])
	quit(0 if failed == 0 else 1)
