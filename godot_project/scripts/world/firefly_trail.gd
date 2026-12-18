class_name FireflyTrailScene
extends Node3D
## Scene: 萤火林径 (Firefly Trail) — True-3D Matte Pixel Diorama Overworld Zone
## Features:
## - Golden dusk twilight lighting, Blender matte GLB pines/maples/stone bridge, glowing 3D fireflies
## - HD2DCameraRig (-29 deg pitch, 24.5 deg FOV, Tilt-Shift Bokeh DoF)
## - 4-hero follow train (auto-upgrades to HD2DAnimatedActor when animated frames exist; Sprite3D fallback)
## - 2 visible roaming field enemies (Moss Wisp & Stone Sentinel) with Millington perception + 0.55s '!' telegraph
## - 2 interactive world props: Glowing Treasure Chest (+80G + Ember Tonic) & Ancient Bell Lore Stele
## - South Town Portal -> return_to_town | North Shrine Gate -> enter_boss_sanctum

signal return_to_town
signal enter_boss_sanctum
signal encounter_triggered(enemy_id: String)
signal campfire_banter_requested

const _RPGData := preload("res://scripts/core/rpg_data.gd")
const _DialogueShopUI := preload("res://scripts/ui/rpg_dialogue_shop_ui.gd")
const ANIMATED_FRAMES_PROBE := "res://assets/sprites/animated/lin_jin_frames.tres"
const HERO_SCALE_PIXEL_SIZE := 0.0096
const FOLLOW_STAGGER_M := 1.55
const TELEGRAPH_DURATION := 0.55

var cam_rig: HD2DCameraRig
var leader := Node3D.new()
var party_nodes: Array[Node3D] = []
var party_visuals: Array[Node3D] = []
var trail: Array[Vector3] = []

var dialogue_ui: _DialogueShopUI

var _hud_layer := CanvasLayer.new()
var _top_bar := Label.new()
var _prompt_label := Label.new()
var _toast_label := Label.new()
var _toast_timer: float = 0.0

var _lantern_lights: Array[OmniLight3D] = []
var _fireflies: Array[Dictionary] = []
var _enemies: Array[Dictionary] = []

var _south_portal_pos := Vector3(-0.6, 0.0, 10.6)
var _north_portal_pos := Vector3(0.0, 0.0, -11.4)
var _chest_pos := Vector3(5.6, 0.0, 4.1)
var _stele_pos := Vector3(-5.2, 0.0, -0.5)
var _campfire_pos := Vector3(-3.6, 0.0, 5.4)
var _atmosphere := HD2DAtmosphereLayer.new()

var _chest_opened: bool = false
var _chest_lid: Node3D
var _chest_light: OmniLight3D

var _step_accum: float = 0.0
var _walk_phase: float = 0.0
var _encounter_grace: float = 1.1
var _capture_freeze: bool = false
var _local_gold: int = 180
var _local_inventory: Dictionary = {}


func _ready() -> void:
	_sync_from_game_state()
	add_child(_build_twilight_environment())
	add_child(_atmosphere)
	_atmosphere.setup_biome("trail", Vector3(-9.5, 0.0, -13.0), Vector3(9.5, 5.5, 11.5))
	_build_lighting()
	_build_trail_diorama()
	_build_fireflies()
	_build_interactive_props()
	_atmosphere.build_trail_campfire(_campfire_pos)
	_build_roaming_enemies()
	_build_party()
	_build_camera()
	_build_hud()


func _sync_from_game_state() -> void:
	if "gold" in GameState:
		_local_gold = int(GameState.get("gold"))
	if "inventory" in GameState and typeof(GameState.get("inventory")) == TYPE_DICTIONARY:
		_local_inventory = (GameState.get("inventory") as Dictionary).duplicate(true)
	if "firefly_chest_opened" in GameState:
		_chest_opened = bool(GameState.get("firefly_chest_opened"))


func set_exploration_hud_visible(vis: bool) -> void:
	_hud_layer.visible = vis
	if dialogue_ui != null:
		dialogue_ui.visible = vis


func _build_twilight_environment() -> WorldEnvironment:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.09, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.27, 0.40)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.90

	env.fog_enabled = true
	env.fog_light_color = Color(0.22, 0.21, 0.31)
	env.fog_density = 0.015
	env.glow_enabled = true
	env.glow_intensity = 0.72
	env.glow_bloom = 0.26
	env.glow_hdr_threshold = 0.95
	we.environment = env
	return we


func _build_lighting() -> void:
	# Lush golden dusk directional sunlight (sun = 0.68)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.79, 0.52)
	sun.light_energy = 0.68
	sun.rotation_degrees = Vector3(-34.0, -40.0, 0.0)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.8
	add_child(sun)


func _build_trail_diorama() -> void:
	# 1. Matte Grass Forest Floor (roughness = 0.98, TEXTURE_FILTER_NEAREST)
	var meadow := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(64.0, 56.0)
	meadow.mesh = gm
	meadow.position = Vector3(0.0, -0.35, 0.0)
	meadow.material_override = HD2DSceneHelpers.make_matte_ground_material(
		"res://assets/textures/hd2d/px_grass.png", Vector3(26, 22, 1)
	)
	add_child(meadow)

	# 2. Winding Matte Flagstone Path slabs from South Portal -> Clearing -> Stone Bridge -> North Shrine
	var path_segments := [
		{"pos": Vector3(-0.6, -0.18, 9.2), "size": Vector3(4.2, 0.36, 4.6)},
		{"pos": Vector3(-0.3, -0.18, 5.2), "size": Vector3(4.8, 0.36, 4.6)},
		{"pos": Vector3(0.4, -0.18, 1.8), "size": Vector3(7.4, 0.36, 4.6)},
		{"pos": Vector3(1.2, -0.18, -1.6), "size": Vector3(5.6, 0.36, 3.8)},
		{"pos": Vector3(0.0, -0.18, -6.4), "size": Vector3(6.2, 0.36, 4.2)},
		{"pos": Vector3(0.0, -0.18, -10.2), "size": Vector3(5.4, 0.36, 4.6)},
		# Side turnouts for Lore Stele (west) & Treasure Chest cove (east)
		{"pos": Vector3(-3.8, -0.19, 1.6), "size": Vector3(3.4, 0.34, 3.0)},
		{"pos": Vector3(4.8, -0.19, 4.1), "size": Vector3(3.6, 0.34, 3.0)},
	]
	var flag_mat := HD2DSceneHelpers.make_matte_ground_material(
		"res://assets/textures/hd2d/px_stone_flag.png", Vector3(3, 3, 1)
	)
	for seg in path_segments:
		var slab := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = seg["size"]
		slab.mesh = bm
		slab.position = seg["pos"]
		slab.material_override = flag_mat
		add_child(slab)

	# 3. Misty Brook crossing beneath the arched Blender Stone Bridge (z = -3.8)
	var stream := MeshInstance3D.new()
	var sm := PlaneMesh.new()
	sm.size = Vector2(46.0, 4.6)
	stream.mesh = sm
	stream.position = Vector3(0.0, -0.24, -3.9)
	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://shaders/hd2d_water.gdshader")
	stream.material_override = water_mat
	add_child(stream)

	var bridge := HD2DSceneHelpers.load_glb_matte(
		"res://assets/models/hd2d_stone_bridge.glb", Vector3(1.08, 1.08, 1.08)
	)
	bridge.position = Vector3(0.3, -0.18, -3.9)
	bridge.rotation_degrees.y = 90.0
	add_child(bridge)

	# 4. Blender Matte Curved-Leaf Pine & Autumn Maple Forest (foreground bokeh + framing groves)
	var pine_spots := [
		Vector3(-9.8, -0.35, 9.8), Vector3(8.6, -0.35, 10.2),
		Vector3(-10.4, -0.35, 3.8), Vector3(10.8, -0.35, 2.2),
		Vector3(-10.2, -0.35, -2.0), Vector3(9.6, -0.35, -2.4),
		Vector3(-8.8, -0.35, -8.8), Vector3(8.8, -0.35, -8.5),
		Vector3(-5.2, -0.35, -13.6), Vector3(5.4, -0.35, -13.4),
		Vector3(-12.5, -0.35, -12.0), Vector3(12.2, -0.35, -11.5),
	]
	for p in pine_spots:
		var tree := HD2DSceneHelpers.load_glb_matte(
			"res://assets/models/hd2d_tree_pine.glb", Vector3(1.28, 1.28, 1.28)
		)
		tree.position = p
		tree.rotation_degrees.y = fmod(absf(p.x * 41.0 + p.z * 23.0), 360.0)
		add_child(tree)

	var maple_spots := [
		Vector3(-6.8, -0.30, 7.0), Vector3(8.4, -0.30, 5.8),
		Vector3(-7.6, -0.30, -0.6), Vector3(7.4, -0.30, -0.8),
		Vector3(-6.4, -0.30, -6.8), Vector3(6.4, -0.30, -7.2),
		Vector3(-4.2, -0.35, 12.6), Vector3(4.8, -0.35, 12.4),
	]
	for p in maple_spots:
		var tree := HD2DSceneHelpers.load_glb_matte(
			"res://assets/models/hd2d_tree_maple.glb", Vector3(1.22, 1.22, 1.22)
		)
		tree.position = p
		tree.rotation_degrees.y = fmod(absf(p.x * 57.0 + p.z * 31.0), 360.0)
		add_child(tree)

	# 5. Warm Trailside Timber Lantern Posts + Flickering Amber OmniLight3Ds
	var lantern_coords := [
		Vector3(-2.7, 0.0, 8.6),
		Vector3(2.2, 0.0, 5.4),
		Vector3(-3.0, 0.0, 2.5),
		Vector3(3.8, 0.0, 0.4),
		Vector3(-2.6, 0.0, -5.8),
		Vector3(2.6, 0.0, -9.2),
	]
	for lc in lantern_coords:
		_spawn_trail_lantern(lc)

	# 6. South Exit Portal (warm amber -> Mistbell Town) & North Shrine Gate (jade -> Boss Sanctum)
	_spawn_portal_ring(_south_portal_pos, Color(1.0, 0.76, 0.34, 0.90), 2.5, 1.1)
	_spawn_shrine_gate(_north_portal_pos)
	_spawn_portal_ring(_north_portal_pos, Color(0.28, 0.92, 0.78, 0.92), 2.8, 1.6)


func _spawn_trail_lantern(base_pos: Vector3) -> void:
	var post_root := Node3D.new()
	post_root.position = base_pos
	add_child(post_root)

	var wood_mat := HD2DSceneHelpers.make_matte_ground_material(
		"res://assets/textures/hd2d/px_wood_beam.png", Vector3(1, 2, 1)
	)
	var pole := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.18, 2.3, 0.18)
	pole.mesh = pm
	pole.position = Vector3(0.0, 1.15, 0.0)
	pole.material_override = wood_mat
	post_root.add_child(pole)

	var cap := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.62, 0.12, 0.62)
	cap.mesh = cm
	cap.position = Vector3(0.0, 2.34, 0.0)
	cap.material_override = wood_mat
	post_root.add_child(cap)

	var glow := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.38, 0.48, 0.38)
	glow.mesh = gm
	glow.position = Vector3(0.0, 2.02, 0.0)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(1.0, 0.84, 0.44)
	gmat.emission_enabled = true
	gmat.emission = Color(1.0, 0.76, 0.32)
	gmat.emission_energy_multiplier = 2.8
	gmat.roughness = 0.96
	glow.material_override = gmat
	post_root.add_child(glow)

	var l := HD2DSceneHelpers.make_warm_lantern_light(
		base_pos + Vector3(0.0, 2.1, 0.0), Color(1.0, 0.74, 0.34), 3.0, 8.6
	)
	add_child(l)
	_lantern_lights.append(l)


func _spawn_shrine_gate(center_pos: Vector3) -> void:
	var stone_mat := HD2DSceneHelpers.make_matte_ground_material(
		"res://assets/textures/hd2d/px_stone_flag.png", Vector3(1, 3, 1)
	)
	for side in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.68, 3.6, 0.68)
		pillar.mesh = pm
		pillar.position = center_pos + Vector3(side * 2.1, 1.8, -0.4)
		pillar.material_override = stone_mat
		add_child(pillar)

	var lintel := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(5.4, 0.48, 0.84)
	lintel.mesh = lm
	lintel.position = center_pos + Vector3(0.0, 3.65, -0.4)
	lintel.material_override = stone_mat
	add_child(lintel)

	var l := HD2DSceneHelpers.make_warm_lantern_light(
		center_pos + Vector3(0.0, 1.6, 0.0), Color(0.28, 0.90, 0.78), 3.6, 7.8
	)
	add_child(l)


func _spawn_portal_ring(pos: Vector3, col: Color, size_m: float, boost_lv: float) -> void:
	var ring := MeshInstance3D.new()
	var qm := PlaneMesh.new()
	qm.size = Vector2(size_m, size_m)
	ring.mesh = qm
	ring.position = pos + Vector3(0.0, 0.04, 0.0)
	var pmat := ShaderMaterial.new()
	pmat.shader = load("res://shaders/boost_aura.gdshader")
	pmat.set_shader_parameter("ring_color", col)
	pmat.set_shader_parameter("boost_level", boost_lv)
	ring.material_override = pmat
	add_child(ring)


func _build_fireflies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260418

	var jade_mat := StandardMaterial3D.new()
	jade_mat.albedo_color = Color(0.54, 1.0, 0.80)
	jade_mat.emission_enabled = true
	jade_mat.emission = Color(0.36, 0.98, 0.74)
	jade_mat.emission_energy_multiplier = 3.4
	jade_mat.roughness = 0.98

	var amber_mat := StandardMaterial3D.new()
	amber_mat.albedo_color = Color(1.0, 0.92, 0.56)
	amber_mat.emission_enabled = true
	amber_mat.emission = Color(1.0, 0.82, 0.34)
	amber_mat.emission_energy_multiplier = 3.2
	amber_mat.roughness = 0.98

	var anchors := [
		Vector3(1.1, 1.1, 2.5),
		Vector3(3.4, 1.2, 1.2),
		Vector3(-2.2, 1.0, 4.4),
		Vector3(0.6, 1.3, -2.8),
		Vector3(-1.4, 1.1, -7.2),
		Vector3(4.6, 1.0, 4.2),
	]

	for i in range(30):
		var anchor: Vector3 = anchors[i % anchors.size()]
		var base := anchor + Vector3(
			rng.randf_range(-2.1, 2.1),
			rng.randf_range(-0.35, 0.95),
			rng.randf_range(-1.9, 1.9)
		)
		var mote := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var s := rng.randf_range(0.065, 0.105)
		bm.size = Vector3(s, s, s)
		mote.mesh = bm
		mote.material_override = jade_mat if (i % 2 == 0) else amber_mat
		mote.position = base
		add_child(mote)
		_fireflies.append({
			"node": mote,
			"base": base,
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(1.1, 2.3),
			"amp": Vector3(rng.randf_range(0.25, 0.65), rng.randf_range(0.18, 0.45), rng.randf_range(0.25, 0.65)),
		})

	# Soft ambient jade firefly pools along the forest clearing
	add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(1.2, 1.4, 2.3), Color(0.42, 0.96, 0.78), 2.1, 6.2))
	add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(0.5, 1.3, -3.2), Color(0.42, 0.96, 0.78), 1.8, 6.0))


func _build_interactive_props() -> void:
	# 1. Glowing Treasure Chest (+80G + Ember Tonic)
	var chest_root := Node3D.new()
	chest_root.name = "TreasureChest"
	chest_root.position = _chest_pos
	add_child(chest_root)

	var wood_mat := HD2DSceneHelpers.make_matte_ground_material(
		"res://assets/textures/hd2d/px_wood_beam.png", Vector3(1, 1, 1)
	)
	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.22, 0.24, 0.28)
	iron_mat.roughness = 0.94

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.88, 0.70, 0.30)
	gold_mat.emission_enabled = true
	gold_mat.emission = Color(0.92, 0.72, 0.28)
	gold_mat.emission_energy_multiplier = 0.55
	gold_mat.roughness = 0.94

	var base_box := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(1.10, 0.54, 0.74)
	base_box.mesh = bmesh
	base_box.position = Vector3(0.0, 0.27, 0.0)
	base_box.material_override = wood_mat
	chest_root.add_child(base_box)

	# Forged dark-iron side straps for crisp antique RPG chest silhouette
	for sx in [-0.42, 0.42]:
		var strap := MeshInstance3D.new()
		var stm := BoxMesh.new()
		stm.size = Vector3(0.11, 0.58, 0.78)
		strap.mesh = stm
		strap.position = Vector3(sx, 0.29, 0.0)
		strap.material_override = iron_mat
		chest_root.add_child(strap)

	var clasp := MeshInstance3D.new()
	var clm := BoxMesh.new()
	clm.size = Vector3(0.20, 0.24, 0.80)
	clasp.mesh = clm
	clasp.position = Vector3(0.0, 0.48, 0.0)
	clasp.material_override = gold_mat
	chest_root.add_child(clasp)

	_chest_lid = Node3D.new()
	_chest_lid.position = Vector3(0.0, 0.54, -0.36)
	chest_root.add_child(_chest_lid)
	var lid_mesh := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(1.16, 0.24, 0.78)
	lid_mesh.mesh = lm
	lid_mesh.position = Vector3(0.0, 0.12, 0.36)
	lid_mesh.material_override = wood_mat
	_chest_lid.add_child(lid_mesh)

	var lid_crown := MeshInstance3D.new()
	var lcm := BoxMesh.new()
	lcm.size = Vector3(1.06, 0.12, 0.56)
	lid_crown.mesh = lcm
	lid_crown.position = Vector3(0.0, 0.28, 0.36)
	lid_crown.material_override = iron_mat
	_chest_lid.add_child(lid_crown)

	_chest_light = HD2DSceneHelpers.make_warm_lantern_light(
		_chest_pos + Vector3(0.0, 0.95, 0.0), Color(1.0, 0.82, 0.38), 1.15, 4.2
	)
	add_child(_chest_light)
	if _chest_opened:
		_chest_lid.rotation_degrees.x = -62.0
		_chest_light.light_energy = 0.25

	# 2. Ancient Bell Lore Stele (restrained Gurney value hierarchy — zero blown-out white glare!)
	var stele_root := Node3D.new()
	stele_root.name = "AncientLoreStele"
	stele_root.position = _stele_pos
	add_child(stele_root)

	var stone_mat := HD2DSceneHelpers.make_matte_ground_material(
		"res://assets/textures/hd2d/px_stone_flag.png", Vector3(1, 2, 1)
	)
	var plinth := MeshInstance3D.new()
	var plm := BoxMesh.new()
	plm.size = Vector3(1.45, 0.32, 0.95)
	plinth.mesh = plm
	plinth.position = Vector3(0.0, 0.16, 0.0)
	plinth.material_override = stone_mat
	stele_root.add_child(plinth)

	var tablet := MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(1.02, 1.95, 0.42)
	tablet.mesh = tbm
	tablet.position = Vector3(0.0, 1.28, 0.0)
	tablet.material_override = stone_mat
	stele_root.add_child(tablet)

	var rune_strip := MeshInstance3D.new()
	var rsm := BoxMesh.new()
	rsm.size = Vector3(0.14, 1.15, 0.45)
	rune_strip.mesh = rsm
	rune_strip.position = Vector3(0.0, 1.32, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.28, 0.82, 0.72)
	rmat.emission_enabled = true
	rmat.emission = Color(0.24, 0.78, 0.68)
	rmat.emission_energy_multiplier = 0.85
	rmat.roughness = 0.96
	rune_strip.material_override = rmat
	stele_root.add_child(rune_strip)

	add_child(HD2DSceneHelpers.make_warm_lantern_light(
		_stele_pos + Vector3(0.0, 1.4, 0.5), Color(0.32, 0.88, 0.78), 1.05, 4.4
	))


func _build_roaming_enemies() -> void:
	var configs := [
		{
			"id": "moss_wisp",
			"frames": "res://assets/sprites/animated/moss_wisp_frames.tres",
			"waypoints": [Vector3(2.9, 0.0, 1.9), Vector3(4.6, 0.0, -0.5)],
			"speed": 1.65,
			"perception_radius": 3.3,
			"engage_radius": 4.8,
			"pixel_size": 0.0080,
			"hover_base": 0.24,
			"glow_color": Color(0.38, 0.96, 0.74),
		},
		{
			"id": "stone_sentinel",
			"frames": "res://assets/sprites/animated/stone_sentinel_frames.tres",
			"waypoints": [Vector3(-2.3, 0.0, -6.2), Vector3(2.1, 0.0, -6.6)],
			"speed": 1.25,
			"perception_radius": 3.6,
			"engage_radius": 5.1,
			"pixel_size": 0.0094,
			"hover_base": 0.0,
			"glow_color": Color(1.0, 0.74, 0.34),
		},
	]

	for cfg in configs:
		var enemy_id := str(cfg["id"])
		var holder := Node3D.new()
		holder.name = "FieldEnemy_" + enemy_id
		holder.position = cfg["waypoints"][0]
		add_child(holder)

		var sp := HD2DAnimatedActor.create_from_frames(str(cfg["frames"]), float(cfg["pixel_size"]))
		sp.play_state("idle", true)
		holder.add_child(sp)

		holder.add_child(_make_contact_shadow(0.42))

		var aura := HD2DSceneHelpers.make_warm_lantern_light(
			Vector3(0.0, 1.0, 0.2), cfg["glow_color"], 1.35, 4.0
		)
		holder.add_child(aura)

		var alert_lbl := Label3D.new()
		alert_lbl.text = "!"
		alert_lbl.font_size = 96
		alert_lbl.outline_size = 18
		alert_lbl.modulate = Color(1.0, 0.84, 0.22)
		alert_lbl.outline_modulate = Color(0.45, 0.06, 0.04)
		alert_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		alert_lbl.position = Vector3(0.0, 2.05, 0.0)
		alert_lbl.visible = false
		holder.add_child(alert_lbl)

		_enemies.append({
			"id": enemy_id,
			"node": holder,
			"sprite": sp,
			"alert": alert_lbl,
			"waypoints": cfg["waypoints"],
			"wp_idx": 1,
			"speed": float(cfg["speed"]),
			"perception_radius": float(cfg["perception_radius"]),
			"engage_radius": float(cfg["engage_radius"]),
			"hover_base": float(cfg["hover_base"]),
			"telegraph_timer": -1.0,
			"defeated": false,
			"phase": randf_range(0.0, TAU),
		})


func _make_contact_shadow(radius: float) -> MeshInstance3D:
	var sh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.02
	sh.mesh = cm
	sh.position = Vector3(0.0, 0.02, 0.0)
	var sh_mat := StandardMaterial3D.new()
	sh_mat.albedo_color = Color(0.08, 0.11, 0.18, 0.55)
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_mat.roughness = 0.98
	sh.material_override = sh_mat
	return sh


func _find_animated_actor_script() -> Script:
	if ResourceLoader.exists("res://scripts/core/hd2d_animated_actor.gd"):
		return load("res://scripts/core/hd2d_animated_actor.gd") as Script
	for entry in ProjectSettings.get_global_class_list():
		if str(entry.get("class", "")) == "HD2DAnimatedActor":
			var p := str(entry.get("path", ""))
			if ResourceLoader.exists(p):
				return load(p) as Script
	return null


func _make_hero_visual(hero: Dictionary) -> Node3D:
	var hero_id := str(hero.get("id", "lin_jin"))
	var frames_path := "res://assets/sprites/animated/%s_frames.tres" % hero_id
	var sheet_import := "res://assets/sprites/animated/%s_anim_sheet.png.import" % hero_id
	var use_animated := (
		ResourceLoader.exists(ANIMATED_FRAMES_PROBE)
		and ResourceLoader.exists(frames_path)
		and FileAccess.file_exists(sheet_import)
	)
	if use_animated:
		var actor_script := _find_animated_actor_script()
		if actor_script != null:
			var actor := actor_script.new() as Node3D
			if actor != null:
				if actor.has_method("setup"):
					actor.call("setup", frames_path, HERO_SCALE_PIXEL_SIZE)
				elif "sprite_frames" in actor:
					actor.set("sprite_frames", load(frames_path))
				return actor
		var frames := load(frames_path) as SpriteFrames
		if frames != null:
			var anim := AnimatedSprite3D.new()
			anim.sprite_frames = frames
			anim.pixel_size = HERO_SCALE_PIXEL_SIZE
			anim.centered = false
			if frames.has_animation("idle") and frames.get_frame_count("idle") > 0:
				var ftex := frames.get_frame_texture("idle", 0)
				if ftex != null:
					anim.offset = Vector2(-ftex.get_width() * 0.5, 0.0)
			anim.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			anim.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			anim.shaded = true
			anim.double_sided = true
			anim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if frames.has_animation("idle"):
				anim.play("idle")
			return anim

	return HD2DSceneHelpers.make_pixel_sprite3d(str(hero["sprite"]), HERO_SCALE_PIXEL_SIZE)


func _build_party() -> void:
	leader.name = "PartyLeader"
	leader.position = Vector3(-0.6, 0.0, 7.2)
	add_child(leader)

	for i in range(GameState.party.size()):
		var holder := leader if i == 0 else Node3D.new()
		if i > 0:
			holder.position = leader.position + Vector3(-0.35 * i, 0.0, FOLLOW_STAGGER_M * i * 0.72)
			add_child(holder)
		var vis := _make_hero_visual(GameState.party[i])
		holder.add_child(vis)
		holder.add_child(_make_contact_shadow(0.36))
		party_nodes.append(holder)
		party_visuals.append(vis)

	trail.clear()
	for k in range(56):
		trail.append(leader.position + Vector3(-k * 0.04, 0.0, k * 0.145))


func _build_camera() -> void:
	cam_rig = HD2DCameraRig.new()
	cam_rig.target = leader
	cam_rig.pitch_degrees = -29.0
	cam_rig.default_fov = 24.5
	cam_rig.distance = 23.5
	cam_rig.blur_amount = 0.072
	cam_rig.follow_bounds = Rect2(-9.5, -10.5, 19.0, 20.5)
	add_child(cam_rig)


func _build_hud() -> void:
	add_child(_hud_layer)
	var root_ui := Control.new()
	root_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root_ui)

	_top_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_top_bar.offset_left = 34
	_top_bar.offset_top = 24
	_top_bar.add_theme_font_size_override("font_size", 23)
	_top_bar.add_theme_color_override("font_color", Color(0.95, 0.91, 0.80))
	_top_bar.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.14))
	_top_bar.add_theme_constant_override("outline_size", 6)
	root_ui.add_child(_top_bar)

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
	_toast_label.add_theme_color_override("font_color", Color(0.36, 0.94, 0.80))
	_toast_label.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.12))
	_toast_label.add_theme_constant_override("outline_size", 5)
	root_ui.add_child(_toast_label)

	dialogue_ui = _DialogueShopUI.new()
	add_child(dialogue_ui)
	_refresh_localized_hud()


func _refresh_localized_hud() -> void:
	_top_bar.text = GameState.t(
		"萤火林径 · 暮色古道   |   WASD 移动 · E 互动 · F5 存档 · L 中/EN",
		"Firefly Trail · Dusk Path   |   WASD Move · E Interact · F5 Save · L ZH/EN"
	)
	var step_key: Variant = "clear_firefly_trail"
	if "quest_step" in GameState:
		step_key = GameState.get("quest_step")
	if "gold" in GameState:
		_local_gold = int(GameState.get("gold"))
	dialogue_ui.update_quest_banner(_RPGData.get_quest_banner_text(step_key, GameState.locale), _local_gold)


func mark_enemy_defeated(enemy_id: String) -> void:
	for e in _enemies:
		if str(e["id"]) == enemy_id:
			e["defeated"] = true
			(e["node"] as Node3D).visible = false
	_encounter_grace = 1.4


func setup_capture_pose() -> void:
	# Clean showcase framing: party on lantern-lit trail facing glowing firefly cluster & Moss Wisp
	_capture_freeze = true
	leader.position = Vector3(-0.7, 0.0, 3.1)
	var pose_offsets := [
		Vector3(0.0, 0.0, 0.0),
		Vector3(-1.55, 0.0, 0.45),
		Vector3(-3.10, 0.0, 0.90),
		Vector3(-4.65, 0.0, 1.35),
	]
	for i in range(party_nodes.size()):
		party_nodes[i].position = leader.position + pose_offsets[mini(i, pose_offsets.size() - 1)]
		_set_visual_flip_h(party_visuals[i], true)

	trail.clear()
	for k in range(56):
		trail.append(leader.position + Vector3(-k * 0.145, 0.0, k * 0.042))

	# Position Moss Wisp visibly in the lantern-lit clearing with zero overlap
	for e in _enemies:
		if str(e["id"]) == "moss_wisp":
			var en := e["node"] as Node3D
			en.position = Vector3(2.9, 0.0, 1.9)
			en.visible = true
			(e["alert"] as Label3D).visible = false
			e["telegraph_timer"] = -1.0
		elif str(e["id"]) == "stone_sentinel":
			(e["node"] as Node3D).position = Vector3(-1.8, 0.0, -6.2)

	if is_instance_valid(cam_rig):
		cam_rig.snap_to_target()
	_refresh_localized_hud()


func _set_visual_flip_h(vis: Node3D, flipped: bool) -> void:
	if vis.has_method("set_facing"):
		vis.call("set_facing", flipped)
	elif "flip_h" in vis:
		vis.set("flip_h", flipped)


func _set_visual_moving(vis: Node3D, is_moving: bool) -> void:
	if vis.has_method("set_moving"):
		vis.call("set_moving", is_moving)
	elif vis is AnimatedSprite3D:
		var anim := vis as AnimatedSprite3D
		if anim.sprite_frames != null:
			var target_anim := "walk" if is_moving else "idle"
			if anim.sprite_frames.has_animation(target_anim) and anim.animation != target_anim:
				anim.play(target_anim)


func _detect_surface(pos: Vector3) -> String:
	if absf(pos.z + 3.9) < 2.2:
		return "wood" if absf(pos.x - 0.3) < 2.4 else "water"
	if absf(pos.x) < 3.6 and pos.z > -11.8 and pos.z < 11.2:
		return "stone"
	return "grass"


func _open_treasure_chest() -> void:
	_chest_opened = true
	_chest_lid.rotation_degrees.x = -62.0
	_chest_light.light_energy = 0.35

	_local_gold += _RPGData.CHEST_GOLD_REWARD
	_local_inventory[_RPGData.CHEST_ITEM_REWARD] = int(_local_inventory.get(_RPGData.CHEST_ITEM_REWARD, 0)) + 1

	if "gold" in GameState:
		GameState.set("gold", int(GameState.get("gold")) + _RPGData.CHEST_GOLD_REWARD)
		_local_gold = int(GameState.get("gold"))
	if "inventory" in GameState and typeof(GameState.get("inventory")) == TYPE_DICTIONARY:
		var inv: Dictionary = GameState.get("inventory")
		inv[_RPGData.CHEST_ITEM_REWARD] = int(inv.get(_RPGData.CHEST_ITEM_REWARD, 0)) + 1
	if "firefly_chest_opened" in GameState:
		GameState.set("firefly_chest_opened", true)

	AudioSynth.play_boost_chime(3)
	_refresh_localized_hud()
	dialogue_ui.open_dialogue(
		"林间古箱",
		"Forest Treasure Chest",
		["打开了覆满苔藓的旅人宝箱！", "获得了 %d 金币 与【余烬回春露】×1！" % _RPGData.CHEST_GOLD_REWARD],
		["You opened the moss-draped traveler's chest!", "Received %d Gold and [Ember Tonic] x1!" % _RPGData.CHEST_GOLD_REWARD],
		false
	)


func _read_lore_stele() -> void:
	dialogue_ui.open_dialogue(
		"古钟铭碑",
		"Ancient Bell Lore Stele",
		[
			"石碑上镌刻着雾钟古谚：『暮雾起时，萤火引路；古钟一响，群灵归寂。』",
			"『山巅之钟曾镇守四方岚气，然钟身现裂，守灵化作《碎钟山神》滞留北侧祭坛。』",
			"『后来者若怀明灯与利刃而行，当循萤火北渡石桥，以破盾之法抚平古钟余震。』"
		],
		[
			"The weathered inscription reads: 'When dusk mist rises, fireflies mark the path; when the ancient bell rings, spirits find rest.'",
			"'Once the mountain bell calmed these woods, yet a fracture woke the Shattered Bell Spirit at the northern Sanctum.'",
			"'Travelers bearing lantern and blade: cross the northern stone bridge and break the guardian's shield to mend the chime.'"
		],
		false
	)


func _process(delta: float) -> void:
	var t_sec := Time.get_ticks_msec() * 0.001

	# 1. Warm lantern flicker & floating 3D fireflies
	for idx in range(_lantern_lights.size()):
		_lantern_lights[idx].light_energy = 2.9 + sin(t_sec * 3.8 + idx * 1.7) * 0.35

	for f in _fireflies:
		var n := f["node"] as Node3D
		var b: Vector3 = f["base"]
		var ph: float = f["phase"]
		var sp: float = f["speed"]
		var amp: Vector3 = f["amp"]
		n.position = b + Vector3(
			sin(t_sec * sp + ph) * amp.x,
			sin(t_sec * sp * 1.35 + ph * 0.7) * amp.y,
			cos(t_sec * sp * 0.85 + ph) * amp.z
		)

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.text = ""

	if _encounter_grace > 0.0:
		_encounter_grace = maxf(0.0, _encounter_grace - delta)

	if _capture_freeze or dialogue_ui.is_modal_open():
		return

	# 2. Party movement & follow-train (1.55m stagger)
	var dir := Vector3(
		Input.get_axis("move_left", "move_right"),
		0.0,
		Input.get_axis("move_up", "move_down")
	)
	var moving := dir.length() > 0.08
	if moving:
		dir = dir.normalized()
		var next_pos := leader.position + dir * 5.6 * delta
		next_pos.x = clampf(next_pos.x, -7.8, 7.8)
		next_pos.z = clampf(next_pos.z, -11.6, 11.0)
		# Keep brook crossing centered on the stone bridge
		if absf(next_pos.z + 3.9) < 1.85 and absf(next_pos.x - 0.3) > 2.2:
			next_pos.z = leader.position.z
		leader.position = next_pos
		if absf(dir.x) > 0.1:
			_set_visual_flip_h(party_visuals[0], dir.x > 0.0)
		if trail.is_empty() or trail[0].distance_to(leader.position) > 0.14:
			trail.push_front(leader.position)
			if trail.size() > 64:
				trail.pop_back()
		_walk_phase += delta * 11.0
		_step_accum += delta
		if _step_accum >= 0.34:
			_step_accum = 0.0
			var surf := _detect_surface(leader.position)
			AudioSynth.play_footstep(surf)
			_atmosphere.spawn_step_dust(leader.position, surf)
	else:
		_walk_phase += delta * 2.4

	for i in range(party_nodes.size()):
		_set_visual_moving(party_visuals[i], moving)
		if i > 0:
			var step_stride := maxi(1, int(round(FOLLOW_STAGGER_M / 0.14)))
			var t_idx := mini(trail.size() - 1, i * step_stride)
			var dest := trail[t_idx]
			var prev_x := party_nodes[i].position.x
			party_nodes[i].position = party_nodes[i].position.lerp(dest, minf(1.0, delta * 9.0))
			if absf(party_nodes[i].position.x - prev_x) > 0.005:
				_set_visual_flip_h(party_visuals[i], party_nodes[i].position.x > prev_x)
		var bob := absf(sin(_walk_phase - i * 0.7)) * (0.09 if moving else 0.024)
		party_visuals[i].position.y = bob

	# 3. Roaming Field Enemies (Millington perception + 0.55s '!' telegraph)
	_update_roaming_enemies(delta, t_sec)

	# 4. Contextual interaction prompts & portals
	_update_interactions()


func _update_roaming_enemies(delta: float, t_sec: float) -> void:
	for e in _enemies:
		if bool(e["defeated"]):
			continue
		var holder := e["node"] as Node3D
		var sp := e["sprite"] as SpriteBase3D
		var alert := e["alert"] as Label3D
		var dist := holder.position.distance_to(leader.position)
		var tg: float = float(e["telegraph_timer"])

		# Subtle hover / stride bob
		sp.position.y = float(e["hover_base"]) + sin(t_sec * 3.4 + float(e["phase"])) * 0.11

		if tg >= 0.0:
			tg += delta
			e["telegraph_timer"] = tg
			alert.visible = true
			var pulse := 1.0 + sin(tg * 28.0) * 0.22
			alert.scale = Vector3(pulse, pulse, pulse)
			# Lunge gently toward the player during telegraph
			var to_player := (leader.position - holder.position)
			to_player.y = 0.0
			if to_player.length() > 0.1:
				var dir_p := to_player.normalized()
				holder.position += dir_p * (float(e["speed"]) * 1.45) * delta
				sp.flip_h = dir_p.x > 0.0

			# Fair escape if player sprinted well outside engage range
			if dist > float(e["engage_radius"]):
				e["telegraph_timer"] = -1.0
				alert.visible = false
			elif tg >= TELEGRAPH_DURATION:
				e["telegraph_timer"] = -1.0
				alert.visible = false
				_encounter_grace = 1.6
				AudioSynth.play_hit_or_break(false, true)
				encounter_triggered.emit(str(e["id"]))
				return
		else:
			alert.visible = false
			# Patrol between waypoints
			var wps: Array = e["waypoints"]
			var wp_idx: int = int(e["wp_idx"])
			var target_wp: Vector3 = wps[wp_idx]
			var diff := target_wp - holder.position
			diff.y = 0.0
			if diff.length() < 0.25:
				e["wp_idx"] = (wp_idx + 1) % wps.size()
			else:
				var step_dir := diff.normalized()
				holder.position += step_dir * float(e["speed"]) * delta
				if absf(step_dir.x) > 0.05:
					sp.flip_h = step_dir.x > 0.0

			# Millington perception check
			if _encounter_grace <= 0.0 and dist <= float(e["perception_radius"]):
				e["telegraph_timer"] = 0.0
				alert.visible = true
				AudioSynth.play_boost_chime(2)


func _update_interactions() -> void:
	var near_south := leader.position.distance_to(_south_portal_pos) < 2.8
	var near_north := leader.position.distance_to(_north_portal_pos) < 3.0
	var near_chest := (not _chest_opened) and leader.position.distance_to(_chest_pos) < 2.4
	var near_stele := leader.position.distance_to(_stele_pos) < 2.6
	var near_camp := leader.position.distance_to(_campfire_pos) < 2.8

	if near_camp:
		_prompt_label.text = GameState.t("[E] 营火夜话 · 休整回满 HP/SP", "[E] Campfire Banter & Rest (Full HP/SP)")
		if Input.is_action_just_pressed("interact"):
			AudioSynth.play_boost_chime(2)
			for m in GameState.party:
				m["hp"] = int(m["max_hp"])
				m["sp"] = int(m["max_sp"])
			campfire_banter_requested.emit()
	elif near_chest:
		_prompt_label.text = GameState.t("[E] 开启林间古箱（+80G · 余烬回春露）", "[E] Open Forest Chest (+80G · Ember Tonic)")
		if Input.is_action_just_pressed("interact"):
			_open_treasure_chest()
	elif near_stele:
		_prompt_label.text = GameState.t("[E] 研读《古钟铭碑》", "[E] Inspect Ancient Bell Lore Stele")
		if Input.is_action_just_pressed("interact"):
			_read_lore_stele()
	elif near_north:
		_prompt_label.text = GameState.t("[E] 踏入北侧碎钟祭坛 · 挑战《碎钟山神》", "[E] Enter North Sanctum · Challenge Bell Spirit")
		if Input.is_action_just_pressed("interact"):
			AudioSynth.play_ui_tick()
			enter_boss_sanctum.emit()
	elif near_south:
		_prompt_label.text = GameState.t("[E] 返回雾钟镇", "[E] Return to Mistbell Town")
		if Input.is_action_just_pressed("interact"):
			AudioSynth.play_ui_tick()
			return_to_town.emit()
	else:
		_prompt_label.text = GameState.t(
			"提示：循萤火北渡石桥前往碎钟祭坛，留意林间游荡的青苔萤灵与古碑石卫",
			"Tip: Follow the fireflies north across the stone bridge to the Sanctum; watch for roaming spirits"
		)


func _unhandled_input(event: InputEvent) -> void:
	if dialogue_ui != null and dialogue_ui.is_modal_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F5:
			if GameState.save_game():
				_toast_label.text = GameState.t("已保存进度至 user://emberbell_save_0.json", "Saved to user://emberbell_save_0.json")
				_toast_timer = 2.6
				AudioSynth.play_ui_tick()
		elif event.keycode == KEY_L:
			GameState.locale = "en" if GameState.locale == "zh" else "zh"
			_refresh_localized_hud()
			AudioSynth.play_ui_tick()
		elif event.keycode == KEY_M:
			GameState.muted = not GameState.muted
