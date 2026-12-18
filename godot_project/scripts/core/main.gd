extends Node
## Main Scene Switcher & Automated Visual Verification Capture Driver (`--capture-demo`)

var _active_scene: Node = null


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--capture-demo" in args:
		_run_capture_demo()
	else:
		_load_town()


func _clear_scene() -> void:
	if is_instance_valid(_active_scene):
		_active_scene.queue_free()
		_active_scene = null


func _load_town() -> void:
	_clear_scene()
	var town := MistbellTownScene.new()
	town.enter_boss_battle.connect(_load_battle)
	add_child(town)
	_active_scene = town


func _load_battle() -> void:
	_clear_scene()
	var battle := BossSanctumBattleScene.new()
	battle.return_to_town.connect(_load_town)
	add_child(battle)
	_active_scene = battle


func _save_shot(filename: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var out_dir := ProjectSettings.globalize_path("res://../audit")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var full := out_dir.path_join(filename)
	img.save_png(full)
	print("CAPTURED: ", full)


func _run_capture_demo() -> void:
	var tag := "r2"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			tag = arg.substr(6)
	# 1. Capture Mistbell Town HD-2D Diorama
	_load_town()
	for _i in range(20):
		await get_tree().process_frame
	_save_shot("godot_%s_mistbell_town.png" % tag)

	# 2. Capture Boss Sanctum Battle during 3-Tier BP Boost + BREAK 36-Shard Explosion!
	_load_battle()
	for _i in range(20):
		await get_tree().process_frame
	if _active_scene is BossSanctumBattleScene:
		(_active_scene as BossSanctumBattleScene).trigger_demo_break_showcase()
	for _i in range(12):
		await get_tree().process_frame
	_save_shot("godot_%s_boss_break.png" % tag)
	get_tree().quit(0)
