class_name BossSanctumBattleScene
extends Node3D
## Scene 3: Octopath-Style HD-2D Break & Boost Tactical Turn-Based Battle
## Supports both Field Skirmishes (`moss_wisp`, `stone_sentinel`) & Boss Encounter (`boss_bell_spirit`)!
## Features:
## - Animated `HD2DAnimatedActor` heroes + Boss (`idle`, `attack`, `cast`, `hurt`, `victory`)
## - Dual-rail diamond Turn Timeline + Hidden '?' Weakness Reveal + 3-Tier BP Boost (E/Q / LB/RB)
## - Shield Break hitstop + 36 physical 3D glowing crystal shards + 2x Stun multiplier
## - Consumable Items (`ember_tonic`, `spirit_incense`) + Gold/EXP rewards + Full Gamepad support

signal return_to_town
signal battle_finished(victory: bool, enemy_id: String)

var enemy_id: String = "boss_bell_spirit"
var enemy_data: Dictionary = {}
var is_boss_fight: bool = true

var cam_rig: HD2DCameraRig
var boss_node := Node3D.new()
var boss_actor: HD2DAnimatedActor = null
var boss_sprite: Sprite3D = null

var boss_hp: int = 2400
var boss_max_hp: int = 2400
var boss_shield: int = 6
var boss_max_shield: int = 6
var boss_broken: bool = false
var boss_phase2: bool = false
var boss_weaknesses: Array = ["sword", "spear", "frost", "light"]
var revealed_weaknesses: Dictionary = {}

var party_nodes: Array[Node3D] = []
var party_actors: Array[HD2DAnimatedActor] = []
var party_base_pos: Array[Vector3] = []
var active_aura_mesh: MeshInstance3D
var active_aura_mat: ShaderMaterial

var active_hero_idx: int = 0
var selected_cmd_idx: int = 0
var boost_level: int = 0
var turn_busy: bool = false
var battle_over: bool = false
var _hitstop_timer: float = 0.0
var _shards: Array[Dictionary] = []

var _hud := CanvasLayer.new()
var _timeline_lbl := Label.new()
var _boss_lbl := Label.new()
var _party_lbl := Label.new()
var _cmd_lbl := Label.new()
var _banner_lbl := Label.new()
var _banner_timer: float = 0.0


func _ready() -> void:
	enemy_id = GameState.active_enemy_id
	enemy_data = RPGData.get_enemy(enemy_id)
	if enemy_data.is_empty():
		enemy_id = "boss_bell_spirit"
		enemy_data = RPGData.get_enemy(enemy_id)
	is_boss_fight = bool(enemy_data.get("is_boss", true))
	boss_max_hp = int(enemy_data.get("max_hp", 2400))
	boss_hp = boss_max_hp
	boss_max_shield = int(enemy_data.get("max_shield", 6))
	boss_shield = boss_max_shield
	boss_weaknesses = Array(enemy_data.get("weaknesses", ["sword", "spear", "frost", "light"]))

	add_child(HD2DSceneHelpers.build_hd2d_environment(true))
	_build_sanctum_stage()
	_build_combatants()
	_build_camera()
	_build_battle_hud()
	_begin_hero_turn(0)


func _build_sanctum_stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.95, 0.90, 0.80)
	sun.light_energy = 1.18
	sun.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)

	var arena := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_boss_sanctum.glb", Vector3.ONE)
	add_child(arena)

	# Surrounding misty forest rim for lush Bokeh background & foreground depth!
	for k in range(10):
		var ang := (float(k) / 10.0) * TAU + 0.2
		var r := 12.2 if k % 2 == 0 else 14.5
		var path := "res://assets/models/hd2d_tree_pine.glb" if k % 3 != 0 else "res://assets/models/hd2d_tree_maple.glb"
		var tr := HD2DSceneHelpers.load_glb_matte(path, Vector3(1.35, 1.35, 1.35))
		tr.position = Vector3(cos(ang) * r, -0.4, sin(ang) * r)
		add_child(tr)

	# 8 warm brazier lights + central jade enemy aura light
	for k in range(8):
		var ang := (float(k) / 8.0) * TAU + 0.35
		add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(cos(ang) * 8.4, 4.2, sin(ang) * 8.4), Color(1.0, 0.72, 0.30), 2.8, 9.0))
	add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(-3.4, 2.6, -1.2), Color(0.28, 0.92, 0.78), 3.6, 10.0))


func _build_combatants() -> void:
	boss_node.position = Vector3(-3.8, 0.0, -1.0)
	add_child(boss_node)

	var enemy_frames := str(enemy_data.get("frames_path", "res://assets/sprites/animated/boss_bell_spirit_frames.tres"))
	var enemy_px := 0.0155 if is_boss_fight else 0.0145
	if ResourceLoader.exists(enemy_frames):
		boss_actor = HD2DAnimatedActor.create_from_frames(enemy_frames, enemy_px)
		boss_node.add_child(boss_actor)
	else:
		var sp := HD2DSceneHelpers.make_pixel_sprite3d(str(enemy_data.get("sprite_path", "res://assets/sprites/boss/boss_bell_spirit.png")), enemy_px)
		boss_sprite = sp
		boss_node.add_child(sp)

	# 4-Hero Party in staggered Octopath diagonal formation on right side (animated SpriteFrames!)
	var slots := [
		Vector3(2.8, 0.0, 1.6),
		Vector3(3.9, 0.0, 0.4),
		Vector3(4.9, 0.0, -0.8),
		Vector3(5.8, 0.0, -2.0),
	]
	for i in range(GameState.party.size()):
		var n := Node3D.new()
		n.position = slots[i]
		add_child(n)
		var actor := HD2DAnimatedActor.create_from_frames(GameState.party[i]["frames"], 0.0138)
		n.add_child(actor)
		party_nodes.append(n)
		party_actors.append(actor)
		party_base_pos.append(slots[i])

	# Active Hero Boost Rune Circle beneath feet
	active_aura_mesh = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.3, 2.3)
	active_aura_mesh.mesh = pm
	active_aura_mat = ShaderMaterial.new()
	active_aura_mat.shader = load("res://shaders/boost_aura.gdshader")
	active_aura_mesh.material_override = active_aura_mat
	add_child(active_aura_mesh)


func _build_camera() -> void:
	cam_rig = HD2DCameraRig.new()
	cam_rig.position = Vector3(0.4, 1.4, 0.2)
	cam_rig.pitch_degrees = -28.0
	cam_rig.default_fov = 24.5
	cam_rig.distance = 22.0
	cam_rig.blur_amount = 0.075
	add_child(cam_rig)


func _make_rpg_panel() -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.09, 0.14, 0.82)
	sb.border_color = Color(0.84, 0.70, 0.42, 0.78)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(14)
	pc.add_theme_stylebox_override("panel", sb)
	return pc


func _build_battle_hud() -> void:
	add_child(_hud)
	var root_ui := Control.new()
	root_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(root_ui)

	var tl_box := _make_rpg_panel()
	tl_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tl_box.offset_left = 32
	tl_box.offset_top = 24
	_timeline_lbl.add_theme_font_size_override("font_size", 22)
	_timeline_lbl.add_theme_color_override("font_color", Color(0.96, 0.92, 0.80))
	tl_box.add_child(_timeline_lbl)
	root_ui.add_child(tl_box)

	var p_box := _make_rpg_panel()
	p_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p_box.offset_left = -460
	p_box.offset_right = -32
	p_box.offset_top = 24
	_party_lbl.add_theme_font_size_override("font_size", 20)
	_party_lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 0.98))
	p_box.add_child(_party_lbl)
	root_ui.add_child(p_box)

	var b_box := _make_rpg_panel()
	b_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	b_box.offset_left = 32
	b_box.offset_top = -156
	b_box.offset_bottom = -28
	_boss_lbl.add_theme_font_size_override("font_size", 23)
	_boss_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.65))
	b_box.add_child(_boss_lbl)
	root_ui.add_child(b_box)

	var c_box := _make_rpg_panel()
	c_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	c_box.offset_left = -520
	c_box.offset_right = -32
	c_box.offset_top = -236
	c_box.offset_bottom = -28
	_cmd_lbl.add_theme_font_size_override("font_size", 21)
	_cmd_lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.72))
	c_box.add_child(_cmd_lbl)
	root_ui.add_child(c_box)

	_banner_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner_lbl.offset_top = 112
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_size_override("font_size", 46)
	_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	_banner_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.14))
	_banner_lbl.add_theme_constant_override("outline_size", 9)
	root_ui.add_child(_banner_lbl)


func _get_active_commands() -> Array[Dictionary]:
	var hero := GameState.party[active_hero_idx]
	var cmds: Array[Dictionary] = []
	for sk in hero["skills"]:
		cmds.append({"kind": "skill", "data": sk})
	for item_id in ["ember_tonic", "spirit_incense"]:
		var qty := int(GameState.inventory.get(item_id, 0))
		if qty > 0:
			var it := RPGData.get_shop_item(item_id)
			if not it.is_empty():
				cmds.append({"kind": "item", "item_id": item_id, "qty": qty, "data": it})
	return cmds


func _begin_hero_turn(idx: int) -> void:
	active_hero_idx = idx
	selected_cmd_idx = 0
	boost_level = 0
	turn_busy = false
	var hero := GameState.party[idx]
	hero["bp"] = mini(5, int(hero["bp"]) + 1)

	for i in range(party_nodes.size()):
		var dest := party_base_pos[i] + (Vector3(-0.9, 0, 0.2) if i == idx else Vector3.ZERO)
		party_nodes[i].position = dest
		party_actors[i].play_state("idle")
	active_aura_mesh.position = party_nodes[idx].position + Vector3(0, 0.04, 0)
	active_aura_mat.set_shader_parameter("boost_level", 0.0)
	cam_rig.rack_focus_to(party_nodes[idx].position + Vector3(0, 1.0, 0), 0.78, -6.5)
	_refresh_hud()


func _refresh_hud() -> void:
	var ename := GameState.t(str(enemy_data.get("name_zh", "碎钟山神")), str(enemy_data.get("name_en", "Bell Spirit")))
	var order_str := "◆ "
	for i in range(GameState.party.size()):
		var m := GameState.party[i]
		var nm := GameState.t(m["name_zh"], m["name_en"])
		order_str += ("[%s] " % nm) if i == active_hero_idx else ("%s · " % nm)
	order_str += "◆ " + ename
	_timeline_lbl.text = order_str

	var weak_tags := ""
	for w in boss_weaknesses:
		var ws := str(w)
		weak_tags += ("[%s] " % ws.to_upper()) if revealed_weaknesses.has(ws) else "[?] "
	var state_tag := "  ★ BREAK!" if boss_broken else ("  ★ PHASE 2" if boss_phase2 else "")
	var etitle := GameState.t(str(enemy_data.get("title_zh", ename)), str(enemy_data.get("title_en", ename)))
	_boss_lbl.text = "%s%s\nHP %d / %d   |   SHIELD: %d / %d\nWEAK: %s" % [
		etitle, state_tag, boss_hp, boss_max_hp, boss_shield, boss_max_shield, weak_tags
	]

	var p_lines := ""
	for i in range(GameState.party.size()):
		var m := GameState.party[i]
		var bp_dots := "●".repeat(int(m["bp"])) + "○".repeat(5 - int(m["bp"]))
		var arrow := "▶ " if i == active_hero_idx else "   "
		p_lines += "%s%s  HP %d/%d  SP %d  BP %s\n" % [
			arrow, GameState.t(m["name_zh"], m["name_en"]), m["hp"], m["max_hp"], m["sp"], bp_dots
		]
	_party_lbl.text = p_lines

	var hero := GameState.party[active_hero_idx]
	var cmds := _get_active_commands()
	selected_cmd_idx = clampi(selected_cmd_idx, 0, maxi(0, cmds.size() - 1))
	var c_lines := "%s  [Q/E] BOOST: LV.%d\n" % [GameState.t(hero["name_zh"], hero["name_en"]), boost_level]
	for c_idx in range(cmds.size()):
		var entry := cmds[c_idx]
		var mark := "▶ " if c_idx == selected_cmd_idx else "   "
		if entry["kind"] == "skill":
			var sk: Dictionary = entry["data"]
			c_lines += "%s%s (SP %d · %s)\n" % [mark, GameState.t(sk["name_zh"], sk["name_en"]), sk["sp"], str(sk["type"]).to_upper()]
		else:
			var it: Dictionary = entry["data"]
			c_lines += "%s[%s] %s ×%d\n" % [mark, GameState.t("道具", "ITEM"), GameState.t(it["name_zh"], it["name_en"]), int(entry["qty"])]
	c_lines += GameState.t("[W/S] 切指令 · [Enter] 出手 · [F1] 撤退", "[W/S] Select · [Enter] Act · [F1] Retreat")
	_cmd_lbl.text = c_lines


func _spawn_36_break_crystal_shards(origin: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Time.get_ticks_msec()
	for i in range(36):
		var sh := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.28, 0.56, 0.24)
		sh.mesh = pm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.32, 0.94, 0.82) if i % 2 == 0 else Color(1.0, 0.80, 0.34)
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 2.6
		mat.roughness = 0.25
		sh.material_override = mat
		sh.position = origin + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(0.6, 2.8), rng.randf_range(-0.6, 0.6))
		add_child(sh)
		var ang := (float(i) / 36.0) * TAU + rng.randf_range(-0.1, 0.1)
		var spd := rng.randf_range(4.2, 9.8)
		_shards.append({
			"node": sh,
			"vel": Vector3(cos(ang) * spd, rng.randf_range(3.5, 8.2), sin(ang) * spd),
			"life": rng.randf_range(0.85, 1.35),
		})


func trigger_demo_break_showcase() -> void:
	boost_level = 3
	boss_shield = 1
	active_aura_mat.set_shader_parameter("boost_level", 3.0)
	_execute_selected_command()


func _execute_selected_command() -> void:
	if turn_busy or battle_over:
		return
	var cmds := _get_active_commands()
	if cmds.is_empty():
		return
	var entry := cmds[clampi(selected_cmd_idx, 0, cmds.size() - 1)]
	if entry["kind"] == "item":
		turn_busy = true
		party_actors[active_hero_idx].play_oneshot_then_idle("cast")
		var res := GameState.use_consumable(str(entry["item_id"]), active_hero_idx)
		_banner_lbl.text = str(res.get("msg", ""))
		_banner_timer = 1.4
		AudioSynth.play_boost_chime(2)
		_refresh_hud()
		await get_tree().create_timer(0.75).timeout
		_advance_turn()
		return

	var hero := GameState.party[active_hero_idx]
	var sk: Dictionary = entry["data"]
	if int(hero["sp"]) < int(sk["sp"]):
		_banner_lbl.text = GameState.t("SP 不足！", "Not enough SP!")
		_banner_timer = 1.2
		return

	turn_busy = true
	hero["sp"] = int(hero["sp"]) - int(sk["sp"])
	hero["bp"] = maxi(0, int(hero["bp"]) - boost_level)
	var boost_mults := [1.0, 1.85, 2.75, 3.8]
	var mult: float = boost_mults[clampi(boost_level, 0, 3)]

	if sk["target"] == "party":
		party_actors[active_hero_idx].play_oneshot_then_idle("cast")
		var heal := int(160.0 * mult)
		for m in GameState.party:
			m["hp"] = mini(int(m["max_hp"]), int(m["hp"]) + heal)
		_banner_lbl.text = GameState.t("回春钟律 +%d HP!" % heal, "Sanctuary Bell +%d HP!" % heal)
		_banner_timer = 1.4
		AudioSynth.play_boost_chime(2)
	else:
		var is_magic := str(sk["type"]) in ["fire", "frost", "light"]
		party_actors[active_hero_idx].play_oneshot_then_idle("cast" if is_magic else "attack")
		cam_rig.rack_focus_to(boss_node.position + Vector3(0, 2.2, 0), 0.92, 9.5)
		var wtype := str(sk["type"])
		var is_weak := boss_weaknesses.has(wtype)
		if is_weak:
			revealed_weaknesses[wtype] = true
		var total_hits := int(sk["hits"]) + (boost_level if int(sk["sp"]) == 0 else 0)
		var dmg := int(float(hero["atk"]) * float(sk["power"]) * mult * (2.0 if boss_broken else (1.35 if is_weak else 1.0)))
		boss_hp = maxi(0, boss_hp - dmg)

		if boss_actor != null:
			boss_actor.play_oneshot_then_idle("hurt")
			boss_actor.flash_hit()
		elif boss_sprite != null:
			boss_sprite.modulate = Color(2.4, 2.4, 2.4, 1.0)
			create_tween().tween_property(boss_sprite, "modulate", Color.WHITE, 0.14)

		var triggered_break := false
		if is_weak and not boss_broken:
			boss_shield = maxi(0, boss_shield - total_hits)
			if boss_shield == 0:
				boss_broken = true
				triggered_break = true
				_hitstop_timer = 0.085
				if not GameState.reduced_motion:
					cam_rig.add_trauma(0.88)
				_spawn_36_break_crystal_shards(boss_node.position + Vector3(0, 1.8, 0))
				_banner_lbl.text = GameState.t("破防 BREAK!  %d 伤害!" % dmg, "BREAK!  %d DMG!" % dmg)
				_banner_timer = 1.9
		if not triggered_break:
			if not GameState.reduced_motion:
				cam_rig.add_trauma(0.45 if is_weak else 0.22)
			_banner_lbl.text = "%s %d!" % [("WEAK! " if is_weak else ""), dmg]
			_banner_timer = 1.3
		AudioSynth.play_hit_or_break(triggered_break, is_weak)

		if is_boss_fight and not boss_phase2 and boss_hp > 0 and boss_hp <= int(boss_max_hp * 0.5):
			boss_phase2 = true
			boss_max_shield = 8
			_banner_lbl.text = GameState.t("碎钟鸣响 · 二阶段极光觉醒！", "PHASE 2 · EMBERBELL AWAKENING!")
			_banner_timer = 2.2

		if boss_hp <= 0:
			battle_over = true
			var rewards := GameState.award_battle_victory(enemy_id)
			for actor in party_actors:
				actor.play_state("victory", true)
			_banner_lbl.text = GameState.t(
				"讨伐胜利！+%d 金币 · +%d EXP  按 [Enter]/[F1] 返回" % [rewards["gold"], rewards["exp"]],
				"VICTORY! +%dG · +%d EXP  Press [Enter]/[F1]" % [rewards["gold"], rewards["exp"]]
			)
			_banner_timer = 99.0

	_refresh_hud()
	if not battle_over:
		await get_tree().create_timer(0.85).timeout
		_advance_turn()


func _advance_turn() -> void:
	if active_hero_idx < GameState.party.size() - 1:
		_begin_hero_turn(active_hero_idx + 1)
	else:
		if boss_broken:
			boss_broken = false
			boss_shield = boss_max_shield
			_banner_lbl.text = GameState.t("敌方从破防中恢复护盾！", "Enemy recovers shields!")
			_banner_timer = 1.4
		else:
			if boss_actor != null:
				boss_actor.play_oneshot_then_idle("attack")
			cam_rig.rack_focus_to(boss_node.position + Vector3(0, 2.2, 0), 0.9, 11.0)
			var base_atk := int(enemy_data.get("atk", 82))
			var dmg := int(base_atk * (1.35 if boss_phase2 else 1.0))
			var target_i := randi() % GameState.party.size()
			GameState.party[target_i]["hp"] = maxi(1, int(GameState.party[target_i]["hp"]) - dmg)
			party_actors[target_i].play_oneshot_then_idle("hurt")
			party_actors[target_i].flash_hit()
			if not GameState.reduced_motion:
				cam_rig.add_trauma(0.55)
			AudioSynth.play_hit_or_break(false, false)
			_banner_lbl.text = GameState.t("冲击震荡 -%d!" % dmg, "Shockwave -%d!" % dmg)
			_banner_timer = 1.3
		_refresh_hud()
		await get_tree().create_timer(0.75).timeout
		_begin_hero_turn(0)


func _process(delta: float) -> void:
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		return

	var t := Time.get_ticks_msec() * 0.003
	if boss_actor != null:
		boss_actor.modulate = Color(0.84, 1.0, 0.96) if boss_phase2 else Color.WHITE
	elif boss_sprite != null:
		boss_sprite.position.y = sin(t * 2.1) * 0.14

	for i in range(_shards.size() - 1, -1, -1):
		var s := _shards[i]
		var nd: Node3D = s["node"]
		s["vel"].y -= 18.0 * delta
		nd.position += s["vel"] * delta
		nd.rotation += Vector3(4.5, 6.2, 3.1) * delta
		if nd.position.y < 0.15:
			nd.position.y = 0.15
			s["vel"].y = absf(s["vel"].y) * 0.35
		s["life"] -= delta
		if s["life"] <= 0.0:
			nd.queue_free()
			_shards.remove_at(i)

	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_lbl.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		battle_finished.emit(battle_over, enemy_id)
		return_to_town.emit()
		return

	if battle_over:
		if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE)):
			battle_finished.emit(true, enemy_id)
		return

	if turn_busy:
		return

	var hero := GameState.party[active_hero_idx]
	var cmds := _get_active_commands()
	if event.is_action_pressed("boost_up"):
		boost_level = mini(mini(3, int(hero["bp"])), boost_level + 1)
		active_aura_mat.set_shader_parameter("boost_level", float(boost_level))
		AudioSynth.play_boost_chime(boost_level)
		_refresh_hud()
	elif event.is_action_pressed("boost_down"):
		boost_level = maxi(0, boost_level - 1)
		active_aura_mat.set_shader_parameter("boost_level", float(boost_level))
		AudioSynth.play_ui_tick()
		_refresh_hud()
	elif event.is_action_pressed("move_up"):
		selected_cmd_idx = (selected_cmd_idx - 1 + cmds.size()) % maxi(1, cmds.size())
		AudioSynth.play_ui_tick()
		_refresh_hud()
	elif event.is_action_pressed("move_down"):
		selected_cmd_idx = (selected_cmd_idx + 1) % maxi(1, cmds.size())
		AudioSynth.play_ui_tick()
		_refresh_hud()
	elif event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE)):
		_execute_selected_command()
