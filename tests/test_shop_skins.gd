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
	var pl := m.get_node_or_null("PlayerCannon")
	if pl: pl._ready()
	m._ready()
	return m

func _cleanup(m: Node, files: Array[String]) -> void:
	if m:
		m.free()
	for f in files:
		var abs_p := ProjectSettings.globalize_path(f)
		if FileAccess.file_exists(abs_p):
			DirAccess.remove_absolute(abs_p)

func test_home_buttons_renamed_and_arcade_removed() -> String:
	var save_file := "user://test_home_rename.cfg"
	var audio_file := "user://test_home_rename_audio.cfg"
	var store := _make_store(save_file)
	store.unlocked_level = 7
	store.selected_level = 7
	var m := _mount_main(store, audio_file)
	var vbox := m.get_node_or_null("CanvasLayer/UI/HomePanel/VBoxContainer")
	if vbox == null:
		_cleanup(m, [save_file, audio_file])
		return "Missing HomePanel/VBoxContainer"
	if vbox.get_node_or_null("ArcadeButton") != null:
		_cleanup(m, [save_file, audio_file])
		return "ArcadeButton must be removed from HomePanel"
	var play_btn := vbox.get_node_or_null("PlayButton") as Button
	var map_btn := vbox.get_node_or_null("MapButton") as Button
	var shop_btn := vbox.get_node_or_null("UpgradeButton") as Button
	if play_btn == null or not play_btn.text.to_upper().contains("PLAY") or play_btn.text.contains("MÀN"):
		var pt := play_btn.text if play_btn else "null"
		_cleanup(m, [save_file, audio_file])
		return "PlayButton must display PLAY (not 'Chơi màn X'), got: " + pt
	if map_btn == null or not map_btn.text.to_upper().contains("LEVEL") or map_btn.text.contains("BẢN ĐỒ"):
		var mt := map_btn.text if map_btn else "null"
		_cleanup(m, [save_file, audio_file])
		return "MapButton must display LEVEL (not 'Bản đồ 20 màn'), got: " + mt
	if shop_btn == null or not shop_btn.text.to_upper().contains("SHOP") or shop_btn.text.contains("NÂNG CẤP"):
		var st := shop_btn.text if shop_btn else "null"
		_cleanup(m, [save_file, audio_file])
		return "UpgradeButton must display SHOP (not 'Nâng cấp pháo'), got: " + st
	var map_panel = m.get_node_or_null("CanvasLayer/UI/LevelMapPanel")
	if map_panel:
		map_panel.open_map(store)
		if map_panel.find_child("PreviewArcadeButton", true, false) != null:
			_cleanup(m, [save_file, audio_file])
			return "PreviewArcadeButton must be removed from LevelMapPanel"
	_cleanup(m, [save_file, audio_file])
	return ""

func test_diamond_topup_and_premium_skin_purchase_rules() -> String:
	var save_file := "user://test_skins_wallet.cfg"
	var store := _make_store(save_file)
	if not ("diamonds" in store) or not store.has_method("purchase_topup_pack") or not store.has_method("buy_skin"):
		_cleanup(null, [save_file])
		return "UpgradeStore must support diamonds, purchase_topup_pack(), and buy_skin()"
	# Rich in coins, 0 diamonds: can buy coin skin, MUST NOT buy diamond VIP skin
	store.coins = 5000
	store.diamonds = 0
	if store.buy_skin("cyber_plasma"):
		_cleanup(null, [save_file])
		return "Diamond-only VIP skin 'cyber_plasma' must NOT be purchasable without diamonds (even with 5000 coins)"
	if not store.buy_skin("gold_tung"):
		_cleanup(null, [save_file])
		return "Coin skin 'gold_tung' must be purchasable with sufficient coins"
	if store.equipped_skin != "gold_tung":
		_cleanup(null, [save_file])
		return "Buying a skin must auto-equip it"
	# Top up VND -> Diamonds (pack_popular = 49.000d -> 130 diamonds)
	if not store.purchase_topup_pack("pack_popular"):
		_cleanup(null, [save_file])
		return "purchase_topup_pack('pack_popular') must succeed and convert VND to diamonds"
	if store.diamonds != 130 or store.total_topup_vnd != 49000:
		_cleanup(null, [save_file])
		return "pack_popular must award 130 diamonds and record 49000 VND, got d=%d vnd=%d" % [store.diamonds, store.total_topup_vnd]
	if not store.buy_skin("cyber_plasma"):
		_cleanup(null, [save_file])
		return "cyber_plasma (80 diamonds) must be purchasable after topping up 130 diamonds"
	if store.diamonds != 50 or store.equipped_skin != "cyber_plasma":
		_cleanup(null, [save_file])
		return "Expected 50 diamonds remaining and equipped_skin='cyber_plasma'"
	# Persistence reload check
	var store2 := _make_store(save_file)
	store2.load_data()
	if store2.diamonds != 50 or store2.total_topup_vnd != 49000 or not store2.is_skin_owned("cyber_plasma") or store2.equipped_skin != "cyber_plasma":
		_cleanup(null, [save_file])
		return "Diamonds, topup VND, owned skins, and equipped skin must persist across reload"
	_cleanup(null, [save_file])
	return ""

func test_shop_tabs_and_live_cannon_skin_application() -> String:
	var save_file := "user://test_shop_ui_skins.cfg"
	var audio_file := "user://test_shop_ui_skins_audio.cfg"
	var store := _make_store(save_file)
	var m := _mount_main(store, audio_file)
	var shop = m.get_node_or_null("CanvasLayer/UI/UpgradeShopPanel")
	if shop == null or not shop.has_method("set_active_tab"):
		_cleanup(m, [save_file, audio_file])
		return "UpgradeShopPanel must expose set_active_tab() for Upgrades / Skins / TopUp tabs"
	m._on_upgrade_pressed()
	shop.set_active_tab("skins")
	if not shop.skins_container.visible or shop.upgrades_container.visible:
		_cleanup(m, [save_file, audio_file])
		return "Selecting 'skins' tab must show skins_container and hide upgrades_container"
	shop.set_active_tab("topup")
	if not shop.topup_container.visible or shop.skins_container.visible:
		_cleanup(m, [save_file, audio_file])
		return "Selecting 'topup' tab must show topup_container and hide skins_container"
	# Top up and buy VIP skin, verify live material on PlayerCannon
	store.purchase_topup_pack("pack_king")
	store.buy_skin("galaxy_brainrot")
	m._on_store_updated()
	if not m.player.has_method("apply_skin") or m.player.current_skin_id != "galaxy_brainrot":
		_cleanup(m, [save_file, audio_file])
		return "Equipping a skin must update PlayerCannon.current_skin_id live"
	var bs := m.player.get_node_or_null("BodySprite") as CanvasItem
	if bs == null or bs.material == null:
		_cleanup(m, [save_file, audio_file])
		return "Non-classic VIP skin must apply visual ShaderMaterial to PlayerCannon.body_sprite"
	_cleanup(m, [save_file, audio_file])
	return ""
