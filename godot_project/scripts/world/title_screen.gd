class_name TitleScreenScene
extends Node3D
## Diegetic Live-3D HD-2D Title Screen Diorama
## Features:
## - Real Blender 5.1 matte .glb Bell Tower, Teahouse Inn, Autumn Maples & Curved-Leaf Pines
## - Matte flagstone courtyard, warm amber lantern OmniLight3Ds, glowing jade shrine aura, 24 golden fireflies
## - HD2DCameraRig (pitch = -26.0, fov = 24.5, real Bokeh DoF) with gentle cinematic sway (respects reduced_motion)
## - Anchor-locked Octopath-style bilingual Title Crest & Clickable/Keyboard/Gamepad Menu Overlay
## - Deterministic `setup_capture_pose()` helper for automated visual verification

signal start_new_game
signal continue_game
signal locale_toggled

const FIREFLY_COUNT: int = 24
const STICK_DEADZONE: float = 0.55
const STICK_REPEAT_COOLDOWN: float = 0.22

var cam_rig: HD2DCameraRig
var _cam_target := Node3D.new()
var _cam_base_pos := Vector3(0.4, 1.15, -2.6)

var _lantern_lights: Array[OmniLight3D] = []
var _fireflies: Array[Dictionary] = []
var _shrine_light: OmniLight3D

var _elapsed: float = 0.0
var _capture_frozen: bool = false
var _stick_cooldown: float = 0.0

# Overlay UI nodes
var _ui_layer := CanvasLayer.new()
var _crest_emblem := Label.new()
var _title_zh := Label.new()
var _title_en := Label.new()
var _subtitle_lbl := Label.new()
var _footer_hint := Label.new()

var _menu_buttons: Array[Button] = []
var _btn_new_game: Button
var _btn_continue: Button
var _btn_locale: Button
var _btn_quit: Button
var _selected_btn_idx: int = 0

var _style_normal: StyleBoxFlat
var _style_hover: StyleBoxFlat
var _style_pressed: StyleBoxFlat
var _style_selected: StyleBoxFlat
var _style_disabled: StyleBoxFlat


func _ready() -> void:
	add_child(HD2DSceneHelpers.build_hd2d_environment(false))
	_build_lighting()
	_build_diorama()
	_build_fireflies()
	_build_camera()
	_build_overlay_ui()
	refresh_save_availability()
	_refresh_labels()
	_select_initial_button()


func _build_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "DuskSunLight"
	sun.light_color = Color(1.0, 0.84, 0.62)
	sun.light_energy = 0.72
	sun.rotation_degrees = Vector3(-38.0, -32.0, 0.0)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.8
	add_child(sun)


func _build_diorama() -> void:
	# 1. Surrounding Dusk Meadow (matte roughness >= 0.98, nearest pixel texture)
	var meadow := MeshInstance3D.new()
	meadow.name = "DuskMeadow"
	var gm := PlaneMesh.new()
	gm.size = Vector2(60.0, 50.0)
	meadow.mesh = gm
	meadow.position = Vector3(0.0, -0.52, -3.5)
	meadow.material_override = HD2DSceneHelpers.make_matte_ground_material(
		"res://assets/textures/hd2d/px_grass.png", Vector3(26, 22, 1)
	)
	add_child(meadow)

	# 2. Matte Stone Courtyard Plaza + Raised Bell-Tower Dais
	var flag_mat := HD2DSceneHelpers.make_matte_ground_material(
		"res://assets/textures/hd2d/px_stone_flag.png", Vector3(7, 5, 1)
	)
	var courtyard := MeshInstance3D.new()
	courtyard.name = "StoneCourtyard"
	var cm := BoxMesh.new()
	cm.size = Vector3(16.0, 0.5, 12.0)
	courtyard.mesh = cm
	courtyard.position = Vector3(0.4, -0.25, -1.6)
	courtyard.material_override = flag_mat
	add_child(courtyard)

	var dais := MeshInstance3D.new()
	dais.name = "BellTowerDais"
	var dm := BoxMesh.new()
	dm.size = Vector3(8.2, 0.34, 6.2)
	dais.mesh = dm
	dais.position = Vector3(-0.3, 0.08, -7.2)
	dais.material_override = HD2DSceneHelpers.make_matte_ground_material(
		"res://assets/textures/hd2d/px_stone_flag.png", Vector3(4, 3, 1)
	)
	add_child(dais)

	# 3. Existing Blender 5.1 Matte .glb Architecture
	var bell_tower := HD2DSceneHelpers.load_glb_matte(
		"res://assets/models/hd2d_bell_tower.glb", Vector3(1.22, 1.22, 1.22)
	)
	bell_tower.name = "MistbellTower"
	bell_tower.position = Vector3(-0.3, 0.24, -7.4)
	add_child(bell_tower)

	var teahouse := HD2DSceneHelpers.load_glb_matte(
		"res://assets/models/hd2d_teahouse_inn.glb", Vector3(1.12, 1.12, 1.12)
	)
	teahouse.name = "TeahouseInn"
	teahouse.position = Vector3(6.8, 0.0, -3.6)
	teahouse.rotation_degrees.y = -18.0
	add_child(teahouse)

	# 4. Curved-Leaf Autumn Maples & Pines (mid-ground + soft bokeh foreground edges)
	var maple_spots := [
		{"pos": Vector3(-5.8, -0.24, -4.6), "scale": 1.24, "rot": 22.0},
		{"pos": Vector3(-8.4, -0.45, 1.6), "scale": 1.28, "rot": 118.0},
		{"pos": Vector3(10.6, -0.36, 0.8), "scale": 1.20, "rot": 210.0},
		{"pos": Vector3(5.6, -0.35, -8.8), "scale": 1.15, "rot": 65.0},
		{"pos": Vector3(-6.4, -0.45, 5.4), "scale": 1.18, "rot": 304.0},
	]
	for entry in maple_spots:
		var s: float = entry["scale"]
		var maple := HD2DSceneHelpers.load_glb_matte(
			"res://assets/models/hd2d_tree_maple.glb", Vector3(s, s, s)
		)
		maple.position = entry["pos"]
		maple.rotation_degrees.y = entry["rot"]
		add_child(maple)

	var pine_spots := [
		{"pos": Vector3(-11.2, -0.50, -6.2), "scale": 1.32, "rot": 15.0},
		{"pos": Vector3(-7.4, -0.50, -10.4), "scale": 1.38, "rot": 88.0},
		{"pos": Vector3(3.4, -0.50, -11.4), "scale": 1.34, "rot": 144.0},
		{"pos": Vector3(11.4, -0.50, -7.4), "scale": 1.30, "rot": 240.0},
		{"pos": Vector3(9.4, -0.50, 5.6), "scale": 1.22, "rot": 325.0},
	]
	for entry in pine_spots:
		var s: float = entry["scale"]
		var pine := HD2DSceneHelpers.load_glb_matte(
			"res://assets/models/hd2d_tree_pine.glb", Vector3(s, s, s)
		)
		pine.position = entry["pos"]
		pine.rotation_degrees.y = entry["rot"]
		add_child(pine)

	# 5. Courtyard Lantern Posts + Warm Amber OmniLight3Ds
	var lantern_posts := [
		Vector3(-3.4, 0.0, -4.4),
		Vector3(2.8, 0.0, -4.4),
		Vector3(4.6, 0.0, -0.5),
		Vector3(-4.6, 0.0, 0.4),
	]
	for pos in lantern_posts:
		_spawn_courtyard_lantern(pos)

	# Extra warm eaves bounce light near the Teahouse & Bell Tower
	var teahouse_glow := HD2DSceneHelpers.make_warm_lantern_light(
		Vector3(5.3, 2.5, -1.6), Color(1.0, 0.74, 0.34), 3.1, 8.8
	)
	add_child(teahouse_glow)
	_lantern_lights.append(teahouse_glow)

	var tower_belfry_glow := HD2DSceneHelpers.make_warm_lantern_light(
		Vector3(-0.3, 5.2, -6.4), Color(1.0, 0.78, 0.38), 2.8, 9.0
	)
	add_child(tower_belfry_glow)
	_lantern_lights.append(tower_belfry_glow)

	# 6. Glowing Jade Shrine Aura in the Courtyard Forefront before the Bell Tower
	_build_jade_shrine_aura(Vector3(-0.3, 0.02, -3.2))


func _spawn_courtyard_lantern(base_pos: Vector3) -> void:
	var post_root := Node3D.new()
	post_root.position = base_pos
	add_child(post_root)

	var wood_mat := HD2DSceneHelpers.make_matte_ground_material(
		"res://assets/textures/hd2d/px_wood_beam.png", Vector3(1, 2, 1)
	)
	var pole := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.18, 2.2, 0.18)
	pole.mesh = pm
	pole.position = Vector3(0.0, 1.1, 0.0)
	pole.material_override = wood_mat
	post_root.add_child(pole)

	var cap := MeshInstance3D.new()
	var cap_m := BoxMesh.new()
	cap_m.size = Vector3(0.54, 0.12, 0.54)
	cap.mesh = cap_m
	cap.position = Vector3(0.0, 2.22, 0.0)
	cap.material_override = wood_mat
	post_root.add_child(cap)

	var lamp := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.32, 0.42, 0.32)
	lamp.mesh = lm
	lamp.position = Vector3(0.0, 1.94, 0.0)
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.88, 0.56)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.74, 0.30)
	lamp_mat.emission_energy_multiplier = 2.6
	lamp_mat.roughness = 0.96
	lamp.material_override = lamp_mat
	post_root.add_child(lamp)

	var light := HD2DSceneHelpers.make_warm_lantern_light(
		base_pos + Vector3(0.0, 2.0, 0.0), Color(1.0, 0.74, 0.34), 3.0, 8.2
	)
	add_child(light)
	_lantern_lights.append(light)


func _build_jade_shrine_aura(center: Vector3) -> void:
	var aura_ring := MeshInstance3D.new()
	aura_ring.name = "JadeShrineAura"
	var qm := PlaneMesh.new()
	qm.size = Vector2(3.4, 3.4)
	aura_ring.mesh = qm
	aura_ring.position = center + Vector3(0.0, 0.04, 0.0)
	var pmat := ShaderMaterial.new()
	pmat.shader = load("res://shaders/boost_aura.gdshader")
	pmat.set_shader_parameter("ring_color", Color(0.28, 0.92, 0.78, 0.92))
	pmat.set_shader_parameter("boost_level", 1.7)
	aura_ring.material_override = pmat
	add_child(aura_ring)

	# Small carved jade stone shrine plinth at the heart of the aura
	var plinth := MeshInstance3D.new()
	var plm := CylinderMesh.new()
	plm.top_radius = 0.48
	plm.bottom_radius = 0.62
	plm.height = 0.34
	plinth.mesh = plm
	plinth.position = center + Vector3(0.0, 0.17, 0.0)
	plinth.material_override = HD2DSceneHelpers.make_matte_ground_material(
		"res://assets/textures/hd2d/px_stone_flag.png", Vector3(2, 1, 1)
	)
	add_child(plinth)

	var crystal := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.28, 0.56, 0.28)
	crystal.mesh = cm
	crystal.position = center + Vector3(0.0, 0.68, 0.0)
	crystal.rotation_degrees = Vector3(12.0, 45.0, 10.0)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.48, 0.98, 0.86)
	cmat.emission_enabled = true
	cmat.emission = Color(0.26, 0.92, 0.78)
	cmat.emission_energy_multiplier = 2.8
	cmat.roughness = 0.96
	crystal.material_override = cmat
	add_child(crystal)

	_shrine_light = HD2DSceneHelpers.make_warm_lantern_light(
		center + Vector3(0.0, 1.35, 0.0), Color(0.28, 0.92, 0.80), 3.4, 7.8
	)
	add_child(_shrine_light)


func _build_fireflies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261218

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(1.0, 0.93, 0.56)
	gold_mat.emission_enabled = true
	gold_mat.emission = Color(1.0, 0.82, 0.32)
	gold_mat.emission_energy_multiplier = 3.4
	gold_mat.roughness = 0.98

	var warm_amber_mat := StandardMaterial3D.new()
	warm_amber_mat.albedo_color = Color(1.0, 0.86, 0.44)
	warm_amber_mat.emission_enabled = true
	warm_amber_mat.emission = Color(0.98, 0.72, 0.26)
	warm_amber_mat.emission_energy_multiplier = 3.1
	warm_amber_mat.roughness = 0.98

	var anchors := [
		Vector3(-0.3, 1.4, -3.2),
		Vector3(3.4, 1.8, -2.6),
		Vector3(-3.8, 1.5, -2.2),
		Vector3(1.2, 2.2, -5.8),
		Vector3(-2.6, 2.0, -5.4),
		Vector3(4.6, 1.3, 0.2),
		Vector3(-4.4, 1.3, 0.6),
		Vector3(0.4, 1.1, -0.4),
	]

	for i in range(FIREFLY_COUNT):
		var anchor: Vector3 = anchors[i % anchors.size()]
		var base := anchor + Vector3(
			rng.randf_range(-1.9, 1.9),
			rng.randf_range(-0.35, 1.15),
			rng.randf_range(-1.8, 1.8)
		)
		var mote := MeshInstance3D.new()
		mote.name = "GoldenFirefly_%02d" % i
		var bm := BoxMesh.new()
		var sz := rng.randf_range(0.068, 0.108)
		bm.size = Vector3(sz, sz, sz)
		mote.mesh = bm
		mote.material_override = gold_mat if (i % 3 != 0) else warm_amber_mat
		mote.position = base
		add_child(mote)
		_fireflies.append({
			"node": mote,
			"base": base,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.85, 1.75),
			"amp": Vector3(
				rng.randf_range(0.28, 0.68),
				rng.randf_range(0.18, 0.48),
				rng.randf_range(0.24, 0.60)
			),
		})


func _build_camera() -> void:
	_cam_target.name = "TitleCameraTarget"
	_cam_target.position = _cam_base_pos
	add_child(_cam_target)

	cam_rig = HD2DCameraRig.new()
	cam_rig.name = "HD2DCameraRig"
	cam_rig.target = _cam_target
	cam_rig.pitch_degrees = -26.0
	cam_rig.default_fov = 24.5
	cam_rig.focus_height = 0.65
	cam_rig.distance = 22.0
	cam_rig.follow_speed = 3.2
	cam_rig.focus_margin = 3.2
	cam_rig.blur_amount = 0.072
	cam_rig.near_transition = 4.6
	cam_rig.far_transition = 9.0
	cam_rig.follow_bounds = Rect2(-8.0, -8.0, 16.0, 14.0)
	add_child(cam_rig)
	cam_rig.snap_to_target()


func _build_overlay_ui() -> void:
	_ui_layer.name = "TitleOverlayLayer"
	_ui_layer.layer = 20
	add_child(_ui_layer)

	var root := Control.new()
	root.name = "TitleRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(root)

	# Soft atmospheric top & bottom readability scrims (leave diorama center crystal clear)
	var top_scrim := ColorRect.new()
	top_scrim.anchor_left = 0.0
	top_scrim.anchor_top = 0.0
	top_scrim.anchor_right = 1.0
	top_scrim.anchor_bottom = 0.30
	top_scrim.color = Color(0.03, 0.05, 0.09, 0.46)
	top_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_scrim)

	var bot_scrim := ColorRect.new()
	bot_scrim.anchor_left = 0.0
	bot_scrim.anchor_top = 0.66
	bot_scrim.anchor_right = 1.0
	bot_scrim.anchor_bottom = 1.0
	bot_scrim.color = Color(0.03, 0.05, 0.09, 0.56)
	bot_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bot_scrim)

	# --- Upper-Center Ornate Bilingual Title Crest ---
	var crest_box := CenterContainer.new()
	crest_box.anchor_left = 0.0
	crest_box.anchor_top = 0.05
	crest_box.anchor_right = 1.0
	crest_box.anchor_bottom = 0.33
	crest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crest_box)

	var crest_panel := PanelContainer.new()
	crest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var crest_style := StyleBoxFlat.new()
	crest_style.bg_color = Color(0.06, 0.09, 0.14, 0.64)
	crest_style.border_color = Color(0.86, 0.70, 0.36, 0.82)
	crest_style.border_width_top = 2
	crest_style.border_width_bottom = 2
	crest_style.border_width_left = 0
	crest_style.border_width_right = 0
	crest_style.set_corner_radius_all(4)
	crest_style.content_margin_left = 54.0
	crest_style.content_margin_right = 54.0
	crest_style.content_margin_top = 18.0
	crest_style.content_margin_bottom = 18.0
	crest_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	crest_style.shadow_size = 16
	crest_panel.add_theme_stylebox_override("panel", crest_style)
	crest_box.add_child(crest_panel)

	var crest_vbox := VBoxContainer.new()
	crest_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	crest_vbox.add_theme_constant_override("separation", 6)
	crest_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest_panel.add_child(crest_vbox)

	_crest_emblem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crest_emblem.add_theme_font_size_override("font_size", 16)
	_crest_emblem.add_theme_color_override("font_color", Color(0.38, 0.90, 0.78))
	_crest_emblem.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.09))
	_crest_emblem.add_theme_constant_override("outline_size", 3)
	crest_vbox.add_child(_crest_emblem)

	_title_zh.text = "烬 钟 旅 人"
	_title_zh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_zh.add_theme_font_size_override("font_size", 66)
	_title_zh.add_theme_color_override("font_color", Color(0.98, 0.87, 0.54))
	_title_zh.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.11))
	_title_zh.add_theme_constant_override("outline_size", 8)
	crest_vbox.add_child(_title_zh)

	_title_en.text = "E M B E R B E L L   C H R O N I C L E S"
	_title_en.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_en.add_theme_font_size_override("font_size", 22)
	_title_en.add_theme_color_override("font_color", Color(0.92, 0.86, 0.72))
	_title_en.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.09))
	_title_en.add_theme_constant_override("outline_size", 4)
	crest_vbox.add_child(_title_en)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(520.0, 2.0)
	rule.color = Color(0.86, 0.69, 0.34, 0.78)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest_vbox.add_child(rule)

	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.add_theme_font_size_override("font_size", 19)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.82, 0.79, 0.69))
	_subtitle_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.09))
	_subtitle_lbl.add_theme_constant_override("outline_size", 3)
	crest_vbox.add_child(_subtitle_lbl)

	# --- Lower-Center Octopath-Style Clickable Button Menu ---
	var menu_anchor := CenterContainer.new()
	menu_anchor.anchor_left = 0.0
	menu_anchor.anchor_top = 0.62
	menu_anchor.anchor_right = 1.0
	menu_anchor.anchor_bottom = 0.92
	menu_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(menu_anchor)

	var menu_panel := PanelContainer.new()
	menu_panel.custom_minimum_size = Vector2(460.0, 0.0)
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.07, 0.10, 0.15, 0.90)
	frame_style.border_color = Color(0.84, 0.67, 0.34, 0.95)
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(6)
	frame_style.content_margin_left = 26.0
	frame_style.content_margin_right = 26.0
	frame_style.content_margin_top = 18.0
	frame_style.content_margin_bottom = 18.0
	frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	frame_style.shadow_size = 16
	menu_panel.add_theme_stylebox_override("panel", frame_style)
	menu_anchor.add_child(menu_panel)

	var menu_vbox := VBoxContainer.new()
	menu_vbox.add_theme_constant_override("separation", 10)
	menu_panel.add_child(menu_vbox)

	_init_button_styles()

	_btn_new_game = _create_menu_button("BtnNewGame", _on_new_game_pressed)
	_btn_continue = _create_menu_button("BtnContinue", _on_continue_pressed)
	_btn_locale = _create_menu_button("BtnLocale", _on_locale_pressed)
	_btn_quit = _create_menu_button("BtnQuit", _on_quit_pressed)

	_menu_buttons = [_btn_new_game, _btn_continue, _btn_locale, _btn_quit]
	for btn in _menu_buttons:
		menu_vbox.add_child(btn)

	if OS.has_feature("web"):
		_btn_quit.visible = false
		_btn_quit.disabled = true

	# --- Bottom Control Hint Bar ---
	_footer_hint.anchor_left = 0.0
	_footer_hint.anchor_top = 0.935
	_footer_hint.anchor_right = 1.0
	_footer_hint.anchor_bottom = 0.985
	_footer_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_footer_hint.add_theme_font_size_override("font_size", 17)
	_footer_hint.add_theme_color_override("font_color", Color(0.76, 0.74, 0.66))
	_footer_hint.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.09))
	_footer_hint.add_theme_constant_override("outline_size", 3)
	_footer_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_footer_hint)


func _init_button_styles() -> void:
	_style_normal = StyleBoxFlat.new()
	_style_normal.bg_color = Color(0.11, 0.15, 0.22, 0.78)
	_style_normal.border_color = Color(0.36, 0.42, 0.48, 0.62)
	_style_normal.set_border_width_all(1)
	_style_normal.set_corner_radius_all(4)
	_style_normal.content_margin_left = 20.0
	_style_normal.content_margin_right = 20.0
	_style_normal.content_margin_top = 10.0
	_style_normal.content_margin_bottom = 10.0

	_style_selected = StyleBoxFlat.new()
	_style_selected.bg_color = Color(0.22, 0.19, 0.11, 0.96)
	_style_selected.border_color = Color(0.96, 0.78, 0.34, 1.0)
	_style_selected.set_border_width_all(2)
	_style_selected.set_corner_radius_all(4)
	_style_selected.content_margin_left = 20.0
	_style_selected.content_margin_right = 20.0
	_style_selected.content_margin_top = 10.0
	_style_selected.content_margin_bottom = 10.0

	_style_hover = _style_selected.duplicate() as StyleBoxFlat
	_style_hover.bg_color = Color(0.26, 0.22, 0.13, 0.98)

	_style_pressed = _style_selected.duplicate() as StyleBoxFlat
	_style_pressed.bg_color = Color(0.32, 0.26, 0.14, 1.0)

	_style_disabled = _style_normal.duplicate() as StyleBoxFlat
	_style_disabled.bg_color = Color(0.08, 0.10, 0.14, 0.45)
	_style_disabled.border_color = Color(0.24, 0.28, 0.32, 0.35)


func _create_menu_button(btn_name: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.custom_minimum_size = Vector2(400.0, 50.0)
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 23)
	btn.add_theme_color_override("font_color", Color(0.88, 0.87, 0.82))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.91, 0.56))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.91, 0.56))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.96, 0.76))
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.47, 0.50))
	btn.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.10))
	btn.add_theme_constant_override("outline_size", 3)
	btn.add_theme_stylebox_override("normal", _style_normal)
	btn.add_theme_stylebox_override("hover", _style_hover)
	btn.add_theme_stylebox_override("pressed", _style_pressed)
	btn.add_theme_stylebox_override("focus", _style_selected)
	btn.add_theme_stylebox_override("disabled", _style_disabled)

	btn.pressed.connect(callback)
	btn.mouse_entered.connect(func() -> void:
		var idx := _menu_buttons.find(btn)
		if idx >= 0 and _is_button_interactive(btn) and _selected_btn_idx != idx:
			_selected_btn_idx = idx
			_refresh_selection_visuals()
			_play_tick()
	)
	return btn


func _is_button_interactive(btn: Button) -> bool:
	return btn != null and btn.visible and not btn.disabled


func refresh_save_availability() -> void:
	var has_save := FileAccess.file_exists(GameState.SAVE_PATH)
	if _btn_continue != null:
		_btn_continue.visible = has_save
		_btn_continue.disabled = not has_save
	if _menu_buttons.is_empty():
		return
	if _selected_btn_idx < 0 or _selected_btn_idx >= _menu_buttons.size() or not _is_button_interactive(_menu_buttons[_selected_btn_idx]):
		_select_initial_button()
	else:
		_refresh_selection_visuals()


func refresh_ui() -> void:
	refresh_save_availability()
	_refresh_labels()
	_refresh_selection_visuals()


func _select_initial_button() -> void:
	_selected_btn_idx = 0
	for i in range(_menu_buttons.size()):
		if _is_button_interactive(_menu_buttons[i]):
			_selected_btn_idx = i
			break
	_refresh_selection_visuals()


func _refresh_labels() -> void:
	if _btn_new_game == null:
		return
	var is_zh := _is_zh()
	_crest_emblem.text = "❖  雾钟古镇 · 序章  ❖" if is_zh else "❖  MISTBELL TOWN · PROLOGUE  ❖"
	_subtitle_lbl.text = (
		"HD-2D 东方微光回合制 RPG · Chapter 1 Demo"
		if is_zh
		else "HD-2D Eastern Glimmer Turn-Based RPG · Chapter 1 Demo"
	)

	_btn_new_game.text = _format_btn_text(0, "开始旅程" if is_zh else "New Journey")
	_btn_continue.text = _format_btn_text(1, "继续旅程" if is_zh else "Continue")
	_btn_locale.text = _format_btn_text(2, "语言：简体中文" if is_zh else "Language: English")
	_btn_quit.text = _format_btn_text(3, "退出游戏" if is_zh else "Quit")

	if OS.has_feature("web"):
		_footer_hint.text = (
			"鼠标点击 / 触屏  ·  W/S · ↑/↓ · 十字键 选择  |  Enter / A 确认"
			if is_zh
			else "Click / Touch  ·  W/S · Up/Down · D-Pad Select  |  Enter / A Confirm"
		)
	else:
		_footer_hint.text = (
			"W/S · ↑/↓ · 手柄十字键 选择  |  Enter / A / 鼠标点击 确认"
			if is_zh
			else "W/S · Up/Down · D-Pad Select  |  Enter / A / Mouse Click Confirm"
		)


func _format_btn_text(idx: int, label_text: String) -> String:
	if idx == _selected_btn_idx:
		return "◆  %s  ◆" % label_text
	return label_text


func _refresh_selection_visuals() -> void:
	for i in range(_menu_buttons.size()):
		var btn := _menu_buttons[i]
		if btn == null:
			continue
		var is_sel := (i == _selected_btn_idx and _is_button_interactive(btn))
		btn.add_theme_stylebox_override("normal", _style_selected if is_sel else _style_normal)
		btn.add_theme_color_override("font_color", Color(1.0, 0.91, 0.56) if is_sel else Color(0.88, 0.87, 0.82))
	_refresh_labels()


func _move_selection(step: int) -> void:
	var count := _menu_buttons.size()
	if count == 0:
		return
	var next_idx := _selected_btn_idx
	for _attempt in range(count):
		next_idx = posmod(next_idx + step, count)
		if _is_button_interactive(_menu_buttons[next_idx]):
			break
	if next_idx != _selected_btn_idx:
		_selected_btn_idx = next_idx
		_refresh_selection_visuals()
		_play_tick()


func _activate_selected_button() -> void:
	if _selected_btn_idx < 0 or _selected_btn_idx >= _menu_buttons.size():
		return
	var btn := _menu_buttons[_selected_btn_idx]
	if not _is_button_interactive(btn):
		return
	match _selected_btn_idx:
		0:
			_on_new_game_pressed()
		1:
			_on_continue_pressed()
		2:
			_on_locale_pressed()
		3:
			_on_quit_pressed()


func _on_new_game_pressed() -> void:
	_play_tick()
	start_new_game.emit()


func _on_continue_pressed() -> void:
	if not FileAccess.file_exists(GameState.SAVE_PATH):
		refresh_save_availability()
		return
	_play_tick()
	continue_game.emit()


func _on_locale_pressed() -> void:
	_selected_btn_idx = 2
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and "locale" in gs:
		var next_loc := "en" if str(gs.get("locale")) == "zh" else "zh"
		gs.set("locale", next_loc)
	_play_tick()
	_refresh_selection_visuals()
	locale_toggled.emit()


func _on_quit_pressed() -> void:
	if OS.has_feature("web"):
		return
	_play_tick()
	if get_tree() != null:
		get_tree().quit(0)


func _process(delta: float) -> void:
	var safe_delta := clampf(delta, 0.0, 0.1)
	if not _capture_frozen:
		_elapsed += safe_delta
	var t := _elapsed

	var reduced := _is_reduced_motion()

	# 1. Slow gentle cinematic camera sway across the misty bell-tower plaza
	if not _capture_frozen and not reduced:
		var sway_x := sin(t * 0.24) * 1.35
		var sway_z := cos(t * 0.17) * 0.45
		var sway_y := sin(t * 0.31) * 0.08
		_cam_target.position = _cam_base_pos + Vector3(sway_x, sway_y, sway_z)
		if cam_rig != null:
			cam_rig.rack_focus_to(Vector3(-0.3, 1.3, -4.4), 0.35, sin(t * 0.19) * 3.8)
	else:
		_cam_target.position = _cam_base_pos
		if cam_rig != null:
			cam_rig.clear_focus_rack()

	# 2. Warm amber lantern flicker + jade shrine pulse
	var flick_scale := 0.25 if reduced else 1.0
	for i in range(_lantern_lights.size()):
		var l := _lantern_lights[i]
		l.light_energy = 3.0 + sin(t * 3.1 + float(i) * 1.47) * 0.18 * flick_scale
	if _shrine_light != null:
		_shrine_light.light_energy = 3.4 + sin(t * 2.2) * 0.35 * flick_scale

	# 3. 24 Drifting Golden Fireflies
	var fly_scale := 0.18 if reduced else 1.0
	for ff in _fireflies:
		var node: MeshInstance3D = ff["node"]
		var base: Vector3 = ff["base"]
		var phase: float = ff["phase"]
		var spd: float = ff["speed"]
		var amp: Vector3 = ff["amp"] * fly_scale
		node.position = base + Vector3(
			sin(t * spd + phase) * amp.x,
			sin(t * spd * 1.35 + phase * 1.7) * amp.y,
			cos(t * spd * 0.85 + phase * 0.9) * amp.z
		)

	# 4. Smooth Gamepad Left-Stick vertical navigation
	if _stick_cooldown > 0.0:
		_stick_cooldown = maxf(0.0, _stick_cooldown - safe_delta)
	var joy_ids := Input.get_connected_joypads()
	if joy_ids.size() > 0:
		var axis_y := Input.get_joy_axis(joy_ids[0], JOY_AXIS_LEFT_Y)
		if absf(axis_y) >= STICK_DEADZONE and _stick_cooldown <= 0.0:
			_move_selection(1 if axis_y > 0.0 else -1)
			_stick_cooldown = STICK_REPEAT_COOLDOWN
		elif absf(axis_y) < STICK_DEADZONE * 0.5:
			_stick_cooldown = 0.0


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		match key_ev.keycode:
			KEY_W, KEY_UP:
				_move_selection(-1)
				get_viewport().set_input_as_handled()
			KEY_S, KEY_DOWN:
				_move_selection(1)
				get_viewport().set_input_as_handled()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
				_activate_selected_button()
				get_viewport().set_input_as_handled()
		return

	if event is InputEventJoypadButton and event.pressed:
		var btn_ev := event as InputEventJoypadButton
		match btn_ev.button_index:
			JOY_BUTTON_DPAD_UP:
				_move_selection(-1)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_DPAD_DOWN:
				_move_selection(1)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_A:
				_activate_selected_button()
				get_viewport().set_input_as_handled()
		return


func setup_capture_pose() -> void:
	## Deterministic hero framing for automated screenshot / visual-gate capture
	_capture_frozen = true
	_elapsed = 2.4
	_cam_target.position = _cam_base_pos
	if cam_rig != null:
		cam_rig.clear_focus_rack()
		cam_rig.rotation_degrees.y = -2.0
		cam_rig.snap_to_target()
	# Place fireflies at deterministic golden-dusk positions
	for ff in _fireflies:
		var node: MeshInstance3D = ff["node"]
		var base: Vector3 = ff["base"]
		var phase: float = ff["phase"]
		var amp: Vector3 = ff["amp"]
		node.position = base + Vector3(
			sin(2.4 + phase) * amp.x * 0.5,
			sin(3.2 + phase) * amp.y * 0.5,
			cos(2.0 + phase) * amp.z * 0.5
		)
	refresh_save_availability()
	_select_initial_button()
	_refresh_selection_visuals()


func _is_zh() -> bool:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and "locale" in gs:
		return str(gs.get("locale")) == "zh"
	return true


func _is_reduced_motion() -> bool:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and "reduced_motion" in gs:
		return bool(gs.get("reduced_motion"))
	return false


func _play_tick() -> void:
	var synth: Node = get_node_or_null("/root/AudioSynth") if is_inside_tree() else null
	if synth != null and synth.has_method("play_ui_tick"):
		synth.call("play_ui_tick")
