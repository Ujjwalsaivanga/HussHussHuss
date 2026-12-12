extends CanvasLayer
class_name WarningCutscene

const VIDEO_PATH := "res://assets/cutscenes/warning_animation.ogv"
const SCREEN_SIZE := Vector2(640.0, 360.0)
const FADE_TO_BLACK_SEC := 0.4
const VIDEO_FADE_IN_SEC := 0.3
const VIDEO_FADE_OUT_SEC := 0.5
const SKIP_HOLD_SEC := 1.0

signal finished


class SkipProgressRing extends Control:
	var progress: float = 0.0:
		set(value):
			progress = clampf(value, 0.0, 1.0)
			queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		draw_arc(center, 7.0, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.35), 1.0)
		if progress > 0.0:
			draw_arc(center, 7.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 32, Color("#ffe28a"), 1.5)


var _room: RoomBase
var _video: VideoStreamPlayer
var _fade_rect: ColorRect
var _skip_hint: Label
var _skip_ring: SkipProgressRing
var _audio_manager: Node
var _game_state: Node
var _hud_layer: CanvasLayer
var _hud_was_visible: bool = true
var _cat: Cat
var _cat_was_processing: bool = true
var _player_was_locked: bool = false
var _active: bool = false
var _finishing: bool = false
var _skip_held: bool = false
var _skip_time: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_build_overlay()


func _build_overlay() -> void:
	var black := ColorRect.new()
	black.name = "BlackBackground"
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(black)

	_video = VideoStreamPlayer.new()
	_video.name = "WarningVideo"
	_video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_video.expand = true
	_video.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_video.audio_track = -1
	_video.volume_db = -80.0
	_video.loop = false
	_video.finished.connect(_on_video_finished)
	add_child(_video)

	_skip_ring = SkipProgressRing.new()
	_skip_ring.name = "SkipProgressRing"
	_skip_ring.position = Vector2(492.0, 326.0)
	_skip_ring.size = Vector2(18.0, 18.0)
	_skip_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_skip_ring)

	_skip_hint = Label.new()
	_skip_hint.name = "SkipHint"
	_skip_hint.text = "Hold Space to skip"
	_skip_hint.position = Vector2(514.0, 326.0)
	_skip_hint.size = Vector2(118.0, 18.0)
	_skip_hint.add_theme_font_size_override("font_size", 9)
	_skip_hint.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.8))
	_skip_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_skip_hint)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeOverlay"
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_fade_rect)


func start(room: RoomBase) -> bool:
	if _active or room == null:
		return false
	if not FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_PATH)):
		push_warning("warning cutscene: missing video %s" % VIDEO_PATH)
		return false

	var stream := load(VIDEO_PATH) as VideoStream
	if stream == null:
		push_warning("warning cutscene: could not load video %s" % VIDEO_PATH)
		return false

	_room = room
	_game_state = room.get_node_or_null("/root/GameState")
	_audio_manager = room.get_node_or_null("/root/AudioManager")
	_hud_layer = room.get("_hud_layer") as CanvasLayer
	if _hud_layer != null:
		_hud_was_visible = _hud_layer.visible
		_hud_layer.visible = false

	_cat = room.get("cat") as Cat
	if _cat != null:
		_cat_was_processing = _cat.is_processing()
		_cat.set_process(false)

	var player := room.get("player") as Player
	if player != null:
		_player_was_locked = player.movement_locked
		player.velocity = Vector2.ZERO
		player.movement_locked = true
	room.set_modal_open(true)

	_video.stream = stream
	_active = true
	_fade_rect.color.a = 0.0
	if _audio_manager != null and _audio_manager.has_method("begin_warning_cutscene"):
		_audio_manager.call("begin_warning_cutscene")

	var fade := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(_fade_rect, "color:a", 1.0, FADE_TO_BLACK_SEC)
	fade.tween_callback(func() -> void:
		if not _active:
			return
		_video.play()
		var reveal := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		reveal.tween_property(_fade_rect, "color:a", 0.0, VIDEO_FADE_IN_SEC)
	)
	return true


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey and event.keycode == KEY_SPACE:
		var key_event := event as InputEventKey
		_skip_held = key_event.pressed
		if not _skip_held:
			_skip_time = 0.0
			_skip_ring.progress = 0.0
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _active or _finishing:
		return
	if _skip_held:
		_skip_time = minf(_skip_time + delta, SKIP_HOLD_SEC)
		_skip_ring.progress = _skip_time / SKIP_HOLD_SEC
		if _skip_time >= SKIP_HOLD_SEC:
			_finish_cutscene()


func _on_video_finished() -> void:
	_finish_cutscene()


func _finish_cutscene() -> void:
	if not _active or _finishing:
		return
	_finishing = true
	_skip_held = false
	_skip_ring.progress = 0.0
	_video.stop()
	var fade := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(_fade_rect, "color:a", 1.0, VIDEO_FADE_OUT_SEC)
	fade.tween_callback(_complete_cutscene)


func _complete_cutscene() -> void:
	if _audio_manager != null and _audio_manager.has_method("end_warning_cutscene"):
		_audio_manager.call("end_warning_cutscene")
	if _hud_layer != null and is_instance_valid(_hud_layer):
		_hud_layer.visible = _hud_was_visible
	if _cat != null and is_instance_valid(_cat):
		_cat.set_process(_cat_was_processing)
	if _room != null and is_instance_valid(_room):
		_room.set_modal_open(false)
		var player := _room.get("player") as Player
		if player != null:
			player.movement_locked = _player_was_locked
	if _game_state != null:
		_game_state.cutscene_warning_played = true
		_game_state.set_objective("Check the kitchen. Something is leaking.")
		_game_state.say("Girl", "I shouldn't be here... I need to keep moving.")
	finished.emit()
	queue_free()
