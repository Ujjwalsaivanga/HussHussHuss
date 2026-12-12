class_name Counterpart
extends Node2D

signal caught_player

const CHASE_SPEED := 112.0 # Uniform speed, slightly slower than player's 142 px/s

var target: Player
var sprite: Sprite2D
var active: bool = false

var _walk_timer: float = 0.0
var _walk_frame: int = 0

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.texture = PixelArt.get_tex("counterpart_idle")
	sprite.position = Vector2(0, -16)
	add_child(sprite)
	visible = false

func start_chase(start_pos: Vector2, p: Player) -> void:
	target = p
	position = start_pos
	active = true
	visible = true

func stop_chase() -> void:
	active = false
	visible = false

func _process(delta: float) -> void:
	if not active or target == null or GameState.is_modal_open:
		return

	var dx := target.position.x - position.x
	var dir := signf(dx)
	position.x += dir * CHASE_SPEED * delta
	sprite.flip_h = dir < 0.0

	_walk_timer += delta
	if _walk_timer >= 0.14:
		_walk_timer = 0.0
		_walk_frame = 1 - _walk_frame
	sprite.texture = PixelArt.get_tex("counterpart_walk" + str(_walk_frame + 1))

	if absf(target.position.x - position.x) <= 16.0 and absf(target.position.y - position.y) <= 28.0:
		active = false
		caught_player.emit()
