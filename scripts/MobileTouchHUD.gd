class_name MobileTouchHUD
extends CanvasLayer

## Multitouch on-screen controls for phone/tablet (auto-shown on touchscreens or when enabled in Settings).
## Routes continuous movement through GameState.touch_move_vec and discrete actions via Input.parse_input_event.

const VIEWPORT_SIZE := Vector2(640.0, 360.0)
const MOUSE_PTR_ID := -100

const STICK_CENTER := Vector2(56.0, 294.0)
const STICK_BASE_R := 36.0
const STICK_HIT_R := 48.0
const STICK_KNOB_R := 14.0
const STICK_MAX_DIST := 26.0
const STICK_DEADZONE := 0.18

const ACT_CENTER := Vector2(592.0, 274.0)
const ACT_R := 24.0
const HOP_CENTER := Vector2(544.0, 316.0)
const HOP_R := 22.0
const RESTART_CENTER := Vector2(596.0, 222.0)
const RESTART_R := 17.0
const BAG_RECT := Rect2(540.0, 8.0, 44.0, 18.0)
const PAUSE_RECT := Rect2(506.0, 8.0, 28.0, 18.0)
const SKIP_BTN_CENTER := Vector2(566.0, 326.0)
const SKIP_BTN_R := 26.0

var _draw_ctrl: Control
var _mode: String = "none" # "none" | "room" | "miniature" | "skip_only"
var _chase_on: bool = false

var _stick_id: int = -999
var _stick_vec: Vector2 = Vector2.ZERO
var _act_id: int = -999
var _hop_id: int = -999
var _restart_id: int = -999
var _bag_id: int = -999
var _pause_id: int = -999
var _touch0_captured: bool = false


func _ready() -> void:
	name = "MobileTouchHUD"
	layer = 92
	process_mode = Node.PROCESS_MODE_ALWAYS

	_draw_ctrl = Control.new()
	_draw_ctrl.name = "TouchDrawCanvas"
	_draw_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_draw_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_ctrl.draw.connect(_on_draw)
	_draw_ctrl.gui_input.connect(_on_draw_ctrl_gui_input)
	add_child(_draw_ctrl)
	visible = false


func _process(_delta: float) -> void:
	var next_mode := _compute_mode()
	var next_chase := _is_chase_active()
	if next_mode != _mode or next_chase != _chase_on:
		_mode = next_mode
		_chase_on = next_chase
		visible = (_mode != "none")
		if _draw_ctrl != null:
			_draw_ctrl.mouse_filter = Control.MOUSE_FILTER_PASS if _mode != "none" else Control.MOUSE_FILTER_IGNORE
		if _mode == "none":
			clear_active_touches()
		if _draw_ctrl != null:
			_draw_ctrl.queue_redraw()


func _compute_mode() -> String:
	var gs := get_parent()
	if gs == null or not gs.has_method("is_touch_controls_visible"):
		return "none"
	if not bool(gs.call("is_touch_controls_visible")):
		return "none"
	var tree := get_tree()
	if tree == null:
		return "none"

	if tree.get_first_node_in_group("miniature_modal") != null:
		return "miniature"

	var cur := tree.current_scene
	if cur == null:
		return "none"
	var sp := cur.scene_file_path
	if sp.ends_with("MainMenu.tscn") or sp.ends_with("IntroSequence.tscn") or cur.get("_beat") != null or cur.has_method("_start_intro_video"):
		return "none"

	if tree.paused:
		return "none"

	var root := tree.root
	if root != null:
		var hs := root.get_node_or_null("HideAndSeekController")
		if hs != null:
			var hs_phase = hs.get("_phase")
			if hs_phase != null and int(hs_phase) == int(HideAndSeekController.Phase.CUTSCENE_PLAYING):
				return "skip_only"
		var fc := root.get_node_or_null("FinalChaseController")
		if fc != null and fc.has_method("is_blocking_sequence") and fc.call("is_blocking_sequence") == true:
			return "none"
	if cur.get("_warning_cutscene_active") == true:
		return "skip_only"

	if cur.get("_modal_open") == true:
		return "none"
	var inspect_v = cur.get("_item_inspect_layer")
	if inspect_v is CanvasLayer and (inspect_v as CanvasLayer).visible:
		return "none"

	return "room"


func _is_chase_active() -> bool:
	var gs := get_parent()
	return gs != null and gs.get("chase_active") == true


func clear_active_touches() -> void:
	var had_act := _act_id != -999
	var had_hop := _hop_id != -999
	_stick_id = -999
	_stick_vec = Vector2.ZERO
	_act_id = -999
	_hop_id = -999
	_restart_id = -999
	_bag_id = -999
	_pause_id = -999
	_touch0_captured = false
	var gs := get_parent()
	if gs != null:
		gs.set("touch_move_vec", Vector2.ZERO)
		gs.set("touch_interact_held", false)
		gs.set("touch_skip_held", false)
	if had_act:
		_emit_key(KEY_E, false)
	if had_hop:
		_emit_key(KEY_SPACE, false)
	if _draw_ctrl != null:
		_draw_ctrl.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		var gs_touch := get_parent()
		if gs_touch != null and gs_touch.get("touch_input_detected") != true:
			gs_touch.set("touch_input_detected", true)
	if _mode == "none":
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var p := _screen_to_viewport(st.position)
		if st.pressed:
			if _try_press_pointer(st.index, p):
				if st.index == 0:
					_touch0_captured = true
				_consume_input()
		else:
			if st.index == 0:
				_touch0_captured = false
			if _try_release_pointer(st.index):
				_consume_input()
		return

	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _stick_id:
			_update_stick(_screen_to_viewport(sd.position))
			_consume_input()
		return


func _on_draw_ctrl_gui_input(event: InputEvent) -> void:
	if _mode == "none" or _draw_ctrl == null:
		return
	if event.device == -1 and _touch0_captured:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		var p := mb.position
		if mb.pressed:
			if _try_press_pointer(MOUSE_PTR_ID, p):
				_draw_ctrl.accept_event()
		else:
			if _try_release_pointer(MOUSE_PTR_ID):
				_draw_ctrl.accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _stick_id == MOUSE_PTR_ID:
			_update_stick(mm.position)
			_draw_ctrl.accept_event()


func _consume_input() -> void:
	var vp := get_viewport()
	if vp != null:
		vp.set_input_as_handled()


func _screen_to_viewport(pos: Vector2) -> Vector2:
	# InputEvent.position is already mapped into 640x360 viewport coordinates under stretch/mode="viewport".
	return pos


func _try_press_pointer(pid: int, p: Vector2) -> bool:
	var gs := get_parent()
	if _mode == "skip_only":
		if p.distance_to(SKIP_BTN_CENTER) <= SKIP_BTN_R + 6.0 and _hop_id == -999:
			_hop_id = pid
			if gs != null:
				gs.set("touch_skip_held", true)
			_emit_key(KEY_SPACE, true)
			_draw_ctrl.queue_redraw()
			return true
		return false

	if _stick_id == -999 and p.distance_to(STICK_CENTER) <= STICK_HIT_R:
		_stick_id = pid
		_update_stick(p)
		return true

	if _act_id == -999 and p.distance_to(ACT_CENTER) <= ACT_R + 5.0:
		_act_id = pid
		if gs != null:
			gs.set("touch_interact_held", true)
		_emit_key(KEY_E, true)
		_draw_ctrl.queue_redraw()
		return true

	if _hop_id == -999 and p.distance_to(HOP_CENTER) <= HOP_R + 5.0:
		_hop_id = pid
		if gs != null:
			gs.set("touch_skip_held", true)
		_emit_key(KEY_SPACE, true)
		_draw_ctrl.queue_redraw()
		return true

	if _mode == "miniature" and _restart_id == -999 and p.distance_to(RESTART_CENTER) <= RESTART_R + 4.0:
		_restart_id = pid
		_emit_key(KEY_R, true)
		_draw_ctrl.queue_redraw()
		return true

	if _mode == "room":
		if _bag_id == -999 and BAG_RECT.grow(3.0).has_point(p):
			_bag_id = pid
			_emit_key(KEY_I, true)
			_draw_ctrl.queue_redraw()
			return true
		if _chase_on and _pause_id == -999 and PAUSE_RECT.grow(3.0).has_point(p):
			_pause_id = pid
			_emit_key(KEY_ESCAPE, true)
			_draw_ctrl.queue_redraw()
			return true

	return false


func _try_release_pointer(pid: int) -> bool:
	var gs := get_parent()
	if pid == _stick_id:
		_stick_id = -999
		_stick_vec = Vector2.ZERO
		if gs != null:
			gs.set("touch_move_vec", Vector2.ZERO)
		_draw_ctrl.queue_redraw()
		return true
	if pid == _act_id:
		_act_id = -999
		if gs != null:
			gs.set("touch_interact_held", false)
		_emit_key(KEY_E, false)
		_draw_ctrl.queue_redraw()
		return true
	if pid == _hop_id:
		_hop_id = -999
		if gs != null:
			gs.set("touch_skip_held", false)
		_emit_key(KEY_SPACE, false)
		_draw_ctrl.queue_redraw()
		return true
	if pid == _restart_id:
		_restart_id = -999
		_emit_key(KEY_R, false)
		_draw_ctrl.queue_redraw()
		return true
	if pid == _bag_id:
		_bag_id = -999
		_emit_key(KEY_I, false)
		_draw_ctrl.queue_redraw()
		return true
	if pid == _pause_id:
		_pause_id = -999
		_emit_key(KEY_ESCAPE, false)
		_draw_ctrl.queue_redraw()
		return true
	return false


func _update_stick(p: Vector2) -> void:
	var delta := p - STICK_CENTER
	var dist := delta.length()
	var clamped := delta.limit_length(STICK_MAX_DIST)
	var raw := clamped / STICK_MAX_DIST
	if raw.length() < STICK_DEADZONE:
		_stick_vec = Vector2.ZERO
	else:
		_stick_vec = raw.normalized() * clampf((raw.length() - STICK_DEADZONE) / (1.0 - STICK_DEADZONE), 0.0, 1.0)
	var gs := get_parent()
	if gs != null:
		gs.set("touch_move_vec", _stick_vec)
	if _draw_ctrl != null:
		_draw_ctrl.queue_redraw()


func _emit_key(keycode: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = pressed
	ev.echo = false
	Input.parse_input_event(ev)


func _on_draw() -> void:
	if _draw_ctrl == null or _mode == "none":
		return
	var font := ThemeDB.fallback_font

	if _mode == "skip_only":
		var skip_col := Color(0.95, 0.78, 0.42, 0.46 if _hop_id != -999 else 0.24)
		_draw_ctrl.draw_circle(SKIP_BTN_CENTER, SKIP_BTN_R, skip_col)
		_draw_ctrl.draw_arc(SKIP_BTN_CENTER, SKIP_BTN_R, 0.0, TAU, 28, Color(0.98, 0.88, 0.62, 0.78), 1.6)
		if font != null:
			_draw_ctrl.draw_string(font, SKIP_BTN_CENTER + Vector2(-15.0, 4.0), "SKIP", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.96, 0.85, 0.92))
		return

	# Virtual thumbstick
	_draw_ctrl.draw_circle(STICK_CENTER, STICK_BASE_R, Color(0.06, 0.05, 0.09, 0.42))
	_draw_ctrl.draw_arc(STICK_CENTER, STICK_BASE_R, 0.0, TAU, 32, Color(0.84, 0.76, 0.62, 0.55 if _stick_id != -999 else 0.34), 1.5)
	var knob_pos := STICK_CENTER + _stick_vec * STICK_MAX_DIST
	_draw_ctrl.draw_circle(knob_pos, STICK_KNOB_R, Color(0.96, 0.86, 0.62, 0.62 if _stick_id != -999 else 0.38))
	_draw_ctrl.draw_arc(knob_pos, STICK_KNOB_R, 0.0, TAU, 20, Color(1.0, 0.95, 0.82, 0.80), 1.2)

	# Interact / Action button (E)
	var act_bg := Color(0.95, 0.72, 0.32, 0.60 if _act_id != -999 else 0.30)
	_draw_ctrl.draw_circle(ACT_CENTER, ACT_R, act_bg)
	_draw_ctrl.draw_arc(ACT_CENTER, ACT_R, 0.0, TAU, 26, Color(1.0, 0.86, 0.52, 0.78), 1.5)
	if font != null:
		var act_lbl := "USE" if _mode == "room" else "ACT"
		_draw_ctrl.draw_string(font, ACT_CENTER + Vector2(-12.0, 4.0), act_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.96, 0.88, 0.95))

	# Hop / Jump / Climb button (Space)
	var hop_bg := Color(0.44, 0.72, 0.96, 0.60 if _hop_id != -999 else 0.28)
	_draw_ctrl.draw_circle(HOP_CENTER, HOP_R, hop_bg)
	_draw_ctrl.draw_arc(HOP_CENTER, HOP_R, 0.0, TAU, 26, Color(0.70, 0.88, 1.0, 0.76), 1.5)
	if font != null:
		var hop_lbl := "JUMP" if _mode == "miniature" else "HOP"
		_draw_ctrl.draw_string(font, HOP_CENTER + Vector2(-14.0, 4.0), hop_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.94, 0.98, 1.0, 0.95))

	if _mode == "miniature":
		var r_bg := Color(0.86, 0.42, 0.42, 0.58 if _restart_id != -999 else 0.28)
		_draw_ctrl.draw_circle(RESTART_CENTER, RESTART_R, r_bg)
		_draw_ctrl.draw_arc(RESTART_CENTER, RESTART_R, 0.0, TAU, 20, Color(1.0, 0.72, 0.72, 0.75), 1.3)
		if font != null:
			_draw_ctrl.draw_string(font, RESTART_CENTER + Vector2(-9.0, 4.0), "RST", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.92, 0.92, 0.95))
	elif _mode == "room":
		var bag_col := Color(0.14, 0.12, 0.18, 0.82 if _bag_id != -999 else 0.58)
		_draw_ctrl.draw_rect(BAG_RECT, bag_col)
		_draw_ctrl.draw_rect(BAG_RECT, Color(0.76, 0.62, 0.42, 0.85), false, 1.2)
		if font != null:
			_draw_ctrl.draw_string(font, BAG_RECT.position + Vector2(9.0, 13.0), "BAG", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#f5e2ba"))
		if _chase_on:
			var p_col := Color(0.22, 0.08, 0.10, 0.85 if _pause_id != -999 else 0.60)
			_draw_ctrl.draw_rect(PAUSE_RECT, p_col)
			_draw_ctrl.draw_rect(PAUSE_RECT, Color(0.92, 0.48, 0.48, 0.85), false, 1.2)
			if font != null:
				_draw_ctrl.draw_string(font, PAUSE_RECT.position + Vector2(9.0, 13.0), "||", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffd6d6"))
