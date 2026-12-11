class_name LivelyBot
extends Node3D

var root_squash: Node3D
var body_pivot: Node3D
var head_pivot: Node3D
var antenna_pivot: Node3D
var eye_group: Node3D
var eye_left: MeshInstance3D
var eye_right: MeshInstance3D
var arm_left: Node3D
var arm_right: Node3D
var leg_left: Node3D
var leg_right: Node3D
var cape_pivot: Node3D
var thruster_left: MeshInstance3D
var thruster_right: MeshInstance3D

var eye_mat: StandardMaterial3D

var elapsed := 0.0
var walk_phase := 0.0
var blink_timer := 1.8
var blink_progress := -1.0
var double_blink_queued := false

var look_timer := 0.8
var eye_target := Vector2.ZERO
var eye_current := Vector2.ZERO
var head_look_target := Vector2.ZERO
var head_look_current := Vector2.ZERO

var squash_scale := Vector3.ONE
var antenna_vel := Vector2.ZERO
var antenna_ang := Vector2.ZERO
var happy_timer := 0.0
var surprised_timer := 0.0


func _ready() -> void:
	_build_bot_mesh()


func _gloss_mat(col: Color, rough: float = 0.18, metallic: float = 0.05) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	return m


func _build_bot_mesh() -> void:
	var white_gloss := _gloss_mat(Color("#f4f7fc"), 0.16, 0.06)
	var blue_gloss := _gloss_mat(Color("#1d5de6"), 0.2, 0.12)
	var dark_visor := _gloss_mat(Color("#090d16"), 0.08, 0.25)
	var joint_gray := _gloss_mat(Color("#364050"), 0.45, 0.2)

	eye_mat = StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = Color("#1be7ff")

	var antenna_tip_mat := StandardMaterial3D.new()
	antenna_tip_mat.albedo_color = Color("#34e8ff")
	antenna_tip_mat.emission_enabled = true
	antenna_tip_mat.emission = Color("#14bfff")
	antenna_tip_mat.emission_energy_multiplier = 2.2

	root_squash = Node3D.new()
	add_child(root_squash)

	body_pivot = Node3D.new()
	root_squash.add_child(body_pivot)

	# Torso (rounded glossy white capsule + blue chest collar)
	var torso := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.23
	tm.height = 0.52
	torso.mesh = tm
	torso.material_override = white_gloss
	torso.position.y = 0.56
	body_pivot.add_child(torso)

	var chest_bib := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.24
	cm.bottom_radius = 0.16
	cm.height = 0.22
	chest_bib.mesh = cm
	chest_bib.material_override = blue_gloss
	chest_bib.position = Vector3(0.0, 0.65, 0.02)
	body_pivot.add_child(chest_bib)

	# Mini blue cape on back (-Z local back, +Z local face)
	cape_pivot = Node3D.new()
	cape_pivot.position = Vector3(0.0, 0.72, -0.18)
	body_pivot.add_child(cape_pivot)
	var cape := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(0.32, 0.36, 0.03)
	cape.mesh = cbox
	cape.material_override = blue_gloss
	cape.position = Vector3(0.0, -0.18, -0.02)
	cape.rotation.x = 0.18
	cape_pivot.add_child(cape)

	# Head pivot (sits at y = 0.86)
	head_pivot = Node3D.new()
	head_pivot.position.y = 0.86
	body_pivot.add_child(head_pivot)

	# Rounded glossy helmet head
	var head_shell := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.34
	hs.height = 0.62
	head_shell.mesh = hs
	head_shell.material_override = white_gloss
	head_shell.scale = Vector3(1.06, 0.96, 1.0)
	head_shell.position.y = 0.25
	head_pivot.add_child(head_shell)

	# Blue helmet rim/hood band & ear pods
	var helm_band := MeshInstance3D.new()
	var hbm := TorusMesh.new()
	hbm.inner_radius = 0.27
	hbm.outer_radius = 0.355
	helm_band.mesh = hbm
	helm_band.material_override = blue_gloss
	helm_band.rotation.z = PI * 0.5
	helm_band.rotation.y = PI * 0.5
	helm_band.position = Vector3(0.0, 0.25, -0.02)
	head_pivot.add_child(helm_band)

	for side in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var em := CylinderMesh.new()
		em.top_radius = 0.09
		em.bottom_radius = 0.09
		em.height = 0.08
		ear.mesh = em
		ear.material_override = blue_gloss
		ear.rotation.z = PI * 0.5
		ear.position = Vector3(side * 0.34, 0.24, 0.0)
		head_pivot.add_child(ear)

	# Glossy dark visor on front (+Z)
	var visor := MeshInstance3D.new()
	var vm := SphereMesh.new()
	vm.radius = 0.285
	vm.height = 0.48
	visor.mesh = vm
	visor.material_override = dark_visor
	visor.scale = Vector3(1.06, 0.92, 0.65)
	visor.position = Vector3(0.0, 0.24, 0.145)
	head_pivot.add_child(visor)

	# Glowing cyan LED eyes inside visor (shift cleanly for eye movement & scale.y for blink!)
	eye_group = Node3D.new()
	eye_group.position = Vector3(0.0, 0.245, 0.332)
	head_pivot.add_child(eye_group)

	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.056
	eye_mesh.height = 0.135

	eye_left = MeshInstance3D.new()
	eye_left.mesh = eye_mesh
	eye_left.material_override = eye_mat
	eye_left.scale = Vector3(1.0, 1.0, 0.35)
	eye_left.position = Vector3(-0.092, 0.0, 0.0)
	eye_group.add_child(eye_left)

	eye_right = MeshInstance3D.new()
	eye_right.mesh = eye_mesh
	eye_right.material_override = eye_mat
	eye_right.scale = Vector3(1.0, 1.0, 0.35)
	eye_right.position = Vector3(0.092, 0.0, 0.0)
	eye_group.add_child(eye_right)

	# Springy head antenna
	antenna_pivot = Node3D.new()
	antenna_pivot.position = Vector3(0.0, 0.54, -0.02)
	head_pivot.add_child(antenna_pivot)

	var stem := MeshInstance3D.new()
	var stm := CylinderMesh.new()
	stm.top_radius = 0.014
	stm.bottom_radius = 0.02
	stm.height = 0.22
	stem.mesh = stm
	stem.material_override = blue_gloss
	stem.position.y = 0.11
	antenna_pivot.add_child(stem)

	var tip := MeshInstance3D.new()
	var tipm := SphereMesh.new()
	tipm.radius = 0.048
	tipm.height = 0.096
	tip.mesh = tipm
	tip.material_override = antenna_tip_mat
	tip.position.y = 0.23
	antenna_pivot.add_child(tip)

	# Articulated bouncy arms
	arm_left = _create_arm(-1.0, white_gloss, blue_gloss, joint_gray)
	arm_right = _create_arm(1.0, white_gloss, blue_gloss, joint_gray)
	body_pivot.add_child(arm_left, false)
	body_pivot.add_child(arm_right, false)

	# Articulated bouncy legs + hover thrusters
	var l_res := _create_leg(-1.0, white_gloss, blue_gloss, antenna_tip_mat)
	leg_left = l_res[0]
	thruster_left = l_res[1]
	var r_res := _create_leg(1.0, white_gloss, blue_gloss, antenna_tip_mat)
	leg_right = r_res[0]
	thruster_right = r_res[1]
	body_pivot.add_child(leg_left)
	body_pivot.add_child(leg_right)


func _create_arm(side: float, white_m: Material, blue_m: Material, gray_m: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(side * 0.27, 0.72, 0.0)

	var shoulder := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.055
	sm.height = 0.11
	shoulder.mesh = sm
	shoulder.material_override = gray_m
	pivot.add_child(shoulder)

	var forearm := MeshInstance3D.new()
	var fm := CapsuleMesh.new()
	fm.radius = 0.068
	fm.height = 0.24
	forearm.mesh = fm
	forearm.material_override = white_m
	forearm.position = Vector3(side * 0.04, -0.14, 0.02)
	forearm.rotation.z = side * 0.25
	pivot.add_child(forearm)

	var cuff := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.072
	cm.height = 0.14
	cuff.mesh = cm
	cuff.material_override = blue_m
	cuff.position = Vector3(side * 0.07, -0.24, 0.03)
	pivot.add_child(cuff)

	return pivot


func _create_leg(side: float, white_m: Material, blue_m: Material, glow_m: Material) -> Array:
	var pivot := Node3D.new()
	pivot.position = Vector3(side * 0.125, 0.34, 0.0)

	var thigh := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.072
	tm.height = 0.22
	thigh.mesh = tm
	thigh.material_override = white_m
	thigh.position.y = -0.12
	pivot.add_child(thigh)

	var boot := MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.08
	bm.height = 0.2
	boot.mesh = bm
	boot.material_override = blue_m
	boot.rotation.x = PI * 0.5
	boot.position = Vector3(0.0, -0.27, 0.035)
	pivot.add_child(boot)

	var thruster := MeshInstance3D.new()
	var thm := SphereMesh.new()
	thm.radius = 0.065
	thm.height = 0.13
	thruster.mesh = thm
	thruster.material_override = glow_m
	thruster.position = Vector3(0.0, -0.34, 0.02)
	thruster.visible = false
	pivot.add_child(thruster)

	return [pivot, thruster]


func trigger_land_squash() -> void:
	squash_scale = Vector3(1.22, 0.78, 1.22)
	antenna_vel.x -= 8.0


func trigger_jump_stretch() -> void:
	squash_scale = Vector3(0.84, 1.22, 0.84)
	antenna_vel.x += 7.0


func trigger_happy() -> void:
	happy_timer = 1.4
	squash_scale = Vector3(1.15, 0.88, 1.15)


func trigger_surprised() -> void:
	surprised_timer = 0.9


func update_life(dt: float, speed_ratio: float, on_ground: bool, vel_vec: Vector3) -> void:
	elapsed += dt

	if happy_timer > 0.0:
		happy_timer -= dt
	if surprised_timer > 0.0:
		surprised_timer -= dt

	# 1. Natural eye blinking + occasional double blink
	blink_timer -= dt
	if blink_timer <= 0.0 and blink_progress < 0.0:
		blink_progress = 0.0
		if not double_blink_queued and randf() < 0.28:
			double_blink_queued = true
			blink_timer = 0.2
		else:
			double_blink_queued = false
			blink_timer = randf_range(2.2, 4.3)

	var eye_open_y := 1.0
	if blink_progress >= 0.0:
		blink_progress += dt / 0.14
		if blink_progress >= 1.0:
			blink_progress = -1.0
		else:
			eye_open_y = 1.0 - 0.92 * sin(blink_progress * PI)

	# 2. Curious eye look-around & movement tracking
	look_timer -= dt
	if look_timer <= 0.0:
		look_timer = randf_range(0.9, 2.3)
		if speed_ratio < 0.1:
			eye_target = Vector2(randf_range(-0.032, 0.032), randf_range(-0.015, 0.02))
			head_look_target = Vector2(randf_range(-0.22, 0.22), randf_range(-0.08, 0.08))
		else:
			eye_target = Vector2(0.0, 0.01)
			head_look_target = Vector2.ZERO

	if speed_ratio > 0.15:
		eye_target = Vector2(clampf(vel_vec.x * 0.004, -0.025, 0.025), 0.012)
		head_look_target = Vector2.ZERO

	eye_current = eye_current.lerp(eye_target, 1.0 - exp(-10.0 * dt))
	head_look_current = head_look_current.lerp(head_look_target, 1.0 - exp(-5.0 * dt))

	eye_group.position.x = eye_current.x
	eye_group.position.y = 0.245 + eye_current.y

	var expr_w := 1.0
	var expr_h := 1.0
	if surprised_timer > 0.0:
		expr_w = 1.2
		expr_h = 1.22
	elif happy_timer > 0.0:
		expr_w = 1.18
		expr_h = 0.72 + 0.15 * sin(elapsed * 18.0)

	eye_left.scale = Vector3(expr_w, eye_open_y * expr_h, 0.35)
	eye_right.scale = Vector3(expr_w, eye_open_y * expr_h, 0.35)

	# 3. Body, limbs, head & cape animation
	if not on_ground:
		thruster_left.visible = true
		thruster_right.visible = true
		var pulse := 0.8 + 0.35 * sin(elapsed * 32.0)
		thruster_left.scale = Vector3.ONE * pulse
		thruster_right.scale = Vector3.ONE * pulse

		body_pivot.position.y = 0.04 * sin(elapsed * 14.0)
		body_pivot.rotation.x = 0.12
		leg_left.rotation.x = -0.55
		leg_right.rotation.x = -0.35
		arm_left.rotation.x = -0.8
		arm_right.rotation.x = -0.8
		arm_left.rotation.z = -0.45
		arm_right.rotation.z = 0.45
		cape_pivot.rotation.x = 0.55
	elif speed_ratio > 0.08:
		thruster_left.visible = false
		thruster_right.visible = false
		walk_phase += dt * 13.5 * speed_ratio
		var s := sin(walk_phase)
		body_pivot.position.y = absf(s) * 0.085
		body_pivot.rotation.x = 0.14 * speed_ratio
		body_pivot.rotation.z = -s * 0.06
		leg_left.rotation.x = s * 0.78
		leg_right.rotation.x = -s * 0.78
		arm_left.rotation.x = -s * 0.72
		arm_right.rotation.x = s * 0.72
		arm_left.rotation.z = -0.15
		arm_right.rotation.z = 0.15
		cape_pivot.rotation.x = 0.38 + absf(s) * 0.16
	else:
		thruster_left.visible = false
		thruster_right.visible = false
		var breath := sin(elapsed * 2.8)
		var sway := sin(elapsed * 1.4)
		body_pivot.position.y = breath * 0.025
		body_pivot.rotation.x = lerpf(body_pivot.rotation.x, breath * 0.025, 1.0 - exp(-8.0 * dt))
		body_pivot.rotation.z = lerpf(body_pivot.rotation.z, sway * 0.03, 1.0 - exp(-6.0 * dt))
		leg_left.rotation.x = lerpf(leg_left.rotation.x, 0.0, 1.0 - exp(-10.0 * dt))
		leg_right.rotation.x = lerpf(leg_right.rotation.x, 0.0, 1.0 - exp(-10.0 * dt))
		arm_left.rotation.x = lerpf(arm_left.rotation.x, sway * 0.08, 1.0 - exp(-8.0 * dt))
		arm_right.rotation.x = lerpf(arm_right.rotation.x, -sway * 0.08, 1.0 - exp(-8.0 * dt))
		arm_left.rotation.z = lerpf(arm_left.rotation.z, -0.12 - breath * 0.04, 1.0 - exp(-8.0 * dt))
		arm_right.rotation.z = lerpf(arm_right.rotation.z, 0.12 + breath * 0.04, 1.0 - exp(-8.0 * dt))
		cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, 0.12 + breath * 0.05, 1.0 - exp(-8.0 * dt))

	# Head idle tilt / curiosity
	var head_bob := sin(elapsed * 2.8 - 0.6) * 0.03
	head_pivot.rotation.y = head_look_current.x
	head_pivot.rotation.z = head_look_current.y
	head_pivot.rotation.x = head_bob

	# 4. Spring physics for head antenna
	var target_ant := Vector2(-speed_ratio * 0.35, sin(elapsed * 3.1) * 0.06)
	var spring_k := 75.0
	var damp := 7.5
	antenna_vel += ((target_ant - antenna_ang) * spring_k - antenna_vel * damp) * dt
	antenna_ang += antenna_vel * dt
	antenna_pivot.rotation.x = clampf(antenna_ang.x, -0.65, 0.65)
	antenna_pivot.rotation.z = clampf(antenna_ang.y, -0.5, 0.5)

	# 5. Squash & stretch recovery
	squash_scale = squash_scale.lerp(Vector3.ONE, 1.0 - exp(-12.0 * dt))
	root_squash.scale = squash_scale
