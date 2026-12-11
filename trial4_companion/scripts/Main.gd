extends Node3D

const SLAB_DEPTH := 3.6
const GRAVITY := 22.0
const GIRL_SPEED := 6.6
const GIRL_JUMP := 9.0
const CAT_SPEED := 7.6
const CAT_JUMP := 10.6
const GIRL_HALF_W := 0.36
const CAT_HALF_W := 0.28
const ICE_HALF_W := 0.65

var tex_crate: Texture2D = preload("res://assets/sprites/crate.png")
var tex_gong: Texture2D = preload("res://assets/sprites/gong.png")
var tex_door: Texture2D = preload("res://assets/sprites/exit_door.png")
var tex_grass: Texture2D = preload("res://assets/sprites/grass_top.png")
var tex_dirt: Texture2D = preload("res://assets/sprites/dirt_side.png")
var tex_plank: Texture2D = preload("res://assets/sprites/plank.png")
var tex_water: Texture2D = preload("res://assets/sprites/water_tile.png")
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
var cx := -5.4
var cy := 0.0
var cvx := 0.0
var cvy := 0.0
var c_ground := true
var c_coyote := 0.0
var c_jump_buf := 0.0
var cat_loaf := false

# Gong & Water->Fire & Ice->Obsidian state
var gong_dir := 0 # 0 = level, -1 = lean RIGHT (-9 deg), +1 = lean LEFT (+9 deg)
var gong_ring_t := 0.0
var gong_ring_mesh: MeshInstance3D

var gate_open := false
var gate_mesh: MeshInstance3D
var basin_water_mesh: MeshInstance3D
var basin_level := 1.0
var fire_flow_x := -8.5
var fire_stream_mesh: MeshInstance3D
var fire_pit_mesh: MeshInstance3D
var fire_pit_h := 0.0
var fire_revealed := false
var fire_bounce_cd := 0.0

var ice_mesh: MeshInstance3D
var ice_x := -1.8
var ice_y := 0.65
var ice_vx := 0.0
var ice_vy := 0.0
var ice_in_chasm := false
var grabbing_ice := false
var grab_side := 1.0

var obsidian_bridge_mesh: MeshInstance3D
var obsidian_ready := false

# Cat Loaf Seesaw Ramp (+6.5..+10.5, pivot +8.5) -> Exit Plateau (+10.5..+14.8, y = 2.4)
var ramp_pivot: Node3D
var ramp_angle := 0.32 # tilted DOWN on right (+Z rot lifts left, lowers right)
var ramp_locked := false
var lock_switch_mesh: MeshInstance3D
var cat_pad_mesh: MeshInstance3D

# Shy Exit Door on Exit Plateau (+10.5..+14.8, y = 2.4)
var door_sp: Sprite3D
var door_x := 12.6
var door_charmed := false
var door_scared_cd := 0.0

var fx_particles: Array[Dictionary] = []


func _ready() -> void:
	_setup_env_and_lights()
	_build_cosmos_and_base()
	_build_world_geometry()
	_build_actors()
	_build_camera()
	_build_hud()
	_reset_level()

	if "--test-boot" in OS.get_cmdline_user_args():
		for i in range(15):
			_process(0.016)
		active_idx = 1
		cat.set_loaf(true)
		for i in range(15):
			_process(0.016)
		print("TRIAL4_ALCHEMY_LOAF_OK")
		get_tree().quit()


func _mat(col: Color, rough: float = 0.88, emissive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if emissive:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.6
	return m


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
	env.glow_enabled = true
	env.glow_intensity = 0.45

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
		var x: float = fmod(i * 7.31, 48.0) - 24.0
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
		rng.seed = int(absf(cx_s) * 97.0) + 23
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
	# Left Deck (-11.5..+1.5, y = 0)
	_add_slab(-11.5, 1.5, 0.0, 1.1, true)
	# Chasm pit bottom (+1.5..+6.5, y = -2.2)
	_add_slab(1.5, 6.5, -2.2, 0.85, false)
	# Mid landing pad after chasm (+6.5..+7.6, y = 0)
	_add_slab(6.5, 7.6, 0.0, 1.1, false)
	# High Exit Plateau (+10.5..+14.8, y = 2.4)
	_add_slab(10.5, 14.8, 2.4, 3.5, true)

	# Left Water Basin back wall & water & gate
	var bwall := MeshInstance3D.new()
	var bwbox := BoxMesh.new()
	bwbox.size = Vector3(0.45, 2.1, SLAB_DEPTH)
	bwall.mesh = bwbox
	bwall.material_override = _pixel_mat(tex_stone_tile, Vector3(1, 2, 1))
	bwall.position = Vector3(-11.3, 1.05, 0.0)
	stage_root.add_child(bwall)

	basin_water_mesh = MeshInstance3D.new()
	var bwm := BoxMesh.new()
	bwm.size = Vector3(2.6, 1.75, SLAB_DEPTH - 0.35)
	basin_water_mesh.mesh = bwm
	basin_water_mesh.material_override = _pixel_mat(tex_water, Vector3(2, 1.5, 1), Color.WHITE, true)
	basin_water_mesh.position = Vector3(-9.8, 0.875, 0.0)
	stage_root.add_child(basin_water_mesh)

	gate_mesh = MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.32, 1.9, SLAB_DEPTH - 0.25)
	gate_mesh.mesh = gm
	gate_mesh.material_override = _pixel_mat(tex_plank, Vector3(1, 2, 1))
	gate_mesh.position = Vector3(-8.4, 0.95, 0.0)
	stage_root.add_child(gate_mesh)

	# Toggle Gong at x = -5.8
	var gong_sp := Sprite3D.new()
	gong_sp.texture = tex_gong
	gong_sp.pixel_size = 0.062
	gong_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	gong_sp.shaded = true
	gong_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	gong_sp.position = Vector3(-5.8, 16.0 * gong_sp.pixel_size, -0.5)
	stage_root.add_child(gong_sp)

	gong_ring_mesh = MeshInstance3D.new()
	var gtm := TorusMesh.new()
	gtm.inner_radius = 0.8
	gtm.outer_radius = 0.95
	gong_ring_mesh.mesh = gtm
	gong_ring_mesh.material_override = _mat(Color("#ffe082"), 0.3, true)
	gong_ring_mesh.rotation.x = PI * 0.5
	gong_ring_mesh.position = Vector3(-5.8, 1.0, -0.5)
	gong_ring_mesh.visible = false
	stage_root.add_child(gong_ring_mesh)

	# Fire River & Fire Chasm (when water pours out, it ignites into FIRE!)
	var fire_mat := _mat(Color("#ff5b1f"), 0.3, true)
	fire_stream_mesh = MeshInstance3D.new()
	fire_stream_mesh.mesh = BoxMesh.new()
	fire_stream_mesh.material_override = fire_mat
	fire_stream_mesh.visible = false
	stage_root.add_child(fire_stream_mesh)

	fire_pit_mesh = MeshInstance3D.new()
	var fpm := BoxMesh.new()
	fpm.size = Vector3(4.96, 1.0, SLAB_DEPTH - 0.15)
	fire_pit_mesh.mesh = fpm
	fire_pit_mesh.material_override = fire_mat
	fire_pit_mesh.visible = false
	stage_root.add_child(fire_pit_mesh)

	# Giant Ice Block (slides with real static/kinetic friction into Fire Chasm -> Obsidian Bridge!)
	ice_mesh = MeshInstance3D.new()
	var icem := BoxMesh.new()
	icem.size = Vector3(1.3, 1.3, 1.45)
	ice_mesh.mesh = icem
	var ice_mat := StandardMaterial3D.new()
	ice_mat.albedo_color = Color("#8ee8ff", 0.9)
	ice_mat.roughness = 0.12
	ice_mat.metallic = 0.1
	ice_mat.emission_enabled = true
	ice_mat.emission = Color("#3ec4ff")
	ice_mat.emission_energy_multiplier = 0.45
	ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice_mesh.material_override = ice_mat
	stage_root.add_child(ice_mesh)

	# Obsidian Bridge (appears when Ice + Fire collide in chasm!)
	obsidian_bridge_mesh = MeshInstance3D.new()
	var obm := BoxMesh.new()
	obm.size = Vector3(5.05, 0.45, SLAB_DEPTH - 0.1)
	obsidian_bridge_mesh.mesh = obm
	obsidian_bridge_mesh.material_override = _mat(Color("#2a1e38"), 0.35, false)
	obsidian_bridge_mesh.position = Vector3(4.0, -0.22, 0.0)
	obsidian_bridge_mesh.visible = false
	stage_root.add_child(obsidian_bridge_mesh)

	# Cat Loaf Seesaw Ramp (+6.5..+10.5, pivoted at +8.5, y = 1.2)
	ramp_pivot = Node3D.new()
	ramp_pivot.position = Vector3(8.5, 1.15, 0.0)
	stage_root.add_child(ramp_pivot)

	var ramp_plank := MeshInstance3D.new()
	var rpm := BoxMesh.new()
	rpm.size = Vector3(4.2, 0.24, 2.4)
	ramp_plank.mesh = rpm
	ramp_plank.material_override = _pixel_mat(tex_plank, Vector3(3, 1, 1))
	ramp_pivot.add_child(ramp_plank)

	cat_pad_mesh = MeshInstance3D.new()
	var cpm := BoxMesh.new()
	cpm.size = Vector3(1.1, 0.12, 1.6)
	cat_pad_mesh.mesh = cpm
	cat_pad_mesh.material_override = _mat(Color("#ffaa3b"), 0.5, true)
	cat_pad_mesh.position = Vector3(-1.4, 0.16, 0.0)
	ramp_pivot.add_child(cat_pad_mesh)

	# Ramp Lock Switch on Exit Plateau (x = +11.0, y = 2.4)
	lock_switch_mesh = MeshInstance3D.new()
	var lsm := BoxMesh.new()
	lsm.size = Vector3(1.1, 0.14, 1.6)
	lock_switch_mesh.mesh = lsm
	lock_switch_mesh.material_override = _mat(Color("#6eff89"), 0.4, true)
	lock_switch_mesh.position = Vector3(11.0, 2.46, 0.0)
	stage_root.add_child(lock_switch_mesh)

	# Shy Exit Door on Exit Plateau (starts at x = 12.6, y = 2.4)
	door_sp = Sprite3D.new()
	door_sp.texture = tex_door
	door_sp.pixel_size = 0.065
	door_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	door_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	door_sp.position = Vector3(door_x, 2.4 + 18.0 * door_sp.pixel_size, -0.3)
	stage_root.add_child(door_sp)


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

	lbl_title = _make_label(Vector2(20, 14), Vector2(540, 32), 20, Color("#fbf3e4"), canvas)
	lbl_title.text = "Flat Earth Lies To You (Girl & Cat)"

	lbl_trolls = _make_label(Vector2(980, 14), Vector2(280, 28), 16, Color("#ff9e9e"), canvas)
	lbl_trolls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	lbl_active = _make_label(Vector2(280, 44), Vector2(720, 28), 16, Color("#5ce6ff"), canvas)
	lbl_active.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_status = _make_label(Vector2(160, 88), Vector2(960, 72), 22, Color.WHITE, canvas)
	lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_hint = _make_label(Vector2(40, 676), Vector2(1200, 28), 15, Color("#e8effa"), canvas)
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_hint.text = "Tab/Q: Switch Girl ↔ Cat   •   Move: A/D   •   Jump: Space/W   •   Action (Gong/Gate/Loaf/Purr): E or Click   •   Cam: C   •   Reset: R"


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
	gong_dir = 0
	gong_ring_t = 0.0
	gong_ring_mesh.visible = false
	active_idx = 0

	gx = -7.0; gy = 0.0; gvx = 0.0; gvy = 0.0; g_ground = true
	cx = -4.2; cy = 0.0; cvx = 0.0; cvy = 0.0; c_ground = true
	cat_loaf = false
	cat.set_loaf(false)

	gate_open = false
	gate_mesh.visible = true
	basin_level = 1.0
	basin_water_mesh.visible = true
	basin_water_mesh.scale.y = 1.0
	basin_water_mesh.position.y = 0.875
	fire_flow_x = -8.5
	fire_stream_mesh.visible = false
	fire_pit_mesh.visible = false
	fire_pit_h = 0.0
	fire_revealed = false

	ice_x = -1.8; ice_y = 0.65; ice_vx = 0.0; ice_vy = 0.0
	ice_in_chasm = false
	grabbing_ice = false
	ice_mesh.visible = true
	ice_mesh.position = Vector3(ice_x, ice_y, 0.0)

	obsidian_ready = false
	obsidian_bridge_mesh.visible = false

	ramp_angle = 0.34
	ramp_pivot.rotation.z = ramp_angle
	ramp_locked = false
	lock_switch_mesh.position.y = 2.46

	door_x = 12.6
	door_charmed = false
	door_sp.position = Vector3(door_x, 2.4 + 18.0 * door_sp.pixel_size, -0.3)

	lbl_status.text = ""
	status_t = 0.0
	_update_active_ui()
	cam_look = Vector3(gx, 0.8, -0.4)
	cam.position = Vector3(gx, 4.4, 8.8)
	cam.look_at(cam_look, Vector3.UP)


func _update_active_ui() -> void:
	girl.set_active(active_idx == 0)
	cat.set_active(active_idx == 1)
	if active_idx == 0:
		lbl_active.text = "ACTIVE: GIRL (Mirrored A/D  •  2kg)"
		lbl_active.add_theme_color_override("font_color", Color("#5ce6ff"))
	else:
		var w_str := "5.0kg LOAF" if cat_loaf else "0.5kg"
		lbl_active.text = "ACTIVE: CAT (Normal A/D  •  %s  •  E: Loaf/Purr)" % w_str
		lbl_active.add_theme_color_override("font_color", Color("#ffbe5c"))
	lbl_trolls.text = "Flat-Earth Surprises: %d" % trolls


func _show_status(msg: String, dur: float = 2.4) -> void:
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
					if cat_loaf:
						cat_loaf = false
						cat.set_loaf(false)
						_update_active_ui()
					c_jump_buf = 0.13
			KEY_C:
				cam_wide = not cam_wide
			KEY_R:
				_reset_level()
			KEY_E:
				_trigger_action()

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_trigger_action()


func _trigger_action() -> void:
	if won:
		return

	if active_idx == 1:
		# Cat action: charm shy door OR toggle 5kg LOAF MODE!
		if absf(cx - door_x) < 2.2 and cy > 2.0 and not door_charmed:
			door_charmed = true
			cat.trigger_happy()
			cat.say("Purr~ ♥", 2.0)
			_spawn_fx(Vector3(door_x, 3.6, 0.3), Color("#ff7ab8"), 18)
			_show_status("Door fell in love with the Kitty! ♥", 2.2)
		elif absf(cx - (-5.8)) < 1.6 and cy < 1.2:
			_ring_gong()
		else:
			cat_loaf = not cat_loaf
			cat.set_loaf(cat_loaf)
			_update_active_ui()
			if cat_loaf:
				shake_t = 0.1
				_spawn_fx(Vector3(cx, cy + 0.1, 0.3), Color("#ffcf87"), 8)
		return

	# Girl action: break water gate OR ring toggle gong!
	if not gate_open and absf(gx - (-8.4)) < 1.8 and gy < 1.5:
		gate_open = true
		gate_mesh.visible = false
		shake_t = 0.2
		_spawn_fx(Vector3(-8.4, 0.9, 0.2), Color("#ff7029"), 18)
		girl.trigger_surprised()
		if gong_dir != -1:
			_show_status("Gate open! Tilt world RIGHT via Gong to pour!", 2.4)
	elif absf(gx - (-5.8)) < 1.7 and gy < 1.2:
		_ring_gong()


func _ring_gong() -> void:
	gong_dir = -1 if gong_dir != -1 else 1
	target_angle = deg_to_rad(-9.0 if gong_dir == -1 else 9.0)
	gong_ring_t = 1.0
	shake_t = 0.22
	var dir_txt := "RIGHT" if gong_dir == -1 else "LEFT"
	_show_status("Gong! Flat earth tilts %s!" % dir_txt, 1.8)


func _spawn_fx(pos: Vector3, col: Color, count: int) -> void:
	for _i in range(count):
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.1
		sm.height = 0.2
		m.mesh = sm
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = col
		pmat.emission_enabled = true
		pmat.emission = col
		pmat.emission_energy_multiplier = 1.2
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = pmat
		m.position = pos
		world_pivot.add_child(m)
		fx_particles.append({
			"node": m,
			"mat": pmat,
			"vx": randf_range(-3.0, 3.0),
			"vy": randf_range(1.5, 5.2),
			"life": randf_range(0.3, 0.65),
		})


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	elapsed += dt

	if status_t > 0.0:
		status_t -= dt
		if status_t <= 0.0 and not won:
			lbl_status.text = ""
	if fire_bounce_cd > 0.0:
		fire_bounce_cd -= dt
	if door_scared_cd > 0.0:
		door_scared_cd -= dt

	if shake_t > 0.0:
		shake_t -= dt
		cam.h_offset = randf_range(-0.12, 0.12)
		cam.v_offset = randf_range(-0.12, 0.12)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0

	if gong_ring_t > 0.0:
		gong_ring_t = maxf(gong_ring_t - dt * 1.5, 0.0)
		gong_ring_mesh.visible = gong_ring_t > 0.0
		var sc: float = 0.5 + (1.0 - gong_ring_t) * 2.5
		gong_ring_mesh.scale = Vector3(sc, 1.0, sc)

	world_angle = lerpf(world_angle, target_angle, 1.0 - exp(-4.5 * dt))
	world_pivot.rotation.z = world_angle

	if not won:
		_step_water_to_fire(dt)
		_step_ice_physics(dt)
		_step_girl(dt)
		_step_cat(dt)
		_step_ramp_and_door(dt)

	_update_fx(dt)
	girl.position = Vector3(gx, gy, 0.35)
	cat.position = Vector3(cx, cy, 0.55)

	girl.update_life(dt, gvx, clampf(absf(gvx) / GIRL_SPEED, 0.0, 1.0), g_ground)
	cat.update_life(dt, cvx, clampf(absf(cvx) / CAT_SPEED, 0.0, 1.0), c_ground, gx)
	_update_camera(dt)


func _step_water_to_fire(dt: float) -> void:
	if not gate_open or obsidian_ready:
		return

	# Only pours RIGHT when world leans RIGHT (world_angle < -0.04)
	if world_angle < -0.04 and basin_level > 0.01:
		basin_level = maxf(basin_level - dt * 0.45, 0.0)
		basin_water_mesh.scale.y = maxf(basin_level, 0.01)
		basin_water_mesh.position.y = 0.875 * basin_level
		basin_water_mesh.visible = basin_level > 0.02

		if not fire_revealed:
			fire_revealed = true
			trolls += 1
			_update_active_ui()
			girl.trigger_surprised()
			girl.say("FIRE WATER?!", 1.8)
			_show_status("WAIT... WATER TURNS TO FIRE ON FLAT EARTH?!", 2.8)

		fire_flow_x = minf(fire_flow_x + 12.5 * dt, 1.6)
		var sw: float = fire_flow_x - (-8.5)
		if sw > 0.1:
			fire_stream_mesh.visible = true
			fire_stream_mesh.scale = Vector3(sw, 0.28, SLAB_DEPTH - 0.6)
			fire_stream_mesh.position = Vector3(-8.5 + sw * 0.5, 0.14, 0.0)

		if fire_flow_x >= 1.5:
			fire_pit_h = minf(fire_pit_h + 2.2 * dt, 2.05)
			fire_pit_mesh.visible = true
			fire_pit_mesh.scale.y = fire_pit_h
			fire_pit_mesh.position = Vector3(4.0, -2.2 + fire_pit_h * 0.5, 0.0)
	else:
		fire_stream_mesh.visible = false

	# Hot fire bounce if Girl or Cat steps on the Fire Stream!
	if fire_stream_mesh.visible and fire_bounce_cd <= 0.0:
		if gx >= -8.5 and gx <= fire_flow_x and gy < 0.35:
			fire_bounce_cd = 0.5
			gvy = 7.8
			g_ground = false
			girl.trigger_surprised()
			girl.say("HOT HOT!!", 1.2)
		if cx >= -8.5 and cx <= fire_flow_x and cy < 0.35:
			fire_bounce_cd = 0.5
			cvy = 8.4
			c_ground = false
			cat.say("HISS!!", 1.2)

	if fire_pit_h > 0.35 and fire_bounce_cd <= 0.0:
		if gx > 1.5 and gx < 6.5 and gy <= -2.2 + fire_pit_h + 0.2:
			fire_bounce_cd = 0.55
			gvy = 10.2
			gvx = -3.5
			g_ground = false
			girl.trigger_surprised()
			girl.say("MY SNEAKERS!!", 1.4)
		if cx > 1.5 and cx < 6.5 and cy <= -2.2 + fire_pit_h + 0.2:
			fire_bounce_cd = 0.55
			cvy = 10.8
			cvx = -3.5
			c_ground = false
			cat.say("MEOWCH!!", 1.4)


func _step_ice_physics(dt: float) -> void:
	if obsidian_ready:
		return

	if not ice_in_chasm:
		# REAL static + kinetic friction slope physics on tilting flat-earth slab!
		var slope_sin := -sin(world_angle) # positive when world leans RIGHT (-angle)
		var mu_static := 0.085 # resists tiny tilts < ~4.9 deg
		var mu_kinetic := 0.032
		if not grabbing_ice:
			if absf(ice_vx) > 0.05 or absf(slope_sin) > mu_static:
				var acc := slope_sin * GRAVITY * 1.45
				var fric_dir := signf(ice_vx) if absf(ice_vx) > 0.05 else signf(slope_sin)
				acc -= fric_dir * mu_kinetic * GRAVITY * cos(world_angle)
				ice_vx += acc * dt
				ice_vx *= exp(-0.85 * dt)
				if absf(slope_sin) <= mu_static and absf(ice_vx) < 0.12:
					ice_vx = 0.0
			ice_x += ice_vx * dt

		if ice_x < -8.0:
			ice_x = -8.0
			ice_vx = 0.0
		if ice_x > 1.35:
			ice_in_chasm = true
			grabbing_ice = false
		elif randf() < 0.35 and absf(ice_vx) > 1.2:
			_spawn_fx(Vector3(ice_x, 0.1, 0.4), Color("#baf2ff"), 1)
	else:
		# Fall down into chasm
		ice_vy -= GRAVITY * dt
		ice_y += ice_vy * dt
		ice_x = clampf(ice_x + ice_vx * 0.4 * dt, 2.2, 5.8)
		if ice_y <= -1.55:
			ice_y = -1.55
			ice_vy = 0.0
			ice_vx = 0.0

	ice_mesh.position = Vector3(ice_x, ice_y, 0.0)

	# ICE + FIRE = SOLID OBSIDIAN BRIDGE!
	if ice_in_chasm and fire_pit_h > 0.35 and not obsidian_ready:
		obsidian_ready = true
		ice_mesh.visible = false
		fire_pit_mesh.visible = false
		fire_stream_mesh.visible = false
		obsidian_bridge_mesh.visible = true
		target_angle = 0.0
		gong_dir = 0
		shake_t = 0.25
		_spawn_fx(Vector3(4.0, 0.2, 0.3), Color("#e6f7ff"), 24)
		_spawn_fx(Vector3(4.0, 0.2, -0.3), Color("#b47aff"), 16)
		girl.trigger_happy()
		girl.say("OBSIDIAN!!", 1.8)
		_show_status("ICE + FIRE = SOLID OBSIDIAN BRIDGE!", 2.8)


func _step_girl(dt: float) -> void:
	var r := 1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0
	var l := 1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0
	var mv := (r - l) * -1.0 if active_idx == 0 else 0.0 # Girl MIRRORED A/D!

	var hold_grab := (active_idx == 0) and (Input.is_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	var sep := ICE_HALF_W + GIRL_HALF_W
	if not ice_in_chasm and g_ground and gy < 0.35 and hold_grab and absf(gx - ice_x) <= sep + 0.4:
		if not grabbing_ice:
			grabbing_ice = true
			grab_side = 1.0 if gx >= ice_x else -1.0
	else:
		grabbing_ice = false

	var spd := 3.8 if grabbing_ice else GIRL_SPEED
	# Realistic slope pull on steep tilt
	var slope_pull := (-sin(world_angle) * 6.5) if absf(world_angle) > 0.08 else 0.0
	gvx = mv * spd + slope_pull

	g_coyote = 0.11 if g_ground else maxf(g_coyote - dt, 0.0)
	g_jump_buf = maxf(g_jump_buf - dt, 0.0)
	if g_jump_buf > 0.0 and g_coyote > 0.0 and not grabbing_ice:
		gvy = GIRL_JUMP
		g_ground = false
		g_coyote = 0.0
		g_jump_buf = 0.0
		girl.trigger_jump_stretch()
		_spawn_fx(Vector3(gx, gy + 0.1, 0.3), Color("#d0dce6"), 4)

	gvy -= GRAVITY * dt
	var nx := gx + gvx * dt
	var ny := gy + gvy * dt

	if grabbing_ice:
		ice_x = clampf(nx - grab_side * sep, -8.0, 1.5)
		ice_vx = gvx
		nx = ice_x + grab_side * sep
	elif not ice_in_chasm and gy < 1.15 and absf(nx - ice_x) < sep:
		if gx >= ice_x:
			ice_x = clampf(nx - sep, -8.0, 1.5)
			ice_vx = minf(gvx, -1.2)
			nx = ice_x + sep
		else:
			ice_x = clampf(nx + sep, -8.0, 1.5)
			ice_vx = maxf(gvx, 1.2)
			nx = ice_x - sep

	# Solid wall against Exit Plateau (+10.5, y = 2.4)
	if nx > 10.5 - GIRL_HALF_W and gy < 2.05 and gx <= 10.5 - GIRL_HALF_W:
		nx = 10.5 - GIRL_HALF_W

	var floor_y := _get_floor_y(nx, gy, true)
	gx = nx
	if ny <= floor_y and gvy <= 0.0 and floor_y > -50.0:
		if not g_ground and gvy < -4.0:
			girl.trigger_land_squash()
			_spawn_fx(Vector3(gx, floor_y + 0.1, 0.3), Color("#d0dce6"), 5)
		gy = floor_y
		gvy = 0.0
		g_ground = true
	else:
		gy = ny
		g_ground = false

	# Flat-Earth Edge Wrap on far-left (-11.5) -> drops out of sky above Gong!
	if gx < -11.6 or gy < -6.5:
		if gx < -11.6:
			gx = -5.8; gy = 5.4; gvx = 0.0; gvy = -1.0
			trolls += 1
			_update_active_ui()
			girl.trigger_surprised()
			girl.say("EDGE WRAP?!", 1.5)
			_show_status("FLAT-EARTH EDGE WRAP!", 1.8)
		else:
			gx = -7.0; gy = 1.0; gvx = 0.0; gvy = 0.0
			trolls += 1
			_update_active_ui()
			_show_status("Respawned! (+1 Surprise)", 1.6)


func _step_cat(dt: float) -> void:
	var r := 1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0
	var l := 1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0
	var mv := (r - l) if active_idx == 1 else 0.0 # Cat NORMAL A/D!

	if absf(mv) > 0.1 and cat_loaf:
		cat_loaf = false
		cat.set_loaf(false)
		_update_active_ui()

	cvx = mv * CAT_SPEED - (sin(world_angle) * 5.0 if not cat_loaf else 0.0)

	c_coyote = 0.12 if c_ground else maxf(c_coyote - dt, 0.0)
	c_jump_buf = maxf(c_jump_buf - dt, 0.0)
	if c_jump_buf > 0.0 and c_coyote > 0.0:
		cvy = CAT_JUMP
		c_ground = false
		c_coyote = 0.0
		c_jump_buf = 0.0
		cat.trigger_jump_stretch()
		_spawn_fx(Vector3(cx, cy + 0.1, 0.4), Color("#ffe0b2"), 4)

	cvy -= GRAVITY * dt
	var nx := cx + cvx * dt
	var ny := cy + cvy * dt

	if nx > 10.5 - CAT_HALF_W and cy < 2.05 and cx <= 10.5 - CAT_HALF_W:
		nx = 10.5 - CAT_HALF_W

	var floor_y := _get_floor_y(nx, cy, false)
	cx = nx
	if ny <= floor_y and cvy <= 0.0 and floor_y > -50.0:
		if not c_ground and cvy < -4.0:
			cat.trigger_land_squash()
			_spawn_fx(Vector3(cx, floor_y + 0.1, 0.4), Color("#ffe0b2"), 4)
		cy = floor_y
		cvy = 0.0
		c_ground = true
	else:
		cy = ny
		c_ground = false

	if cx < -11.6 or cy < -6.5:
		cx = -5.4; cy = 1.5; cvx = 0.0; cvy = 0.0
		trolls += 1
		_update_active_ui()
		cat.say("MROW!", 1.3)


func _get_floor_y(x: float, cur_y: float, is_girl: bool) -> float:
	if x >= -11.5 and x <= 1.5:
		if is_girl and not ice_in_chasm and absf(x - ice_x) < ICE_HALF_W + 0.15 and cur_y >= 1.0:
			return 1.3
		return 0.0
	if x > 1.5 and x < 6.5:
		if obsidian_ready:
			return 0.0
		return -2.2
	if x >= 6.5 and x <= 7.6:
		return 0.0
	# Seesaw Ramp (+6.5..+10.5, pivot +8.5 at y=1.15)
	if x > 6.45 and x < 10.55:
		var ramp_y := 1.15 + (x - 8.5) * tan(ramp_angle) + 0.12
		if cur_y >= ramp_y - 0.85:
			return ramp_y
	# High Exit Plateau (+10.5..+14.8, y = 2.4)
	if x >= 10.5 and x <= 14.8:
		return 2.4
	return -99.0


func _step_ramp_and_door(dt: float) -> void:
	# Cat Loaf Weight on Ramp Left Pad (+6.6..+7.7) tilts right end UP to y = 2.4!
	var cat_on_pad := cx >= 6.5 and cx <= 7.8 and cy >= 0.0 and cy <= 1.5
	var cat_weight := 5.0 if (cat_on_pad and cat_loaf) else (0.5 if cat_on_pad else 0.0)
	var girl_on_pad := gx >= 6.5 and gx <= 7.8 and gy >= 0.0 and gy <= 1.5
	var total_left_w := cat_weight + (2.0 if girl_on_pad else 0.0)

	if not ramp_locked and absf(gx - 11.0) < 0.9 and absf(gy - 2.4) < 0.4:
		ramp_locked = true
		lock_switch_mesh.position.y = 2.41
		girl.trigger_happy()
		girl.say("RAMP LOCKED!", 1.5)
		_show_status("Ramp locked! Bring the Cat up to the Exit Door!", 2.5)

	var target_ramp_angle := 0.56 if (ramp_locked or total_left_w >= 4.0) else -0.35
	ramp_angle = lerpf(ramp_angle, target_ramp_angle, 1.0 - exp(-6.0 * dt))
	ramp_pivot.rotation.z = ramp_angle

	# Shy Exit Door: runs away from Girl unless Cat charms it!
	if not door_charmed and gy >= 2.1 and gx > 10.8 and absf(gx - door_x) < 1.8:
		if door_scared_cd <= 0.0:
			door_scared_cd = 1.1
			trolls += 1
			_update_active_ui()
			girl.trigger_surprised()
			girl.say("HEY STOP!", 1.3)
			_show_status("SHY EXIT DOOR IS SCARED OF HUMANS! Send the Cat!", 2.4)
		door_x = 14.1 if door_x < 13.3 else 11.4

	door_sp.position.x = lerpf(door_sp.position.x, door_x, 1.0 - exp(-9.0 * dt))

	# Context prompts
	if active_idx == 0:
		if not gate_open and absf(gx - (-8.4)) < 1.8:
			lbl_context.text = "[E / Click] Break Gate"
		elif absf(gx - (-5.8)) < 1.7:
			lbl_context.text = "[E / Click] Tilt Gong"
		elif not ice_in_chasm and absf(gx - ice_x) <= ICE_HALF_W + GIRL_HALF_W + 0.35:
			lbl_context.text = "Grabbing Ice" if grabbing_ice else "Push / Hold [E] Grab"
		else:
			lbl_context.text = ""
	else:
		lbl_context.text = ""

	# Win condition: Door charmed by Cat + both Girl & Cat at Door!
	if door_charmed and absf(gx - door_sp.position.x) < 1.2 and gy >= 2.1 and absf(cx - door_sp.position.x) < 1.8 and cy >= 2.1:
		won = true
		girl.trigger_happy()
		cat.trigger_happy()
		girl.say("WE BEAT IT!!", 4.0)
		cat.say("PURR!! ♥", 4.0)
		_spawn_fx(Vector3(door_sp.position.x, 3.8, 0.3), Color("#ffe566"), 28)
		_show_status("FLAT EARTH CONQUERED TOGETHER!\nSurprises Survived: %d   •   [R] Replay" % trolls, 99.0)


func _update_fx(dt: float) -> void:
	var keep: Array[Dictionary] = []
	for p: Dictionary in fx_particles:
		p["life"] = float(p["life"]) - dt
		var m: MeshInstance3D = p["node"]
		if float(p["life"]) > 0.0:
			p["vy"] = float(p["vy"]) - 12.0 * dt
			m.position.x += float(p["vx"]) * dt
			m.position.y += float(p["vy"]) * dt
			var pm: StandardMaterial3D = p["mat"]
			pm.albedo_color.a = clampf(float(p["life"]) / 0.5, 0.0, 1.0)
			keep.append(p)
		else:
			m.queue_free()
	fx_particles = keep


func _update_camera(dt: float) -> void:
	var target_pos: Vector3
	var target_look: Vector3
	if cam_wide or won:
		target_pos = Vector3(1.6, 7.2, 18.2)
		target_look = Vector3(1.6, 0.6, -0.3)
	else:
		var ax := gx if active_idx == 0 else cx
		var ay := gy if active_idx == 0 else cy
		target_pos = Vector3(ax * 0.85, maxf(ay * 0.65, -0.2) + 4.3, 8.6)
		target_look = Vector3(ax * 0.85, maxf(ay * 0.65, -0.2) + 0.9, -0.5)
	cam.position = cam.position.lerp(target_pos, 1.0 - exp(-5.5 * dt))
	cam_look = cam_look.lerp(target_look, 1.0 - exp(-6.5 * dt))
	cam.look_at(cam_look, Vector3.UP)
