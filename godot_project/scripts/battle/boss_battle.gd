class_name BossSanctumBattleScene
extends Node3D
## Scene 2: 碎钟山神 Boss 战 (Octopath Traveler Break & Boost HD-2D Tactical Turn-Based Combat)
## Features:
## - Blender 5.1 9.4m circular rune stone arena (`hd2d_boss_sanctum.glb`) + curved-leaf pine forest
## - Dual-rail diamond Turn Timeline + Hidden '?' Weakness Reveal + 3-Tier BP Boost (E/Q)
## - Shield Break hitstop + 36 physical 3D glowing crystal shards + 2x Stun multiplier
## - Dynamic Battle Focus Rack & Camera Orbit (near caster bokeh vs far Boss focus rack + Phase 2 Awakening!)

signal return_to_town

var cam_rig: HD2DCameraRig
var boss_node := Node3D.new()
var boss_sprite: Sprite3D
var boss_hp: int = 2400
var boss_max_hp: int = 2400
var boss_shield: int = 6
var boss_max_shield: int = 6
var boss_broken: bool = false
var boss_phase2: bool = false
var boss_weaknesses := ["sword", "spear", "frost", "light"]
var revealed_weaknesses: Dictionary = {}

var party_nodes: Array[Node3D] = []
var party_sprites: Array[Sprite3D] = []
var party_base_pos: Array[Vector3] = []
var active_aura_mesh: MeshInstance3D
var active_aura_mat: ShaderMaterial

var active_hero_idx: int = 0
var selected_skill_idx: int = 0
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
	add_child(HD2DSceneHelpers.build_hd2d_environment(true))
	_build_sanctum_stage()
	_build_combatants()
	_build_camera()
	_build_battle_hud()
	_begin_hero_turn(0)


func _build_sanctum_stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.95, 0.90, 0.80)
	sun.light_energy = 1.25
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

	# 8 warm brazier lights + central jade boss aura light
	for k in range(8):
		var ang := (float(k) / 8.0) * TAU + 0.35
		add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(cos(ang) * 8.4, 4.2, sin(ang) * 8.4), Color(1.0, 0.72, 0.30), 2.8, 9.0))
	add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(-3.4, 2.6, -1.2), Color(0.28, 0.92, 0.78), 3.6, 10.0))


func _build_combatants() -> void:
	# Giant Octopath-style Pixel Boss on left-rear of Sanctum!
	boss_node.position = Vector3(-3.8, 0.0, -1.0)
	add_child(boss_node)
	boss_sprite = HD2DSceneHelpers.make_pixel_sprite3d("res://assets/sprites/boss/boss_bell_spirit.png", 0.0175)
	boss_node.add_child(boss_sprite)

	# 4-Hero Party in staggered Octopath diagonal formation on right side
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
		var sp := HD2DSceneHelpers.make_pixel_sprite3d(GameState.party[i]["sprite"], 0.016)
		n.add_child(sp)
		party_nodes.append(n)
		party_sprites.append(sp)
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

	# 1. Top-Left Dual-Rail Diamond Turn Order Timeline
	var tl_box := _make_rpg_panel()
	tl_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tl_box.offset_left = 32
	tl_box.offset_top = 24
	_timeline_lbl.add_theme_font_size_override("font_size", 22)
	_timeline_lbl.add_theme_color_override("font_color", Color(0.96, 0.92, 0.80))
	tl_box.add_child(_timeline_lbl)
	root_ui.add_child(tl_box)

	# 2. Top-Right Party HP / SP / BP Status Strip (Steam-resolution anchor-locked!)
	var p_box := _make_rpg_panel()
	p_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p_box.offset_left = -460
	p_box.offset_right = -32
	p_box.offset_top = 24
	_party_lbl.add_theme_font_size_override("font_size", 20)
	_party_lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 0.98))
	p_box.add_child(_party_lbl)
	root_ui.add_child(p_box)

	# 3. Bottom-Left Boss Shield & Hidden '?' Weakness Panel
	var b_box := _make_rpg_panel()
	b_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	b_box.offset_left = 32
	b_box.offset_top = -156
	b_box.offset_bottom = -28
	_boss_lbl.add_theme_font_size_override("font_size", 23)
	_boss_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.65))
	b_box.add_child(_boss_lbl)
	root_ui.add_child(b_box)

	# 4. Bottom-Right Active Command Menu (ZERO overlap with center combatants!)
	var c_box := _make_rpg_panel()
	c_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	c_box.offset_left = -500
	c_box.offset_right = -32
	c_box.offset_top = -182
	c_box.offset_bottom = -28
	_cmd_lbl.add_theme_font_size_override("font_size", 22)
	_cmd_lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.72))
	c_box.add_child(_cmd_lbl)
	root_ui.add_child(c_box)

	# 5. Top-Center Dramatic Callout Banner ("破防 BREAK!" / "二阶段觉醒")
	_banner_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner_lbl.offset_top = 112
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_size_override("font_size", 46)
	_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	_banner_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.14))
	_banner_lbl.add_theme_constant_override("outline_size", 9)
	root_ui.add_child(_banner_lbl)


func _begin_hero_turn(idx: int) -> void:
	active_hero_idx = idx
	selected_skill_idx = 0
	boost_level = 0
	turn_busy = false
	var hero := GameState.party[idx]
	hero["bp"] = mini(5, int(hero["bp"]) + 1)

	# Step active hero slightly forward + Focus Rack near active hero with blurred far bokeh!
	for i in range(party_nodes.size()):
		var dest := party_base_pos[i] + (Vector3(-0.9, 0, 0.2) if i == idx else Vector3.ZERO)
		party_nodes[i].position = dest
	active_aura_mesh.position = party_nodes[idx].position + Vector3(0, 0.04, 0)
	active_aura_mat.set_shader_parameter("boost_level", 0.0)
	cam_rig.rack_focus_to(party_nodes[idx].position + Vector3(0, 1.0, 0), 0.78, -6.5)
	_refresh_hud()


func _refresh_hud() -> void:
	# 1. Dual-rail diamond turn timeline
	var order_str := "◆ "
	for i in range(GameState.party.size()):
		var m := GameState.party[i]
		var nm := GameState.t(m["name_zh"], m["name_en"])
		order_str += ("[%s] " % nm) if i == active_hero_idx else ("%s · " % nm)
	order_str += "◆ " + GameState.t("碎钟山神", "Bell Spirit")
	_timeline_lbl.text = order_str

	# 2. Boss HP + Shield + Hidden '?' Weaknesses
	var weak_tags := ""
	for w in boss_weaknesses:
		weak_tags += ("[%s] " % w.to_upper()) if revealed_weaknesses.has(w) else "[?] "
	var state_tag := "  ★ BREAK!" if boss_broken else ("  ★ PHASE 2" if boss_phase2 else "")
	_boss_lbl.text = "%s%s\nHP %d / %d   |   SHIELD: %d / %d\nWEAK: %s" % [
		GameState.t("碎钟山神 · 古林守灵", "Shattered Bell Spirit"), state_tag,
		boss_hp, boss_max_hp, boss_shield, boss_max_shield, weak_tags
	]

	# 3. Party Panel
	var p_lines := ""
	for i in range(GameState.party.size()):
		var m := GameState.party[i]
		var bp_dots := "●".repeat(int(m["bp"])) + "○".repeat(5 - int(m["bp"]))
		var arrow := "▶ " if i == active_hero_idx else "   "
		p_lines += "%s%s  HP %d/%d  SP %d  BP %s\n" % [
			arrow, GameState.t(m["name_zh"], m["name_en"]), m["hp"], m["max_hp"], m["sp"], bp_dots
		]
	_party_lbl.text = p_lines

	# 4. Command Menu
	var hero := GameState.party[active_hero_idx]
	var skills: Array = hero["skills"]
	var c_lines := "%s  [Q/E] BOOST: LV.%d\n" % [GameState.t(hero["name_zh"], hero["name_en"]), boost_level]
	for s_idx in range(skills.size()):
		var sk: Dictionary = skills[s_idx]
		var mark := "▶ " if s_idx == selected_skill_idx else "   "
		c_lines += "%s%s (SP %d · %s)\n" % [mark, GameState.t(sk["name_zh"], sk["name_en"]), sk["sp"], sk["type"].to_upper()]
	c_lines += GameState.t("[W/S] 切技能 · [Enter] 出手 · [F1] 返回小镇", "[W/S] Skill · [Enter] Act · [F1] Town")
	_cmd_lbl.text = c_lines


func _spawn_36_break_crystal_shards(origin: Vector3) -> void:
	# HD2D-JRPG-01: 36 physical 3D glowing jade-gold crystal shards exploding outward on BREAK!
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
	# Deterministic showcase trigger for live capture verification: Boost Lv.3 + Weakness Reveal + Shield Break!
	boost_level = 3
	boss_shield = 1
	active_aura_mat.set_shader_parameter("boost_level", 3.0)
	_execute_selected_skill()


func _execute_selected_skill() -> void:
	if turn_busy or battle_over:
		return
	var hero := GameState.party[active_hero_idx]
	var sk: Dictionary = hero["skills"][selected_skill_idx]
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
		var heal := int(160.0 * mult)
		for m in GameState.party:
			m["hp"] = mini(int(m["max_hp"]), int(m["hp"]) + heal)
		_banner_lbl.text = GameState.t("回春钟律 +%d HP!" % heal, "Sanctuary Bell +%d HP!" % heal)
		_banner_timer = 1.4
		AudioSynth.play_boost_chime(2)
	else:
		# Rack battle camera focus onto distant Boss + cinematic orbit!
		cam_rig.rack_focus_to(boss_node.position + Vector3(0, 2.2, 0), 0.92, 9.5)
		var wtype := str(sk["type"])
		var is_weak := boss_weaknesses.has(wtype)
		if is_weak:
			revealed_weaknesses[wtype] = true
		var total_hits := int(sk["hits"]) + (boost_level if sk["sp"] == 0 else 0)
		var dmg := int(float(hero["atk"]) * float(sk["power"]) * mult * (2.0 if boss_broken else (1.35 if is_weak else 1.0)))
		boss_hp = maxi(0, boss_hp - dmg)

		var triggered_break := false
		if is_weak and not boss_broken:
			boss_shield = maxi(0, boss_shield - total_hits)
			if boss_shield == 0:
				boss_broken = true
				triggered_break = true
				_hitstop_timer = 0.085
				cam_rig.add_trauma(0.88)
				_spawn_36_break_crystal_shards(boss_node.position + Vector3(0, 1.8, 0))
				_banner_lbl.text = GameState.t("破防 BREAK!  %d 伤害!" % dmg, "BREAK!  %d DMG!" % dmg)
				_banner_timer = 1.9
		if not triggered_break:
			cam_rig.add_trauma(0.45 if is_weak else 0.22)
			_banner_lbl.text = "%s %d!" % [("WEAK! " if is_weak else ""), dmg]
			_banner_timer = 1.3
		AudioSynth.play_hit_or_break(triggered_break, is_weak)

		# Phase 2 Awakening below 50% HP!
		if not boss_phase2 and boss_hp > 0 and boss_hp <= int(boss_max_hp * 0.5):
			boss_phase2 = true
			boss_max_shield = 8
			_banner_lbl.text = GameState.t("碎钟鸣响 · 二阶段极光觉醒！", "PHASE 2 · EMBERBELL AWAKENING!")
			_banner_timer = 2.2

		if boss_hp <= 0:
			battle_over = true
			GameState.boss_defeated = true
			GameState.save_game()
			_banner_lbl.text = GameState.t("讨伐成功 · 烬钟重鸣！按 [F1] 返回雾钟镇", "VICTORY! Press [F1] to Return")
			_banner_timer = 99.0

	_refresh_hud()
	if not battle_over:
		await get_tree().create_timer(0.85).timeout
		_advance_turn()


func _advance_turn() -> void:
	if active_hero_idx < GameState.party.size() - 1:
		_begin_hero_turn(active_hero_idx + 1)
	else:
		# Boss Turn
		if boss_broken:
			boss_broken = false
			boss_shield = boss_max_shield
			_banner_lbl.text = GameState.t("碎钟山神从破防中恢复护盾！", "Bell Spirit recovers shields!")
			_banner_timer = 1.4
		else:
			cam_rig.rack_focus_to(boss_node.position + Vector3(0, 2.2, 0), 0.9, 11.0)
			var dmg := 125 if boss_phase2 else 82
			var target_i := randi() % GameState.party.size()
			GameState.party[target_i]["hp"] = maxi(1, int(GameState.party[target_i]["hp"]) - dmg)
			cam_rig.add_trauma(0.55)
			AudioSynth.play_hit_or_break(false, false)
			_banner_lbl.text = GameState.t("碎钟震荡波 -%d!" % dmg, "Bell Shockwave -%d!" % dmg)
			_banner_timer = 1.3
		_refresh_hud()
		await get_tree().create_timer(0.75).timeout
		_begin_hero_turn(0)


func _process(delta: float) -> void:
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		return

	# Subtle living idle breath on Boss & Party
	var t := Time.get_ticks_msec() * 0.003
	boss_sprite.position.y = sin(t * 1.4) * 0.10
	boss_sprite.modulate = Color(0.82, 1.0, 0.96) if boss_phase2 else Color.WHITE
	for i in range(party_sprites.size()):
		party_sprites[i].position.y = sin(t * 2.2 + i) * 0.04

	# Animate 36 3D Break Crystal Shards with gravity & spin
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
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			return_to_town.emit()
			return
		if turn_busy or battle_over:
			return
		var hero := GameState.party[active_hero_idx]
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
		elif event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
			selected_skill_idx = (selected_skill_idx + 1) % hero["skills"].size()
			AudioSynth.play_ui_tick()
			_refresh_hud()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			_execute_selected_skill()
