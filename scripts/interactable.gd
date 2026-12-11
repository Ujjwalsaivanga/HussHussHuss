class_name Interactable
extends Node2D

signal interacted(item: Interactable)
signal rotated_item(item: Interactable, delta_dir: int)
signal state_changed(item: Interactable)

@export var object_id: String = ""
@export var display_name: String = ""
@export var mass: float = 0.0
@export var pickupable: bool = false
@export var rotatable: bool = false
@export var activatable: bool = false
@export var inspect_only: bool = false
@export var blocks_light: bool = false
@export var blocks_wind: bool = false
@export var bounds_size: Vector2 = Vector2(20, 22)
@export var has_platform: bool = false
@export var platform_width: float = 22.0
@export var platform_top_y: float = -22.0
@export var magnetic: bool = false
@export var can_place_on_desk: bool = true

var sprite: Sprite2D
var area: Area2D
var area_shape: CollisionShape2D
var platform_body: StaticBody2D
var platform_shape: CollisionShape2D
var highlight_ring: Node2D

var is_held: bool = false
var is_highlighted: bool = false
var custom_prompt: String = ""
var state: Dictionary = {}
var pulse_time: float = 0.0

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)

	area = Area2D.new()
	area.collision_layer = 4
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.set_meta("interactable", self)
	area_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(maxf(bounds_size.x + 12.0, 26.0), maxf(bounds_size.y + 10.0, 26.0))
	area_shape.shape = rect
	area_shape.position = Vector2(0, -bounds_size.y * 0.5)
	area.add_child(area_shape)
	add_child(area)

	if has_platform:
		platform_body = StaticBody2D.new()
		platform_body.collision_layer = 2
		platform_body.collision_mask = 0
		platform_shape = CollisionShape2D.new()
		var seg := RectangleShape2D.new()
		seg.size = Vector2(platform_width, 4.0)
		platform_shape.shape = seg
		platform_shape.position = Vector2(0, platform_top_y + 2.0)
		platform_shape.one_way_collision = true
		platform_shape.one_way_collision_margin = 4.0
		platform_body.add_child(platform_shape)
		add_child(platform_body)

	set_process(true)

func setup_visual(tex_id: String, bottom_aligned: bool = true) -> void:
	var tex := PixelArt.get_tex(tex_id)
	sprite.texture = tex
	if bottom_aligned:
		sprite.position = Vector2(0, -tex.get_height() * 0.5)
	else:
		sprite.position = Vector2.ZERO

func set_highlighted(val: bool) -> void:
	if is_highlighted == val:
		return
	is_highlighted = val
	queue_redraw()

func set_held(val: bool) -> void:
	is_held = val
	if platform_shape != null:
		platform_shape.set_deferred("disabled", val)
	if area_shape != null:
		area_shape.set_deferred("disabled", val)
	if val:
		set_highlighted(false)
	queue_redraw()

func set_platform_enabled(enabled: bool) -> void:
	if platform_shape != null:
		platform_shape.set_deferred("disabled", not enabled)

func get_prompt_text(player_carrying: bool) -> String:
	if not custom_prompt.is_empty():
		return custom_prompt
	var parts: Array[String] = []
	if activatable:
		parts.append("[E] Use " + display_name)
	elif pickupable and not player_carrying:
		parts.append("[E] Pick up " + display_name)
	elif inspect_only:
		parts.append("[E] Inspect " + display_name)
	if rotatable:
		parts.append("[Q/R] Turn")
	if parts.is_empty():
		return display_name
	return "  ".join(parts)

func get_world_rect_in_room() -> Rect2:
	return Rect2(position.x - bounds_size.x * 0.5, position.y - bounds_size.y, bounds_size.x, bounds_size.y)

func _process(delta: float) -> void:
	if is_highlighted:
		pulse_time += delta * 5.0
		queue_redraw()

func _draw() -> void:
	if is_highlighted and not is_held:
		var alpha := 0.55 + 0.35 * sin(pulse_time)
		var r := Rect2(-bounds_size.x * 0.5 - 2.0, -bounds_size.y - 2.0, bounds_size.x + 4.0, bounds_size.y + 4.0)
		draw_rect(r, Color(1.0, 0.88, 0.45, alpha), false, 1.0)
