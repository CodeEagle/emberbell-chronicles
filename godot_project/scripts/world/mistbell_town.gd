class_name MistbellTownScene
extends Node3D
## Scene 1: 雾钟镇 (Mistbell Town) — True-3D Matte Pixel Diorama Exploration
## Features:
## - Blender 5.1 modular .glb Teahouse Inn (with 0.45s smooth roof dissolve!), Stone Bridge, Mistbell Clocktower,
##   and 128-card curved bowl-leaf Pine & Autumn Maple trees (ZERO clay spheres!)
## - Fixed -29 deg telephoto HD2DCameraRig with Tilt-Shift Bokeh DoF
## - 4-member pixel party trailing Lin Jin + 4-surface footsteps (stone/wood/grass/water)
## - Warm golden behind-wall silhouette rim shader (`occluded_silhouette.gdshader`)
## - Interactive Shrine Portal to enter Boss Sanctum Battle (`[E]` or `[F2]`)

signal enter_boss_battle

var cam_rig: HD2DCameraRig
var leader := Node3D.new()
var party_nodes: Array[Node3D] = []
var party_sprites: Array[Sprite3D] = []
var leader_rim_mesh: MeshInstance3D
var leader_rim_mat: ShaderMaterial
var trail: Array[Vector3] = []

var inn_roof_node: Node3D
var inn_roof_mats: Array[StandardMaterial3D] = []
var roof_alpha: float = 1.0
var roof_dissolve_duration: float = 0.45

var _step_accum: float = 0.0
var _walk_phase: float = 0.0
var _hud_layer := CanvasLayer.new()
var _prompt_label := Label.new()
var _toast_label := Label.new()
var _toast_timer: float = 0.0
var _lantern_lights: Array[OmniLight3D] = []
var _portal_pos := Vector3(0.0, 0.2, -7.2)


func _ready() -> void:
	add_child(HD2DSceneHelpers.build_hd2d_environment(false))
	_build_lighting()
	_build_world_diorama()
	_build_party()
	_build_camera()
	_build_hud()


func _build_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 0.74
	sun.rotation_degrees = Vector3(-42.0, -34.0, 0.0)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.8
	add_child(sun)


func _build_world_diorama() -> void:
	# 1. Matte Flagstone Plaza + Forest Grass Floor (roughness = 0.98!)
	var plaza := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(15.0, 0.5, 11.0)
	plaza.mesh = pm
	plaza.position = Vector3(0.5, -0.25, 1.0)
	plaza.material_override = HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(7, 5, 1))
	add_child(plaza)

	var meadow := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(54.0, 44.0)
	meadow.mesh = gm
	meadow.position = Vector3(0.0, -0.52, -2.0)
	meadow.material_override = HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_grass.png", Vector3(24, 20, 1))
	add_child(meadow)

	# 2. Animated Pixel-Stepped Misty Stream running beneath the Arched Stone Bridge
	var stream := MeshInstance3D.new()
	var sm := PlaneMesh.new()
	sm.size = Vector2(6.5, 36.0)
	stream.mesh = sm
	stream.position = Vector3(-9.5, -0.34, -1.0)
	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://shaders/hd2d_water.gdshader")
	stream.material_override = water_mat
	add_child(stream)

	# 3. Real Blender 5.1 Modular GLB Buildings & Architecture
	var inn := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_teahouse_inn.glb", Vector3(1.15, 1.15, 1.15))
	inn.position = Vector3(5.6, 0.0, -3.2)
	add_child(inn)
	_bind_detachable_roof(inn)

	var tower := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_bell_tower.glb", Vector3(1.15, 1.15, 1.15))
	tower.position = Vector3(0.0, 0.0, -8.2)
	add_child(tower)

	var bridge := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_stone_bridge.glb", Vector3(1.15, 1.15, 1.15))
	bridge.position = Vector3(-9.4, -0.22, 1.2)
	add_child(bridge)

	# 4. Curved Bowl-Leaf Pixel Trees framing Foreground (for bokeh!), Midground & Misty Background
	var pine_spots := [
		Vector3(-14.5, -0.5, -5.5), Vector3(-12.5, -0.5, -9.0), Vector3(-5.8, -0.5, -8.6),
		Vector3(6.2, -0.5, -9.8), Vector3(11.8, -0.5, -6.5), Vector3(-6.2, -0.5, 7.6),
	]
	for p in pine_spots:
		var tree := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_tree_pine.glb", Vector3(1.25, 1.25, 1.25))
		tree.position = p
		tree.rotation_degrees.y = fmod(absf(p.x * 37.0 + p.z * 19.0), 360.0)
		add_child(tree)

	var maple_spots := [
		Vector3(-4.4, -0.2, -4.4), Vector3(11.2, -0.2, 1.5),
		Vector3(4.8, -0.4, 7.8), Vector3(-13.8, -0.5, 4.2),
	]
	for p in maple_spots:
		var tree := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_tree_maple.glb", Vector3(1.18, 1.18, 1.18))
		tree.position = p
		tree.rotation_degrees.y = fmod(absf(p.x * 53.0 + p.z * 29.0), 360.0)
		add_child(tree)

	# 5. Warm Glowing Amber Lantern Point Lights + Jade Shrine Portal Beacon
	var lantern_coords := [
		Vector3(4.8, 2.5, 0.2), Vector3(-5.6, 2.2, 2.8), Vector3(-12.8, 2.2, 2.8),
		Vector3(-2.4, 2.1, -4.8), Vector3(2.4, 2.1, -4.8),
	]
	for lc in lantern_coords:
		var l := HD2DSceneHelpers.make_warm_lantern_light(lc, Color(1.0, 0.74, 0.34), 3.2, 8.5)
		add_child(l)
		_lantern_lights.append(l)

	# Glowing Jade Portal Ring in front of Mistbell Clocktower (Boss Sanctum entrance)
	var portal_ring := MeshInstance3D.new()
	var qm := PlaneMesh.new()
	qm.size = Vector2(2.6, 2.6)
	portal_ring.mesh = qm
	portal_ring.position = _portal_pos + Vector3(0, 0.05, 0)
	var pmat := ShaderMaterial.new()
	pmat.shader = load("res://shaders/boost_aura.gdshader")
	pmat.set_shader_parameter("ring_color", Color(0.28, 0.90, 0.78, 0.9))
	pmat.set_shader_parameter("boost_level", 1.5)
	portal_ring.material_override = pmat
	add_child(portal_ring)
	add_child(HD2DSceneHelpers.make_warm_lantern_light(_portal_pos + Vector3(0, 1.4, 0), Color(0.29, 0.88, 0.78), 3.4, 7.0))


func _bind_detachable_roof(inn_root: Node3D) -> void:
	inn_roof_node = inn_root.find_child("Roof", true, false) as Node3D
	if inn_roof_node == null:
		return
	for n in [inn_roof_node] + inn_roof_node.find_children("*", "MeshInstance3D", true, false):
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					dup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					mi.set_surface_override_material(s, dup)
					inn_roof_mats.append(dup)


func _build_party() -> void:
	leader.name = "PartyLeader"
	leader.position = GameState.player_town_pos
	add_child(leader)

	for i in range(GameState.party.size()):
		var holder := leader if i == 0 else Node3D.new()
		if i > 0:
			holder.position = leader.position + Vector3(-1.55 * i, 0.0, 0.28 * i)
			add_child(holder)
		var sp := HD2DSceneHelpers.make_pixel_sprite3d(GameState.party[i]["sprite"], 0.0096)
		holder.add_child(sp)
		# Soft dark-indigo contact shadow ellipse under every traveler
		var sh := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.36
		cm.bottom_radius = 0.36
		cm.height = 0.02
		sh.mesh = cm
		sh.position = Vector3(0, 0.02, 0)
		var sh_mat := StandardMaterial3D.new()
		sh_mat.albedo_color = Color(0.08, 0.11, 0.18, 0.55)
		sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sh_mat.roughness = 0.98
		sh.material_override = sh_mat
		holder.add_child(sh)

		party_nodes.append(holder)
		party_sprites.append(sp)

	# Behind-wall warm golden silhouette rim on Party Leader (HD2D-CAM-01)
	leader_rim_mesh = MeshInstance3D.new()
	var rq := QuadMesh.new()
	rq.size = Vector2(1.45, 2.25)
	leader_rim_mesh.mesh = rq
	leader_rim_mesh.position = Vector3(0, 1.12, 0.01)
	leader_rim_mat = ShaderMaterial.new()
	leader_rim_mat.shader = load("res://shaders/occluded_silhouette.gdshader")
	leader_rim_mat.set_shader_parameter("sprite_tex", party_sprites[0].texture)
	leader_rim_mat.set_shader_parameter("rim_strength", 0.0)
	leader_rim_mesh.material_override = leader_rim_mat
	leader.add_child(leader_rim_mesh)

	for k in range(48):
		trail.append(leader.position + Vector3(-k * 0.145, 0, k * 0.026))


func _build_camera() -> void:
	cam_rig = HD2DCameraRig.new()
	cam_rig.target = leader
	cam_rig.pitch_degrees = -29.0
	cam_rig.default_fov = 24.5
	cam_rig.distance = 24.5
	add_child(cam_rig)


func _build_hud() -> void:
	add_child(_hud_layer)
	var root_ui := Control.new()
	root_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_layer.add_child(root_ui)

	var top_bar := Label.new()
	top_bar.text = GameState.t("雾钟镇 · 镇钟广场   |   WASD 移动 · E 进入碎钟祭坛 Boss 战 · F5 存档 · L 中/EN", "Mistbell Town Plaza   |   WASD Move · E Boss Sanctum · F5 Save · L ZH/EN")
	top_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top_bar.offset_left = 34
	top_bar.offset_top = 24
	top_bar.add_theme_font_size_override("font_size", 24)
	top_bar.add_theme_color_override("font_color", Color(0.95, 0.91, 0.80))
	top_bar.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.14))
	top_bar.add_theme_constant_override("outline_size", 6)
	root_ui.add_child(top_bar)

	_prompt_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt_label.offset_top = -62
	_prompt_label.offset_bottom = -20
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 24)
	_prompt_label.add_theme_color_override("font_color", Color(0.98, 0.82, 0.36))
	_prompt_label.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.12))
	_prompt_label.add_theme_constant_override("outline_size", 6)
	root_ui.add_child(_prompt_label)

	_toast_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_toast_label.offset_left = 34
	_toast_label.offset_top = 62
	_toast_label.add_theme_font_size_override("font_size", 20)
	_toast_label.add_theme_color_override("font_color", Color(0.32, 0.90, 0.78))
	root_ui.add_child(_toast_label)


func _detect_surface(pos: Vector3) -> String:
	if pos.x < -5.8 and pos.x > -12.8:
		return "wood" if absf(pos.z - 1.2) < 2.2 else "water"
	if pos.x > 2.2 and pos.z < -0.5 and pos.z > -6.0:
		return "wood"
	if absf(pos.x - 0.5) < 7.4 and absf(pos.z - 1.0) < 5.4:
		return "stone"
	return "grass"


func _process(delta: float) -> void:
	var dir := Vector3(
		Input.get_axis("move_left", "move_right"),
		0.0,
		Input.get_axis("move_up", "move_down")
	)
	var moving := dir.length() > 0.08
	if moving:
		dir = dir.normalized()
		leader.position += dir * 5.6 * delta
		leader.position.x = clampf(leader.position.x, -13.5, 11.5)
		leader.position.z = clampf(leader.position.z, -7.8, 6.2)
		GameState.player_town_pos = leader.position
		if absf(dir.x) > 0.1:
			party_sprites[0].flip_h = dir.x > 0.0
		trail.push_front(leader.position)
		if trail.size() > 64:
			trail.pop_back()
		_walk_phase += delta * 11.0
		_step_accum += delta
		if _step_accum >= 0.34:
			_step_accum = 0.0
			AudioSynth.play_footstep(_detect_surface(leader.position))
	else:
		_walk_phase += delta * 2.4

	# Animate 4-hero following chain & subtle breathing bob
	for i in range(party_nodes.size()):
		if i > 0:
			var t_idx := mini(trail.size() - 1, i * 11)
			var dest := trail[t_idx]
			var prev_x := party_nodes[i].position.x
			party_nodes[i].position = party_nodes[i].position.lerp(dest, minf(1.0, delta * 9.0))
			if absf(party_nodes[i].position.x - prev_x) > 0.005:
				party_sprites[i].flip_h = party_nodes[i].position.x > prev_x
		var bob := absf(sin(_walk_phase - i * 0.7)) * (0.10 if moving else 0.025)
		party_sprites[i].position.y = bob

	# HD2D-CAM-01: Smooth 0.45s roof dissolve when near/inside Teahouse Inn + golden rim behind walls!
	var inside_inn := leader.position.x > 1.8 and leader.position.x < 9.2 and leader.position.z > -6.6 and leader.position.z < 0.8
	var target_roof := 0.12 if inside_inn else 1.0
	roof_alpha = move_toward(roof_alpha, target_roof, delta / maxf(0.1, roof_dissolve_duration))
	for rm in inn_roof_mats:
		rm.albedo_color.a = roof_alpha

	var behind_wall := leader.position.z < -5.8 and absf(leader.position.x) < 2.4
	leader_rim_mat.set_shader_parameter("rim_strength", 0.85 if behind_wall else 0.0)

	# Warm lantern flicker
	var t_sec := Time.get_ticks_msec() * 0.004
	for idx in range(_lantern_lights.size()):
		_lantern_lights[idx].light_energy = 3.0 + sin(t_sec + idx * 1.9) * 0.35

	# Portal proximity prompt
	var near_portal := leader.position.distance_to(_portal_pos) < 3.6
	if near_portal:
		_prompt_label.text = GameState.t("[E] 踏入碎钟祭坛 · 挑战《碎钟山神》", "[E] Enter Shattered Bell Sanctum Boss")
		if Input.is_action_just_pressed("interact"):
			AudioSynth.play_ui_tick()
			enter_boss_battle.emit()
	else:
		_prompt_label.text = GameState.t("提示：向北走近翠色法阵或按 [F2] 直接体验《碎钟山神》Boss 战", "Tip: Walk north to the Jade Portal or press [F2] for Boss Battle")

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F2:
			enter_boss_battle.emit()
		elif event.keycode == KEY_F5:
			if GameState.save_game():
				_toast_label.text = GameState.t("已保存进度至 user://emberbell_save_0.json", "Saved to user://emberbell_save_0.json")
				_toast_timer = 2.6
				AudioSynth.play_ui_tick()
		elif event.keycode == KEY_L:
			GameState.locale = "en" if GameState.locale == "zh" else "zh"
			AudioSynth.play_ui_tick()
		elif event.keycode == KEY_M:
			GameState.muted = not GameState.muted
