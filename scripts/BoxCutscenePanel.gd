class_name BoxCutscenePanel
extends CanvasLayer

signal alert_triggered
signal cutscene_finished

enum Phase { RISING, OPENING, ALERT, CLOSING }

const PANEL_SIZE := Vector2(492.0, 256.0)
const VIEWPORT_SIZE := Vector2(640.0, 360.0)

var _dimmer: ColorRect
var _card: PanelContainer
var _card_style: StyleBoxFlat
var _stage_canvas: Control
var _title_lbl: Label
var _body_lbl: Label
var _continue_btn: Button
var _box_tex: Texture2D
var _sink_tex: Texture2D

var _phase: int = Phase.RISING
var _t: float = 0.0
var _opened_sfx_fired: bool = false
var _note_sfx_fired: bool = false
var _alert_fired: bool = false
var _can_dismiss: bool = false


func _init() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_box_tex = Player._load_tex("res://assets/living/moms_box.png")
	_sink_tex = Player._load_tex("res://assets/kitchen/sink_active.png")

	_dimmer = ColorRect.new()
	_dimmer.position = Vector2.ZERO
	_dimmer.size = VIEWPORT_SIZE
	_dimmer.color = Color(0.03, 0.02, 0.05, 0.0)
	_dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dimmer)

	_card = PanelContainer.new()
	_card.position = (VIEWPORT_SIZE - PANEL_SIZE) * 0.5
	_card.size = PANEL_SIZE
	_card.pivot_offset = PANEL_SIZE * 0.5
	_card.scale = Vector2(0.75, 0.75)
	_card.modulate.a = 0.0
	_card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_card_style = StyleBoxFlat.new()
	_card_style.bg_color = Color(0.11, 0.09, 0.14, 0.96)
	_card_style.border_color = Color(0.76, 0.58, 0.34, 0.95)
	_card_style.set_border_width_all(3)
	_card_style.set_corner_radius_all(8)
	_card.add_theme_stylebox_override("panel", _card_style)
	add_child(_card)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 13)
	_title_lbl.add_theme_color_override("font_color", Color("#ffe08a"))
	_title_lbl.text = "MOTHER'S WOODEN BOX"
	vbox.add_child(_title_lbl)

	_stage_canvas = Control.new()
	_stage_canvas.custom_minimum_size = Vector2(452.0, 134.0)
	_stage_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage_canvas.draw.connect(_draw_stage)
	vbox.add_child(_stage_canvas)

	_body_lbl = Label.new()
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.custom_minimum_size = Vector2(440.0, 34.0)
	_body_lbl.add_theme_font_size_override("font_size", 10)
	_body_lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.86))
	_body_lbl.text = "You lift Mother's locked wooden box off the high shelf..."
	vbox.add_child(_body_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(btn_row)

	_continue_btn = Button.new()
	_continue_btn.focus_mode = Control.FOCUS_NONE
	_continue_btn.visible = false
	_continue_btn.text = "Continue — Go to Kitchen"
	_continue_btn.add_theme_font_size_override("font_size", 10)
	_continue_btn.pressed.connect(_dismiss)
	btn_row.add_child(_continue_btn)

	var intro_tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	intro_tw.tween_property(_dimmer, "color:a", 0.80, 0.35)
	intro_tw.tween_property(_card, "scale", Vector2.ONE, 0.42)
	intro_tw.tween_property(_card, "modulate:a", 1.0, 0.30)


func _process(delta: float) -> void:
	if _phase == Phase.CLOSING:
		return
	var dt := minf(delta, 0.05)
	_t += dt

	if _phase == Phase.RISING and _t >= 0.90:
		_phase = Phase.OPENING
		if not _opened_sfx_fired:
			_opened_sfx_fired = true
			var sa := get_node_or_null("/root/StoryAudio")
			if sa != null and sa.has_method("on_box_open"):
				sa.on_box_open()
			_body_lbl.text = "The latch unhooks with a soft click..."

	if _phase == Phase.OPENING and _t >= 1.90 and not _note_sfx_fired:
		_note_sfx_fired = true
		var sa := get_node_or_null("/root/StoryAudio")
		if sa != null and sa.has_method("on_chit_revealed"):
			sa.on_chit_revealed()
		_body_lbl.add_theme_font_size_override("font_size", 11)
		_body_lbl.add_theme_color_override("font_color", Color("#ffe49a"))
		_body_lbl.text = "A folded note inside: 'Every small weight shifts something unseen...'"

	if _phase == Phase.OPENING and _t >= 5.70:
		_enter_alert_phase()

	if _phase == Phase.ALERT and not _can_dismiss and _t >= 6.20:
		_can_dismiss = true
		_continue_btn.visible = true

	if _stage_canvas != null:
		_stage_canvas.queue_redraw()


func _enter_alert_phase() -> void:
	_phase = Phase.ALERT
	if not _alert_fired:
		_alert_fired = true
		alert_triggered.emit()

	_card_style.bg_color = Color(0.08, 0.11, 0.17, 0.97)
	_card_style.border_color = Color(0.45, 0.84, 1.0, 0.96)
	_title_lbl.add_theme_color_override("font_color", Color("#7be0ff"))
	_title_lbl.text = "WATER LEAK IN THE KITCHEN SINK!"
	_body_lbl.add_theme_font_size_override("font_size", 10)
	_body_lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.86))
	_body_lbl.text = "A loud pipe burst rattles the house — water is flooding out of the Kitchen sink!\nHead to the Kitchen and click the sink to fix the leak."

	var jolt := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_card.scale = Vector2(1.06, 1.06)
	jolt.tween_property(_card, "scale", Vector2.ONE, 0.35)


func _draw_stage() -> void:
	var c := _stage_canvas
	var sz := c.size
	var cx := sz.x * 0.5
	var cy := sz.y * 0.54

	if _phase == Phase.ALERT:
		# Left: resting Mother's box; Right: pulsing leaking sink alert
		var sink_pos := Vector2(cx, cy - 2.0)
		var pulse := 0.55 + 0.35 * sin(_t * 7.5)
		c.draw_circle(sink_pos, 46.0, Color(0.28, 0.72, 1.0, 0.14 * pulse))
		c.draw_circle(sink_pos, 32.0, Color(0.42, 0.86, 1.0, 0.22 * pulse))
		if _sink_tex != null:
			var sc := 2.2
			var w := float(_sink_tex.get_width()) * sc
			var h := float(_sink_tex.get_height()) * sc
			var jx := sin(_t * 28.0) * 1.4
			c.draw_texture_rect(_sink_tex, Rect2(sink_pos.x - w * 0.5 + jx, sink_pos.y - h * 0.5, w, h), false)
		# Animated falling leak droplets
		for i in range(6):
			var phase := fmod(_t * 2.4 + float(i) * 0.17, 1.0)
			var dx := sink_pos.x - 16.0 + float((i % 3) - 1) * 14.0
			var dy := sink_pos.y + 18.0 + phase * 34.0
			c.draw_rect(Rect2(dx, dy, 3.0, 6.0), Color(0.45, 0.88, 1.0, 1.0 - phase))
		# Small alert badge top-right of sink
		var bx := sink_pos.x + 56.0
		var by := sink_pos.y - 26.0
		c.draw_rect(Rect2(bx - 12.0, by - 12.0, 24.0, 24.0), Color("#b73838"))
		c.draw_rect(Rect2(bx - 12.0, by - 12.0, 24.0, 24.0), Color("#ffd27d"), false, 2.0)
		c.draw_rect(Rect2(bx - 2.0, by - 8.0, 4.0, 10.0), Color.WHITE)
		c.draw_rect(Rect2(bx - 2.0, by + 4.0, 4.0, 4.0), Color.WHITE)
		return

	# RISING & OPENING: Mother's box hero showcase + glow + diary note reveal
	var open_p := clampf((_t - 0.80) / 0.55, 0.0, 1.0) if _phase == Phase.OPENING else 0.0
	var rattle := sin(_t * 48.0) * 2.5 * maxf(0.0, 1.0 - (_t - 0.70) / 0.35) if _phase == Phase.OPENING else 0.0
	var bob := sin(_t * 3.2) * 3.0
	var bcenter := Vector2(cx + rattle, cy + 12.0 + bob)

	# Warm glow halo
	c.draw_circle(bcenter, 54.0 + open_p * 18.0, Color(1.0, 0.82, 0.42, 0.12 + open_p * 0.18))
	c.draw_circle(bcenter, 34.0 + open_p * 12.0, Color(1.0, 0.90, 0.62, 0.16 + open_p * 0.24))

	if open_p > 0.05:
		# Rising golden light beam + rising scrap note
		var beam_h := 56.0 * open_p
		c.draw_colored_polygon(
			PackedVector2Array([
				bcenter + Vector2(-24.0, -14.0),
				bcenter + Vector2(24.0, -14.0),
				bcenter + Vector2(46.0, -14.0 - beam_h),
				bcenter + Vector2(-46.0, -14.0 - beam_h),
			]),
			Color(1.0, 0.90, 0.56, 0.24 * open_p)
		)
		var note_y := bcenter.y - 22.0 - 26.0 * open_p
		c.draw_rect(Rect2(bcenter.x - 16.0, note_y - 11.0, 32.0, 22.0), Color("#f6ecd4"))
		c.draw_rect(Rect2(bcenter.x - 16.0, note_y - 11.0, 32.0, 22.0), Color("#8a663d"), false, 2.0)
		for row in range(3):
			c.draw_rect(Rect2(bcenter.x - 10.0, note_y - 5.0 + float(row) * 5.0, 20.0 - float(row * 3), 2.0), Color("#6d5239"))

	if _box_tex != null:
		var rise_scale := 2.4 + 0.5 * clampf(_t / 0.65, 0.0, 1.0)
		var w := float(_box_tex.get_width()) * rise_scale
		var h := float(_box_tex.get_height()) * rise_scale
		c.draw_texture_rect(_box_tex, Rect2(bcenter.x - w * 0.5, bcenter.y - h * 0.5, w, h), false)

	if open_p > 0.0:
		# Floating golden dust motes
		for i in range(6):
			var mx := bcenter.x + sin(_t * 2.2 + float(i) * 1.1) * (18.0 + float(i) * 5.0)
			var my := bcenter.y - 16.0 - fmod((_t * 26.0 + float(i) * 11.0), 54.0) * open_p
			c.draw_rect(Rect2(mx, my, 3.0, 3.0), Color(1.0, 0.94, 0.65, 0.85 * open_p))


func _unhandled_input(event: InputEvent) -> void:
	if _phase == Phase.CLOSING:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_E, KEY_ESCAPE]:
			get_viewport().set_input_as_handled()
			if _can_dismiss:
				_dismiss()
	elif event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if _can_dismiss:
			_dismiss()


func force_complete_for_test() -> void:
	_t = 6.6
	_opened_sfx_fired = true
	_note_sfx_fired = true
	if not _alert_fired:
		_enter_alert_phase()
	_can_dismiss = true
	_dismiss()


func _dismiss() -> void:
	if _phase == Phase.CLOSING:
		return
	_phase = Phase.CLOSING
	_play_ui_interact()
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_dimmer, "color:a", 0.0, 0.24)
	tw.tween_property(_card, "scale", Vector2(0.86, 0.86), 0.24)
	tw.tween_property(_card, "modulate:a", 0.0, 0.22)
	tw.finished.connect(func() -> void:
		cutscene_finished.emit()
		queue_free()
	)


func _play_ui_interact() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlaySFX"):
		am.PlaySFX("ui", "interact")
