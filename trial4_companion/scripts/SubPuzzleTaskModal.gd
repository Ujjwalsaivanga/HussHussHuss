class_name SubPuzzleTaskModal
extends CanvasLayer

signal task_completed(consequences_count: int)
signal task_closed
signal consequence_triggered(step_name: String)
signal caption_emitted(text: String)

@export var open_on_ready := false
@export var girl_mirrored := true
@export var auto_close_on_win_sec := 0.0

@onready var root_control: Control = $Root
@onready var viewport_container: SubViewportContainer = $Root/Panel/Margin/VBox/ViewportContainer
@onready var sub_viewport: SubViewport = $Root/Panel/Margin/VBox/ViewportContainer/SubViewport
@onready var puzzle: SubPuzzleSmallBeginnings = $Root/Panel/Margin/VBox/ViewportContainer/SubViewport/SubPuzzle_SmallBeginnings
@onready var lbl_caption: Label = $Root/Panel/Margin/VBox/Footer/CaptionLabel
@onready var btn_reset: Button = $Root/Panel/Margin/VBox/Header/ResetButton
@onready var btn_close: Button = $Root/Panel/Margin/VBox/Header/CloseButton

var _is_open := false
var _win_timer := -1.0


func _ready() -> void:
	puzzle.standalone_hud = false
	puzzle.manage_camera = true
	puzzle.show_close_button = false
	puzzle.set_mirrored(girl_mirrored)
	puzzle.set_puzzle_active(false)

	if puzzle.hud_canvas != null:
		puzzle.hud_canvas.visible = false

	puzzle.puzzle_completed.connect(_on_puzzle_completed)
	puzzle.consequence_triggered.connect(func(step_name: String) -> void: consequence_triggered.emit(step_name))
	puzzle.caption_emitted.connect(_on_caption_emitted)
	btn_reset.pressed.connect(reset_task)
	btn_close.pressed.connect(close_task)

	if "--test-modal" in OS.get_cmdline_user_args():
		open_task(true)
		for i in range(10):
			_process(0.016)
		var st := get_state()
		assert(st.has("pebble_nudged"))
		close_task()
		print("TRIAL4_MODAL_OK")
		get_tree().quit()
		return

	if open_on_ready:
		open_task(girl_mirrored)
	else:
		visible = false
		root_control.visible = false


func _input(event: InputEvent) -> void:
	if not _is_open:
		return

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_task()
		return

	if event is InputEventKey:
		sub_viewport.push_input(event)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _is_open:
		return
	if _win_timer > 0.0:
		_win_timer -= delta
		if _win_timer <= 0.0:
			close_task()


func open_task(mirrored: bool = girl_mirrored) -> void:
	_is_open = true
	_win_timer = -1.0
	girl_mirrored = mirrored
	visible = true
	root_control.visible = true
	puzzle.open_puzzle(mirrored)
	if puzzle.hud_canvas != null:
		puzzle.hud_canvas.visible = false


func close_task() -> void:
	if not _is_open:
		return
	_is_open = false
	_win_timer = -1.0
	puzzle.close_puzzle()
	visible = false
	root_control.visible = false
	task_closed.emit()


func reset_task() -> void:
	_win_timer = -1.0
	puzzle.reset_puzzle()


func is_solved() -> bool:
	return puzzle.is_solved()


func get_state() -> Dictionary:
	return puzzle.get_state()


func apply_state(data: Dictionary) -> void:
	puzzle.apply_state(data)


func _on_caption_emitted(text: String) -> void:
	lbl_caption.text = text
	caption_emitted.emit(text)


func _on_puzzle_completed(consequences_count: int) -> void:
	lbl_caption.text = "STABILIZED! %d Flat-Earth consequences triggered. Press [Esc] to return." % consequences_count
	task_completed.emit(consequences_count)
	if auto_close_on_win_sec > 0.0:
		_win_timer = auto_close_on_win_sec
