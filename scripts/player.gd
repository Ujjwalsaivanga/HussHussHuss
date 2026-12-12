class_name Player
extends CharacterBody2D

signal nearest_changed(item: Interactable)
signal action_interact(target: Interactable)

const MOVE_SPEED := 142.0
const JUMP_VEL := -255.0
const GRAVITY := 700.0

var sprite: Sprite2D
var col_shape: CollisionShape2D
var interact_area: Area2D
var facing: int = 1
var nearest_item: Interactable = null
var movement_locked: bool = false
var min_x: float = -616.0
var max_x: float = 640.0

var _coyote_timer: float = 0.0
var _jump_buffer: float = 0.0
var _anim_timer: float = 0.0
var _step_timer: float = 0.0
var _walk_frame: int = 0
var _prev_on_floor: bool = false

# Ambient idle blink (brief and occasional, staggered from cat)
var _blink_cooldown: float = 2.8
var _blink_duration: float = 0.0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 2

	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = PixelArt.get_tex("girl_idle")
	sprite.position = Vector2(0, -16)
	add_child(sprite)

	col_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 26)
	col_shape.shape = rect
	col_shape.position = Vector2(0, -13)
	add_child(col_shape)

	interact_area = Area2D.new()
	interact_area.collision_layer = 0
	interact_area.collision_mask = 4
	interact_area.monitoring = true
	interact_area.monitorable = false
	var area_col := CollisionShape2D.new()
	var area_rect := RectangleShape2D.new()
	area_rect.size = Vector2(44, 42)
	area_col.shape = area_rect
	area_col.position = Vector2(0, -16)
	interact_area.add_child(area_col)
	add_child(interact_area)

func _physics_process(delta: float) -> void:
	if movement_locked or GameState.is_modal_open:
		velocity.x = 0.0
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		move_and_slide()
		_update_idle_blink(delta, true)
		return

	var on_floor := is_on_floor()
	if on_floor:
		_coyote_timer = 0.1
		if not _prev_on_floor and velocity.y > 40.0:
			SoundManager.play_sfx("step", -12.0, 0.85)
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)
	_prev_on_floor = on_floor

	if Input.is_action_just_pressed("jump"):
		_jump_buffer = 0.1
	else:
		_jump_buffer = maxf(_jump_buffer - delta, 0.0)

	var dir := Input.get_axis("move_left", "move_right")
	if absf(dir) > 0.05:
		facing = 1 if dir > 0.0 else -1
		sprite.flip_h = facing < 0
	velocity.x = dir * MOVE_SPEED

	if _jump_buffer > 0.0 and _coyote_timer > 0.0:
		velocity.y = JUMP_VEL
		_jump_buffer = 0.0
		_coyote_timer = 0.0
		SoundManager.play_sfx("jump", -13.0)

	if not on_floor:
		velocity.y += GRAVITY * delta

	move_and_slide()
	position.x = clampf(position.x, min_x, max_x)

	_update_animation(delta, dir, on_floor)
	_update_nearest_interactable()

func _unhandled_input(event: InputEvent) -> void:
	if movement_locked or GameState.is_modal_open:
		return
	if event.is_action_pressed("interact"):
		action_interact.emit(nearest_item)

func _update_animation(delta: float, dir: float, on_floor: bool) -> void:
	if not on_floor:
		sprite.texture = PixelArt.get_tex("girl_jump")
		return

	if absf(dir) > 0.1:
		_anim_timer += delta
		_step_timer += delta
		if _anim_timer >= 0.15:
			_anim_timer = 0.0
			_walk_frame = 1 - _walk_frame
		if _step_timer >= 0.25:
			_step_timer = 0.0
			SoundManager.play_sfx("step", -17.0, randf_range(0.94, 1.06))
		sprite.texture = PixelArt.get_tex("girl_walk" + str(_walk_frame + 1))
	else:
		_step_timer = 0.12
		_update_idle_blink(delta, false)

func _update_idle_blink(delta: float, force_idle: bool) -> void:
	if _blink_duration > 0.0:
		_blink_duration -= delta
		sprite.texture = PixelArt.get_tex("girl_blink")
		return
	_blink_cooldown -= delta
	if _blink_cooldown <= 0.0:
		_blink_duration = 0.14
		_blink_cooldown = randf_range(3.0, 5.2)
		sprite.texture = PixelArt.get_tex("girl_blink")
	elif force_idle or sprite.texture != PixelArt.get_tex("girl_idle"):
		sprite.texture = PixelArt.get_tex("girl_idle")

func _update_nearest_interactable() -> void:
	var best: Interactable = null
	var best_dist := 999999.0
	var my_center := position + Vector2(0, -14)
	for area_node in interact_area.get_overlapping_areas():
		if not area_node.has_meta("interactable"):
			continue
		var item := area_node.get_meta("interactable") as Interactable
		if item == null or not item.visible:
			continue
		var item_center := item.position + Vector2(0, -item.bounds_size.y * 0.5)
		var dist := my_center.distance_to(item_center)
		if dist < best_dist:
			best_dist = dist
			best = item

	if best != nearest_item:
		if nearest_item != null and is_instance_valid(nearest_item):
			nearest_item.set_highlighted(false)
		nearest_item = best
		if nearest_item != null:
			nearest_item.set_highlighted(true)
		nearest_changed.emit(nearest_item)
