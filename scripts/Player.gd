extends CharacterBody2D
class_name Player

const MOVE_SPEED := 115.0
const GIRL_TEX_PATH := "res://assets/characters/girl.png"
const TORCH_1_PATH := "res://assets/items/torch_1.png"
const TORCH_4_PATH := "res://assets/items/torch_4.png"
const TORCH_5_PATH := "res://assets/items/torch_5.png"
const BROOM_TEX_PATH := "res://assets/attic/broom_0.png"

@export var darkness_light_enabled: bool = false

var facing_dir: Vector2 = Vector2.LEFT
var facing_angle: float = PI
var movement_locked: bool = false
var _walk_time: float = 0.0
var _idle_time: float = 0.0
var _flicker_time: float = 0.0
var _footstep_timer: float = 0.0
var _base_sprite_y: float = -38.0

var _torch_tex_1: Texture2D
var _torch_tex_4: Texture2D
var _torch_tex_5: Texture2D
var _broom_tex: Texture2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var shadow_sprite: Sprite2D = $Shadow
@onready var cone_light: PointLight2D = $FlashlightCone
@onready var ambient_light: PointLight2D = $AmbientGlow
@onready var held_torch: Sprite2D = $HeldTorch
@onready var torch_light: PointLight2D = $TorchLight

var missing_assets: Array[String] = []


func _ready() -> void:
	_setup_girl_sprite()
	_setup_shadow()
	_setup_lights()
	_setup_held_torch()
	set_darkness_light_enabled(darkness_light_enabled)
	var gs := get_node_or_null("/root/GameState")
	if gs != null and not gs.held_item_changed.is_connected(_on_held_item_changed):
		gs.held_item_changed.connect(_on_held_item_changed)
	_refresh_held_torch()


func set_darkness_light_enabled(enabled: bool) -> void:
	darkness_light_enabled = enabled
	if cone_light:
		cone_light.enabled = enabled
	if ambient_light:
		ambient_light.enabled = enabled
	_refresh_held_torch()


func set_facing(dir: Vector2) -> void:
	if dir.length_squared() < 0.001:
		return
	facing_dir = dir.normalized()
	facing_angle = atan2(facing_dir.y, facing_dir.x)
	if sprite and absf(facing_dir.x) > 0.05:
		sprite.flip_h = facing_dir.x < 0.0
	if cone_light:
		cone_light.rotation = facing_angle
	_update_held_torch_transform()


func _physics_process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_idle_time += dt
	_flicker_time += dt

	var input_vec := Vector2.ZERO if movement_locked else _read_move_input()
	if input_vec.length_squared() > 0.0:
		input_vec = input_vec.normalized()
		velocity = input_vec * MOVE_SPEED
		_walk_time += dt

		facing_dir = input_vec
		facing_angle = atan2(facing_dir.y, facing_dir.x)
		if absf(input_vec.x) > 0.05:
			sprite.flip_h = input_vec.x < 0.0
	else:
		velocity = Vector2.ZERO
		_walk_time = 0.0

	move_and_slide()

	if velocity.length_squared() > 4.0 and not movement_locked:
		_footstep_timer -= dt
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.28
			var am := get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("PlaySFX"):
				am.PlaySFX("footsteps", "player_run")
	else:
		_footstep_timer = 0.0

	var bob := 0.0
	if velocity.length_squared() > 1.0:
		bob = -roundf(absf(sin(_walk_time * 12.0)) * 2.0)
	else:
		bob = -1.0 if sin(_idle_time * 2.4) > 0.3 else 0.0
	sprite.position.y = _base_sprite_y + bob

	if cone_light and cone_light.enabled:
		cone_light.rotation = lerp_angle(cone_light.rotation, facing_angle, minf(1.0, dt * 16.0))

	_update_held_torch_visual(bob)


func _on_held_item_changed(_item_id: String) -> void:
	_refresh_held_torch()


func _get_held_item() -> String:
	var gs := get_node_or_null("/root/GameState")
	return String(gs.held_item) if gs != null else ""


func _refresh_held_torch() -> void:
	if held_torch == null:
		return
	var held := _get_held_item()
	var show_unlit := held == "torch_unlit"
	var show_lit := held == "torch_lit"
	var show_broom := held == "clean_broom"
	held_torch.visible = show_unlit or show_lit or show_broom
	if show_broom:
		held_torch.scale = Vector2(0.62, 0.62)
	else:
		held_torch.scale = Vector2(0.18, 0.18)
	if torch_light != null:
		torch_light.enabled = darkness_light_enabled and show_lit
	_update_held_torch_transform()


func _update_held_torch_transform() -> void:
	if held_torch == null:
		return
	var side := -1.0 if (sprite != null and sprite.flip_h) else 1.0
	held_torch.position.x = side * 12.0
	held_torch.rotation = side * 0.14


func _update_held_torch_visual(bob: float) -> void:
	if held_torch == null or not held_torch.visible:
		return
	_update_held_torch_transform()
	held_torch.position.y = -28.0 + bob
	if torch_light != null:
		torch_light.position = held_torch.position + Vector2(0.0, -8.0)

	var held := _get_held_item()
	if held == "torch_lit":
		var frame_idx := int(floor(_flicker_time * 8.0)) % 2
		held_torch.texture = _torch_tex_4 if frame_idx == 0 else _torch_tex_5
		if torch_light != null:
			torch_light.enabled = darkness_light_enabled
			if torch_light.enabled:
				var jitter := 0.14 * sin(_flicker_time * 19.0) + 0.08 * cos(_flicker_time * 31.0)
				torch_light.energy = clampf(1.05 + jitter, 0.8, 1.3)
	elif held == "clean_broom":
		held_torch.texture = _broom_tex
		if torch_light != null:
			torch_light.enabled = false
	else:
		held_torch.texture = _torch_tex_1
		if torch_light != null:
			torch_light.enabled = false


func _read_move_input() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1.0
	return v


func _setup_girl_sprite() -> void:
	var tex := _load_tex(GIRL_TEX_PATH)
	if tex != null:
		sprite.texture = tex
		_base_sprite_y = -float(tex.get_height()) * 0.5 + 2.0
		sprite.position = Vector2(0.0, _base_sprite_y)
	else:
		missing_assets.append(GIRL_TEX_PATH)
		sprite.texture = _create_placeholder_tex(22, 54, Color("#f2c14e"))
		_base_sprite_y = -27.0
		sprite.position = Vector2(0.0, _base_sprite_y)
	sprite.flip_h = facing_dir.x < 0.0


func _setup_shadow() -> void:
	shadow_sprite.texture = _create_oval_shadow_tex(22, 9, 0.34)
	shadow_sprite.position = Vector2(0.0, 0.0)


func _setup_lights() -> void:
	cone_light.texture = _create_cone_light_texture(256, 120.0, 90.0)
	cone_light.position = Vector2(0.0, -26.0)
	cone_light.color = Color(1.0, 0.92, 0.75, 1.0)
	cone_light.energy = 1.85
	cone_light.rotation = facing_angle
	cone_light.blend_mode = Light2D.BLEND_MODE_ADD

	ambient_light.texture = _create_radial_light_texture(64, 24.0)
	ambient_light.position = Vector2(0.0, -24.0)
	ambient_light.color = Color(0.90, 0.93, 1.0, 1.0)
	ambient_light.energy = 0.78
	ambient_light.blend_mode = Light2D.BLEND_MODE_ADD


func _setup_held_torch() -> void:
	_torch_tex_1 = _load_tex(TORCH_1_PATH)
	_torch_tex_4 = _load_tex(TORCH_4_PATH)
	_torch_tex_5 = _load_tex(TORCH_5_PATH)
	_broom_tex = _load_tex(BROOM_TEX_PATH)
	if _torch_tex_1 == null:
		_torch_tex_1 = _create_placeholder_tex(10, 32, Color("#7c4b32"))
	if _torch_tex_4 == null:
		_torch_tex_4 = _create_placeholder_tex(12, 36, Color("#ff8a24"))
	if _torch_tex_5 == null:
		_torch_tex_5 = _create_placeholder_tex(12, 36, Color("#ffb647"))
	if _broom_tex == null:
		_broom_tex = _create_placeholder_tex(14, 44, Color("#8f643e"))

	held_torch.texture = _torch_tex_1
	held_torch.scale = Vector2(0.18, 0.18)
	held_torch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	held_torch.visible = false

	if torch_light != null:
		torch_light.texture = _create_radial_light_texture(96, 46.0)
		torch_light.position = Vector2(0.0, -40.0)
		torch_light.color = Color(1.0, 0.56, 0.18, 1.0)
		torch_light.energy = 0.95
		torch_light.blend_mode = Light2D.BLEND_MODE_ADD
		torch_light.enabled = false


static func _create_cone_light_texture(size: int, max_len: float, cone_deg: float) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size * 0.5, size * 0.5)
	var half_rad := deg_to_rad(cone_deg * 0.5)
	var inner_rad := deg_to_rad(cone_deg * 0.5 - 8.0)

	for y in range(size):
		for x in range(size):
			var dvec := Vector2(float(x), float(y)) - center
			var dist := dvec.length()
			if dist > max_len:
				img.set_pixel(x, y, Color(1, 1, 1, 0))
				continue

			var radial := 1.0 - clampf(dist / max_len, 0.0, 1.0)
			radial = pow(radial, 0.72)

			var ang := absf(atan2(dvec.y, dvec.x))
			var ang_factor := 1.0
			if dist > 4.0:
				ang_factor = 1.0 - smoothstep(inner_rad, half_rad, ang)

			var alpha := clampf(radial * ang_factor, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))

	return ImageTexture.create_from_image(img)


static func _create_radial_light_texture(size: int, radius: float) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size * 0.5, size * 0.5)
	for y in range(size):
		for x in range(size):
			var dist := Vector2(float(x), float(y)).distance_to(center)
			var t := clampf(1.0 - dist / radius, 0.0, 1.0)
			var alpha := t * t
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(img)


static func _create_oval_shadow_tex(w: int, h: int, max_alpha: float) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rx := float(w) * 0.5
	var ry := float(h) * 0.5
	for y in range(h):
		for x in range(w):
			var nx := (float(x) + 0.5 - rx) / rx
			var ny := (float(y) + 0.5 - ry) / ry
			var d := sqrt(nx * nx + ny * ny)
			var a := clampf(1.0 - d, 0.0, 1.0) * max_alpha
			img.set_pixel(x, y, Color(0.0, 0.0, 0.0, a))
	return ImageTexture.create_from_image(img)


static func _create_placeholder_tex(w: int, h: int, col: Color) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(col)
	return ImageTexture.create_from_image(img)


static func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null
