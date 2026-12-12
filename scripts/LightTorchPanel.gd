extends CanvasLayer
class_name LightTorchPanel

signal task_completed(torch_screen_pos: Vector2)
signal panel_closed

const PANEL_SIZE := Vector2(380.0, 250.0)
const PLAY_SIZE := Vector2(360.0, 212.0)
const TORCH_START_POS := Vector2(70.0, 146.0)
const TORCH_SCALE := Vector2(0.72, 0.72)
const TORCH_HEAD_LOCAL_OFFSET := Vector2(0.0, -52.0)
const FLAME_ZONE_CENTER := Vector2(256.0, 122.0)
const FLAME_ZONE_RADIUS := 42.0
const HOLD_DURATION := 1.2

enum Phase { CLOSED, OPENING, ACTIVE, IGNITING, CLOSING }

var _phase: int = Phase.CLOSED
var _fp_frames: Array[Texture2D] = []
var _torch_frames: Array[Texture2D] = []
var _fp_time: float = 0.0
var _ignited_time: float = 0.0
var _hold_time: float = 0.0
var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _last_drag_pos: Vector2 = TORCH_START_POS
var _embers: Array[Dictionary] = []
var _ember_accum: float = 0.0
var _flicker_time: float = 0.0
var _tick_timer: float = 0.0
var _crackle_timer: float = 0.2
var _tween: Tween
var _return_tween: Tween
var _completed_emitted: bool = false
var _rng := RandomNumberGenerator.new()

@onready var dim_rect: ColorRect = $DimRect
@onready var panel_box: PanelContainer = $PanelBox
@onready var play_area: Control = $PanelBox/VBox/PlayArea
@onready var overlay_draw: Control = $PanelBox/VBox/PlayArea/OverlayDraw
@onready var fireplace_sprite: Sprite2D = $PanelBox/VBox/PlayArea/FireplaceSprite
@onready var torch_node: Node2D = $PanelBox/VBox/PlayArea/TorchNode
@onready var torch_sprite: Sprite2D = $PanelBox/VBox/PlayArea/TorchNode/TorchSprite
@onready var torch_glow: Sprite2D = $PanelBox/VBox/PlayArea/TorchNode/TorchGlow
@onready var torch_light: PointLight2D = $PanelBox/VBox/PlayArea/TorchNode/TorchLight
@onready var flash_rect: ColorRect = $PanelBox/FlashRect
@onready var close_btn: Button = $PanelBox/VBox/Header/CloseBtn
@onready var hint_label: Label = $PanelBox/VBox/Header/HintLabel


func _ready() -> void:
	_rng.seed = 7711
	visible = false
	_load_textures()
	_setup_styles()

	play_area.draw.connect(_on_play_area_draw_bg)
	overlay_draw.draw.connect(_on_overlay_draw)
	play_area.gui_input.connect(_on_play_area_gui_input)
	close_btn.pressed.connect(close_panel)


func _load_textures() -> void:
	_fp_frames.clear()
	for i in range(6):
		var p := "res://assets/living/fireplace_%d.png" % i
		var t := Player._load_tex(p)
		if t == null:
			t = Player._create_placeholder_tex(86, 96, Color("#a3522b"))
		_fp_frames.append(t)

	_torch_frames.clear()
	for i in range(1, 7):
		var p := "res://assets/items/torch_%d.png" % i
		var t := Player._load_tex(p)
		if t == null:
			t = Player._create_placeholder_tex(28, 120, Color("#8a5430"))
		_torch_frames.append(t)


func _setup_styles() -> void:
	panel_box.size = PANEL_SIZE
	panel_box.position = (Vector2(640.0, 360.0) - PANEL_SIZE) * 0.5
	panel_box.pivot_offset = PANEL_SIZE * 0.5
	panel_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var style := StyleBoxFlat.new()
	style.bg_color = Color("#18131e")
	style.border_color = Color("#745542")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(8)
	panel_box.add_theme_stylebox_override("panel", style)

	fireplace_sprite.texture = _fp_frames[3]
	fireplace_sprite.scale = Vector2(2.0, 2.0)
	fireplace_sprite.position = Vector2(256.0, 108.0)
	fireplace_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var defringe_shader := Shader.new()
	defringe_shader.code = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a > 0.0 && c.r > 0.85 && c.g > 0.85 && c.b > 0.85) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float na = min(
			min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
			min(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a)
		);
		if (na < 0.2) {
			discard;
		}
	}
	COLOR = c;
}
"""
	var defringe_mat := ShaderMaterial.new()
	defringe_mat.shader = defringe_shader
	fireplace_sprite.material = defringe_mat

	torch_sprite.texture = _torch_frames[0]
	torch_sprite.scale = TORCH_SCALE
	torch_sprite.position = Vector2(0.0, -14.0)
	torch_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	torch_glow.texture = Player._create_radial_light_texture(64, 30.0)
	torch_glow.position = TORCH_HEAD_LOCAL_OFFSET
	torch_glow.modulate = Color(1.0, 0.62, 0.22, 0.0)
	torch_glow.visible = false

	torch_light.texture = Player._create_radial_light_texture(96, 46.0)
	torch_light.position = TORCH_HEAD_LOCAL_OFFSET
	torch_light.color = Color(1.0, 0.58, 0.20, 1.0)
	torch_light.energy = 0.9
	torch_light.enabled = false

	flash_rect.color = Color(1.0, 0.85, 0.45, 0.0)


func open_panel() -> void:
	if _phase != Phase.CLOSED:
		return
	_phase = Phase.OPENING
	visible = true
	_hold_time = 0.0
	_ignited_time = 0.0
	_completed_emitted = false
	_dragging = false
	_embers.clear()
	_tick_timer = 0.0
	_crackle_timer = 0.2
	hint_label.text = "Drag torch into the fire & hold"
	close_btn.disabled = false

	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_task_open"):
		sa.on_task_open()

	torch_node.position = TORCH_START_POS
	torch_node.rotation = 0.0
	torch_sprite.texture = _torch_frames[0]
	torch_glow.visible = false
	torch_light.enabled = false
	flash_rect.color.a = 0.0

	dim_rect.color = Color(0.02, 0.02, 0.04, 0.0)
	panel_box.scale = Vector2(0.25, 0.25)
	panel_box.modulate.a = 0.0

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(dim_rect, "color:a", 0.74, 0.25).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(panel_box, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(panel_box, "modulate:a", 1.0, 0.25)
	_tween.finished.connect(func() -> void:
		if _phase == Phase.OPENING:
			_phase = Phase.ACTIVE
	)


func close_panel() -> void:
	if _phase == Phase.CLOSED or _phase == Phase.CLOSING:
		return
	_phase = Phase.CLOSING
	_dragging = false
	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_task_close"):
		sa.on_task_close()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(dim_rect, "color:a", 0.0, 0.24)
	_tween.tween_property(panel_box, "scale", Vector2(0.22, 0.22), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_property(panel_box, "modulate:a", 0.0, 0.24)
	_tween.finished.connect(func() -> void:
		visible = false
		_phase = Phase.CLOSED
		panel_closed.emit()
	)


func _unhandled_input(event: InputEvent) -> void:
	if _phase == Phase.ACTIVE and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			close_panel()
			get_viewport().set_input_as_handled()


func _get_torch_head_pos() -> Vector2:
	return torch_node.position + TORCH_HEAD_LOCAL_OFFSET.rotated(torch_node.rotation)


func _on_play_area_gui_input(event: InputEvent) -> void:
	if _phase != Phase.ACTIVE:
		return

	var pointer_pos := Vector2.ZERO
	var pressed := false
	var released := false
	var is_move := false

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer_pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseMotion:
		pointer_pos = event.position
		is_move = true
	elif event is InputEventScreenTouch:
		pointer_pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenDrag:
		pointer_pos = event.position
		is_move = true
	else:
		return

	if pressed:
		if pointer_pos.distance_to(torch_node.position + Vector2(0.0, -24.0)) <= 64.0:
			if _return_tween != null and _return_tween.is_valid():
				_return_tween.kill()
			_dragging = true
			_drag_offset = torch_node.position - pointer_pos
			_last_drag_pos = torch_node.position
			var am := get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("PlaySFX"):
				am.PlaySFX("ui", "interact")
			play_area.accept_event()
	elif released and _dragging:
		_dragging = false
		if _get_torch_head_pos().distance_to(FLAME_ZONE_CENTER) > FLAME_ZONE_RADIUS:
			if _hold_time > 0.05:
				var am := get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("PlaySFX"):
					am.PlaySFX("ui", "fail")
			_hold_time = 0.0
			_tick_timer = 0.0
			_ease_torch_home()
		play_area.accept_event()
	elif is_move and _dragging:
		var clamped := (pointer_pos + _drag_offset).clamp(Vector2(28.0, 56.0), PLAY_SIZE - Vector2(28.0, 18.0))
		torch_node.position = clamped
		play_area.accept_event()


func _ease_torch_home() -> void:
	if _return_tween != null and _return_tween.is_valid():
		_return_tween.kill()
	_return_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_return_tween.tween_property(torch_node, "position", TORCH_START_POS, 0.26)
	_return_tween.tween_property(torch_node, "rotation", 0.0, 0.26)


func _process(delta: float) -> void:
	if not visible:
		return
	var dt := minf(delta, 0.05)
	_fp_time += dt
	_flicker_time += dt

	# Loop 6-frame fireplace animation
	if not _fp_frames.is_empty():
		var fp_idx := int(floor(_fp_time * 7.5)) % _fp_frames.size()
		fireplace_sprite.texture = _fp_frames[fp_idx]

	# Tilt torch gently toward horizontal drag velocity
	if _dragging:
		var vx := (torch_node.position.x - _last_drag_pos.x) / maxf(dt, 0.001)
		var target_rot := clampf(vx * 0.0011, -0.32, 0.32)
		torch_node.rotation = lerpf(torch_node.rotation, target_rot, minf(1.0, dt * 16.0))
		_last_drag_pos = torch_node.position
	elif _phase == Phase.ACTIVE and _return_tween == null:
		torch_node.rotation = lerpf(torch_node.rotation, 0.0, minf(1.0, dt * 10.0))

	# Periodic fireplace crackle while zoom panel is open
	_crackle_timer -= dt
	if _crackle_timer <= 0.0:
		_crackle_timer = 1.9
		var am_c := get_node_or_null("/root/AudioManager")
		if am_c != null and am_c.has_method("PlaySFX"):
			am_c.PlaySFX("world", "fire_crackle")

	# Check flame-zone overlap while active
	if _phase == Phase.ACTIVE:
		var head := _get_torch_head_pos()
		if head.distance_to(FLAME_ZONE_CENTER) <= FLAME_ZONE_RADIUS:
			_hold_time += dt
			_tick_timer -= dt
			if _tick_timer <= 0.0:
				_tick_timer = 0.30
				var am_t := get_node_or_null("/root/AudioManager")
				if am_t != null and am_t.has_method("PlaySFX"):
					am_t.PlaySFX("ui", "tick")
			_spawn_embers(head, dt)
			if _hold_time >= HOLD_DURATION:
				_trigger_ignition()
		else:
			if _hold_time > 0.12:
				var am_f := get_node_or_null("/root/AudioManager")
				if am_f != null and am_f.has_method("PlaySFX"):
					am_f.PlaySFX("ui", "fail")
			_hold_time = 0.0
			_tick_timer = 0.0

	elif _phase == Phase.IGNITING:
		_ignited_time += dt
		_spawn_embers(_get_torch_head_pos(), dt * 0.6)
		_update_ignition_frames()

		if _ignited_time >= 0.39 and not _completed_emitted:
			_completed_emitted = true
			var screen_pos := torch_node.get_global_transform_with_canvas().origin + Vector2(0.0, -14.0)
			task_completed.emit(screen_pos)
			get_tree().create_timer(0.8).timeout.connect(func() -> void:
				if is_instance_valid(self) and _phase == Phase.IGNITING:
					close_panel()
			)

	_update_embers(dt)
	play_area.queue_redraw()
	overlay_draw.queue_redraw()


func _trigger_ignition() -> void:
	_phase = Phase.IGNITING
	_dragging = false
	_hold_time = HOLD_DURATION
	_ignited_time = 0.0
	close_btn.disabled = true
	hint_label.text = "Lit!"

	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_fire_lit"):
		sa.on_fire_lit()
	var am_lit := get_node_or_null("/root/AudioManager")
	if am_lit != null and am_lit.has_method("PlaySFX"):
		am_lit.PlaySFX("world", "fire_crackle")

	torch_sprite.texture = _torch_frames[1] # torch_2 sparks
	torch_glow.visible = true
	torch_light.enabled = true

	# Quick warm flash & screen pulse
	flash_rect.color.a = 0.55
	var fx := create_tween().set_parallel(true)
	fx.tween_property(flash_rect, "color:a", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	panel_box.scale = Vector2(1.05, 1.05)
	fx.tween_property(panel_box, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _update_ignition_frames() -> void:
	if _ignited_time < 0.15:
		torch_sprite.texture = _torch_frames[1] # torch_2 sparks
	elif _ignited_time < 0.27:
		torch_sprite.texture = _torch_frames[2] # torch_3 small flame
	elif _ignited_time < 0.39:
		torch_sprite.texture = _torch_frames[3] # torch_4 medium flame
	else:
		var loop_idx := int(floor((_ignited_time - 0.39) * 8.0)) % 2
		torch_sprite.texture = _torch_frames[3] if loop_idx == 0 else _torch_frames[4]

	var jitter := 0.14 * sin(_flicker_time * 20.0) + 0.08 * cos(_flicker_time * 33.0)
	torch_glow.modulate.a = clampf(0.45 + jitter, 0.28, 0.72)
	torch_light.energy = clampf(0.95 + jitter, 0.72, 1.2)


func _spawn_embers(origin: Vector2, dt: float) -> void:
	_ember_accum += dt * 26.0
	while _ember_accum >= 1.0:
		_ember_accum -= 1.0
		_embers.append({
			"pos": origin + Vector2(_rng.randf_range(-8.0, 8.0), _rng.randf_range(-6.0, 6.0)),
			"vel": Vector2(_rng.randf_range(-14.0, 14.0), _rng.randf_range(-52.0, -24.0)),
			"life": 0.45,
			"max_life": 0.45,
		})


func _update_embers(dt: float) -> void:
	for i in range(_embers.size() - 1, -1, -1):
		var e: Dictionary = _embers[i]
		e["pos"] += Vector2(e["vel"]) * dt
		e["life"] = float(e["life"]) - dt
		if float(e["life"]) <= 0.0:
			_embers.remove_at(i)


func _on_play_area_draw_bg() -> void:
	play_area.draw_rect(Rect2(Vector2.ZERO, PLAY_SIZE), Color("#231924"))
	play_area.draw_rect(Rect2(Vector2.ZERO, PLAY_SIZE), Color("#3b2c39"), false, 1.0)


func _on_overlay_draw() -> void:
	# Subtle warm target halo around fireplace flame zone while active
	if _phase == Phase.ACTIVE:
		var pulse := 0.14 + 0.06 * sin(_fp_time * 5.0)
		overlay_draw.draw_circle(FLAME_ZONE_CENTER, FLAME_ZONE_RADIUS * 0.72, Color(1.0, 0.64, 0.22, pulse))

	# Rising ember particles
	for e in _embers:
		var a := clampf(float(e["life"]) / float(e["max_life"]), 0.0, 1.0)
		var col := Color(1.0, 0.72, 0.28, a * 0.90)
		overlay_draw.draw_rect(Rect2(Vector2(e["pos"]) - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), col)

	# Progress ring around torch head while holding inside flame zone
	if _phase == Phase.ACTIVE and _hold_time > 0.02:
		var head := _get_torch_head_pos()
		var pct := clampf(_hold_time / HOLD_DURATION, 0.0, 1.0)
		overlay_draw.draw_arc(head, 15.0, 0.0, TAU, 28, Color(0.10, 0.08, 0.12, 0.80), 3.0)
		overlay_draw.draw_arc(head, 15.0, -PI * 0.5, -PI * 0.5 + pct * TAU, 28, Color(1.0, 0.78, 0.25, 0.98), 3.0)
