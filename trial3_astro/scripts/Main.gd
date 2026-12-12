class_name PendulumSubPuzzle
extends Node3D

signal stage_completed(stage_idx: int)
signal puzzle_completed
signal puzzle_failed(reason: String)
signal puzzle_closed
signal caption_emitted(text: String)

@export var standalone_hud := true
@export var manage_camera := true
@export var mirrored_controls := true
@export var puzzle_active := true
@export var hud_layer := 10
@export var use_main_game_audio := true

enum Stage { POUR, SEESAW, TORTOISE, VICTORY }

const WALK_SPEED := 7.0
const JUMP_VEL := 9.2
const GRAVITY := 22.0
const SLAB_DEPTH := 4.4
const PLAYER_HALF_W := 0.36
const CRATE_HALF_W := 0.62

var tex_crate: Texture2D
var tex_gong: Texture2D
var tex_door: Texture2D
var tex_tortoise: Texture2D
var tex_stone: Texture2D
var tex_grass: Texture2D
var tex_dirt: Texture2D
var tex_plank: Texture2D
var tex_water: Texture2D
var tex_stone_tile: Texture2D

var cam: Camera3D
var world_base: Node3D
var world_pivot: Node3D
var stage_root: Node3D
var player_node: LivelyBot
var hud_canvas: CanvasLayer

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
var cam_wide := false
var cam_look := Vector3.ZERO


func _resolve_tex(file_name: String) -> Texture2D:
	var script_obj: Script = get_script() as Script
	if script_obj != null and not script_obj.resource_path.is_empty():
		var rel_path := script_obj.resource_path.get_base_dir().path_join("../assets/sprites/" + file_name).simplify_path()
		if ResourceLoader.exists(rel_path):
			return load(rel_path) as Texture2D
	return load("res://assets/sprites/" + file_name) as Texture2D


func _host_audio(cue: String) -> void:
	if not use_main_game_audio:
		return
	var audio_mgr := get_node_or_null("/root/AudioManager")
	var story_audio := get_node_or_null("/root/StoryAudio")
	match cue:
		"task_open":
			if story_audio != null and story_audio.has_method("on_task_open"):
				story_audio.call("on_task_open")
		"task_close":
			if story_audio != null and story_audio.has_method("on_task_close"):
				story_audio.call("on_task_close")
		"gong":
			if story_audio != null and story_audio.has_method("on_miniature_tilt"):
				story_audio.call("on_miniature_tilt")
			elif audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "story", "clang")
		"plug":
			if audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "ui", "interact")
		"gate":
			if audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "world", "door_open")
		"fail":
			if story_audio != null and story_audio.has_method("on_task_fail"):
				story_audio.call("on_task_fail")
		"success":
			if story_audio != null and story_audio.has_method("on_task_success"):
				story_audio.call("on_task_success")


func open_puzzle(mirrored: bool = mirrored_controls) -> void:
	mirrored_controls = mirrored
	puzzle_active = true
	visible = true
	if hud_canvas != null:
		hud_canvas.visible = standalone_hud
	if cam != null:
		cam.current = manage_camera
	_host_audio("task_open")
	if not lbl_title.text.is_empty():
		caption_emitted.emit(lbl_title.text + " — " + lbl_hint.text)


func close_puzzle() -> void:
	puzzle_active = false
	_host_audio("task_close")
	puzzle_closed.emit()


func set_puzzle_active(active: bool) -> void:
	puzzle_active = active
	if hud_canvas != null:
		hud_canvas.visible = standalone_hud and active


func set_mirrored(mirrored: bool) -> void:
	mirrored_controls = mirrored
	var tag := "Mirrored" if mirrored_controls else "Normal"
	if stage == Stage.POUR:
		lbl_hint.text = "Move: A/D (%s)  •  Jump: Space  •  Action: E/Click  •  Cam: C  •  Reset: R" % tag
	elif stage == Stage.SEESAW:
		lbl_hint.text = "Move: A/D (%s)  •  Jump: Space  •  Grab Box: E/Click  •  Cam: C  •  Reset: R" % tag
	elif stage == Stage.TORTOISE:
		lbl_hint.text = "Move: A/D (%s)  •  Jump: Space  •  Pace w/ tortoise!  •  Cam: C  •  Reset: R" % tag


func is_solved() -> bool:
	return stage == Stage.VICTORY


func get_state() -> Dictionary:
	return {
		"stage": stage,
		"mirrored_controls": mirrored_controls,
	}


func apply_state(data: Dictionary) -> void:
	if data.is_empty():
		return
	mirrored_controls = bool(data.get("mirrored_controls", mirrored_controls))
	var st := int(data.get("stage", stage))
	if st != stage:
		_enter_stage(st)
	set_mirrored(mirrored_controls)


func _ready() -> void:
	tex_crate = _resolve_tex("crate.png")
	tex_gong = _resolve_tex("gong.png")
	tex_door = _resolve_tex("exit_door.png")
	tex_tortoise = _resolve_tex("tortoise.png")
	tex_stone = _resolve_tex("stone.png")
	tex_grass = _resolve_tex("grass_top.png")
	tex_dirt = _resolve_tex("dirt_side.png")
	tex_plank = _resolve_tex("plank.png")
	tex_water = _resolve_tex("water_tile.png")
	tex_stone_tile = _resolve_tex("stone_tile.png")

	_setup_env_and_lights()
	_build_cosmos_and_base()
	_build_player()
	_build_camera()
	_build_hud()
	if cam != null:
		cam.current = manage_camera
	_enter_stage(Stage.POUR)

	if "--test-stages" in OS.get_cmdline_user_args():
		for st: int in [Stage.POUR, Stage.SEESAW, Stage.TORTOISE, Stage.VICTORY]:
			_enter_stage(st)
			_process(0.016)
		print("TRIAL3_ALL_STAGES_OK")
		get_tree().quit()


func _pixel_mat(tex: Texture2D, uv_scale: Vector3 = Vector3.ONE, albedo: Color = Color.WHITE, transparent: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = albedo
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_scale = uv_scale
	m.roughness = 0.92
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _setup_env_and_lights() -> void:
	# Trial2 deep cosmic night-blue sky & warm sunlight
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0d1324")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9cb6d4")
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color("#0d1324")
	env.fog_density = 0.01

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3(8, 16, 12), Vector3.ZERO, Vector3.UP)
	sun.light_color = Color("#fff2dc")
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)


func _build_cosmos_and_base() -> void:
	# Starfield around the flat-earth slabs (same look as trial2)
	var star_mesh := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 160
	var box := BoxMesh.new()
	box.size = Vector3(0.14, 0.14, 0.14)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color("#dceaff")
	box.material = smat
	mm.mesh = box
	for i in range(160):
		var x: float = fmod(i * 7.31, 44.0) - 22.0
		var y: float = fmod(i * 4.17, 22.0) - 9.0
		var z: float = -8.0 - float(i % 10)
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y, z)))
	star_mesh.multimesh = mm
	add_child(star_mesh)

	world_base = Node3D.new()
	add_child(world_base)

	# Stationary Stone Fulcrum (▲) at x = 0
	fulcrum_node = Node3D.new()
	var fmesh := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(2.0, 1.8, 2.2)
	fmesh.mesh = prism
	fmesh.material_override = _pixel_mat(tex_stone_tile, Vector3(2, 2, 1))
	fmesh.position = Vector3(0.0, -1.65, 0.0)
	fulcrum_node.add_child(fmesh)
	world_base.add_child(fulcrum_node)

	# Stationary Resting Rock Stop under left side for Stages 2 & 3
	rock_stop_node = Node3D.new()
	var rmesh := MeshInstance3D.new()
	var rbox := BoxMesh.new()
	rbox.size = Vector3(2.4, 1.4, 2.2)
	rmesh.mesh = rbox
	rmesh.material_override = _pixel_mat(tex_stone_tile, Vector3(2, 1, 1))
	rmesh.position = Vector3(-5.2, -2.15, 0.0)
	rock_stop_node.add_child(rmesh)
	world_base.add_child(rock_stop_node)

	world_pivot = Node3D.new()
	add_child(world_pivot)

	stage_root = Node3D.new()
	world_pivot.add_child(stage_root)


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
	cam.fov = 54.0
	add_child(cam)


func _build_hud() -> void:
	hud_canvas = CanvasLayer.new()
	hud_canvas.layer = hud_layer
	hud_canvas.visible = standalone_hud
	add_child(hud_canvas)

	lbl_title = _make_label(Vector2(20, 14), Vector2(420, 32), 20, Color("#fbf3e4"), hud_canvas)
	lbl_stages = _make_label(Vector2(740, 14), Vector2(520, 26), 14, Color("#b8cbe6"), hud_canvas)
	lbl_stages.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_stages.text = "[1] Pour the World   [2] Seesaw   [3] Tortoise   [R] Reset"

	lbl_balance = _make_label(Vector2(240, 48), Vector2(800, 28), 16, Color("#ffe196"), hud_canvas)
	lbl_balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_status = _make_label(Vector2(240, 96), Vector2(800, 64), 22, Color.WHITE, hud_canvas)
	lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_hint = _make_label(Vector2(140, 676), Vector2(1000, 28), 15, Color("#e8effa"), hud_canvas)
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _make_label(pos: Vector2, sz: Vector2, fsize: int, col: Color, parent: Node) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0.04, 0.05, 0.09, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(l)
	return l


func _grass_sway_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float h = clamp(VERTEX.y + 0.12, 0.0, 0.35);
	float wpos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).x + (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).z;
	VERTEX.x += sin(TIME * 2.8 + wpos * 1.6) * 0.09 * (h / 0.28);
	VERTEX.z += cos(TIME * 2.1 + wpos * 1.3) * 0.05 * (h / 0.28);
}
void fragment() {
	ALBEDO = vec3(0.32, 0.78, 0.34);
	ROUGHNESS = 0.82;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	return sm


func _add_slab_block(x0: float, x1: float, y_top: float, height: float) -> void:
	var w: float = x1 - x0
	var cx: float = (x0 + x1) * 0.5

	# Soil body (trial2 look)
	var soil := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(w, height, SLAB_DEPTH)
	soil.mesh = sbox
	soil.material_override = _pixel_mat(tex_dirt, Vector3(maxf(w * 0.6, 1.0), maxf(height * 0.8, 1.0), 1.0))
	soil.position = Vector3(cx, y_top - height * 0.5, 0.0)
	stage_root.add_child(soil)

	# Grass top cap (trial2 look)
	var grass := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(w + 0.04, 0.16, SLAB_DEPTH + 0.04)
	grass.mesh = gbox
	grass.material_override = _pixel_mat(tex_grass, Vector3(maxf(w * 0.7, 1.0), 1.5, 1.0))
	grass.position = Vector3(cx, y_top - 0.06, 0.0)
	stage_root.add_child(grass)

	# Lively wind-swaying 3D grass blades & tiny flowers on top
	if w >= 2.2 and y_top >= -0.5:
		var blade_count: int = int(w * 10)
		var gmm := MultiMesh.new()
		gmm.transform_format = MultiMesh.TRANSFORM_3D
		gmm.instance_count = blade_count
		var blade := PrismMesh.new()
		blade.size = Vector3(0.07, 0.26, 0.03)
		blade.material = _grass_sway_mat()
		gmm.mesh = blade
		var rng := RandomNumberGenerator.new()
		rng.seed = int(absf(cx) * 97.0) + 13
		for i in range(blade_count):
			var bx: float = rng.randf_range(x0 + 0.2, x1 - 0.2)
			var bz: float = rng.randf_range(-SLAB_DEPTH * 0.45, -SLAB_DEPTH * 0.1)
			var b := Basis().rotated(Vector3.UP, rng.randf_range(0.0, TAU))
			b = b.scaled(Vector3(1.0, rng.randf_range(0.75, 1.38), 1.0))
			gmm.set_instance_transform(i, Transform3D(b, Vector3(bx, y_top + 0.12, bz)))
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

	# Elevated Astro-style drone camera
	cam.position = Vector3(px * 0.72, 3.8, 7.6)
	cam_look = Vector3(px * 0.72, 0.7, -0.6)
	cam.look_at(cam_look, Vector3.UP)
	lbl_title.text = "1. Pour the World"
	lbl_hint.text = "Move: A/D (Mirrored)  •  Jump: Space  •  Action: E/Click  •  Cam: C  •  Reset: R"

	_add_slab_block(-11.4, -8.8, 3.2, 4.3)
	_add_slab_block(-8.8, -5.4, -2.2, 0.9)
	_add_slab_block(-5.4, -2.4, 0.0, 1.1)
	_add_slab_block(-1.1, 10.6, 0.0, 1.1)

	var bwall := MeshInstance3D.new()
	var bwbox := BoxMesh.new()
	bwbox.size = Vector3(0.5, 1.9, SLAB_DEPTH)
	bwall.mesh = bwbox
	bwall.material_override = _pixel_mat(tex_stone_tile, Vector3(1, 2, 1))
	bwall.position = Vector3(10.35, 0.95, 0.0)
	stage_root.add_child(bwall)

	basin_water_mesh = MeshInstance3D.new()
	var bwm := BoxMesh.new()
	bwm.size = Vector3(4.3, 1.6, SLAB_DEPTH - 0.3)
	basin_water_mesh.mesh = bwm
	basin_water_mesh.material_override = _pixel_mat(tex_water, Vector3(3, 1.5, 1), Color.WHITE, true)
	basin_water_mesh.position = Vector3(7.95, 0.8, 0.0)
	stage_root.add_child(basin_water_mesh)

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
	rm.size = Vector3(2.5, 0.28, 2.0)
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
	gong_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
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
	door_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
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

	cam.position = Vector3(px * 0.72, 3.8, 7.6)
	cam_look = Vector3(px * 0.72, 0.7, -0.6)
	cam.look_at(cam_look, Vector3.UP)
	lbl_title.text = "2. Weight × Distance"
	lbl_hint.text = "Move: A/D (Mirrored)  •  Jump: Space  •  Grab Box: E/Click  •  Cam: C  •  Reset: R"

	_add_slab_block(SEESAW_MIN_X, SEESAW_MAX_X, 0.0, 0.85)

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
	door_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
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

	cam.position = Vector3(px * 0.72, 3.8, 7.6)
	cam_look = Vector3(px * 0.72, 0.7, -0.6)
	cam.look_at(cam_look, Vector3.UP)
	lbl_title.text = "3. Walking Counterweight"
	lbl_hint.text = "Move: A/D (Mirrored)  •  Jump: Space  •  Pace w/ tortoise!  •  Cam: C  •  Reset: R"

	_add_slab_block(SEESAW_MIN_X, SEESAW_MAX_X, 0.0, 0.85)

	tortoise_sprite = Sprite3D.new()
	tortoise_sprite.texture = tex_tortoise
	tortoise_sprite.hframes = 2
	tortoise_sprite.pixel_size = 0.075
	tortoise_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	tortoise_sprite.shaded = true
	tortoise_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	tortoise_sprite.position = Vector3(tortoise_x, 8.0 * tortoise_sprite.pixel_size, 0.2)
	stage_root.add_child(tortoise_sprite)

	var door_sp := Sprite3D.new()
	door_sp.texture = tex_door
	door_sp.pixel_size = 0.065
	door_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	door_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	door_sp.position = Vector3(SEESAW_DOOR_X, 18.0 * door_sp.pixel_size, -0.35)
	stage_root.add_child(door_sp)


func _setup_stage_victory() -> void:
	fulcrum_node.visible = true
	rock_stop_node.visible = false
	cam.position = Vector3(0.0, 5.2, 12.0)
	cam.look_at(Vector3(0.0, 0.5, 0.0), Vector3.UP)
	lbl_title.text = "Pendulum Mastered!"
	lbl_status.text = "You balanced the flat earth!\nPress [1], [2], or [3] to replay."
	lbl_hint.text = "1: Pour the World   •   2: Weight × Distance   •   3: Walking Tortoise"

	_add_slab_block(-7.0, 7.0, 0.0, 0.9)
	var door_sp := Sprite3D.new()
	door_sp.texture = tex_door
	door_sp.pixel_size = 0.065
	door_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	door_sp.position = Vector3(0.0, 18.0 * door_sp.pixel_size, -0.25)
	stage_root.add_child(door_sp)


func _unhandled_input(event: InputEvent) -> void:
	if not puzzle_active:
		return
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
			KEY_C:
				cam_wide = not cam_wide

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
			_host_audio("gong")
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
	if not msg.is_empty():
		caption_emitted.emit(msg)


func _spawn_dust() -> void:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.1
	sm.height = 0.2
	m.mesh = sm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color("#cbd4e0")
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = dmat
	m.position = Vector3(px, py + 0.1, 0.35)
	world_pivot.add_child(m)
	dust_puffs.append({"node": m, "mat": dmat, "life": 0.32})


func _process(delta: float) -> void:
	if not puzzle_active:
		return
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

	if stage == Stage.POUR:
		_update_pour(dt)
	elif stage == Stage.SEESAW:
		_update_seesaw(dt)
	elif stage == Stage.TORTOISE:
		_update_tortoise(dt)

	_update_context_prompt()
	_update_dust(dt)

	world_pivot.rotation.z = world_angle
	player_node.position = Vector3(px, py, 0.4)

	var spd_ratio := clampf(absf(pvx) / WALK_SPEED, 0.0, 1.0)
	player_node.update_life(dt, pvx, spd_ratio, on_ground)
	if on_ground and spd_ratio > 0.3 and randf() < 0.14:
		_spawn_dust()

	if manage_camera and cam != null:
		_update_drone_camera(dt)


func _update_drone_camera(dt: float) -> void:
	var target_pos: Vector3
	var target_look: Vector3
	if cam_wide or stage == Stage.VICTORY:
		var cx := 0.0 if (stage == Stage.POUR or stage == Stage.VICTORY) else 3.2
		target_pos = Vector3(cx, 6.4, 15.8)
		target_look = Vector3(cx, 0.2, -0.3)
	else:
		# Astro-style elevated drone follow camera: keeps character crisp & close!
		target_pos = Vector3(px * 0.85, maxf(py * 0.45, -0.4) + 3.8, 7.6)
		target_look = Vector3(px * 0.85, maxf(py * 0.45, -0.4) + 0.75, -0.6)
	cam.position = cam.position.lerp(target_pos, 1.0 - exp(-6.0 * dt))
	cam_look = cam_look.lerp(target_look, 1.0 - exp(-7.0 * dt))
	cam.look_at(cam_look, Vector3.UP)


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
	# Mirrored left-right controls by default (D/Right -> left -1.0, A/Left -> right +1.0)
	var r := 1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0
	var l := 1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0
	return (r - l) * (-1.0 if mirrored_controls else 1.0)


func _update_pour(dt: float) -> void:
	if gong_ring_t > 0.0:
		gong_ring_t = maxf(gong_ring_t - dt * 1.4, 0.0)
		gong_ring_mesh.visible = gong_ring_t > 0.0
		var sc: float = 0.5 + (1.0 - gong_ring_t) * 2.4
		gong_ring_mesh.scale = Vector3(sc, 1.0, sc)

	world_angle = lerpf(world_angle, target_world_angle, 1.0 - exp(-5.0 * dt))

	if gong_struck and not crack_plugged:
		crate_vx -= sin(world_angle) * 44.0 * dt
		crate_vx *= exp(-1.1 * dt)
		crate_x += crate_vx * dt
		if crate_x <= -1.75:
			crate_x = -1.75
			crate_y = -0.32
			crate_vx = 0.0
			crack_plugged = true
			target_world_angle = deg_to_rad(3.2)
			shake_t = 0.16
			player_node.trigger_happy()
			_host_audio("plug")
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
			_host_audio("gate")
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
					_host_audio("fail")
					puzzle_failed.emit("water_drained")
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
		_host_audio("success")
		stage_completed.emit(Stage.POUR)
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
			_host_audio("fail")
			puzzle_failed.emit("seesaw_tipped")
			_show_status("Right side tipped! Move crate left >= 3.0m. [R]", 99.0)

	world_angle = lerpf(world_angle, target_world_angle, 1.0 - exp(-5.0 * dt))

	if not tipping_lost and not fallen_dead and absf(px - SEESAW_DOOR_X) < 0.85 and absf(py) < 1.0:
		_host_audio("success")
		stage_completed.emit(Stage.SEESAW)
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
			_host_audio("fail")
			puzzle_failed.emit("tortoise_tipped")
			_show_status("You rushed and tipped the world! Walk slowly. [R]", 99.0)

	world_angle = lerpf(world_angle, target_world_angle, 1.0 - exp(-5.2 * dt))

	if not tipping_lost and not fallen_dead and absf(px - SEESAW_DOOR_X) < 0.85 and absf(py) < 1.0:
		_host_audio("success")
		stage_completed.emit(Stage.TORTOISE)
		_enter_stage(Stage.VICTORY)
		puzzle_completed.emit()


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
			_host_audio("fail")
			puzzle_failed.emit("abyss_fall")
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
