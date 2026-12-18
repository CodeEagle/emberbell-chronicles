class_name BossSanctumBattleScene
extends Node3D
## Scene 3: Octopath-Style HD-2D Break & Boost Tactical Turn-Based Battle
## Supports Field Skirmishes (`moss_wisp`, `stone_sentinel`) & Boss Encounter (`boss_bell_spirit`)!
## Features:
## - Animated `HD2DAnimatedActor` heroes & enemies (`idle`, `attack`, `cast`, `hurt`, `victory`)
## - `BattleVFXLayer`: 3D World-Space Floating Damage/Heal Numbers (`Label3D`) + 5-Element 3D Skill VFX
## - Dual-rail diamond Turn Timeline + Hidden '?' Weakness Reveal + 3-Tier BP Boost (E/Q / LB/RB / Clickable Web Buttons!)
## - Shield Break hitstop + 36 physical 3D crystal shards + AdaptiveBGM impact ducking & Phase 2 shift

signal return_to_town
signal battle_finished(victory: bool, enemy_id: String)
signal phase2_bark_requested

var enemy_id: String = "boss_bell_spirit"
var enemy_data: Dictionary = {}
var is_boss_fight: bool = true

var cam_rig: HD2DCameraRig
var _vfx := BattleVFXLayer.new()
var _atmosphere := HD2DAtmosphereLayer.new()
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
var _cmd_header_lbl := Label.new()
var _cmd_vbox := VBoxContainer.new()
var _cmd_buttons: Array[Button] = []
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
	add_child(_vfx)
	add_child(_atmosphere)
	_atmosphere.setup_biome("sanctum", Vector3(-9.0, 0.0, -9.0), Vector3(9.0, 6.0, 9.0))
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

	for k in range(10):
		var ang := (float(k) / 10.0) * TAU + 0.2
		var r := 12.2 if k % 2 == 0 else 14.5
		var path := "res://assets/models/hd2d_tree_pine.glb" if k % 3 != 0 else "res://assets/models/hd2d_tree_maple.glb"
		var tr := HD2DSceneHelpers.load_glb_matte(path, Vector3(1.35, 1.35, 1.35))
		tr.position = Vector3(cos(ang) * r, -0.4, sin(ang) * r)
		add_child(tr)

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
	sb.bg_color = Color(0.07, 0.09, 0.14, 0.84)
	sb.border_color = Color(0.84, 0.70, 0.42, 0.80)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(12)
	pc.add_theme_stylebox_override("panel", sb)
	return pc


func _style_cmd_btn(btn: Button, selected: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.18, 0.10, 0.92) if selected else Color(0.10, 0.13, 0.20, 0.78)
	sb.border_color = Color(0.98, 0.82, 0.36, 0.95) if selected else Color(0.55, 0.48, 0.32, 0.45)
	sb.set_border_width_all(2 if selected else 1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(6)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_font_size_override("font_size", 19)
	btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.74) if selected else Color(0.90, 0.92, 0.95))
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT


func _build_battle_hud() -> void:
	add_child(_hud)
	var root_ui := Control.new()
	root_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	p_box.offset_left = -470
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

	# Interactive Clickable + Keyboard/Gamepad Command Panel (Web & Desktop ready!)
	var c_box := _make_rpg_panel()
	c_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	c_box.offset_left = -520
	c_box.offset_right = -32
	c_box.offset_top = -276
	c_box.offset_bottom = -24
	var c_col := VBoxContainer.new()
	c_col.add_theme_constant_override("separation", 6)
	c_box.add_child(c_col)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	_cmd_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_header_lbl.add_theme_font_size_override("font_size", 20)
	_cmd_header_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	top_row.add_child(_cmd_header_lbl)

	var btn_bm := Button.new()
	btn_bm.text = " BP- [Q] "
	_style_cmd_btn(btn_bm, false)
	btn_bm.pressed.connect(func(): _adjust_boost(-1))
	top_row.add_child(btn_bm)

	var btn_bp := Button.new()
	btn_bp.text = " BP+ [E] "
	_style_cmd_btn(btn_bp, true)
	btn_bp.pressed.connect(func(): _adjust_boost(1))
	top_row.add_child(btn_bp)
	c_col.add_child(top_row)

	_cmd_vbox.add_theme_constant_override("separation", 5)
	c_col.add_child(_cmd_vbox)

	var hint_row := HBoxContainer.new()
	var hint := Label.new()
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.text = GameState.t("[W/S] 选指令 · [Enter]/点击出手", "[W/S] Select · [Enter]/Click Act")
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84))
	hint_row.add_child(hint)

	var retreat_btn := Button.new()
	retreat_btn.text = GameState.t("撤退 [F1]", "Retreat [F1]")
	_style_cmd_btn(retreat_btn, false)
	retreat_btn.pressed.connect(func():
		battle_finished.emit(battle_over, enemy_id)
		return_to_town.emit()
	)
	hint_row.add_child(retreat_btn)
	c_col.add_child(hint_row)
	root_ui.add_child(c_box)

	_banner_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner_lbl.offset_top = 74
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_size_override("font_size", 46)
	_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	_banner_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.14))
	_banner_lbl.add_theme_constant_override("outline_size", 9)
	root_ui.add_child(_banner_lbl)


func _adjust_boost(delta_bp: int) -> void:
	if turn_busy or battle_over:
		return
	var hero := GameState.party[active_hero_idx]
	var max_b := mini(3, int(hero["bp"]))
	var next_b := clampi(boost_level + delta_bp, 0, max_b)
	if next_b != boost_level:
		boost_level = next_b
		active_aura_mat.set_shader_parameter("boost_level", float(boost_level))
		if delta_bp > 0:
			AudioSynth.play_boost_chime(boost_level)
		else:
			AudioSynth.play_ui_tick()
		_refresh_hud()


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
	var lv := GameState.get_party_level()
	for i in range(GameState.party.size()):
		var m := GameState.party[i]
		var bp_dots := "●".repeat(int(m["bp"])) + "○".repeat(5 - int(m["bp"]))
		var arrow := "▶ " if i == active_hero_idx else "   "
		p_lines += "%s%s Lv.%d  HP %d/%d  SP %d  BP %s\n" % [
			arrow, GameState.t(m["name_zh"], m["name_en"]), lv, m["hp"], m["max_hp"], m["sp"], bp_dots
		]
	_party_lbl.text = p_lines

	var hero := GameState.party[active_hero_idx]
	var cmds := _get_active_commands()
	selected_cmd_idx = clampi(selected_cmd_idx, 0, maxi(0, cmds.size() - 1))
	_cmd_header_lbl.text = "%s · BOOST LV.%d" % [GameState.t(hero["name_zh"], hero["name_en"]), boost_level]

	for ch in _cmd_vbox.get_children():
		ch.queue_free()
	_cmd_buttons.clear()
	for c_idx in range(cmds.size()):
		var entry := cmds[c_idx]
		var btn := Button.new()
		var mark := "▶ " if c_idx == selected_cmd_idx else "   "
		if entry["kind"] == "skill":
			var sk: Dictionary = entry["data"]
			btn.text = "%s%s (SP %d · %s)" % [mark, GameState.t(sk["name_zh"], sk["name_en"]), sk["sp"], str(sk["type"]).to_upper()]
		else:
			var it: Dictionary = entry["data"]
			btn.text = "%s[%s] %s ×%d" % [mark, GameState.t("道具", "ITEM"), GameState.t(it["name_zh"], it["name_en"]), int(entry["qty"])]
		_style_cmd_btn(btn, c_idx == selected_cmd_idx)
		var captured_idx := c_idx
		btn.pressed.connect(func():
			selected_cmd_idx = captured_idx
			_execute_selected_command()
		)
		_cmd_vbox.add_child(btn)
		_cmd_buttons.append(btn)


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
	var caster_pos := party_nodes[active_hero_idx].position + Vector3(0.0, 1.2, 0.0)

	if entry["kind"] == "item":
		turn_busy = true
		party_actors[active_hero_idx].play_oneshot_then_idle("cast")
		var res := GameState.use_consumable(str(entry["item_id"]), active_hero_idx)
		_vfx.spawn_skill_vfx("heal", caster_pos, caster_pos, 1)
		_vfx.spawn_damage_number(caster_pos + Vector3(0, 1.2, 0), str(res.get("msg", "+HP")), "heal")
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
		for i in range(GameState.party.size()):
			var m := GameState.party[i]
			m["hp"] = mini(int(m["max_hp"]), int(m["hp"]) + heal)
			_vfx.spawn_skill_vfx("heal", caster_pos, party_nodes[i].position + Vector3(0, 0.4, 0), boost_level)
			_vfx.spawn_damage_number(party_nodes[i].position + Vector3(0, 2.2, 0), "+%d HP" % heal, "heal")
		_banner_lbl.text = GameState.t("回春钟律 +%d HP!" % heal, "Sanctuary Bell +%d HP!" % heal)
		_banner_timer = 1.4
		AudioSynth.play_boost_chime(2)
	else:
		var wtype := str(sk["type"])
		var is_magic := wtype in ["fire", "frost", "light"]
		party_actors[active_hero_idx].play_oneshot_then_idle("cast" if is_magic else "attack")
		cam_rig.rack_focus_to(boss_node.position + Vector3(0, 2.2, 0), 0.92, 9.5)
		var target_center := boss_node.position + Vector3(0.0, 1.8, 0.0)
		_vfx.spawn_skill_vfx(wtype, caster_pos, target_center, boost_level)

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
				_spawn_36_break_crystal_shards(target_center)
				_vfx.spawn_damage_number(boss_node.position + Vector3(-0.7, 2.7, 0.5), "BREAK! -%d" % dmg, "break")
				AdaptiveBGM.duck_for_impact(0.45, -11.0)
				_banner_lbl.text = GameState.t("破防 BREAK!  %d 伤害!" % dmg, "BREAK!  %d DMG!" % dmg)
				_banner_timer = 1.9
		if not triggered_break:
			if not GameState.reduced_motion:
				cam_rig.add_trauma(0.45 if is_weak else 0.22)
			_vfx.spawn_damage_number(boss_node.position + Vector3(0.3, 3.2, 0.4), ("WEAK! -%d" % dmg) if is_weak else ("-%d" % dmg), "weak" if is_weak else "normal")
			AdaptiveBGM.duck_for_impact(0.22, -6.0)
			_banner_lbl.text = "%s %d!" % [("WEAK! " if is_weak else ""), dmg]
			_banner_timer = 1.3
		AudioSynth.play_hit_or_break(triggered_break, is_weak)

		if is_boss_fight and not boss_phase2 and boss_hp > 0 and boss_hp <= int(boss_max_hp * 0.5):
			boss_phase2 = true
			boss_max_shield = 8
			AdaptiveBGM.set_mood("boss_p2")
			_banner_lbl.text = GameState.t("碎钟鸣响 · 二阶段极光觉醒！", "PHASE 2 · EMBERBELL AWAKENING!")
			_banner_timer = 2.2
			phase2_bark_requested.emit()

		if boss_hp <= 0:
			battle_over = true
			var rewards := GameState.award_battle_victory(enemy_id)
			for actor in party_actors:
				actor.play_state("victory", true)
			var lv_note := ""
			if bool(rewards.get("leveled_up", false)):
				lv_note = GameState.t(" · ★ 全队升至 Lv.%d!" % int(rewards["new_level"]), " · ★ LEVEL UP Lv.%d!" % int(rewards["new_level"]))
			_banner_lbl.text = GameState.t(
				"讨伐胜利！+%dG · +%d EXP%s  按 [Enter]/[F1] 返回" % [rewards["gold"], rewards["exp"], lv_note],
				"VICTORY! +%dG · +%d EXP%s  Press [Enter]/[F1]" % [rewards["gold"], rewards["exp"], lv_note]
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
			_vfx.spawn_skill_vfx("fire" if boss_phase2 else "sword", boss_node.position + Vector3(0, 1.8, 0), party_nodes[target_i].position + Vector3(0, 1.1, 0), 1)
			_vfx.spawn_damage_number(party_nodes[target_i].position + Vector3(0, 2.3, 0), "-%d" % dmg, "enemy_hit")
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

	var cmds := _get_active_commands()
	if event.is_action_pressed("boost_up"):
		_adjust_boost(1)
	elif event.is_action_pressed("boost_down"):
		_adjust_boost(-1)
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
