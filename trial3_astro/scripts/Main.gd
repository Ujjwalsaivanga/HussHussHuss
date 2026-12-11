extends Node3D

const ISLAND_RADIUS := 12.0
const WALK_SPEED := 5.8
const JUMP_VEL := 9.5
const GRAVITY := 24.0

var world_pivot: Node3D
var bot: LivelyBot
var cam: Camera3D

var triangle_group: Node3D
var pupil_left: MeshInstance3D
var pupil_right: MeshInstance3D
var cairn_top_pebble: MeshInstance3D
var gong_ring: MeshInstance3D

var orbs: Array[Dictionary] = []
var dust_puffs: Array[Dictionary] = []

var lbl_status: Label
var lbl_score: Label
var lbl_hint: Label

var p_pos := Vector3(0.0, 0.0, 2.2)
var p_vel := Vector3.ZERO
var p_yaw := 0.0 # 0 = facing +Z (toward camera at spawn!)
var on_ground := true
var coyote_t := 0.0
var jump_buf := 0.0
var elapsed := 0.0
var score := 0

var world_tilt := 0.0
var target_tilt := 0.0
var tilt_timer := 0.0
var triangle_cheer_t := 0.0
var status_t := 0.0

var cam_look := Vector3.ZERO


func _ready() -> void:
	_setup_emerald_sky_and_lights()
	_build_island_world()
	_build_cairn_tower()
	_build_googly_triangle()
	_build_collectible_orbs()
	_build_player_and_camera()
	_build_hud()

	if "--test-boot" in OS.get_cmdline_user_args():
		for i in range(10):
			_process(0.016)
		print("TRIAL3_BOOT_OK")
		get_tree().quit()


func _mat(col: Color, rough: float = 0.85, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	return m


func _setup_emerald_sky_and_lights() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#07361d")
	sky_mat.sky_horizon_color = Color("#1fa84f")
	sky_mat.ground_bottom_color = Color("#051f11")
	sky_mat.ground_horizon_color = Color("#157d3b")
	sky_mat.sun_angle_max = 12.0

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8fe8aa")
	env.ambient_light_energy = 0.52
	env.fog_enabled = true
	env.fog_light_color = Color("#1b8742")
	env.fog_density = 0.012
	env.glow_enabled = true
	env.glow_intensity = 0.45

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3(-9, 14, 10), Vector3.ZERO, Vector3.UP)
	sun.light_color = Color("#f6ffe8")
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	add_child(sun)

	var rim := DirectionalLight3D.new()
	rim.look_at_from_position(Vector3(10, 6, -12), Vector3.ZERO, Vector3.UP)
	rim.light_color = Color("#45ff90")
	rim.light_energy = 0.55
	add_child(rim)

	# Twinkling stars in the emerald nebula sky
	var star_mm := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 180
	var sbox := SphereMesh.new()
	sbox.radius = 0.09
	sbox.height = 0.18
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color("#d8ffe3")
	sbox.material = smat
	mm.mesh = sbox
	for i in range(180):
		var theta := fmod(i * 2.39996, TAU)
		var phi := fmod(i * 1.61803, 1.0) * PI * 0.65 + 0.08
		var r := 32.0 + float(i % 14)
		var pos := Vector3(cos(theta) * sin(phi) * r, cos(phi) * r * 0.8 + 3.0, sin(theta) * sin(phi) * r - 4.0)
		mm.set_instance_transform(i, Transform3D(Basis(), pos))
	star_mm.multimesh = mm
	add_child(star_mm)


func _build_island_world() -> void:
	world_pivot = Node3D.new()
	add_child(world_pivot)

	var slate_dark := _mat(Color("#34393f"), 0.92)
	var slate_mid := _mat(Color("#474d54"), 0.88)
	var slate_light := _mat(Color("#575e66"), 0.86)
	var grass_mat := _mat(Color("#2ea83c"), 0.85)
	var grass_bright := _mat(Color("#3ec94c"), 0.82)

	# Main rounded dark slate stone island (top at y = 0)
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = ISLAND_RADIUS
	cyl.bottom_radius = ISLAND_RADIUS - 0.8
	cyl.height = 1.6
	cyl.radial_segments = 36
	base.mesh = cyl
	base.material_override = slate_dark
	base.position.y = -0.8
	world_pivot.add_child(base)

	var under := MeshInstance3D.new()
	var ucyl := CylinderMesh.new()
	ucyl.top_radius = ISLAND_RADIUS - 0.8
	ucyl.bottom_radius = 2.0
	ucyl.height = 4.5
	ucyl.radial_segments = 24
	under.mesh = ucyl
	under.material_override = _mat(Color("#202429"), 0.96)
	under.position.y = -3.85
	world_pivot.add_child(under)

	# Layered stepping slate slabs (gives the sculpted stone feel from the screenshot)
	for slab in [
		[0.0, 0.04, 1.5, 4.2, 3.6, 0.25],
		[-4.2, 0.16, 2.2, 5.2, 2.8, -0.3],
		[3.6, 0.06, -1.2, 4.8, 3.8, 0.4],
		[-3.6, 0.08, -2.8, 4.6, 4.0, 0.15],
		[0.4, 0.05, -3.5, 4.0, 3.2, -0.2],
	]:
		var s := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 1.0
		sm.bottom_radius = 1.15
		sm.height = 0.22
		sm.radial_segments = 8
		s.mesh = sm
		s.material_override = slate_mid if slab[0] < 0 else slate_light
		s.scale = Vector3(slab[3] * 0.5, 1.0, slab[4] * 0.5)
		s.rotation.y = slab[5]
		s.position = Vector3(slab[0], slab[1] - 0.06, slab[2])
		world_pivot.add_child(s)

	# Lush emerald grass mounds + 3D grass blades
	var grass_patches := [
		[-3.6, -1.8, 2.5, 2.1],
		[2.9, -0.8, 3.0, 2.3],
		[6.8, 1.4, 2.2, 1.8],
		[-6.6, 2.6, 2.0, 1.6],
	]
	var blade_positions: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001

	for gp in grass_patches:
		var gm := MeshInstance3D.new()
		var gmesh := CylinderMesh.new()
		gmesh.top_radius = 0.92
		gmesh.bottom_radius = 1.05
		gmesh.height = 0.18
		gmesh.radial_segments = 12
		gm.mesh = gmesh
		gm.material_override = grass_mat
		gm.scale = Vector3(gp[2] * 0.5, 1.0, gp[3] * 0.5)
		gm.position = Vector3(gp[0], 0.07, gp[1])
		world_pivot.add_child(gm)

		for _b in range(42):
			var ang := rng.randf_range(0, TAU)
			var rad := sqrt(rng.randf()) * 0.85
			var bx: float = gp[0] + cos(ang) * rad * gp[2] * 0.5
			var bz: float = gp[1] + sin(ang) * rad * gp[3] * 0.5
			blade_positions.append(Vector3(bx, 0.22, bz))

	# MultiMesh 3D grass tufts
	var grass_mm := MultiMeshInstance3D.new()
	var gmm := MultiMesh.new()
	gmm.transform_format = MultiMesh.TRANSFORM_3D
	gmm.instance_count = blade_positions.size()
	var blade := PrismMesh.new()
	blade.size = Vector3(0.08, 0.28, 0.04)
	blade.material = grass_bright
	gmm.mesh = blade
	for i in range(blade_positions.size()):
		var b := Basis().rotated(Vector3.UP, rng.randf_range(0, TAU))
		b = b.scaled(Vector3(1.0, rng.randf_range(0.7, 1.35), 1.0))
		gmm.set_instance_transform(i, Transform3D(b, blade_positions[i]))
	grass_mm.multimesh = gmm
	world_pivot.add_child(grass_mm)

	# Scattered dark river pebbles around grass edges
	for _p in range(34):
		var p_ang := rng.randf_range(0, TAU)
		var p_rad := rng.randf_range(1.6, 8.8)
		var peb := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = rng.randf_range(0.09, 0.22)
		pm.height = pm.radius * 1.2
		pm.radial_segments = 7
		pm.rings = 4
		peb.mesh = pm
		peb.material_override = slate_mid
		peb.position = Vector3(cos(p_ang) * p_rad, 0.06, sin(p_ang) * p_rad)
		world_pivot.add_child(peb)


func _build_cairn_tower() -> void:
	# Stacked rock cairn on left (matches left background of reference image)
	var cairn := Node3D.new()
	cairn.position = Vector3(-4.2, 0.1, -3.2)
	world_pivot.add_child(cairn)

	var rock_m := _mat(Color("#4c5157"), 0.88)
	var moss_m := _mat(Color("#369e3f"), 0.85)

	for tier in [
		[0.0, 0.32, 0.0, 1.05, 0.55, 0.95],
		[0.08, 0.85, -0.05, 0.85, 0.5, 0.78],
		[-0.04, 1.32, 0.02, 0.6, 0.42, 0.58],
		[0.02, 1.72, 0.0, 0.36, 0.3, 0.34],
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

	# Little moss tuft on cairn
	var moss := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 0.22
	mm.height = 0.2
	moss.mesh = mm
	moss.material_override = moss_m
	moss.position = Vector3(-0.22, 0.98, 0.25)
	cairn.add_child(moss)

	# Levitating stone sliver above cairn
	cairn_top_pebble = MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(0.14, 0.38, 0.14)
	cairn_top_pebble.mesh = cbox
	cairn_top_pebble.material_override = rock_m
	cairn_top_pebble.position = Vector3(0.05, 2.35, 0.0)
	cairn_top_pebble.rotation.z = -0.2
	cairn.add_child(cairn_top_pebble)


func _build_googly_triangle() -> void:
	# Floating glowing emerald triangle mascot with big googly eyes!
	triangle_group = Node3D.new()
	triangle_group.position = Vector3(4.0, 1.65, -3.2)
	world_pivot.add_child(triangle_group)

	var green_glow := StandardMaterial3D.new()
	green_glow.albedo_color = Color("#28f058")
	green_glow.emission_enabled = true
	green_glow.emission = Color("#1be64f")
	green_glow.emission_energy_multiplier = 1.6
	green_glow.roughness = 0.25

	# Hollow triangle built from 3 glowing bars
	var bar_len := 2.45
	var bar_thick := 0.34
	var verts := [
		Vector3(0.0, 1.15, 0.0),
		Vector3(-1.12, -0.82, 0.0),
		Vector3(1.12, -0.82, 0.0),
	]
	for pair in [[0, 1], [1, 2], [2, 0]]:
		var a: Vector3 = verts[pair[0]]
		var b: Vector3 = verts[pair[1]]
		var mid := (a + b) * 0.5
		var diff := b - a
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(diff.length() + 0.16, bar_thick, 0.42)
		bar.mesh = bm
		bar.material_override = green_glow
		bar.position = mid
		bar.rotation.z = atan2(diff.y, diff.x)
		triangle_group.add_child(bar)

	# Big white googly eyes + tracking black pupils
	var sclera_m := _mat(Color("#ffffff"), 0.2)
	var pupil_m := StandardMaterial3D.new()
	pupil_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pupil_m.albedo_color = Color("#10141a")

	var sclera_mesh := SphereMesh.new()
	sclera_mesh.radius = 0.34
	sclera_mesh.height = 0.68

	var pupil_mesh := SphereMesh.new()
	pupil_mesh.radius = 0.12
	pupil_mesh.height = 0.24

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		eye.mesh = sclera_mesh
		eye.material_override = sclera_m
		eye.scale = Vector3(1.0, 1.0, 0.45)
		eye.position = Vector3(side * 0.32, 0.52, 0.22)
		triangle_group.add_child(eye)

		var pup := MeshInstance3D.new()
		pup.mesh = pupil_mesh
		pup.material_override = pupil_m
		pup.scale = Vector3(1.0, 1.0, 0.4)
		pup.position = Vector3(side * 0.32, 0.5, 0.36)
		triangle_group.add_child(pup)
		if side < 0.0:
			pupil_left = pup
		else:
			pupil_right = pup

	# Tilting ring indicator (spawns when cheered!)
	gong_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.2
	tm.outer_radius = 1.35
	gong_ring.mesh = tm
	gong_ring.material_override = green_glow
	gong_ring.rotation.x = PI * 0.5
	gong_ring.visible = false
	triangle_group.add_child(gong_ring)


func _build_collectible_orbs() -> void:
	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = Color("#2be8ff")
	orb_mat.emission_enabled = true
	orb_mat.emission = Color("#19b5ff")
	orb_mat.emission_energy_multiplier = 2.0

	var orb_positions := [
		Vector3(-4.2, 0.75, 2.2),
		Vector3(4.2, 0.75, 2.0),
		Vector3(0.0, 0.75, -4.6),
	]
	for pos in orb_positions:
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.24
		sm.height = 0.48
		m.mesh = sm
		m.material_override = orb_mat
		m.position = pos
		world_pivot.add_child(m)
		orbs.append({"node": m, "base_y": pos.y, "collected": false})


func _build_player_and_camera() -> void:
	bot = LivelyBot.new()
	bot.position = p_pos
	world_pivot.add_child(bot)

	cam = Camera3D.new()
	cam.fov = 48.0
	cam.position = p_pos + Vector3(0.0, 3.2, 6.2)
	add_child(cam)
	cam_look = p_pos + Vector3(0.0, 0.9, -1.5)
	cam.look_at(cam_look, Vector3.UP)


func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	lbl_score = Label.new()
	lbl_score.position = Vector2(20, 14)
	lbl_score.size = Vector2(360, 32)
	lbl_score.add_theme_font_size_override("font_size", 20)
	lbl_score.add_theme_color_override("font_color", Color("#9effb8"))
	lbl_score.text = "Energy Orbs: 0 / 3"
	canvas.add_child(lbl_score)

	lbl_status = Label.new()
	lbl_status.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lbl_status.offset_top = 64
	lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_status.add_theme_font_size_override("font_size", 24)
	lbl_status.add_theme_color_override("font_color", Color.WHITE)
	canvas.add_child(lbl_status)

	lbl_hint = Label.new()
	lbl_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lbl_hint.offset_top = -42
	lbl_hint.offset_bottom = -14
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_hint.add_theme_font_size_override("font_size", 15)
	lbl_hint.add_theme_color_override("font_color", Color(0.9, 0.98, 0.92, 0.85))
	lbl_hint.text = "Move: WASD / Arrows   •   Jump: Space   •   Interact / Cheer: E or Click   •   Reset: R"
	canvas.add_child(lbl_hint)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				jump_buf = 0.14
			KEY_E:
				_trigger_interact()
			KEY_R:
				_reset_world()

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_trigger_interact()


func _reset_world() -> void:
	p_pos = Vector3(0.0, 0.0, 2.2)
	p_vel = Vector3.ZERO
	p_yaw = 0.0
	on_ground = true
	world_tilt = 0.0
	target_tilt = 0.0
	score = 0
	lbl_score.text = "Energy Orbs: 0 / 3"
	lbl_status.text = ""
	for ob: Dictionary in orbs:
		ob["collected"] = false
		var m: MeshInstance3D = ob["node"]
		m.visible = true


func _trigger_interact() -> void:
	# Cheer near the googly triangle OR playfully tilt the island!
	if p_pos.distance_to(Vector3(triangle_group.position.x, 0.0, triangle_group.position.z)) < 4.2:
		triangle_cheer_t = 1.0
		bot.trigger_happy()
		_show_status("▲ says hi!", 1.8)
	else:
		target_tilt = deg_to_rad(5.5) if target_tilt <= 0.0 else deg_to_rad(-5.5)
		tilt_timer = 1.6
		bot.trigger_surprised()
		_show_status("Island tilted!", 1.4)


func _show_status(txt: String, dur: float) -> void:
	lbl_status.text = txt
	status_t = dur


func _spawn_dust(pos: Vector3) -> void:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	m.mesh = sm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color("#b8c2cc")
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = dmat
	m.position = pos + Vector3(0, 0.1, 0)
	world_pivot.add_child(m)
	dust_puffs.append({"node": m, "mat": dmat, "life": 0.35})


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	elapsed += dt

	if status_t > 0.0:
		status_t -= dt
		if status_t <= 0.0:
			lbl_status.text = ""

	# Island gentle tilt & recovery
	if tilt_timer > 0.0:
		tilt_timer -= dt
		if tilt_timer <= 0.0:
			target_tilt = 0.0
	world_tilt = lerpf(world_tilt, target_tilt, 1.0 - exp(-5.0 * dt))
	world_pivot.rotation.z = world_tilt

	# Cairn top pebble levitation
	cairn_top_pebble.position.y = 2.35 + sin(elapsed * 2.4) * 0.12
	cairn_top_pebble.rotation.y += dt * 1.4

	# Googly-eyed Triangle bob + cheer spin + pupil tracking!
	if triangle_cheer_t > 0.0:
		triangle_cheer_t = maxf(triangle_cheer_t - dt * 1.6, 0.0)
		gong_ring.visible = true
		gong_ring.scale = Vector3.ONE * (0.6 + (1.0 - triangle_cheer_t) * 2.0)
		triangle_group.rotation.y = (1.0 - triangle_cheer_t) * TAU
	else:
		gong_ring.visible = false
		triangle_group.rotation.y = sin(elapsed * 0.9) * 0.08
	triangle_group.position.y = 1.65 + sin(elapsed * 1.9) * 0.18

	var to_bot := (p_pos - triangle_group.position).normalized()
	var px_off := clampf(to_bot.x * 0.11, -0.11, 0.11)
	var py_off := clampf(to_bot.y * 0.09, -0.09, 0.09)
	pupil_left.position = Vector3(-0.32 + px_off, 0.52 + py_off, 0.36)
	pupil_right.position = Vector3(0.32 + px_off, 0.52 + py_off, 0.36)

	# Player movement
	var ix := (1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0) - (1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0)
	var iz := (1.0 if (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) else 0.0) - (1.0 if (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) else 0.0)
	var move_dir := Vector3(ix, 0.0, iz)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	p_vel.x = move_dir.x * WALK_SPEED - sin(world_tilt) * 4.5
	p_vel.z = move_dir.z * WALK_SPEED

	coyote_t = 0.12 if on_ground else maxf(coyote_t - dt, 0.0)
	jump_buf = maxf(jump_buf - dt, 0.0)
	if jump_buf > 0.0 and coyote_t > 0.0:
		p_vel.y = JUMP_VEL
		on_ground = false
		coyote_t = 0.0
		jump_buf = 0.0
		bot.trigger_jump_stretch()
		_spawn_dust(p_pos)

	p_vel.y -= GRAVITY * dt
	p_pos += p_vel * dt

	# Keep inside island edge (or respawn if falling off)
	var horiz_r := Vector2(p_pos.x, p_pos.z).length()
	var floor_y := 0.06 if horiz_r <= ISLAND_RADIUS - 0.35 else -99.0
	if p_pos.y <= floor_y and p_vel.y <= 0.0 and floor_y > -50.0:
		if not on_ground and p_vel.y < -4.0:
			bot.trigger_land_squash()
			_spawn_dust(p_pos)
		p_pos.y = floor_y
		p_vel.y = 0.0
		on_ground = true
	else:
		on_ground = false

	if p_pos.y < -8.0:
		_reset_world()

	# Smooth facing rotation toward movement (face +Z when idle at spawn)
	if move_dir.length() > 0.1:
		p_yaw = atan2(move_dir.x, move_dir.z)
		if on_ground and randf() < 0.16:
			_spawn_dust(p_pos)
	bot.rotation.y = lerp_angle(bot.rotation.y, p_yaw, 1.0 - exp(-12.0 * dt))
	bot.position = p_pos

	var speed_ratio := clampf(Vector2(p_vel.x, p_vel.z).length() / WALK_SPEED, 0.0, 1.0)
	bot.update_life(dt, speed_ratio, on_ground, p_vel)

	# Collect glowing orbs
	for ob: Dictionary in orbs:
		if not ob["collected"]:
			var m: MeshInstance3D = ob["node"]
			m.position.y = float(ob["base_y"]) + sin(elapsed * 3.0 + m.position.x) * 0.15
			m.rotation.y += dt * 2.0
			if p_pos.distance_to(m.position) < 1.1:
				ob["collected"] = true
				m.visible = false
				score += 1
				lbl_score.text = "Energy Orbs: %d / 3" % score
				bot.trigger_happy()
				_show_status("All orbs collected!" if score == 3 else "Orb +1!", 1.8)

	# Update dust puffs
	var keep_dust: Array[Dictionary] = []
	for d: Dictionary in dust_puffs:
		d["life"] = float(d["life"]) - dt
		var m: MeshInstance3D = d["node"]
		if float(d["life"]) > 0.0:
			var a: float = clampf(float(d["life"]) / 0.35, 0.0, 1.0)
			var dm: StandardMaterial3D = d["mat"]
			dm.albedo_color.a = a * 0.65
			m.scale = Vector3.ONE * (1.0 + (1.0 - a) * 1.4)
			keep_dust.append(d)
		else:
			m.queue_free()
	dust_puffs = keep_dust

	# Smooth Astro-style third-person camera follow
	var target_cam := p_pos + Vector3(0.0, 3.1, 6.2)
	cam.position = cam.position.lerp(target_cam, 1.0 - exp(-5.5 * dt))
	var target_look := p_pos + Vector3(0.0, 0.9, -1.6)
	cam_look = cam_look.lerp(target_look, 1.0 - exp(-6.5 * dt))
	cam.look_at(cam_look, Vector3.UP)
