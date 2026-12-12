class_name ButterflyCat
extends Node2D

var target: Node2D = null
var _sprite: Sprite2D
var _bubble: Label
var _bubble_timer: float = 0.0
var _t: float = 0.0

func _ready() -> void:
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(12):
		var a := float(i) / 12.0 * TAU
		pts.append(Vector2(cos(a) * 14.0, sin(a) * 6.0))
	shadow.polygon = pts
	shadow.color = Color(0.12, 0.07, 0.05, 0.35)
	shadow.position = Vector2(0, 3)
	add_child(shadow)

	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/butterfly_effect_reference_images/main_character/companion_orange_cat.png")
	_sprite.offset = Vector2(0, -_sprite.texture.get_height() * 0.45)
	_sprite.scale = Vector2(0.16, 0.16)

	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.1 || (c.r > 0.94 && c.g > 0.94 && c.b > 0.94)) {
		discard;
	}
	COLOR = c;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_sprite.material = mat
	add_child(_sprite)

	_bubble = Label.new()
	_bubble.position = Vector2(-50, -68)
	_bubble.add_theme_font_size_override("font_size", 13)
	_bubble.add_theme_color_override("font_color", Color("#fff4d2"))
	_bubble.add_theme_color_override("font_outline_color", Color("#2a1914"))
	_bubble.add_theme_constant_override("outline_size", 4)
	_bubble.visible = false
	add_child(_bubble)

func meow(text: String) -> void:
	_bubble.text = text
	_bubble.visible = true
	_bubble_timer = 2.6

func _process(delta: float) -> void:
	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0:
			_bubble.visible = false

	if not target:
		return
	var desired := target.global_position + Vector2(-46, 12)
	var diff := desired - global_position
	if diff.length() > 14.0:
		global_position = global_position.lerp(desired, 4.2 * delta)
		_t += delta * 10.0
		_sprite.position.y = -absf(sin(_t)) * 3.0
		_sprite.flip_h = diff.x > 0.0
	else:
		_sprite.position.y = lerpf(_sprite.position.y, 0.0, 8.0 * delta)
