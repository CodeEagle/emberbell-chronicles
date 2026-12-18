extends Node
## Main Scene & Complete Chapter 1 Story Orchestrator
## Title Diorama -> Opening Prologue Cutscene -> Mistbell Town (NPC Portraits/Shop/Teahouse Interior)
## <-> Firefly Trail (Campfire Banter/Roaming Spirits/Jade Bell Shard) <-> Shattered Bell Sanctum Boss
## -> True Ending Epilogue & Playable End Credits!

var _active_scene: Node = null
var _pause_menu: SteamPauseMenu = null
var _party_drawer: PartyStatusDrawer = null
var _cutscene_ui: CinematicCutsceneUI = null
var _is_capture_mode: bool = false


func _ready() -> void:
	_pause_menu = SteamPauseMenu.new()
	_pause_menu.return_town_requested.connect(_load_town)
	_pause_menu.locale_changed.connect(_on_locale_changed)
	add_child(_pause_menu)

	_party_drawer = PartyStatusDrawer.new()
	_party_drawer.set_hud_button_visible(false)
	add_child(_party_drawer)

	_cutscene_ui = CinematicCutsceneUI.new()
	_cutscene_ui.cutscene_finished.connect(_on_cutscene_finished)
	_cutscene_ui.credits_continue_roam.connect(_load_town)
	_cutscene_ui.credits_return_title.connect(_load_title)
	add_child(_cutscene_ui)

	var args := OS.get_cmdline_user_args()
	if "--capture-demo" in args:
		_is_capture_mode = true
		_run_capture_demo()
	else:
		_load_title()


func is_cutscene_playing() -> bool:
	return _cutscene_ui != null and _cutscene_ui.is_playing()


func _clear_scene() -> void:
	if is_instance_valid(_active_scene):
		_active_scene.queue_free()
		_active_scene = null
	if _party_drawer != null and _party_drawer.is_open():
		_party_drawer.close_drawer()


func _on_locale_changed() -> void:
	if _party_drawer != null:
		_party_drawer._refresh_ui_texts()
	if is_instance_valid(_active_scene) and _active_scene.has_method("_refresh_ui_texts"):
		_active_scene.call("_refresh_ui_texts")
	elif is_instance_valid(_active_scene) and _active_scene.has_method("_refresh_hud"):
		_active_scene.call("_refresh_hud")
	elif is_instance_valid(_active_scene) and _active_scene.has_method("refresh_ui"):
		_active_scene.call("refresh_ui")


func _load_title() -> void:
	_clear_scene()
	GameState.current_scene_id = "title"
	AdaptiveBGM.set_mood("title")
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(false)
	var title := TitleScreenScene.new()
	title.start_new_game.connect(func():
		GameState.reset_for_new_game()
		_load_town(true)
	)
	title.continue_game.connect(func():
		GameState.load_game()
		_load_town(false)
	)
	title.locale_toggled.connect(_on_locale_changed)
	add_child(title)
	_active_scene = title


func _load_town(play_prologue_if_unseen: bool = false) -> void:
	_clear_scene()
	GameState.current_scene_id = "town"
	AdaptiveBGM.set_mood("town")
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(true)
		_party_drawer.refresh()
	var town := MistbellTownScene.new()
	town.enter_boss_battle.connect(func(): _load_battle("boss_bell_spirit", "town"))
	town.enter_firefly_trail.connect(_load_trail)
	add_child(town)
	_active_scene = town

	if not _is_capture_mode and play_prologue_if_unseen and not GameState.has_flag("prologue_seen"):
		GameState.set_flag("prologue_seen", true)
		_start_cutscene("opening_prologue")


func _load_trail(post_sentinel_victory: bool = false) -> void:
	_clear_scene()
	GameState.current_scene_id = "trail"
	AdaptiveBGM.set_mood("trail")
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(true)
		_party_drawer.refresh()
	var trail := FireflyTrailScene.new()
	trail.return_to_town.connect(func(): _load_town(false))
	trail.enter_boss_sanctum.connect(func(): _load_battle("boss_bell_spirit", "trail"))
	trail.encounter_triggered.connect(func(eid: String): _load_battle(eid, "trail"))
	trail.campfire_banter_requested.connect(func():
		if not _is_capture_mode:
			_start_cutscene("campfire_banter")
	)
	add_child(trail)
	for def_id in GameState.defeated_trail_enemies:
		trail.mark_enemy_defeated(def_id)
	_active_scene = trail

	if not _is_capture_mode and post_sentinel_victory and not GameState.has_flag("sentinel_story_seen"):
		GameState.set_flag("sentinel_story_seen", true)
		_start_cutscene("sentinel_victory")


func _load_battle(enemy_id: String = "boss_bell_spirit", return_to: String = "town") -> void:
	_clear_scene()
	GameState.current_scene_id = "battle"
	GameState.active_enemy_id = enemy_id
	GameState.return_scene_after_battle = return_to
	AdaptiveBGM.set_mood("battle")
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(false)
	var battle := BossSanctumBattleScene.new()
	battle.battle_finished.connect(_on_battle_finished)
	battle.return_to_town.connect(func(): _load_town(false))
	battle.phase2_bark_requested.connect(func():
		if not _is_capture_mode and not GameState.has_flag("boss_p2_bark_seen"):
			GameState.set_flag("boss_p2_bark_seen", true)
			_cutscene_ui.play_cutscene("boss_phase2_bark")
	)
	add_child(battle)
	_active_scene = battle

	if not _is_capture_mode and enemy_id == "boss_bell_spirit" and not GameState.has_flag("boss_intro_seen"):
		GameState.set_flag("boss_intro_seen", true)
		_start_cutscene("boss_confrontation")


func _on_battle_finished(victory: bool, enemy_id: String) -> void:
	if victory and enemy_id == "boss_bell_spirit":
		_load_town(false)
		if not _is_capture_mode:
			_start_cutscene("ending_epilogue")
		return
	if GameState.return_scene_after_battle == "trail":
		_load_trail(victory and enemy_id == "stone_sentinel")
	else:
		_load_town(false)


func _start_cutscene(scene_key: String) -> void:
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(false)
	if is_instance_valid(_active_scene) and _active_scene.has_method("set_exploration_hud_visible"):
		_active_scene.call("set_exploration_hud_visible", false)
	_cutscene_ui.play_cutscene(scene_key)


func _on_cutscene_finished(scene_key: String) -> void:
	if scene_key == "ending_epilogue":
		_cutscene_ui.show_epilogue_credits()
		return
	var in_overworld := GameState.current_scene_id in ["town", "trail"]
	if _party_drawer != null:
		_party_drawer.set_hud_button_visible(in_overworld)
	if is_instance_valid(_active_scene) and _active_scene.has_method("set_exploration_hud_visible"):
		_active_scene.call("set_exploration_hud_visible", true)


func _save_shot(filename: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var out_dir := ProjectSettings.globalize_path("res://../audit")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var full := out_dir.path_join(filename)
	img.save_png(full)
	print("CAPTURED: ", full)


func _run_capture_demo() -> void:
	var tag := "r7"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			tag = arg.substr(6)

	# 1. Capture Diegetic Live-3D Title Screen Diorama
	_load_title()
	for _i in range(6):
		await get_tree().process_frame
	if _active_scene is TitleScreenScene:
		(_active_scene as TitleScreenScene).setup_capture_pose()
	for _i in range(18):
		await get_tree().process_frame
	_save_shot("godot_%s_title_screen.png" % tag)

	# 2. Capture Mistbell Town (Unique Straw-Hat Ferry Merchant + Teahouse Interior + Autumn Leaves!)
	_load_town(false)
	for _i in range(22):
		await get_tree().process_frame
	_save_shot("godot_%s_mistbell_town.png" % tag)

	# 3. Capture 2.35:1 Cinema Opening Prologue Cutscene with pure movie framing (ZERO HUD bleed!)
	_start_cutscene("opening_prologue")
	for _i in range(42):
		await get_tree().process_frame
	_save_shot("godot_%s_opening_cutscene.png" % tag)
	_cutscene_ui.skip_cutscene()

	# 4. Capture Firefly Trail Overworld (Campfire + Animated Spirits + Drifting Maple Leaves)
	_load_trail(false)
	for _i in range(6):
		await get_tree().process_frame
	if _active_scene is FireflyTrailScene:
		(_active_scene as FireflyTrailScene).setup_capture_pose()
	for _i in range(18):
		await get_tree().process_frame
	_save_shot("godot_%s_firefly_trail.png" % tag)

	# 5. Capture Boss Sanctum Battle during Lv.3 Boost + BREAK 3D VFX + 3D Floating Damage Number!
	_load_battle("boss_bell_spirit", "town")
	for _i in range(22):
		await get_tree().process_frame
	if _active_scene is BossSanctumBattleScene:
		(_active_scene as BossSanctumBattleScene).trigger_demo_break_showcase()
	for _i in range(12):
		await get_tree().process_frame
	_save_shot("godot_%s_boss_break.png" % tag)
	get_tree().quit(0)
