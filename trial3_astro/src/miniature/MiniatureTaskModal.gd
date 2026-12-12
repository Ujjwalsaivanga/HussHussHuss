class_name MiniatureTaskModal
extends CanvasLayer

signal task_completed
signal task_closed
signal stage_completed(stage_idx: int)
signal caption_emitted(text: String)

@export var open_on_ready := false
@export var mirrored_controls := true
@export var auto_close_on_win_sec := 0.0
@export var level_stage: MiniaturePuzzle.Stage = MiniaturePuzzle.Stage.INTRO
@export var single_level_mode := false

@onready var root_control: Control = $Root
@onready var sub_viewport: SubViewport = $Root/Panel/Margin/VBox/ViewportContainer/SubViewport
@onready var puzzle: MiniaturePuzzle = $Root/Panel/Margin/VBox/ViewportContainer/SubViewport/MiniaturePuzzle
@onready var lbl_title: Label = $Root/Panel/Margin/VBox/Header/TitleLabel
@onready var lbl_caption: Label = $Root/Panel/Margin/VBox/Footer/CaptionLabel
@onready var btn_reset: Button = $Root/Panel/Margin/VBox/Header/ResetButton
@onready var btn_close: Button = $Root/Panel/Margin/VBox/Header/CloseButton

var _is_open := false
var _win_timer := -1.0


func _ready() -> void:
	puzzle.standalone_hud = false
	puzzle.manage_camera = true
	puzzle.single_level_mode = single_level_mode
	puzzle.initial_stage = level_stage
	if single_level_mode or level_stage != MiniaturePuzzle.Stage.INTRO:
		puzzle._enter_stage(level_stage)
	puzzle.set_mirrored(mirrored_controls)
	puzzle.set_puzzle_active(false)
	if single_level_mode:
		lbl_title.text = puzzle.get_stage_title(level_stage) + " — THE BUTTERFLY EFFECT"

	if puzzle.hud_canvas != null:
		puzzle.hud_canvas.visible = false

	puzzle.puzzle_completed.connect(_on_puzzle_completed)
	puzzle.stage_completed.connect(func(stage_idx: int) -> void: stage_completed.emit(stage_idx))
	puzzle.caption_emitted.connect(_on_caption_emitted)
	btn_reset.pressed.connect(reset_task)
	btn_close.pressed.connect(close_task)

	if "--test-modal" in OS.get_cmdline_user_args():
		open_task(true)
		for i in range(10):
			_process(0.016)
		var st := get_state()
		assert(st.has("stage"))
		close_task()
		print("TRIAL3_MODAL_OK stage=%d single=%s" % [int(st["stage"]), str(single_level_mode)])
		get_tree().quit()
		return

	var is_root_scene := get_parent() == get_tree().root
	if open_on_ready or is_root_scene:
		open_task(mirrored_controls)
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


func open_task(mirrored: bool = mirrored_controls) -> void:
	_is_open = true
	_win_timer = -1.0
	mirrored_controls = mirrored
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
	if puzzle.single_level_mode:
		puzzle._enter_stage(puzzle.initial_stage)
	elif puzzle.stage != MiniaturePuzzle.Stage.VICTORY:
		puzzle._enter_stage(puzzle.stage)
	else:
		puzzle._enter_stage(MiniaturePuzzle.Stage.INTRO)


func is_solved() -> bool:
	return puzzle.is_solved()


func get_state() -> Dictionary:
	return puzzle.get_state()


func apply_state(data: Dictionary) -> void:
	puzzle.apply_state(data)


func _on_caption_emitted(text: String) -> void:
	lbl_caption.text = text
	caption_emitted.emit(text)


func _on_puzzle_completed() -> void:
	lbl_caption.text = "MINIATURE BALANCED! Press [Esc] to return."
	task_completed.emit()
	if auto_close_on_win_sec > 0.0:
		_win_timer = auto_close_on_win_sec
