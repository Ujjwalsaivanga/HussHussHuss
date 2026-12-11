extends Node3D

enum Phase { FIND_PHONE, NO_SIGNAL, GO_TO_TREE, STEP_TOP, DONE }

const DISC_RADIUS := 14.5
const PLAYER_RADIUS := 0.42
const WALK_SPEED := 3.4
const CLIMB_SPEED := 1.25
const TREE_X := 1.8
const TREE_Z := -3.8
const TREE_HALF_W := 1.1
const TREE_HALF_D := 1.0
const TREE_TOP_Y := 2.8

var tex_player: Texture2D = preload("res://assets/sprites/player.png")
var tex_phone: Texture2D = preload("res://assets/sprites/phone.png")
var tex_tree: Texture2D = preload("res://assets/sprites/tree.png")
var tex_grass: Texture2D = preload("res://assets/sprites/grass_top.png")
var tex_dirt: Texture2D = preload("res://assets/sprites/dirt_side.png")
var tex_bark: Texture2D = preload("res://assets/sprites/bark.png")
var tex_plank: Texture2D = preload("res://assets/sprites/plank.png")

var cam: Camera3D
var player_node: Node3D
var player_sprite: Sprite3D
var phone_node: Node3D
var phone_light: OmniLight3D
var bark_mat: StandardMaterial3D
var rung_mat: StandardMaterial3D

var lbl_status: Label
var lbl_prompt: Label
var lbl_hint: Label
var fade_rect: ColorRect
var lbl_end: Label

var phase: int = Phase.FIND_PHONE
var no_signal_t := 0.0
var step_top_t := 0.0
var step_start_z := 0.0
var climbing := false
var ground_y := 0.0
var walk_anim_t := 0.0
var climb_anim_t := 0.0
var elapsed := 0.0

var tree_colliders: Array[Vector3] = []


func _ready() -> void:
	_setup_environment_and_lights()
	_build_flat_earth_forest()
	_build_climbable_tree()
	_build_phone()
	_build_player()
	_build_camera()
	_build_hud()
	_reset_state()


func _pixel_mat(tex: Texture2D, uv_scale: Vector3 = Vector3.ONE, albedo: Color = Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = albedo
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_scale = uv_scale
	m.roughness = 0.92
	return m


func _setup_environment_and_lights() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0c1218")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8fb3a8")
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color("#0c1218")
	env.fog_density = 0.015

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.position = Vector3(8, 14, 9)
	sun.look_at_from_position(Vector3(8, 14, 9), Vector3.ZERO, Vector3.UP)
	sun.light_color = Color("#fff1d6")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)


func _build_flat_earth_forest() -> void:
	# Grassy flat-earth top disc (top face at y = 0)
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = DISC_RADIUS
	cyl.bottom_radius = DISC_RADIUS - 0.25
	cyl.height = 0.55
	cyl.radial_segments = 40
	disc.mesh = cyl
	disc.material_override = _pixel_mat(tex_grass, Vector3(14, 14, 1))
	disc.position.y = -0.275
	add_child(disc)

	# Soil rim band
	var soil := MeshInstance3D.new()
	var scyl := CylinderMesh.new()
	scyl.top_radius = DISC_RADIUS - 0.12
	scyl.bottom_radius = DISC_RADIUS - 0.6
	scyl.height = 0.85
	scyl.radial_segments = 32
	soil.mesh = scyl
	soil.material_override = _pixel_mat(tex_dirt, Vector3(18, 2, 1))
	soil.position.y = -0.95
	add_child(soil)

	# Tapered dark rocky underside floating in starry space
	var under := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = DISC_RADIUS - 0.6
	cone.bottom_radius = 1.2
	cone.height = 4.2
	cone.radial_segments = 24
	under.mesh = cone
	var under_mat := StandardMaterial3D.new()
	under_mat.albedo_color = Color("#262226")
	under_mat.roughness = 0.98
	under.material_override = under_mat
	under.position.y = -3.45
	add_child(under)

	# Subtle dirt clearing trail connecting spawn -> phone -> climbable tree
	var path_mat := StandardMaterial3D.new()
	path_mat.albedo_color = Color("#6a523c")
	path_mat.roughness = 0.98
	for pad in [
		[0.0, 2.2, 2.0, 1.8],
		[1.9, 2.0, 2.4, 1.0],
		[3.8, 1.8, 1.5, 1.4],
		[2.8, -0.8, 1.4, 2.4],
		[TREE_X, -2.3, 1.8, 1.4],
	]:
		var p := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 1.0
		pm.bottom_radius = 1.05
		pm.height = 0.04
		pm.radial_segments = 16
		p.mesh = pm
		p.material_override = path_mat
		p.scale = Vector3(pad[2], 1.0, pad[3])
		p.position = Vector3(pad[0], 0.01, pad[1])
		add_child(p)

	# Perimeter 2.5D pixel-art pine trees framing the clearing
	var tree_coords := [
		[-6.2, 4.5, 1.0], [-7.8, 1.0, 1.15], [-6.8, -3.5, 1.1],
		[-4.8, -7.2, 1.25], [-1.2, -9.2, 1.2], [2.8, -9.4, 1.15],
		[6.8, -7.2, 1.2], [8.5, -2.5, 1.1], [7.6, 2.8, 1.05],
		[6.4, 6.2, 0.95], [-5.5, 7.6, 1.0], [-10.2, -1.5, 1.25],
		[10.2, 0.5, 1.2], [0.0, -11.5, 1.3],
	]
	for tc in tree_coords:
		var sp := Sprite3D.new()
		sp.texture = tex_tree
		sp.pixel_size = 0.085 * tc[2]
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.shaded = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sp.position = Vector3(tc[0], 24.0 * sp.pixel_size, tc[1])
		add_child(sp)
		tree_colliders.append(Vector3(tc[0], tc[1], 0.5 * tc[2]))

	# Starfield particles around the flat earth
	var star_mesh := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 160
	var box := BoxMesh.new()
	box.size = Vector3(0.16, 0.16, 0.16)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color("#dceaff")
	box.material = smat
	mm.mesh = box
	for i in range(160):
		var theta := fmod(i * 2.39996, TAU)
		var phi := fmod(i * 1.61803, 1.0) * PI * 0.72 + 0.15
		var rad := 26.0 + float(i % 12)
		var pos := Vector3(
			cos(theta) * sin(phi) * rad,
			cos(phi) * rad * 0.75 + 2.0,
			sin(theta) * sin(phi) * rad - 4.0
		)
		mm.set_instance_transform(i, Transform3D(Basis(), pos))
	star_mesh.multimesh = mm
	add_child(star_mesh)


func _build_climbable_tree() -> void:
	var root := Node3D.new()
	root.position = Vector3(TREE_X, 0.0, TREE_Z)
	add_child(root)

	bark_mat = _pixel_mat(tex_bark, Vector3(3, 3, 1))
	bark_mat.emission_enabled = true
	bark_mat.emission = Color("#74b6ff")
	bark_mat.emission_energy_multiplier = 0.0

	rung_mat = _pixel_mat(tex_plank, Vector3(2, 1, 1))
	rung_mat.emission_enabled = true
	rung_mat.emission = Color("#9ad0ff")
	rung_mat.emission_energy_multiplier = 0.0

	# Sturdy trunk
	var trunk := MeshInstance3D.new()
	var tcyl := CylinderMesh.new()
	tcyl.top_radius = 0.85
	tcyl.bottom_radius = 1.08
	tcyl.height = 3.6
	tcyl.radial_segments = 10
	trunk.mesh = tcyl
	trunk.material_override = bark_mat
	trunk.position.y = 1.8
	root.add_child(trunk)

	# Wooden climb rungs on the front (+Z) face
	for ry in [0.6, 1.25, 1.9, 2.55]:
		var rung := MeshInstance3D.new()
		var rbox := BoxMesh.new()
		rbox.size = Vector3(0.95, 0.15, 0.28)
		rung.mesh = rbox
		rung.material_override = rung_mat
		rung.position = Vector3(0.0, ry, 0.94)
		root.add_child(rung)

	# Sturdy top perch bough at y = TREE_TOP_Y
	var perch := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 1.15
	pcyl.bottom_radius = 0.95
	pcyl.height = 0.28
	pcyl.radial_segments = 10
	perch.mesh = pcyl
	perch.material_override = rung_mat
	perch.position = Vector3(0.0, TREE_TOP_Y - 0.14, 0.1)
	root.add_child(perch)

	# High pixel foliage canopy (kept above climb view)
	var leaf_mat := _pixel_mat(tex_grass, Vector3(3, 3, 1), Color("#639458"))
	for c in [
		[0.0, 4.35, -0.35, 1.95],
		[-1.35, 3.95, -0.25, 1.35],
		[1.35, 4.0, -0.2, 1.35],
		[0.0, 5.2, -0.4, 1.45],
	]:
		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = c[3]
		sm.height = c[3] * 1.4
		sm.radial_segments = 8
		sm.rings = 4
		crown.mesh = sm
		crown.material_override = leaf_mat
		crown.position = Vector3(c[0], c[1], c[2])
		root.add_child(crown)


func _build_phone() -> void:
	phone_node = Node3D.new()
	phone_node.position = Vector3(3.8, 0.35, 1.8)
	add_child(phone_node)

	var sp := Sprite3D.new()
	sp.texture = tex_phone
	sp.pixel_size = 0.045
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	phone_node.add_child(sp)

	phone_light = OmniLight3D.new()
	phone_light.light_color = Color("#74bcff")
	phone_light.light_energy = 1.6
	phone_light.omni_range = 3.8
	phone_light.position.y = 0.35
	phone_node.add_child(phone_light)


func _build_player() -> void:
	player_node = Node3D.new()
	add_child(player_node)

	player_sprite = Sprite3D.new()
	player_sprite.texture = tex_player
	player_sprite.hframes = 4
	player_sprite.pixel_size = 0.075
	player_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	player_sprite.shaded = true
	player_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	player_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	player_sprite.position.y = 12.0 * player_sprite.pixel_size
	player_node.add_child(player_sprite)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 52.0
	add_child(cam)


func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	lbl_status = Label.new()
	lbl_status.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lbl_status.offset_top = 80
	lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_status.add_theme_font_size_override("font_size", 26)
	lbl_status.add_theme_color_override("font_color", Color.WHITE)
	lbl_status.modulate.a = 0.0
	canvas.add_child(lbl_status)

	lbl_prompt = Label.new()
	lbl_prompt.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lbl_prompt.offset_top = -95
	lbl_prompt.offset_bottom = -65
	lbl_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_prompt.text = "CLIMB"
	lbl_prompt.add_theme_font_size_override("font_size", 18)
	lbl_prompt.add_theme_color_override("font_color", Color("#b8d7ff"))
	lbl_prompt.modulate.a = 0.0
	canvas.add_child(lbl_prompt)

	lbl_hint = Label.new()
	lbl_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lbl_hint.offset_top = -48
	lbl_hint.offset_bottom = -18
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_hint.text = "Move: WASD / Arrows"
	lbl_hint.add_theme_font_size_override("font_size", 16)
	lbl_hint.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 0.78))
	canvas.add_child(lbl_hint)

	fade_rect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color("#05070b")
	fade_rect.modulate.a = 0.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(fade_rect)

	lbl_end = Label.new()
	lbl_end.set_anchors_preset(Control.PRESET_CENTER)
	lbl_end.offset_left = -260
	lbl_end.offset_right = 260
	lbl_end.offset_top = -45
	lbl_end.offset_bottom = 45
	lbl_end.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_end.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_end.text = "Still no signal.\nWelcome to flat earth.\n\n[R] Restart"
	lbl_end.add_theme_font_size_override("font_size", 26)
	lbl_end.add_theme_color_override("font_color", Color.WHITE)
	lbl_end.modulate.a = 0.0
	canvas.add_child(lbl_end)


func _reset_state() -> void:
	phase = Phase.FIND_PHONE
	no_signal_t = 0.0
	step_top_t = 0.0
	climbing = false
	ground_y = 0.0
	player_node.position = Vector3(0.0, 0.0, 2.2)
	phone_node.visible = true
	phone_node.position = Vector3(3.8, 0.35, 1.8)
	lbl_status.modulate.a = 0.0
	lbl_prompt.modulate.a = 0.0
	lbl_hint.modulate.a = 1.0
	fade_rect.modulate.a = 0.0
	lbl_end.modulate.a = 0.0
	cam.position = player_node.position + Vector3(0.0, 4.6, 7.2)
	cam.look_at(player_node.position + Vector3(0.0, 0.9, -1.5), Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		_reset_state()


func _get_inverted_input() -> Vector2:
	var right := Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var left := Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var down := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var up := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)

	var raw_x := (1.0 if right else 0.0) - (1.0 if left else 0.0)
	var raw_z := (1.0 if down else 0.0) - (1.0 if up else 0.0)
	# Both axes inverted!
	return Vector2(raw_x * -1.0, raw_z * -1.0)


func _clamp_and_collide(nx: float, nz: float) -> Vector2:
	var max_r := DISC_RADIUS - PLAYER_RADIUS - 0.4
	var d_sq := nx * nx + nz * nz
	if d_sq > max_r * max_r:
		var s := max_r / sqrt(d_sq)
		nx *= s
		nz *= s

	for col: Vector3 in tree_colliders:
		var dx: float = nx - col.x
		var dz: float = nz - col.y
		var min_d: float = col.z + PLAYER_RADIUS
		var dd: float = dx * dx + dz * dz
		if dd < min_d * min_d and dd > 0.0001:
			var d := sqrt(dd)
			nx = col.x + (dx / d) * min_d
			nz = col.y + (dz / d) * min_d

	var min_x := TREE_X - TREE_HALF_W - PLAYER_RADIUS
	var max_x := TREE_X + TREE_HALF_W + PLAYER_RADIUS
	var min_z := TREE_Z - TREE_HALF_D - PLAYER_RADIUS
	var max_z := TREE_Z + TREE_HALF_D + PLAYER_RADIUS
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

	return Vector2(nx, nz)


func _is_at_tree_front(x: float, z: float) -> bool:
	var front_z := TREE_Z + TREE_HALF_D + PLAYER_RADIUS
	return x >= TREE_X - TREE_HALF_W - 0.15 and x <= TREE_X + TREE_HALF_W + 0.15 and z >= front_z - 0.15 and z <= front_z + 0.45


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	elapsed += dt

	if phone_node.visible:
		phone_node.position.y = 0.36 + sin(elapsed * 3.2) * 0.08
		phone_light.light_energy = 1.3 + 0.5 * sin(elapsed * 3.2)

	if phase == Phase.GO_TO_TREE:
		var g := 0.25 + 0.15 * sin(elapsed * 3.0)
		bark_mat.emission_energy_multiplier = g * 0.7
		rung_mat.emission_energy_multiplier = g * 1.6
	else:
		bark_mat.emission_energy_multiplier = 0.0
		rung_mat.emission_energy_multiplier = 0.0

	if phase == Phase.NO_SIGNAL:
		no_signal_t += dt
		if no_signal_t < 1.8:
			lbl_status.modulate.a = minf(lbl_status.modulate.a + dt * 3.0, 1.0)
		else:
			lbl_status.modulate.a = maxf(lbl_status.modulate.a - dt * 2.5, 0.0)
		if no_signal_t >= 2.4:
			phase = Phase.GO_TO_TREE
			lbl_prompt.modulate.a = 1.0

	var is_moving := false
	if phase == Phase.STEP_TOP:
		step_top_t += dt
		var t := minf(step_top_t / 0.35, 1.0)
		player_node.position.z = lerpf(step_start_z, TREE_Z + 0.1, t)
		player_node.position.y = TREE_TOP_Y
		is_moving = true
		if t >= 1.0:
			phase = Phase.DONE
			lbl_prompt.modulate.a = 0.0
			lbl_hint.modulate.a = 0.0
	elif phase == Phase.DONE:
		fade_rect.modulate.a = minf(fade_rect.modulate.a + dt * 0.9, 1.0)
		if fade_rect.modulate.a > 0.65:
			lbl_end.modulate.a = minf(lbl_end.modulate.a + dt * 1.1, 1.0)
	else:
		var inp := _get_inverted_input()
		if phase == Phase.GO_TO_TREE and climbing:
			var vdir := -inp.y # DOWN/S -> +1 (climb UP), UP/W -> -1 (climb DOWN)
			ground_y += vdir * CLIMB_SPEED * dt
			if absf(vdir) > 0.1:
				climb_anim_t += dt * 7.0
				player_sprite.frame = 1 if int(climb_anim_t) % 2 == 0 else 2
			if inp.x != 0.0:
				player_node.position.x = clampf(
					player_node.position.x + inp.x * WALK_SPEED * 0.55 * dt,
					TREE_X - TREE_HALF_W + 0.2,
					TREE_X + TREE_HALF_W - 0.2
				)
			if ground_y <= 0.0:
				ground_y = 0.0
				climbing = false
			elif ground_y >= TREE_TOP_Y:
				ground_y = TREE_TOP_Y
				climbing = false
				phase = Phase.STEP_TOP
				step_top_t = 0.0
				step_start_z = player_node.position.z
				lbl_prompt.modulate.a = 0.0
		elif inp.length() > 0.01:
			is_moving = true
			var dir := inp.normalized()
			if absf(dir.x) > 0.05:
				player_sprite.flip_h = dir.x < 0.0
			var clamped := _clamp_and_collide(
				player_node.position.x + dir.x * WALK_SPEED * dt,
				player_node.position.z + dir.y * WALK_SPEED * dt
			)
			player_node.position.x = clamped.x
			player_node.position.z = clamped.y

			if phase == Phase.GO_TO_TREE and inp.y < 0.0 and _is_at_tree_front(player_node.position.x, player_node.position.z):
				climbing = true
				player_node.position.z = TREE_Z + TREE_HALF_D + PLAYER_RADIUS + 0.05

		if phase != Phase.STEP_TOP:
			player_node.position.y = ground_y

		if phase == Phase.FIND_PHONE:
			var dx := player_node.position.x - phone_node.position.x
			var dz := player_node.position.z - phone_node.position.z
			if sqrt(dx * dx + dz * dz) <= 1.05:
				phone_node.visible = false
				phase = Phase.NO_SIGNAL
				no_signal_t = 0.0
				lbl_status.text = "No signal."

	if not climbing:
		if is_moving:
			walk_anim_t += dt * 9.5
			player_sprite.frame = 1 if int(walk_anim_t) % 2 == 0 else 2
		else:
			player_sprite.frame = 0

	var target_cam := player_node.position + Vector3(0.0, 4.6, 7.2)
	cam.position = cam.position.lerp(target_cam, 1.0 - exp(-6.5 * dt))
	cam.look_at(player_node.position + Vector3(0.0, 0.9, -1.5), Vector3.UP)
