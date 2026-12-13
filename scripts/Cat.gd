extends Node2D
class_name Cat

const CAT_TEX_PATHS := [
	"res://assets/characters/cat_big_eyes.png",
	"res://assets/characters/cat.png",
]
const FLOOR_BOUNDS := Rect2(28.0, 148.0, 584.0, 184.0)
const MIN_FOLLOW_DIST := 32.0

@export var target_path: NodePath

var target: Node2D
var walk_bounds: Rect2 = Rect2(28.0, 148.0, 584.0, 184.0)
var _path: Array[Vector2] = []
var _hop_time: float = 0.0
var _facing: int = -1
var _base_sprite_y: float = -15.0
var _hiss_timer: float = 0.0
var _hide_still: bool = false
var _watch_door_x: float = 68.0
var _eye_glint: Node2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var shadow_sprite: Sprite2D = $Shadow

var missing_assets: Array[String] = []


func _ready() -> void:
	_setup_cat_sprite()
	shadow_sprite.texture = Player._create_oval_shadow_tex(20, 7, 0.28)
	shadow_sprite.position = Vector2.ZERO
	_setup_eye_glint()
	if not target_path.is_empty():
		target = get_node_or_null(target_path) as Node2D


func reset_trail() -> void:
	_path.clear()


func play_spook_hiss() -> void:
	_hiss_timer = 0.68


func set_hide_still(active: bool, door_world_pos: Vector2 = Vector2.ZERO) -> void:
	_hide_still = active
	_watch_door_x = door_world_pos.x
	if active and target != null:
		_path.clear()
		_hop_time = 0.0


func _process(delta: float) -> void:
	if target == null:
		return
	var dt := minf(delta, 0.05)
	if _hiss_timer > 0.0:
		_hiss_timer = maxf(0.0, _hiss_timer - dt)
		var puff := _hiss_timer / 0.68
		sprite.scale = Vector2(1.0 + 0.24 * puff, 1.0 + 0.16 * puff)
		sprite.rotation = sin(_hiss_timer * 28.0) * 0.08 * puff
	else:
		sprite.scale = Vector2.ONE
		sprite.rotation = 0.0

	if _hide_still:
		_hop_time = 0.0
		_facing = 1 if _watch_door_x > global_position.x else -1
		sprite.flip_h = _facing > 0
		sprite.position.y = _base_sprite_y
		return
	var girl_pos := target.global_position
	if _path.is_empty() or girl_pos.distance_to(_path[-1]) >= 6.0:
		_path.append(girl_pos)
		if _path.size() > 160:
			_path.pop_front()

	var cat_pos := global_position
	var dist := cat_pos.distance_to(girl_pos)
	var prev_pos := cat_pos
	var moved := false

	if dist > MIN_FOLLOW_DIST + 4.0 and not _path.is_empty():
		var wp := _path[0]
		var to_wp := wp - cat_pos
		var d := to_wp.length()
		var speed := 125.0 if dist > 80.0 else 108.0
		if d <= 3.0:
			cat_pos = wp
			_path.pop_front()
		else:
			cat_pos += (to_wp / d) * minf(d, speed * dt)
			moved = true
	else:
		_path.clear()

	var diff := cat_pos - girl_pos
	if diff.length() < MIN_FOLLOW_DIST and diff.length() > 0.01:
		cat_pos = girl_pos + diff.normalized() * MIN_FOLLOW_DIST

	cat_pos.x = clampf(cat_pos.x, walk_bounds.position.x, walk_bounds.end.x)
	cat_pos.y = clampf(cat_pos.y, walk_bounds.position.y, walk_bounds.end.y)
	global_position = cat_pos

	var dpos := cat_pos - prev_pos
	var is_moving := moved and dpos.length() > 0.1
	if is_moving:
		_hop_time += dt
		if absf(dpos.x) > 0.05:
			_facing = 1 if dpos.x > 0.0 else -1
	else:
		_hop_time = 0.0
		var to_girl := girl_pos - cat_pos
		if absf(to_girl.x) > 1.0:
			_facing = 1 if to_girl.x > 0.0 else -1

	sprite.flip_h = _facing > 0
	var hop_y := -roundf(absf(sin(_hop_time * 14.0)) * 2.5) if is_moving else 0.0
	sprite.position.y = _base_sprite_y + hop_y
	if _eye_glint != null:
		var flk := get_node_or_null("/root/FlickerManager")
		var gs := get_node_or_null("/root/GameState")
		var show_glint := (flk != null and bool(flk.get("is_blackout"))) or (gs != null and bool(gs.get("chase_active")))
		_eye_glint.visible = show_glint
		_eye_glint.position = Vector2(float(_facing) * 3.0, _base_sprite_y + hop_y - 2.0)
		if show_glint:
			_eye_glint.queue_redraw()


func _setup_eye_glint() -> void:
	_eye_glint = Node2D.new()
	_eye_glint.name = "BlackoutEyeGlint"
	_eye_glint.z_index = 2
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_eye_glint.material = mat
	_eye_glint.visible = false
	_eye_glint.draw.connect(func() -> void:
		if _eye_glint == null:
			return
		_eye_glint.draw_rect(Rect2(-3.0, -1.0, 2.0, 2.0), Color(1.0, 0.85, 0.28, 0.95))
		_eye_glint.draw_rect(Rect2(1.0, -1.0, 2.0, 2.0), Color(1.0, 0.85, 0.28, 0.95))
	)
	add_child(_eye_glint)


func _setup_cat_sprite() -> void:
	var tex: Texture2D = null
	for p in CAT_TEX_PATHS:
		tex = Player._load_tex(p)
		if tex != null:
			break
	if tex != null:
		sprite.texture = tex
		_base_sprite_y = -float(tex.get_height()) * 0.5 + 2.0
		sprite.position = Vector2(0.0, _base_sprite_y)
	else:
		missing_assets.append(CAT_TEX_PATHS[0])
		sprite.texture = Player._create_placeholder_tex(24, 20, Color("#e67e22"))
		_base_sprite_y = -10.0
		sprite.position = Vector2(0.0, _base_sprite_y)
