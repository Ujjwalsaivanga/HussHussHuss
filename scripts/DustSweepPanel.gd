extends CanvasLayer
class_name DustSweepPanel

signal task_completed
signal panel_closed

const PANEL_SIZE := Vector2(380.0, 250.0)
const PLAY_SIZE := Vector2(360.0, 212.0)
const PILE_CENTER := Vector2(180.0, 114.0)
const MASK_W := 286
const MASK_H := 122
const BRUSH_RADIUS := 14.0 # 28 px diameter round brush
const CLEAR_THRESHOLD := 0.85

enum Phase { CLOSED, OPENING, ACTIVE, REVEALING, CLOSING }

var _phase: int = Phase.CLOSED
var _dust_tex: Texture2D
var _chit_glow_tex: Texture2D
var _broom_texs: Array[Texture2D] = []

var _mask_img: Image
var _mask_tex: ImageTexture
var _dust_mat: ShaderMaterial
var _pile_opaque: PackedByteArray
var _pile_cleared: PackedByteArray
var _total_pile_pixels: int = 1
var _cleared_pile_pixels: int = 0
var _last_poof_decile: int = 0

var _dragging: bool = false
var _pointer_pos: Vector2 = Vector2(72.0, 150.0)
var _prev_pointer_pos: Vector2 = Vector2(72.0, 150.0)
var _drag_dir: Vector2 = Vector2.RIGHT
var _sweep_anim_t: float = 0.0
var _sweep_sfx_timer: float = 0.0
var _reveal_t: float = 0.0
var _particles: Array[Dictionary] = []
var _tween: Tween
var _rng := RandomNumberGenerator.new()

@onready var dim_rect: ColorRect = $DimRect
@onready var panel_box: PanelContainer = $PanelBox
@onready var play_area: Control = $PanelBox/VBox/PlayArea
@onready var chit_underlay: Sprite2D = $PanelBox/VBox/PlayArea/ChitUnderlay
@onready var chit_light: PointLight2D = $PanelBox/VBox/PlayArea/ChitUnderlay/ChitLight
@onready var dust_sprite: Sprite2D = $PanelBox/VBox/PlayArea/DustSprite
@onready var broom_sprite: Sprite2D = $PanelBox/VBox/PlayArea/BroomSprite
@onready var overlay_draw: Control = $PanelBox/VBox/PlayArea/OverlayDraw
@onready var hint_label: Label = $PanelBox/VBox/Header/HintLabel
@onready var close_btn: Button = $PanelBox/VBox/Header/CloseBtn


func _ready() -> void:
	_rng.seed = 4409
	visible = false
	_load_textures()
	_setup_styles()
	_setup_mask_shader()

	play_area.draw.connect(_on_play_area_draw_bg)
	overlay_draw.draw.connect(_on_overlay_draw)
	play_area.gui_input.connect(_on_play_area_gui_input)
	close_btn.pressed.connect(close_panel)


func _load_textures() -> void:
	_dust_tex = Player._load_tex("res://assets/attic/dust_pile_full.png")
	if _dust_tex == null:
		_dust_tex = Player._load_tex("res://assets/attic/dust_pile.png")
	if _dust_tex == null:
		_dust_tex = Player._create_placeholder_tex(MASK_W, MASK_H, Color("#8b7e70"))

	_chit_glow_tex = Player._load_tex("res://assets/attic/chit_glow.png")
	if _chit_glow_tex == null:
		_chit_glow_tex = Player._create_placeholder_tex(64, 60, Color("#f2d179"))

	_broom_texs.clear()
	for i in range(3):
		var bt := Player._load_tex("res://assets/attic/broom_%d.png" % i)
		if bt == null:
			bt = Player._create_placeholder_tex(20, 48, Color("#8f643e"))
		_broom_texs.append(bt)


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

	chit_underlay.texture = _chit_glow_tex
	chit_underlay.position = PILE_CENTER + Vector2(0.0, 10.0)
	chit_underlay.scale = Vector2(0.56, 0.56)
	chit_underlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	chit_light.texture = Player._create_radial_light_texture(128, 54.0)
	chit_light.color = Color(1.0, 0.86, 0.45, 1.0)
	chit_light.energy = 0.9
	chit_light.enabled = false

	dust_sprite.texture = _dust_tex
	dust_sprite.position = PILE_CENTER
	var sx := float(MASK_W) / maxf(1.0, float(_dust_tex.get_width()))
	var sy := float(MASK_H) / maxf(1.0, float(_dust_tex.get_height()))
	dust_sprite.scale = Vector2(sx, sy)
	dust_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	broom_sprite.texture = _broom_texs[0]
	broom_sprite.scale = Vector2(1.5, 1.5)
	broom_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _setup_mask_shader() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform sampler2D mask_tex : filter_nearest;

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float m = texture(mask_tex, UV).a;
	COLOR = vec4(src.rgb, src.a * m) * COLOR_MODULATE_PLACEHOLDER;
}
"""
	# Godot 4 fragment COLOR multiplies modulate automatically only when COLOR isn't overwritten raw,
	# or multiply by COLOR (vertex color) so dust_sprite.modulate.a works!
	shader.code = """
shader_type canvas_item;
uniform sampler2D mask_tex : filter_nearest;

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float m = texture(mask_tex, UV).a;
	COLOR = vec4(src.rgb * COLOR.rgb, src.a * m * COLOR.a);
}
"""
	_dust_mat = ShaderMaterial.new()
	_dust_mat.shader = shader
	dust_sprite.material = _dust_mat

	# Build opaque lookup from dust_pile_full at MASK_W x MASK_H
	var sample_img := _dust_tex.get_image()
	sample_img.resize(MASK_W, MASK_H, Image.INTERPOLATE_NEAREST)
	_pile_opaque.resize(MASK_W * MASK_H)
	_total_pile_pixels = 0
	for y in range(MASK_H):
		for x in range(MASK_W):
			var is_op := 1 if sample_img.get_pixel(x, y).a > 0.2 else 0
			_pile_opaque[y * MASK_W + x] = is_op
			_total_pile_pixels += is_op
	_total_pile_pixels = maxi(1, _total_pile_pixels)


func _reset_mask() -> void:
	_mask_img = Image.create(MASK_W, MASK_H, false, Image.FORMAT_RGBA8)
	_mask_img.fill(Color(1.0, 1.0, 1.0, 1.0))
	_mask_tex = ImageTexture.create_from_image(_mask_img)
	_dust_mat.set_shader_parameter("mask_tex", _mask_tex)

	_pile_cleared.resize(MASK_W * MASK_H)
	_pile_cleared.fill(0)
	_cleared_pile_pixels = 0
	_last_poof_decile = 0


func open_panel() -> void:
	if _phase != Phase.CLOSED:
		return
	_phase = Phase.OPENING
	visible = true
	_dragging = false
	_particles.clear()
	_sweep_anim_t = 0.0
	_sweep_sfx_timer = 0.0
	_reveal_t = 0.0
	_reset_mask()

	dust_sprite.modulate.a = 1.0
	chit_underlay.scale = Vector2(0.56, 0.56)
	chit_light.enabled = false
	close_btn.disabled = false
	_pointer_pos = Vector2(68.0, 152.0)
	_prev_pointer_pos = _pointer_pos
	broom_sprite.position = _pointer_pos
	broom_sprite.rotation = 0.0
	broom_sprite.texture = _broom_texs[0]
	hint_label.text = "Drag broom to sweep the dust (0%)"

	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_task_open"):
		sa.on_task_open()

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


func _on_play_area_gui_input(event: InputEvent) -> void:
	if _phase != Phase.ACTIVE:
		return

	var pos := Vector2.ZERO
	var pressed := false
	var released := false
	var is_move := false

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseMotion:
		pos = event.position
		is_move = true
	elif event is InputEventScreenTouch:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenDrag:
		pos = event.position
		is_move = true
	else:
		return

	pos = pos.clamp(Vector2(8.0, 16.0), PLAY_SIZE - Vector2(8.0, 8.0))
	if pressed:
		_dragging = true
		_pointer_pos = pos
		_prev_pointer_pos = pos
		_erase_segment(_prev_pointer_pos, _pointer_pos)
		play_area.accept_event()
	elif released:
		_dragging = false
		play_area.accept_event()
	elif is_move:
		_pointer_pos = pos
		if _dragging:
			var delta_v := _pointer_pos - _prev_pointer_pos
			if delta_v.length_squared() > 1.0:
				_drag_dir = delta_v.normalized()
			_erase_segment(_prev_pointer_pos, _pointer_pos)
			_prev_pointer_pos = _pointer_pos
			play_area.accept_event()


func _erase_segment(p0: Vector2, p1: Vector2) -> void:
	var dist := p0.distance_to(p1)
	var steps := maxi(1, int(ceil(dist / 4.0)))
	var any_erased := false
	for s in range(steps + 1):
		var t := float(s) / float(steps)
		var pt := p0.lerp(p1, t)
		if _erase_circle_at(pt):
			any_erased = true

	if any_erased:
		_mask_tex.update(_mask_img)
		_spawn_dust_particles(_pointer_pos, _drag_dir, 4)

		var ratio := float(_cleared_pile_pixels) / float(_total_pile_pixels)
		var pct := int(roundf(ratio * 100.0))
		var decile := int(floor(float(pct) / 10.0))
		if decile > _last_poof_decile:
			_last_poof_decile = decile
			_play_optional_sfx("world", "dust_poof")

		if ratio >= CLEAR_THRESHOLD:
			_trigger_reveal()
		else:
			hint_label.text = "Drag broom to sweep the dust (%d%%)" % pct


func _erase_circle_at(play_pt: Vector2) -> bool:
	var mask_origin := PILE_CENTER - Vector2(MASK_W * 0.5, MASK_H * 0.5)
	var local := play_pt - mask_origin
	var r := BRUSH_RADIUS
	var r_sq := r * r

	var x0 := maxi(0, int(floor(local.x - r)))
	var x1 := mini(MASK_W - 1, int(ceil(local.x + r)))
	var y0 := maxi(0, int(floor(local.y - r)))
	var y1 := mini(MASK_H - 1, int(ceil(local.y + r)))
	if x0 > x1 or y0 > y1:
		return false

	var changed := false
	for y in range(y0, y1 + 1):
		var dy := float(y) - local.y
		for x in range(x0, x1 + 1):
			var dx := float(x) - local.x
			if dx * dx + dy * dy <= r_sq:
				var idx := y * MASK_W + x
				if _mask_img.get_pixel(x, y).a > 0.05:
					_mask_img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.0))
					changed = true
					if _pile_opaque[idx] == 1 and _pile_cleared[idx] == 0:
						_pile_cleared[idx] = 1
						_cleared_pile_pixels += 1
	return changed


func _trigger_reveal() -> void:
	if _phase != Phase.ACTIVE:
		return
	_phase = Phase.REVEALING
	_dragging = false
	_reveal_t = 0.0
	close_btn.disabled = true
	hint_label.text = "Clean! Something is glowing underneath..."

	_spawn_dust_particles(PILE_CENTER, Vector2.UP, 24)
	_play_optional_sfx("world", "dust_poof")
	if not _play_optional_sfx("voice", "cough"):
		_play_optional_sfx("world", "cough")

	chit_light.enabled = true

	var fade := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	fade.tween_property(dust_sprite, "modulate:a", 0.0, 0.35)
	fade.finished.connect(func() -> void:
		var sa := get_node_or_null("/root/StoryAudio")
		if sa != null and sa.has_method("on_chit_revealed"):
			sa.on_chit_revealed()
		task_completed.emit()
		get_tree().create_timer(0.8).timeout.connect(func() -> void:
			if is_instance_valid(self) and _phase == Phase.REVEALING:
				close_panel()
		)
	)


func _spawn_dust_particles(origin: Vector2, dir: Vector2, count: int) -> void:
	var dust_colors := [Color("#9b8c7c"), Color("#7c6e5f"), Color("#b5a695")]
	var sparkle_colors := [Color("#ffe89c"), Color("#fff6cc")]
	for i in range(count):
		var is_sparkle := (i % 5 == 0)
		var base_vel := dir * _rng.randf_range(24.0, 58.0) + Vector2(_rng.randf_range(-18.0, 18.0), _rng.randf_range(-34.0, -6.0))
		_particles.append({
			"pos": origin + Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-8.0, 8.0)),
			"vel": base_vel,
			"life": 0.45 if not is_sparkle else 0.38,
			"max_life": 0.45 if not is_sparkle else 0.38,
			"size": 2.0 if is_sparkle else _rng.randf_range(2.5, 4.0),
			"col": sparkle_colors[_rng.randi() % sparkle_colors.size()] if is_sparkle else dust_colors[_rng.randi() % dust_colors.size()],
		})


func _process(delta: float) -> void:
	if not visible:
		return
	var dt := minf(delta, 0.05)
	_sweep_anim_t += dt

	if _dragging and _phase == Phase.ACTIVE:
		var idx := 1 if sin(_sweep_anim_t * 16.0) > 0.0 else 2
		broom_sprite.texture = _broom_texs[idx]
		broom_sprite.rotation = clampf(_drag_dir.x * 0.25, -0.28, 0.28)
		_sweep_sfx_timer -= dt
		if _sweep_sfx_timer <= 0.0:
			_sweep_sfx_timer = 0.22
			_play_optional_sfx("world", "broom_sweep")
	else:
		broom_sprite.texture = _broom_texs[0]
		broom_sprite.rotation = lerpf(broom_sprite.rotation, 0.0, minf(1.0, dt * 12.0))

	broom_sprite.position = _pointer_pos + Vector2(6.0, -14.0)

	if _phase == Phase.REVEALING:
		_reveal_t += dt
		var pulse := 1.0 + 0.08 * sin(_reveal_t * 7.5)
		chit_underlay.scale = Vector2(0.56 * pulse, 0.56 * pulse)
		chit_light.energy = 0.85 + 0.3 * sin(_reveal_t * 7.5)

	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["pos"] += Vector2(p["vel"]) * dt
		p["vel"] = Vector2(p["vel"]) * 0.94
		p["life"] = float(p["life"]) - dt
		if float(p["life"]) <= 0.0:
			_particles.remove_at(i)

	overlay_draw.queue_redraw()


func _on_play_area_draw_bg() -> void:
	play_area.draw_rect(Rect2(Vector2.ZERO, PLAY_SIZE), Color("#1d1622"))
	play_area.draw_rect(Rect2(Vector2.ZERO, PLAY_SIZE), Color("#3c2d3a"), false, 1.0)


func _on_overlay_draw() -> void:
	for p in _particles:
		var a := clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var col: Color = p["col"]
		col.a = a * 0.9
		var sz := float(p["size"])
		overlay_draw.draw_rect(Rect2(Vector2(p["pos"]) - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), col)


func _play_optional_sfx(category: String, clip: String) -> bool:
	var path := "res://assets/%s/%s.wav" % [("audio/voice" if category == "voice" else "audio/sfx/" + category), clip]
	if not ResourceLoader.exists(path):
		return false
	var am := get_node_or_null("/root/AudioManager")
	if am == null:
		return false
	if category == "voice" and am.has_method("PlayVoice"):
		am.PlayVoice(clip)
		return true
	if am.has_method("PlaySFX"):
		am.PlaySFX(category, clip)
		return true
	return false
