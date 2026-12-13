extends Node2D
class_name CounterpartChaser

const COUNTERPART_TEX_PATH := "res://assets/characters/counterpart.png"
const GIRL_FALLBACK_PATH := "res://assets/characters/girl.png"

var _tex: Texture2D
var _shadow: Sprite2D
var _body_spr: Sprite2D
var _rim_mat: ShaderMaterial
var _eyes_node: Node2D
var _red_light: PointLight2D
var _afterimage_root: Node2D
var _mist_node: Node2D

var _walk_t: float = 0.0
var _glitch_cd: float = 0.42
var _glitch_active_t: float = 0.0
var _glitch_offset: Vector2 = Vector2.ZERO
var _afterimage_cd: float = 0.08
var _base_sprite_y: float = -38.0
var _facing_left: bool = true
var _dissolving: bool = false
var _reach_offset: Vector2 = Vector2.ZERO
var _mist_particles: Array[Dictionary] = []
var _afterimages: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_tex = Player._load_tex(COUNTERPART_TEX_PATH)
	if _tex == null:
		_tex = Player._load_tex(GIRL_FALLBACK_PATH)
	if _tex == null:
		_tex = Player._create_placeholder_tex(31, 80, Color("#120810"))

	_shadow = Sprite2D.new()
	_shadow.texture = Player._create_oval_shadow_tex(26, 9, 0.48)
	_shadow.z_index = -2
	add_child(_shadow)

	_afterimage_root = Node2D.new()
	_afterimage_root.name = "Afterimages"
	_afterimage_root.top_level = true
	_afterimage_root.z_as_relative = false
	_afterimage_root.z_index = 90
	_afterimage_root.draw.connect(_draw_afterimages)
	add_child(_afterimage_root)

	_body_spr = Sprite2D.new()
	_body_spr.texture = _tex
	_body_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_base_sprite_y = -float(_tex.get_height()) * 0.5 + 2.0
	_body_spr.position = Vector2(0.0, _base_sprite_y)
	_rim_mat = _create_rim_shader_mat()
	_body_spr.material = _rim_mat
	add_child(_body_spr)

	_eyes_node = Node2D.new()
	_eyes_node.name = "GlowingEyes"
	_eyes_node.z_index = 2
	var eye_mat := CanvasItemMaterial.new()
	eye_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_eyes_node.material = eye_mat
	_eyes_node.draw.connect(_draw_eyes)
	add_child(_eyes_node)

	_red_light = PointLight2D.new()
	_red_light.name = "CounterpartRedLight"
	_red_light.position = Vector2(0.0, -30.0)
	_red_light.color = Color(1.0, 0.14, 0.16, 1.0)
	_red_light.energy = 0.65
	_red_light.texture_scale = 1.65
	_red_light.blend_mode = Light2D.BLEND_MODE_ADD
	_red_light.texture = Player._create_radial_light_texture(128, 60.0)
	add_child(_red_light)

	_mist_node = Node2D.new()
	_mist_node.name = "EscapeRedMist"
	_mist_node.z_index = 3
	_mist_node.draw.connect(_draw_mist)
	add_child(_mist_node)


func _create_rim_shader_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec4 silhouette_color : source_color = vec4(0.05, 0.02, 0.04, 0.96);
uniform vec4 rim_color : source_color = vec4(1.0, 0.16, 0.20, 0.92);
uniform float rim_strength : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.12) {
		COLOR = vec4(0.0);
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float edge = 0.0;
		edge += step(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, 0.12);
		edge += step(texture(TEXTURE, UV + vec2(-px.x, 0.0)).a, 0.12);
		edge += step(texture(TEXTURE, UV + vec2(0.0, px.y)).a, 0.12);
		edge += step(texture(TEXTURE, UV + vec2(0.0, -px.y)).a, 0.12);
		float rim = clamp(edge, 0.0, 1.0) * rim_strength;
		COLOR = mix(silhouette_color, rim_color, clamp(rim * 0.72, 0.0, 0.85));
		COLOR.a = c.a * silhouette_color.a;
	}
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


func play_emerge_animation() -> void:
	_dissolving = false
	_body_spr.scale = Vector2(1.0, 0.15)
	_body_spr.modulate = Color(1.0, 0.35, 0.35, 0.0)
	_eyes_node.modulate.a = 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_body_spr, "scale", Vector2.ONE, 0.38)
	tw.tween_property(_body_spr, "modulate", Color.WHITE, 0.34).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_eyes_node, "modulate:a", 1.0, 0.26)


func set_motion(vel: Vector2, dt: float) -> void:
	if _dissolving:
		return
	if vel.length_squared() > 2.0:
		_walk_t += dt
		if absf(vel.x) > 1.5:
			_facing_left = vel.x < 0.0
			_body_spr.flip_h = _facing_left
		_afterimage_cd -= dt
		if _afterimage_cd <= 0.0:
			_afterimage_cd = 0.075
			_spawn_afterimage()
	else:
		_walk_t = 0.0


func _spawn_afterimage() -> void:
	_afterimages.append({
		"pos": global_position + Vector2(_glitch_offset.x, _base_sprite_y + _glitch_offset.y),
		"flip_h": _facing_left,
		"life": 0.34,
		"max_life": 0.34,
	})
	if _afterimages.size() > 10:
		_afterimages.pop_front()


func update_visual_fx(dt: float, blackout: bool, flicker_mult: float, reduced: bool, closeness: float = 0.0) -> void:
	if _glitch_active_t > 0.0:
		_glitch_active_t -= dt
		if _glitch_active_t <= 0.0:
			_glitch_offset = Vector2.ZERO
	else:
		_glitch_cd -= dt
		if _glitch_cd <= 0.0:
			_glitch_cd = _rng.randf_range(0.30, 0.60)
			if not reduced:
				_glitch_offset = Vector2(float(_rng.randi_range(-1, 1)), float(_rng.randi_range(-1, 1)))
				_glitch_active_t = 0.07

	if not _dissolving:
		var stride_bob := -roundf(absf(sin(_walk_t * 14.0)) * 2.0) if _walk_t > 0.0 else 0.0
		_body_spr.position = Vector2(_glitch_offset.x, _base_sprite_y + stride_bob + _glitch_offset.y) + _reach_offset
		_eyes_node.position = Vector2(_glitch_offset.x, stride_bob + _glitch_offset.y) + _reach_offset
		var rim_val := 0.25 if blackout else (0.55 + 0.65 * clampf(flicker_mult, 0.2, 1.0))
		if _rim_mat != null:
			_rim_mat.set_shader_parameter("rim_strength", rim_val)
		if blackout and not reduced:
			_body_spr.modulate = Color(0.18, 0.04, 0.05, 0.45)
			_eyes_node.modulate = Color(1.0, 0.22, 0.22, 0.92)
		else:
			var a := clampf(0.55 + 0.45 * flicker_mult, 0.35, 1.0)
			_body_spr.modulate = Color(1.0, 1.0, 1.0, a)
			_eyes_node.modulate = Color(1.0, 1.0, 1.0, clampf(0.85 + 0.15 * sin(_walk_t * 22.0), 0.75, 1.0))

	if _red_light != null:
		if _dissolving:
			_red_light.energy = maxf(0.0, _red_light.energy - dt * 1.6)
		else:
			var prox_e := lerpf(0.50, 1.15, clampf(closeness, 0.0, 1.0))
			_red_light.energy = (0.22 if blackout else prox_e) * clampf(0.70 + 0.35 * flicker_mult, 0.3, 1.2)

	# Decay afterimages (also flicker subtly with emergency lighting)
	for i in range(_afterimages.size() - 1, -1, -1):
		var ai := _afterimages[i]
		ai["life"] = float(ai["life"]) - dt
		if float(ai["life"]) <= 0.0:
			_afterimages.remove_at(i)
	if _afterimage_root != null:
		_afterimage_root.modulate.a = 0.25 if blackout else clampf(0.55 + 0.45 * flicker_mult, 0.35, 1.0)
		_afterimage_root.queue_redraw()
	_eyes_node.queue_redraw()

	if not _mist_particles.is_empty():
		for i in range(_mist_particles.size() - 1, -1, -1):
			var mp := _mist_particles[i]
			mp["life"] = float(mp["life"]) - dt
			if float(mp["life"]) <= 0.0:
				_mist_particles.remove_at(i)
			else:
				mp["pos"] = (mp["pos"] as Vector2) + (mp["vel"] as Vector2) * dt
		_mist_node.queue_redraw()


func _draw_afterimages() -> void:
	if _afterimage_root == null or _tex == null:
		return
	var sz := Vector2(float(_tex.get_width()), float(_tex.get_height()))
	for ai in _afterimages:
		var t := clampf(float(ai["life"]) / float(ai["max_life"]), 0.0, 1.0)
		var pos: Vector2 = ai["pos"]
		var draw_w := -sz.x if bool(ai["flip_h"]) else sz.x
		var rect := Rect2(pos - Vector2(draw_w * 0.5, sz.y * 0.5), Vector2(draw_w, sz.y))
		_afterimage_root.draw_texture_rect(_tex, rect, false, Color(0.95, 0.10, 0.16, t * 0.42))


func _draw_eyes() -> void:
	if _eyes_node == null:
		return
	# Two sharp glowing red pixel eyes aligned to 31x80 eye sockets (~row 22-25 -> y = -55)
	var lx := -4.5 if _facing_left else -5.5
	var rx := 2.5 if _facing_left else 3.5
	var ey := -55.0
	_eyes_node.draw_circle(Vector2(lx + 1.0, ey + 1.0), 4.5, Color(1.0, 0.10, 0.14, 0.28))
	_eyes_node.draw_circle(Vector2(rx + 1.0, ey + 1.0), 4.5, Color(1.0, 0.10, 0.14, 0.28))
	_eyes_node.draw_rect(Rect2(lx, ey, 2.0, 2.0), Color(1.0, 0.20, 0.24, 1.0))
	_eyes_node.draw_rect(Rect2(rx, ey, 2.0, 2.0), Color(1.0, 0.20, 0.24, 1.0))


func _draw_mist() -> void:
	if _mist_node == null:
		return
	for mp in _mist_particles:
		var a := clampf(float(mp["life"]) / float(mp["max_life"]), 0.0, 1.0)
		var p: Vector2 = mp["pos"]
		_mist_node.draw_rect(Rect2(p.x - 1.5, p.y - 1.5, 3.0, 3.0), Color(0.95, 0.14, 0.18, a * 0.78))


func play_escape_dissolve(reach_dir: Vector2) -> void:
	if _dissolving:
		return
	_dissolving = true
	var d := reach_dir.normalized() if reach_dir.length_squared() > 0.01 else Vector2.RIGHT
	for i in range(28):
		_mist_particles.append({
			"pos": Vector2(_rng.randf_range(-12.0, 12.0), _rng.randf_range(-64.0, -4.0)),
			"vel": Vector2(_rng.randf_range(-18.0, 18.0), _rng.randf_range(-34.0, -8.0)),
			"life": _rng.randf_range(0.55, 1.15),
			"max_life": 1.15,
		})
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "_reach_offset", d * 10.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_body_spr, "modulate:a", 0.0, 0.72).set_delay(0.15)
	tw.tween_property(_eyes_node, "modulate:a", 0.0, 0.60).set_delay(0.22)
	tw.tween_property(_shadow, "modulate:a", 0.0, 0.65).set_delay(0.15)
