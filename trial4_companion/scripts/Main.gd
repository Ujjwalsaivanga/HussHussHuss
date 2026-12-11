extends Node3D

const SLAB_DEPTH := 3.6
const GRAVITY := 22.0
const GIRL_SPEED := 6.6
const GIRL_JUMP := 9.0
const CAT_SPEED := 7.6
const CAT_JUMP := 11.4
const GIRL_HALF_W := 0.36
const CAT_HALF_W := 0.28
const CRATE_HALF_W := 0.62

var tex_crate: Texture2D = preload("res://assets/sprites/crate.png")
var tex_door: Texture2D = preload("res://assets/sprites/exit_door.png")
var tex_grass: Texture2D = preload("res://assets/sprites/grass_top.png")
var tex_dirt: Texture2D = preload("res://assets/sprites/dirt_side.png")
var tex_plank: Texture2D = preload("res://assets/sprites/plank.png")
var tex_stone_tile: Texture2D = preload("res://assets/sprites/stone_tile.png")

var cam: Camera3D
var world_base: Node3D
var world_pivot: Node3D
var stage_root: Node3D
var girl: LivelyBot
var cat: LivelyCat

var lbl_title: Label
var lbl_active: Label
var lbl_status: Label
var lbl_trolls: Label
var lbl_hint: Label
var lbl_context: Label3D

var elapsed := 0.0
var world_angle := 0.0
var target_angle := 0.0
var shake_t := 0.0
var status_t := 0.0
var cam_wide := false
var cam_look := Vector3.ZERO
var won := false
var trolls := 0

# Active character: 0 = Girl (Mirrored A/D), 1 = Cat (Normal A/D)
var active_idx := 0

# Girl state
var gx := -7.2
var gy := 0.0
var gvx := 0.0
var gvy := 0.0
var g_ground := true
var g_coyote := 0.0
var g_jump_buf := 0.0

# Cat state
var cx := -5.6
var cy := 0.0
var cvx := 0.0
var cvy := 0.0
var c_ground := true
var c_coyote := 0.0
var c_jump_buf := 0.0

# Puzzle props & triggers
var fake_exit_triggered := false
var fake_door_sp: Sprite3D
var updraft_rings: Array[MeshInstance3D] = []
var crate_spawned := false
var crate_mesh: MeshInstance3D
var crate_x := -6.0
var crate_y := 6.0
var crate_vy := 0.0
var grabbing_crate := false
var grab_side := 1.0

var plate_a_mesh: MeshInstance3D
var plate_b_mesh: MeshInstance3D
var plate_c_mesh: MeshInstance3D
var plate_a_on := false
var plate_b_on := false
var bridge_locked := false
var bridge_mesh: MeshInstance3D
var bridge_mat: StandardMaterial3D
var bridge_progress := 0.0
var bridge_trolled := false

var turbulence_triggered := false
var turbulence_t := 0.0
var no_cat_boop_cd := 0.0
var dust_puffs: Array[Dictionary] = []


func _ready() -> void:
	_setup_env_and_lights()
	_build_cosmos_and_base()
	_build_world_geometry()
	_build_actors()
	_build_camera()
	_build_hud()
	_reset_level()

	if "--test-boot" in OS.get_cmdline_user_args():
		for i in range(12):
			_process(0.016)
		active_idx = 1
		for i in range(12):
			_process(0.016)
		print("TRIAL4_COMPANION_OK")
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
	VERTEX.x += sin(TIME * 2.9 + wpos * 1.6) * 0.095 * (h / 0.28);
	VERTEX.z += cos(TIME * 2.2 + wpos * 1.3) * 0.05 * (h / 0.28);
}
void fragment() {
	ALBEDO = vec3(0.32, 0.80, 0.36);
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
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_light_color = Color("#0d1324")
	env.fog_density = 0.009

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3(8, 16, 12), Vector3.ZERO, Vector3.UP)
	sun.light_color = Color("#fff2dc")
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	add_child(sun)


func _build_cosmos_and_base() -> void:
	var star_mesh := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 170
	var box := BoxMesh.new()
	box.size = Vector3(0.14, 0.14, 0.14)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color("#dceaff")
	box.material = smat
	mm.mesh = box
	for i in range(170):
		var x: float = fmod(i * 7.31, 46.0) - 23.0
		var y: float = fmod(i * 4.17, 22.0) - 8.0
		var z: float = -9.0 - float(i % 10)
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y, z)))
	star_mesh.multimesh = mm
	add_child(star_mesh)

	world_base = Node3D.new()
	add_child(world_base)

	var fmesh := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(2.2, 1.8, 2.6)
	fmesh.mesh = prism
	fmesh.material_override = _pixel_mat(tex_stone_tile, Vector3(2, 2, 1))
	fmesh.position = Vector3(0.0, -1.75, 0.0)
	world_base.add_child(fmesh)

	world_pivot = Node3D.new()
	add_child(world_pivot)

	stage_root = Node3D.new()
	world_pivot.add_child(stage_root)


func _add_slab(x0: float, x1: float, y_top: float, height: float, grass_tufts: bool = true) -> void:
	var w: float = x1 - x0
	var cx_s: float = (x0 + x1) * 0.5

	var soil := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(w, height, SLAB_DEPTH)
	soil.mesh = sbox
	soil.material_override = _pixel_mat(tex_dirt, Vector3(maxf(w * 0.6, 1.0), maxf(height * 0.8, 1.0), 1.0))
	soil.position = Vector3(cx_s, y_top - height * 0.5, 0.0)
	stage_root.add_child(soil)

	var grass := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(w + 0.04, 0.16, SLAB_DEPTH + 0.04)
	grass.mesh = gbox
	grass.material_override = _pixel_mat(tex_grass, Vector3(maxf(w * 0.7, 1.0), 1.5, 1.0))
	grass.position = Vector3(cx_s, y_top - 0.06, 0.0)
	stage_root.add_child(grass)

	if grass_tufts and w >= 2.2:
		var blade_count: int = int(w * 10)
		var gmm := MultiMesh.new()
		gmm.transform_format = MultiMesh.TRANSFORM_3D
		gmm.instance_count = blade_count
		var blade := PrismMesh.new()
		blade.size = Vector3(0.07, 0.25, 0.03)
		blade.material = _grass_sway_mat()
		gmm.mesh = blade
		var rng := RandomNumberGenerator.new()
		rng.seed = int(absf(cx_s) * 97.0) + 17
		for i in range(blade_count):
			var bx: float = rng.randf_range(x0 + 0.2, x1 - 0.2)
			var bz: float = rng.randf_range(-SLAB_DEPTH * 0.44, -SLAB_DEPTH * 0.1)
			var b := Basis().rotated(Vector3.UP, rng.randf_range(0.0, TAU))
			b = b.scaled(Vector3(1.0, rng.randf_range(0.75, 1.38), 1.0))
			gmm.set_instance_transform(i, Transform3D(b, Vector3(bx, y_top + 0.12, bz)))
		var grass_mm := MultiMeshInstance3D.new()
		grass_mm.multimesh = gmm
		stage_root.add_child(grass_mm)


func _build_world_geometry() -> void:
	# Left main plateau (-10.0..+2.0, y = 0)
	_add_slab(-10.0, 2.0, 0.0, 1.05, true)
	# High Sky Shelf (-6.2..-1.6, y = 3.2) -> Cat uses updraft to reach Plate A!
	_add_slab(-6.2, -1.6, 3.2, 0.55, true)
	# Far Exit Plateau (+7.6..+12.6, y = 0)
	_add_slab(7.6, 12.6, 0.0, 1.05, true)

	# Plate A (on Sky Shelf at x = -3.8, y = 3.2)
	plate_a_mesh = _make_plate(Vector3(-3.8, 3.26, 0.0), Color("#ffaa3b"))
	# Plate B (lower deck at x = -4.2, y = 0.0 -> holds Heavy Crate)
	plate_b_mesh = _make_plate(Vector3(-4.2, 0.06, 0.0), Color("#42e3ff"))
	# Plate C (far plateau lock switch at x = +8.6, y = 0.0)
	plate_c_mesh = _make_plate(Vector3(8.6, 0.06, 0.0), Color("#6aff7a"))

	# Retractable Chasm Bridge (+2.0..+7.6, width 5.6)
	bridge_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(5.6, 0.24, 2.2)
	bridge_mesh.mesh = bm
	bridge_mat = _pixel_mat(tex_plank, Vector3(4, 1, 1), Color("#ff7070"))
	bridge_mesh.material_override = bridge_mat
	bridge_mesh.position = Vector3(4.8, -0.1, 0.0)
	bridge_mesh.scale.x = 0.01
	bridge_mesh.visible = false
	stage_root.add_child(bridge_mesh)

	# Fake Exit Door at x = -0.5, y = 0.0 (Rage-bait trap!)
	fake_door_sp = Sprite3D.new()
	fake_door_sp.texture = tex_door
	fake_door_sp.pixel_size = 0.065
	fake_door_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	fake_door_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	fake_door_sp.position = Vector3(-0.5, 18.0 * fake_door_sp.pixel_size, -0.3)
	stage_root.add_child(fake_door_sp)

	# Shimmering Anti-Gravity Updraft Rings (x = -0.5)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = Color("#58f0ff", 0.65)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in range(4):
		var rm := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.85
		tm.outer_radius = 0.96
		rm.mesh = tm
		rm.material_override = ring_mat
		rm.position = Vector3(-0.5, 0.4 + i * 0.9, 0.0)
		rm.visible = false
		stage_root.add_child(rm)
		updraft_rings.append(rm)

	# Real Exit Door on far plateau at x = +11.2, y = 0.0
	var real_door := Sprite3D.new()
	real_door.texture = tex_door
	real_door.pixel_size = 0.068
	real_door.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	real_door.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	real_door.position = Vector3(11.2, 18.0 * real_door.pixel_size, -0.3)
	stage_root.add_child(real_door)

	# Heavy Crate (drops onto x = -6.0 when Cat presses Plate A)
	crate_mesh = MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.24, 1.24, 1.24)
	crate_mesh.mesh = cm
	crate_mesh.material_override = _pixel_mat(tex_crate)
	crate_mesh.visible = false
	stage_root.add_child(crate_mesh)


func _make_plate(pos: Vector3, col: Color) -> MeshInstance3D:
	var pm := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.5, 0.14, 1.8)
	pm.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.45
	pm.material_override = m
	pm.position = pos
	stage_root.add_child(pm)
	return pm


func _build_actors() -> void:
	girl = LivelyBot.new()
	world_pivot.add_child(girl)

	cat = LivelyCat.new()
	world_pivot.add_child(cat)

	lbl_context = Label3D.new()
	lbl_context.pixel_size = 0.012
	lbl_context.font_size = 26
	lbl_context.outline_size = 6
	lbl_context.modulate = Color("#ffe599")
	lbl_context.position = Vector3(0.0, 2.55, 0.1)
	lbl_context.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	girl.add_child(lbl_context)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 52.0
	add_child(cam)


func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	lbl_title = _make_label(Vector2(20, 14), Vector2(440, 32), 20, Color("#fbf3e4"), canvas)
	lbl_title.text = "Flat Earth Co-op: Girl & Cat"

	lbl_trolls = _make_label(Vector2(980, 14), Vector2(280, 28), 16, Color("#ff9e9e"), canvas)
	lbl_trolls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	lbl_active = _make_label(Vector2(300, 44), Vector2(680, 28), 16, Color("#5ce6ff"), canvas)
	lbl_active.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_status = _make_label(Vector2(180, 88), Vector2(920, 72), 22, Color.WHITE, canvas)
	lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_hint = _make_label(Vector2(60, 676), Vector2(1160, 28), 15, Color("#e8effa"), canvas)
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_hint.text = "Tab / Q: Switch Girl ↔ Cat   •   Move: A/D   •   Jump: Space   •   Grab Box: Hold E/Click   •   Cam: C   •   Reset: R"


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


func _reset_level() -> void:
	won = false
	trolls = 0
	world_angle = 0.0
	target_angle = 0.0
	active_idx = 0
	gx = -7.2; gy = 0.0; gvx = 0.0; gvy = 0.0; g_ground = true
	cx = -5.6; cy = 0.0; cvx = 0.0; cvy = 0.0; c_ground = true
	fake_exit_triggered = false
	fake_door_sp.visible = true
	for r: MeshInstance3D in updraft_rings:
		r.visible = false
	crate_spawned = false
	crate_mesh.visible = false
	crate_x = -6.0; crate_y = 6.0; crate_vy = 0.0
	grabbing_crate = false
	plate_a_on = false
	plate_b_on = false
	bridge_locked = false
	bridge_progress = 0.0
	bridge_trolled = false
	bridge_mesh.visible = false
	turbulence_triggered = false
	turbulence_t = 0.0
	lbl_status.text = ""
	status_t = 0.0
	_update_active_ui()
	cam_look = Vector3(gx, 0.8, -0.4)
	cam.position = Vector3(gx, 4.1, 8.2)
	cam.look_at(cam_look, Vector3.UP)


func _update_active_ui() -> void:
	girl.set_active(active_idx == 0)
	cat.set_active(active_idx == 1)
	if active_idx == 0:
		lbl_active.text = "ACTIVE: GIRL (Mirrored A/D!)"
		lbl_active.add_theme_color_override("font_color", Color("#5ce6ff"))
	else:
		lbl_active.text = "ACTIVE: CAT (Normal A/D • Super Jump!)"
		lbl_active.add_theme_color_override("font_color", Color("#ffbe5c"))
	lbl_trolls.text = "Trolls Survived: %d" % trolls


func _show_status(msg: String, dur: float = 2.2) -> void:
	lbl_status.text = msg
	status_t = dur


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB, KEY_Q:
				if not won:
					active_idx = 1 - active_idx
					_update_active_ui()
					if active_idx == 1:
						cat.say("Mrow!", 1.1)
					else:
						girl.say("Wait... A/D?", 1.1)
			KEY_SPACE, KEY_W, KEY_UP:
				if active_idx == 0:
					g_jump_buf = 0.13
				else:
					c_jump_buf = 0.13
			KEY_C:
				cam_wide = not cam_wide
			KEY_R:
				_reset_level()
			KEY_E:
				if active_idx == 1:
					cat.say("Mrow~!", 1.0)
					cat.trigger_happy()


func _spawn_dust(pos_x: float, pos_y: float) -> void:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.18
	m.mesh = sm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color("#cbd4e0")
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = dmat
	m.position = Vector3(pos_x, pos_y + 0.08, 0.35)
	world_pivot.add_child(m)
	dust_puffs.append({"node": m, "mat": dmat, "life": 0.3})


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	elapsed += dt

	if status_t > 0.0:
		status_t -= dt
		if status_t <= 0.0 and not won:
			lbl_status.text = ""
	if no_cat_boop_cd > 0.0:
		no_cat_boop_cd -= dt

	if shake_t > 0.0:
		shake_t -= dt
		cam.h_offset = randf_range(-0.12, 0.12)
		cam.v_offset = randf_range(-0.12, 0.12)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0

	if not won:
		_step_girl(dt)
		_step_cat(dt)
		_step_crate(dt)
		_step_puzzles_and_trolls(dt)

	_update_dust(dt)
	world_pivot.rotation.z = world_angle
	girl.position = Vector3(gx, gy, 0.35)
	cat.position = Vector3(cx, cy, 0.55)

	girl.update_life(dt, gvx, clampf(absf(gvx) / GIRL_SPEED, 0.0, 1.0), g_ground)
	cat.update_life(dt, cvx, clampf(absf(cvx) / CAT_SPEED, 0.0, 1.0), c_ground, gx)
	_update_camera(dt)


func _step_girl(dt: float) -> void:
	var r := 1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0
	var l := 1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0
	# Girl has MIRRORED left-right controls!
	var mv := (r - l) * -1.0 if active_idx == 0 else 0.0

	var hold_grab := (active_idx == 0) and (Input.is_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	var sep := CRATE_HALF_W + GIRL_HALF_W
	if crate_spawned and crate_y <= 0.7 and g_ground and gy < 0.35 and hold_grab and absf(gx - crate_x) <= sep + 0.38:
		if not grabbing_crate:
			grabbing_crate = true
			grab_side = 1.0 if gx >= crate_x else -1.0
	else:
		grabbing_crate = false

	var spd := 3.6 if grabbing_crate else GIRL_SPEED
	gvx = mv * spd - sin(world_angle) * 5.0

	g_coyote = 0.11 if g_ground else maxf(g_coyote - dt, 0.0)
	g_jump_buf = maxf(g_jump_buf - dt, 0.0)
	if g_jump_buf > 0.0 and g_coyote > 0.0 and not grabbing_crate:
		gvy = GIRL_JUMP
		g_ground = false
		g_coyote = 0.0
		g_jump_buf = 0.0
		girl.trigger_jump_stretch()
		_spawn_dust(gx, gy)

	var in_updraft := fake_exit_triggered and gx >= -1.6 and gx <= 0.6 and gy < 4.2
	gvy -= (-14.0 if in_updraft else GRAVITY) * dt
	gvy = clampf(gvy, -20.0, 8.5)

	var nx := gx + gvx * dt
	var ny := gy + gvy * dt

	if grabbing_crate:
		crate_x = clampf(nx - grab_side * sep, -9.2, 1.2)
		nx = crate_x + grab_side * sep
	elif crate_spawned and crate_y <= 0.7 and gy < 1.1:
		if absf(nx - crate_x) < sep:
			if gx >= crate_x:
				crate_x = clampf(nx - sep, -9.2, 1.2)
				nx = crate_x + sep
			else:
				crate_x = clampf(nx + sep, -9.2, 1.2)
				nx = crate_x - sep

	var floor_y := _get_floor_y(nx, gy, true)
	gx = nx
	if ny <= floor_y and gvy <= 0.0 and floor_y > -50.0:
		if not g_ground and gvy < -4.0:
			girl.trigger_land_squash()
			_spawn_dust(gx, gy)
		gy = floor_y
		gvy = 0.0
		g_ground = true
	else:
		gy = ny
		g_ground = false

	if g_ground and absf(gvx) > 2.0 and randf() < 0.14:
		_spawn_dust(gx, gy)

	if gy < -6.5:
		gx = -7.2; gy = 0.5; gvx = 0.0; gvy = 0.0
		trolls += 1
		_update_active_ui()
		girl.trigger_surprised()
		girl.say("WHOOPS!", 1.3)
		_show_status("Fell into flat-earth space! (+1 Troll)", 1.8)


func _step_cat(dt: float) -> void:
	var r := 1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0
	var l := 1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0
	# Cat has NORMAL left-right controls! (Chaos when switching Tab!)
	var mv := (r - l) if active_idx == 1 else 0.0
	cvx = mv * CAT_SPEED - sin(world_angle) * 4.0

	c_coyote = 0.12 if c_ground else maxf(c_coyote - dt, 0.0)
	c_jump_buf = maxf(c_jump_buf - dt, 0.0)
	if c_jump_buf > 0.0 and c_coyote > 0.0:
		cvy = CAT_JUMP
		c_ground = false
		c_coyote = 0.0
		c_jump_buf = 0.0
		cat.trigger_jump_stretch()
		_spawn_dust(cx, cy)

	var in_updraft := fake_exit_triggered and cx >= -1.6 and cx <= 0.6 and cy < 4.5
	cvy -= (-16.0 if in_updraft else GRAVITY) * dt
	cvy = clampf(cvy, -20.0, 9.5)

	var nx := cx + cvx * dt
	var ny := cy + cvy * dt
	var floor_y := _get_floor_y(nx, cy, false)
	cx = nx
	if ny <= floor_y and cvy <= 0.0 and floor_y > -50.0:
		if not c_ground and cvy < -4.0:
			cat.trigger_land_squash()
			_spawn_dust(cx, cy)
		cy = floor_y
		cvy = 0.0
		c_ground = true
	else:
		cy = ny
		c_ground = false

	if c_ground and absf(cvx) > 2.0 and randf() < 0.14:
		_spawn_dust(cx, cy)

	if cy < -6.5:
		cx = -5.6; cy = 0.5; cvx = 0.0; cvy = 0.0
		trolls += 1
		_update_active_ui()
		cat.say("HISS!", 1.3)
		_show_status("Cat floated off the edge! (+1 Troll)", 1.8)


func _get_floor_y(x: float, cur_y: float, is_girl: bool) -> float:
	# Sky Shelf (-6.2..-1.6, y = 3.2)
	if x >= -6.2 and x <= -1.6 and cur_y >= 2.95:
		return 3.2
	# Left main plateau (-10.0..+2.0, y = 0)
	if x >= -10.0 and x <= 2.0:
		if is_girl and crate_spawned and crate_y <= 0.7 and absf(x - crate_x) < CRATE_HALF_W + 0.15 and cur_y >= 0.95:
			return 1.24
		return 0.0
	# Retractable chasm bridge (+2.0..+7.6)
	if x > 2.0 and x < 7.6 and bridge_progress >= 0.92:
		return 0.0
	# Far exit plateau (+7.6..+12.6)
	if x >= 7.6 and x <= 12.6:
		return 0.0
	return -99.0


func _step_crate(dt: float) -> void:
	if not crate_spawned:
		return
	if crate_y > 0.62:
		crate_vy -= GRAVITY * dt
		crate_y = maxf(crate_y + crate_vy * dt, 0.62)
		if crate_y == 0.62:
			shake_t = 0.14
			_spawn_dust(crate_x, 0.0)
	crate_mesh.position = Vector3(crate_x, crate_y, 0.0)


func _step_puzzles_and_trolls(dt: float) -> void:
	# Animate updraft rings
	if fake_exit_triggered:
		for i in range(updraft_rings.size()):
			var r: MeshInstance3D = updraft_rings[i]
			r.visible = true
			r.position.y = fmod(0.4 + i * 0.9 + elapsed * 2.2, 3.8)

	# Rage-Bait #1: Fake Exit Door at x = -0.5
	if not fake_exit_triggered:
		if (absf(gx - (-0.5)) < 1.15 and gy < 1.2) or (absf(cx - (-0.5)) < 1.15 and cy < 1.2):
			fake_exit_triggered = true
			fake_door_sp.visible = false
			trolls += 1
			_update_active_ui()
			shake_t = 0.22
			girl.trigger_surprised()
			girl.say("FAKE EXIT?!", 1.8)
			cat.say("Mrow!!", 1.5)
			_show_status("FAKE EXIT! Flat earth has no shortcuts! (Use updraft!)", 2.8)

	# Plate A (Sky Shelf x = -3.8, y = 3.2)
	var prev_a := plate_a_on
	plate_a_on = (absf(cx - (-3.8)) < 0.95 and absf(cy - 3.2) < 0.4) or (absf(gx - (-3.8)) < 0.95 and absf(gy - 3.2) < 0.4)
	if plate_a_on and not prev_a and not crate_spawned:
		crate_spawned = true
		crate_mesh.visible = true
		crate_x = -6.0
		crate_y = 5.5
		crate_vy = 0.0
		cat.trigger_happy()
		cat.say("Purr~!", 1.5)
		_show_status("Sky Plate A pressed! Crate dropped—put it on Blue Plate B!", 2.8)

	# Plate B (Lower deck x = -4.2, y = 0.0) -> needs crate OR girl
	var crate_on_b := crate_spawned and crate_y <= 0.7 and absf(crate_x - (-4.2)) < 0.95
	var girl_on_b := absf(gx - (-4.2)) < 0.85 and gy < 0.35
	plate_b_on = crate_on_b or girl_on_b

	plate_a_mesh.position.y = 3.22 if plate_a_on else 3.26
	plate_b_mesh.position.y = 0.02 if plate_b_on else 0.06

	# Lock switch Plate C (Far plateau x = +8.6)
	if not bridge_locked and ((absf(gx - 8.6) < 0.95 and gy < 0.4) or (absf(cx - 8.6) < 0.95 and cy < 0.4)):
		bridge_locked = true
		plate_c_mesh.position.y = 0.02
		target_angle = 0.0
		turbulence_t = 0.0
		girl.trigger_happy()
		girl.say("LOCKED!", 1.5)
		_show_status("Bridge locked! Bring the Cat over to the Exit!", 2.5)

	# Chasm bridge extension / retraction
	var want_bridge := bridge_locked or (plate_a_on and plate_b_on)
	if want_bridge:
		bridge_progress = minf(bridge_progress + dt * 3.5, 1.0)
	else:
		if bridge_progress > 0.2 and not bridge_trolled and (gx > 1.8 or cx > 1.8):
			bridge_trolled = true
			trolls += 1
			_update_active_ui()
			girl.say("HEY!!", 1.4)
			_show_status("BRIDGE RETRACTED! Keep BOTH plates held!", 2.4)
		bridge_progress = maxf(bridge_progress - dt * 5.0, 0.0)

	if bridge_progress > 0.02:
		bridge_mesh.visible = true
		bridge_mesh.scale.x = bridge_progress
		bridge_mesh.position.x = 2.0 + 2.8 * bridge_progress
		bridge_mat.albedo_color = Color("#7aff9c") if bridge_locked else (Color("#5ee8ff") if want_bridge else Color("#ff7070"))
	else:
		bridge_mesh.visible = false

	# Rage-Bait #3: Unexpected Flat-Earth Turbulence mid-bridge!
	if not bridge_locked and not turbulence_triggered and gx > 4.2 and gy >= -0.2:
		turbulence_triggered = true
		turbulence_t = 1.6
		trolls += 1
		_update_active_ui()
		girl.trigger_surprised()
		girl.say("WHOA!!", 1.4)
		_show_status("UNEXPECTED FLAT-EARTH TURBULENCE!!", 1.8)

	if turbulence_t > 0.0:
		turbulence_t -= dt
		target_angle = deg_to_rad(7.0 if sin(elapsed * 5.0) >= 0.0 else -7.0)
		if turbulence_t <= 0.0:
			target_angle = 0.0
	world_angle = lerpf(world_angle, target_angle, 1.0 - exp(-6.0 * dt))

	# Context prompt
	if active_idx == 0 and crate_spawned and crate_y <= 0.7 and absf(gx - crate_x) <= CRATE_HALF_W + GIRL_HALF_W + 0.35 and gy < 0.4:
		lbl_context.text = "Grabbing Box" if grabbing_crate else "Push / Hold [E] Grab"
	else:
		lbl_context.text = ""

	# Real Exit Door (x = +11.2): BOTH Girl & Cat required!
	if absf(gx - 11.2) < 1.1 and gy < 1.2:
		if absf(cx - 11.2) < 2.2 and cy < 1.5:
			won = true
			girl.trigger_happy()
			cat.trigger_happy()
			girl.say("WE MADE IT!", 4.0)
			cat.say("PURR!!", 4.0)
			_show_status("YOU SURVIVED FLAT EARTH TOGETHER!\nTrolls Survived: %d   •   [R] Replay" % trolls, 99.0)
		elif no_cat_boop_cd <= 0.0:
			no_cat_boop_cd = 1.5
			gvx = -6.0
			gvy = 5.0
			g_ground = false
			trolls += 1
			_update_active_ui()
			girl.trigger_surprised()
			girl.say("MY CAT!", 1.4)
			cat.say("MROW?!", 1.6)
			_show_status("NO CAT LEFT BEHIND! Bring your cat to the exit!", 2.2)


func _update_dust(dt: float) -> void:
	var keep: Array[Dictionary] = []
	for d: Dictionary in dust_puffs:
		d["life"] = float(d["life"]) - dt
		var m: MeshInstance3D = d["node"]
		if float(d["life"]) > 0.0:
			var a: float = clampf(float(d["life"]) / 0.3, 0.0, 1.0)
			var dm: StandardMaterial3D = d["mat"]
			dm.albedo_color.a = a * 0.65
			m.scale = Vector3.ONE * (1.0 + (1.0 - a) * 1.4)
			keep.append(d)
		else:
			m.queue_free()
	dust_puffs = keep


func _update_camera(dt: float) -> void:
	var target_pos: Vector3
	var target_look: Vector3
	if cam_wide or won:
		target_pos = Vector3(1.2, 6.8, 17.5)
		target_look = Vector3(1.2, 0.6, -0.3)
	else:
		var ax := gx if active_idx == 0 else cx
		var ay := gy if active_idx == 0 else cy
		target_pos = Vector3(ax * 0.85, maxf(ay * 0.6, -0.2) + 4.1, 8.2)
		target_look = Vector3(ax * 0.85, maxf(ay * 0.6, -0.2) + 0.85, -0.5)
	cam.position = cam.position.lerp(target_pos, 1.0 - exp(-5.5 * dt))
	cam_look = cam_look.lerp(target_look, 1.0 - exp(-6.5 * dt))
	cam.look_at(cam_look, Vector3.UP)
