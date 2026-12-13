extends CanvasLayer
class_name BedroomDrawerPanel

signal key_claimed(from_screen_pos: Vector2)
signal panel_closed

const PANEL_POS := Vector2(110.0, 42.0)
const PANEL_SIZE := Vector2(420.0, 276.0)
const KEY_TEX_PATH := "res://assets/items/golden_key.png"

var missing_assets: Array[String] = []

var _dim_bg: ColorRect
var _frame: PanelContainer
var _close_btn: Button
var _canvas: Control
var _key_tex: Texture2D

var _open: bool = false
var _busy: bool = false
var _has_key: bool = true
var _picking_up: bool = false
var _key_hovered: bool = false
var _hovered_decor: String = ""
var _time: float = 0.0
var _lift_progress: float = 0.0
var _key_draw_scale: float = 1.0
var _tw: Tween
var _last_glint_cycle: int = -1
var _prev_key_hovered: bool = false

var _drawer_rect: Rect2 = Rect2(26.0, 12.0, 344.0, 196.0)
var _key_rect: Rect2 = Rect2(166.0, 74.0, 64.0, 72.0)
var _decor_items: Array[Dictionary] = [
	{"id": "ribbon", "rect": Rect2(48.0, 32.0, 66.0, 48.0), "name": "hair ribbon"},
	{"id": "notebook", "rect": Rect2(44.0, 112.0, 82.0, 76.0), "name": "notebook"},
	{"id": "pencils", "rect": Rect2(262.0, 30.0, 86.0, 62.0), "name": "loose pencils"},
	{"id": "button", "rect": Rect2(278.0, 134.0, 52.0, 48.0), "name": "button"},
]


func _ready() -> void:
	layer = 21
	visible = false
	_load_assets()
	_build_ui()


func _load_assets() -> void:
	_key_tex = Player._load_tex(KEY_TEX_PATH)
	if _key_tex == null:
		missing_assets.append(KEY_TEX_PATH)
		_key_tex = Player._create_placeholder_tex(32, 36, Color("#e8c15a"))


func _build_ui() -> void:
	_dim_bg = ColorRect.new()
	_dim_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim_bg.color = Color(0.02, 0.02, 0.04, 0.0)
	_dim_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim_bg)

	_frame = PanelContainer.new()
	_frame.position = PANEL_POS
	_frame.size = PANEL_SIZE
	_frame.pivot_offset = PANEL_SIZE * 0.5
	_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#16131c")
	sb.border_color = Color("#8f7454")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(10)
	_frame.add_theme_stylebox_override("panel", sb)
	add_child(_frame)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_frame.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "Bedside Drawer"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color("#f0d8a2"))
	header.add_child(title)

	_close_btn = Button.new()
	_close_btn.text = "X"
	_close_btn.custom_minimum_size = Vector2(26.0, 22.0)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.pressed.connect(close_panel)
	header.add_child(_close_btn)

	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(396.0, 218.0)
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_on_draw_drawer)
	_canvas.gui_input.connect(_on_canvas_gui_input)
	_canvas.mouse_exited.connect(func() -> void:
		_key_hovered = false
		_hovered_decor = ""
		_canvas.mouse_default_cursor_shape = Control.CURSOR_ARROW
	)
	vbox.add_child(_canvas)


func open_drawer(has_key: bool) -> void:
	_has_key = has_key
	_picking_up = false
	_busy = true
	_open = true
	_key_hovered = false
	_hovered_decor = ""
	_lift_progress = 0.0
	_key_draw_scale = 1.0
	_time = 0.0
	_last_glint_cycle = -1
	_prev_key_hovered = false
	visible = true

	if has_key:
		_play_drawer_slot("key_shine", "world", -2.5, 1.0)

	if _tw != null and _tw.is_valid():
		_tw.kill()
	_dim_bg.color.a = 0.0
	_frame.scale = Vector2(0.76, 0.76)
	_frame.modulate.a = 0.0

	_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_dim_bg, "color:a", 0.72, 0.30).set_trans(Tween.TRANS_SINE)
	_tw.tween_property(_frame, "scale", Vector2.ONE, 0.35)
	_tw.tween_property(_frame, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_SINE)
	_tw.finished.connect(func() -> void:
		_busy = false
	)
	_canvas.queue_redraw()


func close_panel() -> void:
	if not _open or _picking_up:
		return
	close_zoom_out()


func close_zoom_out() -> void:
	if not _open:
		return
	_busy = true
	_picking_up = false
	_play_drawer_slot("drawer_slide", "world", -4.5, 0.90)
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tw.tween_property(_dim_bg, "color:a", 0.0, 0.32).set_trans(Tween.TRANS_SINE)
	_tw.tween_property(_frame, "scale", Vector2(0.78, 0.78), 0.35)
	_tw.tween_property(_frame, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE)
	_tw.finished.connect(func() -> void:
		_open = false
		_busy = false
		visible = false
		panel_closed.emit()
	)


func is_open() -> bool:
	return _open


func is_key_available() -> bool:
	return _open and _has_key and not _picking_up


func _process(delta: float) -> void:
	if not visible:
		return
	var dt := minf(delta, 0.05)
	_time += dt
	if _open and _has_key and not _picking_up:
		var cycle_idx := int(floor(_time / 2.0))
		if fmod(_time, 2.0) < 0.40 and cycle_idx != _last_glint_cycle:
			_last_glint_cycle = cycle_idx
			if _time >= 0.45:
				_play_drawer_slot("key_shine", "world", -6.0, 1.08)
	var target_sc := 1.14 if (_key_hovered and _has_key and not _picking_up) else (1.22 if _picking_up else 1.0)
	_key_draw_scale = lerpf(_key_draw_scale, target_sc, minf(1.0, dt * 14.0))
	_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if not _picking_up:
				close_panel()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_E and not _busy and _has_key and not _picking_up:
			trigger_key_pickup()
			get_viewport().set_input_as_handled()


func _on_canvas_gui_input(event: InputEvent) -> void:
	if not _open or _busy or _picking_up:
		return
	if event is InputEventMouseMotion:
		var mpos := (event as InputEventMouseMotion).position
		_update_hover(mpos)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mpos := (event as InputEventMouseButton).position
		_update_hover(mpos)
		if _has_key and _key_rect.grow(8.0).has_point(mpos):
			trigger_key_pickup()
			_canvas.accept_event()
			return
		for item in _decor_items:
			if (item["rect"] as Rect2).has_point(mpos):
				var am := get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("PlaySFX"):
					am.PlaySFX("ui", "interact")
				var gs := get_node_or_null("/root/GameState")
				if gs != null and gs.has_method("say"):
					gs.say("Girl", "Just some old things.")
				_canvas.accept_event()
				return


func _update_hover(mpos: Vector2) -> void:
	var was_hovered := _prev_key_hovered
	_key_hovered = _has_key and _key_rect.grow(8.0).has_point(mpos)
	_prev_key_hovered = _key_hovered
	if _key_hovered and not was_hovered and not _busy and not _picking_up:
		_play_drawer_slot("key_shine", "world", -7.5, 1.16)
	_hovered_decor = ""
	if not _key_hovered:
		for item in _decor_items:
			if (item["rect"] as Rect2).has_point(mpos):
				_hovered_decor = String(item["id"])
				break
	if _key_hovered or not _hovered_decor.is_empty():
		_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	else:
		_canvas.mouse_default_cursor_shape = Control.CURSOR_ARROW


func trigger_key_pickup() -> void:
	if not _open or not _has_key or _picking_up:
		return
	_picking_up = true
	_busy = true
	_key_hovered = false
	_canvas.mouse_default_cursor_shape = Control.CURSOR_ARROW

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlayNamedSFX"):
		am.PlayNamedSFX("key_pickup", "world")
		am.PlayNamedSFX("key_shine", "world", -2.0, 1.12)

	var lift_tw := create_tween()
	lift_tw.tween_method(func(p: float) -> void:
		_lift_progress = p
	, 0.0, 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	lift_tw.finished.connect(func() -> void:
		var center_local := _key_rect.get_center() + Vector2(0.0, -16.0)
		var screen_pos := _canvas.global_position + center_local
		_has_key = false
		_picking_up = false
		key_claimed.emit(screen_pos)
	)


func _play_drawer_slot(slot: String, cat: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlayNamedSFX"):
		am.PlayNamedSFX(slot, cat, vol_db, pitch)


func _on_draw_drawer() -> void:
	var outer := _drawer_rect.grow(10.0)
	_canvas.draw_rect(Rect2(outer.position + Vector2(4.0, 5.0), outer.size), Color(0.0, 0.0, 0.0, 0.45))
	_canvas.draw_rect(outer, Color("#5b3b24"))
	_canvas.draw_rect(outer, Color("#3a2414"), false, 2.0)

	# Drawer front handle lip at bottom
	var handle_rect := Rect2(outer.position.x + outer.size.x * 0.5 - 32.0, outer.end.y - 4.0, 64.0, 8.0)
	_canvas.draw_rect(handle_rect, Color("#8a6539"))
	_canvas.draw_rect(handle_rect, Color("#2f1c0e"), false, 1.5)

	# Inner drawer floor (felt/wood liner + inner lip shadow)
	_canvas.draw_rect(_drawer_rect, Color("#3e291b"))
	for i in range(6):
		var ly := _drawer_rect.position.y + 24.0 + float(i) * 28.0
		_canvas.draw_line(
			Vector2(_drawer_rect.position.x + 6.0, ly),
			Vector2(_drawer_rect.end.x - 6.0, ly),
			Color(0.18, 0.11, 0.06, 0.35),
			1.0
		)
	_canvas.draw_rect(Rect2(_drawer_rect.position, Vector2(_drawer_rect.size.x, 12.0)), Color(0.0, 0.0, 0.0, 0.28))
	_canvas.draw_rect(Rect2(_drawer_rect.position, Vector2(10.0, _drawer_rect.size.y)), Color(0.0, 0.0, 0.0, 0.22))
	_canvas.draw_rect(_drawer_rect, Color("#2a190e"), false, 2.0)

	_draw_hair_ribbon(_decor_items[0]["rect"], _hovered_decor == "ribbon")
	_draw_notebook(_decor_items[1]["rect"], _hovered_decor == "notebook")
	_draw_pencils(_decor_items[2]["rect"], _hovered_decor == "pencils")
	_draw_button(_decor_items[3]["rect"], _hovered_decor == "button")

	if _has_key and _key_tex != null:
		var base_center := _key_rect.get_center()
		# Shadow under key shrinks as key lifts
		var sh_scale := lerpf(1.0, 0.55, _lift_progress)
		var sh_alpha := lerpf(0.38, 0.16, _lift_progress)
		_canvas.draw_circle(base_center + Vector2(3.0, 8.0), 20.0 * sh_scale, Color(0.0, 0.0, 0.0, sh_alpha))

		var draw_sz := _key_rect.size * _key_draw_scale
		var lift_y := -16.0 * _lift_progress
		var draw_rect := Rect2(base_center - draw_sz * 0.5 + Vector2(0.0, lift_y), draw_sz)
		if _key_hovered and not _picking_up:
			_canvas.draw_circle(base_center + Vector2(0.0, lift_y), 34.0, Color(1.0, 0.86, 0.38, 0.16))
		_canvas.draw_texture_rect(_key_tex, draw_rect, false)

		# Faint glint that sparkles every 2 seconds
		if not _picking_up:
			var cycle := fmod(_time, 2.0)
			if cycle < 0.40:
				var gp := sin((cycle / 0.40) * PI)
				var glint_pos := draw_rect.position + Vector2(draw_sz.x * 0.64, draw_sz.y * 0.32)
				var arm := 9.0 * gp
				_canvas.draw_circle(glint_pos, 6.0 * gp, Color(1.0, 0.96, 0.72, 0.25 * gp))
				_canvas.draw_line(glint_pos - Vector2(arm, 0.0), glint_pos + Vector2(arm, 0.0), Color(1.0, 0.99, 0.85, gp), 1.8)
				_canvas.draw_line(glint_pos - Vector2(0.0, arm), glint_pos + Vector2(0.0, arm), Color(1.0, 0.99, 0.85, gp), 1.8)


func _draw_hair_ribbon(r: Rect2, hovered: bool) -> void:
	var c := r.get_center()
	if hovered:
		_canvas.draw_circle(c, 22.0, Color(1.0, 0.92, 0.78, 0.10))
	var col_main := Color("#b84556")
	var col_hi := Color("#d86b7a")
	var col_dark := Color("#6b222e")
	# Ribbon tails
	_canvas.draw_polygon(PackedVector2Array([c + Vector2(-4, 2), c + Vector2(-22, 18), c + Vector2(-12, 20), c + Vector2(0, 6)]), PackedColorArray([col_dark, col_dark, col_dark, col_dark]))
	_canvas.draw_polygon(PackedVector2Array([c + Vector2(4, 2), c + Vector2(20, 19), c + Vector2(10, 21), c + Vector2(0, 6)]), PackedColorArray([col_dark, col_dark, col_dark, col_dark]))
	# Bow loops
	_canvas.draw_rect(Rect2(c + Vector2(-24, -10), Vector2(20, 14)), col_main)
	_canvas.draw_rect(Rect2(c + Vector2(4, -10), Vector2(20, 14)), col_main)
	_canvas.draw_rect(Rect2(c + Vector2(-20, -8), Vector2(12, 5)), col_hi)
	_canvas.draw_rect(Rect2(c + Vector2(8, -8), Vector2(12, 5)), col_hi)
	_canvas.draw_rect(Rect2(c + Vector2(-5, -7), Vector2(10, 12)), col_dark)
	_canvas.draw_rect(Rect2(c + Vector2(-3, -5), Vector2(6, 8)), col_hi)


func _draw_notebook(r: Rect2, hovered: bool) -> void:
	var nr := Rect2(r.position + Vector2(8.0, 6.0), Vector2(64.0, 64.0))
	if hovered:
		_canvas.draw_rect(nr.grow(3.0), Color(1.0, 0.92, 0.78, 0.14))
	_canvas.draw_rect(Rect2(nr.position + Vector2(3, 4), nr.size), Color(0, 0, 0, 0.30))
	_canvas.draw_rect(nr, Color("#495870"))
	_canvas.draw_rect(Rect2(nr.position, Vector2(9, nr.size.y)), Color("#323d4f"))
	_canvas.draw_rect(nr, Color("#242c3b"), false, 1.5)
	_canvas.draw_rect(Rect2(nr.position + Vector2(18, 16), Vector2(34, 14)), Color("#dfd6c3"))
	for k in range(3):
		_canvas.draw_line(
			nr.position + Vector2(22, 20 + float(k) * 4),
			nr.position + Vector2(48, 20 + float(k) * 4),
			Color("#6e6559"), 1.0
		)


func _draw_pencils(r: Rect2, hovered: bool) -> void:
	var p := r.position
	if hovered:
		_canvas.draw_rect(r, Color(1.0, 0.92, 0.78, 0.10))
	# Pencil 1 (yellow)
	_canvas.draw_line(p + Vector2(10, 22), p + Vector2(68, 12), Color("#e0b248"), 5.0)
	_canvas.draw_line(p + Vector2(68, 12), p + Vector2(76, 10), Color("#d8b898"), 3.5)
	_canvas.draw_line(p + Vector2(75, 10), p + Vector2(79, 9), Color("#262228"), 2.0)
	_canvas.draw_line(p + Vector2(6, 23), p + Vector2(12, 22), Color("#c96b76"), 5.0)
	# Pencil 2 (teal, slightly angled)
	_canvas.draw_line(p + Vector2(16, 44), p + Vector2(72, 36), Color("#4e877e"), 5.0)
	_canvas.draw_line(p + Vector2(72, 36), p + Vector2(80, 35), Color("#d8b898"), 3.5)
	_canvas.draw_line(p + Vector2(79, 35), p + Vector2(83, 34), Color("#262228"), 2.0)
	_canvas.draw_line(p + Vector2(12, 45), p + Vector2(18, 44), Color("#c96b76"), 5.0)


func _draw_button(r: Rect2, hovered: bool) -> void:
	var c := r.get_center()
	if hovered:
		_canvas.draw_circle(c, 16.0, Color(1.0, 0.92, 0.78, 0.14))
	_canvas.draw_circle(c + Vector2(2, 2), 11.0, Color(0, 0, 0, 0.30))
	_canvas.draw_circle(c, 11.0, Color("#cfc6b2"))
	_canvas.draw_arc(c, 11.0, 0.0, TAU, 18, Color("#7d7362"), 1.5)
	_canvas.draw_arc(c, 7.5, 0.0, TAU, 16, Color("#a39986"), 1.0)
	for off in [Vector2(-2.5, -2.5), Vector2(2.5, -2.5), Vector2(-2.5, 2.5), Vector2(2.5, 2.5)]:
		_canvas.draw_circle(c + off, 1.3, Color("#4a4236"))
