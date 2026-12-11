class_name Player
extends CharacterBody2D

signal nearest_changed(item: Interactable)
signal action_interact(target: Interactable)
signal action_drop_or_rotate(target: Interactable, dir: int)

const MOVE_SPEED := 125.0
const JUMP_VEL := -238.0
const GRAVITY := 680.0

var sprite: Sprite2D
var col_shape: CollisionShape2D
var interact_area: Area2D
var facing: int = 1
var held_item: Interactable = null
var nearest_item: Interactable = null

var _coyote_timer: float = 0.0
var _jump_buffer: float = 0.0
var _anim_timer: float = 0.0
var _step_timer: float = 0.0
var _walk_frame: int = 0
var _prev_on_floor: bool = false

func _ready() -> void:
	collision_layer = 1
	collision_mask = 2

	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = PixelArt.get_tex("player_idle")
	sprite.position = Vector2(0, -14)
	add_child(sprite)

	col_shape = CollisionShape2D.new()
	var capsule := RectangleShape2D.new()
	capsule.size = Vector2(12, 24)
	col_shape.shape = capsule
	col_shape.position = Vector2(0, -12)
	add_child(col_shape)

	interact_area = Area2D.new()
	interact_area.collision_layer = 0
	interact_area.collision_mask = 4
	interact_area.monitoring = true
	interact_area.monitorable = false
	var area_col := CollisionShape2D.new()
	var area_rect := RectangleShape2D.new()
	area_rect.size = Vector2(40, 38)
	area_col.shape = area_rect
	area_col.position = Vector2(0, -16)
	interact_area.add_child(area_col)
	add_child(interact_area)

func _physics_process(delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor:
		_coyote_timer = 0.1
		if not _prev_on_floor and velocity.y > 40.0:
			SoundManager.play("step", -12.0, 0.85)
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
		SoundManager.play("jump", -12.0, 1.0)

	if not on_floor:
		velocity.y += GRAVITY * delta

	move_and_slide()

	# Keep inside bedroom walls [-292, 292]
	position.x = clampf(position.x, -290.0, 290.0)

	_update_animation(delta, dir, on_floor)
	_update_held_item_position()
	_update_nearest_interactable()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		action_interact.emit(nearest_item)
	elif event.is_action_pressed("drop_rotate_left"):
		action_drop_or_rotate.emit(nearest_item, -1)
	elif event.is_action_pressed("rotate_right"):
		action_drop_or_rotate.emit(nearest_item, 1)

func _update_animation(delta: float, dir: float, on_floor: bool) -> void:
	var carrying := held_item != null
	if not on_floor and not carrying:
		sprite.texture = PixelArt.get_tex("player_jump")
		return

	if absf(dir) > 0.1 and on_floor:
		_anim_timer += delta
		_step_timer += delta
		if _anim_timer >= 0.16:
			_anim_timer = 0.0
			_walk_frame = 1 - _walk_frame
		if _step_timer >= 0.28:
			_step_timer = 0.0
			SoundManager.play("step", -16.0, randf_range(0.92, 1.08))
		var prefix := "player_carry_walk" if carrying else "player_walk"
		sprite.texture = PixelArt.get_tex(prefix + str(_walk_frame + 1))
	else:
		_step_timer = 0.15
		sprite.texture = PixelArt.get_tex("player_carry_idle" if carrying else "player_idle")

func _update_held_item_position() -> void:
	if held_item != null and is_instance_valid(held_item):
		held_item.position = position + Vector2(facing * 5.0, -28.0)

func _update_nearest_interactable() -> void:
	var best: Interactable = null
	var best_score := 999999.0
	var my_center := position + Vector2(0, -14)
	for area_node in interact_area.get_overlapping_areas():
		if not area_node.has_meta("interactable"):
			continue
		var item := area_node.get_meta("interactable") as Interactable
		if item == null or item.is_held or not item.visible:
			continue
		var item_center := item.position + Vector2(0, -item.bounds_size.y * 0.5)
		var dist := my_center.distance_to(item_center)
		# Slightly prioritize activatable or special puzzle items when overlapping large furniture
		var priority_bonus := 0.0
		if item.activatable:
			priority_bonus = -14.0
		elif item.pickupable:
			priority_bonus = -6.0
		var score := dist + priority_bonus
		if score < best_score:
			best_score = score
			best = item

	if best != nearest_item:
		if nearest_item != null and is_instance_valid(nearest_item):
			nearest_item.set_highlighted(false)
		nearest_item = best
		if nearest_item != null:
			nearest_item.set_highlighted(true)
		nearest_changed.emit(nearest_item)
