extends Node
## Main Scene Switcher (Mistbell Town <-> Firefly Trail <-> Boss/Field Break & Boost Battle),
## Global Steam-Deck Pause Overlay (`SteamPauseMenu`) & Automated Multi-Zone Capture Driver (`--capture-demo`)

var _active_scene: Node = null
var _pause_menu: SteamPauseMenu = null


func _ready() -> void:
	_pause_menu = SteamPauseMenu.new()
	_pause_menu.return_town_requested.connect(_load_town)
	_pause_menu.locale_changed.connect(_on_locale_changed)
	add_child(_pause_menu)

	var args := OS.get_cmdline_user_args()
	if "--capture-demo" in args:
		_run_capture_demo()
	else:
		_load_town()


func _clear_scene() -> void:
	if is_instance_valid(_active_scene):
		_active_scene.queue_free()
		_active_scene = null


func _on_locale_changed() -> void:
	if is_instance_valid(_active_scene) and _active_scene.has_method("_refresh_ui_texts"):
		_active_scene.call("_refresh_ui_texts")
	elif is_instance_valid(_active_scene) and _active_scene.has_method("_refresh_hud"):
		_active_scene.call("_refresh_hud")


func _load_town() -> void:
	_clear_scene()
	GameState.current_scene_id = "town"
	var town := MistbellTownScene.new()
	town.enter_boss_battle.connect(func(): _load_battle("boss_bell_spirit", "town"))
	town.enter_firefly_trail.connect(_load_trail)
	add_child(town)
	_active_scene = town


func _load_trail() -> void:
	_clear_scene()
	GameState.current_scene_id = "trail"
	var trail := FireflyTrailScene.new()
	trail.return_to_town.connect(_load_town)
	trail.enter_boss_sanctum.connect(func(): _load_battle("boss_bell_spirit", "trail"))
	trail.encounter_triggered.connect(func(eid: String): _load_battle(eid, "trail"))
	add_child(trail)
	for def_id in GameState.defeated_trail_enemies:
		trail.mark_enemy_defeated(def_id)
	_active_scene = trail


func _load_battle(enemy_id: String = "boss_bell_spirit", return_to: String = "town") -> void:
	_clear_scene()
	GameState.current_scene_id = "battle"
	GameState.active_enemy_id = enemy_id
	GameState.return_scene_after_battle = return_to
	var battle := BossSanctumBattleScene.new()
	battle.battle_finished.connect(_on_battle_finished)
	battle.return_to_town.connect(_load_town)
	add_child(battle)
	_active_scene = battle


func _on_battle_finished(_victory: bool, _enemy_id: String) -> void:
	if GameState.return_scene_after_battle == "trail":
		_load_trail()
	else:
		_load_town()


func _save_shot(filename: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var out_dir := ProjectSettings.globalize_path("res://../audit")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var full := out_dir.path_join(filename)
	img.save_png(full)
	print("CAPTURED: ", full)


func _run_capture_demo() -> void:
	var tag := "r3"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			tag = arg.substr(6)

	# 1. Capture Mistbell Town HD-2D Diorama (Animated 4-Hero Party + 3 Villager NPCs + Quest/Gold HUD)
	_load_town()
	for _i in range(22):
		await get_tree().process_frame
	_save_shot("godot_%s_mistbell_town.png" % tag)

	# 2. Capture Firefly Trail Overworld (Lantern Bamboo/Maple Forest + 30 Fireflies + Roaming Moss Wisp)
	_load_trail()
	for _i in range(6):
		await get_tree().process_frame
	if _active_scene is FireflyTrailScene:
		(_active_scene as FireflyTrailScene).setup_capture_pose()
	for _i in range(18):
		await get_tree().process_frame
	_save_shot("godot_%s_firefly_trail.png" % tag)

	# 3. Capture Boss Sanctum Battle during 3-Tier BP Boost + BREAK 36-Shard Explosion!
	_load_battle("boss_bell_spirit", "town")
	for _i in range(22):
		await get_tree().process_frame
	if _active_scene is BossSanctumBattleScene:
		(_active_scene as BossSanctumBattleScene).trigger_demo_break_showcase()
	for _i in range(12):
		await get_tree().process_frame
	_save_shot("godot_%s_boss_break.png" % tag)
	get_tree().quit(0)
