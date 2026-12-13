extends CanvasLayer
class_name NoticeBoardPanel

signal panel_closed
signal board_solved
signal dreamcatcher_claimed(screen_pos: Vector2)

const PANEL_SIZE := Vector2(584.0, 328.0)
const PANEL_POSITION := Vector2(28.0, 16.0)
const PHOTO_SIZE := Vector2(232.0, 185.5)
const PHOTO_A_RECT := Rect2(Vector2(36.0, 22.0), Vector2(232.0, 185.5))
const PHOTO_B_RECT := Rect2(Vector2(296.0, 22.0), Vector2(232.0, 185.5))

const ZOOM_TWEEN_DURATION := 0.35
const BOARD_PREVIEW_DURATION := 0.8
const PHOTO_SLIDE_IN_DURATION := 0.45
const CIRCLE_ANIM_DURATION := 0.25
const SOLVE_PAUSE_DURATION := 0.6
const PHOTO_SLIDE_OUT_DURATION := 0.7
const DREAMCATCHER_DROP_DURATION := 0.5
const MIN_STROKE_BBOX_PX := 14.0
const HINT_WINDOW_SEC := 20.0
const HINT_COOLDOWN_SEC := 30.0
const HINT_GLOW_DURATION := 1.5

const DIFF_FALLBACK: Array[Dictionary] = [
	{"id": 0, "name": "Shelf item", "x": 0.66, "y": 0.10, "w": 0.12, "h": 0.12, "cx": 0.72, "cy": 0.16, "radius": 0.06},
	{"id": 1, "name": "Wall tapestry", "x": 0.85, "y": 0.29, "w": 0.12, "h": 0.12, "cx": 0.91, "cy": 0.35, "radius": 0.06},
	{"id": 2, "name": "Vase flowers", "x": 0.76, "y": 0.41, "w": 0.12, "h": 0.12, "cx": 0.82, "cy": 0.47, "radius": 0.06},
	{"id": 3, "name": "Sofa cushion", "x": 0.13, "y": 0.64, "w": 0.12, "h": 0.12, "cx": 0.19, "cy": 0.70, "radius": 0.06},
	{"id": 4, "name": "Mother necklace", "x": 0.36, "y": 0.49, "w": 0.12, "h": 0.12, "cx": 0.42, "cy": 0.55, "radius": 0.06},
]

enum Stage {
	CLOSED,
	PREVIEW_BOARD,
	PHOTOS_SLIDE_IN,
	ACTIVE,
	COMPLETE_PAUSE,
	PHOTOS_SLIDE_OUT,
	DREAMCATCHER_REVEAL,
	CLOSING,
}


class BoardCanvas extends Control:
	var owner_panel: NoticeBoardPanel

	func _gui_input(event: InputEvent) -> void:
		if owner_panel != null:
			owner_panel._on_canvas_gui_input(event)

	func _draw() -> void:
		if owner_panel != null:
			owner_panel._draw_board_canvas(self)


class PipsBar extends Control:
	var found_count: int = 0
	var total_count: int = 5
	var flash_alpha: float = 0.0

	func _draw() -> void:
		for i in range(total_count):
			var center := Vector2(10.0 + float(i) * 16.0, size.y * 0.5)
			if i < found_count:
				var fill_col := Color("#e03c3c").lerp(Color("#ffe17d"), flash_alpha)
				draw_circle(center, 5.0, fill_col)
				draw_arc(center, 5.2, 0.0, TAU, 18, Color("#8a1818"), 1.3)
			else:
				draw_circle(center, 5.0, Color(0.18, 0.12, 0.14, 0.7))
				draw_arc(center, 5.0, 0.0, TAU, 18, Color(0.75, 0.25, 0.25, 0.75), 1.4)


var missing_assets: Array[String] = []

var _stage: int = Stage.CLOSED
var _stage_time: float = 0.0
var _differences: Array[Dictionary] = []
var _found_ids: Array[int] = []
var _circle_anims: Dictionary = {} # diff_id -> {"progress": float, "points": PackedVector2Array}
var _wrong_strokes: Array[Dictionary] = [] # {"photo": int, "points": Array[Vector2], "alpha": float}
var _wrong_timestamps: Array[float] = []
var _active_photo: int = -1
var _drawing_stroke: bool = false
var _current_stroke_uv: Array[Vector2] = []
var _current_stroke_px: Array[Vector2] = []
var _pointer_local: Vector2 = Vector2(-100.0, -100.0)
var _scribble_cooldown: float = 0.0
var _shake_time: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO
var _counter_flash: float = 0.0
var _hint_diff_id: int = -1
var _hint_glow_time: float = 0.0
var _hint_cooldown: float = 0.0
var _hint_unlocked: bool = false
var _debug_show_hits: bool = false
var _sparkles: Array[Dictionary] = []
var _dreamcatcher_claimed_lock: bool = false
var _dreamcatcher_rect: Rect2 = Rect2()
var _elapsed: float = 0.0
var _opened_dialogue_sent: bool = false

var _dim_rect: ColorRect
var _panel: PanelContainer
var _counter_label: Label
var _pips_bar: PipsBar
var _undo_button: Button
var _hint_button: Button
var _close_button: Button
var _caption_label: Label
var _canvas: BoardCanvas

var _tex_board: Texture2D
var _tex_photo_a: Texture2D
var _tex_photo_b: Texture2D
var _tex_dreamcatcher: Texture2D
var _open_tween: Tween
var _close_tween: Tween
var _counter_tween: Tween
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	layer = 20
	visible = false
	_rng.randomize()
	_load_assets()
	_load_differences()
	_build_ui()


func _load_assets() -> void:
	_tex_board = Player._load_tex("res://assets/bedroom/notice_board_zoom.png")
	if _tex_board == null:
		missing_assets.append("res://assets/bedroom/notice_board_zoom.png")
		_tex_board = Player._create_placeholder_tex(512, 288, Color("#8f673f"))

	_tex_photo_a = Player._load_tex("res://assets/bedroom/photo_a.png")
	if _tex_photo_a == null:
		missing_assets.append("res://assets/bedroom/photo_a.png")
		_tex_photo_a = Player._create_placeholder_tex(256, 205, Color("#d4c4a8"))

	_tex_photo_b = Player._load_tex("res://assets/bedroom/photo_b.png")
	if _tex_photo_b == null:
		missing_assets.append("res://assets/bedroom/photo_b.png")
		_tex_photo_b = Player._create_placeholder_tex(256, 205, Color("#c7baa4"))

	_tex_dreamcatcher = Player._load_tex("res://assets/bedroom/dreamcatcher.png")
	if _tex_dreamcatcher == null:
		missing_assets.append("res://assets/bedroom/dreamcatcher.png")
		_tex_dreamcatcher = Player._create_placeholder_tex(128, 240, Color("#c69f68"))


func _load_differences() -> void:
	_differences.clear()
	var path := "res://data/board_differences.json"
	if FileAccess.file_exists(path):
		var raw := FileAccess.get_file_as_string(path)
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary and (parsed as Dictionary).has("differences"):
			var items: Variant = (parsed as Dictionary)["differences"]
			if items is Array and (items as Array).size() == 5:
				for i in range(5):
					var entry: Dictionary = (items as Array)[i]
					_differences.append({
						"id": int(entry.get("id", i)),
						"name": String(entry.get("name", "Diff %d" % (i + 1))),
						"x": float(entry.get("x", 0.5)),
						"y": float(entry.get("y", 0.5)),
						"w": float(entry.get("w", 0.12)),
						"h": float(entry.get("h", 0.12)),
						"cx": float(entry.get("cx", 0.5)),
						"cy": float(entry.get("cy", 0.5)),
						"radius": float(entry.get("radius", 0.06)),
					})
	if _differences.size() != 5:
		for d in DIFF_FALLBACK:
			_differences.append(d.duplicate())


func _build_ui() -> void:
	_dim_rect = ColorRect.new()
	_dim_rect.name = "DimRect"
	_dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim_rect.color = Color(0.02, 0.02, 0.04, 0.0)
	_dim_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim_rect)

	_panel = PanelContainer.new()
	_panel.name = "NoticePanelBox"
	_panel.position = PANEL_POSITION
	_panel.size = PANEL_SIZE
	_panel.pivot_offset = PANEL_SIZE * 0.5
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#17151f")
	frame.border_color = Color("#77634c")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(10)
	frame.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", frame)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	vbox.add_child(header)

	_counter_label = Label.new()
	_counter_label.name = "CounterLabel"
	_counter_label.text = "Differences 0/5"
	_counter_label.custom_minimum_size = Vector2(126.0, 22.0)
	_counter_label.add_theme_font_size_override("font_size", 13)
	_counter_label.add_theme_color_override("font_color", Color("#f0d7a2"))
	header.add_child(_counter_label)

	_pips_bar = PipsBar.new()
	_pips_bar.custom_minimum_size = Vector2(88.0, 22.0)
	header.add_child(_pips_bar)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	_undo_button = Button.new()
	_undo_button.name = "UndoMarkerButton"
	_undo_button.text = "Undo marker"
	_undo_button.custom_minimum_size = Vector2(96.0, 24.0)
	_undo_button.focus_mode = Control.FOCUS_NONE
	_undo_button.add_theme_font_size_override("font_size", 10)
	_undo_button.pressed.connect(clear_wrong_strokes)
	header.add_child(_undo_button)

	_hint_button = Button.new()
	_hint_button.name = "HintButton"
	_hint_button.text = "Hint"
	_hint_button.custom_minimum_size = Vector2(72.0, 24.0)
	_hint_button.focus_mode = Control.FOCUS_NONE
	_hint_button.visible = false
	_hint_button.add_theme_font_size_override("font_size", 10)
	_hint_button.pressed.connect(trigger_hint)
	header.add_child(_hint_button)

	_close_button = Button.new()
	_close_button.name = "CloseButton"
	_close_button.text = "X"
	_close_button.custom_minimum_size = Vector2(28.0, 24.0)
	_close_button.focus_mode = Control.FOCUS_NONE
	_close_button.pressed.connect(close_panel)
	header.add_child(_close_button)

	_canvas = BoardCanvas.new()
	_canvas.name = "BoardCanvas"
	_canvas.owner_panel = self
	_canvas.custom_minimum_size = Vector2(560.0, 232.0)
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vbox.add_child(_canvas)

	_caption_label = Label.new()
	_caption_label.name = "CaptionLabel"
	_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_label.add_theme_font_size_override("font_size", 10)
	_caption_label.add_theme_color_override("font_color", Color("#ddd2c0"))
	_caption_label.text = "Circle or click the 5 differences on photo A or B."
	vbox.add_child(_caption_label)


func open_board(saved_found_diffs: Array[int] = []) -> void:
	if _close_tween != null and _close_tween.is_valid():
		_close_tween.kill()
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()

	_found_ids.clear()
	_circle_anims.clear()
	for id_val in saved_found_diffs:
		var did := int(id_val)
		if did >= 0 and did < _differences.size() and not _found_ids.has(did):
			_found_ids.append(did)
			_circle_anims[did] = {
				"progress": 1.0,
				"points": _build_wobbly_circle_uv(_differences[did], did * 31 + 7),
			}

	_wrong_strokes.clear()
	_wrong_timestamps.clear()
	_active_photo = -1
	_drawing_stroke = false
	_current_stroke_uv.clear()
	_current_stroke_px.clear()
	_shake_time = 0.0
	_shake_offset = Vector2.ZERO
	_counter_flash = 0.0
	_hint_diff_id = -1
	_hint_glow_time = 0.0
	_hint_cooldown = 0.0
	_hint_unlocked = false
	_hint_button.visible = false
	_dreamcatcher_claimed_lock = false
	_sparkles.clear()
	_opened_dialogue_sent = false
	_stage = Stage.PREVIEW_BOARD
	_stage_time = 0.0
	_elapsed = 0.0

	_refresh_counter_ui(false)
	_undo_button.visible = true
	_caption_label.text = "Looking closely at the pinboard..."
	visible = true

	var gs := _get_game_state()
	if gs != null and not _opened_dialogue_sent:
		_opened_dialogue_sent = true
		gs.say("Girl", "These two photos look the same... but they're not.")

	_panel.scale = Vector2(0.84, 0.84)
	_panel.modulate.a = 0.0
	_dim_rect.color = Color(0.02, 0.02, 0.04, 0.0)
	_open_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_open_tween.tween_property(_dim_rect, "color:a", 0.76, ZOOM_TWEEN_DURATION).set_trans(Tween.TRANS_SINE)
	_open_tween.tween_property(_panel, "scale", Vector2.ONE, ZOOM_TWEEN_DURATION)
	_open_tween.tween_property(_panel, "modulate:a", 1.0, ZOOM_TWEEN_DURATION * 0.7).set_trans(Tween.TRANS_SINE)

	_canvas.queue_redraw()


func close_panel() -> void:
	if _stage == Stage.CLOSED or _stage == Stage.CLOSING:
		return
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	if _close_tween != null and _close_tween.is_valid():
		_close_tween.kill()

	_drawing_stroke = false
	_active_photo = -1
	_sync_saved_diffs_to_gamestate()
	_stage = Stage.CLOSING
	_stage_time = 0.0

	_close_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_close_tween.tween_property(_dim_rect, "color:a", 0.0, ZOOM_TWEEN_DURATION)
	_close_tween.tween_property(_panel, "scale", Vector2(0.84, 0.84), ZOOM_TWEEN_DURATION)
	_close_tween.tween_property(_panel, "modulate:a", 0.0, ZOOM_TWEEN_DURATION * 0.85)
	_close_tween.finished.connect(func() -> void:
		_stage = Stage.CLOSED
		visible = false
		panel_closed.emit()
	)


func is_open() -> bool:
	return _stage != Stage.CLOSED


func get_found_count() -> int:
	return _found_ids.size()


func get_stage() -> int:
	return _stage


func toggle_debug_hits() -> void:
	_debug_show_hits = not _debug_show_hits
	if _canvas != null:
		_canvas.queue_redraw()


func clear_wrong_strokes() -> void:
	_wrong_strokes.clear()
	if _canvas != null:
		_canvas.queue_redraw()


func trigger_hint() -> void:
	if _stage != Stage.ACTIVE or _hint_cooldown > 0.0:
		return
	var remaining := _get_remaining_diff_ids()
	if remaining.is_empty():
		return
	_hint_diff_id = remaining[0]
	_hint_glow_time = HINT_GLOW_DURATION
	_hint_cooldown = HINT_COOLDOWN_SEC
	_update_hint_button()
	_play_slot("marker_scribble", "world")
	_canvas.queue_redraw()


func simulate_find_by_click(photo_index: int, diff_id: int) -> bool:
	if _stage != Stage.ACTIVE or diff_id < 0 or diff_id >= _differences.size():
		return false
	var d := _differences[diff_id]
	var rect := PHOTO_A_RECT if photo_index == 0 else PHOTO_B_RECT
	var pt := Vector2(rect.position.x + d["cx"] * rect.size.x, rect.position.y + d["cy"] * rect.size.y)
	_evaluate_click(photo_index, pt)
	return _found_ids.has(diff_id)


func _unhandled_input(event: InputEvent) -> void:
	if _stage == Stage.CLOSED or _stage == Stage.CLOSING:
		return
	if event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.keycode == KEY_ESCAPE:
				close_panel()
				get_viewport().set_input_as_handled()
			elif key_ev.keycode == KEY_H:
				toggle_debug_hits()
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _stage == Stage.CLOSED:
		return
	var dt := minf(delta, 0.05)
	_elapsed += dt
	_stage_time += dt
	if _scribble_cooldown > 0.0:
		_scribble_cooldown = maxf(0.0, _scribble_cooldown - dt)

	if _hint_cooldown > 0.0:
		_hint_cooldown = maxf(0.0, _hint_cooldown - dt)
		_update_hint_button()

	if _hint_glow_time > 0.0:
		_hint_glow_time = maxf(0.0, _hint_glow_time - dt)
		if _hint_glow_time <= 0.0:
			_hint_diff_id = -1

	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - dt)
		var amp := 4.5 * (_shake_time / 0.22)
		_shake_offset = Vector2(sin(_elapsed * 78.0) * amp, cos(_elapsed * 64.0) * amp * 0.5)
		if _shake_time <= 0.0:
			_shake_offset = Vector2.ZERO

	# Animate hand-drawn circles (0.25s)
	for did in _circle_anims.keys():
		var cdata: Dictionary = _circle_anims[did]
		var prog := float(cdata.get("progress", 1.0))
		if prog < 1.0:
			cdata["progress"] = minf(1.0, prog + dt / CIRCLE_ANIM_DURATION)

	# Fade wrong strokes over ~1.4s
	for i in range(_wrong_strokes.size() - 1, -1, -1):
		var ws: Dictionary = _wrong_strokes[i]
		var a := float(ws.get("alpha", 1.0)) - dt * 0.72
		if a <= 0.0:
			_wrong_strokes.remove_at(i)
		else:
			ws["alpha"] = a

	match _stage:
		Stage.PREVIEW_BOARD:
			if _stage_time >= BOARD_PREVIEW_DURATION:
				_stage = Stage.PHOTOS_SLIDE_IN
				_stage_time = 0.0
				_play_slot("paper_slide", "world")
				_caption_label.text = "Circle or click the 5 differences on photo A or B."
		Stage.PHOTOS_SLIDE_IN:
			if _stage_time >= PHOTO_SLIDE_IN_DURATION:
				_stage = Stage.ACTIVE
				_stage_time = 0.0
		Stage.COMPLETE_PAUSE:
			_counter_flash = 0.5 + 0.5 * sin(_elapsed * 18.0)
			_pips_bar.flash_alpha = _counter_flash
			_pips_bar.queue_redraw()
			if _stage_time >= SOLVE_PAUSE_DURATION:
				_stage = Stage.PHOTOS_SLIDE_OUT
				_stage_time = 0.0
				_undo_button.visible = false
				_hint_button.visible = false
				_play_slot("paper_slide", "world")
		Stage.PHOTOS_SLIDE_OUT:
			if _stage_time >= PHOTO_SLIDE_OUT_DURATION:
				_enter_dreamcatcher_reveal()
		Stage.DREAMCATCHER_REVEAL:
			_update_sparkles(dt)

	_canvas.queue_redraw()


func _enter_dreamcatcher_reveal() -> void:
	_stage = Stage.DREAMCATCHER_REVEAL
	_stage_time = 0.0
	_counter_flash = 0.0
	_pips_bar.flash_alpha = 0.0
	_pips_bar.queue_redraw()
	_play_slot("item_reveal", "ui")
	_caption_label.text = "Mom's dreamcatcher... but one tassel is missing. (Click to take)"
	_spawn_reveal_sparkles()
	board_solved.emit()
	var gs := _get_game_state()
	if gs != null:
		gs.say("Girl", "Mom's dreamcatcher... but one tassel is missing.")


func _spawn_reveal_sparkles() -> void:
	_sparkles.clear()
	var cx := _canvas.size.x * 0.5
	var cy := _canvas.size.y * 0.52
	for i in range(18):
		_sparkles.append({
			"pos": Vector2(cx + _rng.randf_range(-56.0, 56.0), cy + _rng.randf_range(-80.0, 72.0)),
			"vel": Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-24.0, -8.0)),
			"life": _rng.randf_range(0.5, 1.4),
			"max_life": 1.4,
			"size": _rng.randf_range(2.0, 4.0),
		})


func _update_sparkles(dt: float) -> void:
	var cx := _canvas.size.x * 0.5
	var cy := _canvas.size.y * 0.52
	for sp in _sparkles:
		sp["life"] = float(sp["life"]) - dt
		sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * dt
		if float(sp["life"]) <= 0.0:
			sp["pos"] = Vector2(cx + _rng.randf_range(-52.0, 52.0), cy + _rng.randf_range(-64.0, 74.0))
			sp["life"] = float(sp["max_life"])


func _on_canvas_gui_input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	if event is InputEventMouseMotion:
		pos = (event as InputEventMouseMotion).position
		_pointer_local = pos
		if _stage == Stage.ACTIVE and _drawing_stroke:
			_append_stroke_point(pos)
		return
	elif event is InputEventScreenDrag:
		pos = (event as InputEventScreenDrag).position
		_pointer_local = pos
		if _stage == Stage.ACTIVE and _drawing_stroke:
			_append_stroke_point(pos)
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		pos = mb.position
		_pointer_local = pos
		if mb.pressed:
			_handle_pointer_down(pos)
		else:
			_handle_pointer_up(pos)
		_canvas.accept_event()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		pos = st.position
		_pointer_local = pos
		if st.pressed:
			_handle_pointer_down(pos)
		else:
			_handle_pointer_up(pos)
		_canvas.accept_event()


func _handle_pointer_down(pos: Vector2) -> void:
	if _stage == Stage.DREAMCATCHER_REVEAL:
		if not _dreamcatcher_claimed_lock and _stage_time >= DREAMCATCHER_DROP_DURATION * 0.6:
			var hit_rect := _dreamcatcher_rect.grow(14.0)
			if hit_rect.has_point(pos):
				_claim_dreamcatcher()
		return

	if _stage != Stage.ACTIVE:
		return

	var photo_idx := _photo_at_point(pos)
	if photo_idx < 0:
		return
	_active_photo = photo_idx
	_drawing_stroke = true
	_current_stroke_px = [pos]
	_current_stroke_uv = [_to_photo_uv(photo_idx, pos)]
	_play_slot("marker_scribble", "world")
	_scribble_cooldown = 0.22


func _append_stroke_point(pos: Vector2) -> void:
	if _active_photo < 0:
		return
	var rect := _get_photo_rect(_active_photo)
	var clamped := Vector2(
		clampf(pos.x, rect.position.x, rect.end.x),
		clampf(pos.y, rect.position.y, rect.end.y)
	)
	if _current_stroke_px.is_empty() or _current_stroke_px[-1].distance_to(clamped) >= 3.0:
		# Subtle organic hand wobble
		var wobble := Vector2(sin(float(_current_stroke_px.size()) * 1.9), cos(float(_current_stroke_px.size()) * 2.3)) * 0.7
		var wpos := clamped + wobble
		_current_stroke_px.append(wpos)
		_current_stroke_uv.append(_to_photo_uv(_active_photo, wpos))
		if _scribble_cooldown <= 0.0:
			_play_slot("marker_scribble", "world")
			_scribble_cooldown = 0.22
		_canvas.queue_redraw()


func _handle_pointer_up(pos: Vector2) -> void:
	if _stage != Stage.ACTIVE or not _drawing_stroke:
		_drawing_stroke = false
		_active_photo = -1
		return
	_drawing_stroke = false
	var photo_idx := _active_photo
	_active_photo = -1
	if photo_idx < 0 or _current_stroke_px.is_empty():
		_current_stroke_px.clear()
		_current_stroke_uv.clear()
		return

	var min_pt := _current_stroke_px[0]
	var max_pt := _current_stroke_px[0]
	for p in _current_stroke_px:
		min_pt = min_pt.min(p)
		max_pt = max_pt.max(p)
	var bbox_size := max_pt - min_pt

	if maxf(bbox_size.x, bbox_size.y) >= MIN_STROKE_BBOX_PX:
		_evaluate_stroke(photo_idx, _current_stroke_uv)
	else:
		_evaluate_click(photo_idx, pos)

	_current_stroke_px.clear()
	_current_stroke_uv.clear()
	_canvas.queue_redraw()


func _evaluate_stroke(photo_idx: int, stroke_uv: Array[Vector2]) -> void:
	if stroke_uv.is_empty():
		return
	var uv_min := stroke_uv[0]
	var uv_max := stroke_uv[0]
	for uv in stroke_uv:
		uv_min = uv_min.min(uv)
		uv_max = uv_max.max(uv)
	var stroke_center := (uv_min + uv_max) * 0.5
	var stroke_rect := Rect2(uv_min, (uv_max - uv_min).max(Vector2(0.02, 0.02)))

	var matched_id := _match_diff(stroke_center, stroke_rect, false)
	if matched_id >= 0:
		_mark_diff_found(matched_id)
		return

	# Do not penalize accidentally circling an already-found spot
	if _match_diff(stroke_center, stroke_rect, true) >= 0:
		return

	_record_wrong_stroke(photo_idx, stroke_uv)


func _evaluate_click(photo_idx: int, pos: Vector2) -> void:
	var click_uv := _to_photo_uv(photo_idx, pos)
	var click_rect := Rect2(click_uv - Vector2(0.015, 0.015), Vector2(0.03, 0.03))
	var matched_id := _match_diff(click_uv, click_rect, false)
	if matched_id >= 0:
		_mark_diff_found(matched_id)
		return
	if _match_diff(click_uv, click_rect, true) >= 0:
		return

	# Tiny X / dot mark fades out cleanly on wrong click
	var dot_stroke: Array[Vector2] = [
		click_uv + Vector2(-0.015, -0.015),
		click_uv + Vector2(0.015, 0.015),
	]
	_record_wrong_stroke(photo_idx, dot_stroke)


func _match_diff(center_uv: Vector2, stroke_uv_rect: Rect2, match_already_found: bool) -> int:
	var best_id := -1
	var best_dist := INF
	for i in range(_differences.size()):
		var did := int(_differences[i]["id"])
		var already := _found_ids.has(did)
		if match_already_found != already:
			continue
		var d: Dictionary = _differences[i]
		var d_center := Vector2(float(d["cx"]), float(d["cy"]))
		var d_rect := Rect2(float(d["x"]), float(d["y"]), float(d["w"]), float(d["h"])).grow(0.022)
		var r := maxf(float(d.get("radius", 0.06)) * 1.25, 0.07)
		var dist := center_uv.distance_to(d_center)
		var inside_center := dist <= r or d_rect.has_point(center_uv)
		var overlap_rect := stroke_uv_rect.intersection(d_rect)
		var overlap_ratio := (overlap_rect.get_area() / maxf(d_rect.get_area(), 0.0001))
		if inside_center or (overlap_ratio >= 0.35 and dist <= r * 1.7):
			if dist < best_dist:
				best_dist = dist
				best_id = did
	return best_id


func _mark_diff_found(diff_id: int) -> void:
	if _found_ids.has(diff_id):
		return
	_found_ids.append(diff_id)
	_circle_anims[diff_id] = {
		"progress": 0.0,
		"points": _build_wobbly_circle_uv(_differences[diff_id], diff_id * 31 + 7),
	}
	if _hint_diff_id == diff_id:
		_hint_diff_id = -1
		_hint_glow_time = 0.0
	_sync_saved_diffs_to_gamestate()
	_refresh_counter_ui(true)
	_play_slot("diff_found", "world")

	if _found_ids.size() >= _differences.size():
		_stage = Stage.COMPLETE_PAUSE
		_stage_time = 0.0
		_play_slot("board_complete", "ui")
		_caption_label.text = "All 5 differences spotted!"


func _record_wrong_stroke(photo_idx: int, stroke_uv: Array[Vector2]) -> void:
	_wrong_strokes.append({
		"photo": photo_idx,
		"points": stroke_uv.duplicate(),
		"alpha": 1.0,
	})
	_shake_time = 0.22
	_play_slot("wrong_mark", "world")

	var now := Time.get_ticks_msec() / 1000.0
	_wrong_timestamps.append(now)
	var cutoff := now - HINT_WINDOW_SEC
	while not _wrong_timestamps.is_empty() and _wrong_timestamps[0] < cutoff:
		_wrong_timestamps.remove_at(0)
	if _wrong_timestamps.size() >= 3 and not _hint_unlocked:
		_hint_unlocked = true
		_hint_button.visible = true
		_update_hint_button()


func _claim_dreamcatcher() -> void:
	_dreamcatcher_claimed_lock = true
	var local_center := _dreamcatcher_rect.get_center()
	var screen_pos := _canvas.get_global_transform_with_canvas() * local_center
	_play_slot("item_reveal", "ui")
	dreamcatcher_claimed.emit(screen_pos)
	close_panel()


func _refresh_counter_ui(pop: bool) -> void:
	var n := _found_ids.size()
	_counter_label.text = "Differences %d/5" % n
	_pips_bar.found_count = n
	_pips_bar.queue_redraw()
	if pop:
		_counter_label.pivot_offset = _counter_label.size * 0.5
		if _counter_tween != null and _counter_tween.is_valid():
			_counter_tween.kill()
		_counter_label.scale = Vector2(1.22, 1.22)
		_counter_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_counter_tween.tween_property(_counter_label, "scale", Vector2.ONE, 0.24)


func _update_hint_button() -> void:
	if not _hint_button.visible:
		return
	if _hint_cooldown > 0.0:
		_hint_button.disabled = true
		_hint_button.text = "Hint (%ds)" % int(ceilf(_hint_cooldown))
	else:
		_hint_button.disabled = false
		_hint_button.text = "Hint"


func _get_remaining_diff_ids() -> Array[int]:
	var rem: Array[int] = []
	for d in _differences:
		var did := int(d["id"])
		if not _found_ids.has(did):
			rem.append(did)
	return rem


func _sync_saved_diffs_to_gamestate() -> void:
	var gs := _get_game_state()
	if gs == null:
		return
	var copy_arr: Array[int] = []
	for d in _found_ids:
		copy_arr.append(int(d))
	gs.board_found_diffs = copy_arr


func _build_wobbly_circle_uv(diff: Dictionary, seed_val: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var cx := float(diff["cx"])
	var cy := float(diff["cy"])
	var rx := clampf(float(diff["w"]) * 0.58, 0.058, 0.095)
	var ry := clampf(float(diff["h"]) * 0.58, 0.058, 0.095)
	var local_rng := RandomNumberGenerator.new()
	local_rng.seed = seed_val
	var steps := 26
	var start_ang := -0.6
	for i in range(steps + 3):
		var t := float(i) / float(steps)
		var ang := start_ang + t * TAU
		var wobble := 1.0 + local_rng.randf_range(-0.07, 0.07)
		pts.append(Vector2(
			cx + cos(ang) * rx * wobble,
			cy + sin(ang) * ry * wobble
		))
	return pts


func _photo_at_point(pos: Vector2) -> int:
	if _get_photo_rect(0).has_point(pos):
		return 0
	if _get_photo_rect(1).has_point(pos):
		return 1
	return -1


func _get_photo_rect(photo_idx: int) -> Rect2:
	var base := PHOTO_A_RECT if photo_idx == 0 else PHOTO_B_RECT
	return Rect2(base.position + _shake_offset, base.size)


func _to_photo_uv(photo_idx: int, pos: Vector2) -> Vector2:
	var rect := _get_photo_rect(photo_idx)
	return Vector2(
		clampf((pos.x - rect.position.x) / rect.size.x, 0.0, 1.0),
		clampf((pos.y - rect.position.y) / rect.size.y, 0.0, 1.0)
	)


func _draw_board_canvas(canvas: Control) -> void:
	var area := canvas.size
	# Cork board backdrop fitted strictly within _canvas bounds so header and frame stay clear
	if _tex_board != null:
		var tw := float(_tex_board.get_width())
		var th := float(_tex_board.get_height())
		var src_ratio := tw / maxf(1.0, th)
		var dst_ratio := area.x / maxf(1.0, area.y)
		var src_rect := Rect2(Vector2.ZERO, Vector2(tw, th))
		if src_ratio > dst_ratio:
			var crop_w := th * dst_ratio
			src_rect = Rect2((tw - crop_w) * 0.5, 0.0, crop_w, th)
		else:
			var crop_h := tw / maxf(0.01, dst_ratio)
			src_rect = Rect2(0.0, (th - crop_h) * 0.5, tw, crop_h)
		var dim_tint := Color.WHITE if _stage == Stage.PREVIEW_BOARD else Color(0.84, 0.80, 0.76, 1.0)
		canvas.draw_texture_rect_region(_tex_board, Rect2(Vector2.ZERO, area), src_rect, dim_tint)

	# Empty brass hook pin (visible when dreamcatcher is about to drop / behind photos)
	if _stage >= Stage.PHOTOS_SLIDE_OUT:
		var hook_pos := Vector2(area.x * 0.5, 22.0)
		canvas.draw_circle(hook_pos + Vector2(1.0, 2.0), 6.0, Color(0.0, 0.0, 0.0, 0.35))
		canvas.draw_circle(hook_pos, 5.0, Color("#b89552"))
		canvas.draw_arc(hook_pos, 5.0, 0.0, TAU, 18, Color("#4a361a"), 1.5)

	if _stage == Stage.PREVIEW_BOARD:
		return

	if _stage == Stage.PHOTOS_SLIDE_IN or _stage == Stage.ACTIVE or _stage == Stage.COMPLETE_PAUSE or _stage == Stage.PHOTOS_SLIDE_OUT:
		_draw_both_photos(canvas)

	if _stage == Stage.DREAMCATCHER_REVEAL:
		_draw_dreamcatcher_reveal(canvas)

	# Red marker cursor over photos when active
	if _stage == Stage.ACTIVE and _photo_at_point(_pointer_local) >= 0:
		_draw_red_marker_tip(canvas, _pointer_local)


func _draw_both_photos(canvas: Control) -> void:
	var board_center := canvas.size * 0.5
	for photo_idx in [0, 1]:
		var base_rect := _get_photo_rect(photo_idx)
		var tex := _tex_photo_a if photo_idx == 0 else _tex_photo_b
		var draw_center := base_rect.get_center()
		var draw_rot := 0.0
		var draw_scale := Vector2.ONE
		var draw_alpha := 1.0

		if _stage == Stage.PHOTOS_SLIDE_IN:
			var t := clampf(_stage_time / PHOTO_SLIDE_IN_DURATION, 0.0, 1.0)
			var ease_t := 1.0 - pow(1.0 - t, 3.0)
			draw_center = board_center.lerp(base_rect.get_center(), ease_t)
			draw_scale = Vector2.ONE * lerpf(0.45, 1.0, ease_t)
			draw_alpha = clampf(ease_t * 1.2, 0.0, 1.0)
		elif _stage == Stage.PHOTOS_SLIDE_OUT:
			var t := clampf(_stage_time / PHOTO_SLIDE_OUT_DURATION, 0.0, 1.0)
			var ease_in := t * t * t
			var dir_x := -1.0 if photo_idx == 0 else 1.0
			draw_center = base_rect.get_center() + Vector2(dir_x * 460.0 * ease_in, 24.0 * ease_in)
			draw_rot = deg_to_rad(dir_x * 8.0 * ease_in)

		canvas.draw_set_transform(draw_center, draw_rot, draw_scale)
		var local_rect := Rect2(-base_rect.size * 0.5, base_rect.size)
		canvas.draw_rect(Rect2(local_rect.position + Vector2(3.0, 4.0), local_rect.size), Color(0.0, 0.0, 0.0, 0.38 * draw_alpha))
		canvas.draw_texture_rect(tex, local_rect, false, Color(1.0, 1.0, 1.0, draw_alpha))

		# Label "A" / "B" pinned neatly at bottom center of photo
		var font := ThemeDB.fallback_font
		var lbl := "A" if photo_idx == 0 else "B"
		if font != null:
			var tag_rect := Rect2(-14.0, local_rect.end.y + 4.0, 28.0, 16.0)
			canvas.draw_rect(tag_rect, Color(0.95, 0.90, 0.78, 0.92 * draw_alpha))
			canvas.draw_rect(tag_rect, Color("#5b4228", draw_alpha), false, 1.2)
			canvas.draw_string(font, Vector2(-4.0, local_rect.end.y + 16.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color("#6e1a1a", draw_alpha))

		# Hint glow pulse (1.5s) on active stage
		if _stage == Stage.ACTIVE and _hint_diff_id >= 0 and _hint_glow_time > 0.0:
			var hd := _differences[_hint_diff_id]
			var hc := local_rect.position + Vector2(float(hd["cx"]) * local_rect.size.x, float(hd["cy"]) * local_rect.size.y)
			var pulse := 0.5 + 0.5 * sin(_elapsed * 10.0)
			var hr := maxf(float(hd["w"]), float(hd["h"])) * local_rect.size.x * 0.58
			canvas.draw_circle(hc, hr, Color(1.0, 0.90, 0.35, 0.24 * pulse))
			canvas.draw_arc(hc, hr, 0.0, TAU, 24, Color(1.0, 0.88, 0.32, 0.85 * pulse), 2.2)

		# Found animated hand-drawn red circles (synced on BOTH photos)
		for did in _found_ids:
			if _circle_anims.has(did):
				var cdata: Dictionary = _circle_anims[did]
				var pts_uv: PackedVector2Array = cdata["points"]
				var prog := float(cdata.get("progress", 1.0))
				var count := maxi(2, int(ceilf(float(pts_uv.size()) * prog)))
				var px_pts := PackedVector2Array()
				for k in range(count):
					var uv: Vector2 = pts_uv[k]
					px_pts.append(local_rect.position + Vector2(uv.x * local_rect.size.x, uv.y * local_rect.size.y))
				if px_pts.size() >= 2:
					canvas.draw_polyline(px_pts, Color(0.86, 0.14, 0.14, draw_alpha), 3.2, true)

		# Wrong fading strokes (drawn on their photo)
		for ws in _wrong_strokes:
			if int(ws.get("photo", -1)) == photo_idx:
				var w_uv: Array = ws["points"]
				var wa := float(ws.get("alpha", 1.0)) * draw_alpha
				if w_uv.size() >= 2:
					var px_pts := PackedVector2Array()
					for uv in w_uv:
						px_pts.append(local_rect.position + Vector2((uv as Vector2).x * local_rect.size.x, (uv as Vector2).y * local_rect.size.y))
					canvas.draw_polyline(px_pts, Color(0.88, 0.22, 0.22, wa), 3.0, true)

		# Current active freehand stroke
		if _stage == Stage.ACTIVE and _drawing_stroke and _active_photo == photo_idx and _current_stroke_uv.size() >= 2:
			var px_pts := PackedVector2Array()
			for uv in _current_stroke_uv:
				px_pts.append(local_rect.position + Vector2(uv.x * local_rect.size.x, uv.y * local_rect.size.y))
			canvas.draw_polyline(px_pts, Color("#d92626"), 3.2, true)

		# Debug H hit regions
		if _debug_show_hits:
			for i in range(_differences.size()):
				var d: Dictionary = _differences[i]
				var dr := Rect2(
					local_rect.position.x + float(d["x"]) * local_rect.size.x,
					local_rect.position.y + float(d["y"]) * local_rect.size.y,
					float(d["w"]) * local_rect.size.x,
					float(d["h"]) * local_rect.size.y
				)
				var dc := local_rect.position + Vector2(float(d["cx"]) * local_rect.size.x, float(d["cy"]) * local_rect.size.y)
				var rpx := float(d.get("radius", 0.06)) * local_rect.size.x
				var col := Color(0.2, 0.95, 0.45, 0.8) if _found_ids.has(int(d["id"])) else Color(0.2, 0.85, 1.0, 0.85)
				canvas.draw_rect(dr, Color(col.r, col.g, col.b, 0.18))
				canvas.draw_rect(dr, col, false, 1.5)
				canvas.draw_arc(dc, rpx, 0.0, TAU, 20, Color(1.0, 0.92, 0.2, 0.7), 1.2)
				if font != null:
					canvas.draw_string(font, dc + Vector2(-3.0, 4.0), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color.WHITE)

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_dreamcatcher_reveal(canvas: Control) -> void:
	if _tex_dreamcatcher == null:
		return
	var hook_pos := Vector2(canvas.size.x * 0.5, 22.0)
	var target_h := 196.0
	var aspect := float(_tex_dreamcatcher.get_width()) / maxf(1.0, float(_tex_dreamcatcher.get_height()))
	var dc_size := Vector2(target_h * aspect, target_h)
	var drop_t := clampf(_stage_time / DREAMCATCHER_DROP_DURATION, 0.0, 1.0)
	var ease_drop := 1.0 - pow(1.0 - drop_t, 2.5)
	var drop_y := lerpf(-34.0, 0.0, ease_drop)
	var sway_rot := sin(_elapsed * 2.1) * 0.042 * ease_drop
	var alpha := clampf(drop_t * 1.4, 0.0, 1.0)

	# Sparkle particles behind/around
	for sp in _sparkles:
		var sp_pos: Vector2 = sp["pos"]
		var s := float(sp["size"]) * (0.6 + 0.4 * sin(_elapsed * 6.0 + sp_pos.x))
		var sa := clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0) * alpha
		canvas.draw_rect(Rect2(sp_pos - Vector2(s * 0.5, s * 0.5), Vector2(s, s)), Color(1.0, 0.92, 0.58, sa * 0.85))

	canvas.draw_set_transform(hook_pos + Vector2(0.0, drop_y), sway_rot, Vector2.ONE)
	var local_dc := Rect2(Vector2(-dc_size.x * 0.5, -6.0), dc_size)
	_dreamcatcher_rect = Rect2(hook_pos + local_dc.position + Vector2(0.0, drop_y), dc_size)
	canvas.draw_texture_rect(_tex_dreamcatcher, local_dc, false, Color(1.0, 1.0, 1.0, alpha))

	# Subtle hover cue once dropped
	if drop_t >= 0.8 and _dreamcatcher_rect.grow(10.0).has_point(_pointer_local) and not _dreamcatcher_claimed_lock:
		canvas.draw_rect(local_dc.grow(3.0), Color(1.0, 0.90, 0.45, 0.45), false, 2.0)

	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_red_marker_tip(canvas: Control, pos: Vector2) -> void:
	canvas.draw_circle(pos, 2.5, Color("#d92626"))
	canvas.draw_line(pos, pos + Vector2(10.0, -12.0), Color("#c42323"), 4.0)
	canvas.draw_line(pos + Vector2(2.0, -3.0), pos + Vector2(9.0, -11.0), Color("#ececec"), 2.0)
	canvas.draw_line(pos + Vector2(8.0, -10.0), pos + Vector2(13.0, -15.0), Color("#b01c1c"), 4.5)


func _play_slot(slot: String, preferred_cat: String) -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("PlayNamedSFX"):
		audio.PlayNamedSFX(slot, preferred_cat)


func _get_game_state() -> Node:
	return get_node_or_null("/root/GameState")
