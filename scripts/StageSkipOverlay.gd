class_name StageSkipOverlay
extends CanvasLayer

## Global stage-jump menu (Tab / F9) so playtesters can warp directly to any part of the game.

const STAGES: Array[Dictionary] = [
	{"id": "intro", "label": "0. Intro Cutscene (Restart)", "hint": "Play full Intro from start"},
	{"id": "attic", "label": "1. Attic (Dark / Broom / Chit)", "hint": "Upside-down Attic start"},
	{"id": "living_fire", "label": "2. Living Room (Fireplace)", "hint": "Upside-down Living + Torch"},
	{"id": "lamp_seesaw", "label": "3. Lamp Seesaw Puzzle", "hint": "Flipped Bedroom by Table Lamp"},
	{"id": "miniature_double", "label": "4. Miniature Double Scene", "hint": "Gravity restored by Showcase"},
	{"id": "living_box", "label": "5. Cupboard Box + Cart", "hint": "On Cart beneath Box in Living"},
	{"id": "kitchen_sink", "label": "6. Kitchen Sink & Valves", "hint": "Leak active at Kitchen Sink"},
	{"id": "spot_diff", "label": "7. Spot the Difference", "hint": "Notice Board in Bedroom"},
	{"id": "kitchen_cloth", "label": "8. Kitchen Cloth & Code", "hint": "Hidden 7392 note under cloth"},
	{"id": "suitcase", "label": "9. Suitcase Lock (7392)", "hint": "Unlock Suitcase in Bedroom"},
	{"id": "merge_dc", "label": "10. Merge Dreamcatcher", "hint": "Combine Tassel + Dreamcatcher"},
	{"id": "hide_seek", "label": "11. Hide & Seek (Blackout)", "hint": "Trigger Hide & Seek sequence"},
	{"id": "after_hs_dream", "label": "12. Crash + Hang Dreamcatcher", "hint": "Post Hide&Seek Bedroom crash"},
	{"id": "drawer_key", "label": "13. Drawer & Shining Key", "hint": "Open drawer + pickup key"},
	{"id": "chase_bedroom", "label": "14. Final Chase (Bedroom)", "hint": "Start Chase + chase.ogg"},
	{"id": "chase_kitchen", "label": "15. Final Chase (Kitchen Door)", "hint": "Escape lock + chase.ogg"},
]

var _toggle_btn: Button
var _backdrop: ColorRect
var _panel: PanelContainer
var _status_lbl: Label
var _stage_buttons: Array[Button] = []
var _menu_open: bool = false
var _saved_paused: bool = false
var _btn_pulse_t: float = 0.0


func _ready() -> void:
	name = "StageSkipOverlay"
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _process(delta: float) -> void:
	_btn_pulse_t += minf(delta, 0.05)
	if _toggle_btn == null or not is_instance_valid(_toggle_btn):
		return
	var tree := get_tree()
	var is_intro := tree != null and tree.current_scene != null and tree.current_scene is IntroSequence
	_toggle_btn.position = Vector2(422.0, 8.0) if is_intro else Vector2(506.0, 6.0)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_TAB or kev.keycode == KEY_F9:
			var focus := get_viewport().gui_get_focus_owner() if get_viewport() != null else null
			if focus is LineEdit or focus is TextEdit:
				return
			set_menu_open(not _menu_open)
			if get_viewport() != null:
				get_viewport().set_input_as_handled()
			return
		if _menu_open and kev.keycode == KEY_ESCAPE:
			set_menu_open(false)
			if get_viewport() != null:
				get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_toggle_btn = Button.new()
	_toggle_btn.name = "StageSkipToggleBtn"
	_toggle_btn.text = "[Tab] Stages"
	_toggle_btn.position = Vector2(506.0, 6.0)
	_toggle_btn.size = Vector2(82.0, 18.0)
	_toggle_btn.focus_mode = Control.FOCUS_NONE
	_toggle_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_toggle_btn.add_theme_font_size_override("font_size", 8)
	var tb_norm := StyleBoxFlat.new()
	tb_norm.bg_color = Color(0.08, 0.07, 0.12, 0.84)
	tb_norm.border_color = Color(0.62, 0.50, 0.34, 0.90)
	tb_norm.set_border_width_all(1)
	tb_norm.set_corner_radius_all(4)
	_toggle_btn.add_theme_stylebox_override("normal", tb_norm)
	var tb_hover := tb_norm.duplicate() as StyleBoxFlat
	tb_hover.bg_color = Color(0.16, 0.13, 0.22, 0.95)
	tb_hover.border_color = Color(0.95, 0.80, 0.48, 1.0)
	_toggle_btn.add_theme_stylebox_override("hover", tb_hover)
	_toggle_btn.add_theme_color_override("font_color", Color("#f2dfae"))
	_toggle_btn.pressed.connect(func() -> void:
		set_menu_open(not _menu_open)
	)
	add_child(_toggle_btn)

	_backdrop = ColorRect.new()
	_backdrop.name = "StageSkipBackdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.02, 0.02, 0.05, 0.72)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.visible = false
	_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			set_menu_open(false)
	)
	add_child(_backdrop)

	_panel = PanelContainer.new()
	_panel.name = "StageSkipPanel"
	_panel.position = Vector2(22.0, 22.0)
	_panel.size = Vector2(596.0, 316.0)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.visible = false
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.07, 0.06, 0.10, 0.97)
	ps.border_color = Color(0.76, 0.60, 0.36, 1.0)
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(6)
	ps.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", ps)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	vbox.add_child(header)

	var title := Label.new()
	title.text = "Stage Jump / Playtest Menu"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color("#f8deb0"))
	header.add_child(title)

	_status_lbl = Label.new()
	_status_lbl.text = ""
	_status_lbl.add_theme_font_size_override("font_size", 8)
	_status_lbl.add_theme_color_override("font_color", Color("#9ec4dc"))
	header.add_child(_status_lbl)

	var close_btn := Button.new()
	close_btn.text = "Close [Tab / Esc]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.add_theme_font_size_override("font_size", 8)
	close_btn.pressed.connect(func() -> void:
		set_menu_open(false)
	)
	header.add_child(close_btn)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	vbox.add_child(grid)

	var b_norm := StyleBoxFlat.new()
	b_norm.bg_color = Color(0.12, 0.11, 0.18, 0.95)
	b_norm.border_color = Color(0.42, 0.36, 0.48, 0.9)
	b_norm.set_border_width_all(1)
	b_norm.set_corner_radius_all(4)
	b_norm.content_margin_left = 7
	b_norm.content_margin_right = 7
	b_norm.content_margin_top = 3
	b_norm.content_margin_bottom = 3

	var b_hov := b_norm.duplicate() as StyleBoxFlat
	b_hov.bg_color = Color(0.22, 0.18, 0.30, 1.0)
	b_hov.border_color = Color(0.95, 0.78, 0.44, 1.0)

	_stage_buttons.clear()
	for idx in range(STAGES.size()):
		# Pair left column (0..7) with right column (8..15) visually row-by-row
		var row := idx >> 1
		var col := idx & 1
		var stage_idx := row + col * 8
		var st: Dictionary = STAGES[stage_idx]
		var btn := Button.new()
		btn.text = String(st["label"])
		btn.tooltip_text = String(st["hint"])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(276.0, 24.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 9)
		btn.add_theme_stylebox_override("normal", b_norm)
		btn.add_theme_stylebox_override("hover", b_hov)
		btn.add_theme_color_override("font_color", Color("#f2ece0"))
		btn.pressed.connect(jump_to_stage.bind(String(st["id"])))
		grid.add_child(btn)
		_stage_buttons.append(btn)

	var footer := Label.new()
	footer.text = "Quick Keys: Tab / F9 = Menu | 1-4 Rooms | G Flip Gravity | B Bedroom Chase | L Kitchen Chase"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 8)
	footer.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68, 0.85))
	vbox.add_child(footer)


func set_menu_open(open: bool) -> void:
	if _menu_open == open:
		return
	_menu_open = open
	if _backdrop != null:
		_backdrop.visible = open
	if _panel != null:
		_panel.visible = open
	var tree := get_tree()
	if open:
		if tree != null:
			_saved_paused = tree.paused
			tree.paused = true
		var gs := get_parent()
		if gs != null and _status_lbl != null:
			_status_lbl.text = "Room: %s | Step: %d" % [String(gs.get("current_room")), int(gs.get("story_step"))]
	else:
		if tree != null:
			tree.paused = _saved_paused


func jump_to_stage(stage_id: String) -> void:
	var gs := get_parent()
	var tree := get_tree()
	if gs == null or tree == null:
		return

	_menu_open = false
	_saved_paused = false
	if _backdrop != null:
		_backdrop.visible = false
	if _panel != null:
		_panel.visible = false
	tree.paused = false

	var flk := get_node_or_null("/root/FlickerManager")
	if flk != null and flk.has_method("stop_flicker"):
		flk.call("stop_flicker", 0.0)

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("stop_all_audio_for_ending"):
		am.call("stop_all_audio_for_ending")

	var hs_existing := tree.root.get_node_or_null("HideAndSeekController") as HideAndSeekController if tree.root != null else null
	if hs_existing != null:
		hs_existing.force_reset_for_stage_skip(false)

	var fc_existing := tree.root.get_node_or_null("FinalChaseController") as FinalChaseController if tree.root != null else null
	if fc_existing != null and fc_existing.has_method("force_reset_for_stage_skip"):
		fc_existing.call("force_reset_for_stage_skip")

	if am != null and am.has_method("PlaySFX"):
		am.call("PlaySFX", "ui", "interact")

	gs.call("reset_all_for_replay")

	match stage_id:
		"intro":
			tree.change_scene_to_file("res://scenes/IntroSequence.tscn")
		"attic":
			gs.call("set_objective", "Find a way to light the dark attic.")
			gs.call("change_room", "attic", "")
		"living_fire":
			gs.set("torch_collected", true)
			gs.call("add_item", "torch_unlit")
			gs.call("set_held_item", "torch_unlit")
			gs.call("set_objective", "Light the torch using the fireplace.")
			gs.call("change_room", "living", "")
		"lamp_seesaw":
			gs.set("torch_collected", true)
			gs.set("torch_lit", true)
			gs.set("torch_placed_in_holder", true)
			gs.set("broom_collected", true)
			gs.set("dust_cleared", true)
			gs.set("chit_collected", true)
			gs.call("add_item", "chit_riddle")
			gs.call("set_held_item", "chit_riddle")
			gs.call("set_story_step", 2)
			gs.call("set_objective", "Inspect the Bedroom Table Lamp to balance gravity.")
			gs.call("change_room", "bedroom", "at_lamp")
		"miniature_double":
			gs.set("torch_collected", true)
			gs.set("torch_lit", true)
			gs.set("torch_placed_in_holder", true)
			gs.set("broom_collected", true)
			gs.set("dust_cleared", true)
			gs.set("chit_collected", true)
			gs.set("lamp_puzzle_solved", true)
			gs.set("miniature_double_seen", false)
			gs.call("set_story_step", 4)
			gs.call("set_objective", "Inspect the miniature showcase in the bedroom.")
			gs.call("change_room", "bedroom", "at_showcase")
		"living_box":
			gs.set("lamp_puzzle_solved", true)
			gs.set("miniature_double_seen", true)
			gs.set("cart_placed", true)
			gs.set("box_collected", false)
			gs.call("set_story_step", 4)
			gs.call("set_objective", "Open the locked box on top of the cupboard.")
			gs.call("change_room", "living", "at_box")
		"kitchen_sink":
			gs.set("lamp_puzzle_solved", true)
			gs.set("miniature_double_seen", true)
			gs.set("cart_placed", true)
			gs.set("box_collected", true)
			gs.set("warning_read", true)
			gs.set("cutscene_warning_played", true)
			gs.set("sink_leak_active", true)
			gs.call("set_story_step", 5)
			gs.call("set_objective", "Check the kitchen. Something is leaking.")
			if am != null and am.has_method("PlayMusic"):
				am.call("PlayMusic", "unsettling")
			gs.call("change_room", "kitchen", "at_sink")
		"spot_diff":
			gs.set("lamp_puzzle_solved", true)
			gs.set("miniature_double_seen", true)
			gs.set("sink_fixed", true)
			gs.set("sink_puzzle_solved", true)
			gs.set("wet_note_found", true)
			gs.call("add_item", "wet_note")
			gs.call("set_held_item", "wet_note")
			gs.call("set_story_step", 6)
			gs.call("set_objective", "Find the picture wall in the bedroom.")
			if am != null and am.has_method("PlayMusic"):
				am.call("PlayMusic", "unsettling")
			gs.call("change_room", "bedroom", "at_board")
		"kitchen_cloth":
			gs.set("lamp_puzzle_solved", true)
			gs.set("miniature_double_seen", true)
			gs.set("sink_fixed", true)
			gs.set("sink_puzzle_solved", true)
			gs.set("wet_note_found", true)
			gs.set("board_solved", true)
			gs.set("dreamcatcher_collected", true)
			gs.call("add_item", "dreamcatcher_broken")
			gs.call("set_held_item", "dreamcatcher_broken")
			gs.call("set_story_step", 7)
			gs.call("set_objective", "Something is missing from the dreamcatcher. Search the house.")
			if am != null and am.has_method("PlayMusic"):
				am.call("PlayMusic", "unsettling")
			gs.call("change_room", "kitchen", "at_cloth")
		"suitcase":
			gs.set("lamp_puzzle_solved", true)
			gs.set("miniature_double_seen", true)
			gs.set("sink_fixed", true)
			gs.set("sink_puzzle_solved", true)
			gs.set("wet_note_found", true)
			gs.set("board_solved", true)
			gs.set("dreamcatcher_collected", true)
			gs.set("cloth_pulled", true)
			gs.set("code_paper_found", true)
			gs.call("add_item", "dreamcatcher_broken")
			gs.call("add_item", "code_paper")
			gs.call("set_held_item", "code_paper")
			gs.call("set_story_step", 8)
			gs.call("set_objective", "Open the suitcase in the bedroom.")
			if am != null and am.has_method("PlayMusic"):
				am.call("PlayMusic", "unsettling")
			gs.call("change_room", "bedroom", "at_suitcase")
		"merge_dc":
			gs.set("lamp_puzzle_solved", true)
			gs.set("miniature_double_seen", true)
			gs.set("sink_fixed", true)
			gs.set("sink_puzzle_solved", true)
			gs.set("wet_note_found", true)
			gs.set("board_solved", true)
			gs.set("dreamcatcher_collected", true)
			gs.set("cloth_pulled", true)
			gs.set("code_paper_found", true)
			gs.set("suitcase_unlocked", true)
			gs.set("tassel_collected", true)
			gs.call("add_item", "dreamcatcher_broken")
			gs.call("add_item", "tassel")
			gs.call("set_held_item", "tassel")
			gs.call("set_story_step", 8)
			gs.call("set_objective", "Open Bag [B] and join the Tassel with Mom's Dreamcatcher!")
			if am != null and am.has_method("PlayMusic"):
				am.call("PlayMusic", "unsettling")
			gs.call("change_room", "bedroom", "at_merge")
		"hide_seek":
			var hs_start := HideAndSeekController.get_or_create(tree)
			gs.set("lamp_puzzle_solved", true)
			gs.set("miniature_double_seen", true)
			gs.set("sink_fixed", true)
			gs.set("sink_puzzle_solved", true)
			gs.set("wet_note_found", true)
			gs.set("board_solved", true)
			gs.set("dreamcatcher_collected", true)
			gs.set("cloth_pulled", true)
			gs.set("code_paper_found", true)
			gs.set("suitcase_unlocked", true)
			gs.set("tassel_collected", true)
			gs.set("dreamcatcher_restored", true)
			gs.call("add_item", "dreamcatcher_restored")
			gs.call("set_held_item", "dreamcatcher_restored")
			gs.call("set_story_step", 8)
			if am != null and am.has_method("PlayMusic"):
				am.call("PlayMusic", "unsettling")
			gs.call("change_room", "bedroom", "after_hide_seek")
			if hs_start != null:
				hs_start.call_deferred("start_sequence", true)
		"after_hs_dream":
			if hs_existing != null:
				hs_existing.force_reset_for_stage_skip(true)
			gs.set("lamp_puzzle_solved", true)
			gs.set("miniature_double_seen", true)
			gs.set("sink_fixed", true)
			gs.set("sink_puzzle_solved", true)
			gs.set("wet_note_found", true)
			gs.set("board_solved", true)
			gs.set("dreamcatcher_collected", true)
			gs.set("cloth_pulled", true)
			gs.set("code_paper_found", true)
			gs.set("suitcase_unlocked", true)
			gs.set("tassel_collected", true)
			gs.set("dreamcatcher_restored", true)
			gs.set("hide_seek_started", true)
			gs.set("hide_seek_done", true)
			gs.call("add_item", "dreamcatcher_restored")
			gs.call("set_held_item", "dreamcatcher_restored")
			gs.call("set_story_step", 10)
			if am != null and am.has_method("set"):
				am.set("_tension_mode", true)
			if am != null and am.has_method("PlayMusic"):
				am.call("PlayMusic", "tension")
			gs.call("change_room", "bedroom", "after_hide_seek")
		"drawer_key":
			if hs_existing != null:
				hs_existing.force_reset_for_stage_skip(true)
			gs.set("lamp_puzzle_solved", true)
			gs.set("miniature_double_seen", true)
			gs.set("sink_fixed", true)
			gs.set("sink_puzzle_solved", true)
			gs.set("wet_note_found", true)
			gs.set("board_solved", true)
			gs.set("dreamcatcher_collected", true)
			gs.set("cloth_pulled", true)
			gs.set("code_paper_found", true)
			gs.set("suitcase_unlocked", true)
			gs.set("tassel_collected", true)
			gs.set("dreamcatcher_restored", true)
			gs.set("dreamcatcher_hung", true)
			gs.set("hide_seek_started", true)
			gs.set("hide_seek_done", true)
			gs.call("set_story_step", 10)
			gs.call("set_objective", "Search the drawer.")
			if am != null and am.has_method("set"):
				am.set("_tension_mode", true)
			if am != null and am.has_method("PlayMusic"):
				am.call("PlayMusic", "tension")
			gs.call("change_room", "bedroom", "at_drawer")
		"chase_bedroom":
			if hs_existing != null:
				hs_existing.force_reset_for_stage_skip(true)
			var fc_b := FinalChaseController.get_or_create(tree)
			if fc_b != null and fc_b.has_method("trigger_debug_b_chase"):
				fc_b.call("trigger_debug_b_chase")
		"chase_kitchen":
			if hs_existing != null:
				hs_existing.force_reset_for_stage_skip(true)
			var fc_k := FinalChaseController.get_or_create(tree)
			if fc_k != null and fc_k.has_method("trigger_debug_l_last_escape"):
				fc_k.call("trigger_debug_l_last_escape")
