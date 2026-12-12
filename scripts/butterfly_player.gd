class_name ButterflyPlayer
extends CharacterBody2D

signal interact_pressed
signal alt_pressed

@export var move_speed: float = 235.0

var sprite: Sprite2D
var _shadow: Polygon2D
var _hold_anchor: Node2D
var _walk_t: float = 0.0

func _ready() -> void:
	z_as_relative = true
	y_sort_enabled = false

	# Soft floor shadow
	_shadow = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var a := float(i) / 16.0 * TAU
		pts.append(Vector2(cos(a) * 20.0, sin(a) * 8.0))
	_shadow.polygon = pts
	_shadow.color = Color(0.12, 0.07, 0.05, 0.38)
	_shadow.position = Vector2(0, 4)
	add_child(_shadow)

	# Character sprite with white-background removal shader
	sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/butterfly_effect_reference_images/main_character/main_character_girl.jpg")
	sprite.offset = Vector2(0, -sprite.texture.get_height() * 0.48)
	sprite.scale = Vector2(0.088, 0.088)

	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = min(c.r, min(c.g, c.b));
	if (lum > 0.92 && length(c.rgb - vec3(1.0)) < 0.16) {
		discard;
	}
	COLOR = c;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	sprite.material = mat
	add_child(sprite)

	_hold_anchor = Node2D.new()
	_hold_anchor.position = Vector2(0, -82)
	add_child(_hold_anchor)

	var col := CollisionShape2D.new()
	var cs := CircleShape2D.new()
	cs.radius = 15.0
	col.shape = cs
	add_child(col)

func get_hold_anchor() -> Node2D:
	return _hold_anchor

func _physics_process(delta: float) -> void:
	var dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	if dir.length() > 1.0:
		dir = dir.normalized()

	velocity = dir * move_speed
	move_and_slide()

	if absf(dir.x) > 0.05:
		sprite.flip_h = dir.x < 0.0

	if dir.length() > 0.08:
		_walk_t += delta * 12.0
		sprite.position.y = -absf(sin(_walk_t)) * 4.5
		sprite.rotation = sin(_walk_t) * 0.04
	else:
		sprite.position.y = lerpf(sprite.position.y, 0.0, 12.0 * delta)
		sprite.rotation = lerpf(sprite.rotation, 0.0, 12.0 * delta)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		emit_signal("interact_pressed")
	elif event.is_action_pressed("action_alt"):
		emit_signal("alt_pressed")
