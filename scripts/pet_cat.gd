class_name PetCat
extends Node2D

var target: Player
var sprite: Sprite2D

var _walk_timer: float = 0.0
var _walk_frame: int = 0
var _tail_cooldown: float = 1.9
var _tail_duration: float = 0.0
var _vel_y: float = 0.0

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = PixelArt.get_tex("cat_idle")
	sprite.position = Vector2(0, -7)
	add_child(sprite)

func snap_to_player() -> void:
	if target == null:
		return
	position = target.position + Vector2(-target.facing * 22.0, 0.0)
	_vel_y = 0.0

func _process(delta: float) -> void:
	if target == null:
		return

	# If player moved between floor and attic hatch, follow cleanly
	if absf(target.position.y - position.y) > 70.0:
		snap_to_player()
		return

	var desired_x := target.position.x - target.facing * 22.0
	var dx := desired_x - position.x
	var moving := absf(dx) > 4.0

	if moving:
		var spd := 130.0 if absf(dx) > 45.0 else 95.0
		position.x += signf(dx) * minf(absf(dx), spd * delta)
		sprite.flip_h = dx < 0.0
		_walk_timer += delta
		if _walk_timer >= 0.14:
			_walk_timer = 0.0
			_walk_frame = 1 - _walk_frame
		sprite.texture = PixelArt.get_tex("cat_walk" + str(_walk_frame + 1))
	else:
		sprite.flip_h = target.facing < 0
		_update_idle_tail(delta)

	# Keep cat grounded cleanly at player's floor level (or mild hop)
	var base_y := 0.0 if target.position.y >= -60.0 else -220.0
	if position.y < base_y or _vel_y < 0.0:
		_vel_y += 620.0 * delta
		position.y = minf(position.y + _vel_y * delta, base_y)
	else:
		position.y = base_y
		_vel_y = 0.0

func _update_idle_tail(delta: float) -> void:
	if _tail_duration > 0.0:
		_tail_duration -= delta
		sprite.texture = PixelArt.get_tex("cat_tail")
		return
	_tail_cooldown -= delta
	if _tail_cooldown <= 0.0:
		_tail_duration = 0.35
		_tail_cooldown = randf_range(2.2, 4.1)
		sprite.texture = PixelArt.get_tex("cat_tail")
	else:
		sprite.texture = PixelArt.get_tex("cat_idle")
