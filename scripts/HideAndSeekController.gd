class_name HideAndSeekController
extends Node

const VIEWPORT_SIZE := Vector2(640.0, 360.0)
const COUNTDOWN_DURATION := 3.0
const NUDGE_INTERVAL_SEC := 40.0
const SKIP_HOLD_DURATION := 1.0

const VIDEO_OGV_PATH := "res://assets/cutscenes/kitchen_door_animation.ogv"
const VIDEO_SHEET_PREFIX := "res://assets/cutscenes/kitchen_door_%d.jpg"
const VIDEO_AUDIO_PATH := "res://assets/cutscenes/kitchen_door_audio.wav"
const VIDEO_FRAME_SIZE := Vector2(640.0, 360.0)
const VIDEO_SHEET_COLS := 4
const VIDEO_FRAMES_PER_SHEET := 24
const VIDEO_SHEET_COUNT := 5
const VIDEO_TOTAL_FRAMES := 120
const VIDEO_FPS := 24.0
const VIDEO_DURATION := 5.0

const WEIRD_EVENT_IDS: Array[String] = [
	"frames_fall",
	"cupboard_creak",
	"chair_slide",
	"clock_reverse",
	"shadow_slide",
	"cat_hiss",
	"blackout_shelf_knock",
	"distant_footsteps",
	"distant_slam",
	"distant_whisper",
]

enum Phase {
	IDLE = 0,
	WARNING_HOLD = 1,
	HOUSE_CHAOS = 2,
	KITCHEN_WAIT = 3,
	CUTSCENE_FADE_OUT = 4,
	CUTSCENE_PLAYING = 5,
	CUTSCENE_FADE_IN = 6,
	DONE = 7,
}

var missing_assets: Array[String] = []

var _phase: int = Phase.IDLE
var _phase_time: float = 0.0
var _chase_time: float = 0.0
var _warning_stage: int = 0
var _rng := RandomNumberGenerator.new()

# Flicker & Shake timers
var _flicker_timer: float = 0.08
var _flicker_on: bool = true
var _blackout_interval: float = 4.6
var _blackout_cooldown: float = 4.6
var _blackout_active: float = 0.0
var _shake_cooldown: float = 3.2
var _weird_event_cooldown: float = 2.6
var _buzz_cooldown: float = 0.0

# Countdown state (Kitchen)
var _countdown_timer: float = 0.0
var _countdown_running: bool = false
var _last_countdown_num: int = -1
var _footsteps_close_played: bool = false

# Cutscene playback state
var _video_sheets: Array[Texture2D] = []
var _video_audio_stream: AudioStream
var _video_audio_player: AudioStreamPlayer
var _video_stream_player: VideoStreamPlayer
var _use_ogv: bool = false
var _use_sheets: bool = false
var _video_elapsed: float = 0.0
var _video_frame: int = 0
var _skip_hold_time: float = 0.0
var _fallback_knock_stage: int = 0
var _crash_played: bool = false

# CanvasLayer visuals (NEVER inside RoomWorld, NEVER flipped/shaken)
var _fx_layer: CanvasLayer
var _fx_control: Control
var _ui_layer: CanvasLayer
var _caption_panel: PanelContainer
var _caption_lbl: Label
var _countdown_ctrl: Control
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _cutscene_layer: CanvasLayer
var _cutscene_canvas: Control
var _skip_bar: Control
var _skip_lbl: Label
var _knock_caption_lbl: Label

var _dust_motes: Array[Dictionary] = []
var _shadow_active: bool = false
var _shadow_t: float = 0.0
var _shadow_dir: float = 1.0
var _shadow_y: float = 178.0
var _caption_timer: float = 0.0
var _caption_pulse: bool = false


static func get_or_create(tree: SceneTree) -> HideAndSeekController:
	if tree == null or tree.root == null:
		return null
	var existing := tree.root.get_node_or_null("HideAndSeekController") as HideAndSeekController
	if existing != null:
		return existing
	var ctrl := HideAndSeekController.new()
	ctrl.name = "HideAndSeekController"
	tree.root.add_child.call_deferred(ctrl)
	return ctrl


func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_layers()


func _build_layers() -> void:
	# Layer 7: Ambient dust particles, shadow slide mask (below HUD layer 10, unshaken)
	_fx_layer = CanvasLayer.new()
	_fx_layer.name = "HideSeekFXLayer"
	_fx_layer.layer = 7
	add_child(_fx_layer)

	_fx_control = Control.new()
	_fx_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_control.draw.connect(_draw_fx_layer)
	_fx_layer.add_child(_fx_control)

	# Layer 18: Caption banner & 3-2-1 countdown widget
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "HideSeekUILayer"
	_ui_layer.layer = 18
	add_child(_ui_layer)

	_caption_panel = PanelContainer.new()
	_caption_panel.name = "HideSeekCaptionBar"
	_caption_panel.position = Vector2(180.0, 46.0)
	_caption_panel.size = Vector2(280.0, 26.0)
	_caption_panel.pivot_offset = _caption_panel.size * 0.5
	_caption_panel.visible = false
	_caption_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap_style := StyleBoxFlat.new()
	cap_style.bg_color = Color(0.11, 0.03, 0.05, 0.90)
	cap_style.border_color = Color(0.76, 0.20, 0.24, 0.95)
	cap_style.set_border_width_all(2)
	cap_style.set_corner_radius_all(6)
	cap_style.set_content_margin_all(4)
	_caption_panel.add_theme_stylebox_override("panel", cap_style)
	_ui_layer.add_child(_caption_panel)

	_caption_lbl = Label.new()
	_caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption_lbl.add_theme_font_size_override("font_size", 10)
	_caption_lbl.add_theme_color_override("font_color", Color("#ffccd2"))
	_caption_panel.add_child(_caption_lbl)

	_countdown_ctrl = Control.new()
	_countdown_ctrl.name = "HideCountdownOverlay"
	_countdown_ctrl.position = Vector2(288.0, 12.0)
	_countdown_ctrl.size = Vector2(64.0, 64.0)
	_countdown_ctrl.visible = false
	_countdown_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_countdown_ctrl.draw.connect(_draw_countdown)
	_ui_layer.add_child(_countdown_ctrl)

	# Layer 39: Screen fade black rect
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "HideSeekFadeLayer"
	_fade_layer.layer = 39
	add_child(_fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade_rect)

	# Layer 40: Top video cutscene canvas (640x360)
	_cutscene_layer = CanvasLayer.new()
	_cutscene_layer.name = "HideSeekVideoLayer"
	_cutscene_layer.layer = 40
	_cutscene_layer.visible = false
	add_child(_cutscene_layer)

	var v_bg := ColorRect.new()
	v_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v_bg.color = Color.BLACK
	v_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_cutscene_layer.add_child(v_bg)

	_video_stream_player = VideoStreamPlayer.new()
	_video_stream_player.position = Vector2.ZERO
	_video_stream_player.size = VIEWPORT_SIZE
	_video_stream_player.expand = true
	_video_stream_player.visible = false
	_cutscene_layer.add_child(_video_stream_player)

	_cutscene_canvas = Control.new()
	_cutscene_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cutscene_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutscene_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_cutscene_canvas.draw.connect(_draw_cutscene_canvas)
	_cutscene_layer.add_child(_cutscene_canvas)

	_knock_caption_lbl = Label.new()
	_knock_caption_lbl.position = Vector2(120.0, 158.0)
	_knock_caption_lbl.size = Vector2(400.0, 36.0)
	_knock_caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_knock_caption_lbl.add_theme_font_size_override("font_size", 18)
	_knock_caption_lbl.add_theme_color_override("font_color", Color("#f2e6d8"))
	_knock_caption_lbl.text = "[KNOCK. KNOCK. KNOCK.]"
	_knock_caption_lbl.visible = false
	_cutscene_layer.add_child(_knock_caption_lbl)

	_skip_lbl = Label.new()
	_skip_lbl.position = Vector2(476.0, 326.0)
	_skip_lbl.size = Vector2(148.0, 16.0)
	_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_lbl.add_theme_font_size_override("font_size", 9)
	_skip_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.86, 0.78))
	_skip_lbl.text = "Hold Space to skip"
	_cutscene_layer.add_child(_skip_lbl)

	_skip_bar = Control.new()
	_skip_bar.position = Vector2(524.0, 344.0)
	_skip_bar.size = Vector2(100.0, 5.0)
	_skip_bar.draw.connect(_draw_skip_bar)
	_cutscene_layer.add_child(_skip_bar)


func force_done_for_debug() -> void:
	force_reset_for_stage_skip(true)


func force_reset_for_stage_skip(mark_done: bool = false) -> void:
	_phase = Phase.DONE if mark_done else Phase.IDLE
	_phase_time = 0.0
	_chase_time = 0.0
	_warning_stage = 0
	_countdown_timer = 0.0
	_countdown_running = false
	_shadow_active = false
	_blackout_active = 0.0
	_caption_timer = 0.0
	_caption_pulse = false
	_dust_motes.clear()
	if _caption_panel != null:
		_caption_panel.visible = false
	if _countdown_ctrl != null:
		_countdown_ctrl.visible = false
	if _fade_rect != null:
		_fade_rect.color.a = 0.0
	if _cutscene_layer != null:
		_cutscene_layer.visible = false
	if _video_stream_player != null and _video_stream_player.is_playing():
		_video_stream_player.stop()
	var ml := Engine.get_main_loop() as SceneTree
	var am: Node = get_node_or_null("/root/AudioManager") if is_inside_tree() else (ml.root.get_node_or_null("AudioManager") if ml != null and ml.root != null else null)
	if am != null and am.has_method("SetMusicLinearDuck"):
		am.SetMusicLinearDuck(1.0, 0.05)


func start_sequence(_from_debug_key: bool = false) -> bool:
	var gs := _get_game_state()
	if gs == null:
		return false
	if bool(gs.hide_seek_started) or bool(gs.hide_seek_done) or _phase != Phase.IDLE:
		return false

	gs.hide_seek_started = true
	gs.hide_seek_active = true
	gs.hide_seek_phase = 1
	gs.hide_seek_elapsed = 0.0
	gs.hide_seek_nudged = false
	gs.hide_seek_triggered_events.clear()

	# Pause room's 3-min ambient flicker & cut all ambient SFX except tension music
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		if am.has_method("StopAllSFX"):
			am.StopAllSFX()
		am.set("_tension_mode", true)

	_phase = Phase.WARNING_HOLD
	_phase_time = 0.0
	_chase_time = 0.0
	_warning_stage = 0
	_countdown_timer = 0.0
	_countdown_running = false
	_blackout_cooldown = _rng.randf_range(4.0, 6.0)
	_shake_cooldown = _rng.randf_range(3.0, 5.0)
	_weird_event_cooldown = 2.5

	gs.set_objective("Hide in the kitchen!")
	_show_caption("Hide in the kitchen!", 1.0, true)

	var room := _get_active_room()
	if room != null and room.room_id == "kitchen":
		# If debug key K pressed directly inside Kitchen, emit brief warning then transition into Kitchen hold cleanly
		_warning_stage = 0
	return true


func on_room_entered(room: Node) -> void:
	var gs := _get_game_state()
	if gs == null or room == null:
		return
	if not bool(gs.hide_seek_active) or bool(gs.hide_seek_done):
		if room.has_method("set_hide_seek_room_light"):
			room.call("set_hide_seek_room_light", 1.0, false)
		return

	if room.room_id == "kitchen" and _phase < Phase.KITCHEN_WAIT:
		_enter_kitchen_stage(room)


func _enter_kitchen_stage(room: Node) -> void:
	var gs := _get_game_state()
	if gs != null:
		gs.hide_seek_phase = 2
	_phase = Phase.KITCHEN_WAIT
	_phase_time = 0.0
	_countdown_timer = 0.0
	_countdown_running = false
	_last_countdown_num = -1
	_footsteps_close_played = false
	_shadow_active = false
	_blackout_active = 0.0
	_caption_timer = 0.0
	_caption_pulse = false
	if _caption_panel != null:
		_caption_panel.visible = false

	_play_slot("door_close", "world")
	get_tree().create_timer(0.24).timeout.connect(func() -> void:
		_play_slot("door_lock", "world")
	)
	if room != null and room.has_method("on_hide_seek_door_shut"):
		room.call("on_hide_seek_door_shut")


func update_kitchen_hide_state(in_hide_spot: bool, is_moving: bool, room: Node, dt: float) -> void:
	var gs := _get_game_state()
	if gs == null or not bool(gs.hide_seek_active) or _phase != Phase.KITCHEN_WAIT:
		_countdown_ctrl.visible = false
		return

	var cat := room.get("cat") as Node2D if room != null else null
	if in_hide_spot:
		if is_moving:
			if _countdown_running:
				_reset_kitchen_countdown(room, cat)
			_show_kitchen_prompt(room, "Stay still.")
		else:
			if not _countdown_running:
				_countdown_running = true
				_countdown_timer = 0.0
				_last_countdown_num = -1
				_footsteps_close_played = false
				var am := get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("SetMusicLinearDuck"):
					am.SetMusicLinearDuck(0.30, 0.4)
			_countdown_timer += dt
			_countdown_ctrl.visible = true
			_countdown_ctrl.queue_redraw()
			_show_kitchen_prompt(room, "Stay still.")

			# Creeping tension: Cat sits watching the door, lights drop 40%
			if cat != null and cat.has_method("set_hide_still"):
				var door_pos: Vector2 = room.room_world.to_global(Vector2(68.0, 156.0)) if room.get("room_world") != null else Vector2(68.0, 156.0)
				cat.call("set_hide_still", true, door_pos)

			var sec_left := clampi(int(ceilf(COUNTDOWN_DURATION - _countdown_timer)), 1, 3)
			if sec_left != _last_countdown_num:
				_last_countdown_num = sec_left
				_play_slot("heartbeat", "story")
			if not _footsteps_close_played and _countdown_timer >= 1.1:
				_footsteps_close_played = true
				_play_slot("footsteps_close", "footsteps")

			if _countdown_timer >= COUNTDOWN_DURATION:
				_begin_cutscene_fade_out(room)
	else:
		if _countdown_running:
			_reset_kitchen_countdown(room, cat)
		_countdown_ctrl.visible = false


func _reset_kitchen_countdown(room: Node, cat: Node2D) -> void:
	_countdown_running = false
	_countdown_timer = 0.0
	_last_countdown_num = -1
	_footsteps_close_played = false
	_countdown_ctrl.visible = false
	if cat != null and cat.has_method("set_hide_still"):
		cat.call("set_hide_still", false, Vector2.ZERO)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("SetMusicLinearDuck"):
		am.SetMusicLinearDuck(1.0, 0.35)
	if room != null and room.has_method("set_hide_seek_room_light"):
		room.call("set_hide_seek_room_light", 0.72, true)


func _show_kitchen_prompt(room: Node, txt: String) -> void:
	if room == null:
		return
	var plbl := room.get("_prompt_label") as Label
	if plbl != null and not bool(room.get("_modal_open")):
		plbl.visible = true
		plbl.text = txt


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var gs := _get_game_state()
	if gs == null:
		return

	# Monitor TRIGGER_FLAG (dreamcatcher_restored) when no panel is open
	if _phase == Phase.IDLE and not bool(gs.hide_seek_started) and not bool(gs.hide_seek_done):
		if bool(gs.get(gs.TRIGGER_FLAG)):
			var room := _get_active_room()
			if room != null and not _room_has_open_panel(room):
				start_sequence(false)

	if _caption_timer > 0.0:
		_caption_timer -= dt
		if _caption_pulse:
			var sc := 1.0 + 0.06 * absf(sin(Time.get_ticks_msec() * 0.008))
			_caption_panel.scale = Vector2(sc, sc)
		else:
			_caption_panel.scale = Vector2.ONE
		if _caption_timer <= 0.0:
			_caption_panel.visible = false
			_caption_pulse = false

	_update_dust_and_shadow(dt)

	if _phase == Phase.IDLE or _phase == Phase.DONE:
		return

	_phase_time += dt
	var active_room := _get_active_room()

	match _phase:
		Phase.WARNING_HOLD:
			_process_warning_hold(dt, active_room, gs)
		Phase.HOUSE_CHAOS:
			_process_house_chaos(dt, active_room, gs)
		Phase.KITCHEN_WAIT:
			_process_kitchen_flicker(dt, active_room)
		Phase.CUTSCENE_FADE_OUT:
			var t := clampf(_phase_time / 0.4, 0.0, 1.0)
			_fade_rect.color.a = t
			if t >= 1.0:
				_start_cutscene_video(active_room)
		Phase.CUTSCENE_PLAYING:
			_process_cutscene_playing(dt)
		Phase.CUTSCENE_FADE_IN:
			var t := clampf(_phase_time / 0.5, 0.0, 1.0)
			_fade_rect.color.a = 1.0 - t
			if not _crash_played and _phase_time >= 0.14:
				_crash_played = true
				_play_slot("bedroom_crash", "story", 1.5)
				_show_caption("[A heavy crash echoes from upstairs...]", 1.5, true)
				if active_room != null and active_room.has_method("trigger_camera_shake"):
					active_room.call("trigger_camera_shake", 0.45, 4.5)
			if t >= 1.0:
				_finish_fade_in(active_room, gs)


func _process_warning_hold(_dt: float, room: Node, gs: Node) -> void:
	# 0.0s .. 1.0s: Hold 1s of near silence
	if _warning_stage == 0 and _phase_time >= 1.0:
		_warning_stage = 1
		_show_caption("GETTING CLOSER... Hide in the kitchen!", 2.6, true)
		_play_slot("evil_laugh", "story")
	elif _warning_stage == 1 and _phase_time >= 2.5:
		_warning_stage = 2
		_play_slot("mother_whisper", "voice")
		gs.say("Mother", "Darling, hide.")
		gs.set_objective("Hide in the kitchen!")
		if room != null and room.room_id == "kitchen":
			_enter_kitchen_stage(room)
		else:
			_phase = Phase.HOUSE_CHAOS
			_phase_time = 0.0


func _process_house_chaos(dt: float, room: Node, gs: Node) -> void:
	_chase_time += dt
	gs.hide_seek_elapsed = _chase_time

	if room != null and room.room_id == "kitchen":
		_enter_kitchen_stage(room)
		return

	# Pause ambient 3-min flicker
	if room != null:
		room.set("_flicker_sfx_timer", 999.0)

	# 40s nudge (once)
	if not bool(gs.hide_seek_nudged) and _chase_time >= NUDGE_INTERVAL_SEC:
		gs.hide_seek_nudged = true
		_play_slot("mother_whisper", "voice")
		gs.say("Mother", "Darling, hide.")
		if room != null and room.has_method("set_kitchen_door_nudge_bright"):
			room.call("set_kitchen_door_nudge_bright", true)

	# Escalating intensity factor (0 -> 1 over 40s)
	var escalation := clampf(_chase_time / 40.0, 0.0, 1.0)

	# Lights flicker & short blackouts every 4-6s
	_update_flicker_and_blackout(dt, room, escalation, false)

	# Camera shake pulses every 3-5s (2-4 px, 0.4s) + dust
	_shake_cooldown -= dt
	if _shake_cooldown <= 0.0:
		_shake_cooldown = _rng.randf_range(lerpf(3.2, 2.2, escalation), lerpf(5.0, 3.6, escalation))
		var amp := _rng.randf_range(2.0, 4.0) + escalation * 1.2
		if room != null and room.has_method("trigger_camera_shake"):
			room.call("trigger_camera_shake", 0.4, amp)
		_play_slot("house_rumble", "story")
		_spawn_dust_burst()

	# Weird events scheduler (each plays at most once)
	_weird_event_cooldown -= dt
	if _weird_event_cooldown <= 0.0 and room != null:
		_weird_event_cooldown = _rng.randf_range(2.6, 4.2)
		_trigger_random_weird_event(room, gs)


func _process_kitchen_flicker(dt: float, room: Node) -> void:
	if room == null:
		return
	room.set("_flicker_sfx_timer", 999.0)
	if _countdown_running:
		# Lights drop 40% during active 3s countdown and shake stops
		if room.has_method("set_hide_seek_room_light"):
			room.call("set_hide_seek_room_light", 0.60, true)
		return

	# Slower, dimmer flicker & gentler shake before player stands still
	_update_flicker_and_blackout(dt, room, 0.0, true)
	_shake_cooldown -= dt
	if _shake_cooldown <= 0.0:
		_shake_cooldown = _rng.randf_range(4.2, 6.2)
		if room.has_method("trigger_camera_shake"):
			room.call("trigger_camera_shake", 0.32, 1.2)


func _update_flicker_and_blackout(dt: float, room: Node, escalation: float, gentle_kitchen: bool) -> void:
	if _buzz_cooldown > 0.0:
		_buzz_cooldown -= dt

	if _blackout_active > 0.0:
		_blackout_active = maxf(0.0, _blackout_active - dt)
		if room != null and room.has_method("set_hide_seek_room_light"):
			room.call("set_hide_seek_room_light", 0.08 if not gentle_kitchen else 0.25, true)
		return

	if not gentle_kitchen:
		_blackout_cooldown -= dt
		if _blackout_cooldown <= 0.0:
			_blackout_cooldown = _rng.randf_range(lerpf(4.0, 2.8, escalation), lerpf(6.0, 4.4, escalation))
			_blackout_active = _rng.randf_range(0.18, 0.34)
			_play_slot("electrical_crackle", "world", -16.0)
			return

	_flicker_timer -= dt
	if _flicker_timer <= 0.0:
		_flicker_on = not _flicker_on
		var min_t := 0.14 if gentle_kitchen else lerpf(0.06, 0.04, escalation)
		var max_t := 0.42 if gentle_kitchen else lerpf(0.30, 0.18, escalation)
		_flicker_timer = _rng.randf_range(min_t, max_t)
		if not _flicker_on and _buzz_cooldown <= 0.0:
			_buzz_cooldown = _rng.randf_range(1.2, 2.4)
			_play_slot("light_buzz", "world", -18.0)

	if room != null and room.has_method("set_hide_seek_room_light"):
		var energy := (0.72 if gentle_kitchen else 0.92) if _flicker_on else (0.48 if gentle_kitchen else 0.36)
		room.call("set_hide_seek_room_light", energy, true)


func _trigger_random_weird_event(room: Node, gs: Node) -> void:
	var candidates: Array[String] = []
	for eid in WEIRD_EVENT_IDS:
		if not gs.hide_seek_triggered_events.has(eid):
			candidates.append(eid)
	if candidates.is_empty():
		return

	var chosen: String = candidates[_rng.randi_range(0, candidates.size() - 1)]
	gs.hide_seek_triggered_events.append(chosen)

	match chosen:
		"frames_fall":
			if room.has_method("play_weird_frames_fall"):
				room.call("play_weird_frames_fall")
			_play_slot("frame_drop", "world")
		"cupboard_creak":
			if room.has_method("play_weird_cupboard_creak"):
				room.call("play_weird_cupboard_creak")
			_play_slot("creak", "world")
		"chair_slide":
			if room.has_method("play_weird_chair_slide"):
				room.call("play_weird_chair_slide")
			_play_slot("chair_slide", "world")
		"clock_reverse":
			if room.has_method("play_weird_clock_reverse"):
				room.call("play_weird_clock_reverse")
			_play_slot("clock_tick", "world")
		"shadow_slide":
			_trigger_shadow_slide()
		"cat_hiss":
			var cat := room.get("cat") as Node
			if cat != null and cat.has_method("play_spook_hiss"):
				cat.call("play_spook_hiss")
			_play_slot("cat_hiss", "world")
			_show_caption("[Cat hisses...]", 1.4, false)
		"blackout_shelf_knock":
			_blackout_active = 0.30
			if room.has_method("play_weird_shelf_knock"):
				room.call("play_weird_shelf_knock")
			_play_slot("item_drop", "world")
		"distant_footsteps":
			_play_slot("footsteps_far", "footsteps")
			_show_caption("[Footsteps above...]", 2.2, false)
		"distant_slam":
			_play_slot("door_slam_far", "world")
			_show_caption("[A door slammed nearby...]", 2.2, false)
		"distant_whisper":
			_play_slot("whisper", "voice")
			_show_caption("[...a whisper behind the walls...]", 2.2, false)


func _spawn_dust_burst() -> void:
	for _i in range(20):
		_dust_motes.append({
			"pos": Vector2(_rng.randf_range(24.0, 616.0), _rng.randf_range(-8.0, 26.0)),
			"vel": Vector2(_rng.randf_range(-8.0, 8.0), _rng.randf_range(38.0, 82.0)),
			"life": _rng.randf_range(0.9, 1.8),
			"max_life": 1.8,
			"sz": _rng.randf_range(1.5, 3.0),
		})
	_fx_control.queue_redraw()


func _trigger_shadow_slide() -> void:
	_shadow_active = true
	_shadow_t = 0.0
	_shadow_dir = 1.0 if _rng.randf() > 0.5 else -1.0
	_shadow_y = _rng.randf_range(148.0, 212.0)
	_fx_control.queue_redraw()


func _update_dust_and_shadow(dt: float) -> void:
	var dirty := false
	if not _dust_motes.is_empty():
		dirty = true
		for i in range(_dust_motes.size() - 1, -1, -1):
			var m: Dictionary = _dust_motes[i]
			m["life"] = float(m["life"]) - dt
			m["pos"] = (m["pos"] as Vector2) + (m["vel"] as Vector2) * dt
			if float(m["life"]) <= 0.0:
				_dust_motes.remove_at(i)
	if _shadow_active:
		dirty = true
		_shadow_t += dt
		if _shadow_t >= 1.5:
			_shadow_active = false
	if dirty and _fx_control != null:
		_fx_control.queue_redraw()


func _begin_cutscene_fade_out(room: Node) -> void:
	if _phase == Phase.CUTSCENE_FADE_OUT or _phase == Phase.CUTSCENE_PLAYING:
		return
	var gs := _get_game_state()
	if gs != null:
		gs.hide_seek_phase = 3
	_phase = Phase.CUTSCENE_FADE_OUT
	_phase_time = 0.0
	_countdown_running = false
	_countdown_ctrl.visible = false
	_caption_panel.visible = false

	if room != null:
		if room.has_method("_close_open_panels_for_cutscene"):
			room.call("_close_open_panels_for_cutscene")
		if room.has_method("set_modal_open"):
			room.call("set_modal_open", true)
		var hud := room.get("_hud_layer") as CanvasLayer
		if hud != null:
			hud.visible = false
		var prompt := room.get("_prompt_label") as Label
		if prompt != null:
			prompt.visible = false


func _start_cutscene_video(_room: Node) -> void:
	_phase = Phase.CUTSCENE_PLAYING
	_phase_time = 0.0
	_video_elapsed = 0.0
	_video_frame = 0
	_skip_hold_time = 0.0
	_fallback_knock_stage = 0
	_cutscene_layer.visible = true
	_fade_rect.color.a = 0.0

	_load_cutscene_video_sources()
	if _use_ogv and _video_stream_player != null:
		_video_stream_player.visible = true
		_knock_caption_lbl.visible = false
		_video_stream_player.play()
	elif _use_sheets:
		_video_stream_player.visible = false
		_knock_caption_lbl.visible = false
		if _video_audio_stream != null:
			if _video_audio_player == null:
				_video_audio_player = AudioStreamPlayer.new()
				add_child(_video_audio_player)
			_video_audio_player.stream = _video_audio_stream
			_video_audio_player.volume_db = -1.5
			_video_audio_player.play()
		_cutscene_canvas.queue_redraw()
	else:
		# Black screen fallback with [KNOCK. KNOCK. KNOCK.] + knock_1, knock_2, knock_3 slots
		_video_stream_player.visible = false
		_knock_caption_lbl.visible = true
		_knock_caption_lbl.text = "[KNOCK. KNOCK. KNOCK.]"

	# Keep tension music ducked at ~30% during the animation
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("SetMusicLinearDuck"):
		am.SetMusicLinearDuck(0.30, 0.25)


func _load_cutscene_video_sources() -> void:
	_use_ogv = false
	_use_sheets = false
	_video_sheets.clear()

	if ResourceLoader.exists(VIDEO_OGV_PATH):
		var vstream := ResourceLoader.load(VIDEO_OGV_PATH) as VideoStream
		if vstream != null:
			_video_stream_player.stream = vstream
			_use_ogv = true
			return

	if not missing_assets.has(VIDEO_OGV_PATH):
		missing_assets.append(VIDEO_OGV_PATH)

	var all_sheets_ok := true
	for i in range(VIDEO_SHEET_COUNT):
		var sp := VIDEO_SHEET_PREFIX % i
		if ResourceLoader.exists(sp):
			_video_sheets.append(ResourceLoader.load(sp) as Texture2D)
		else:
			all_sheets_ok = false
			break
	if all_sheets_ok and _video_sheets.size() == VIDEO_SHEET_COUNT:
		_use_sheets = true
		if ResourceLoader.exists(VIDEO_AUDIO_PATH):
			_video_audio_stream = ResourceLoader.load(VIDEO_AUDIO_PATH) as AudioStream


func _process_cutscene_playing(dt: float) -> void:
	_video_elapsed += dt

	# Hold Space (or mobile Skip touch button) for 1.0s to skip (normal quick Space jump input ignored cleanly)
	var gs_skip := _get_game_state()
	if Input.is_key_pressed(KEY_SPACE) or (gs_skip != null and bool(gs_skip.get("touch_skip_held"))):
		_skip_hold_time += dt
		if _skip_hold_time >= SKIP_HOLD_DURATION:
			_end_cutscene_video()
			return
	else:
		_skip_hold_time = maxf(0.0, _skip_hold_time - dt * 2.5)
	_skip_bar.queue_redraw()

	if _use_ogv:
		if not _video_stream_player.is_playing() and _video_elapsed > 0.35:
			_end_cutscene_video()
		return

	if _use_sheets:
		var t_pos := _video_elapsed
		if _video_audio_player != null and _video_audio_player.playing:
			var ap := _video_audio_player.get_playback_position()
			if ap > 0.0:
				t_pos = ap
		_video_frame = clampi(int(floor(t_pos * VIDEO_FPS)), 0, VIDEO_TOTAL_FRAMES - 1)
		_cutscene_canvas.queue_redraw()
		if _video_audio_stream == null:
			_step_knock_slots()
		if _video_elapsed >= VIDEO_DURATION:
			_end_cutscene_video()
	else:
		_step_knock_slots()
		if _video_elapsed >= 4.2:
			_end_cutscene_video()


func _step_knock_slots() -> void:
	if _fallback_knock_stage == 0 and _video_elapsed >= 0.6:
		_fallback_knock_stage = 1
		_play_slot("knock_1", "world")
	elif _fallback_knock_stage == 1 and _video_elapsed >= 1.7:
		_fallback_knock_stage = 2
		_play_slot("knock_2", "world")
	elif _fallback_knock_stage == 2 and _video_elapsed >= 2.8:
		_fallback_knock_stage = 3
		_play_slot("knock_3", "world")


func _end_cutscene_video() -> void:
	if _video_stream_player != null and _video_stream_player.is_playing():
		_video_stream_player.stop()
	if _video_audio_player != null and is_instance_valid(_video_audio_player):
		_video_audio_player.stop()
	_crash_played = false
	_fade_rect.color.a = 1.0
	_cutscene_layer.visible = false
	_phase = Phase.CUTSCENE_FADE_IN
	_phase_time = 0.0


func _finish_fade_in(room: Node, gs: Node) -> void:
	_phase = Phase.DONE
	_phase_time = 0.0
	_fade_rect.color.a = 0.0
	gs.hide_seek_active = false
	gs.hide_seek_done = true
	gs.hide_seek_phase = 4
	gs.set_story_step(maxi(10, int(gs.story_step)))

	if room != null:
		if room.has_method("set_hide_seek_room_light"):
			room.call("set_hide_seek_room_light", 1.0, false)
		if room.has_method("set_modal_open"):
			room.call("set_modal_open", false)
		var hud := room.get("_hud_layer") as CanvasLayer
		if hud != null:
			hud.visible = true
		var cat := room.get("cat") as Node2D
		if cat != null and cat.has_method("set_hide_still"):
			cat.call("set_hide_still", false, Vector2.ZERO)

	# Music returns to about 60% volume and keeps looping
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("SetMusicLinearDuck"):
		am.SetMusicLinearDuck(0.60, 0.8)

	_show_caption("[Silence]", 2.0, false)
	gs.say("Girl", "...Is it gone?")
	gs.set_objective("Go to the bedroom. Something crashed.")


func _input(event: InputEvent) -> void:
	if _phase == Phase.CUTSCENE_PLAYING and event is InputEventKey:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_SPACE or kc == KEY_W or kc == KEY_UP:
			# Ignore normal jump / tap input during the cutscene
			get_viewport().set_input_as_handled()
			return


func _draw_fx_layer() -> void:
	if _fx_control == null:
		return
	for m in _dust_motes:
		var mp: Vector2 = m["pos"]
		var a := clampf(float(m["life"]) / float(m["max_life"]), 0.0, 1.0) * 0.65
		var s := float(m["sz"])
		_fx_control.draw_rect(Rect2(mp, Vector2(s, s)), Color(0.82, 0.76, 0.68, a))

	if _shadow_active:
		# Abstract elongated shadow silhouette sliding on CanvasLayer (never shows a face)
		var p := clampf(_shadow_t / 1.5, 0.0, 1.0)
		var sx := lerpf(-90.0, 730.0, p) if _shadow_dir > 0.0 else lerpf(730.0, -90.0, p)
		var alpha := sin(PI * p) * 0.42
		var poly := PackedVector2Array([
			Vector2(sx - 36.0, _shadow_y + 72.0),
			Vector2(sx - 20.0, _shadow_y - 44.0),
			Vector2(sx + 6.0, _shadow_y - 62.0),
			Vector2(sx + 30.0, _shadow_y - 38.0),
			Vector2(sx + 44.0, _shadow_y + 72.0),
		])
		_fx_control.draw_colored_polygon(poly, Color(0.02, 0.01, 0.04, alpha))


func _draw_countdown() -> void:
	if _countdown_ctrl == null or not _countdown_ctrl.visible:
		return
	var c := _countdown_ctrl.size * 0.5
	var frac := clampf(_countdown_timer / COUNTDOWN_DURATION, 0.0, 1.0)
	_countdown_ctrl.draw_circle(c, 22.0, Color(0.06, 0.04, 0.09, 0.85))
	_countdown_ctrl.draw_arc(c, 20.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - frac), 28, Color("#e8505b"), 3.0)
	var num := clampi(int(ceilf(COUNTDOWN_DURATION - _countdown_timer)), 1, 3)
	var font := ThemeDB.fallback_font
	if font != null:
		_countdown_ctrl.draw_string(font, Vector2(c.x - 5.0, c.y + 6.0), str(num), HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color("#ffe3b8"))


func _draw_cutscene_canvas() -> void:
	if not _use_sheets or _video_sheets.is_empty():
		return
	var sidx := _video_frame / VIDEO_FRAMES_PER_SHEET
	var lidx := _video_frame % VIDEO_FRAMES_PER_SHEET
	if sidx < 0 or sidx >= _video_sheets.size():
		return
	var tex := _video_sheets[sidx]
	if tex == null:
		return
	var col := lidx % VIDEO_SHEET_COLS
	var row := lidx / VIDEO_SHEET_COLS
	var src_rect := Rect2(Vector2(float(col) * VIDEO_FRAME_SIZE.x, float(row) * VIDEO_FRAME_SIZE.y), VIDEO_FRAME_SIZE)
	_cutscene_canvas.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, VIEWPORT_SIZE), src_rect)


func _draw_skip_bar() -> void:
	if _skip_bar == null:
		return
	_skip_bar.draw_rect(Rect2(Vector2.ZERO, _skip_bar.size), Color(0.2, 0.2, 0.24, 0.5))
	var fill := clampf(_skip_hold_time / SKIP_HOLD_DURATION, 0.0, 1.0)
	if fill > 0.0:
		_skip_bar.draw_rect(Rect2(Vector2.ZERO, Vector2(_skip_bar.size.x * fill, _skip_bar.size.y)), Color("#f5d78e"))


func _show_caption(txt: String, dur: float, pulse: bool) -> void:
	if _caption_panel == null or _caption_lbl == null:
		return
	_caption_lbl.text = txt
	_caption_panel.visible = true
	_caption_timer = dur
	_caption_pulse = pulse


func _play_slot(slot: String, cat: String, vol_offset_db: float = 0.0) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlayNamedSFX"):
		am.PlayNamedSFX(slot, cat, vol_offset_db)


func _room_has_open_panel(room: Node) -> bool:
	if bool(room.get("_modal_open")):
		return true
	var bag := room.get("_bag_panel") as CanvasItem
	if bag != null and bag.visible:
		return true
	return false


func _get_active_room() -> Node:
	if get_tree() == null:
		return null
	if get_tree().current_scene != null:
		return get_tree().current_scene
	if get_tree().root != null:
		for i in range(get_tree().root.get_child_count() - 1, -1, -1):
			var c := get_tree().root.get_child(i)
			if c is RoomBase and is_instance_valid(c):
				return c
	return null


func _get_game_state() -> Node:
	return get_node_or_null("/root/GameState")
