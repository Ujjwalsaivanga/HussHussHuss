extends CharacterBody2D
class_name Player

const MOVE_SPEED := 115.0
const GIRL_TEX_PATH := "res://assets/characters/girl.png"
const TORCH_1_PATH := "res://assets/items/torch_1.png"
const TORCH_4_PATH := "res://assets/items/torch_4.png"
const TORCH_5_PATH := "res://assets/items/torch_5.png"
const BROOM_TEX_PATH := "res://assets/attic/broom_0.png"

# ── Emotions ──────────────────────────────────────────────────────────────────
enum Emotion { NEUTRAL, HAPPY, SAD, FEARED }

# Eye overlay layout on the 31×80 sprite.
# The eyes sit roughly at y=14 from the sprite top; sprite pivot is bottom-center,
# so local offset from the Sprite2D node is about (0, +14 - 40) = (0, -26).
# We fine-tune here: x offsets for left/right eye, y row, and eye width/height.
const _EYE_OFFSET_Y    := -26.0   # local Y of the eye row on the character
const _EYE_L_X         := -4.5    # local X of left  eye centre
const _EYE_R_X         :=  4.5    # local X of right eye centre
const _EYE_W           :=  3      # pixels wide per eye
const _EYE_H           :=  4      # pixels tall per eye (rows 22..25 on girl.png)
const _EYE_OVERLAY_W   := 31      # overlay canvas same width as sprite
const _EYE_OVERLAY_H   := 80      # overlay canvas same height as sprite

# Blink timing
const _BLINK_INTERVAL_MIN := 1.8
const _BLINK_INTERVAL_MAX := 3.2
const _BLINK_CLOSE_TIME   := 0.09   # seconds to fully close
const _BLINK_OPEN_TIME    := 0.12   # seconds to fully open

@export var darkness_light_enabled: bool = false

signal obstacle_bumped

var facing_dir: Vector2 = Vector2.LEFT
var facing_angle: float = PI
var movement_locked: bool = false
var movement_speed_scale: float = 1.0
var visual_height_offset: float = 0.0
var _hop_height_offset: float = 0.0
var is_hopping: bool = false
var is_stumbling: bool = false
var _hop_timer: float = 0.0
var _stumble_timer: float = 0.0
var _bump_cooldown: float = 0.0
var _walk_time: float = 0.0
var _idle_time: float = 0.0
var _flicker_time: float = 0.0
var _footstep_timer: float = 0.0
var _base_sprite_y: float = -38.0

# Blink state
var _blink_timer: float = 0.0        # counts down to next blink
var _blink_phase: float = -1.0       # -1 = not blinking; 0..1 = blink progress
var _blink_closing: bool = true      # true = closing, false = opening

# Emotion state
var _current_emotion: Emotion = Emotion.NEUTRAL
var _eye_overlay_dirty: bool = true  # redraw on first frame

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
@onready var eye_overlay: Sprite2D = $EyeOverlay

var missing_assets: Array[String] = []


func _ready() -> void:
	collision_mask = 1 | 8
	_setup_girl_sprite()
	_setup_shadow()
	_setup_lights()
	_setup_held_torch()
	_setup_eye_overlay()
	set_darkness_light_enabled(darkness_light_enabled)
	var gs := get_node_or_null("/root/GameState")
	if gs != null and not gs.held_item_changed.is_connected(_on_held_item_changed):
		gs.held_item_changed.connect(_on_held_item_changed)
	if gs != null and not gs.story_step_changed.is_connected(_on_story_step_changed):
		gs.story_step_changed.connect(_on_story_step_changed)
	_refresh_held_torch()
	_reset_blink_timer()


# ── Public API ─────────────────────────────────────────────────────────────────

## Set the character's emotional expression.
## Emotion.NEUTRAL  — default calm eyes
## Emotion.HAPPY    — curved upward / sparkling eyes
## Emotion.SAD      — downward-angled droopy eyes
## Emotion.FEARED   — wide open round eyes with tiny pupils
func set_emotion(emotion: Emotion) -> void:
	if _current_emotion == emotion:
		return
	_current_emotion = emotion
	_eye_overlay_dirty = true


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
	if eye_overlay:
		eye_overlay.flip_h = sprite.flip_h
	if cone_light:
		cone_light.rotation = facing_angle
	_update_held_torch_transform()


func start_hop() -> bool:
	if is_hopping or movement_locked:
		return false
	is_hopping = true
	_hop_timer = 0.0
	collision_mask = 1
	return true


func trigger_stumble(dur: float = 0.10) -> void:
	_stumble_timer = maxf(_stumble_timer, dur)
	is_stumbling = true


func _physics_process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_idle_time += dt
	_flicker_time += dt
	_bump_cooldown = maxf(0.0, _bump_cooldown - dt)

	if is_hopping:
		_hop_timer += dt
		var p := clampf(_hop_timer / 0.30, 0.0, 1.0)
		_hop_height_offset = -roundf(14.0 * sin(PI * p))
		if shadow_sprite != null:
			var sc := lerpf(1.0, 0.72, sin(PI * p))
			shadow_sprite.scale = Vector2(sc, sc)
		if _hop_timer >= 0.30:
			is_hopping = false
			_hop_height_offset = 0.0
			if shadow_sprite != null:
				shadow_sprite.scale = Vector2.ONE
			collision_mask = 1 | 8
			_check_landing_stumble()
	else:
		_hop_height_offset = 0.0

	if _stumble_timer > 0.0:
		_stumble_timer = maxf(0.0, _stumble_timer - dt)
		is_stumbling = _stumble_timer > 0.0

	var gs_spd := get_node_or_null("/root/GameState")
	var user_speed := float(gs_spd.get("player_speed_multiplier")) if gs_spd != null else 1.0
	var eff_speed_scale := movement_speed_scale * user_speed * (0.28 if is_stumbling else 1.0)
	var input_vec := Vector2.ZERO if movement_locked else _read_move_input()
	if input_vec.length_squared() > 0.0:
		input_vec = input_vec.normalized()
		velocity = input_vec * MOVE_SPEED * eff_speed_scale
		_walk_time += dt

		facing_dir = input_vec
		facing_angle = atan2(facing_dir.y, facing_dir.x)
		if absf(input_vec.x) > 0.05:
			sprite.flip_h = input_vec.x < 0.0
			if eye_overlay:
				eye_overlay.flip_h = sprite.flip_h
	else:
		velocity = Vector2.ZERO
		_walk_time = 0.0

	move_and_slide()
	if _bump_cooldown <= 0.0 and velocity.length_squared() > 16.0:
		for ci in range(get_slide_collision_count()):
			var col := get_slide_collision(ci)
			var collider := col.get_collider() if col != null else null
			if collider != null and collider.is_in_group("chase_obstacle"):
				_bump_cooldown = 0.65
				obstacle_bumped.emit()
				break

	if velocity.length_squared() > 4.0 and not movement_locked:
		_footstep_timer -= dt
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.24 if _is_chase_active() else 0.28
			var am := get_node_or_null("/root/AudioManager")
			if am != null:
				if _is_chase_active() and am.has_method("PlayNamedSFX"):
					am.PlayNamedSFX("footsteps_heavy", "footsteps")
				elif am.has_method("PlaySFX"):
					am.PlaySFX("footsteps", "player_run")
	else:
		_footstep_timer = 0.0

	var bob := 0.0
	if velocity.length_squared() > 1.0:
		bob = -roundf(absf(sin(_walk_time * 12.0)) * 2.0)
	else:
		bob = -1.0 if sin(_idle_time * 2.4) > 0.3 else 0.0
	sprite.position.y = _base_sprite_y + bob + visual_height_offset + _hop_height_offset

	# Sync eye overlay position with the body sprite
	if eye_overlay:
		eye_overlay.position.y = _base_sprite_y + bob + visual_height_offset + _hop_height_offset

	if cone_light and cone_light.enabled:
		cone_light.rotation = lerp_angle(cone_light.rotation, facing_angle, minf(1.0, dt * 16.0))

	_update_held_torch_visual(bob)
	_update_blink(dt)


func _is_chase_active() -> bool:
	var gs := get_node_or_null("/root/GameState")
	return gs != null and bool(gs.get("chase_active"))


func _check_landing_stumble() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for obs in tree.get_nodes_in_group("chase_obstacle"):
		if not is_instance_valid(obs) or not obs is Node2D:
			continue
		var obs_node := obs as Node2D
		var half_sz: Vector2 = obs.get_meta("half_extents", Vector2(14.0, 8.0))
		var diff := Vector2(absf(global_position.x - obs_node.global_position.x), absf((global_position.y - 4.0) - obs_node.global_position.y))
		if diff.x <= half_sz.x + 10.0 and diff.y <= half_sz.y + 8.0:
			trigger_stumble(0.10)
			obstacle_bumped.emit()
			break


func _on_held_item_changed(_item_id: String) -> void:
	_refresh_held_torch()


## Automatically shift the character's expression as the story progresses.
## Step 0-1: gravity flipped world → feared
## Step 2-3: mid-story, things are eerie → sad / unsettled
## Step 4+:  gravity restored, light returns → happy
func _on_story_step_changed(new_step: int) -> void:
	match new_step:
		0, 1:
			set_emotion(Emotion.FEARED)
		2, 3:
			set_emotion(Emotion.SAD)
		_:
			set_emotion(Emotion.HAPPY)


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
	held_torch.position.y = -28.0 + bob + visual_height_offset + _hop_height_offset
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


# ── Blink & Emotion internals ──────────────────────────────────────────────────

func _reset_blink_timer() -> void:
	_blink_timer = randf_range(_BLINK_INTERVAL_MIN, _BLINK_INTERVAL_MAX)
	_blink_phase = -1.0
	_blink_closing = true


func _update_blink(dt: float) -> void:
	if _blink_phase < 0.0:
		_blink_timer -= dt
		if _blink_timer <= 0.0:
			_blink_phase = 0.0
			_blink_closing = true
			_eye_overlay_dirty = true
	else:
		var prev_phase := _blink_phase
		if _blink_closing:
			_blink_phase = minf(_blink_phase + dt / _BLINK_CLOSE_TIME, 1.0)
			if _blink_phase >= 1.0 and prev_phase < 1.0:
				_blink_closing = false
			_eye_overlay_dirty = true
		else:
			_blink_phase = minf(_blink_phase + dt / _BLINK_OPEN_TIME, 1.0)
			_eye_overlay_dirty = true
			if _blink_phase >= 1.0:
				_blink_phase = -1.0
				_reset_blink_timer()

	if _eye_overlay_dirty and eye_overlay != null:
		_eye_overlay_dirty = false
		var lid := _blink_lid_fraction()
		eye_overlay.texture = _build_eye_overlay(_current_emotion, lid)


## Returns how much of the eye is covered by the eyelid (0.0 = fully open, 1.0 = fully closed).
func _blink_lid_fraction() -> float:
	if _blink_phase < 0.0:
		return 0.0
	if _blink_closing:
		return _blink_phase
	else:
		return 1.0 - _blink_phase


func _setup_eye_overlay() -> void:
	if eye_overlay == null:
		return
	eye_overlay.z_index = 0
	eye_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	eye_overlay.flip_h = sprite.flip_h
	eye_overlay.texture = _build_eye_overlay(_current_emotion, 0.0)


## Builds a 31×80 pixel RGBA overlay that paints the blue eyes & blink lids on top of girl.png.
## `eye_overlay.flip_h` already mirrors horizontally, so coordinates stay in unflipped sprite space.
func _build_eye_overlay(emotion: Emotion, lid: float) -> ImageTexture:
	var img := Image.create(_EYE_OVERLAY_W, _EYE_OVERLAY_H, false, Image.FORMAT_RGBA8)

	# Exact eye coordinates on girl.png (31×80):
	# Left eye: x = 9..12 (sclera x=9, blue iris/pupil x=10..12), y = 22..25
	# Right eye: x = 18..21 (blue iris/pupil x=18..20, sclera x=21), y = 22..25
	var eye_top := 22
	var lx := 11
	var rx := 19

	# Exact peach face skin tone & dark lash colour from girl.png
	var skin := Color(1.0, 245.0 / 255.0, 233.0 / 255.0, 1.0)
	var lash := Color(0.16, 0.11, 0.12, 1.0)
	var lid_px: int = roundi(lid * float(_EYE_H))  # 0..4 rows covered

	match emotion:
		Emotion.NEUTRAL:
			_draw_eye_neutral(img, lx, rx, eye_top, lid_px, skin, lash)
		Emotion.HAPPY:
			_draw_eye_happy(img, lx, rx, eye_top, lid_px, skin, lash)
		Emotion.SAD:
			_draw_eye_sad(img, lx, rx, eye_top, lid_px, skin, lash)
		Emotion.FEARED:
			_draw_eye_feared(img, lx, rx, eye_top, lid_px, skin, lash)

	return ImageTexture.create_from_image(img)


# ── Eye shape painters (each writes onto img in-place) ────────────────────────

func _draw_lid(img: Image, ex: int, eye_top: int, lid_px: int, skin: Color, lash: Color) -> void:
	if lid_px <= 0:
		return
	for row in range(lid_px):
		var col := lash if (row == lid_px - 1 and lid_px >= _EYE_H - 1) else skin
		for dx in range(-2, 3):
			_safe_set(img, ex + dx, eye_top + row, col)


## NEUTRAL — girl.png's natural blue eyes (dark top pupil, bright blue #4d98cf lower iris, white outer sclera)
func _draw_eye_neutral(img: Image, lx: int, rx: int, eye_top: int, lid_px: int, skin: Color, lash: Color) -> void:
	var pupil := Color(34.0 / 255.0, 45.0 / 255.0, 63.0 / 255.0, 1.0)
	var blue  := Color(77.0 / 255.0, 152.0 / 255.0, 207.0 / 255.0, 1.0)
	var white := Color(254.0 / 255.0, 253.0 / 255.0, 249.0 / 255.0, 1.0)
	for pair in [[lx, -2], [rx, 2]]:
		var ex: int = pair[0]
		var sclera_dx: int = pair[1]
		for dy in range(4):
			_safe_set(img, ex + sclera_dx, eye_top + dy, white)
			for dx in range(-1, 2):
				_safe_set(img, ex + dx, eye_top + dy, pupil if dy < 2 else blue)
		_draw_lid(img, ex, eye_top, lid_px, skin, lash)


## HAPPY — curved upward happy blue eyes with white sparkle
func _draw_eye_happy(img: Image, lx: int, rx: int, eye_top: int, lid_px: int, skin: Color, lash: Color) -> void:
	var blue  := Color(77.0 / 255.0, 152.0 / 255.0, 207.0 / 255.0, 1.0)
	var shine := Color(1.0, 1.0, 1.0, 1.0)
	for ex in [lx, rx]:
		# Clear base eye area with skin, then draw happy arc
		for dy in range(4):
			for dx in range(-2, 3):
				_safe_set(img, ex + dx, eye_top + dy, skin)
		for dx in range(-1, 2):
			_safe_set(img, ex + dx, eye_top + 1, blue)
		_safe_set(img, ex - 1, eye_top + 2, blue)
		_safe_set(img, ex + 1, eye_top + 2, blue)
		_safe_set(img, ex - 1, eye_top + 1, shine)
		_draw_lid(img, ex, eye_top, lid_px, skin, lash)


## SAD — droopy blue eyes with watery sheen
func _draw_eye_sad(img: Image, lx: int, rx: int, eye_top: int, lid_px: int, skin: Color, lash: Color) -> void:
	var pupil := Color(34.0 / 255.0, 45.0 / 255.0, 63.0 / 255.0, 1.0)
	var blue  := Color(77.0 / 255.0, 152.0 / 255.0, 207.0 / 255.0, 1.0)
	var gloss := Color(0.75, 0.88, 1.0, 1.0)
	for ex in [lx, rx]:
		for dy in range(4):
			for dx in range(-1, 2):
				_safe_set(img, ex + dx, eye_top + dy, pupil if dy < 2 else blue)
		_safe_set(img, ex - 1, eye_top, skin)
		_safe_set(img, ex + 1, eye_top + 3, gloss)
		_draw_lid(img, ex, eye_top, lid_px, skin, lash)


## FEARED — wide-open blue eyes with white sclera and small dark pupils
func _draw_eye_feared(img: Image, lx: int, rx: int, eye_top: int, lid_px: int, skin: Color, lash: Color) -> void:
	var sclera := Color(1.0, 0.99, 0.97, 1.0)
	var blue   := Color(77.0 / 255.0, 152.0 / 255.0, 207.0 / 255.0, 1.0)
	var pupil  := Color(26.0 / 255.0, 32.0 / 255.0, 48.0 / 255.0, 1.0)
	for ex in [lx, rx]:
		for dy in range(4):
			for dx in range(-2, 3):
				_safe_set(img, ex + dx, eye_top + dy, sclera)
		for dy in range(1, 3):
			for dx in range(-1, 2):
				_safe_set(img, ex + dx, eye_top + dy, blue)
		_safe_set(img, ex, eye_top + 1, pupil)
		_safe_set(img, ex - 1, eye_top + 1, sclera)
		_draw_lid(img, ex, eye_top, lid_px, skin, lash)


func _safe_set(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
		img.set_pixel(x, y, col)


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
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.get("touch_move_vec") is Vector2:
		var tv := gs.get("touch_move_vec") as Vector2
		if tv.length_squared() > 0.001:
			v += tv
	return v.limit_length(1.0)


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
	_eye_overlay_dirty = true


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
