extends Node3D

const GRAVITY := 22.0
const GIRL_SPEED := 6.6
const GIRL_JUMP := 9.0
const CAT_SPEED := 7.6
const CAT_JUMP := 10.6
const GIRL_HALF_W := 0.36
const CAT_HALF_W := 0.28
const ICE_HALF_W := 0.65

var tex_gong: Texture2D = preload("res://assets/sprites/gong.png")
var tex_door: Texture2D = preload("res://assets/sprites/exit_door.png")
var tex_plank: Texture2D = preload("res://assets/sprites/plank.png")
var tex_water: Texture2D = preload("res://assets/sprites/water_tile.png")

var cam: Camera3D
var world_base: Node3D
var world_pivot: Node3D
var stage_root: Node3D
var girl: LivelyBot
var cat: LivelyCat

var sun_orb: MeshInstance3D
var moon_orb: MeshInstance3D
var waterfall_right: MeshInstance3D
var waterfall_left: MeshInstance3D

var lbl_title: Label
var lbl_chain: Label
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

# SMALL BEGINNINGS: Tiny Pebble -> Domino Chain -> Planet Tilt -> Fire Ocean -> Obsidian -> Loaf!
var pebble_mesh: MeshInstance3D
var pebble_x := -4.3
var pebble_vx := 0.0
var pebble_nudged := false
var trigger_stone_hit := false

var gong_dir := 0
var gong_ring_t := 0.0
var gong_ring_mesh: MeshInstance3D

var gate_open := false
var gate_mesh: MeshInstance3D
var basin_water_mesh: MeshInstance3D
var basin_level := 1.0
var fire_flow_x := -8.6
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

# Cat Loaf Seesaw Ramp (+6.5..+10.5, pivot +8.5) -> Sun-Peak Plateau (+10.5..+14.8, y = 2.4)
var ramp_pivot: Node3D
var ramp_angle := -0.34
var ramp_locked := false
var lock_switch_mesh: MeshInstance3D

var door_sp: Sprite3D
var door_x := 12.6
var door_charmed := false
var door_scared_cd := 0.0

var fx_particles: Array[Dictionary] = []


func _ready() -> void:
	_setup_env_and_lights()
	_build_cosmos_and_base()
	_build_sculpted_flat_earth()
	_build_actors()
	_build_camera()
	_build_hud()
	_reset_level()

	if "--test-boot" in OS.get_cmdline_user_args():
		for i in range(15):
			_process(0.016)
		active_idx = 1
		pebble_nudged = true
		cat.set_loaf(true)
		for i in range(25):
			_process(0.016)
		print("TRIAL4_SMALL_BEGINNINGS_OK")
		get_tree().quit()


func _mat(col: Color, rough: float = 0.88, emissive: bool = false, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	if emissive:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.5
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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
	ALBEDO = vec3(0.32, 0.82, 0.38);
	ROUGHNESS = 0.82;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	return sm


func _setup_env_and_lights() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#091124")
	sky_mat.sky_horizon_color = Color("#1e365e")
	sky_mat.ground_bottom_color = Color("#050914")
	sky_mat.ground_horizon_color = Color("#142544")

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9fbce0")
	env.ambient_light_energy = 0.56
	env.fog_enabled = true
	env.fog_light_color = Color("#16284a")
	env.fog_density = 0.008
	env.glow_enabled = true
	env.glow_intensity = 0.45

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3(8, 16, 12), Vector3.ZERO, Vector3.UP)
	sun.light_color = Color("#fff3db")
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	add_child(sun)


func _build_cosmos_and_base() -> void:
	# Starfield
	var star_mesh := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 190
	var box := BoxMesh.new()
	box.size = Vector3(0.13, 0.13, 0.13)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color("#e3f0ff")
	box.material = smat
	mm.mesh = box
	for i in range(190):
		var x: float = fmod(i * 7.31, 52.0) - 26.0
		var y: float = fmod(i * 4.17, 26.0) - 10.0
		var z: float = -10.0 - float(i % 12)
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y, z)))
	star_mesh.multimesh = mm
	add_child(star_mesh)

	world_base = Node3D.new()
	add_child(world_base)

	# Single precarious balance needle/crystal point (▲) holding the entire Flat Earth!
	var needle := MeshInstance3D.new()
	var ncone := CylinderMesh.new()
	ncone.top_radius = 0.14
	ncone.bottom_radius = 1.65
	ncone.height = 2.6
	ncone.radial_segments = 6
	needle.mesh = ncone
	needle.material_override = _mat(Color("#54647a"), 0.5, true)
	needle.position = Vector3(0.0, -3.5, 0.0)
	world_base.add_child(needle)

	# Orbiting Flat-Earth Sun & Crescent Moon above the disc
	sun_orb = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.65
	sm.height = 1.3
	sun_orb.mesh = sm
	sun_orb.material_override = _mat(Color("#ffcf56"), 0.2, true)
	world_base.add_child(sun_orb)

	moon_orb = MeshInstance3D.new()
	var mn := SphereMesh.new()
	mn.radius = 0.45
	mn.height = 0.9
	moon_orb.mesh = mn
	moon_orb.material_override = _mat(Color("#b8d9ff"), 0.2, true)
	world_base.add_child(moon_orb)

	world_pivot = Node3D.new()
	add_child(world_pivot)

	stage_root = Node3D.new()
	world_pivot.add_child(stage_root)


func _add_sculpted_mesa(cx_m: float, w: float, y_top: float, height: float, grass_tufts: bool = true) -> void:
	# Sculpted rounded stone-and-earth island segment (NOT a Minecraft rectangle!)
	var rock := MeshInstance3D.new()
	var rcyl := CylinderMesh.new()
	rcyl.top_radius = w * 0.5
	rcyl.bottom_radius = maxf(w * 0.42, 0.6)
	rcyl.height = height
	rcyl.radial_segments = 14
	rock.mesh = rcyl
	rock.material_override = _mat(Color("#494440"), 0.94)
	rock.scale = Vector3(1.0, 1.0, 4.2 / maxf(w, 2.0))
	rock.position = Vector3(cx_m, y_top - height * 0.5, 0.0)
	stage_root.add_child(rock)

	# Lush curved meadow grass cap
	var cap := MeshInstance3D.new()
	var gcyl := CylinderMesh.new()
	gcyl.top_radius = w * 0.51
	gcyl.bottom_radius = w * 0.52
	gcyl.height = 0.2
	gcyl.radial_segments = 14
	cap.mesh = gcyl
	cap.material_override = _mat(Color("#368f40"), 0.86)
	cap.scale = Vector3(1.0, 1.0, 4.3 / maxf(w, 2.0))
	cap.position = Vector3(cx_m, y_top - 0.08, 0.0)
	stage_root.add_child(cap)

	if grass_tufts and w >= 2.2:
		var blade_count: int = int(w * 11)
		var gmm := MultiMesh.new()
		gmm.transform_format = MultiMesh.TRANSFORM_3D
		gmm.instance_count = blade_count
		var blade := PrismMesh.new()
		blade.size = Vector3(0.075, 0.26, 0.03)
		blade.material = _grass_sway_mat()
		gmm.mesh = blade
		var rng := RandomNumberGenerator.new()
		rng.seed = int(absf(cx_m) * 113.0) + 29
		for i in range(blade_count):
			var bx: float = rng.randf_range(cx_m - w * 0.44, cx_m + w * 0.44)
			var bz: float = rng.randf_range(-1.7, -0.35)
			var b := Basis().rotated(Vector3.UP, rng.randf_range(0.0, TAU))
			b = b.scaled(Vector3(1.0, rng.randf_range(0.75, 1.38), 1.0))
			gmm.set_instance_transform(i, Transform3D(b, Vector3(bx, y_top + 0.12, bz)))
		var grass_mm := MultiMeshInstance3D.new()
		grass_mm.multimesh = gmm
		stage_root.add_child(grass_mm)


func _build_sculpted_flat_earth() -> void:
	# Tapered Flat-Earth rocky crust hull spanning underneath (-12..+14.5) tapering to the single balance needle!
	var hull := MeshInstance3D.new()
	var hcone := CylinderMesh.new()
	hcone.top_radius = 13.8
	hcone.bottom_radius = 0.55
	hcone.height = 2.4
	hcone.radial_segments = 18
	hull.mesh = hcone
	hull.material_override = _mat(Color("#2d2a30"), 0.96)
	hull.scale = Vector3(1.0, 1.0, 0.19)
	hull.position = Vector3(1.5, -1.65, 0.0)
	stage_root.add_child(hull)

	# Antarctic Ice-Wall Rim fragments around left and right edges of Flat Earth!
	var ice_wall_mat := _mat(Color("#b8ecff"), 0.25, true, 0.88)
	for edge_x in [-11.5, 14.7]:
		for i in range(3):
			var spire := MeshInstance3D.new()
			var sm := PrismMesh.new()
			sm.size = Vector3(0.55, 0.95 + i * 0.25, 0.9)
			spire.mesh = sm
			spire.material_override = ice_wall_mat
			spire.position = Vector3(edge_x, (0.35 if edge_x < 0 else 2.75), -1.1 + i * 1.1)
			stage_root.add_child(spire)

	# Sculpted Mesas (no Minecraft boxes!)
	_add_sculpted_mesa(-5.0, 13.0, 0.0, 1.05, true) # Left Earth Continent (-11.5..+1.5)
	_add_sculpted_mesa(4.0, 5.0, -2.2, 0.75, false) # Chasm floor (+1.5..+6.5)
	_add_sculpted_mesa(7.05, 1.3, 0.0, 1.05, false) # Mid pad (+6.5..+7.6)
	_add_sculpted_mesa(12.65, 4.4, 2.4, 3.1, true) # Sun-Peak Plateau (+10.5..+14.8, y = 2.4)

	# Edge Waterfalls pouring off the rim of the Flat Earth into space when tilted!
	var wf_mat := _pixel_mat(tex_water, Vector3(1, 4, 1), Color.WHITE, true)
	waterfall_left = MeshInstance3D.new()
	var wfl_m := CylinderMesh.new()
	wfl_m.top_radius = 0.45
	wfl_m.bottom_radius = 0.75
	wfl_m.height = 6.0
	waterfall_left.mesh = wfl_m
	waterfall_left.material_override = wf_mat
	waterfall_left.position = Vector3(-11.8, -3.0, 0.0)
	waterfall_left.visible = false
	stage_root.add_child(waterfall_left)

	waterfall_right = MeshInstance3D.new()
	var wfr_m := CylinderMesh.new()
	wfr_m.top_radius = 0.45
	wfr_m.bottom_radius = 0.85
	wfr_m.height = 6.5
	waterfall_right.mesh = wfr_m
	waterfall_right.material_override = wf_mat
	waterfall_right.position = Vector3(15.0, -0.8, 0.0)
	waterfall_right.visible = false
	stage_root.add_child(waterfall_right)

	# Ice-Wall Reservoir + Gate on Left (-11.0..-8.5)
	basin_water_mesh = MeshInstance3D.new()
	var bwm := CylinderMesh.new()
	bwm.top_radius = 1.25
	bwm.bottom_radius = 1.35
	bwm.height = 1.6
	basin_water_mesh.mesh = bwm
	basin_water_mesh.material_override = _pixel_mat(tex_water, Vector3(2, 1.5, 1), Color.WHITE, true)
	basin_water_mesh.scale = Vector3(1.0, 1.0, 1.35)
	basin_water_mesh.position = Vector3(-9.8, 0.8, 0.0)
	stage_root.add_child(basin_water_mesh)

	gate_mesh = MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.28, 1.75, 2.5)
	gate_mesh.mesh = gm
	gate_mesh.material_override = _pixel_mat(tex_plank, Vector3(1, 2, 1))
	gate_mesh.position = Vector3(-8.4, 0.88, 0.0)
	stage_root.add_child(gate_mesh)

	# THE SMALL BEGINNING: One Tiny Glowing Pebble on a stone pedestal at x = -4.3!
	var ped := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.25
	pm.bottom_radius = 0.45
	pm.height = 0.35
	ped.mesh = pm
	ped.material_override = _mat(Color("#6b7482"), 0.85)
	ped.position = Vector3(-4.3, 0.18, 0.3)
	stage_root.add_child(ped)

	pebble_mesh = MeshInstance3D.new()
	var pbm := SphereMesh.new()
	pbm.radius = 0.16
	pbm.height = 0.26
	pebble_mesh.mesh = pbm
	pebble_mesh.material_override = _mat(Color("#ffe26a"), 0.3, true)
	pebble_mesh.position = Vector3(pebble_x, 0.44, 0.3)
	stage_root.add_child(pebble_mesh)

	# Toggle Gong at x = -6.2
	var gong_sp := Sprite3D.new()
	gong_sp.texture = tex_gong
	gong_sp.pixel_size = 0.062
	gong_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	gong_sp.shaded = true
	gong_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	gong_sp.position = Vector3(-6.2, 16.0 * gong_sp.pixel_size, -0.55)
	stage_root.add_child(gong_sp)

	gong_ring_mesh = MeshInstance3D.new()
	var gtm := TorusMesh.new()
	gtm.inner_radius = 0.8
	gtm.outer_radius = 0.95
	gong_ring_mesh.mesh = gtm
	gong_ring_mesh.material_override = _mat(Color("#ffe082"), 0.3, true)
	gong_ring_mesh.rotation.x = PI * 0.5
	gong_ring_mesh.position = Vector3(-6.2, 1.0, -0.55)
	gong_ring_mesh.visible = false
	stage_root.add_child(gong_ring_mesh)

	# Fire River & Fire Chasm
	var fire_mat := _mat(Color("#ff5b1f"), 0.3, true)
	fire_stream_mesh = MeshInstance3D.new()
	fire_stream_mesh.mesh = BoxMesh.new()
	fire_stream_mesh.material_override = fire_mat
	fire_stream_mesh.visible = false
	stage_root.add_child(fire_stream_mesh)

	fire_pit_mesh = MeshInstance3D.new()
	var fpm := CylinderMesh.new()
	fpm.top_radius = 2.48
	fpm.bottom_radius = 2.45
	fpm.height = 1.0
	fire_pit_mesh.mesh = fpm
	fire_pit_mesh.scale = Vector3(1.0, 1.0, 0.72)
	fire_pit_mesh.material_override = fire_mat
	fire_pit_mesh.visible = false
	stage_root.add_child(fire_pit_mesh)

	# Glacial Ice Block (slides via real static/kinetic friction into Fire Chasm -> Obsidian Bridge!)
	ice_mesh = MeshInstance3D.new()
	var icem := CylinderMesh.new()
	icem.top_radius = 0.68
	icem.bottom_radius = 0.76
	icem.height = 1.28
	icem.radial_segments = 8
	ice_mesh.mesh = icem
	var ice_mat := _mat(Color("#96ecff"), 0.14, true, 0.9)
	ice_mat.emission = Color("#3ec4ff")
	ice_mat.emission_energy_multiplier = 0.45
	ice_mesh.material_override = ice_mat
	stage_root.add_child(ice_mesh)

	# Sculpted Obsidian Bridge
	obsidian_bridge_mesh = MeshInstance3D.new()
	var obm := CylinderMesh.new()
	obm.top_radius = 2.55
	obm.bottom_radius = 2.4
	obm.height = 0.45
	obm.radial_segments = 12
	obsidian_bridge_mesh.mesh = obm
	obsidian_bridge_mesh.scale = Vector3(1.0, 1.0, 0.7)
	obsidian_bridge_mesh.material_override = _mat(Color("#271b36"), 0.3)
	obsidian_bridge_mesh.position = Vector3(4.0, -0.22, 0.0)
	obsidian_bridge_mesh.visible = false
	stage_root.add_child(obsidian_bridge_mesh)

	# Cat Loaf Seesaw Ramp (+6.5..+10.5, pivot +8.5, y = 1.15)
	ramp_pivot = Node3D.new()
	ramp_pivot.position = Vector3(8.5, 1.15, 0.0)
	stage_root.add_child(ramp_pivot)

	var ramp_plank := MeshInstance3D.new()
	var rpm := BoxMesh.new()
	rpm.size = Vector3(4.2, 0.24, 2.4)
	ramp_plank.mesh = rpm
	ramp_plank.material_override = _pixel_mat(tex_plank, Vector3(3, 1, 1))
	ramp_pivot.add_child(ramp_plank)

	var cat_pad := MeshInstance3D.new()
	var cpm := CylinderMesh.new()
	cpm.top_radius = 0.65
	cpm.bottom_radius = 0.7
	cpm.height = 0.12
	cat_pad.mesh = cpm
	cat_pad.material_override = _mat(Color("#ffaa3b"), 0.5, true)
	cat_pad.position = Vector3(-1.4, 0.16, 0.0)
	ramp_pivot.add_child(cat_pad)

	# Lock Switch on Sun-Peak Plateau
	lock_switch_mesh = MeshInstance3D.new()
	var lsm := CylinderMesh.new()
	lsm.top_radius = 0.6
	lsm.bottom_radius = 0.68
	lsm.height = 0.14
	lock_switch_mesh.mesh = lsm
	lock_switch_mesh.material_override = _mat(Color("#6eff89"), 0.4, true)
	lock_switch_mesh.position = Vector3(11.0, 2.46, 0.0)
	stage_root.add_child(lock_switch_mesh)

	# Shy Exit Door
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

	lbl_title = _make_label(Vector2(20, 12), Vector2(560, 28), 18, Color("#ffe89e"), canvas)
	lbl_title.text = "SMALL BEGINNINGS — One Tiny Nudge Tilts the Flat Earth"

	lbl_trolls = _make_label(Vector2(960, 12), Vector2(300, 26), 15, Color("#ff9e9e"), canvas)
	lbl_trolls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	lbl_chain = _make_label(Vector2(60, 40), Vector2(1160, 24), 13, Color("#b8e6ff"), canvas)
	lbl_chain.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_active = _make_label(Vector2(260, 66), Vector2(760, 26), 15, Color("#5ce6ff"), canvas)
	lbl_active.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_status = _make_label(Vector2(140, 100), Vector2(1000, 72), 22, Color.WHITE, canvas)
	lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_hint = _make_label(Vector2(40, 676), Vector2(1200, 28), 14, Color("#e8effa"), canvas)
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_hint.text = "Tab/Q: Switch Girl ↔ Cat   •   Move: A/D   •   Jump: Space/W   •   Action (Tap Pebble/Gong/Loaf/Purr): E or Click   •   Cam: C   •   Reset: R"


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
	active_idx = 1 # Start on the tiny Cat right next to the Tiny Pebble!

	gx = -7.2; gy = 0.0; gvx = 0.0; gvy = 0.0; g_ground = true
	cx = -5.2; cy = 0.0; cvx = 0.0; cvy = 0.0; c_ground = true
	cat_loaf = false
	cat.set_loaf(false)

	pebble_x = -4.3; pebble_vx = 0.0
	pebble_nudged = false
	trigger_stone_hit = false
	pebble_mesh.position = Vector3(pebble_x, 0.44, 0.3)

	gate_open = false
	gate_mesh.visible = true
	basin_level = 1.0
	basin_water_mesh.visible = true
	basin_water_mesh.scale = Vector3(1.0, 1.0, 1.35)
	basin_water_mesh.position.y = 0.8
	fire_flow_x = -8.6
	fire_stream_mesh.visible = false
	fire_pit_mesh.visible = false
	fire_pit_h = 0.0
	fire_revealed = false
	waterfall_left.visible = false
	waterfall_right.visible = false

	ice_x = -1.8; ice_y = 0.65; ice_vx = 0.0; ice_vy = 0.0
	ice_in_chasm = false
	grabbing_ice = false
	ice_mesh.visible = true
	ice_mesh.position = Vector3(ice_x, ice_y, 0.0)

	obsidian_ready = false
	obsidian_bridge_mesh.visible = false

	ramp_angle = -0.34
	ramp_pivot.rotation.z = ramp_angle
	ramp_locked = false
	lock_switch_mesh.position.y = 2.46

	door_x = 12.6
	door_charmed = false
	door_sp.position = Vector3(door_x, 2.4 + 18.0 * door_sp.pixel_size, -0.3)

	_update_ui()
	_show_status("Tap the Tiny Glowing Pebble [E] to start the Flat-Earth chain reaction!", 3.2)
	cam_look = Vector3(cx, 0.8, -0.4)
	cam.position = Vector3(cx, 4.4, 8.8)
	cam.look_at(cam_look, Vector3.UP)


func _update_ui() -> void:
	girl.set_active(active_idx == 0)
	cat.set_active(active_idx == 1)
	if active_idx == 0:
		lbl_active.text = "ACTIVE: GIRL (Mirrored A/D  •  2kg)"
		lbl_active.add_theme_color_override("font_color", Color("#5ce6ff"))
	else:
		var w_str := "5.0kg LOAF" if cat_loaf else "0.5kg"
		lbl_active.text = "ACTIVE: CAT (Normal A/D  •  %s  •  E: Tap/Loaf/Purr)" % w_str
		lbl_active.add_theme_color_override("font_color", Color("#ffbe5c"))
	lbl_trolls.text = "Flat-Earth Consequences: %d" % trolls

	var s1 := "[✓] 1. Tiny Pebble" if pebble_nudged else "[•] 1. Tap Tiny Pebble"
	var s2 := "[✓] 2. World Tilts" if trigger_stone_hit else "[ ] 2. World Tilts"
	var s3 := "[✓] 3. Water -> Fire" if fire_revealed else "[ ] 3. Ocean Ignites"
	var s4 := "[✓] 4. Obsidian" if obsidian_ready else "[ ] 4. Ice + Fire"
	var s5 := "[✓] 5. Kitty Saves All" if door_charmed else "[ ] 5. Loaf & Charm"
	lbl_chain.text = "%s   →   %s   →   %s   →   %s   →   %s" % [s1, s2, s3, s4, s5]


func _show_status(msg: String, dur: float = 2.4) -> void:
	lbl_status.text = msg
	status_t = dur


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB, KEY_Q:
				if not won:
					active_idx = 1 - active_idx
					_update_ui()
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
						_update_ui()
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

	var ax := gx if active_idx == 0 else cx
	var ay := gy if active_idx == 0 else cy

	# 1. Small Beginning: Tap the Tiny Pebble!
	if not pebble_nudged and absf(ax - pebble_x) < 1.5 and ay < 1.2:
		pebble_nudged = true
		pebble_vx = 3.2
		trolls += 1
		_update_ui()
		if active_idx == 1:
			cat.trigger_happy()
			cat.say("*paw tap*", 1.4)
		else:
			girl.say("Oops, one pebble...", 1.4)
		_spawn_fx(Vector3(pebble_x, 0.4, 0.3), Color("#ffe26a"), 10)
		_show_status("One tiny pebble rolls...", 1.6)
		return

	# 2. Cat actions: charm shy door OR toggle 5kg LOAF MODE!
	if active_idx == 1:
		if absf(cx - door_x) < 2.2 and cy > 2.0 and not door_charmed:
			door_charmed = true
			trolls += 1
			cat.trigger_happy()
			cat.say("Purr~ ♥", 2.0)
			_update_ui()
			_spawn_fx(Vector3(door_x, 3.6, 0.3), Color("#ff7ab8"), 18)
			_show_status("Door fell in love with the Kitty! ♥", 2.2)
		elif absf(cx - (-6.2)) < 1.7 and cy < 1.2:
			_ring_gong()
		else:
			cat_loaf = not cat_loaf
			cat.set_loaf(cat_loaf)
			_update_ui()
			if cat_loaf:
				shake_t = 0.1
				_spawn_fx(Vector3(cx, cy + 0.1, 0.3), Color("#ffcf87"), 8)
		return

	# 3. Girl actions: break gate OR ring gong!
	if not gate_open and absf(gx - (-8.4)) < 1.8 and gy < 1.5:
		gate_open = true
		gate_mesh.visible = false
		shake_t = 0.2
		_spawn_fx(Vector3(-8.4, 0.9, 0.2), Color("#ff7029"), 16)
		girl.trigger_surprised()
	elif absf(gx - (-6.2)) < 1.7 and gy < 1.2:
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

	# Orbiting Flat-Earth Sun & Moon
	sun_orb.position = Vector3(cos(elapsed * 0.22) * 14.0, 8.2 + sin(elapsed * 0.44) * 0.8, -8.5 + sin(elapsed * 0.22) * 3.0)
	moon_orb.position = Vector3(-cos(elapsed * 0.22) * 14.0, 7.6 - sin(elapsed * 0.44) * 0.8, -8.5 - sin(elapsed * 0.22) * 3.0)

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

	# Edge Waterfalls cascade off the Flat Earth whenever tilted!
	waterfall_right.visible = world_angle < -0.05 and fire_revealed
	waterfall_left.visible = world_angle > 0.05 and fire_revealed

	world_angle = lerpf(world_angle, target_angle, 1.0 - exp(-4.5 * dt))
	world_pivot.rotation.z = world_angle

	if not won:
		_step_small_beginning(dt)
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


func _step_small_beginning(dt: float) -> void:
	if not pebble_nudged:
		pebble_mesh.position.y = 0.44 + sin(elapsed * 4.0) * 0.05
		return
	if not trigger_stone_hit:
		pebble_x += pebble_vx * dt
		pebble_mesh.position = Vector3(pebble_x, 0.25, 0.3)
		pebble_mesh.rotation.z -= pebble_vx * dt * 5.0
		if pebble_x >= -2.9:
			trigger_stone_hit = true
			pebble_mesh.visible = false
			gong_dir = -1
			target_angle = deg_to_rad(-8.5) # The tiny pebble tilts the entire Flat Earth!
			gate_open = true # Tremor bursts the Ice-Wall Reservoir gate!
			gate_mesh.visible = false
			trolls += 1
			shake_t = 0.32
			_update_ui()
			_spawn_fx(Vector3(-8.4, 1.0, 0.2), Color("#7ad9ff"), 16)
			_show_status("CONSEQUENCE: One pebble tilted the Flat Earth & burst the Ocean!", 3.0)


func _step_water_to_fire(dt: float) -> void:
	if not gate_open or obsidian_ready:
		return

	if world_angle < -0.04 and basin_level > 0.01:
		basin_level = maxf(basin_level - dt * 0.42, 0.0)
		basin_water_mesh.scale = Vector3(1.0, maxf(basin_level, 0.01), 1.35)
		basin_water_mesh.position.y = 0.8 * basin_level
		basin_water_mesh.visible = basin_level > 0.02

		if not fire_revealed:
			fire_revealed = true
			trolls += 1
			_update_ui()
			girl.trigger_surprised()
			girl.say("FIRE OCEAN?!", 1.8)
			_show_status("WATER IGNITED INTO FIRE IN FLAT-EARTH AIR!", 2.8)

		fire_flow_x = minf(fire_flow_x + 12.5 * dt, 1.6)
		var sw: float = fire_flow_x - (-8.6)
		if sw > 0.1:
			fire_stream_mesh.visible = true
			fire_stream_mesh.scale = Vector3(sw, 0.26, 2.5)
			fire_stream_mesh.position = Vector3(-8.6 + sw * 0.5, 0.13, 0.0)

		if fire_flow_x >= 1.5:
			fire_pit_h = minf(fire_pit_h + 2.2 * dt, 2.05)
			fire_pit_mesh.visible = true
			fire_pit_mesh.scale = Vector3(1.0, fire_pit_h, 0.72)
			fire_pit_mesh.position = Vector3(4.0, -2.2 + fire_pit_h * 0.5, 0.0)
	else:
		fire_stream_mesh.visible = false

	if fire_stream_mesh.visible and fire_bounce_cd <= 0.0:
		if gx >= -8.6 and gx <= fire_flow_x and gy < 0.35:
			fire_bounce_cd = 0.5
			gvy = 7.8; g_ground = false
			girl.trigger_surprised(); girl.say("HOT HOT!!", 1.2)
		if cx >= -8.6 and cx <= fire_flow_x and cy < 0.35:
			fire_bounce_cd = 0.5
			cvy = 8.4; c_ground = false
			cat.say("HISS!!", 1.2)

	if fire_pit_h > 0.35 and fire_bounce_cd <= 0.0:
		if gx > 1.5 and gx < 6.5 and gy <= -2.2 + fire_pit_h + 0.2:
			fire_bounce_cd = 0.55
			gvy = 10.2; gvx = -3.5; g_ground = false
			girl.trigger_surprised(); girl.say("MY SNEAKERS!!", 1.4)
		if cx > 1.5 and cx < 6.5 and cy <= -2.2 + fire_pit_h + 0.2:
			fire_bounce_cd = 0.55
			cvy = 10.8; cvx = -3.5; c_ground = false
			cat.say("MEOWCH!!", 1.4)


func _step_ice_physics(dt: float) -> void:
	if obsidian_ready:
		return

	if not ice_in_chasm:
		var slope_sin := -sin(world_angle)
		var mu_static := 0.085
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
			ice_x = -8.0; ice_vx = 0.0
		if ice_x > 1.35:
			ice_in_chasm = true
			grabbing_ice = false
		elif randf() < 0.35 and absf(ice_vx) > 1.2:
			_spawn_fx(Vector3(ice_x, 0.1, 0.4), Color("#baf2ff"), 1)
	else:
		ice_vy -= GRAVITY * dt
		ice_y += ice_vy * dt
		ice_x = clampf(ice_x + ice_vx * 0.4 * dt, 2.2, 5.8)
		if ice_y <= -1.55:
			ice_y = -1.55; ice_vy = 0.0; ice_vx = 0.0

	ice_mesh.position = Vector3(ice_x, ice_y, 0.0)

	if ice_in_chasm and fire_pit_h > 0.35 and not obsidian_ready:
		obsidian_ready = true
		ice_mesh.visible = false
		fire_pit_mesh.visible = false
		fire_stream_mesh.visible = false
		obsidian_bridge_mesh.visible = true
		target_angle = 0.0
		gong_dir = 0
		trolls += 1
		shake_t = 0.25
		_update_ui()
		_spawn_fx(Vector3(4.0, 0.2, 0.3), Color("#e6f7ff"), 24)
		_spawn_fx(Vector3(4.0, 0.2, -0.3), Color("#b47aff"), 16)
		girl.trigger_happy(); girl.say("OBSIDIAN!!", 1.8)
		_show_status("ICE + FIRE = OBSIDIAN BRIDGE! Now Loaf Cat on the Ramp!", 2.8)


func _step_girl(dt: float) -> void:
	var r := 1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0
	var l := 1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0
	var mv := (r - l) * -1.0 if active_idx == 0 else 0.0

	var hold_grab := (active_idx == 0) and (Input.is_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	var sep := ICE_HALF_W + GIRL_HALF_W
	if not ice_in_chasm and g_ground and gy < 0.35 and hold_grab and absf(gx - ice_x) <= sep + 0.4:
		if not grabbing_ice:
			grabbing_ice = true
			grab_side = 1.0 if gx >= ice_x else -1.0
	else:
		grabbing_ice = false

	var spd := 3.8 if grabbing_ice else GIRL_SPEED
	var slope_pull := (-sin(world_angle) * 6.5) if absf(world_angle) > 0.08 else 0.0
	gvx = mv * spd + slope_pull

	g_coyote = 0.11 if g_ground else maxf(g_coyote - dt, 0.0)
	g_jump_buf = maxf(g_jump_buf - dt, 0.0)
	if g_jump_buf > 0.0 and g_coyote > 0.0 and not grabbing_ice:
		gvy = GIRL_JUMP
		g_ground = false; g_coyote = 0.0; g_jump_buf = 0.0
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

	if nx > 10.5 - GIRL_HALF_W and gy < 2.05 and gx <= 10.5 - GIRL_HALF_W:
		nx = 10.5 - GIRL_HALF_W

	var floor_y := _get_floor_y(nx, gy, true)
	gx = nx
	if ny <= floor_y and gvy <= 0.0 and floor_y > -50.0:
		if not g_ground and gvy < -4.0:
			girl.trigger_land_squash()
			_spawn_fx(Vector3(gx, floor_y + 0.1, 0.3), Color("#d0dce6"), 5)
		gy = floor_y; gvy = 0.0; g_ground = true
	else:
		gy = ny; g_ground = false

	if gx < -11.6 or gy < -6.5:
		if gx < -11.6:
			gx = -5.8; gy = 5.4; gvx = 0.0; gvy = -1.0
			trolls += 1; _update_ui()
			girl.trigger_surprised(); girl.say("EDGE WRAP?!", 1.5)
			_show_status("FLAT-EARTH EDGE WRAP!", 1.8)
		else:
			gx = -7.0; gy = 1.0; gvx = 0.0; gvy = 0.0
			trolls += 1; _update_ui()


func _step_cat(dt: float) -> void:
	var r := 1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0
	var l := 1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0
	var mv := (r - l) if active_idx == 1 else 0.0

	if absf(mv) > 0.1 and cat_loaf:
		cat_loaf = false
		cat.set_loaf(false)
		_update_ui()

	cvx = mv * CAT_SPEED - (sin(world_angle) * 5.0 if not cat_loaf else 0.0)

	c_coyote = 0.12 if c_ground else maxf(c_coyote - dt, 0.0)
	c_jump_buf = maxf(c_jump_buf - dt, 0.0)
	if c_jump_buf > 0.0 and c_coyote > 0.0:
		cvy = CAT_JUMP; c_ground = false; c_coyote = 0.0; c_jump_buf = 0.0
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
		cy = floor_y; cvy = 0.0; c_ground = true
	else:
		cy = ny; c_ground = false

	if cx < -11.6 or cy < -6.5:
		cx = -5.2; cy = 1.5; cvx = 0.0; cvy = 0.0
		trolls += 1; _update_ui()
		cat.say("MROW!", 1.3)


func _get_floor_y(x: float, cur_y: float, is_girl: bool) -> float:
	if x >= -11.5 and x <= 1.5:
		if is_girl and not ice_in_chasm and absf(x - ice_x) < ICE_HALF_W + 0.15 and cur_y >= 1.0:
			return 1.3
		return 0.0
	if x > 1.5 and x < 6.5:
		return 0.0 if obsidian_ready else -2.2
	if x >= 6.5 and x <= 7.6:
		return 0.0
	if x > 6.45 and x < 10.55:
		var ramp_y := 1.15 + (x - 8.5) * tan(ramp_angle) + 0.12
		if cur_y >= ramp_y - 0.85:
			return ramp_y
	if x >= 10.5 and x <= 14.8:
		return 2.4
	return -99.0


func _step_ramp_and_door(dt: float) -> void:
	var cat_on_pad := cx >= 6.5 and cx <= 7.8 and cy >= 0.0 and cy <= 1.5
	var cat_weight := 5.0 if (cat_on_pad and cat_loaf) else (0.5 if cat_on_pad else 0.0)
	var girl_on_pad := gx >= 6.5 and gx <= 7.8 and gy >= 0.0 and gy <= 1.5
	var total_left_w := cat_weight + (2.0 if girl_on_pad else 0.0)

	if not ramp_locked and absf(gx - 11.0) < 0.9 and absf(gy - 2.4) < 0.4:
		ramp_locked = true
		lock_switch_mesh.position.y = 2.41
		girl.trigger_happy(); girl.say("RAMP LOCKED!", 1.5)
		_show_status("Ramp locked! Bring the Cat up to charm the Shy Door!", 2.5)

	var target_ramp_angle := 0.56 if (ramp_locked or total_left_w >= 4.0) else -0.35
	ramp_angle = lerpf(ramp_angle, target_ramp_angle, 1.0 - exp(-6.0 * dt))
	ramp_pivot.rotation.z = ramp_angle

	if not door_charmed and gy >= 2.1 and gx > 10.8 and absf(gx - door_x) < 1.8:
		if door_scared_cd <= 0.0:
			door_scared_cd = 1.1
			trolls += 1; _update_ui()
			girl.trigger_surprised(); girl.say("HEY STOP!", 1.3)
			_show_status("SHY DOOR IS SCARED OF HUMANS! Send the Cat!", 2.4)
		door_x = 14.1 if door_x < 13.3 else 11.4

	door_sp.position.x = lerpf(door_sp.position.x, door_x, 1.0 - exp(-9.0 * dt))

	var ax := gx if active_idx == 0 else cx
	var ay := gy if active_idx == 0 else cy
	lbl_context.position = Vector3(ax - gx, ay - gy + (2.4 if active_idx == 0 else 1.8), 0.2)
	if not pebble_nudged and absf(ax - pebble_x) < 1.5 and ay < 1.2:
		lbl_context.text = "[E / Click] Tap Tiny Pebble"
	elif active_idx == 0:
		if not gate_open and absf(gx - (-8.4)) < 1.8:
			lbl_context.text = "[E / Click] Break Gate"
		elif absf(gx - (-6.2)) < 1.7:
			lbl_context.text = "[E / Click] Tilt Gong"
		elif not ice_in_chasm and absf(gx - ice_x) <= ICE_HALF_W + GIRL_HALF_W + 0.35:
			lbl_context.text = "Grabbing Ice" if grabbing_ice else "Push / Hold [E] Grab"
		else:
			lbl_context.text = ""
	else:
		if absf(cx - door_x) < 2.2 and cy > 2.0 and not door_charmed:
			lbl_context.text = "[E / Click] Purr at Door"
		elif cx >= 6.5 and cx <= 7.8 and not cat_loaf:
			lbl_context.text = "[E / Click] LOAF (5kg)!"
		else:
			lbl_context.text = ""

	if door_charmed and absf(gx - door_sp.position.x) < 1.2 and gy >= 2.1 and absf(cx - door_sp.position.x) < 1.8 and cy >= 2.1:
		won = true
		girl.trigger_happy(); cat.trigger_happy()
		girl.say("ONE TINY PEBBLE...", 4.0)
		cat.say("...SAVED US! ♥", 4.0)
		_spawn_fx(Vector3(door_sp.position.x, 3.8, 0.3), Color("#ffe566"), 28)
		_show_status("SMALL BEGINNINGS -> FLAT EARTH CONQUERED!\nConsequences Triggered: %d   •   [R] Replay" % trolls, 99.0)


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
