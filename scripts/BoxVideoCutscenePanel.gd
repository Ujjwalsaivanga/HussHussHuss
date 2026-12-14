class_name BoxVideoCutscenePanel
extends CanvasLayer

signal video_finished

const VIEWPORT_SIZE := Vector2(640.0, 360.0)
const FRAME_SIZE := Vector2(640.0, 360.0)
const SHEET_COLS := 4
const SHEET_ROWS := 6
const FRAMES_PER_SHEET := 24
const SHEET_COUNT := 4
const TOTAL_FRAMES := 96
const FPS := 24.0
const DURATION_SEC := 4.0

var _sheets: Array[Texture2D] = []
var _audio_stream: AudioStream
var _audio_player: AudioStreamPlayer
var _canvas: Control
var _skip_btn: Button
var _hint_lbl: Label
var _bg_rect: ColorRect

var _elapsed: float = 0.0
var _frame_idx: int = 0
var _paused_at_end: bool = false
var _done: bool = false
var _music_was_paused: bool = false


func _init() -> void:
	layer = 31
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	for i in range(SHEET_COUNT):
		var path := "res://assets/living/box_video_%d.jpg" % i
		if ResourceLoader.exists(path):
			var tex := ResourceLoader.load(path) as Texture2D
			_sheets.append(tex)
		else:
			_sheets.append(null)

	var audio_path := "res://assets/living/box_video_audio.wav"
	if ResourceLoader.exists(audio_path):
		_audio_stream = ResourceLoader.load(audio_path) as AudioStream

	_bg_rect = ColorRect.new()
	_bg_rect.position = Vector2.ZERO
	_bg_rect.size = VIEWPORT_SIZE
	_bg_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bg_rect)

	_canvas = Control.new()
	_canvas.position = Vector2.ZERO
	_canvas.size = VIEWPORT_SIZE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_frame)
	add_child(_canvas)

	_hint_lbl = Label.new()
	_hint_lbl.position = Vector2(14.0, 334.0)
	_hint_lbl.text = "Opening Mother's Box..."
	_hint_lbl.add_theme_font_size_override("font_size", 10)
	_hint_lbl.add_theme_constant_override("outline_size", 2)
	_hint_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.78, 0.86))
	_hint_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.06, 0.95))
	add_child(_hint_lbl)

	_skip_btn = Button.new()
	_skip_btn.text = "Skip to Note (Space)"
	_skip_btn.position = Vector2(506.0, 326.0)
	_skip_btn.size = Vector2(122.0, 24.0)
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.modulate.a = 0.85
	_skip_btn.pressed.connect(_on_action_btn_pressed)
	add_child(_skip_btn)

	_pause_room_music(true)
	if _audio_stream != null:
		_audio_player = AudioStreamPlayer.new()
		_audio_player.stream = _audio_stream
		_audio_player.volume_db = -2.0
		add_child(_audio_player)
		_audio_player.play()


func _pause_room_music(pause: bool) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am == null:
		return
	var mp := am.get("_music_player") as AudioStreamPlayer
	if mp != null:
		if pause:
			_music_was_paused = mp.stream_paused
			mp.stream_paused = true
		else:
			mp.stream_paused = _music_was_paused


func _process(delta: float) -> void:
	if _done:
		return
	var dt := minf(delta, 0.05)
	_elapsed += dt
	if _paused_at_end:
		if _hint_lbl != null:
			_hint_lbl.modulate.a = 0.78 + 0.22 * sin(_elapsed * 4.5)
		return
	var play_sec := _elapsed
	if _audio_player != null and _audio_player.playing:
		var audio_sec := _audio_player.get_playback_position()
		if audio_sec > 0.0:
			play_sec = audio_sec

	_frame_idx = clampi(int(floor(play_sec * FPS)), 0, TOTAL_FRAMES - 1)
	if _canvas != null:
		_canvas.queue_redraw()

	if _elapsed >= DURATION_SEC:
		_enter_end_pause()


func _enter_end_pause() -> void:
	if _paused_at_end or _done:
		return
	_paused_at_end = true
	_frame_idx = TOTAL_FRAMES - 1
	if _audio_player != null and is_instance_valid(_audio_player):
		_audio_player.stop()
	if _canvas != null:
		_canvas.queue_redraw()
	if _hint_lbl != null:
		_hint_lbl.text = "Read the note — Press ENTER to continue"
		_hint_lbl.add_theme_font_size_override("font_size", 12)
		_hint_lbl.add_theme_color_override("font_color", Color("#ffe49a"))
		_hint_lbl.position = Vector2(14.0, 330.0)
	if _skip_btn != null:
		_skip_btn.text = "Continue (Enter)"
		_skip_btn.position = Vector2(506.0, 326.0)
		_skip_btn.size = Vector2(122.0, 24.0)
		_skip_btn.modulate.a = 1.0


func _on_action_btn_pressed() -> void:
	if _paused_at_end:
		_finish_video()
	else:
		_enter_end_pause()


func _draw_frame() -> void:
	if _canvas == null or _sheets.is_empty():
		return
	var sheet_idx := _frame_idx / FRAMES_PER_SHEET
	var local_idx := _frame_idx % FRAMES_PER_SHEET
	if sheet_idx < 0 or sheet_idx >= _sheets.size():
		return
	var sheet: Texture2D = _sheets[sheet_idx]
	if sheet == null:
		return
	var row := local_idx / SHEET_COLS
	var col := local_idx % SHEET_COLS
	var src_rect := Rect2(Vector2(float(col) * FRAME_SIZE.x, float(row) * FRAME_SIZE.y), FRAME_SIZE)
	_canvas.draw_texture_rect_region(sheet, Rect2(Vector2.ZERO, VIEWPORT_SIZE), src_rect)


func _input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if _paused_at_end:
			if kc == KEY_ENTER or kc == KEY_KP_ENTER:
				_finish_video()
			get_viewport().set_input_as_handled()
		elif kc == KEY_SPACE or kc == KEY_ESCAPE or kc == KEY_ENTER or kc == KEY_KP_ENTER:
			_enter_end_pause()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if _paused_at_end:
			_finish_video()
		else:
			_enter_end_pause()
		get_viewport().set_input_as_handled()


func _finish_video() -> void:
	if _done:
		return
	_done = true
	if _audio_player != null and is_instance_valid(_audio_player):
		_audio_player.stop()
	_pause_room_music(false)
	video_finished.emit()
	queue_free()
