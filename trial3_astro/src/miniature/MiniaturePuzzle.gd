class_name MiniaturePuzzle
extends Node3D

signal stage_completed(stage_idx: int)
signal puzzle_completed
signal puzzle_failed(reason: String)
signal puzzle_closed
signal caption_emitted(text: String)

enum Stage { INTRO, POUR, SEESAW, TORTOISE, RELAY, VICTORY }
enum IntroPhase { FIND_CHIT, CHIT_RIPPLE, GO_TO_TREE, STEP_TOP, DONE_WAIT }

@export var standalone_hud := true
@export var manage_camera := true
@export var mirrored_controls := true
@export var puzzle_active := true
@export var hud_layer := 10
@export var use_main_game_audio := true
@export var initial_stage: Stage = Stage.INTRO
@export var single_level_mode := false

const WALK_SPEED := 7.0
const JUMP_VEL := 9.4
const GRAVITY := 22.0
const SLAB_DEPTH := 4.4
const PLAYER_HALF_W := 0.36
const CRATE_HALF_W := 0.62

# Stage 1 (Intro) constants
const INTRO_DISC_RADIUS := 13.5
const INTRO_TREE_X := 1.8
const INTRO_TREE_Z := -4.2
const INTRO_TREE_HALF_W := 1.1
const INTRO_TREE_HALF_D := 1.0
const INTRO_TREE_TOP_Y := 3.0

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
var tex_tree: Texture2D
var tex_bark: Texture2D

var sfx: MiniatureSfxSynth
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

var stage: int = Stage.INTRO
var world_angle := 0.0
var target_world_angle := 0.0
var elapsed := 0.0
var shake_t := 0.0
var status_t := 0.0
var footstep_cd := 0.0

# Player slab-local physics
var px := 0.0
var py := 0.0
var pz := 0.4
var pvx := 0.0
var pvy := 0.0
var on_ground := true
var coyote_t := 0.0
var jump_buf := 0.0
var fallen_dead := false

# Stage 1: Intro (both axes inverted miniature clearing)
var intro_phase: int = IntroPhase.FIND_CHIT
var intro_ripple_t := 0.0
var intro_step_t := 0.0
var intro_step_start_z := 0.0
var intro_climbing := false
var intro_done_t := 0.0
var intro_chit_node: Node3D
var intro_chit_light: OmniLight3D
var intro_bark_mat: StandardMaterial3D
var intro_rung_mat: StandardMaterial3D
var intro_tree_colliders: Array[Vector3] = []

# Stage 2: Pour the World (2 cracks + 2 crates + bi-directional gong + 60s countdown)
var gong_dir := 0
var gong_ring_t := 0.0
var gong_ring_mesh: MeshInstance3D
var pour_crate1_mesh: MeshInstance3D
var pour_crate1_x := 0.3
var pour_crate1_y := 0.62
var pour_crate1_vx := 0.0
var crack1_plugged := false

var pour_crate2_mesh: MeshInstance3D
var pour_crate2_x := 4.4
var pour_crate2_y := 0.62
var pour_crate2_vx := 0.0
var crack2_plugged := false
var grabbing_pour_c2 := false

var gate_open := false
var gate_mesh: MeshInstance3D
var basin_water_mesh: MeshInstance3D
var basin_water_level := 1.0
var stream_mesh: MeshInstance3D
var drain_mesh: MeshInstance3D
var water_flow_x := 6.2
var pit_water_mesh: MeshInstance3D
var pit_water_h := 0.0
var water_drained := false
var raft_mesh: MeshInstance3D
var raft_y := -2.05
var pour_time_left := 60.0
var pour_last_tick_sec := 11
var pour_timed_out := false
var stones: Array[Dictionary] = []
var dust_puffs: Array[Dictionary] = []

# Stage 3, 4, 5: Seesaw, Tortoise & Relay
const SEESAW_MIN_X := -7.5
const SEESAW_MAX_X := 14.5
const SEESAW_DOOR_X := 13.0
const RELAY_MAX_X := 16.8
const RELAY_DOOR_X := 15.6

var crate_a_mesh: MeshInstance3D
var crate_a_x := -1.2
var crate_a_vx := 0.0
var crate_b_mesh: MeshInstance3D
var crate_b_x := 2.4
var crate_b_vx := 0.0
var grabbing_idx := -1
var grab_side := 1.0

var tortoise_sprite: Sprite3D
var tortoise_x := -0.7
var tortoise_anim_t := 0.0
var tortoise_started := false
var tipping_lost := false
var rock_stop_node: Node3D
var fulcrum_node: Node3D
var cam_wide := false
var cam_look := Vector3.ZERO
var hurdles: Array[Vector3] = [] # (x, half_w, height)


func _resolve_tex(file_name: String) -> Texture2D:
	var script_obj: Script = get_script() as Script
	if script_obj != null and not script_obj.resource_path.is_empty():
		var rel_path := script_obj.resource_path.get_base_dir().path_join("../../assets/sprites/miniature/" + file_name).simplify_path()
		if ResourceLoader.exists(rel_path):
			return load(rel_path) as Texture2D
	return load("res://assets/sprites/miniature/" + file_name) as Texture2D


func _host_audio(cue: String) -> void:
	var audio_mgr := get_node_or_null("/root/AudioManager") if use_main_game_audio else null
	var story_audio := get_node_or_null("/root/StoryAudio") if use_main_game_audio else null
	var has_host := audio_mgr != null

	match cue:
		"task_open":
			if story_audio != null and story_audio.has_method("on_task_open"):
				story_audio.call("on_task_open")
		"task_close":
			if story_audio != null and story_audio.has_method("on_task_close"):
				story_audio.call("on_task_close")
		"chit":
			if audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "story", "chit_shimmer")
			if not has_host and sfx != null:
				sfx.play_chit()
		"gong":
			if story_audio != null and story_audio.has_method("on_miniature_tilt"):
				story_audio.call("on_miniature_tilt")
			elif audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "story", "clang")
			if not has_host and sfx != null:
				sfx.play_gong()
		"plug", "pickup":
			if audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "ui", "interact")
			if not has_host and sfx != null:
				sfx.play_plug()
		"gate":
			if audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "world", "door_open")
			if not has_host and sfx != null:
				sfx.play_gate()
		"tick":
			if audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "ui", "tick")
			if not has_host and sfx != null:
				sfx.play_tick()
		"step":
			if audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "footsteps", "player_run")
			elif not has_host and sfx != null:
				sfx.play_step()
		"jump":
			if audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "footsteps", "player_run")
			elif not has_host and sfx != null:
				sfx.play_jump()
		"fail":
			if story_audio != null and story_audio.has_method("on_task_fail"):
				story_audio.call("on_task_fail")
			if not has_host and sfx != null:
				sfx.play_fail()
		"rumble":
			if audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "story", "rumble")
		"success":
			if story_audio != null and story_audio.has_method("on_task_success"):
				story_audio.call("on_task_success")
			if not has_host and sfx != null:
				sfx.play_success()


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
	_refresh_stage_hint()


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


func get_stage_title(st: int) -> String:
	match st:
		Stage.INTRO:
			return "1. First Ripple — Inverted World"
		Stage.POUR:
			return "2. Floodgate Chain (60s)"
		Stage.SEESAW:
			return "3. Counterbalance — Weight × Distance"
		Stage.TORTOISE:
			return "4. Walking Counterweight — Patience"
		Stage.RELAY:
			return "5. Far Threshold — Relay Bridge"
		_:
			return "Miniature World Balanced!"


func configure_single_level(target_stage: Stage, mirrored: bool = mirrored_controls) -> void:
	initial_stage = target_stage
	single_level_mode = true
	mirrored_controls = mirrored
	if is_inside_tree():
		_enter_stage(initial_stage)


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
	tex_tree = _resolve_tex("tree.png")
	tex_bark = _resolve_tex("bark.png")

	sfx = MiniatureSfxSynth.new()
	add_child(sfx)

	_setup_env_and_lights()
	_build_cosmos_and_base()
	_build_player()
	_build_camera()
	_build_hud()
	if cam != null:
		cam.current = manage_camera
	_enter_stage(initial_stage)

	if "--test-stages" in OS.get_cmdline_user_args():
		single_level_mode = false
		for st: int in [Stage.INTRO, Stage.VICTORY]:
			_enter_stage(st)
			for i in range(12):
				_process(0.016)
		_enter_stage(Stage.POUR)
		px = -4.2; py = 0.0
		_trigger_action()
		for i in range(95):
			_process(0.016)
		assert(crack1_plugged, "Stage 2: Crate 1 did not plug Crack 1")
		pour_crate2_x = 2.6
		_process(0.016)
		assert(crack2_plugged, "Stage 2: Crate 2 did not plug Crack 2")
		px = -7.7; py = -1.9
		_trigger_action()
		for i in range(140):
			_process(0.016)
		assert(gate_open and pit_water_h > 0.5 and pour_time_left < 60.0, "Stage 2 functional check failed")
		_enter_stage(Stage.SEESAW)
		for i in range(45):
			_process(0.016)
		assert(not tipping_lost and not fallen_dead, "Stage 3 tipped at spawn!")
		crate_a_x = -5.5; crate_b_x = -2.5; px = SEESAW_DOOR_X; py = 0.0
		_process(0.016)
		assert(stage == Stage.TORTOISE, "Stage 3 did not advance to Stage 4!")
		assert(not tipping_lost and not fallen_dead and not tortoise_started, "Stage 4 Tortoise glitch at spawn!")
		px = 1.0
		_process(0.016)
		assert(tortoise_started, "Stage 4 Tortoise failed to start after crossing fulcrum!")
		tortoise_x = -3.8
		px = SEESAW_DOOR_X; py = 0.0
		_process(0.016)
		assert(stage == Stage.RELAY, "Stage 4 did not advance to Stage 5!")
		for i in range(30):
			_process(0.016)
		assert(not tipping_lost and not fallen_dead, "Stage 5 Relay tipped at spawn!")
		crate_b_x = -3.0; px = RELAY_DOOR_X; py = 0.0
		_process(0.016)
		assert(stage == Stage.VICTORY, "Stage 5 Relay did not advance to VICTORY!")
		# Verify single_level_mode isolates one stage and completes cleanly on its own
		single_level_mode = true
		initial_stage = Stage.SEESAW
		_enter_stage(Stage.SEESAW)
		crate_a_x = -5.5; crate_b_x = -2.5; px = SEESAW_DOOR_X; py = 0.0
		_process(0.016)
		assert(stage == Stage.VICTORY, "Single-level mode did not finish cleanly!")
		print("TRIAL3_ALL_STAGES_OK")
		get_tree().quit()
	elif "--test-single-scene" in OS.get_cmdline_user_args():
		for i in range(10):
			_process(0.016)
		print("SINGLE_LEVEL_OK stage=%d single=%s" % [stage, str(single_level_mode)])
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


func _setup_env_and_lights() -> void:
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
		var x: float = fmod(i * 7.31, 46.0) - 23.0
		var y: float = fmod(i * 4.17, 22.0) - 9.0
		var z: float = -8.5 - float(i % 10)
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y, z)))
	star_mesh.multimesh = mm
	add_child(star_mesh)

	world_base = Node3D.new()
	add_child(world_base)

	fulcrum_node = Node3D.new()
	var fmesh := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(2.0, 1.8, 2.2)
	fmesh.mesh = prism
	fmesh.material_override = _pixel_mat(tex_stone_tile, Vector3(2, 2, 1))
	fmesh.position = Vector3(0.0, -1.65, 0.0)
	fulcrum_node.add_child(fmesh)
	world_base.add_child(fulcrum_node)

	rock_stop_node = Node3D.new()
	var rmesh := MeshInstance3D.new()
	var rbox := BoxMesh.new()
	rbox.size = Vector3(2.4, 1.4, 2.2)
	rmesh.mesh = rbox
	rmesh.material_override = _pixel_mat(tex_stone_tile, Vector3(2, 1, 1))
	rmesh.position = Vector3(-5.8, -2.15, 0.0)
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

	lbl_title = _make_label(Vector2(20, 14), Vector2(460, 32), 20, Color("#fbf3e4"), hud_canvas)
	lbl_stages = _make_label(Vector2(560, 14), Vector2(700, 26), 14, Color("#b8cbe6"), hud_canvas)
	lbl_stages.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_stages.text = "[R] Reset" if single_level_mode else "[1] Intro  [2] Pour  [3] Seesaw  [4] Tortoise  [5] Relay  [R] Reset"

	lbl_balance = _make_label(Vector2(240, 48), Vector2(800, 28), 16, Color("#ffe196"), hud_canvas)
	lbl_balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_status = _make_label(Vector2(180, 94), Vector2(920, 72), 22, Color.WHITE, hud_canvas)
	lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_hint = _make_label(Vector2(80, 676), Vector2(1120, 28), 15, Color("#e8effa"), hud_canvas)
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


func _add_slab_block(x0: float, x1: float, y_top: float, height: float) -> void:
	var w: float = x1 - x0
	var cx: float = (x0 + x1) * 0.5

	var soil := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(w, height, SLAB_DEPTH)
	soil.mesh = sbox
	soil.material_override = _pixel_mat(tex_dirt, Vector3(maxf(w * 0.6, 1.0), maxf(height * 0.8, 1.0), 1.0))
	soil.position = Vector3(cx, y_top - height * 0.5, 0.0)
	stage_root.add_child(soil)

	var grass := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(w + 0.04, 0.16, SLAB_DEPTH + 0.04)
	grass.mesh = gbox
	grass.material_override = _pixel_mat(tex_grass, Vector3(maxf(w * 0.7, 1.0), 1.5, 1.0))
	grass.position = Vector3(cx, y_top - 0.06, 0.0)
	stage_root.add_child(grass)

	if w >= 2.0 and y_top >= -0.5:
		var blade_count: int = int(w * 9)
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
			var bz: float = rng.randf_range(-SLAB_DEPTH * 0.45, -SLAB_DEPTH * 0.08)
			var b := Basis().rotated(Vector3.UP, rng.randf_range(0.0, TAU))
			b = b.scaled(Vector3(1.0, rng.randf_range(0.75, 1.38), 1.0))
			gmm.set_instance_transform(i, Transform3D(b, Vector3(bx, y_top + 0.12, bz)))
		var grass_mm := MultiMeshInstance3D.new()
		grass_mm.multimesh = gmm
		stage_root.add_child(grass_mm)


func _spawn_disc_grass(radius: float, count: int) -> void:
	var gmm := MultiMesh.new()
	gmm.transform_format = MultiMesh.TRANSFORM_3D
	gmm.instance_count = count
	var blade := PrismMesh.new()
	blade.size = Vector3(0.075, 0.28, 0.03)
	blade.material = _grass_sway_mat()
	gmm.mesh = blade
	var rng := RandomNumberGenerator.new()
	rng.seed = 407
	for i in range(count):
		var a: float = rng.randf_range(0.0, TAU)
		var r: float = sqrt(rng.randf_range(0.05, 0.88)) * radius
		var b := Basis().rotated(Vector3.UP, rng.randf_range(0.0, TAU))
		b = b.scaled(Vector3(1.0, rng.randf_range(0.75, 1.4), 1.0))
		gmm.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * r, 0.12, sin(a) * r)))
	var grass_mm := MultiMeshInstance3D.new()
	grass_mm.multimesh = gmm
	stage_root.add_child(grass_mm)


func _add_hurdle(hx: float, hw: float = 0.55, hh: float = 0.58) -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(hw * 2.0, hh, 2.2)
	m.mesh = box
	m.material_override = _pixel_mat(tex_plank, Vector3(1.5, 1, 1))
	m.position = Vector3(hx, hh * 0.5, 0.0)
	stage_root.add_child(m)
	hurdles.append(Vector3(hx, hw, hh))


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
	hurdles.clear()
	intro_tree_colliders.clear()


func _refresh_stage_hint() -> void:
	var tag := "Mirrored" if mirrored_controls else "Normal"
	match stage:
		Stage.INTRO:
			lbl_hint.text = "Move: WASD / Arrow Keys   •   Touch the glowing relic, then climb the tall tree"
		Stage.POUR:
			lbl_hint.text = "Move: A/D (%s)  •  Jump: Space  •  Gong / Grab Crate / Stone: E or Click  •  Cam: C  •  Reset: R" % tag
		Stage.SEESAW:
			lbl_hint.text = "Move: A/D (%s)  •  Jump: Space  •  Grab Crates: E/Click  •  Balance >= 13.0  •  Cam: C  •  Reset: R" % tag
		Stage.TORTOISE:
			lbl_hint.text = "Move: A/D (%s)  •  Jump: Space  •  Match Tortoise pace & hop hurdles!  •  Cam: C  •  Reset: R" % tag
		Stage.RELAY:
			lbl_hint.text = "Move: A/D (%s)  •  Jump: Space  •  Haul Blue Crate LEFT to counterbalance!  •  Cam: C  •  Reset: R" % tag
		Stage.VICTORY:
			lbl_hint.text = "[R] Replay Puzzle" if single_level_mode else "1: Intro  •  2: Pour  •  3: Seesaw  •  4: Tortoise  •  5: Relay Bridge"
	if lbl_stages != null:
		lbl_stages.text = "[R] Reset" if single_level_mode else "[1] Intro  [2] Pour  [3] Seesaw  [4] Tortoise  [5] Relay  [R] Reset"


func _enter_stage(new_stage: int) -> void:
	_clear_stage_nodes()
	stage = new_stage
	world_angle = 0.0
	target_world_angle = 0.0
	world_pivot.rotation.z = 0.0
	pvx = 0.0
	pvy = 0.0
	pz = 0.4
	on_ground = true
	fallen_dead = false
	tipping_lost = false
	grabbing_idx = -1
	grabbing_pour_c2 = false
	pour_timed_out = false
	lbl_balance.text = ""
	lbl_balance.add_theme_color_override("font_color", Color("#ffe196"))
	lbl_status.text = ""
	status_t = 0.0
	player_node.visible = (stage != Stage.VICTORY)

	match stage:
		Stage.INTRO:
			_setup_stage_intro()
		Stage.POUR:
			_setup_stage_pour()
		Stage.SEESAW:
			_setup_stage_seesaw()
		Stage.TORTOISE:
			_setup_stage_tortoise()
		Stage.RELAY:
			_setup_stage_relay()
		Stage.VICTORY:
			_setup_stage_victory()
	_refresh_stage_hint()


func _setup_stage_intro() -> void:
	fulcrum_node.visible = false
	rock_stop_node.visible = false
	px = 0.0
	py = 0.0
	pz = 2.4
	intro_phase = IntroPhase.FIND_CHIT
	intro_ripple_t = 0.0
	intro_step_t = 0.0
	intro_climbing = false
	intro_done_t = 0.0

	lbl_title.text = "1. First Ripple — Inverted World"
	_show_status("A strange golden spark glows inside the miniature...", 2.6)

	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = INTRO_DISC_RADIUS
	cyl.bottom_radius = INTRO_DISC_RADIUS - 0.25
	cyl.height = 0.55
	cyl.radial_segments = 40
	disc.mesh = cyl
	disc.material_override = _pixel_mat(tex_grass, Vector3(12, 12, 1))
	disc.position.y = -0.275
	stage_root.add_child(disc)

	var soil := MeshInstance3D.new()
	var scyl := CylinderMesh.new()
	scyl.top_radius = INTRO_DISC_RADIUS - 0.12
	scyl.bottom_radius = INTRO_DISC_RADIUS - 0.65
	scyl.height = 0.9
	scyl.radial_segments = 32
	soil.mesh = scyl
	soil.material_override = _pixel_mat(tex_dirt, Vector3(16, 2, 1))
	soil.position.y = -0.98
	stage_root.add_child(soil)

	var under := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = INTRO_DISC_RADIUS - 0.65
	cone.bottom_radius = 1.2
	cone.height = 3.8
	cone.radial_segments = 24
	under.mesh = cone
	var u_mat := StandardMaterial3D.new()
	u_mat.albedo_color = Color("#262226")
	u_mat.roughness = 0.96
	under.material_override = u_mat
	under.position.y = -3.3
	stage_root.add_child(under)

	_spawn_disc_grass(INTRO_DISC_RADIUS - 1.2, 160)

	for t_data in [
		[-6.2, 4.5, 1.0], [-7.8, 0.8, 1.15], [-6.5, -3.6, 1.1],
		[-4.2, -7.2, 1.2], [5.8, -6.4, 1.15], [7.8, -1.8, 1.1],
		[7.2, 3.4, 1.05], [-5.2, 7.6, 1.0], [5.6, 6.6, 0.95],
	]:
		var tx: float = t_data[0]
		var tz: float = t_data[1]
		var ts: float = t_data[2]
		var tsp := Sprite3D.new()
		tsp.texture = tex_tree
		tsp.pixel_size = 0.11 * ts
		tsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		tsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		tsp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		tsp.position = Vector3(tx, 19.0 * tsp.pixel_size, tz)
		stage_root.add_child(tsp)
		intro_tree_colliders.append(Vector3(tx, tz, 0.65 * ts))

	var tree_root := Node3D.new()
	tree_root.position = Vector3(INTRO_TREE_X, 0.0, INTRO_TREE_Z)
	stage_root.add_child(tree_root)

	intro_bark_mat = _pixel_mat(tex_bark, Vector3(2, 3, 1))
	intro_bark_mat.emission_enabled = true
	intro_bark_mat.emission = Color("#ffe38a")
	intro_bark_mat.emission_energy_multiplier = 0.0

	var trunk := MeshInstance3D.new()
	var tbox := BoxMesh.new()
	tbox.size = Vector3(INTRO_TREE_HALF_W * 2.0, INTRO_TREE_TOP_Y, INTRO_TREE_HALF_D * 2.0)
	trunk.mesh = tbox
	trunk.material_override = intro_bark_mat
	trunk.position = Vector3(0.0, INTRO_TREE_TOP_Y * 0.5, 0.0)
	tree_root.add_child(trunk)

	var canopy := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(3.4, 0.28, 3.0)
	canopy.mesh = cbox
	canopy.material_override = _pixel_mat(tex_grass, Vector3(2.5, 2.5, 1))
	canopy.position = Vector3(0.0, INTRO_TREE_TOP_Y - 0.05, 0.0)
	tree_root.add_child(canopy)

	intro_rung_mat = _pixel_mat(tex_plank, Vector3(2, 1, 1))
	intro_rung_mat.emission_enabled = true
	intro_rung_mat.emission = Color("#ffd566")
	intro_rung_mat.emission_energy_multiplier = 0.0
	for i in range(6):
		var rung := MeshInstance3D.new()
		var rbox := BoxMesh.new()
		rbox.size = Vector3(1.1, 0.14, 0.18)
		rung.mesh = rbox
		rung.material_override = intro_rung_mat
		rung.position = Vector3(0.0, 0.42 + i * 0.46, INTRO_TREE_HALF_D + 0.08)
		tree_root.add_child(rung)

	var portal_door := Sprite3D.new()
	portal_door.texture = tex_door
	portal_door.pixel_size = 0.055
	portal_door.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	portal_door.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	portal_door.position = Vector3(0.0, INTRO_TREE_TOP_Y + 18.0 * portal_door.pixel_size, -0.4)
	tree_root.add_child(portal_door)

	# Glowing golden Butterfly Effect relic visibly to the RIGHT of spawn
	intro_chit_node = Node3D.new()
	intro_chit_node.position = Vector3(4.8, 0.42, 1.4)
	stage_root.add_child(intro_chit_node)

	var chit_mesh := MeshInstance3D.new()
	var cbox_rel := BoxMesh.new()
	cbox_rel.size = Vector3(0.42, 0.52, 0.14)
	chit_mesh.mesh = cbox_rel
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color("#ffe57f")
	cmat.emission_enabled = true
	cmat.emission = Color("#ffd54f")
	cmat.emission_energy_multiplier = 1.6
	chit_mesh.material_override = cmat
	intro_chit_node.add_child(chit_mesh)

	intro_chit_light = OmniLight3D.new()
	intro_chit_light.light_color = Color("#ffd970")
	intro_chit_light.light_energy = 1.8
	intro_chit_light.omni_range = 4.6
	intro_chit_node.add_child(intro_chit_light)

	cam.position = Vector3(px, 4.4, pz + 7.4)
	cam_look = Vector3(px + 1.2, 0.9, -1.2)
	cam.look_at(cam_look, Vector3.UP)


func _setup_stage_pour() -> void:
	fulcrum_node.visible = true
	rock_stop_node.visible = false
	px = -4.2
	py = 0.0
	pz = 0.4
	gong_dir = 0
	gong_ring_t = 0.0

	pour_crate1_x = 0.3
	pour_crate1_y = 0.62
	pour_crate1_vx = 0.0
	crack1_plugged = false

	pour_crate2_x = 4.4
	pour_crate2_y = 0.62
	pour_crate2_vx = 0.0
	crack2_plugged = false
	grabbing_pour_c2 = false

	gate_open = false
	basin_water_level = 1.0
	water_flow_x = 6.2
	pit_water_h = 0.0
	water_drained = false
	raft_y = -2.05
	pour_time_left = 60.0
	pour_last_tick_sec = 11
	pour_timed_out = false

	cam.position = Vector3(px * 0.72, 3.8, 7.6)
	cam_look = Vector3(px * 0.72, 0.7, -0.6)
	cam.look_at(cam_look, Vector3.UP)
	lbl_title.text = "2. Floodgate Chain (60s)"
	_show_status("60s! Plug BOTH cracks first, then shoot Gate from the Raft!", 3.0)

	_add_slab_block(-12.2, -9.8, 1.85, 3.0)
	_add_slab_block(-9.8, -5.6, -2.2, 0.9)
	_add_slab_block(-5.6, -2.5, 0.0, 1.1)
	_add_slab_block(-1.3, 1.5, 0.0, 1.1)
	_add_slab_block(2.7, 11.8, 0.0, 1.1)

	var bwall := MeshInstance3D.new()
	var bwbox := BoxMesh.new()
	bwbox.size = Vector3(0.5, 1.9, SLAB_DEPTH)
	bwall.mesh = bwbox
	bwall.material_override = _pixel_mat(tex_stone_tile, Vector3(1, 2, 1))
	bwall.position = Vector3(11.55, 0.95, 0.0)
	stage_root.add_child(bwall)

	basin_water_mesh = MeshInstance3D.new()
	var bwm := BoxMesh.new()
	bwm.size = Vector3(5.0, 1.6, SLAB_DEPTH - 0.3)
	basin_water_mesh.mesh = bwm
	basin_water_mesh.material_override = _pixel_mat(tex_water, Vector3(3.5, 1.5, 1), Color.WHITE, true)
	basin_water_mesh.position = Vector3(8.8, 0.8, 0.0)
	stage_root.add_child(basin_water_mesh)

	gate_mesh = MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.35, 1.75, SLAB_DEPTH - 0.2)
	gate_mesh.mesh = gm
	gate_mesh.material_override = _pixel_mat(tex_plank, Vector3(1, 2, 1))
	gate_mesh.position = Vector3(6.2, 0.875, 0.0)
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
	drain_mesh.position = Vector3(-1.9, -2.25, 0.0)
	drain_mesh.visible = false
	stage_root.add_child(drain_mesh)

	pit_water_mesh = MeshInstance3D.new()
	var pwm := BoxMesh.new()
	pwm.size = Vector3(4.15, 1.0, SLAB_DEPTH - 0.15)
	pit_water_mesh.mesh = pwm
	pit_water_mesh.material_override = _pixel_mat(tex_water, Vector3(2.8, 2, 1), Color.WHITE, true)
	pit_water_mesh.visible = false
	stage_root.add_child(pit_water_mesh)

	raft_mesh = MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(2.6, 0.28, 2.0)
	raft_mesh.mesh = rm
	raft_mesh.material_override = _pixel_mat(tex_plank, Vector3(2, 1, 1))
	raft_mesh.position = Vector3(-7.7, raft_y, 0.0)
	stage_root.add_child(raft_mesh)

	pour_crate1_mesh = MeshInstance3D.new()
	var cm1 := BoxMesh.new()
	cm1.size = Vector3(1.24, 1.24, 1.24)
	pour_crate1_mesh.mesh = cm1
	pour_crate1_mesh.material_override = _pixel_mat(tex_crate)
	pour_crate1_mesh.position = Vector3(pour_crate1_x, pour_crate1_y, 0.0)
	stage_root.add_child(pour_crate1_mesh)

	pour_crate2_mesh = MeshInstance3D.new()
	var cm2 := BoxMesh.new()
	cm2.size = Vector3(1.24, 1.24, 1.24)
	pour_crate2_mesh.mesh = cm2
	pour_crate2_mesh.material_override = _pixel_mat(tex_crate, Vector3.ONE, Color("#b6e6ff"))
	pour_crate2_mesh.position = Vector3(pour_crate2_x, pour_crate2_y, 0.0)
	stage_root.add_child(pour_crate2_mesh)

	var gong_sp := Sprite3D.new()
	gong_sp.texture = tex_gong
	gong_sp.pixel_size = 0.062
	gong_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	gong_sp.shaded = true
	gong_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	gong_sp.position = Vector3(-4.4, 16.0 * gong_sp.pixel_size, -0.45)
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
	gong_ring_mesh.position = Vector3(-4.4, 1.0, -0.45)
	gong_ring_mesh.visible = false
	stage_root.add_child(gong_ring_mesh)

	var door_sp := Sprite3D.new()
	door_sp.texture = tex_door
	door_sp.pixel_size = 0.062
	door_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	door_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	door_sp.position = Vector3(-11.0, 1.85 + 18.0 * door_sp.pixel_size, -0.35)
	stage_root.add_child(door_sp)


func _setup_stage_seesaw() -> void:
	fulcrum_node.visible = true
	rock_stop_node.visible = true
	px = -0.4
	py = 0.0
	pz = 0.4
	crate_a_x = -2.6
	crate_a_vx = 0.0
	crate_b_x = 1.4
	crate_b_vx = 0.0
	grabbing_idx = -1
	target_world_angle = deg_to_rad(2.4)
	world_angle = target_world_angle

	cam.position = Vector3(px * 0.72, 3.8, 7.6)
	cam_look = Vector3(px * 0.72, 0.7, -0.6)
	cam.look_at(cam_look, Vector3.UP)
	lbl_title.text = "3. Counterbalance — Weight × Distance"
	_show_status("Each crate weighs 2.0. Haul BOTH left so Left Torque >= 13.0!", 3.2)

	_add_slab_block(SEESAW_MIN_X, SEESAW_MAX_X, 0.0, 0.85)
	_add_hurdle(7.6, 0.48, 0.55)

	crate_a_mesh = MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.24, 1.24, 1.24)
	crate_a_mesh.mesh = cm
	crate_a_mesh.material_override = _pixel_mat(tex_crate)
	crate_a_mesh.position = Vector3(crate_a_x, 0.62, 0.0)
	stage_root.add_child(crate_a_mesh)

	crate_b_mesh = MeshInstance3D.new()
	crate_b_mesh.mesh = cm
	crate_b_mesh.material_override = _pixel_mat(tex_crate, Vector3.ONE, Color("#ffd19c"))
	crate_b_mesh.position = Vector3(crate_b_x, 0.62, 0.0)
	stage_root.add_child(crate_b_mesh)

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
	px = -0.6
	py = 0.0
	pz = 0.4
	tortoise_x = -1.0
	tortoise_started = false
	target_world_angle = deg_to_rad(3.9)
	world_angle = target_world_angle

	cam.position = Vector3(px * 0.72, 3.8, 7.6)
	cam_look = Vector3(px * 0.72, 0.7, -0.6)
	cam.look_at(cam_look, Vector3.UP)
	lbl_title.text = "4. Walking Counterweight — Patience"
	_show_status("Cross the fulcrum to wake the Tortoise! Match its slow pace.", 3.2)

	_add_slab_block(SEESAW_MIN_X, SEESAW_MAX_X, 0.0, 0.85)
	_add_hurdle(4.6, 0.48, 0.50)
	_add_hurdle(9.0, 0.48, 0.55)

	tortoise_sprite = Sprite3D.new()
	tortoise_sprite.texture = tex_tortoise
	tortoise_sprite.hframes = 2
	tortoise_sprite.pixel_size = 0.075
	tortoise_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	tortoise_sprite.shaded = true
	tortoise_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	tortoise_sprite.position = Vector3(tortoise_x, 8.0 * tortoise_sprite.pixel_size, -0.25)
	stage_root.add_child(tortoise_sprite)

	var door_sp := Sprite3D.new()
	door_sp.texture = tex_door
	door_sp.pixel_size = 0.065
	door_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	door_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	door_sp.position = Vector3(SEESAW_DOOR_X, 18.0 * door_sp.pixel_size, -0.35)
	stage_root.add_child(door_sp)


func _setup_stage_relay() -> void:
	fulcrum_node.visible = true
	rock_stop_node.visible = true
	px = -0.8
	py = 0.0
	pz = 0.4
	crate_a_x = -6.0
	crate_a_vx = 0.0
	crate_b_x = 2.2
	crate_b_vx = 0.0
	grabbing_idx = -1
	target_world_angle = deg_to_rad(2.2)
	world_angle = target_world_angle

	cam.position = Vector3(px * 0.72, 3.8, 7.6)
	cam_look = Vector3(px * 0.72, 0.7, -0.6)
	cam.look_at(cam_look, Vector3.UP)
	lbl_title.text = "5. Far Threshold — Relay Bridge"
	_show_status("Door is at 15.6m! Grab the Blue Relay Crate [E] & haul it LEFT first!", 3.2)

	_add_slab_block(SEESAW_MIN_X, RELAY_MAX_X, 0.0, 0.85)
	_add_hurdle(10.4, 0.55, 0.62)

	crate_a_mesh = MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.24, 1.24, 1.24)
	crate_a_mesh.mesh = cm
	crate_a_mesh.material_override = _pixel_mat(tex_stone_tile)
	crate_a_mesh.position = Vector3(crate_a_x, 0.62, 0.0)
	stage_root.add_child(crate_a_mesh)

	crate_b_mesh = MeshInstance3D.new()
	crate_b_mesh.mesh = cm
	crate_b_mesh.material_override = _pixel_mat(tex_crate, Vector3.ONE, Color("#7ae2ff"))
	crate_b_mesh.position = Vector3(crate_b_x, 0.62, 0.0)
	stage_root.add_child(crate_b_mesh)

	var door_sp := Sprite3D.new()
	door_sp.texture = tex_door
	door_sp.pixel_size = 0.068
	door_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	door_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	door_sp.position = Vector3(RELAY_DOOR_X, 18.0 * door_sp.pixel_size, -0.35)
	stage_root.add_child(door_sp)


func _setup_stage_victory() -> void:
	fulcrum_node.visible = true
	rock_stop_node.visible = false
	cam.position = Vector3(0.0, 5.2, 12.0)
	cam.look_at(Vector3(0.0, 0.5, 0.0), Vector3.UP)
	if single_level_mode:
		lbl_title.text = "Puzzle Complete!"
		lbl_status.text = "Miniature stabilized.\nPress [R] to replay."
	else:
		lbl_title.text = "Miniature World Balanced!"
		lbl_status.text = "Every tiny shift echoed across the miniature.\nPress [1]–[5] to replay any puzzle."

	_add_slab_block(-7.0, 7.0, 0.0, 0.9)
	var door_sp := Sprite3D.new()
	door_sp.texture = tex_door
	door_sp.pixel_size = 0.065
	door_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	door_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	door_sp.position = Vector3(0.0, 18.0 * door_sp.pixel_size, -0.25)
	stage_root.add_child(door_sp)


func _unhandled_input(event: InputEvent) -> void:
	if not puzzle_active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				if not single_level_mode:
					_enter_stage(Stage.INTRO)
			KEY_2:
				if not single_level_mode:
					_enter_stage(Stage.POUR)
			KEY_3:
				if not single_level_mode:
					_enter_stage(Stage.SEESAW)
			KEY_4:
				if not single_level_mode:
					_enter_stage(Stage.TORTOISE)
			KEY_5:
				if not single_level_mode:
					_enter_stage(Stage.RELAY)
			KEY_R:
				if single_level_mode:
					_enter_stage(initial_stage)
				elif stage != Stage.VICTORY:
					_enter_stage(stage)
			KEY_SPACE, KEY_W, KEY_UP:
				if stage != Stage.INTRO:
					jump_buf = 0.12
			KEY_E:
				_trigger_action()
			KEY_C:
				cam_wide = not cam_wide

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_trigger_action()


func _trigger_action() -> void:
	if stage == Stage.POUR and not fallen_dead and not pour_timed_out:
		var sep := CRATE_HALF_W + PLAYER_HALF_W
		if absf(px - (-4.4)) < 1.8 and absf(py) < 1.3:
			gong_dir = 1 if gong_dir != 1 else -1
			gong_ring_t = 1.0
			target_world_angle = deg_to_rad(8.5 * float(gong_dir))
			shake_t = 0.25
			player_node.trigger_happy()
			_host_audio("gong")
			var dir_lbl := "LEFT" if gong_dir == 1 else "RIGHT"
			_show_status("Gong struck! World leans %s!" % dir_lbl, 1.8)
		elif not crack2_plugged and absf(px - pour_crate2_x) <= sep + 0.65 and py < 1.1:
			return
		elif not crack1_plugged and absf(px - pour_crate1_x) <= sep + 0.65 and py < 1.1:
			return
		else:
			_shoot_stone_auto()


func _shoot_stone_auto() -> void:
	if gate_open or fallen_dead:
		return
	var sx: float = px + 0.35
	var sy: float = py + 0.65
	var tx: float = 6.2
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
	m.position = Vector3(px, py + 0.1, pz)
	world_pivot.add_child(m)
	dust_puffs.append({"node": m, "mat": dmat, "life": 0.32})


func _process(delta: float) -> void:
	if not puzzle_active:
		return
	var dt := minf(delta, 0.05)
	elapsed += dt

	if footstep_cd > 0.0:
		footstep_cd -= dt

	if status_t > 0.0:
		status_t -= dt
		if status_t <= 0.0 and not fallen_dead and not tipping_lost and not pour_timed_out:
			lbl_status.text = ""

	if shake_t > 0.0:
		shake_t -= dt
		cam.h_offset = randf_range(-0.12, 0.12)
		cam.v_offset = randf_range(-0.12, 0.12)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0

	match stage:
		Stage.INTRO:
			_update_intro(dt)
		Stage.POUR:
			_update_pour(dt)
		Stage.SEESAW:
			_update_seesaw(dt)
		Stage.TORTOISE:
			_update_tortoise(dt)
		Stage.RELAY:
			_update_relay(dt)

	_update_context_prompt()
	_update_dust(dt)

	world_pivot.rotation.z = world_angle
	player_node.position = Vector3(px, py, pz)

	var spd_ratio := clampf(absf(pvx) / WALK_SPEED, 0.0, 1.0)
	player_node.update_life(dt, pvx, spd_ratio, on_ground)
	if on_ground and spd_ratio > 0.3:
		if randf() < 0.14:
			_spawn_dust()
		if footstep_cd <= 0.0:
			footstep_cd = 0.28
			_host_audio("step")

	if manage_camera and cam != null:
		_update_drone_camera(dt)


func _update_drone_camera(dt: float) -> void:
	var target_pos: Vector3
	var target_look: Vector3
	if stage == Stage.INTRO:
		target_pos = Vector3(px * 0.85, py + 4.4, pz + 7.2)
		target_look = Vector3(px * 0.85, py + 0.9, pz - 1.8)
	elif cam_wide or stage == Stage.VICTORY:
		var cx := 0.0 if (stage == Stage.POUR or stage == Stage.VICTORY) else 3.8
		target_pos = Vector3(cx, 6.8, 17.5)
		target_look = Vector3(cx, 0.2, -0.3)
	else:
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
	var r := 1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0
	var l := 1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0
	return (r - l) * (-1.0 if mirrored_controls else 1.0)


func _get_move_z_inverted() -> float:
	var u := 1.0 if (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) else 0.0
	var d := 1.0 if (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) else 0.0
	return (u - d) * (1.0 if mirrored_controls else -1.0)


func _step_crate_slide(cx: float, cvx: float, dt: float, min_x: float, max_x: float, mu_s: float = 0.065, mu_k: float = 0.025) -> Vector2:
	var slope_sin := sin(world_angle)
	if absf(cvx) > 0.05 or absf(slope_sin) > mu_s:
		var acc := -slope_sin * GRAVITY * 1.35
		var fdir := signf(cvx) if absf(cvx) > 0.05 else -signf(slope_sin)
		acc -= fdir * mu_k * GRAVITY * cos(world_angle)
		cvx += acc * dt
		cvx *= exp(-0.9 * dt)
		if absf(slope_sin) <= mu_s and absf(cvx) < 0.14:
			cvx = 0.0
	cx += cvx * dt
	if cx < min_x:
		cx = min_x
		cvx = 0.0
	elif cx > max_x:
		cx = max_x
		cvx = 0.0
	return Vector2(cx, cvx)


func _finish_current_stage(completed_st: int, next_st: int) -> void:
	_host_audio("success")
	stage_completed.emit(completed_st)
	if single_level_mode:
		_enter_stage(Stage.VICTORY)
		puzzle_completed.emit()
	else:
		_enter_stage(next_st)
		if next_st == Stage.VICTORY:
			puzzle_completed.emit()


func _update_intro(dt: float) -> void:
	if is_instance_valid(intro_chit_node) and intro_chit_node.visible:
		intro_chit_node.position.y = 0.42 + sin(elapsed * 3.2) * 0.09
		intro_chit_node.rotation.y += dt * 1.9
		intro_chit_light.light_energy = 1.5 + 0.5 * sin(elapsed * 3.2)

	if intro_phase == IntroPhase.GO_TO_TREE:
		var g := 0.25 + 0.15 * sin(elapsed * 3.0)
		intro_bark_mat.emission_energy_multiplier = g * 0.65
		intro_rung_mat.emission_energy_multiplier = g * 1.6
	else:
		intro_bark_mat.emission_energy_multiplier = 0.0
		intro_rung_mat.emission_energy_multiplier = 0.0

	if intro_phase == IntroPhase.CHIT_RIPPLE:
		intro_ripple_t += dt
		if intro_ripple_t >= 1.8:
			intro_phase = IntroPhase.GO_TO_TREE
			_show_status("Climb the tall glowing tree to trace the ripple!", 3.0)

	if intro_phase == IntroPhase.STEP_TOP:
		intro_step_t += dt
		var t := minf(intro_step_t / 0.35, 1.0)
		pz = lerpf(intro_step_start_z, INTRO_TREE_Z + 0.1, t)
		py = INTRO_TREE_TOP_Y
		pvx = 0.0
		if t >= 1.0:
			intro_phase = IntroPhase.DONE_WAIT
			intro_done_t = 0.0
			player_node.trigger_happy()
			_host_audio("success")
			_show_status("One tiny touch tilted everything ahead...", 2.2)
		return

	if intro_phase == IntroPhase.DONE_WAIT:
		intro_done_t += dt
		if intro_done_t >= 1.5:
			_finish_current_stage(Stage.INTRO, Stage.POUR)
		return

	var vx_in := _get_move_x()
	var vz_in := _get_move_z_inverted()
	var v2 := Vector2(vx_in, vz_in)
	if v2.length() > 1.0:
		v2 = v2.normalized()

	var front_z := INTRO_TREE_Z + INTRO_TREE_HALF_D + PLAYER_HALF_W
	var at_front := px >= INTRO_TREE_X - INTRO_TREE_HALF_W - 0.2 and px <= INTRO_TREE_X + INTRO_TREE_HALF_W + 0.2 and pz >= front_z - 0.2 and pz <= front_z + 0.55

	if intro_phase >= IntroPhase.GO_TO_TREE and intro_climbing:
		var climb_dir := -v2.y
		py += climb_dir * 2.2 * dt
		px = clampf(px + v2.x * 2.2 * dt, INTRO_TREE_X - INTRO_TREE_HALF_W + 0.2, INTRO_TREE_X + INTRO_TREE_HALF_W - 0.2)
		pvx = v2.x * 2.2
		on_ground = false
		if py <= 0.0:
			py = 0.0
			intro_climbing = false
			on_ground = true
		elif py >= INTRO_TREE_TOP_Y:
			py = INTRO_TREE_TOP_Y
			intro_climbing = false
			intro_phase = IntroPhase.STEP_TOP
			intro_step_t = 0.0
			intro_step_start_z = pz
		return

	var nx := px + v2.x * 4.2 * dt
	var nz := pz + v2.y * 4.2 * dt
	pvx = v2.x * 4.2

	var max_r := INTRO_DISC_RADIUS - PLAYER_HALF_W - 0.45
	if nx * nx + nz * nz > max_r * max_r:
		var sc := max_r / sqrt(nx * nx + nz * nz)
		nx *= sc
		nz *= sc

	for col: Vector3 in intro_tree_colliders:
		var dx := nx - col.x
		var dz := nz - col.y
		var md := col.z + PLAYER_HALF_W
		var dd := dx * dx + dz * dz
		if dd < md * md and dd > 0.0001:
			var d := sqrt(dd)
			nx = col.x + (dx / d) * md
			nz = col.y + (dz / d) * md

	var min_x := INTRO_TREE_X - INTRO_TREE_HALF_W - PLAYER_HALF_W
	var max_x := INTRO_TREE_X + INTRO_TREE_HALF_W + PLAYER_HALF_W
	var min_z := INTRO_TREE_Z - INTRO_TREE_HALF_D - PLAYER_HALF_W
	var max_z := INTRO_TREE_Z + INTRO_TREE_HALF_D + PLAYER_HALF_W
	if nx > min_x and nx < max_x and nz > min_z and nz < max_z:
		var dl := absf(nx - min_x)
		var dr := absf(max_x - nx)
		var db := absf(nz - min_z)
		var df := absf(max_z - nz)
		var m := minf(minf(dl, dr), minf(db, df))
		if m == df:
			nz = max_z
		elif m == db:
			nz = min_z
		elif m == dl:
			nx = min_x
		else:
			nx = max_x

	px = nx
	pz = nz
	py = 0.0
	on_ground = true

	if intro_phase == IntroPhase.GO_TO_TREE and v2.y < -0.1 and at_front:
		intro_climbing = true
		pz = front_z + 0.05

	if intro_phase == IntroPhase.FIND_CHIT:
		var dx := px - 4.8
		var dz := pz - 1.4
		if sqrt(dx * dx + dz * dz) <= 1.1:
			intro_chit_node.visible = false
			intro_phase = IntroPhase.CHIT_RIPPLE
			intro_ripple_t = 0.0
			_host_audio("chit")
			player_node.trigger_surprised()
			_show_status("A golden ripple trembles! Climb the tall glowing tree!", 2.4)


func _update_pour(dt: float) -> void:
	if not pour_timed_out and not fallen_dead and not water_drained:
		pour_time_left = maxf(pour_time_left - dt, 0.0)
		var sec_now := ceili(pour_time_left)
		if pour_time_left > 0.0 and sec_now <= 10 and sec_now < pour_last_tick_sec:
			pour_last_tick_sec = sec_now
			_host_audio("tick")
		if pour_time_left <= 0.0:
			pour_timed_out = true
			player_node.trigger_surprised()
			_host_audio("fail")
			puzzle_failed.emit("pour_timeout")
			_show_status("TIME'S UP! Floodgate froze! Press R to retry.", 99.0)

	var c1_txt := "OK" if crack1_plugged else "OPEN"
	var c2_txt := "OK" if crack2_plugged else "OPEN"
	var g_txt := "OPEN" if gate_open else "SHUT"
	lbl_balance.text = "TIME: %.1fs   |   Crack 1: [%s]   Crack 2: [%s]   Gate: [%s]" % [pour_time_left, c1_txt, c2_txt, g_txt]
	if pour_time_left <= 10.0:
		lbl_balance.add_theme_color_override("font_color", Color("#ff6b6b"))
	elif pour_time_left <= 25.0:
		lbl_balance.add_theme_color_override("font_color", Color("#ffb84d"))
	else:
		lbl_balance.add_theme_color_override("font_color", Color("#ffe196"))

	if gong_ring_t > 0.0:
		gong_ring_t = maxf(gong_ring_t - dt * 1.4, 0.0)
		gong_ring_mesh.visible = gong_ring_t > 0.0
		var sc: float = 0.5 + (1.0 - gong_ring_t) * 2.4
		gong_ring_mesh.scale = Vector3(sc, 1.0, sc)

	world_angle = lerpf(world_angle, target_world_angle, 1.0 - exp(-5.0 * dt))

	if not crack1_plugged:
		var s1 := _step_crate_slide(pour_crate1_x, pour_crate1_vx, dt, -2.5, 0.88, 0.05, 0.02)
		pour_crate1_x = s1.x
		pour_crate1_vx = s1.y
		if pour_crate1_x <= -1.35:
			pour_crate1_x = -1.9
			pour_crate1_y = -0.32
			pour_crate1_vx = 0.0
			crack1_plugged = true
			shake_t = 0.16
			player_node.trigger_happy()
			_host_audio("plug")
			_show_status("Crack 1 plugged! Now plug Crack 2 on the right!", 2.2)
	pour_crate1_mesh.position = Vector3(pour_crate1_x, pour_crate1_y, 0.0)

	if not crack2_plugged:
		if not grabbing_pour_c2:
			var s2 := _step_crate_slide(pour_crate2_x, pour_crate2_vx, dt, 1.6, 5.4, 0.16, 0.03)
			pour_crate2_x = s2.x
			pour_crate2_vx = s2.y
		if pour_crate2_x <= 2.65:
			pour_crate2_x = 2.1
			pour_crate2_y = -0.32
			pour_crate2_vx = 0.0
			crack2_plugged = true
			grabbing_pour_c2 = false
			target_world_angle = deg_to_rad(3.4)
			shake_t = 0.18
			player_node.trigger_happy()
			_host_audio("plug")
			_show_status("BOTH cracks plugged! Hop to the Raft & shoot the Gate!", 2.4)
	pour_crate2_mesh.position = Vector3(pour_crate2_x, pour_crate2_y, 0.0)

	var keep: Array[Dictionary] = []
	for st: Dictionary in stones:
		st["vy"] = float(st["vy"]) - 12.0 * dt
		st["x"] = float(st["x"]) + float(st["vx"]) * dt
		st["y"] = float(st["y"]) + float(st["vy"]) * dt
		var sx: float = st["x"]
		var sy: float = st["y"]
		var sp: Sprite3D = st["node"]
		sp.position = Vector3(sx, sy, 0.35)
		if not gate_open and sx >= 5.75 and sx <= 6.75 and sy >= -0.2 and sy <= 2.3:
			gate_open = true
			gate_mesh.visible = false
			target_world_angle = deg_to_rad(4.2)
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
		basin_water_level = maxf(basin_water_level - dt * 0.38, 0.0)
		basin_water_mesh.scale.y = maxf(basin_water_level, 0.01)
		basin_water_mesh.position.y = 0.8 * basin_water_level
		basin_water_mesh.visible = basin_water_level > 0.02

		var stop_x := -5.6
		if not crack2_plugged:
			stop_x = 2.1
		elif not crack1_plugged:
			stop_x = -1.9

		if water_flow_x > stop_x:
			water_flow_x = maxf(water_flow_x - 13.5 * dt, stop_x)
		else:
			if not crack1_plugged or not crack2_plugged:
				drain_mesh.position.x = stop_x
				drain_mesh.visible = basin_water_level > 0.02
				if not water_drained:
					water_drained = true
					player_node.trigger_surprised()
					_host_audio("fail")
					puzzle_failed.emit("water_drained")
					_show_status("Water drained through an open crack! Plug BOTH first. [R]", 99.0)
			else:
				pit_water_h = minf(pit_water_h + 1.85 * dt, 2.35)
				pit_water_mesh.visible = pit_water_h > 0.05
				pit_water_mesh.scale.y = pit_water_h
				pit_water_mesh.position = Vector3(-7.7, -2.2 + pit_water_h * 0.5, 0.0)

		var sw: float = 6.3 - water_flow_x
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

	if not fallen_dead and not pour_timed_out and absf(px - (-11.0)) < 1.0 and absf(py - 1.85) < 1.2:
		_finish_current_stage(Stage.POUR, Stage.SEESAW)


func _step_player_pour(dt: float, raft_dy: float) -> void:
	if fallen_dead or pour_timed_out:
		if fallen_dead:
			pvy -= GRAVITY * dt
			px += pvx * dt
			py += pvy * dt
		return

	var mv := _get_move_x()
	var hold_action := Input.is_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var sep: float = CRATE_HALF_W + PLAYER_HALF_W

	if not crack2_plugged and on_ground and py < 0.45 and hold_action and absf(px - pour_crate2_x) <= sep + 0.4:
		if not grabbing_pour_c2:
			grabbing_pour_c2 = true
			grab_side = 1.0 if px >= pour_crate2_x else -1.0
	else:
		grabbing_pour_c2 = false

	var spd: float = 3.8 if grabbing_pour_c2 else WALK_SPEED
	pvx = mv * spd

	coyote_t = 0.11 if on_ground else maxf(coyote_t - dt, 0.0)
	jump_buf = maxf(jump_buf - dt, 0.0)
	if jump_buf > 0.0 and coyote_t > 0.0 and not grabbing_pour_c2:
		pvy = JUMP_VEL
		on_ground = false
		coyote_t = 0.0
		jump_buf = 0.0
		_host_audio("jump")
		player_node.trigger_jump_stretch()
		_spawn_dust()

	pvy -= GRAVITY * dt
	var nx := clampf(px + pvx * dt, -11.8, 11.1)
	var ny := py + pvy * dt

	if nx < -9.8 + PLAYER_HALF_W and py < 1.65 and px >= -9.8 + PLAYER_HALF_W:
		nx = -9.8 + PLAYER_HALF_W
	if nx > -5.6 - PLAYER_HALF_W and py < -0.15 and px <= -5.6 - PLAYER_HALF_W:
		nx = -5.6 - PLAYER_HALF_W
	if not gate_open and nx > 5.8 and px <= 5.8 and py < 1.8:
		nx = 5.8

	if not crack1_plugged and py < 1.05 and absf(nx - pour_crate1_x) < sep:
		if px >= pour_crate1_x:
			pour_crate1_x = clampf(nx - sep, -2.5, 0.88)
			pour_crate1_vx = minf(pvx, -1.0)
			nx = pour_crate1_x + sep
		else:
			pour_crate1_x = clampf(nx + sep, -2.5, 0.88)
			pour_crate1_vx = maxf(pvx, 1.0)
			nx = pour_crate1_x - sep

	if grabbing_pour_c2:
		pour_crate2_x = clampf(nx - grab_side * sep, 2.0, 5.4)
		pour_crate2_vx = pvx
		nx = pour_crate2_x + grab_side * sep
	elif not crack2_plugged and py < 1.05 and absf(nx - pour_crate2_x) < sep:
		if px >= pour_crate2_x:
			pour_crate2_x = clampf(nx - sep, 2.0, 5.4)
			pour_crate2_vx = minf(pvx, -1.2)
			nx = pour_crate2_x + sep
		else:
			pour_crate2_x = clampf(nx + sep, 2.0, 5.4)
			pour_crate2_vx = maxf(pvx, 1.2)
			nx = pour_crate2_x - sep

	var floor_y := -99.0
	if nx >= -12.2 and nx <= -9.8 and py >= 1.55:
		floor_y = 1.85
	elif nx > -9.8 and nx < -5.6:
		if nx >= -9.0 and nx <= -6.4 and py >= raft_y + 0.02:
			floor_y = raft_y + 0.14
		else:
			floor_y = -2.2
	elif nx >= -5.6 and nx <= 11.8:
		if nx > -2.5 and nx < -1.3 and not crack1_plugged:
			floor_y = -99.0
		elif nx > 1.5 and nx < 2.7 and not crack2_plugged:
			floor_y = -99.0
		elif (crack1_plugged and nx >= -2.5 and nx <= -1.3) or (crack2_plugged and nx >= 1.5 and nx <= 2.7):
			floor_y = 0.3
		else:
			floor_y = 0.0

	if not crack1_plugged and absf(nx - pour_crate1_x) < CRATE_HALF_W + 0.15 and py >= 0.95:
		floor_y = 1.24
	if not crack2_plugged and absf(nx - pour_crate2_x) < CRATE_HALF_W + 0.15 and py >= 0.95:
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
		_host_audio("fail")
		puzzle_failed.emit("abyss_fall")
		_show_status("Slipped into the void! Press R to retry.", 99.0)


func _resolve_crate_pair_overlap() -> void:
	var csep := CRATE_HALF_W * 2.0
	if absf(crate_a_x - crate_b_x) < csep:
		var push := (csep - absf(crate_a_x - crate_b_x)) * 0.5
		if crate_a_x <= crate_b_x:
			crate_a_x = maxf(crate_a_x - push, SEESAW_MIN_X + 0.8)
			crate_b_x = crate_a_x + csep
		else:
			crate_b_x = maxf(crate_b_x - push, SEESAW_MIN_X + 0.8)
			crate_a_x = crate_b_x + csep


func _update_seesaw(dt: float) -> void:
	if not tipping_lost:
		if grabbing_idx != 0:
			var s_a := _step_crate_slide(crate_a_x, crate_a_vx, dt, SEESAW_MIN_X + 0.8, 12.0, 0.075, 0.032)
			crate_a_x = s_a.x
			crate_a_vx = s_a.y
		if grabbing_idx != 1:
			var s_b := _step_crate_slide(crate_b_x, crate_b_vx, dt, SEESAW_MIN_X + 0.8, 12.0, 0.075, 0.032)
			crate_b_x = s_b.x
			crate_b_vx = s_b.y
		_resolve_crate_pair_overlap()

	_step_seesaw_player(dt, 2, SEESAW_MAX_X)
	if not tipping_lost:
		_resolve_crate_pair_overlap()
	crate_a_mesh.position.x = crate_a_x
	crate_b_mesh.position.x = crate_b_x

	var left_t := 2.0 * maxf(-crate_a_x, 0.0) + 2.0 * maxf(-crate_b_x, 0.0) + 1.0 * maxf(-px, 0.0)
	var right_t := 2.0 * maxf(crate_a_x, 0.0) + 2.0 * maxf(crate_b_x, 0.0) + 1.0 * maxf(px, 0.0)
	var net := right_t - left_t

	lbl_balance.text = "Left Torque: %.1f   |   Right Torque: %.1f   (Need Left >= 13.0)" % [left_t, right_t]
	_apply_seesaw_tilt(net, 2.2, "Right side tipped! Haul both crates LEFT! [R]", dt)

	if not tipping_lost and not fallen_dead and absf(px - SEESAW_DOOR_X) < 0.85 and absf(py) < 1.0:
		_finish_current_stage(Stage.SEESAW, Stage.TORTOISE)


func _update_tortoise(dt: float) -> void:
	_step_seesaw_player(dt, 0, SEESAW_MAX_X)

	if px >= 0.6 and not tipping_lost:
		tortoise_started = true

	var pre_left := 4.0 * maxf(-tortoise_x, 0.0) + 1.0 * maxf(-px, 0.0)
	var pre_right := 1.0 * maxf(px, 0.0)
	var tortoise_waiting := false
	if tortoise_started and not tipping_lost:
		if pre_left - pre_right <= 5.0:
			tortoise_x = maxf(tortoise_x - 1.05 * dt, -6.6)
			tortoise_anim_t += dt * 4.5
			if is_instance_valid(tortoise_sprite):
				tortoise_sprite.frame = 0 if int(tortoise_anim_t) % 2 == 0 else 1
		else:
			tortoise_waiting = true
			if is_instance_valid(tortoise_sprite):
				tortoise_sprite.frame = 0
	if is_instance_valid(tortoise_sprite):
		tortoise_sprite.position.x = tortoise_x

	var left_t := 4.0 * maxf(-tortoise_x, 0.0) + 1.0 * maxf(-px, 0.0)
	var right_t := 1.0 * maxf(px, 0.0)
	var net := right_t - left_t

	var status_word := "WAITING FOR YOU" if tortoise_waiting else ("SAFE" if net <= 0.0 else ("WOBBLING!" if net <= 2.4 else "TIPPED!"))
	lbl_balance.text = "Tortoise: 4 × %.1fm = %.1f   |   You: 1 × %.1fm = %.1f   [%s]" % [
		maxf(-tortoise_x, 0.0), left_t, maxf(px, 0.0), right_t, status_word
	]
	_apply_seesaw_tilt(net, 2.4, "You rushed ahead of the Tortoise and tipped! [R]", dt)

	if not tipping_lost and not fallen_dead and absf(px - SEESAW_DOOR_X) < 0.85 and absf(py) < 1.0:
		_finish_current_stage(Stage.TORTOISE, Stage.RELAY)


func _update_relay(dt: float) -> void:
	if not tipping_lost and grabbing_idx != 1:
		var s_b := _step_crate_slide(crate_b_x, crate_b_vx, dt, -4.6, RELAY_MAX_X - 0.8, 0.065, 0.025)
		crate_b_x = s_b.x
		crate_b_vx = s_b.y

	_step_seesaw_player(dt, 2, RELAY_MAX_X)
	if crate_b_x < -4.6:
		crate_b_x = -4.6
		crate_b_vx = 0.0
	crate_a_mesh.position.x = crate_a_x
	crate_b_mesh.position.x = crate_b_x

	var left_t := 1.5 * maxf(-crate_a_x, 0.0) + 3.0 * maxf(-crate_b_x, 0.0) + 1.0 * maxf(-px, 0.0)
	var right_t := 1.5 * maxf(crate_a_x, 0.0) + 3.0 * maxf(crate_b_x, 0.0) + 1.0 * maxf(px, 0.0)
	var net := right_t - left_t

	lbl_balance.text = "Left Torque: %.1f   |   Right Torque: %.1f   (Need >= 15.6 for Door!)" % [left_t, right_t]
	_apply_seesaw_tilt(net, 2.2, "Too far right before hauling the Blue Crate LEFT! [R]", dt)

	if not tipping_lost and not fallen_dead and absf(px - RELAY_DOOR_X) < 0.85 and absf(py) < 1.0:
		_finish_current_stage(Stage.RELAY, Stage.VICTORY)


func _apply_seesaw_tilt(net: float, capsize_net: float, tip_msg: String, dt: float) -> void:
	if not tipping_lost:
		if net <= 0.0:
			var norm := clampf(-net / 8.0, 0.0, 1.0)
			target_world_angle = deg_to_rad(6.8 * norm)
		elif net <= capsize_net:
			var warn := clampf(net / capsize_net, 0.0, 1.0)
			target_world_angle = deg_to_rad(-12.5 * warn)
		else:
			tipping_lost = true
			target_world_angle = deg_to_rad(-32.0)
			player_node.trigger_surprised()
			_host_audio("fail")
			_host_audio("rumble")
			puzzle_failed.emit("seesaw_tipped")
			_show_status(tip_msg, 99.0)
	world_angle = lerpf(world_angle, target_world_angle, 1.0 - exp(-5.2 * dt))


func _step_seesaw_player(dt: float, crate_count: int, max_x: float) -> void:
	if fallen_dead:
		pvy -= GRAVITY * dt
		px += pvx * dt
		py += pvy * dt
		return

	var mv := _get_move_x()
	var holding_action: bool = Input.is_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var sep: float = CRATE_HALF_W + PLAYER_HALF_W

	if crate_count > 0 and not tipping_lost and on_ground and py < 0.45 and holding_action:
		if grabbing_idx == -1:
			var can_a := (stage == Stage.SEESAW)
			if can_a and absf(px - crate_a_x) <= sep + 0.35:
				grabbing_idx = 0
				grab_side = 1.0 if px >= crate_a_x else -1.0
			elif absf(px - crate_b_x) <= sep + 0.35:
				grabbing_idx = 1
				grab_side = 1.0 if px >= crate_b_x else -1.0
	else:
		grabbing_idx = -1

	var spd: float = 3.8 if grabbing_idx != -1 else WALK_SPEED
	var s_ang := sin(world_angle)
	var slope_pull := 0.0
	if tipping_lost:
		slope_pull = -s_ang * 14.0
	elif absf(s_ang) > 0.10:
		slope_pull = -signf(s_ang) * (absf(s_ang) - 0.10) * GRAVITY * 1.45
	pvx = mv * spd + slope_pull

	coyote_t = 0.11 if on_ground else maxf(coyote_t - dt, 0.0)
	jump_buf = maxf(jump_buf - dt, 0.0)
	if jump_buf > 0.0 and coyote_t > 0.0 and not tipping_lost and grabbing_idx == -1:
		pvy = JUMP_VEL
		on_ground = false
		coyote_t = 0.0
		jump_buf = 0.0
		_host_audio("jump")
		player_node.trigger_jump_stretch()
		_spawn_dust()

	pvy -= GRAVITY * dt
	var nx := px + pvx * dt
	var ny := py + pvy * dt

	for h: Vector3 in hurdles:
		var hx: float = h.x
		var hsep: float = h.y + PLAYER_HALF_W
		var hh: float = h.z
		if py < hh - 0.16 and absf(nx - hx) < hsep:
			nx = hx + hsep if px >= hx else hx - hsep

	if grabbing_idx == 0:
		crate_a_x = clampf(nx - grab_side * sep, SEESAW_MIN_X + 0.8, max_x - 1.2)
		crate_a_vx = pvx
		nx = crate_a_x + grab_side * sep
	elif grabbing_idx == 1:
		crate_b_x = clampf(nx - grab_side * sep, SEESAW_MIN_X + 0.8, max_x - 1.2)
		crate_b_vx = pvx
		nx = crate_b_x + grab_side * sep

	if crate_count > 0 and not tipping_lost and py < 1.1:
		if grabbing_idx != 0 and absf(nx - crate_a_x) < sep:
			if stage == Stage.RELAY:
				nx = crate_a_x + sep if px >= crate_a_x else crate_a_x - sep
			else:
				if px >= crate_a_x:
					crate_a_x = clampf(nx - sep, SEESAW_MIN_X + 0.8, max_x - 1.2)
					crate_a_vx = minf(pvx, -1.0)
					nx = crate_a_x + sep
				else:
					crate_a_x = clampf(nx + sep, SEESAW_MIN_X + 0.8, max_x - 1.2)
					crate_a_vx = maxf(pvx, 1.0)
					nx = crate_a_x - sep
		if grabbing_idx != 1 and absf(nx - crate_b_x) < sep:
			if px >= crate_b_x:
				crate_b_x = clampf(nx - sep, SEESAW_MIN_X + 0.8, max_x - 1.2)
				crate_b_vx = minf(pvx, -1.2)
				nx = crate_b_x + sep
			else:
				crate_b_x = clampf(nx + sep, SEESAW_MIN_X + 0.8, max_x - 1.2)
				crate_b_vx = maxf(pvx, 1.2)
				nx = crate_b_x - sep

	var on_slab := nx >= SEESAW_MIN_X and nx <= max_x and not tipping_lost
	var floor_y := 0.0 if on_slab else -99.0
	if not tipping_lost:
		for h: Vector3 in hurdles:
			var hh: float = h.z
			if absf(nx - h.x) < h.y + PLAYER_HALF_W * 0.7 and py >= hh - 0.18:
				floor_y = maxf(floor_y, hh)
		if crate_count > 0:
			if absf(nx - crate_a_x) < CRATE_HALF_W + 0.15 and py >= 0.95:
				floor_y = maxf(floor_y, 1.24)
			if absf(nx - crate_b_x) < CRATE_HALF_W + 0.15 and py >= 0.95:
				floor_y = maxf(floor_y, 1.24)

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
			_show_status("Slipped into the void! Press R to retry.", 99.0)


func _update_context_prompt() -> void:
	if fallen_dead or tipping_lost or pour_timed_out or stage == Stage.VICTORY:
		lbl_context.text = ""
		return
	match stage:
		Stage.INTRO:
			if intro_phase == IntroPhase.GO_TO_TREE:
				var front_z := INTRO_TREE_Z + INTRO_TREE_HALF_D + PLAYER_HALF_W
				if absf(px - INTRO_TREE_X) < 1.5 and absf(pz - front_z) < 0.85:
					lbl_context.text = "Climb Tree (Down / S)"
				else:
					lbl_context.text = ""
			else:
				lbl_context.text = ""
		Stage.POUR:
			if absf(px - (-4.4)) < 1.8 and absf(py) < 1.3:
				lbl_context.text = "[E / Click] Ring Gong"
			elif grabbing_pour_c2:
				lbl_context.text = "Grabbing Blue Crate"
			elif not crack2_plugged and absf(px - pour_crate2_x) <= CRATE_HALF_W + PLAYER_HALF_W + 0.5 and py < 0.45:
				lbl_context.text = "Push / Hold [E] Grab"
			elif not gate_open and ((px > -9.8 and px < -5.6 and py < 0.2) or (crack1_plugged and crack2_plugged)):
				lbl_context.text = "[E / Click] Shoot Gate"
			else:
				lbl_context.text = ""
		Stage.SEESAW:
			if grabbing_idx != -1:
				lbl_context.text = "Grabbing Box"
			elif (absf(px - crate_a_x) <= CRATE_HALF_W + PLAYER_HALF_W + 0.35 or absf(px - crate_b_x) <= CRATE_HALF_W + PLAYER_HALF_W + 0.35) and py < 0.45:
				lbl_context.text = "Push / Hold [E] Grab"
			else:
				lbl_context.text = ""
		Stage.RELAY:
			if grabbing_idx == 1:
				lbl_context.text = "Hauling Blue Crate"
			elif absf(px - crate_b_x) <= CRATE_HALF_W + PLAYER_HALF_W + 0.35 and py < 0.45:
				lbl_context.text = "Hold [E] Grab Relay Crate"
			else:
				lbl_context.text = ""
		_:
			lbl_context.text = ""
