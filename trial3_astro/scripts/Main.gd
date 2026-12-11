extends Node3D

enum Stage { POUR, SEESAW, TORTOISE, VICTORY }

const WALK_SPEED := 7.0
const JUMP_VEL := 9.2
const GRAVITY := 22.0
const SLAB_DEPTH := 3.4
const PLAYER_HALF_W := 0.36
const CRATE_HALF_W := 0.62

var tex_crate: Texture2D = preload("res://assets/sprites/crate.png")
var tex_gong: Texture2D = preload("res://assets/sprites/gong.png")
var tex_door: Texture2D = preload("res://assets/sprites/exit_door.png")
var tex_tortoise: Texture2D = preload("res://assets/sprites/tortoise.png")
var tex_stone: Texture2D = preload("res://assets/sprites/stone.png")
var tex_plank: Texture2D = preload("res://assets/sprites/plank.png")
var tex_water: Texture2D = preload("res://assets/sprites/water_tile.png")
var tex_stone_tile: Texture2D = preload("res://assets/sprites/stone_tile.png")

var cam: Camera3D
var world_base: Node3D
var world_pivot: Node3D
var stage_root: Node3D
var player_node: LivelyBot

var triangle_group: Node3D
var pupil_left: MeshInstance3D
var pupil_right: MeshInstance3D
var cairn_top_pebble: MeshInstance3D

var lbl_title: Label
var lbl_stages: Label
var lbl_balance: Label
var lbl_status: Label
var lbl_hint: Label
var lbl_context: Label3D

var stage: int = Stage.POUR
var world_angle := 0.0
var target_world_angle := 0.0
var elapsed := 0.0
var shake_t := 0.0
var status_t := 0.0

# Player slab-local physics
var px := 0.0
var py := 0.0
var pvx := 0.0
var pvy := 0.0
var on_ground := true
var coyote_t := 0.0
var jump_buf := 0.0
var fallen_dead := false

# Stage 1: Pour the World nodes & state
var gong_struck := false
var gong_ring_t := 0.0
var gong_ring_mesh: MeshInstance3D
var crate_mesh: MeshInstance3D
var crate_x := 3.2
var crate_y := 0.62
var crate_vx := 0.0
var crack_plugged := false
var gate_open := false
var gate_mesh: MeshInstance3D
var basin_water_mesh: MeshInstance3D
var basin_water_level := 1.0
var stream_mesh: MeshInstance3D
var drain_mesh: MeshInstance3D
var water_flow_x := 5.6
var pit_water_mesh: MeshInstance3D
var pit_water_h := 0.0
var water_drained := false
var raft_mesh: MeshInstance3D
var raft_y := -2.05
var stones: Array[Dictionary] = []
var dust_puffs: Array[Dictionary] = []

# Stage 2 & 3: Seesaw & Tortoise nodes & state
const SEESAW_MIN_X := -6.5
const SEESAW_MAX_X := 13.2
const SEESAW_DOOR_X := 12.0
var seesaw_crate_mesh: MeshInstance3D
var seesaw_crate_x := -1.6
var grabbing_crate := false
var grab_side := 1.0
var tortoise_sprite: Sprite3D
var tortoise_x := -0.8
var tortoise_anim_t := 0.0
var tortoise_started := false
var tipping_lost := false
var rock_stop_node: Node3D
var fulcrum_node: Node3D


func _ready() -> void:
	_setup_emerald_sky_and_lights()
	_build_base_and_scenery()
	_build_player()
	_build_camera()
	_build_hud()
	_enter_stage(Stage.POUR)

	if "--test-stages" in OS.get_cmdline_user_args():
		for st: int in [Stage.POUR, Stage.SEESAW, Stage.TORTOISE, Stage.VICTORY]:
			_enter_stage(st)
			_process(0.016)
		print("TRIAL3_ALL_STAGES_OK")
		get_tree().quit()


func _mat(col: Color, rough: float = 0.88, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	return m


func _pixel_mat(tex: Texture2D, uv_scale: Vector3 = Vector3.ONE, albedo: Color = Color.WHITE, transparent: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = albedo
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_scale = uv_scale
	m.roughness = 0.9
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _setup_emerald_sky_and_lights() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#07361d")
	sky_mat.sky_horizon_color = Color("#20a850")
	sky_mat.ground_bottom_color = Color("#051f11")
	sky_mat.ground_horizon_color = Color("#167a3b")

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#94e8ae")
	env.ambient_light_energy = 0.54
	env.fog_enabled = true
	env.fog_light_color = Color("#197c3e")
	env.fog_density = 0.011
	env.glow_enabled = true
	env.glow_intensity = 0.42

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3(-9, 16, 11), Vector3.ZERO, Vector3.UP)
	sun.light_color = Color("#f7ffeb")
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	add_child(sun)

	var rim := DirectionalLight3D.new()
	rim.look_at_from_position(Vector3(10, 7, -12), Vector3.ZERO, Vector3.UP)
	rim.light_color = Color("#45ff90")
	rim.light_energy = 0.5
	add_child(rim)

	# Twinkling stars in the emerald nebula sky
	var star_mm := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 170
	var sbox := SphereMesh.new()
	sbox.radius = 0.085
	sbox.height = 0.17
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color("#dcffe6")
	sbox.material = smat
	mm.mesh = sbox
	for i in range(170):
		var x: float = fmod(i * 7.31, 46.0) - 23.0
		var y: float = fmod(i * 4.17, 22.0) - 8.0
		var z: float = -10.0 - float(i % 12)
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y, z)))
	star_mm.multimesh = mm
	add_child(star_mm)


func _build_base_and_scenery() -> void:
	world_base = Node3D.new()
	add_child(world_base)

	# Stationary Stone Fulcrum (▲) at x = 0
	fulcrum_node = Node3D.new()
	var fmesh := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(2.1, 1.8, 2.4)
	fmesh.mesh = prism
	fmesh.material_override = _mat(Color("#434850"), 0.88)
	fmesh.position = Vector3(0.0, -1.7, 0.0)
	fulcrum_node.add_child(fmesh)
	world_base.add_child(fulcrum_node)

	# Stationary Resting Rock Stop under left side for Stages 2 & 3
	rock_stop_node = Node3D.new()
	var rmesh := MeshInstance3D.new()
	var rbox := SphereMesh.new()
	rbox.radius = 1.15
	rbox.height = 1.6
	rmesh.mesh = rbox
	rmesh.material_override = _mat(Color("#484e57"), 0.9)
	rmesh.scale = Vector3(1.25, 0.85, 1.1)
	rmesh.position = Vector3(-5.2, -2.05, 0.0)
	rock_stop_node.add_child(rmesh)
	world_base.add_child(rock_stop_node)

	# Background stacked rock cairn & floating googly-eyed triangle mascot (from reference look!)
	_build_cairn_backdrop()
	_build_googly_triangle_backdrop()

	world_pivot = Node3D.new()
	add_child(world_pivot)

	stage_root = Node3D.new()
	world_pivot.add_child(stage_root)


func _build_cairn_backdrop() -> void:
	var cairn := Node3D.new()
	cairn.position = Vector3(-6.2, 0.25, -4.8)
	world_base.add_child(cairn)

	var rock_m := _mat(Color("#4a4f56"), 0.88)
	var moss_m := _mat(Color("#34a841"), 0.85)
	for tier in [
		[0.0, 0.35, 0.0, 1.15, 0.6, 1.0],
		[0.08, 0.92, -0.05, 0.9, 0.52, 0.82],
		[-0.04, 1.42, 0.02, 0.64, 0.44, 0.6],
		[0.02, 1.84, 0.0, 0.38, 0.32, 0.36],
	]:
		var rock := MeshInstance3D.new()
		var rm := SphereMesh.new()
		rm.radius = 0.55
		rm.height = 0.9
		rm.radial_segments = 9
		rm.rings = 5
		rock.mesh = rm
		rock.material_override = rock_m
		rock.scale = Vector3(tier[3], tier[4], tier[5])
		rock.position = Vector3(tier[0], tier[1], tier[2])
		cairn.add_child(rock)

	var moss := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 0.24
	mm.height = 0.22
	moss.mesh = mm
	moss.material_override = moss_m
	moss.position = Vector3(-0.22, 1.05, 0.25)
	cairn.add_child(moss)

	cairn_top_pebble = MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(0.16, 0.42, 0.16)
	cairn_top_pebble.mesh = cbox
	cairn_top_pebble.material_override = rock_m
	cairn_top_pebble.position = Vector3(0.06, 2.55, 0.0)
	cairn_top_pebble.rotation.z = -0.2
	cairn.add_child(cairn_top_pebble)


func _build_googly_triangle_backdrop() -> void:
	triangle_group = Node3D.new()
	triangle_group.position = Vector3(5.6, 2.35, -5.0)
	world_base.add_child(triangle_group)

	var green_glow := StandardMaterial3D.new()
	green_glow.albedo_color = Color("#28f058")
	green_glow.emission_enabled = true
	green_glow.emission = Color("#1be64f")
	green_glow.emission_energy_multiplier = 1.55
	green_glow.roughness = 0.25

	var verts := [
		Vector3(0.0, 1.25, 0.0),
		Vector3(-1.2, -0.88, 0.0),
		Vector3(1.2, -0.88, 0.0),
	]
	for pair in [[0, 1], [1, 2], [2, 0]]:
		var a: Vector3 = verts[pair[0]]
		var b: Vector3 = verts[pair[1]]
		var mid := (a + b) * 0.5
		var diff := b - a
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(diff.length() + 0.16, 0.36, 0.44)
		bar.mesh = bm
		bar.material_override = green_glow
		bar.position = mid
		bar.rotation.z = atan2(diff.y, diff.x)
		triangle_group.add_child(bar)

	var sclera_m := _mat(Color("#ffffff"), 0.2)
	var pupil_m := StandardMaterial3D.new()
	pupil_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pupil_m.albedo_color = Color("#10141a")

	var sclera_mesh := SphereMesh.new()
	sclera_mesh.radius = 0.36
	sclera_mesh.height = 0.72

	var pupil_mesh := SphereMesh.new()
	pupil_mesh.radius = 0.125
	pupil_mesh.height = 0.25

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		eye.mesh = sclera_mesh
		eye.material_override = sclera_m
		eye.scale = Vector3(1.0, 1.0, 0.45)
		eye.position = Vector3(side * 0.34, 0.56, 0.22)
		triangle_group.add_child(eye)

		var pup := MeshInstance3D.new()
		pup.mesh = pupil_mesh
		pup.material_override = pupil_m
		pup.scale = Vector3(1.0, 1.0, 0.4)
		pup.position = Vector3(side * 0.34, 0.54, 0.37)
		triangle_group.add_child(pup)
		if side < 0.0:
			pupil_left = pup
		else:
			pupil_right = pup


func _build_player() -> void:
	player_node = LivelyBot.new()
	world_pivot.add_child(player_node)

	lbl_context = Label3D.new()
	lbl_context.pixel_size = 0.012
	lbl_context.font_size = 28
	lbl_context.outline_size = 6
	lbl_context.modulate = Color("#ffe599")
	lbl_context.position = Vector3(0.0, 2.35, 0.1)
	lbl_context.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl_context.text = ""
	player_node.add_child(lbl_context)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 44.0
	add_child(cam)


func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	lbl_title = _make_label(Vector2(20, 14), Vector2(420, 32), 20, Color("#dcffe6"), canvas)
	lbl_stages = _make_label(Vector2(740, 14), Vector2(520, 26), 14, Color("#b0ecc2"), canvas)
	lbl_stages.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_stages.text = "[1] Pour the World   [2] Seesaw   [3] Tortoise   [R] Reset"

	lbl_balance = _make_label(Vector2(240, 48), Vector2(800, 28), 16, Color("#ffe196"), canvas)
	lbl_balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_status = _make_label(Vector2(240, 96), Vector2(800, 64), 22, Color.WHITE, canvas)
	lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_hint = _make_label(Vector2(140, 676), Vector2(1000, 28), 15, Color("#e8ffef"), canvas)
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _make_label(pos: Vector2, sz: Vector2, fsize: int, col: Color, parent: Node) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0.04, 0.07, 0.05, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(l)
	return l


func _add_slate_grass_block(x0: float, x1: float, y_top: float, height: float, add_grass_tufts: bool = true) -> void:
	var w: float = x1 - x0
	var cx: float = (x0 + x1) * 0.5

	# Dark slate rock base
	var rock := MeshInstance3D.new()
	var rbox := BoxMesh.new()
	rbox.size = Vector3(w, height, SLAB_DEPTH)
	rock.mesh = rbox
	rock.material_override = _mat(Color("#363b42"), 0.92)
	rock.position = Vector3(cx, y_top - height * 0.5, 0.0)
	stage_root.add_child(rock)

	# Stepped stone surface top plate (like the carved stone slabs in reference image)
	var stone_cap := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(w + 0.06, 0.16, SLAB_DEPTH + 0.08)
	stone_cap.mesh = sbox
	stone_cap.material_override = _mat(Color("#4b5159"), 0.86)
	stone_cap.position = Vector3(cx, y_top - 0.07, 0.0)
	stage_root.add_child(stone_cap)

	# Lush emerald grass patches + 3D grass blades along the back/top edge
	if add_grass_tufts and w >= 2.2:
		var grass_mat := _mat(Color("#2ea83c"), 0.85)
		var blade_mat := _mat(Color("#3ec94c"), 0.82)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(absf(cx) * 137.0) + 19

		var patch_w: float = minf(w * 0.55, 3.8)
		var gp := MeshInstance3D.new()
		var gmesh := CylinderMesh.new()
		gmesh.top_radius = 0.92
		gmesh.bottom_radius = 1.04
		gmesh.height = 0.12
		gmesh.radial_segments = 10
		gp.mesh = gmesh
		gp.material_override = grass_mat
		gp.scale = Vector3(patch_w * 0.5, 1.0, 0.65)
		gp.position = Vector3(cx, y_top + 0.02, -SLAB_DEPTH * 0.25)
		stage_root.add_child(gp)

		var blade_count: int = int(patch_w * 10)
		var gmm := MultiMesh.new()
		gmm.transform_format = MultiMesh.TRANSFORM_3D
		gmm.instance_count = blade_count
		var blade := PrismMesh.new()
		blade.size = Vector3(0.07, 0.24, 0.04)
		blade.material = blade_mat
		gmm.mesh = blade
		for i in range(blade_count):
			var bx: float = cx + rng.randf_range(-patch_w * 0.42, patch_w * 0.42)
			var bz: float = -SLAB_DEPTH * 0.25 + rng.randf_range(-0.45, 0.45)
			var b := Basis().rotated(Vector3.UP, rng.randf_range(0, TAU))
			gmm.set_instance_transform(i, Transform3D(b, Vector3(bx, y_top + 0.14, bz)))
		var grass_mm := MultiMeshInstance3D.new()
		grass_mm.multimesh = gmm
		stage_root.add_child(grass_mm)


func _clear_stage_nodes() -> void:
	for ch in stage_root.get_children():
		ch.queue_free()
	for st: Dictionary in stones:
		var sp: Node = st["node"]
		sp.queue_free()
	stones.clear()
	for d: Dictionary in dust_puffs:
		var dm: Node = d["node"]
		dm.queue_free()
	dust_puffs.clear()


func _enter_stage(new_stage: int) -> void:
	_clear_stage_nodes()
	stage = new_stage
	world_angle = 0.0
	target_world_angle = 0.0
	world_pivot.rotation.z = 0.0
	pvx = 0.0
	pvy = 0.0
	on_ground = true
	fallen_dead = false
	tipping_lost = false
	lbl_balance.text = ""
	lbl_status.text = ""
	status_t = 0.0
	player_node.visible = (stage != Stage.VICTORY)

	if stage == Stage.POUR:
		_setup_stage_pour()
	elif stage == Stage.SEESAW:
		_setup_stage_seesaw()
	elif stage == Stage.TORTOISE:
		_setup_stage_tortoise()
	elif stage == Stage.VICTORY:
		_setup_stage_victory()


func _setup_stage_pour() -> void:
	fulcrum_node.visible = true
	rock_stop_node.visible = false
	px = -3.4
	py = 0.0
	gong_struck = false
	gong_ring_t = 0.0
	crate_x = 3.2
	crate_y = 0.62
	crate_vx = 0.0
	crack_plugged = false
	gate_open = false
	basin_water_level = 1.0
	water_flow_x = 5.6
	pit_water_h = 0.0
	water_drained = false
	raft_y = -2.05

	# Elevated drone-view 3D camera
	cam.position = Vector3(0.0, 6.2, 15.6)
	cam.look_at(Vector3(0.0, 0.2, -0.4), Vector3.UP)
	lbl_title.text = "1. Pour the World"
	lbl_hint.text = "Move: A/D or Arrows (Mirrored!)   •   Jump: Space / W   •   Action (Gong / Shoot): E or Click   •   Reset: R"

	_add_slate_grass_block(-11.4, -8.8, 3.2, 4.3, true)
	_add_slate_grass_block(-8.8, -5.4, -2.2, 0.9, false)
	_add_slate_grass_block(-5.4, -2.4, 0.0, 1.1, true)
	_add_slate_grass_block(-1.1, 10.6, 0.0, 1.1, true)

	# Basin back wall
	var bwall := MeshInstance3D.new()
	var bwbox := BoxMesh.new()
	bwbox.size = Vector3(0.5, 1.9, SLAB_DEPTH)
	bwall.mesh = bwbox
	bwall.material_override = _pixel_mat(tex_stone_tile, Vector3(1, 2, 1))
	bwall.position = Vector3(10.35, 0.95, 0.0)
	stage_root.add_child(bwall)

	# Basin Water
	basin_water_mesh = MeshInstance3D.new()
	var bwm := BoxMesh.new()
	bwm.size = Vector3(4.3, 1.6, SLAB_DEPTH - 0.3)
	basin_water_mesh.mesh = bwm
	basin_water_mesh.material_override = _pixel_mat(tex_water, Vector3(3, 1.5, 1), Color.WHITE, true)
	basin_water_mesh.position = Vector3(7.95, 0.8, 0.0)
	stage_root.add_child(basin_water_mesh)

	# Basin Gate
	gate_mesh = MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.35, 1.75, SLAB_DEPTH - 0.2)
	gate_mesh.mesh = gm
	gate_mesh.material_override = _pixel_mat(tex_plank, Vector3(1, 2, 1))
	gate_mesh.position = Vector3(5.6, 0.875, 0.0)
	stage_root.add_child(gate_mesh)

	stream_mesh = MeshInstance3D.new()
	stream_mesh.mesh = BoxMesh.new()
	stream_mesh.material_override = _pixel_mat(tex_water, Vector3(4, 1, 1), Color.WHITE, true)
	stream_mesh.visible = false
	stage_root.add_child(stream_mesh)

	drain_mesh = MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(0.8, 4.5, 1.4)
	drain_mesh.mesh = dm
	drain_mesh.material_override = _pixel_mat(tex_water, Vector3(1, 3, 1), Color.WHITE, true)
	drain_mesh.position = Vector3(-1.75, -2.25, 0.0)
	drain_mesh.visible = false
	stage_root.add_child(drain_mesh)

	pit_water_mesh = MeshInstance3D.new()
	var pwm := BoxMesh.new()
	pwm.size = Vector3(3.36, 1.0, SLAB_DEPTH - 0.15)
	pit_water_mesh.mesh = pwm
	pit_water_mesh.material_override = _pixel_mat(tex_water, Vector3(2.5, 2, 1), Color.WHITE, true)
	pit_water_mesh.visible = false
	stage_root.add_child(pit_water_mesh)

	raft_mesh = MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(2.5, 0.28, 2.1)
	raft_mesh.mesh = rm
	raft_mesh.material_override = _pixel_mat(tex_plank, Vector3(2, 1, 1))
	raft_mesh.position = Vector3(-7.1, raft_y, 0.0)
	stage_root.add_child(raft_mesh)

	crate_mesh = MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.24, 1.24, 1.24)
	crate_mesh.mesh = cm
	crate_mesh.material_override = _pixel_mat(tex_crate)
	crate_mesh.position = Vector3(crate_x, crate_y, 0.0)
	stage_root.add_child(crate_mesh)

	var gong_sp := Sprite3D.new()
	gong_sp.texture = tex_gong
	gong_sp.pixel_size = 0.062
	gong_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	gong_sp.shaded = true
	gong_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	gong_sp.position = Vector3(-4.2, 16.0 * gong_sp.pixel_size, -0.45)
	stage_root.add_child(gong_sp)

	gong_ring_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.8
	torus.outer_radius = 0.95
	gong_ring_mesh.mesh = torus
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = Color("#ffe082")
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gong_ring_mesh.material_override = ring_mat
	gong_ring_mesh.rotation.x = PI * 0.5
	gong_ring_mesh.position = Vector3(-4.2, 1.0, -0.45)
	gong_ring_mesh.visible = false
	stage_root.add_child(gong_ring_mesh)

	var door_sp := Sprite3D.new()
	door_sp.texture = tex_door
	door_sp.pixel_size = 0.062
	door_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	door_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	door_sp.position = Vector3(-10.1, 3.2 + 18.0 * door_sp.pixel_size, -0.35)
	stage_root.add_child(door_sp)


func _setup_stage_seesaw() -> void:
	fulcrum_node.visible = true
	rock_stop_node.visible = true
	px = 1.2
	py = 0.0
	seesaw_crate_x = -1.6
	grabbing_crate = false
	target_world_angle = deg_to_rad(6.5)
	world_angle = target_world_angle

	cam.position = Vector3(3.2, 6.4, 16.6)
	cam.look_at(Vector3(3.2, 0.2, -0.4), Vector3.UP)
	lbl_title.text = "2. Weight × Distance"
	lbl_hint.text = "Move: A/D or Arrows   •   Jump: Space / W   •   Hold E/Click: Grab Box   •   Reset: R"

	_add_slate_grass_block(SEESAW_MIN_X, SEESAW_MAX_X, 0.0, 0.9, true)

	seesaw_crate_mesh = MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.24, 1.24, 1.24)
	seesaw_crate_mesh.mesh = cm
	seesaw_crate_mesh.material_override = _pixel_mat(tex_crate)
	seesaw_crate_mesh.position = Vector3(seesaw_crate_x, 0.62, 0.0)
	stage_root.add_child(seesaw_crate_mesh)

	var door_sp := Sprite3D.new()
	door_sp.texture = tex_door
	door_sp.pixel_size = 0.065
	door_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	door_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	door_sp.position = Vector3(SEESAW_DOOR_X, 18.0 * door_sp.pixel_size, -0.35)
	stage_root.add_child(door_sp)


func _setup_stage_tortoise() -> void:
	fulcrum_node.visible = true
	rock_stop_node.visible = true
	px = 1.6
	py = 0.0
	tortoise_x = -0.8
	tortoise_started = false
	target_world_angle = deg_to_rad(6.5)
	world_angle = target_world_angle

	cam.position = Vector3(3.2, 6.4, 16.6)
	cam.look_at(Vector3(3.2, 0.2, -0.4), Vector3.UP)
	lbl_title.text = "3. Walking Counterweight"
	lbl_hint.text = "Move: A/D or Arrows   •   Jump: Space / W   •   Pace with the tortoise (~4s)!   •   Reset: R"

	_add_slate_grass_block(SEESAW_MIN_X, SEESAW_MAX_X, 0.0, 0.9, true)

	tortoise_sprite = Sprite3D.new()
	tortoise_sprite.texture = tex_tortoise
	tortoise_sprite.hframes = 2
	tortoise_sprite.pixel_size = 0.075
	tortoise_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	tortoise_sprite.shaded = true
	tortoise_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	tortoise_sprite.position = Vector3(tortoise_x, 8.0 * tortoise_sprite.pixel_size, 0.2)
	stage_root.add_child(tortoise_sprite)

	var door_sp := Sprite3D.new()
	door_sp.texture = tex_door
	door_sp.pixel_size = 0.065
	door_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	door_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	door_sp.position = Vector3(SEESAW_DOOR_X, 18.0 * door_sp.pixel_size, -0.35)
	stage_root.add_child(door_sp)


func _setup_stage_victory() -> void:
	fulcrum_node.visible = true
	rock_stop_node.visible = false
	cam.position = Vector3(0.0, 5.2, 12.2)
	cam.look_at(Vector3(0.0, 0.5, 0.0), Vector3.UP)
	lbl_title.text = "Flat Earth Mastered!"
	lbl_status.text = "You balanced the flat earth!\nPress [1], [2], or [3] to replay."
	lbl_hint.text = "1: Pour the World   •   2: Weight × Distance   •   3: Walking Tortoise"

	_add_slate_grass_block(-7.0, 7.0, 0.0, 0.95, true)
	var door_sp := Sprite3D.new()
	door_sp.texture = tex_door
	door_sp.pixel_size = 0.065
	door_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	door_sp.position = Vector3(0.0, 18.0 * door_sp.pixel_size, -0.25)
	stage_root.add_child(door_sp)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_enter_stage(Stage.POUR)
			KEY_2:
				_enter_stage(Stage.SEESAW)
			KEY_3:
				_enter_stage(Stage.TORTOISE)
			KEY_R:
				if stage != Stage.VICTORY:
					_enter_stage(stage)
			KEY_SPACE, KEY_W, KEY_UP:
				jump_buf = 0.12
			KEY_E:
				_trigger_action()

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_trigger_action()


func _trigger_action() -> void:
	if stage == Stage.POUR and not fallen_dead:
		if absf(px - (-4.2)) < 1.8 and absf(py) < 1.3 and not gong_struck:
			gong_struck = true
			gong_ring_t = 1.0
			target_world_angle = deg_to_rad(8.5)
			shake_t = 0.25
			player_node.trigger_happy()
			_show_status("Gong struck! World leans left!", 2.0)
		else:
			_shoot_stone_auto()


func _shoot_stone_auto() -> void:
	if gate_open or fallen_dead:
		return
	var sx: float = px + 0.35
	var sy: float = py + 0.65
	var tx: float = 5.6
	var ty: float = 0.95
	var dx: float = tx - sx
	var dy: float = ty - sy
	var flight_t: float = clampf(absf(dx) / 14.0, 0.35, 1.0)
	var vx: float = dx / flight_t
	var vy: float = (dy + 0.5 * 12.0 * flight_t * flight_t) / flight_t

	var sp := Sprite3D.new()
	sp.texture = tex_stone
	sp.pixel_size = 0.06
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.position = Vector3(sx, sy, 0.35)
	world_pivot.add_child(sp)
	stones.append({"node": sp, "x": sx, "y": sy, "vx": vx, "vy": vy})


func _show_status(msg: String, dur: float = 2.0) -> void:
	lbl_status.text = msg
	status_t = dur


func _spawn_dust() -> void:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.1
	sm.height = 0.2
	m.mesh = sm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color("#c8d6cc")
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = dmat
	m.position = Vector3(px, py + 0.1, 0.35)
	world_pivot.add_child(m)
	dust_puffs.append({"node": m, "mat": dmat, "life": 0.32})


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	elapsed += dt

	if status_t > 0.0:
		status_t -= dt
		if status_t <= 0.0 and not fallen_dead and not tipping_lost:
			lbl_status.text = ""

	if shake_t > 0.0:
		shake_t -= dt
		cam.h_offset = randf_range(-0.12, 0.12)
		cam.v_offset = randf_range(-0.12, 0.12)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0

	# Animate background cairn pebble & googly-eyed green triangle tracking player!
	cairn_top_pebble.position.y = 2.55 + sin(elapsed * 2.4) * 0.12
	cairn_top_pebble.rotation.y += dt * 1.4
	triangle_group.position.y = 2.35 + sin(elapsed * 1.9) * 0.16
	triangle_group.rotation.y = sin(elapsed * 0.8) * 0.08
	var to_p := (Vector3(px, py + 1.0, 0.0) - triangle_group.position).normalized()
	var px_off := clampf(to_p.x * 0.12, -0.12, 0.12)
	var py_off := clampf(to_p.y * 0.1, -0.1, 0.1)
	pupil_left.position = Vector3(-0.34 + px_off, 0.56 + py_off, 0.37)
	pupil_right.position = Vector3(0.34 + px_off, 0.56 + py_off, 0.37)

	if stage == Stage.POUR:
		_update_pour(dt)
	elif stage == Stage.SEESAW:
		_update_seesaw(dt)
	elif stage == Stage.TORTOISE:
		_update_tortoise(dt)

	_update_context_prompt()
	_update_dust(dt)

	world_pivot.rotation.z = world_angle
	player_node.position = Vector3(px, py, 0.45)

	var spd_ratio := clampf(absf(pvx) / WALK_SPEED, 0.0, 1.0)
	player_node.update_life(dt, pvx, spd_ratio, on_ground)
	if on_ground and spd_ratio > 0.3 and randf() < 0.14:
		_spawn_dust()


func _update_dust(dt: float) -> void:
	var keep: Array[Dictionary] = []
	for d: Dictionary in dust_puffs:
		d["life"] = float(d["life"]) - dt
		var m: MeshInstance3D = d["node"]
		if float(d["life"]) > 0.0:
			var a: float = clampf(float(d["life"]) / 0.32, 0.0, 1.0)
			var dm: StandardMaterial3D = d["mat"]
			dm.albedo_color.a = a * 0.65
			m.scale = Vector3.ONE * (1.0 + (1.0 - a) * 1.4)
			keep.append(d)
		else:
			m.queue_free()
	dust_puffs = keep


func _get_move_x() -> float:
	# Mirrored left-right controls (D/Right -> left -1.0, A/Left -> right +1.0)
	var r := 1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0
	var l := 1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0
	return (r - l) * -1.0


func _update_pour(dt: float) -> void:
	if gong_ring_t > 0.0:
		gong_ring_t = maxf(gong_ring_t - dt * 1.4, 0.0)
		gong_ring_mesh.visible = gong_ring_t > 0.0
		var sc: float = 0.5 + (1.0 - gong_ring_t) * 2.4
		gong_ring_mesh.scale = Vector3(sc, 1.0, sc)

	world_angle = lerpf(world_angle, target_world_angle, 1.0 - exp(-5.0 * dt))

	if gong_struck and not crack_plugged:
		crate_vx -= sin(world_angle) * 26.0 * dt
		crate_vx *= 0.96
		crate_x += crate_vx * dt
		if crate_x <= -1.75:
			crate_x = -1.75
			crate_y = -0.32
			crate_vx = 0.0
			crack_plugged = true
			target_world_angle = deg_to_rad(3.2)
			shake_t = 0.16
			player_node.trigger_happy()
			_show_status("Crack plugged! Jump onto raft & shoot the gate!", 2.2)
	crate_mesh.position = Vector3(crate_x, crate_y, 0.0)

	var keep: Array[Dictionary] = []
	for st: Dictionary in stones:
		st["vy"] = float(st["vy"]) - 12.0 * dt
		st["x"] = float(st["x"]) + float(st["vx"]) * dt
		st["y"] = float(st["y"]) + float(st["vy"]) * dt
		var sx: float = st["x"]
		var sy: float = st["y"]
		var sp: Sprite3D = st["node"]
		sp.position = Vector3(sx, sy, 0.35)
		if not gate_open and absf(sx - 5.6) < 0.65 and sy >= 0.0 and sy <= 2.1:
			gate_open = true
			gate_mesh.visible = false
			shake_t = 0.2
			player_node.trigger_happy()
			sp.queue_free()
			continue
		if sx > -13.0 and sx < 13.0 and sy > -7.0:
			keep.append(st)
		else:
			sp.queue_free()
	stones = keep

	if gate_open:
		basin_water_level = maxf(basin_water_level - dt * 0.42, 0.0)
		basin_water_mesh.scale.y = maxf(basin_water_level, 0.01)
		basin_water_mesh.position.y = 0.8 * basin_water_level
		basin_water_mesh.visible = basin_water_level > 0.02

		var stop_x: float = -1.75 if not crack_plugged else -5.4
		if water_flow_x > stop_x:
			water_flow_x = maxf(water_flow_x - 14.0 * dt, stop_x)
		else:
			if not crack_plugged:
				drain_mesh.visible = basin_water_level > 0.02
				if not water_drained:
					water_drained = true
					player_node.trigger_surprised()
					_show_status("Water drained through the crack! Plug first. [R]", 99.0)
			else:
				pit_water_h = minf(pit_water_h + 2.6 * dt, 4.05)
				pit_water_mesh.visible = pit_water_h > 0.05
				pit_water_mesh.scale.y = pit_water_h
				pit_water_mesh.position = Vector3(-7.1, -2.2 + pit_water_h * 0.5, 0.0)

		var sw: float = 5.8 - water_flow_x
		if sw > 0.05 and basin_water_level > 0.02:
			stream_mesh.visible = true
			stream_mesh.scale = Vector3(sw, 0.35, SLAB_DEPTH - 0.5)
			stream_mesh.position = Vector3(water_flow_x + sw * 0.5, 0.18, 0.0)
		else:
			stream_mesh.visible = false

	var target_raft_y: float = maxf(-2.05, -2.2 + pit_water_h - 0.12)
	var old_raft_y := raft_y
	raft_y = lerpf(raft_y, target_raft_y, 1.0 - exp(-8.0 * dt))
	raft_mesh.position.y = raft_y
	var raft_dy := raft_y - old_raft_y

	_step_player_pour(dt, raft_dy)

	if not fallen_dead and absf(px - (-10.1)) < 1.0 and absf(py - 3.2) < 1.2:
		_enter_stage(Stage.SEESAW)


func _step_player_pour(dt: float, raft_dy: float) -> void:
	if fallen_dead:
		pvy -= GRAVITY * dt
		px += pvx * dt
		py += pvy * dt
		return

	var mv := _get_move_x()
	pvx = mv * WALK_SPEED

	coyote_t = 0.11 if on_ground else maxf(coyote_t - dt, 0.0)
	jump_buf = maxf(jump_buf - dt, 0.0)
	if jump_buf > 0.0 and coyote_t > 0.0:
		pvy = JUMP_VEL
		on_ground = false
		coyote_t = 0.0
		jump_buf = 0.0
		player_node.trigger_jump_stretch()
		_spawn_dust()

	pvy -= GRAVITY * dt
	var nx := clampf(px + pvx * dt, -11.0, 9.9)
	var ny := py + pvy * dt

	if nx < -8.8 + PLAYER_HALF_W and py < 2.95 and px >= -8.8 + PLAYER_HALF_W:
		nx = -8.8 + PLAYER_HALF_W
	if nx > -5.4 - PLAYER_HALF_W and py < -0.15 and px <= -5.4 - PLAYER_HALF_W:
		nx = -5.4 - PLAYER_HALF_W
	if not gate_open and nx > 5.2 and px <= 5.2 and py < 1.8:
		nx = 5.2

	if not crack_plugged and py < 1.05:
		var sep: float = CRATE_HALF_W + PLAYER_HALF_W
		if absf(nx - crate_x) < sep:
			if px >= crate_x:
				nx = crate_x + sep
			else:
				nx = crate_x - sep

	var floor_y := -99.0
	if nx >= -11.4 and nx <= -8.8 and py >= 2.8:
		floor_y = 3.2
	elif nx > -8.8 and nx < -5.4:
		if nx >= -8.35 and nx <= -5.85 and py >= raft_y + 0.02:
			floor_y = raft_y + 0.14
		else:
			floor_y = -2.2
	elif nx >= -5.4 and nx <= 10.6:
		if nx > -2.35 and nx < -1.15 and not crack_plugged:
			floor_y = -99.0
		elif crack_plugged and nx >= -2.35 and nx <= -1.15:
			floor_y = 0.3
		else:
			floor_y = 0.0

	if not crack_plugged and absf(nx - crate_x) < CRATE_HALF_W + 0.15 and py >= 0.95:
		floor_y = 1.24

	px = nx
	if ny <= floor_y and pvy <= 0.0 and floor_y > -50.0:
		if not on_ground and pvy < -4.0:
			player_node.trigger_land_squash()
			_spawn_dust()
		py = floor_y
		pvy = 0.0
		on_ground = true
		if absf(floor_y - (raft_y + 0.14)) < 0.01:
			py += raft_dy
	else:
		py = ny
		on_ground = false

	if py < -6.5:
		fallen_dead = true
		player_node.trigger_surprised()
		_show_status("Fell into space! Press R to retry.", 99.0)


func _update_seesaw(dt: float) -> void:
	_step_seesaw_player(dt, true)
	seesaw_crate_mesh.position.x = seesaw_crate_x

	var left_t := 4.0 * (-seesaw_crate_x)
	var right_t := 1.0 * maxf(px, 0.0)
	var net := right_t - (left_t + 1.0 * maxf(-px, 0.0))

	lbl_balance.text = "Left: 4 × %.1fm = %.1f   |   Right: 1 × %.1fm = %.1f" % [
		-seesaw_crate_x, left_t, maxf(px, 0.0), right_t
	]

	if not tipping_lost:
		if net <= 0.35:
			var norm := clampf(-net / 8.0, 0.0, 1.0)
			target_world_angle = deg_to_rad(6.5 * norm)
		else:
			tipping_lost = true
			target_world_angle = deg_to_rad(-30.0)
			player_node.trigger_surprised()
			_show_status("Right side tipped! Move crate left >= 3.0m. [R]", 99.0)

	world_angle = lerpf(world_angle, target_world_angle, 1.0 - exp(-5.0 * dt))

	if not tipping_lost and not fallen_dead and absf(px - SEESAW_DOOR_X) < 0.85 and absf(py) < 1.0:
		_enter_stage(Stage.TORTOISE)


func _update_tortoise(dt: float) -> void:
	_step_seesaw_player(dt, false)

	if px > 0.4 and not tipping_lost:
		tortoise_started = true
	if tortoise_started and not tipping_lost:
		tortoise_x = maxf(tortoise_x - 1.42 * dt, -5.8)
		tortoise_anim_t += dt * 5.0
		if is_instance_valid(tortoise_sprite):
			tortoise_sprite.frame = 0 if int(tortoise_anim_t) % 2 == 0 else 1
	if is_instance_valid(tortoise_sprite):
		tortoise_sprite.position.x = tortoise_x

	var left_t := 4.0 * (-tortoise_x)
	var right_t := 1.0 * maxf(px, 0.0)
	var net := right_t - (left_t + 1.0 * maxf(-px, 0.0))

	lbl_balance.text = "Tortoise: 4 × %.1fm = %.1f   |   You: 1 × %.1fm = %.1f" % [
		-tortoise_x, left_t, maxf(px, 0.0), right_t
	]

	if not tipping_lost:
		if net <= 0.4:
			var norm := clampf(-net / 6.0, 0.0, 1.0)
			target_world_angle = deg_to_rad(6.2 * norm)
		else:
			tipping_lost = true
			target_world_angle = deg_to_rad(-32.0)
			player_node.trigger_surprised()
			_show_status("You rushed and tipped the world! Walk slowly. [R]", 99.0)

	world_angle = lerpf(world_angle, target_world_angle, 1.0 - exp(-5.2 * dt))

	if not tipping_lost and not fallen_dead and absf(px - SEESAW_DOOR_X) < 0.85 and absf(py) < 1.0:
		_enter_stage(Stage.VICTORY)


func _step_seesaw_player(dt: float, has_crate: bool) -> void:
	if fallen_dead:
		pvy -= GRAVITY * dt
		px += pvx * dt
		py += pvy * dt
		return

	var mv := _get_move_x()
	var holding_action: bool = Input.is_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var sep: float = CRATE_HALF_W + PLAYER_HALF_W

	if has_crate and not tipping_lost and on_ground and py < 0.4 and holding_action and absf(px - seesaw_crate_x) <= sep + 0.35:
		if not grabbing_crate:
			grabbing_crate = true
			grab_side = 1.0 if px >= seesaw_crate_x else -1.0
	else:
		grabbing_crate = false

	var spd: float = 3.6 if grabbing_crate else WALK_SPEED
	pvx = mv * spd - (sin(world_angle) * 12.0 if tipping_lost else 0.0)

	coyote_t = 0.11 if on_ground else maxf(coyote_t - dt, 0.0)
	jump_buf = maxf(jump_buf - dt, 0.0)
	if jump_buf > 0.0 and coyote_t > 0.0 and not tipping_lost and not grabbing_crate:
		pvy = JUMP_VEL
		on_ground = false
		coyote_t = 0.0
		jump_buf = 0.0
		player_node.trigger_jump_stretch()
		_spawn_dust()

	pvy -= GRAVITY * dt
	var nx := px + pvx * dt
	var ny := py + pvy * dt

	if grabbing_crate:
		seesaw_crate_x = clampf(nx - grab_side * sep, SEESAW_MIN_X + 0.8, -0.8)
		nx = seesaw_crate_x + grab_side * sep
	elif has_crate and not tipping_lost and py < 1.1:
		if absf(nx - seesaw_crate_x) < sep:
			if px >= seesaw_crate_x:
				seesaw_crate_x = clampf(nx - sep, SEESAW_MIN_X + 0.8, -0.8)
				nx = seesaw_crate_x + sep
			else:
				seesaw_crate_x = clampf(nx + sep, SEESAW_MIN_X + 0.8, -0.8)
				nx = seesaw_crate_x - sep

	var on_slab := nx >= SEESAW_MIN_X and nx <= SEESAW_MAX_X and not tipping_lost
	var floor_y := 0.0 if on_slab else -99.0
	if has_crate and absf(nx - seesaw_crate_x) < CRATE_HALF_W + 0.15 and py >= 0.95 and not tipping_lost:
		floor_y = 1.24

	px = nx
	if ny <= floor_y and pvy <= 0.0 and floor_y > -50.0:
		if not on_ground and pvy < -4.0:
			player_node.trigger_land_squash()
			_spawn_dust()
		py = floor_y
		pvy = 0.0
		on_ground = true
	else:
		py = ny
		on_ground = false

	if py < -6.5:
		fallen_dead = true
		if not tipping_lost:
			player_node.trigger_surprised()
			_show_status("Fell off the flat earth! Press R to retry.", 99.0)


func _update_context_prompt() -> void:
	if fallen_dead or tipping_lost or stage == Stage.VICTORY:
		lbl_context.text = ""
		return
	if stage == Stage.POUR:
		if not gong_struck and absf(px - (-4.2)) < 1.8 and absf(py) < 1.3:
			lbl_context.text = "[E / Click] Strike Gong"
		elif not gate_open and px > -8.6 and px < -5.5 and py < 0.0:
			lbl_context.text = "[E / Click] Shoot Gate"
		else:
			lbl_context.text = ""
	elif stage == Stage.SEESAW:
		if grabbing_crate:
			lbl_context.text = "Grabbing Box"
		elif absf(px - seesaw_crate_x) <= CRATE_HALF_W + PLAYER_HALF_W + 0.35 and py < 0.4:
			lbl_context.text = "Push / Hold [E] Grab"
		else:
			lbl_context.text = ""
	else:
		lbl_context.text = ""
