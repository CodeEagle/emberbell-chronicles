class_name HD2DAtmosphereLayer
extends Node3D
## Living World Atmosphere, Teahouse Warm Interior & Tactile Footstep Feel
## Compliant with HD2D-MAT-01 (matte roughness >= 0.96, nearest pixel filter)
## and HD2D-EXPORT-IO-01 (ResourceLoader.load ONLY via HD2DSceneHelpers).
## WebGL2 (gl_compatibility) safe: pooled lightweight MeshInstance3D nodes, zero node leaks.

const LEAF_COUNT := 26
const POLLEN_COUNT := 14
const DUST_POOL_SIZE := 36
const DUST_PUFFS_PER_STEP := 3
const HEARTH_STEAM_COUNT := 6
const CAMPFIRE_SPARK_COUNT := 10
const REDUCED_MOTION_DRIFT_SCALE := 0.12

const TEX_LEAF_MAPLE := "res://assets/textures/hd2d/px_leaf_maple.png"
const TEX_WOOD_BEAM := "res://assets/textures/hd2d/px_wood_beam.png"
const TEX_STONE_FLAG := "res://assets/textures/hd2d/px_stone_flag.png"
const TEX_BARK := "res://assets/textures/hd2d/px_bark.png"
const TEX_GRASS := "res://assets/textures/hd2d/px_grass.png"

var _biome: String = "town"
var _bounds_min := Vector3(-16.0, 0.25, -12.0)
var _bounds_max := Vector3(16.0, 7.0, 12.0)
var _time_accum: float = 0.0

var _leaves_root: Node3D
var _pollen_root: Node3D
var _dust_root: Node3D
var _dust_pool_initialized: bool = false
var _dust_cursor: int = 0
var _dust_rng := RandomNumberGenerator.new()

var _leaves: Array[Dictionary] = []
var _pollen: Array[Dictionary] = []
var _dust_pool: Array[Dictionary] = []
var _steam_puffs: Array[Dictionary] = []
var _campfire_flames: Array[Dictionary] = []
var _campfire_sparks: Array[Dictionary] = []
var _flicker_lights: Array[Dictionary] = []


func _ready() -> void:
	_dust_rng.seed = 20261218
	_ensure_dust_pool()


func _is_reduced_motion() -> bool:
	if not is_inside_tree():
		return false
	var tree := get_tree()
	if tree == null or tree.root == null:
		return false
	var gs := tree.root.get_node_or_null("GameState")
	if gs != null and "reduced_motion" in gs:
		return bool(gs.get("reduced_motion"))
	return false


func _make_matte_color_material(
	col: Color,
	rough: float = 0.96,
	transparent: bool = false,
	emissive: bool = false,
	emission_col: Color = Color.BLACK,
	emission_energy: float = 1.0
) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = maxf(0.96, rough)
	mat.metallic = 0.0
	mat.metallic_specular = 0.02
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissive:
		mat.emission_enabled = true
		mat.emission = emission_col
		mat.emission_energy_multiplier = emission_energy
	return mat


# ==============================================================================
# 1. DRIFTING 3D AUTUMN MAPLE LEAVES (26) & DUSK POLLEN MOTES (14)
# ==============================================================================

func setup_biome(biome: String, bounds_min: Vector3, bounds_max: Vector3) -> void:
	_biome = biome.to_lower()
	_bounds_min = Vector3(
		minf(bounds_min.x, bounds_max.x),
		minf(bounds_min.y, bounds_max.y),
		minf(bounds_min.z, bounds_max.z)
	)
	_bounds_max = Vector3(
		maxf(bounds_min.x, bounds_max.x),
		maxf(bounds_min.y, bounds_max.y),
		maxf(bounds_min.z, bounds_max.z)
	)
	if _bounds_max.x - _bounds_min.x < 2.0:
		_bounds_min.x -= 8.0
		_bounds_max.x += 8.0
	if _bounds_max.y - _bounds_min.y < 3.0:
		_bounds_min.y = maxf(0.2, _bounds_min.y)
		_bounds_max.y = _bounds_min.y + 6.5
	if _bounds_max.z - _bounds_min.z < 2.0:
		_bounds_min.z -= 8.0
		_bounds_max.z += 8.0

	_clear_biome_particles()
	_ensure_dust_pool()

	_leaves_root = Node3D.new()
	_leaves_root.name = "AutumnMapleLeaves"
	add_child(_leaves_root)

	_pollen_root = Node3D.new()
	_pollen_root.name = "DuskPollenMotes"
	add_child(_pollen_root)

	var rng := RandomNumberGenerator.new()
	match _biome:
		"trail":
			rng.seed = 20260421
		"sanctum":
			rng.seed = 20260429
		_:
			rng.seed = 20260414

	_spawn_maple_leaves(rng)
	_spawn_dusk_pollen(rng)


func _clear_biome_particles() -> void:
	_leaves.clear()
	_pollen.clear()
	if is_instance_valid(_leaves_root):
		if _leaves_root.get_parent() == self:
			remove_child(_leaves_root)
		_leaves_root.queue_free()
		_leaves_root = null
	if is_instance_valid(_pollen_root):
		if _pollen_root.get_parent() == self:
			remove_child(_pollen_root)
		_pollen_root.queue_free()
		_pollen_root = null


func _spawn_maple_leaves(rng: RandomNumberGenerator) -> void:
	var leaf_tex := HD2DSceneHelpers.load_pixel_texture(TEX_LEAF_MAPLE)
	var palette: Array[Color]
	match _biome:
		"trail":
			palette = [
				Color(0.96, 0.36, 0.24), # Autumn crimson
				Color(0.98, 0.68, 0.22), # Burnt gold
				Color(0.86, 0.28, 0.18), # Russet scarlet
			]
		"sanctum":
			palette = [
				Color(0.90, 0.34, 0.24), # Temple ember crimson
				Color(0.94, 0.70, 0.30), # Antique gilt
				Color(0.76, 0.48, 0.26), # Dusk ochre
			]
		_:
			palette = [
				Color(0.98, 0.34, 0.22), # Crisp autumn crimson
				Color(1.00, 0.72, 0.24), # Burnt gold
				Color(0.88, 0.24, 0.18), # Deep maple red
			]

	var leaf_mats: Array[StandardMaterial3D] = []
	for tint in palette:
		var mat := StandardMaterial3D.new()
		if leaf_tex != null:
			mat.albedo_texture = leaf_tex
		mat.albedo_color = tint
		mat.roughness = 0.96
		mat.metallic = 0.0
		mat.metallic_specular = 0.02
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if leaf_tex != null:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold = 0.45
		leaf_mats.append(mat)

	var shared_quad := QuadMesh.new()
	shared_quad.size = Vector2(0.30, 0.30)

	var wind_dir := Vector3(-0.76, -0.34, 0.32)
	if _biome == "trail":
		wind_dir = Vector3(-0.62, -0.28, 0.44)
	elif _biome == "sanctum":
		wind_dir = Vector3(-0.48, -0.24, 0.26)

	for i in range(LEAF_COUNT):
		var leaf := MeshInstance3D.new()
		leaf.mesh = shared_quad
		leaf.material_override = leaf_mats[i % leaf_mats.size()]
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var scale_f := rng.randf_range(0.78, 1.24)
		leaf.scale = Vector3(scale_f, scale_f, scale_f)
		leaf.position = Vector3(
			rng.randf_range(_bounds_min.x, _bounds_max.x),
			rng.randf_range(_bounds_min.y + 0.35, _bounds_max.y),
			rng.randf_range(_bounds_min.z, _bounds_max.z)
		)
		leaf.rotation = Vector3(
			rng.randf_range(-0.9, 0.9),
			rng.randf_range(0.0, TAU),
			rng.randf_range(-0.8, 0.8)
		)
		_leaves_root.add_child(leaf)

		var speed_mul := rng.randf_range(0.78, 1.32)
		_leaves.append({
			"node": leaf,
			"vel": wind_dir * speed_mul,
			"phase": rng.randf_range(0.0, TAU),
			"flutter_freq": rng.randf_range(1.4, 2.8),
			"flutter_amp": rng.randf_range(0.28, 0.62),
			"spin": Vector3(
				rng.randf_range(-1.3, 1.3),
				rng.randf_range(-1.8, 1.8),
				rng.randf_range(-1.5, 1.5)
			),
		})


func _get_pollen_anchors() -> Array[Vector3]:
	var raw_anchors: Array[Vector3]
	match _biome:
		"trail":
			raw_anchors = [
				Vector3(-2.7, 1.1, 8.6),
				Vector3(2.2, 1.1, 5.4),
				Vector3(-3.0, 1.1, 2.5),
				Vector3(3.8, 1.1, 0.4),
				Vector3(-2.6, 1.1, -5.8),
				Vector3(2.6, 1.1, -9.2),
			]
		"sanctum":
			var center := (_bounds_min + _bounds_max) * 0.5
			raw_anchors = [
				center + Vector3(-4.2, 0.0, -2.5),
				center + Vector3(4.2, 0.0, -2.5),
				center + Vector3(-3.6, 0.0, 2.8),
				center + Vector3(3.6, 0.0, 2.8),
				center + Vector3(0.0, 0.4, -3.5),
			]
		_:
			raw_anchors = [
				Vector3(4.8, 1.4, 0.2),
				Vector3(-5.6, 1.2, 2.8),
				Vector3(-12.8, 1.2, 2.8),
				Vector3(-2.4, 1.2, -4.8),
				Vector3(2.4, 1.2, -4.8),
			]

	var clamped: Array[Vector3] = []
	for a in raw_anchors:
		clamped.append(Vector3(
			clampf(a.x, _bounds_min.x + 1.0, _bounds_max.x - 1.0),
			clampf(a.y, _bounds_min.y + 0.3, _bounds_max.y - 1.2),
			clampf(a.z, _bounds_min.z + 1.0, _bounds_max.z - 1.0)
		))
	return clamped


func _spawn_dusk_pollen(rng: RandomNumberGenerator) -> void:
	var warm_mat := _make_matte_color_material(
		Color(1.0, 0.88, 0.56), 0.96, false, true, Color(1.0, 0.78, 0.36), 1.75
	)
	var spirit_mat := _make_matte_color_material(
		Color(0.72, 0.98, 0.84), 0.96, false, true, Color(0.38, 0.92, 0.76), 1.65
	)
	var shared_cube := BoxMesh.new()
	shared_cube.size = Vector3.ONE

	var anchors := _get_pollen_anchors()
	for i in range(POLLEN_COUNT):
		var anchor: Vector3 = anchors[i % anchors.size()]
		var base := Vector3(
			clampf(anchor.x + rng.randf_range(-1.9, 1.9), _bounds_min.x + 0.5, _bounds_max.x - 0.5),
			clampf(anchor.y + rng.randf_range(-0.4, 0.5), _bounds_min.y + 0.2, _bounds_max.y - 1.4),
			clampf(anchor.z + rng.randf_range(-1.9, 1.9), _bounds_min.z + 0.5, _bounds_max.z - 0.5)
		)
		var mote := MeshInstance3D.new()
		mote.mesh = shared_cube
		var use_spirit := (_biome != "town") and (i % 3 == 0)
		mote.material_override = spirit_mat if use_spirit else warm_mat
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var base_size := rng.randf_range(0.048, 0.078)
		mote.scale = Vector3.ONE * base_size
		mote.position = base
		_pollen_root.add_child(mote)

		_pollen.append({
			"node": mote,
			"base": base,
			"base_size": base_size,
			"progress": rng.randf_range(0.0, 1.0),
			"rise_height": rng.randf_range(1.4, 2.5),
			"rise_rate": rng.randf_range(0.11, 0.20),
			"phase": rng.randf_range(0.0, TAU),
			"sway_rad": rng.randf_range(0.22, 0.52),
			"sway_freq": rng.randf_range(0.9, 1.8),
		})


# ==============================================================================
# 2. POOLED BOOT FOOTSTEP DUST PUFFS (SWINK TACTILE FEEL)
# ==============================================================================

func _ensure_dust_pool() -> void:
	if _dust_pool_initialized:
		return
	_dust_pool_initialized = true

	_dust_root = Node3D.new()
	_dust_root.name = "FootstepDustPool"
	add_child(_dust_root)

	var shared_cube := BoxMesh.new()
	shared_cube.size = Vector3.ONE

	for i in range(DUST_POOL_SIZE):
		var puff := MeshInstance3D.new()
		puff.mesh = shared_cube
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.visible = false
		var mat := _make_matte_color_material(Color(0.84, 0.80, 0.72, 0.0), 0.96, true)
		puff.material_override = mat
		_dust_root.add_child(puff)

		_dust_pool.append({
			"node": puff,
			"mat": mat,
			"active": false,
			"age": 0.0,
			"lifetime": 0.42,
			"vel": Vector3.ZERO,
			"gravity": 0.0,
			"base_size": 0.11,
			"base_color": Color(0.84, 0.80, 0.72, 0.76),
			"rot_speed": Vector3.ZERO,
			"is_splash": false,
		})


func spawn_step_dust(world_pos: Vector3, surface: String = "stone") -> void:
	_ensure_dust_pool()
	var surf := surface.to_lower()
	var tint := Color(0.84, 0.80, 0.72, 0.76) # Dusty ivory ("stone")
	var is_splash := false
	match surf:
		"wood":
			tint = Color(0.76, 0.58, 0.40, 0.76) # Warm tan
		"grass":
			tint = Color(0.56, 0.68, 0.46, 0.78) # Moss-sage
		"water":
			tint = Color(0.58, 0.86, 0.92, 0.86) # Aqua splash droplets
			is_splash = true
		_:
			tint = Color(0.84, 0.80, 0.72, 0.76) # Dusty ivory

	var reduced := _is_reduced_motion()
	var local_origin := to_local(world_pos) if is_inside_tree() else world_pos
	var base_angle := _dust_rng.randf_range(0.0, TAU)

	for k in range(DUST_PUFFS_PER_STEP):
		var slot: Dictionary = _dust_pool[_dust_cursor]
		_dust_cursor = (_dust_cursor + 1) % DUST_POOL_SIZE

		var angle := base_angle + float(k) * (TAU / float(DUST_PUFFS_PER_STEP)) + _dust_rng.randf_range(-0.35, 0.35)
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var base_size := _dust_rng.randf_range(0.09, 0.14)

		var puff := slot["node"] as MeshInstance3D
		var mat := slot["mat"] as StandardMaterial3D
		puff.position = local_origin + radial * _dust_rng.randf_range(0.05, 0.14) + Vector3(0.0, 0.06, 0.0)
		puff.rotation = Vector3(
			_dust_rng.randf_range(0.0, TAU),
			_dust_rng.randf_range(0.0, TAU),
			_dust_rng.randf_range(0.0, TAU)
		)
		puff.scale = Vector3.ONE * base_size
		puff.visible = true

		var shade_jitter := _dust_rng.randf_range(0.93, 1.06)
		var col := Color(
			clampf(tint.r * shade_jitter, 0.0, 1.0),
			clampf(tint.g * shade_jitter, 0.0, 1.0),
			clampf(tint.b * shade_jitter, 0.0, 1.0),
			tint.a * (0.65 if reduced else 1.0)
		)
		mat.albedo_color = col

		var horiz_speed := _dust_rng.randf_range(0.42, 0.85) * (0.45 if reduced else 1.0)
		var up_speed := (_dust_rng.randf_range(1.15, 1.65) if is_splash else _dust_rng.randf_range(0.45, 0.78)) * (0.5 if reduced else 1.0)

		slot["active"] = true
		slot["age"] = 0.0
		slot["lifetime"] = _dust_rng.randf_range(0.32, 0.44) if is_splash else _dust_rng.randf_range(0.36, 0.50)
		slot["vel"] = radial * horiz_speed + Vector3(0.0, up_speed, 0.0)
		slot["gravity"] = -3.8 if is_splash else -0.35
		slot["base_size"] = base_size
		slot["base_color"] = col
		slot["rot_speed"] = Vector3.ZERO if reduced else Vector3(
			_dust_rng.randf_range(-2.6, 2.6),
			_dust_rng.randf_range(-2.6, 2.6),
			_dust_rng.randf_range(-2.6, 2.6)
		)
		slot["is_splash"] = is_splash


# ==============================================================================
# 3. TEAHOUSE INN WARM INTERIOR PROPS (VISIBLE WHEN 0.45s ROOF DISSOLVES)
# ==============================================================================

func build_teahouse_interior(inn_world_pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "TeahouseInteriorProps"
	root.position = to_local(inn_world_pos) if is_inside_tree() else inn_world_pos
	add_child(root)

	# Foundation top of hd2d_teahouse_inn.glb at scale 1.15 sits at y = 0.575
	var floor_y := 0.585

	var wood_mat := HD2DSceneHelpers.make_matte_ground_material(TEX_WOOD_BEAM, Vector3(2, 1, 1))
	wood_mat.roughness = 0.96
	var dark_wood_mat := HD2DSceneHelpers.make_matte_ground_material(TEX_WOOD_BEAM, Vector3(1, 1, 1))
	dark_wood_mat.albedo_color = Color(0.62, 0.50, 0.40)
	dark_wood_mat.roughness = 0.96
	var stone_mat := HD2DSceneHelpers.make_matte_ground_material(TEX_STONE_FLAG, Vector3(1, 1, 1))
	stone_mat.albedo_color = Color(0.38, 0.39, 0.44)
	stone_mat.roughness = 0.97
	var tatami_mat := HD2DSceneHelpers.make_matte_ground_material(TEX_GRASS, Vector3(4, 3, 1))
	tatami_mat.albedo_color = Color(0.84, 0.78, 0.54)
	tatami_mat.roughness = 0.97

	var cushion_mat := _make_matte_color_material(Color(0.68, 0.22, 0.18), 0.97)
	var ceramic_mat := _make_matte_color_material(Color(0.32, 0.48, 0.46), 0.96)
	var cup_body_mat := _make_matte_color_material(Color(0.86, 0.80, 0.68), 0.96)
	var tea_glow_mat := _make_matte_color_material(
		Color(1.0, 0.82, 0.42), 0.96, false, true, Color(0.98, 0.74, 0.28), 1.45
	)
	var iron_mat := _make_matte_color_material(Color(0.20, 0.21, 0.24), 0.96)
	var ember_mat := _make_matte_color_material(
		Color(1.0, 0.48, 0.18), 0.96, false, true, Color(1.0, 0.38, 0.12), 2.35
	)

	# 3a. Woven Tatami Floor Mat nested cleanly inside inn walls
	_add_box(root, Vector3(5.3, 0.025, 4.0), Vector3(0.0, floor_y, -0.05), tatami_mat)
	_add_box(root, Vector3(5.45, 0.02, 4.15), Vector3(0.0, floor_y - 0.005, -0.05), dark_wood_mat)

	# 3b. Timber Tea Counter + Ceramic Teapot + 2 Glowing Tea Cups
	# Envelopes GLB counter footprint cleanly (y_top = 1.625, above GLB 1.61 -> zero z-fighting)
	var counter_pos := Vector3(-1.26, floor_y, -1.26)
	var counter_h := 1.04
	_add_box(root, Vector3(3.26, counter_h - 0.08, 0.82), counter_pos + Vector3(0.0, (counter_h - 0.08) * 0.5, 0.0), dark_wood_mat)
	_add_box(root, Vector3(3.40, 0.09, 0.96), counter_pos + Vector3(0.0, counter_h - 0.045, 0.0), wood_mat)

	var counter_top_y := floor_y + counter_h
	# Lacquer serving tray
	_add_box(root, Vector3(1.12, 0.03, 0.52), Vector3(-0.72, counter_top_y + 0.015, -1.24), dark_wood_mat)
	# Ceramic teapot (body + lid + knob + spout + handle)
	var pot_base := Vector3(-0.92, counter_top_y + 0.03, -1.24)
	_add_cylinder(root, 0.13, 0.15, 0.22, pot_base + Vector3(0.0, 0.11, 0.0), ceramic_mat)
	_add_cylinder(root, 0.10, 0.12, 0.05, pot_base + Vector3(0.0, 0.24, 0.0), ceramic_mat)
	_add_box(root, Vector3(0.05, 0.05, 0.05), pot_base + Vector3(0.0, 0.28, 0.0), dark_wood_mat)
	var spout := _add_box(root, Vector3(0.14, 0.05, 0.05), pot_base + Vector3(0.16, 0.14, 0.0), ceramic_mat)
	spout.rotation_degrees.z = 32.0
	_add_box(root, Vector3(0.05, 0.14, 0.05), pot_base + Vector3(-0.16, 0.13, 0.0), dark_wood_mat)

	# 2 Glowing Tea Cups atop the serving tray
	for cup_x in [-0.52, -0.32]:
		var cpos := Vector3(cup_x, counter_top_y + 0.03, -1.20)
		_add_cylinder(root, 0.068, 0.055, 0.11, cpos + Vector3(0.0, 0.055, 0.0), cup_body_mat)
		_add_cylinder(root, 0.054, 0.054, 0.02, cpos + Vector3(0.0, 0.105, 0.0), tea_glow_mat)

	# Decorative tea leaf canisters on left end of counter
	_add_cylinder(root, 0.09, 0.09, 0.24, Vector3(-2.15, counter_top_y + 0.12, -1.32), ceramic_mat)
	_add_cylinder(root, 0.08, 0.08, 0.19, Vector3(-1.90, counter_top_y + 0.095, -1.36), dark_wood_mat)

	# 3c. 2 Low Wooden Tatami Tables & Stools
	# Table 1 (East alcove, cleanly envelopes GLB table top y = 1.38)
	_build_tatami_table_set(
		root,
		Vector3(1.61, floor_y, 0.46),
		Vector3(1.36, 0.82, 1.30),
		wood_mat,
		dark_wood_mat,
		cushion_mat,
		cup_body_mat,
		tea_glow_mat
	)
	# Table 2 (West cozy seating nook)
	_build_tatami_table_set(
		root,
		Vector3(-1.58, floor_y, 0.78),
		Vector3(1.18, 0.56, 0.96),
		wood_mat,
		dark_wood_mat,
		cushion_mat,
		cup_body_mat,
		tea_glow_mat
	)

	# 3d. Warm Hearth Brazier + Iron Kettle + Gentle Rising Steam Puffs + Cozy Golden Light
	var hearth_pos := Vector3(1.62, floor_y, -1.34)
	_add_box(root, Vector3(0.96, 0.36, 0.96), hearth_pos + Vector3(0.0, 0.18, 0.0), stone_mat)
	_add_box(root, Vector3(0.70, 0.08, 0.70), hearth_pos + Vector3(0.0, 0.37, 0.0), ember_mat)
	# Iron tripod legs & kettle
	for ang_idx in range(3):
		var a := float(ang_idx) * (TAU / 3.0) + 0.4
		var leg := _add_box(root, Vector3(0.06, 0.42, 0.06), hearth_pos + Vector3(cos(a) * 0.22, 0.54, sin(a) * 0.22), iron_mat)
		leg.rotation = Vector3(sin(a) * 0.22, 0.0, -cos(a) * 0.22)
	_add_cylinder(root, 0.17, 0.20, 0.22, hearth_pos + Vector3(0.0, 0.56, 0.0), iron_mat)
	_add_cylinder(root, 0.12, 0.14, 0.05, hearth_pos + Vector3(0.0, 0.69, 0.0), iron_mat)

	# Gentle rising steam puffs (4 over hearth kettle + 2 over counter teapot)
	var steam_cube := BoxMesh.new()
	steam_cube.size = Vector3.ONE
	var steam_rng := RandomNumberGenerator.new()
	steam_rng.seed = 20260501
	var steam_origins: Array[Vector3] = [
		hearth_pos + Vector3(0.0, 0.78, 0.0),
		pot_base + Vector3(0.14, 0.26, 0.0),
	]
	for s_idx in range(HEARTH_STEAM_COUNT):
		var origin: Vector3 = steam_origins[0] if s_idx < 4 else steam_origins[1]
		var puff := MeshInstance3D.new()
		puff.mesh = steam_cube
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var smat := _make_matte_color_material(Color(0.96, 0.94, 0.88, 0.36), 0.96, true)
		puff.material_override = smat
		puff.position = origin
		root.add_child(puff)

		_steam_puffs.append({
			"node": puff,
			"mat": smat,
			"origin": origin,
			"progress": float(s_idx) / float(HEARTH_STEAM_COUNT),
			"rate": steam_rng.randf_range(0.32, 0.46),
			"rise": steam_rng.randf_range(0.85, 1.35) if s_idx < 4 else steam_rng.randf_range(0.45, 0.72),
			"base_size": steam_rng.randf_range(0.09, 0.14) if s_idx < 4 else steam_rng.randf_range(0.06, 0.09),
			"phase": steam_rng.randf_range(0.0, TAU),
		})

	# Cozy golden hearth light
	var hearth_light := HD2DSceneHelpers.make_warm_lantern_light(
		hearth_pos + Vector3(-0.25, 1.32, 0.28),
		Color(1.0, 0.72, 0.34),
		2.6,
		7.4
	)
	root.add_child(hearth_light)
	_flicker_lights.append({
		"light": hearth_light,
		"base_energy": 2.6,
		"amp": 0.28,
		"freq": 3.4,
		"phase": 0.7,
	})

	return root


func _build_tatami_table_set(
	parent: Node3D,
	base_pos: Vector3,
	table_size: Vector3,
	wood_mat: StandardMaterial3D,
	dark_wood_mat: StandardMaterial3D,
	cushion_mat: StandardMaterial3D,
	cup_body_mat: StandardMaterial3D,
	tea_glow_mat: StandardMaterial3D
) -> void:
	# Tabletop & 4 legs
	var top_thick := 0.09
	_add_box(parent, Vector3(table_size.x, top_thick, table_size.z), base_pos + Vector3(0.0, table_size.y - top_thick * 0.5, 0.0), wood_mat)
	var leg_h := table_size.y - top_thick
	var lx := table_size.x * 0.42
	var lz := table_size.z * 0.40
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_box(parent, Vector3(0.11, leg_h, 0.11), base_pos + Vector3(sx * lx, leg_h * 0.5, sz * lz), dark_wood_mat)

	# Small glowing tea cup centerpiece on each table
	var top_y := base_pos.y + table_size.y
	_add_cylinder(parent, 0.062, 0.052, 0.095, Vector3(base_pos.x, top_y + 0.048, base_pos.z), cup_body_mat)
	_add_cylinder(parent, 0.05, 0.05, 0.018, Vector3(base_pos.x, top_y + 0.092, base_pos.z), tea_glow_mat)

	# 2 Low wooden stools with crimson seat cushions
	var stool_h := minf(0.36, table_size.y * 0.62)
	var stool_offset_z := table_size.z * 0.5 + 0.30
	for sz in [-1.0, 1.0]:
		var spos := base_pos + Vector3(0.0, 0.0, sz * stool_offset_z)
		_add_box(parent, Vector3(0.42, stool_h, 0.38), spos + Vector3(0.0, stool_h * 0.5, 0.0), dark_wood_mat)
		_add_box(parent, Vector3(0.36, 0.06, 0.32), spos + Vector3(0.0, stool_h + 0.03, 0.0), cushion_mat)


# ==============================================================================
# 4. FIREFLY TRAIL INTERACTIVE CAMPFIRE SANCTUARY PROP
# ==============================================================================

func build_trail_campfire(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "TrailCampfire"
	root.position = to_local(pos) if is_inside_tree() else pos
	root.set_meta("prop_type", "campfire")
	root.set_meta("interact_radius", 2.8)
	add_child(root)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20260612

	var ash_mat := HD2DSceneHelpers.make_matte_ground_material(TEX_STONE_FLAG, Vector3(1, 1, 1))
	ash_mat.albedo_color = Color(0.18, 0.16, 0.16)
	ash_mat.roughness = 0.98

	var stone_mats: Array[StandardMaterial3D] = []
	for tone in [Color(0.62, 0.60, 0.58), Color(0.50, 0.52, 0.56), Color(0.58, 0.54, 0.48)]:
		var sm := HD2DSceneHelpers.make_matte_ground_material(TEX_STONE_FLAG, Vector3(1, 1, 1))
		sm.albedo_color = tone
		sm.roughness = 0.97
		stone_mats.append(sm)

	var bark_mat := HD2DSceneHelpers.make_matte_ground_material(TEX_BARK, Vector3(1, 2, 1))
	bark_mat.roughness = 0.98

	var ember_bed_mat := _make_matte_color_material(
		Color(1.0, 0.38, 0.10), 0.96, false, true, Color(1.0, 0.34, 0.08), 2.4
	)
	var outer_flame_mat := _make_matte_color_material(
		Color(1.0, 0.42, 0.10, 0.88), 0.96, true, true, Color(1.0, 0.38, 0.08), 2.5
	)
	var mid_flame_mat := _make_matte_color_material(
		Color(1.0, 0.68, 0.18, 0.92), 0.96, true, true, Color(1.0, 0.62, 0.14), 2.9
	)
	var core_flame_mat := _make_matte_color_material(
		Color(1.0, 0.92, 0.48, 0.95), 0.96, true, true, Color(1.0, 0.86, 0.36), 3.3
	)
	var spark_mat := _make_matte_color_material(
		Color(1.0, 0.82, 0.32), 0.96, false, true, Color(1.0, 0.72, 0.22), 3.2
	)

	# 4a. Scorched Ash Bed & Glowing Charcoal Embers
	_add_cylinder(root, 0.76, 0.82, 0.06, Vector3(0.0, 0.03, 0.0), ash_mat)
	_add_cylinder(root, 0.40, 0.46, 0.09, Vector3(0.0, 0.06, 0.0), ember_bed_mat)

	# 4b. Ring of 10 Matte River Stones
	var stone_count := 10
	for i in range(stone_count):
		var a := float(i) * (TAU / float(stone_count)) + rng.randf_range(-0.08, 0.08)
		var r := rng.randf_range(0.74, 0.84)
		var sz := Vector3(
			rng.randf_range(0.28, 0.40),
			rng.randf_range(0.18, 0.28),
			rng.randf_range(0.24, 0.34)
		)
		var st := _add_box(root, sz, Vector3(cos(a) * r, sz.y * 0.44, sin(a) * r), stone_mats[i % stone_mats.size()])
		st.rotation = Vector3(
			rng.randf_range(-0.14, 0.14),
			-a + rng.randf_range(-0.25, 0.25),
			rng.randf_range(-0.14, 0.14)
		)

	# 4c. Crossed Timber Firewood Logs + 2 Cozy Resting Seat Logs
	for i in range(4):
		var a := float(i) * (TAU / 4.0) + 0.38
		var log_mesh := _add_cylinder(root, 0.085, 0.095, 0.96, Vector3(cos(a) * 0.16, 0.22, sin(a) * 0.16), bark_mat)
		log_mesh.rotation = Vector3(sin(a) * 0.96, a, -cos(a) * 0.96)

	for seat_cfg in [
		{"pos": Vector3(-1.38, 0.18, 0.58), "rot_y": 0.42},
		{"pos": Vector3(1.42, 0.18, 0.52), "rot_y": -0.46},
	]:
		var seat := _add_cylinder(root, 0.19, 0.21, 1.38, seat_cfg["pos"], bark_mat)
		seat.rotation = Vector3(0.0, float(seat_cfg["rot_y"]), PI * 0.5)

	# 4d. Flickering Warm 3D Ember Flames (5 Layered Pixel-Aesthetic Tongues)
	var flame_specs := [
		{"pos": Vector3(0.0, 0.44, 0.0), "size": Vector3(0.32, 0.66, 0.32), "mat": outer_flame_mat, "freq": 7.4, "phase": 0.0},
		{"pos": Vector3(0.11, 0.36, 0.08), "size": Vector3(0.22, 0.48, 0.22), "mat": mid_flame_mat, "freq": 8.9, "phase": 1.4},
		{"pos": Vector3(-0.12, 0.35, -0.06), "size": Vector3(0.22, 0.46, 0.22), "mat": mid_flame_mat, "freq": 8.2, "phase": 2.9},
		{"pos": Vector3(0.04, 0.30, -0.10), "size": Vector3(0.20, 0.42, 0.20), "mat": outer_flame_mat, "freq": 9.5, "phase": 4.2},
		{"pos": Vector3(0.0, 0.30, 0.0), "size": Vector3(0.16, 0.36, 0.16), "mat": core_flame_mat, "freq": 10.6, "phase": 5.1},
	]
	for spec in flame_specs:
		var fl := _add_box(root, spec["size"], spec["pos"], spec["mat"])
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fl.rotation_degrees.y = rng.randf_range(0.0, 45.0)
		_campfire_flames.append({
			"node": fl,
			"base_pos": spec["pos"],
			"base_rot_y": fl.rotation.y,
			"freq": float(spec["freq"]),
			"phase": float(spec["phase"]),
		})

	# 4e. Rising Ember Sparks (10 Spiraling Sparks)
	var spark_cube := BoxMesh.new()
	spark_cube.size = Vector3.ONE
	for i in range(CAMPFIRE_SPARK_COUNT):
		var sp := MeshInstance3D.new()
		sp.mesh = spark_cube
		sp.material_override = spark_mat
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var base_size := rng.randf_range(0.042, 0.068)
		sp.scale = Vector3.ONE * base_size
		root.add_child(sp)

		_campfire_sparks.append({
			"node": sp,
			"progress": float(i) / float(CAMPFIRE_SPARK_COUNT),
			"rate": rng.randf_range(0.45, 0.78),
			"max_height": rng.randf_range(1.6, 2.4),
			"radius": rng.randf_range(0.16, 0.48),
			"phase": rng.randf_range(0.0, TAU),
			"base_size": base_size,
		})

	# 4f. Warm Sanctuary Firelight (OmniLight3D)
	var fire_light := HD2DSceneHelpers.make_warm_lantern_light(
		Vector3(0.0, 1.18, 0.0),
		Color(1.0, 0.64, 0.24),
		3.4,
		9.2
	)
	root.add_child(fire_light)
	_flicker_lights.append({
		"light": fire_light,
		"base_energy": 3.4,
		"amp": 0.55,
		"freq": 6.8,
		"phase": 1.9,
	})

	return root


func _add_box(parent: Node3D, size: Vector3, local_pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = local_pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _add_cylinder(parent: Node3D, top_r: float, bottom_r: float, height: float, local_pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bottom_r
	cm.height = height
	cm.radial_segments = 10
	mi.mesh = cm
	mi.position = local_pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


# ==============================================================================
# FRAME UPDATE (LEAVES, POLLEN, POOLED DUST, STEAM, FLAMES, SPARKS, FIRELIGHT)
# ==============================================================================

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var reduced := _is_reduced_motion()
	var motion_scale := REDUCED_MOTION_DRIFT_SCALE if reduced else 1.0
	_time_accum += dt * motion_scale

	_update_maple_leaves(dt, motion_scale, reduced)
	_update_dusk_pollen(dt, motion_scale)
	_update_dust_pool(dt)
	_update_hearth_steam(dt, motion_scale)
	_update_campfire_fx(dt, motion_scale, reduced)
	_update_flicker_lights(reduced)


func _update_maple_leaves(dt: float, motion_scale: float, reduced: bool) -> void:
	var span_x := _bounds_max.x - _bounds_min.x
	var span_z := _bounds_max.z - _bounds_min.z
	for item in _leaves:
		var leaf := item["node"] as Node3D
		if not is_instance_valid(leaf):
			continue
		var vel: Vector3 = item["vel"]
		var phase: float = item["phase"]
		var freq: float = item["flutter_freq"]
		var amp: float = item["flutter_amp"]

		var sway_x := sin(_time_accum * freq + phase) * amp
		var sway_z := cos(_time_accum * freq * 0.8 + phase) * amp * 0.7
		leaf.position += (vel + Vector3(sway_x, 0.0, sway_z)) * dt * motion_scale

		if not reduced:
			var spin: Vector3 = item["spin"]
			leaf.rotation += spin * dt
			leaf.rotation.z += sin(_time_accum * freq * 1.4 + phase) * 0.9 * dt

		# Seamless wrap inside diorama bounds
		if leaf.position.y < _bounds_min.y:
			leaf.position.y = _bounds_max.y
			leaf.position.x = _bounds_min.x + fposmod(leaf.position.x - _bounds_min.x + span_x * 0.37, span_x)
			leaf.position.z = _bounds_min.z + fposmod(leaf.position.z - _bounds_min.z + span_z * 0.23, span_z)
		if leaf.position.x < _bounds_min.x:
			leaf.position.x = _bounds_max.x
		elif leaf.position.x > _bounds_max.x:
			leaf.position.x = _bounds_min.x
		if leaf.position.z > _bounds_max.z:
			leaf.position.z = _bounds_min.z
		elif leaf.position.z < _bounds_min.z:
			leaf.position.z = _bounds_max.z


func _update_dusk_pollen(dt: float, motion_scale: float) -> void:
	for item in _pollen:
		var mote := item["node"] as Node3D
		if not is_instance_valid(mote):
			continue
		var prog := fposmod(float(item["progress"]) + float(item["rise_rate"]) * dt * motion_scale, 1.0)
		item["progress"] = prog
		var base: Vector3 = item["base"]
		var phase: float = item["phase"]
		var rad: float = item["sway_rad"]
		var freq: float = item["sway_freq"]

		mote.position = base + Vector3(
			sin(_time_accum * freq + phase) * rad,
			prog * float(item["rise_height"]),
			cos(_time_accum * freq * 0.85 + phase) * rad
		)
		var env_scale := sin(prog * PI)
		var s := maxf(0.001, float(item["base_size"]) * (0.35 + 0.75 * env_scale))
		mote.scale = Vector3.ONE * s


func _update_dust_pool(dt: float) -> void:
	for slot in _dust_pool:
		if not bool(slot["active"]):
			continue
		var age := float(slot["age"]) + dt
		var life := float(slot["lifetime"])
		var puff := slot["node"] as MeshInstance3D
		var mat := slot["mat"] as StandardMaterial3D
		if age >= life or not is_instance_valid(puff):
			slot["active"] = false
			if is_instance_valid(puff):
				puff.visible = false
			continue

		slot["age"] = age
		var t := age / life
		var vel: Vector3 = slot["vel"]
		vel.y += float(slot["gravity"]) * dt
		if not bool(slot["is_splash"]):
			vel.x *= maxf(0.0, 1.0 - 2.6 * dt)
			vel.z *= maxf(0.0, 1.0 - 2.6 * dt)
		slot["vel"] = vel

		puff.position += vel * dt
		puff.rotation += (slot["rot_speed"] as Vector3) * dt

		var ease_out := 1.0 - pow(1.0 - t, 2.0)
		var size_mul := lerpf(1.0, 0.55, t) if bool(slot["is_splash"]) else lerpf(1.0, 1.85, ease_out)
		puff.scale = Vector3.ONE * (float(slot["base_size"]) * size_mul)

		var base_col: Color = slot["base_color"]
		var col := base_col
		col.a = base_col.a * (1.0 - t)
		mat.albedo_color = col


func _update_hearth_steam(dt: float, motion_scale: float) -> void:
	for item in _steam_puffs:
		var puff := item["node"] as MeshInstance3D
		var mat := item["mat"] as StandardMaterial3D
		if not is_instance_valid(puff):
			continue
		var prog := fposmod(float(item["progress"]) + float(item["rate"]) * dt * motion_scale, 1.0)
		item["progress"] = prog
		var origin: Vector3 = item["origin"]
		var phase: float = item["phase"]
		puff.position = origin + Vector3(
			sin(_time_accum * 1.8 + phase + prog * 3.0) * 0.10 * prog,
			prog * float(item["rise"]),
			cos(_time_accum * 1.5 + phase) * 0.08 * prog
		)
		var s := float(item["base_size"]) * (0.75 + 1.35 * prog)
		puff.scale = Vector3.ONE * s
		var col := mat.albedo_color
		col.a = 0.36 * sin(prog * PI)
		mat.albedo_color = col


func _update_campfire_fx(dt: float, motion_scale: float, reduced: bool) -> void:
	for item in _campfire_flames:
		var fl := item["node"] as Node3D
		if not is_instance_valid(fl):
			continue
		var base_pos: Vector3 = item["base_pos"]
		if reduced:
			fl.position = base_pos
			fl.scale = Vector3.ONE
			continue
		var freq: float = item["freq"]
		var phase: float = item["phase"]
		var wave := sin(_time_accum * freq + phase)
		var wave2 := cos(_time_accum * freq * 1.37 + phase * 1.7)
		var sy := 0.86 + 0.24 * wave + 0.10 * wave2
		var sxz := 0.92 - 0.08 * wave
		fl.scale = Vector3(sxz, sy, sxz)
		fl.position = base_pos + Vector3(wave2 * 0.028, (sy - 1.0) * 0.14, wave * 0.022)
		fl.rotation.y = float(item["base_rot_y"]) + wave2 * 0.18

	for item in _campfire_sparks:
		var sp := item["node"] as Node3D
		if not is_instance_valid(sp):
			continue
		var prog := fposmod(float(item["progress"]) + float(item["rate"]) * dt * motion_scale, 1.0)
		item["progress"] = prog
		var phase: float = item["phase"]
		var r := float(item["radius"]) * (0.35 + 0.65 * prog)
		var angle := phase + prog * 4.2
		sp.position = Vector3(
			cos(angle) * r,
			0.35 + prog * float(item["max_height"]),
			sin(angle) * r
		)
		var s := maxf(0.001, float(item["base_size"]) * (1.0 - prog * 0.85) * minf(1.0, prog * 5.0))
		sp.scale = Vector3.ONE * s


func _update_flicker_lights(reduced: bool) -> void:
	for item in _flicker_lights:
		var light := item["light"] as OmniLight3D
		if not is_instance_valid(light):
			continue
		var base_e: float = item["base_energy"]
		if reduced:
			light.light_energy = base_e
			continue
		var freq: float = item["freq"]
		var phase: float = item["phase"]
		var amp: float = item["amp"]
		light.light_energy = base_e + (sin(_time_accum * freq + phase) * 0.65 + sin(_time_accum * freq * 2.13 + phase) * 0.35) * amp
