class_name LivelyCat
extends Node3D

var tex_cat: Texture2D = preload("res://assets/sprites/cat_sheet.png")

var squash_pivot: Node3D
var sprite: Sprite3D
var shadow_disc: MeshInstance3D
var active_ring: MeshInstance3D
var thought_lbl: Label3D

var elapsed := 0.0
var walk_phase := 0.0
var blink_timer := 1.5
var blink_left := 0.0
var happy_timer := 0.0
var thought_timer := 0.0
var chatter_timer := 3.5
var squash_scale := Vector3.ONE
var facing_sign := 1.0


func _ready() -> void:
	squash_pivot = Node3D.new()
	add_child(squash_pivot)

	sprite = Sprite3D.new()
	sprite.texture = tex_cat
	sprite.hframes = 5
	sprite.frame = 0
	sprite.pixel_size = 0.056 # 18px tall -> ~1.0m cute companion cat
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.position.y = 9.0 * sprite.pixel_size
	squash_pivot.add_child(sprite)

	shadow_disc = MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.34
	sm.bottom_radius = 0.34
	sm.height = 0.02
	sm.radial_segments = 14
	shadow_disc.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.03, 0.05, 0.06, 0.42)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_disc.material_override = smat
	shadow_disc.position.y = 0.02
	add_child(shadow_disc)

	active_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.52
	active_ring.mesh = tm
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color("#ffaa3b")
	active_ring.material_override = rmat
	active_ring.position.y = 0.05
	active_ring.visible = false
	add_child(active_ring)

	thought_lbl = Label3D.new()
	thought_lbl.pixel_size = 0.012
	thought_lbl.font_size = 28
	thought_lbl.outline_size = 6
	thought_lbl.modulate = Color("#ffd28a")
	thought_lbl.position = Vector3(0.0, 1.35, 0.1)
	thought_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	thought_lbl.text = ""
	add_child(thought_lbl)


func set_active(is_active: bool) -> void:
	active_ring.visible = is_active


func say(txt: String, dur: float = 1.5) -> void:
	thought_lbl.text = txt
	thought_timer = dur


func trigger_jump_stretch() -> void:
	squash_scale = Vector3(0.8, 1.25, 0.8)


func trigger_land_squash() -> void:
	squash_scale = Vector3(1.24, 0.76, 1.24)


func trigger_happy() -> void:
	happy_timer = 1.4
	squash_scale = Vector3(1.18, 0.85, 1.18)


func update_life(dt: float, move_vx: float, speed_ratio: float, on_ground: bool, look_toward_x: float) -> void:
	elapsed += dt

	if happy_timer > 0.0:
		happy_timer -= dt
	if thought_timer > 0.0:
		thought_timer -= dt
		if thought_timer <= 0.0:
			thought_lbl.text = ""

	# Occasional idle cat curiosity chatter
	if not active_ring.visible and thought_timer <= 0.0:
		chatter_timer -= dt
		if chatter_timer <= 0.0:
			chatter_timer = randf_range(4.0, 7.5)
			var lines := ["Mrow?", "Purr~", "*twitch*", "?!"]
			say(lines[randi() % lines.size()], 1.3)

	if active_ring.visible:
		active_ring.scale = Vector3.ONE * (1.0 + 0.09 * sin(elapsed * 5.5))

	if blink_left > 0.0:
		blink_left -= dt
	else:
		blink_timer -= dt
		if blink_timer <= 0.0:
			blink_left = 0.14
			blink_timer = randf_range(1.8, 3.6)

	if absf(move_vx) > 0.25:
		facing_sign = 1.0 if move_vx > 0.0 else -1.0
	elif not active_ring.visible:
		facing_sign = 1.0 if look_toward_x >= position.x else -1.0

	sprite.flip_h = (facing_sign > 0.0) # cat sprite faces left natively

	if happy_timer > 0.0:
		sprite.frame = 4
	elif blink_left > 0.0 and speed_ratio < 0.1:
		sprite.frame = 1
	elif speed_ratio > 0.1:
		walk_phase += dt * 14.0 * speed_ratio
		sprite.frame = 2 if int(walk_phase) % 2 == 0 else 3
	else:
		sprite.frame = 0

	if not on_ground:
		squash_pivot.position.y = 0.04 * sin(elapsed * 16.0)
		squash_pivot.rotation.z = -facing_sign * 0.12
	elif speed_ratio > 0.1:
		squash_pivot.position.y = absf(sin(walk_phase)) * 0.08
		squash_pivot.rotation.z = sin(walk_phase) * 0.08
	else:
		var purr := sin(elapsed * 3.5)
		squash_pivot.position.y = purr * 0.02
		squash_pivot.rotation.z = sin(elapsed * 1.8) * 0.03

	squash_scale = squash_scale.lerp(Vector3.ONE, 1.0 - exp(-12.0 * dt))
	squash_pivot.scale = squash_scale
	shadow_disc.visible = on_ground
