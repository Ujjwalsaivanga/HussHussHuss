class_name LivelyBot
extends Node3D

var tex_sheet: Texture2D

var squash_pivot: Node3D
var sprite: Sprite3D
var shadow_disc: MeshInstance3D

var elapsed := 0.0
var walk_phase := 0.0
var blink_timer := 1.8
var blink_left := 0.0
var double_blink := false

var look_timer := 1.0
var look_dir := 0 # 0=center, 2=right, 3=left
var happy_timer := 0.0
var surprised_timer := 0.0
var squash_scale := Vector3.ONE
var facing_sign := 1.0


func _resolve_tex(file_name: String) -> Texture2D:
	var script_obj: Script = get_script() as Script
	if script_obj != null and not script_obj.resource_path.is_empty():
		var rel_path := script_obj.resource_path.get_base_dir().path_join("../assets/sprites/" + file_name).simplify_path()
		if ResourceLoader.exists(rel_path):
			return load(rel_path) as Texture2D
	return load("res://assets/sprites/" + file_name) as Texture2D


func _ready() -> void:
	tex_sheet = _resolve_tex("character_sheet.png")
	squash_pivot = Node3D.new()
	add_child(squash_pivot)

	sprite = Sprite3D.new()
	sprite.texture = tex_sheet
	sprite.hframes = 5
	sprite.frame = 0
	sprite.pixel_size = 0.0052 # 378px tall -> ~1.96m character
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.position.y = 189.0 * sprite.pixel_size
	squash_pivot.add_child(sprite)

	# Grounded soft shadow blob under feet
	shadow_disc = MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.44
	sm.bottom_radius = 0.44
	sm.height = 0.02
	sm.radial_segments = 16
	shadow_disc.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.03, 0.05, 0.06, 0.45)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_disc.material_override = smat
	shadow_disc.position.y = 0.02
	add_child(shadow_disc)


func trigger_jump_stretch() -> void:
	squash_scale = Vector3(0.84, 1.2, 0.84)


func trigger_land_squash() -> void:
	squash_scale = Vector3(1.22, 0.78, 1.22)


func trigger_happy() -> void:
	happy_timer = 1.6
	squash_scale = Vector3(1.14, 0.88, 1.14)


func trigger_surprised() -> void:
	surprised_timer = 0.9
	squash_scale = Vector3(0.88, 1.16, 0.88)


func update_life(dt: float, move_vx: float, speed_ratio: float, on_ground: bool) -> void:
	elapsed += dt

	if happy_timer > 0.0:
		happy_timer -= dt
	if surprised_timer > 0.0:
		surprised_timer -= dt

	# 1. Natural Blinking (with occasional double blink)
	if blink_left > 0.0:
		blink_left -= dt
	else:
		blink_timer -= dt
		if blink_timer <= 0.0:
			blink_left = 0.13
			if not double_blink and randf() < 0.25:
				double_blink = true
				blink_timer = 0.22
			else:
				double_blink = false
				blink_timer = randf_range(2.1, 4.0)

	# 2. Curious Eye Movement (look left/right when idle, glance in move direction when walking)
	if speed_ratio > 0.12:
		if move_vx > 0.2:
			look_dir = 2
		elif move_vx < -0.2:
			look_dir = 3
		else:
			look_dir = 0
	else:
		look_timer -= dt
		if look_timer <= 0.0:
			look_timer = randf_range(0.9, 2.1)
			var pick := randi() % 4
			look_dir = 0 if pick <= 1 else (2 if pick == 2 else 3)

	# Choose eye expression frame
	if happy_timer > 0.0:
		sprite.frame = 4 # ^ ^ happy eyes
	elif blink_left > 0.0:
		sprite.frame = 1 # blinking!
	else:
		sprite.frame = look_dir

	# Subtle horizontal flip toward movement (or center)
	if move_vx > 0.25:
		facing_sign = 1.0
	elif move_vx < -0.25:
		facing_sign = -1.0

	# 3. Lively body bounce, walk waddle, and idle breathing
	if not on_ground:
		squash_pivot.position.y = 0.05 * sin(elapsed * 14.0)
		squash_pivot.rotation.z = lerpf(squash_pivot.rotation.z, -facing_sign * 0.08, 1.0 - exp(-10.0 * dt))
		squash_pivot.rotation.x = 0.08
	elif speed_ratio > 0.08:
		walk_phase += dt * 13.0 * speed_ratio
		var s := sin(walk_phase)
		squash_pivot.position.y = absf(s) * 0.11
		squash_pivot.rotation.z = s * 0.09 # jaunty walk waddle!
		squash_pivot.rotation.x = 0.05
	else:
		var breath := sin(elapsed * 2.6)
		var sway := sin(elapsed * 1.3)
		squash_pivot.position.y = breath * 0.025
		squash_pivot.rotation.z = lerpf(squash_pivot.rotation.z, sway * 0.028, 1.0 - exp(-8.0 * dt))
		squash_pivot.rotation.x = lerpf(squash_pivot.rotation.x, breath * 0.02, 1.0 - exp(-8.0 * dt))

	# 4. Squash & stretch spring recovery
	squash_scale = squash_scale.lerp(Vector3.ONE, 1.0 - exp(-12.0 * dt))
	squash_pivot.scale = squash_scale
	shadow_disc.visible = on_ground
