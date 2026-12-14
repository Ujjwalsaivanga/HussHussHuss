extends Node2D

const VIDEO_PATH := "res://assets/cutscenes/main_intro.ogv"
const END_BG_PATH := "res://assets/cutscenes/main_intro_end.png"
const SCREEN_SIZE := Vector2(640.0, 360.0)

var _ui_layer: CanvasLayer
var _end_bg: TextureRect
var _video: VideoStreamPlayer
var _menu_box: VBoxContainer
var _start_btn: Button
var _settings_btn: Button
var _settings_dimmer: ColorRect
var _settings_panel: PanelContainer
var _mute_check: CheckBox
var _speed_slider: HSlider
var _speed_val_lbl: Label
var _touch_mode_btn: Button
var _fade_rect: ColorRect
var _starting: bool = false


func _ready() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		if am.has_method("StopAllSFX"):
			am.StopAllSFX()
		if am.has_method("StopAllMusic"):
			am.StopAllMusic()

	var gs := _get_game_state()
	if gs != null and gs.has_method("apply_audio_mute"):
		gs.apply_audio_mute()

	_build_ui()
	_start_intro_video()


func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	add_child(_ui_layer)

	var black_bg := ColorRect.new()
	black_bg.position = Vector2.ZERO
	black_bg.size = SCREEN_SIZE
	black_bg.color = Color.BLACK
	_ui_layer.add_child(black_bg)

	_end_bg = TextureRect.new()
	_end_bg.position = Vector2.ZERO
	_end_bg.size = SCREEN_SIZE
	_end_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_end_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_end_bg.texture = Player._load_tex(END_BG_PATH)
	_ui_layer.add_child(_end_bg)

	_video = VideoStreamPlayer.new()
	_video.position = Vector2.ZERO
	_video.size = SCREEN_SIZE
	_video.expand = true
	_video.loop = false
	_video.volume_db = 0.0
	_video.finished.connect(_on_video_finished)
	_ui_layer.add_child(_video)

	# Menu buttons tucked cleanly under "THE BUTTERFLY EFFECT" on right side
	_menu_box = VBoxContainer.new()
	_menu_box.position = Vector2(422.0, 228.0)
	_menu_box.size = Vector2(148.0, 74.0)
	_menu_box.add_theme_constant_override("separation", 8)
	_ui_layer.add_child(_menu_box)

	_start_btn = Button.new()
	_start_btn.text = "Start"
	_start_btn.custom_minimum_size = Vector2(148.0, 30.0)
	_start_btn.focus_mode = Control.FOCUS_NONE
	_start_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_start_btn.add_theme_font_size_override("font_size", 14)
	_apply_btn_style(_start_btn, Color(0.14, 0.07, 0.11, 0.90), Color(0.90, 0.72, 0.36, 0.98), Color("#ffe9b0"))
	_start_btn.pressed.connect(_on_start_pressed)
	_menu_box.add_child(_start_btn)

	_settings_btn = Button.new()
	_settings_btn.text = "Settings"
	_settings_btn.custom_minimum_size = Vector2(148.0, 28.0)
	_settings_btn.focus_mode = Control.FOCUS_NONE
	_settings_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_settings_btn.add_theme_font_size_override("font_size", 12)
	_apply_btn_style(_settings_btn, Color(0.09, 0.07, 0.14, 0.88), Color(0.60, 0.50, 0.38, 0.92), Color("#ede3d2"))
	_settings_btn.pressed.connect(_open_settings)
	_menu_box.add_child(_settings_btn)

	_build_settings_panel()

	_fade_rect = ColorRect.new()
	_fade_rect.position = Vector2.ZERO
	_fade_rect.size = SCREEN_SIZE
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_fade_rect)


func _apply_btn_style(btn: Button, bg_col: Color, border_col: Color, font_col: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg_col
	normal.border_color = border_col
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(5)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_col.lightened(0.14)
	hover.border_color = border_col.lightened(0.15)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg_col.darkened(0.15)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)


func _build_settings_panel() -> void:
	_settings_dimmer = ColorRect.new()
	_settings_dimmer.position = Vector2.ZERO
	_settings_dimmer.size = SCREEN_SIZE
	_settings_dimmer.color = Color(0.02, 0.02, 0.05, 0.72)
	_settings_dimmer.visible = false
	_settings_dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui_layer.add_child(_settings_dimmer)

	_settings_panel = PanelContainer.new()
	_settings_panel.position = Vector2(165.0, 56.0)
	_settings_panel.size = Vector2(310.0, 248.0)
	_settings_panel.pivot_offset = _settings_panel.size * 0.5
	_settings_panel.visible = false
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.08, 0.06, 0.11, 0.96)
	psb.border_color = Color(0.76, 0.60, 0.36, 0.96)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(8)
	psb.set_content_margin_all(14)
	_settings_panel.add_theme_stylebox_override("panel", psb)
	_ui_layer.add_child(_settings_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_settings_panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "SETTINGS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color("#ffe29a"))
	header.add_child(title)

	var close_x := Button.new()
	close_x.text = "X"
	close_x.custom_minimum_size = Vector2(26.0, 24.0)
	close_x.focus_mode = Control.FOCUS_NONE
	close_x.pressed.connect(_close_settings)
	header.add_child(close_x)

	# 1. Mute toggle
	var mute_row := HBoxContainer.new()
	vbox.add_child(mute_row)

	var mute_lbl := Label.new()
	mute_lbl.text = "Audio Mute"
	mute_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mute_lbl.add_theme_font_size_override("font_size", 12)
	mute_lbl.add_theme_color_override("font_color", Color("#eee4d2"))
	mute_row.add_child(mute_lbl)

	_mute_check = CheckBox.new()
	_mute_check.text = "Muted"
	_mute_check.focus_mode = Control.FOCUS_NONE
	_mute_check.add_theme_font_size_override("font_size", 11)
	_mute_check.toggled.connect(_on_mute_toggled)
	mute_row.add_child(_mute_check)

	# 2. Player speed slider bar
	var speed_head := HBoxContainer.new()
	vbox.add_child(speed_head)

	var speed_lbl := Label.new()
	speed_lbl.text = "Player Speed"
	speed_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_lbl.add_theme_font_size_override("font_size", 12)
	speed_lbl.add_theme_color_override("font_color", Color("#eee4d2"))
	speed_head.add_child(speed_lbl)

	_speed_val_lbl = Label.new()
	_speed_val_lbl.add_theme_font_size_override("font_size", 11)
	_speed_val_lbl.add_theme_color_override("font_color", Color("#ffd685"))
	speed_head.add_child(_speed_val_lbl)

	_speed_slider = HSlider.new()
	_speed_slider.min_value = 0.6
	_speed_slider.max_value = 1.8
	_speed_slider.step = 0.05
	_speed_slider.custom_minimum_size = Vector2(276.0, 20.0)
	_speed_slider.focus_mode = Control.FOCUS_NONE
	_speed_slider.value_changed.connect(_on_speed_changed)
	vbox.add_child(_speed_slider)

	# 3. Touch controls mode (Auto / On / Off)
	var touch_row := HBoxContainer.new()
	vbox.add_child(touch_row)

	var touch_lbl := Label.new()
	touch_lbl.text = "Touch Controls"
	touch_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	touch_lbl.add_theme_font_size_override("font_size", 12)
	touch_lbl.add_theme_color_override("font_color", Color("#eee4d2"))
	touch_row.add_child(touch_lbl)

	_touch_mode_btn = Button.new()
	_touch_mode_btn.custom_minimum_size = Vector2(108.0, 24.0)
	_touch_mode_btn.focus_mode = Control.FOCUS_NONE
	_touch_mode_btn.add_theme_font_size_override("font_size", 10)
	_touch_mode_btn.pressed.connect(_on_touch_mode_pressed)
	touch_row.add_child(_touch_mode_btn)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	var reset_btn := Button.new()
	reset_btn.text = "Reset Default"
	reset_btn.focus_mode = Control.FOCUS_NONE
	reset_btn.add_theme_font_size_override("font_size", 10)
	reset_btn.pressed.connect(_on_reset_settings)
	btn_row.add_child(reset_btn)

	var done_btn := Button.new()
	done_btn.text = "Done"
	done_btn.custom_minimum_size = Vector2(68.0, 26.0)
	done_btn.focus_mode = Control.FOCUS_NONE
	done_btn.add_theme_font_size_override("font_size", 10)
	_apply_btn_style(done_btn, Color(0.16, 0.11, 0.16, 0.95), Color(0.84, 0.66, 0.36, 0.95), Color("#ffe9b0"))
	done_btn.pressed.connect(_close_settings)
	btn_row.add_child(done_btn)

	_sync_settings_ui()


func _sync_settings_ui() -> void:
	var gs := _get_game_state()
	var muted := bool(gs.audio_muted) if gs != null else false
	var spd := float(gs.player_speed_multiplier) if gs != null else 1.0
	var tmode := String(gs.touch_controls_mode) if gs != null and gs.get("touch_controls_mode") != null else "auto"
	if _mute_check != null:
		_mute_check.set_pressed_no_signal(muted)
	if _speed_slider != null:
		_speed_slider.set_value_no_signal(spd)
	_update_speed_label(spd)
	_update_touch_mode_label(tmode)


func _update_touch_mode_label(tmode: String) -> void:
	if _touch_mode_btn == null:
		return
	match tmode:
		"on":
			_touch_mode_btn.text = "Always On"
		"off":
			_touch_mode_btn.text = "Off (PC)"
		_:
			_touch_mode_btn.text = "Auto (Phone)"


func _update_speed_label(spd: float) -> void:
	if _speed_val_lbl == null:
		return
	var pct := int(roundf(spd * 100.0))
	var tag := "Normal"
	if spd < 0.95:
		tag = "Slow"
	elif spd > 1.05:
		tag = "Fast"
	_speed_val_lbl.text = "%d%% (%s)" % [pct, tag]


func _start_intro_video() -> void:
	if FileAccess.file_exists(VIDEO_PATH) or FileAccess.file_exists(ProjectSettings.globalize_path(VIDEO_PATH)):
		var stream: VideoStream = null
		if ResourceLoader.exists(VIDEO_PATH):
			stream = load(VIDEO_PATH) as VideoStream
		if stream == null:
			var th := VideoStreamTheora.new()
			th.file = VIDEO_PATH
			stream = th
		if stream != null:
			_video.stream = stream
			_video.visible = true
			_video.play()
			return
	_on_video_finished()


func _on_video_finished() -> void:
	if _video != null:
		_video.visible = false
	if _end_bg != null:
		_end_bg.modulate.a = 0.0
		create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(_end_bg, "modulate:a", 1.0, 0.45)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlayMusic") and not _starting:
		am.PlayMusic("intro_calm")


func _open_settings() -> void:
	_play_ui_click()
	_sync_settings_ui()
	_settings_dimmer.visible = true
	_settings_panel.visible = true
	_settings_panel.scale = Vector2(0.88, 0.88)
	_settings_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_settings_panel, "scale", Vector2.ONE, 0.22)
	tw.tween_property(_settings_panel, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)


func _close_settings() -> void:
	if not _settings_panel.visible:
		return
	_play_ui_click()
	_settings_dimmer.visible = false
	_settings_panel.visible = false


func _on_mute_toggled(pressed: bool) -> void:
	var gs := _get_game_state()
	if gs != null and gs.has_method("set_audio_muted"):
		gs.set_audio_muted(pressed)
	if not pressed:
		_play_ui_click()


func _on_speed_changed(val: float) -> void:
	var gs := _get_game_state()
	if gs != null and gs.has_method("set_player_speed_multiplier"):
		gs.set_player_speed_multiplier(val)
	_update_speed_label(val)


func _on_touch_mode_pressed() -> void:
	var gs := _get_game_state()
	var cur := String(gs.get("touch_controls_mode")) if gs != null and gs.get("touch_controls_mode") != null else "auto"
	var next := "on" if cur == "auto" else ("off" if cur == "on" else "auto")
	if gs != null and gs.has_method("set_touch_controls_mode"):
		gs.set_touch_controls_mode(next)
	_update_touch_mode_label(next)
	_play_ui_click()


func _on_reset_settings() -> void:
	var gs := _get_game_state()
	if gs != null:
		if gs.has_method("set_audio_muted"):
			gs.set_audio_muted(false)
		if gs.has_method("set_player_speed_multiplier"):
			gs.set_player_speed_multiplier(1.0)
		if gs.has_method("set_touch_controls_mode"):
			gs.set_touch_controls_mode("auto")
	_sync_settings_ui()
	_play_ui_click()


func _on_start_pressed() -> void:
	if _starting or _settings_panel.visible:
		return
	_starting = true
	_play_ui_click()
	_start_btn.disabled = true
	_settings_btn.disabled = true
	if _video != null and _video.is_playing():
		_video.stop()
	var gs := _get_game_state()
	if gs != null and gs.has_method("reset_all_for_replay"):
		gs.reset_all_for_replay()
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.35)
	tw.tween_callback(func() -> void:
		if get_tree() != null:
			get_tree().change_scene_to_file("res://scenes/IntroSequence.tscn")
	)


func _unhandled_input(event: InputEvent) -> void:
	if _starting:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if _settings_panel.visible:
			if kc == KEY_ESCAPE:
				_close_settings()
				get_viewport().set_input_as_handled()
			return
		if kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE:
			_on_start_pressed()
			get_viewport().set_input_as_handled()


func _play_ui_click() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlaySFX"):
		am.PlaySFX("ui", "interact")


func _get_game_state() -> Node:
	return get_node_or_null("/root/GameState")
