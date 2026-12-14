extends CanvasLayer
class_name KitchenTaskPanel

signal task_completed
signal panel_closed
signal note_read
signal cloth_pulled
signal code_paper_picked_up(screen_pos: Vector2)
signal leak_feedback_changed(correct_count: int)

const PANEL_SIZE := Vector2(526.0, 314.0)
const PANEL_POSITION := Vector2(57.0, 23.0)
const SINK_SOLUTION: Array[int] = [0, 2, 1]
const DIRECTIONS: Array[String] = ["UP", "RIGHT", "DOWN", "LEFT"]
const CLOTH_RECT_SIZE := Vector2(302.0, 164.0)
const CLOTH_START := Vector2(240.0, 100.0)
const PAPER_RECT := Rect2(276.0, 86.0, 96.0, 68.0)
const CLOTH_PULL_THRESHOLD := 64.0
const NOTE_TEXT := "Hot rises, so Red looks to the sky.\nCold sinks, so Blue looks to the ground.\nGreen goes with the flow,\nand the flow runs to the right."
const CODE_TEXT := "Seven, three, nine, two —\nfour inked digits hidden beneath the blue-checkered cloth.\nCarry me upstairs to the case that has travelled far.\n7392 opens the lock."

enum Mode { NONE, NOTE, SINK, CLOTH, CODE_PAPER }
enum Phase { CLOSED, OPENING, ACTIVE, COMPLETING, CLOSING }


class ValveWidget extends Control:
	signal turned(delta: int)

	var valve_color: Color = Color.WHITE


	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pivot_offset = Vector2(34.0, 34.0)


	func _draw() -> void:
		var center := size * 0.5
		draw_circle(center + Vector2(1.0, 2.0), 27.0, Color(0.0, 0.0, 0.0, 0.35))
		draw_circle(center, 26.0, Color("#363642"))
		draw_arc(center, 24.0, 0.0, TAU, 40, Color("#9b9ba8"), 3.0)
		draw_circle(center, 19.0, Color("#555563"))
		draw_arc(center, 17.0, 0.0, TAU, 32, valve_color, 2.0)
		draw_line(center, center + Vector2.UP * 21.0, valve_color.lightened(0.18), 5.0)
		var tip := center + Vector2.UP * 24.0
		draw_colored_polygon(PackedVector2Array([
			tip + Vector2(0.0, -4.0),
			tip + Vector2(-4.0, 4.0),
			tip + Vector2(4.0, 4.0),
		]), valve_color)
		draw_circle(center, 6.0, Color("#bfc0c8"))
		draw_circle(center, 2.5, Color("#363642"))


	func _gui_input(event: InputEvent) -> void:
		if not (event is InputEventMouseButton) or not (event as InputEventMouseButton).pressed:
			return
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			turned.emit(-1 if button.shift_pressed else 1)
			accept_event()
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			turned.emit(-1)
			accept_event()


var _mode: int = Mode.NONE
var _phase: int = Phase.CLOSED
var _dim_rect: ColorRect
var _panel: PanelContainer
var _title: Label
var _description: Label
var _body: Control
var _footer: Label
var _hint_button: Button
var _hint_text: Label
var _fridge_texture: Texture2D
var _cloth_texture: Texture2D
var _cloth_stages: Array[Texture2D] = []
var _cloth_stage_progress: float = 0.0
var _cloth_roll_sfx_cd: float = 0.0
var _paper_texture: Texture2D
var _valves: Array[ValveWidget] = []
var _direction_labels: Array[Label] = []
var _directions: Array[int] = []
var _rng := RandomNumberGenerator.new()
var _valves_seeded: bool = false
var _correct_count: int = 0
var _leak_time: float = 0.0
var _two_correct_time: float = 0.0
var _attempts_at_two_correct: int = 0
var _two_correct_attempt_recorded: bool = false
var _hint_shown: bool = false
var _cloth_center: Vector2 = CLOTH_START
var _cloth_rotation: float = 0.0
var _cloth_alpha: float = 1.0
var _cloth_dragging: bool = false
var _cloth_drag_offset: Vector2 = Vector2.ZERO
var _cloth_drag_start: Vector2 = CLOTH_START
var _cloth_last_pointer: Vector2 = CLOTH_START
var _cloth_pulled: bool = false
var _paper_revealed: bool = false
var _paper_picked_up: bool = false
var _paper_pulse_time: float = 0.0
var _open_tween: Tween
var _close_tween: Tween
var _body_draw: Control


func _ready() -> void:
	layer = 20
	visible = false
	_rng.randomize()
	_fridge_texture = Player._load_tex("res://assets/kitchen/fridge.png")
	if _fridge_texture == null:
		_fridge_texture = Player._create_placeholder_tex(68, 74, Color("#aebfc8"))
	_cloth_texture = Player._load_tex("res://assets/kitchen/cloth.png")
	if _cloth_texture == null:
		_cloth_texture = Player._create_placeholder_tex(60, 24, Color("#3a7bd5"))
	_cloth_stages.clear()
	for i in range(4):
		var st := Player._load_tex("res://assets/kitchen/cloth_%d.png" % i)
		_cloth_stages.append(st if st != null else _cloth_texture)
	_paper_texture = Player._load_tex("res://assets/kitchen/code_paper.png")
	if _paper_texture == null:
		_paper_texture = Player._load_tex("res://assets/attic/chit_glow.png")
	if _paper_texture == null:
		_paper_texture = Player._create_placeholder_tex(48, 44, Color("#dce4f4"))
	_build_shell()


func _build_shell() -> void:
	_dim_rect = ColorRect.new()
	_dim_rect.name = "DimRect"
	_dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim_rect.color = Color(0.02, 0.02, 0.04, 0.0)
	_dim_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim_rect)

	_panel = PanelContainer.new()
	_panel.name = "PanelBox"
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

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	_panel.add_child(stack)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	stack.add_child(header)
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 16)
	_title.add_theme_color_override("font_color", Color("#f0d7a2"))
	header.add_child(_title)

	var close_button := Button.new()
	close_button.text = "X"
	close_button.custom_minimum_size = Vector2(30.0, 26.0)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(close_panel)
	header.add_child(close_button)

	_description = Label.new()
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.custom_minimum_size.y = 25.0
	_description.add_theme_font_size_override("font_size", 11)
	_description.add_theme_color_override("font_color", Color("#c9c4cd"))
	stack.add_child(_description)

	_body = Control.new()
	_body.name = "Body"
	_body.custom_minimum_size = Vector2(480.0, 202.0)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_STOP
	stack.add_child(_body)

	_footer = Label.new()
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer.add_theme_font_size_override("font_size", 10)
	_footer.add_theme_color_override("font_color", Color("#c8c0b9"))
	stack.add_child(_footer)


func open_note() -> void:
	_open(Mode.NOTE, "Fridge note")
	_description.text = "The H2O note is covered in hurried handwriting."
	_footer.text = "Click the X or press Esc to close"
	_add_note_content()
	note_read.emit()


func open_sink() -> void:
	_seed_valves()
	_open(Mode.SINK, "Leaking sink")
	_description.text = "Turn each valve to match the fridge note. Click to turn clockwise; right-click or Shift-click to reverse."
	_footer.text = ""
	_add_sink_content()
	_update_valve_feedback()


func open_cloth() -> void:
	_cloth_center = CLOTH_START
	_cloth_rotation = 0.0
	_cloth_alpha = 1.0
	_cloth_stage_progress = 0.0
	_cloth_dragging = false
	_cloth_pulled = false
	_paper_revealed = false
	_paper_picked_up = false
	_paper_pulse_time = 0.0
	_open(Mode.CLOTH, "Something is under the cloth")
	_description.text = "Drag the cloth away from the table."
	_footer.text = "Hold and drag the cloth; touch works too"
	_body_draw = _make_body_draw()
	_body_draw.draw.connect(_draw_cloth_scene)
	_body_draw.gui_input.connect(_on_cloth_gui_input)
	_body.add_child(_body_draw)


func open_code_paper() -> void:
	if _phase == Phase.ACTIVE:
		_mode = Mode.CODE_PAPER
		_title.text = "Code paper"
		_description.text = "A riddle, and four empty spaces."
		_footer.text = "[ ] [ ] [ ] [ ]"
		_clear_body()
		_add_code_paper_content()
		return
	_open(Mode.CODE_PAPER, "Code paper")
	_description.text = "A riddle, and four empty spaces."
	_footer.text = "[ ] [ ] [ ] [ ]"
	_add_code_paper_content()


func close_panel() -> void:
	if _phase == Phase.CLOSED or _phase == Phase.CLOSING:
		return
	_phase = Phase.CLOSING
	_cloth_dragging = false
	if _mode == Mode.SINK:
		_two_correct_time = 0.0
		_two_correct_attempt_recorded = false
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	if _close_tween != null and _close_tween.is_valid():
		_close_tween.kill()
	_close_tween = create_tween().set_parallel(true)
	_close_tween.tween_property(_dim_rect, "color:a", 0.0, 0.24)
	_close_tween.tween_property(_panel, "scale", Vector2(0.78, 0.78), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_close_tween.tween_property(_panel, "modulate:a", 0.0, 0.24)
	_close_tween.finished.connect(func() -> void:
		visible = false
		_phase = Phase.CLOSED
		_mode = Mode.NONE
		panel_closed.emit()
	)


func _open(mode: int, title: String) -> void:
	if _phase != Phase.CLOSED:
		return
	_mode = mode
	_phase = Phase.OPENING
	visible = true
	_title.text = title
	_clear_body()
	_panel.position = PANEL_POSITION
	_dim_rect.color = Color(0.02, 0.02, 0.04, 0.0)
	_panel.scale = Vector2(0.78, 0.78)
	_panel.modulate.a = 0.0
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	_open_tween = create_tween().set_parallel(true)
	_open_tween.tween_property(_dim_rect, "color:a", 0.76, 0.25).set_trans(Tween.TRANS_SINE)
	_open_tween.tween_property(_panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_open_tween.tween_property(_panel, "modulate:a", 1.0, 0.25)
	_open_tween.finished.connect(func() -> void:
		if _phase == Phase.OPENING:
			_phase = Phase.ACTIVE
	)


func _clear_body() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_valves.clear()
	_direction_labels.clear()
	_body_draw = null
	_hint_button = null
	_hint_text = null


func _make_body_draw() -> Control:
	var draw_area := Control.new()
	draw_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	draw_area.mouse_filter = Control.MOUSE_FILTER_STOP
	return draw_area


func _add_note_content() -> void:
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)

	var fridge := TextureRect.new()
	fridge.texture = _fridge_texture
	fridge.custom_minimum_size = Vector2(88.0, 104.0)
	fridge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fridge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fridge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(fridge)

	var note := Label.new()
	note.text = NOTE_TEXT
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color("#eadbb6"))
	row.add_child(note)


func _add_sink_content() -> void:
	var stack := VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_theme_constant_override("separation", 2)
	_body.add_child(stack)

	var pipe_area := _make_body_draw()
	pipe_area.custom_minimum_size.y = 64.0
	pipe_area.draw.connect(_draw_pipe)
	stack.add_child(pipe_area)
	_body_draw = pipe_area

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(row)

	var labels := ["RED", "BLUE", "GREEN"]
	var colors := [Color("#e46b66"), Color("#70a6ed"), Color("#71c78b")]
	for i in range(3):
		var valve_column := VBoxContainer.new()
		valve_column.alignment = BoxContainer.ALIGNMENT_CENTER
		valve_column.add_theme_constant_override("separation", 0)
		row.add_child(valve_column)

		var color_label := Label.new()
		color_label.text = labels[i]
		color_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		color_label.add_theme_font_size_override("font_size", 10)
		color_label.add_theme_color_override("font_color", colors[i])
		valve_column.add_child(color_label)

		var widget := ValveWidget.new()
		widget.custom_minimum_size = Vector2(68.0, 68.0)
		widget.valve_color = colors[i]
		widget.turned.connect(_on_valve_turned.bind(i))
		valve_column.add_child(widget)
		_valves.append(widget)

		var direction_label := Label.new()
		direction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		direction_label.add_theme_font_size_override("font_size", 9)
		direction_label.add_theme_color_override("font_color", Color("#ded7ce"))
		direction_label.text = DIRECTIONS[_directions[i]]
		valve_column.add_child(direction_label)
		_direction_labels.append(direction_label)

		var target_rotation := float(_directions[i]) * PI * 0.5
		widget.rotation = target_rotation

		var gs_touch := get_node_or_null("/root/GameState")
		if gs_touch != null and gs_touch.has_method("is_touch_controls_visible") and bool(gs_touch.call("is_touch_controls_visible")):
			var turn_row := HBoxContainer.new()
			turn_row.alignment = BoxContainer.ALIGNMENT_CENTER
			turn_row.add_theme_constant_override("separation", 6)
			valve_column.add_child(turn_row)
			for dir_step in [-1, 1]:
				var tbtn := Button.new()
				tbtn.text = "<" if dir_step < 0 else ">"
				tbtn.custom_minimum_size = Vector2(26.0, 20.0)
				tbtn.focus_mode = Control.FOCUS_NONE
				tbtn.add_theme_font_size_override("font_size", 10)
				tbtn.pressed.connect(_on_valve_turned.bind(dir_step, i))
				turn_row.add_child(tbtn)

	var hint := Label.new()
	hint.name = "FridgeHint"
	hint.text = "Check the note on the fridge."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color("#f0cf82"))
	hint.visible = _hint_shown
	stack.add_child(hint)
	_hint_text = hint


func _add_code_paper_content() -> void:
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 4)
	_body.add_child(layout)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(row)

	var paper_art := TextureRect.new()
	paper_art.texture = _paper_texture
	paper_art.custom_minimum_size = Vector2(90.0, 92.0)
	paper_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	paper_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper_art.modulate = Color("#cbd5e8")
	row.add_child(paper_art)

	var riddle := Label.new()
	riddle.text = CODE_TEXT
	riddle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riddle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riddle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	riddle.add_theme_font_size_override("font_size", 11)
	riddle.add_theme_color_override("font_color", Color("#e8dfcb"))
	row.add_child(riddle)

	var hint_row := HBoxContainer.new()
	hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_row.add_theme_constant_override("separation", 10)
	layout.add_child(hint_row)
	_hint_button = Button.new()
	_hint_button.text = "Hint"
	_hint_button.custom_minimum_size = Vector2(62.0, 24.0)
	_hint_button.focus_mode = Control.FOCUS_NONE
	_hint_button.pressed.connect(_show_code_hint)
	hint_row.add_child(_hint_button)

	_hint_text = Label.new()
	_hint_text.text = "Code on the chit: 7392"
	_hint_text.add_theme_font_size_override("font_size", 10)
	_hint_text.add_theme_color_override("font_color", Color("#d6c9a7"))
	_hint_text.visible = false
	hint_row.add_child(_hint_text)


func _show_code_hint() -> void:
	if _hint_text != null:
		_hint_text.visible = true


func _seed_valves() -> void:
	if _valves_seeded:
		return
	_directions = [_rng.randi_range(0, 3), _rng.randi_range(0, 3), _rng.randi_range(0, 3)]
	while _directions == SINK_SOLUTION:
		_directions = [_rng.randi_range(0, 3), _rng.randi_range(0, 3), _rng.randi_range(0, 3)]
	_valves_seeded = true


func _get_correct_count() -> int:
	var count := 0
	for i in range(SINK_SOLUTION.size()):
		if _directions[i] == SINK_SOLUTION[i]:
			count += 1
	return count


func _on_valve_turned(delta: int, index: int) -> void:
	if _phase != Phase.ACTIVE or _mode != Mode.SINK or _directions.size() != 3:
		return
	_directions[index] = posmod(_directions[index] + delta, 4)
	_direction_labels[index].text = DIRECTIONS[_directions[index]]
	var target_rotation := _valves[index].rotation + float(delta) * PI * 0.5
	var turn := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	turn.tween_property(_valves[index], "rotation", target_rotation, 0.15)
	_play_sfx("world", "valve_turn")
	_update_valve_feedback()
	if _correct_count == SINK_SOLUTION.size():
		_complete_sink()


func _update_valve_feedback() -> void:
	_correct_count = _get_correct_count() if _directions.size() == 3 else 0
	if _body_draw != null:
		_body_draw.queue_redraw()
	leak_feedback_changed.emit(_correct_count)


func _complete_sink() -> void:
	if _phase != Phase.ACTIVE:
		return
	_phase = Phase.COMPLETING
	_footer.text = "Valve locked. The leak has stopped."
	_play_sfx("world", "sink_drip")
	_play_sfx("world", "valve_lock")
	_update_valve_feedback()
	task_completed.emit()

	var shake := create_tween()
	shake.tween_property(_panel, "position:x", PANEL_POSITION.x + 4.0, 0.045)
	shake.tween_property(_panel, "position:x", PANEL_POSITION.x - 4.0, 0.045)
	shake.tween_property(_panel, "position:x", PANEL_POSITION.x + 2.0, 0.045)
	shake.tween_property(_panel, "position:x", PANEL_POSITION.x, 0.045)
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		if is_instance_valid(self) and _phase == Phase.COMPLETING:
			close_panel()
	)


func _draw_pipe() -> void:
	if _body_draw == null:
		return
	var area := _body_draw
	var width := area.size.x
	var center_y := 28.0 + (sin(_leak_time * 52.0) * 2.0 if _correct_count == 2 else 0.0)
	area.draw_rect(Rect2(18.0, center_y - 6.0, width - 36.0, 12.0), Color("#4c5965"))
	area.draw_rect(Rect2(18.0, center_y - 2.0, width - 36.0, 4.0), Color("#a5bdc9"))
	area.draw_circle(Vector2(width - 22.0, center_y), 8.0, Color("#b5c7d0"))
	area.draw_circle(Vector2(width - 22.0, center_y), 4.0, Color("#53606c"))

	var jet_count := 0 if _correct_count >= 3 else (1 if _correct_count == 2 else (3 if _correct_count == 1 else 5))
	for i in range(jet_count):
		var x := 58.0 + float(i) * ((width - 116.0) / maxf(1.0, float(jet_count - 1)))
		var length := 9.0 + 5.0 * sin(_leak_time * 7.0 + float(i))
		var alpha := 0.48 if _correct_count == 0 else (0.32 if _correct_count == 1 else 0.22)
		var water := Color(0.35, 0.75, 0.98, alpha)
		area.draw_line(Vector2(x, center_y + 7.0), Vector2(x, center_y + 15.0 + length), water, 3.0)
		var drop_t := fposmod(_leak_time * (2.1 + float(i) * 0.13) + float(i) * 0.23, 1.0)
		area.draw_circle(Vector2(x, center_y + 18.0 + drop_t * 24.0), 2.0, water)

	if _correct_count == 3:
		area.draw_circle(Vector2(width - 42.0, center_y), 6.0, Color("#75dd82"))


func _draw_cloth_scene() -> void:
	if _body_draw == null:
		return
	var area := _body_draw
	area.draw_rect(Rect2(Vector2(4.0, 4.0), area.size - Vector2(8.0, 8.0)), Color("#684a35"))
	area.draw_rect(Rect2(Vector2(4.0, 4.0), area.size - Vector2(8.0, 8.0)), Color("#a07a53"), false, 2.0)

	var stage_idx := clampi(int(round(_cloth_stage_progress * 3.0)), 0, 3)
	if _paper_revealed:
		stage_idx = 3

	var stage_tex: Texture2D = _cloth_stages[stage_idx] if stage_idx < _cloth_stages.size() else _cloth_texture
	if stage_tex != null:
		var sway := sin(_paper_pulse_time * 2.4) * (0.015 if not _cloth_pulled else 0.0)
		area.draw_set_transform(CLOTH_START, sway, Vector2.ONE)
		var board_rect := Rect2(-CLOTH_RECT_SIZE * 0.5, CLOTH_RECT_SIZE)
		area.draw_texture_rect(stage_tex, board_rect, false)
		area.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Dynamic glowing aura & rising motes over the hidden/revealed chit
	var glow_pulse := 0.55 + 0.45 * sin(_paper_pulse_time * 5.2)
	var paper_center := PAPER_RECT.get_center()
	area.draw_circle(paper_center, 44.0 + 7.0 * glow_pulse, Color(0.55, 0.88, 1.0, 0.16 * glow_pulse))
	area.draw_circle(paper_center, 26.0 + 4.0 * glow_pulse, Color(1.0, 0.90, 0.55, 0.22 * glow_pulse))
	for i in range(6):
		var ph := fposmod(_paper_pulse_time * 0.75 + float(i) * 0.166, 1.0)
		var sx := paper_center.x + sin(_paper_pulse_time * 2.2 + float(i) * 1.4) * 28.0
		var sy := paper_center.y + 18.0 - ph * 46.0
		area.draw_circle(Vector2(sx, sy), 1.8, Color(0.88, 0.97, 1.0, (1.0 - ph) * 0.8))


func _on_cloth_gui_input(event: InputEvent) -> void:
	if _phase != Phase.ACTIVE or _mode != Mode.CLOTH:
		return
	var pointer := Vector2.ZERO
	var pressed := false
	var released := false
	var moved := false
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pointer = (event as InputEventMouseButton).position
		pressed = (event as InputEventMouseButton).pressed
		released = not pressed
	elif event is InputEventMouseMotion:
		pointer = (event as InputEventMouseMotion).position
		moved = true
	elif event is InputEventScreenTouch:
		pointer = (event as InputEventScreenTouch).position
		pressed = (event as InputEventScreenTouch).pressed
		released = not pressed
	elif event is InputEventScreenDrag:
		pointer = (event as InputEventScreenDrag).position
		moved = true
	else:
		return

	if pressed:
		if _paper_revealed and PAPER_RECT.has_point(pointer):
			_body_draw.accept_event()
			_pick_up_code_paper()
			return
		if _cloth_pulled or _paper_revealed:
			return
		var local_pointer := (pointer - _cloth_center).rotated(-_cloth_rotation)
		if absf(local_pointer.x) <= CLOTH_RECT_SIZE.x * 0.5 and absf(local_pointer.y) <= CLOTH_RECT_SIZE.y * 0.5:
			_cloth_dragging = true
			_cloth_drag_start = _cloth_center
			_cloth_last_pointer = pointer
			_cloth_drag_offset = _cloth_center - pointer
			_play_sfx("world", "cloth_rustle")
			_body_draw.accept_event()
	elif moved and _cloth_dragging:
		var delta := pointer - _cloth_last_pointer
		_cloth_center = (pointer + _cloth_drag_offset).clamp(Vector2(0.0, 0.0), _body_draw.size)
		_cloth_stage_progress = clampf(_cloth_center.distance_to(_cloth_drag_start) / CLOTH_PULL_THRESHOLD, 0.0, 1.0)
		_cloth_rotation = clampf(_cloth_rotation + delta.x * 0.002, -0.5, 0.5)
		if delta.length() >= 2.5 and _cloth_roll_sfx_cd <= 0.0:
			_play_sfx("world", "cloth_rustle")
			_cloth_roll_sfx_cd = 0.24
		_cloth_last_pointer = pointer
		_body_draw.queue_redraw()
		_body_draw.accept_event()
	elif released and _cloth_dragging:
		_cloth_dragging = false
		if _cloth_center.distance_to(_cloth_drag_start) >= CLOTH_PULL_THRESHOLD or _cloth_center.x > CLOTH_START.x + CLOTH_PULL_THRESHOLD:
			_pull_cloth_off()
		else:
			var return_tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			return_tween.tween_property(self, "_cloth_center", CLOTH_START, 0.2)
			return_tween.tween_property(self, "_cloth_stage_progress", 0.0, 0.2)
			return_tween.tween_property(self, "_cloth_rotation", 0.0, 0.2)
		_body_draw.accept_event()


func _pull_cloth_off() -> void:
	if _cloth_pulled:
		return
	_cloth_dragging = false
	_play_sfx("world", "cloth_rustle")
	var slide := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	slide.tween_property(self, "_cloth_stage_progress", 1.0, 0.34)
	slide.finished.connect(func() -> void:
		_cloth_pulled = true
		_paper_revealed = true
		_paper_pulse_time = 0.0
		_footer.text = "Code 7392 is revealed! Click the chit to inspect it."
		_play_sfx("world", "paper_rustle")
		cloth_pulled.emit()
		_body_draw.queue_redraw()
	)


func _pick_up_code_paper() -> void:
	if _paper_picked_up:
		return
	_paper_picked_up = true
	var screen_pos := _body_draw.get_global_transform_with_canvas() * PAPER_RECT.get_center()
	code_paper_picked_up.emit(screen_pos)
	open_code_paper()


func _play_sfx(category: String, clip: String) -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("PlaySFX"):
		audio.PlaySFX(category, clip)


func _unhandled_input(event: InputEvent) -> void:
	if _phase != Phase.CLOSED and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_panel()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	var dt := minf(delta, 0.05)
	_leak_time += dt
	_cloth_roll_sfx_cd = maxf(0.0, _cloth_roll_sfx_cd - dt)
	if _mode == Mode.SINK and _phase == Phase.ACTIVE and _correct_count == 2 and not _two_correct_attempt_recorded:
		_two_correct_time += dt
		if _two_correct_time >= 20.0:
			_two_correct_attempt_recorded = true
			_attempts_at_two_correct += 1
			if _attempts_at_two_correct >= 3:
				_hint_shown = true
				if _hint_text != null:
					_hint_text.visible = true
	else:
		_two_correct_time = 0.0
		_two_correct_attempt_recorded = false
	if _mode == Mode.CLOTH and _paper_revealed:
		_paper_pulse_time += dt
	if _body_draw != null:
		_body_draw.queue_redraw()

