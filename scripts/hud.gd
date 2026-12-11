class_name GameHUD
extends CanvasLayer

var room: MainRoom

var riddle_panel: PanelContainer
var riddle_title_lbl: Label
var riddle_text_lbl: Label
var toggle_riddle_btn: Button

var balance_box: PanelContainer
var balance_lbl: Label
var balance_bar_ctrl: Control
var _bal_norm: float = 0.0
var _bal_ok: bool = false

var inv_lbl: Label
var prompt_lbl: Label
var toast_lbl: Label
var _toast_timer: float = 0.0

var journal_overlay: PanelContainer
var journal_list: VBoxContainer

var win_overlay: PanelContainer
var win_stats_lbl: Label

var _riddle_collapsed: bool = false

func _ready() -> void:
	layer = 10
	_build_ui()
	_connect_state()
	_refresh_riddle()
	_refresh_inventory()

func bind_room(r: MainRoom) -> void:
	room = r
	room.balance_updated.connect(_on_balance_updated)
	room.prompt_updated.connect(_on_prompt_updated)

func _build_ui() -> void:
	# Top-center compact riddle card
	riddle_panel = _make_panel(Color("1c151ee6"), Color("c99846"), 2)
	riddle_panel.position = Vector2(120, 6)
	riddle_panel.custom_minimum_size = Vector2(400, 40)
	riddle_panel.size = Vector2(400, 44)
	add_child(riddle_panel)

	var r_vbox := VBoxContainer.new()
	r_vbox.add_theme_constant_override("separation", 1)
	riddle_panel.add_child(r_vbox)

	var header := HBoxContainer.new()
	r_vbox.add_child(header)

	riddle_title_lbl = _make_label("", 9, Color("f0c663"))
	riddle_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(riddle_title_lbl)

	toggle_riddle_btn = _make_small_btn("Hide", func():
		_riddle_collapsed = not _riddle_collapsed
		riddle_text_lbl.visible = not _riddle_collapsed
		toggle_riddle_btn.text = "Show" if _riddle_collapsed else "Hide"
		riddle_panel.size.y = 20 if _riddle_collapsed else 44
	)
	header.add_child(toggle_riddle_btn)

	riddle_text_lbl = _make_label("", 9, Color("f4ece0"))
	riddle_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	riddle_text_lbl.custom_minimum_size = Vector2(384, 22)
	r_vbox.add_child(riddle_text_lbl)

	# Top-left small brand & actions
	var left_panel := _make_panel(Color("1c151ed8"), Color("785842"), 1)
	left_panel.position = Vector2(6, 6)
	left_panel.size = Vector2(108, 36)
	add_child(left_panel)

	var l_vbox := VBoxContainer.new()
	l_vbox.add_theme_constant_override("separation", 2)
	left_panel.add_child(l_vbox)
	l_vbox.add_child(_make_label("BUTTERFLY EFFECT", 8, Color("e6b85c")))

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 3)
	l_vbox.add_child(btn_row)
	btn_row.add_child(_make_small_btn("Hint[H]", _on_hint_pressed))
	btn_row.add_child(_make_small_btn("Log[J]", _toggle_journal))
	btn_row.add_child(_make_small_btn("Undo[Z]", _on_undo_pressed))

	# Top-right inventory strip
	var right_panel := _make_panel(Color("1c151ed8"), Color("785842"), 1)
	right_panel.position = Vector2(526, 6)
	right_panel.size = Vector2(108, 36)
	add_child(right_panel)

	var inv_vbox := VBoxContainer.new()
	inv_vbox.add_theme_constant_override("separation", 1)
	right_panel.add_child(inv_vbox)
	inv_lbl = _make_label("", 8, Color("d8e2ec"))
	inv_vbox.add_child(inv_lbl)

	# Balance indicator (shown during Puzzle 1)
	balance_box = _make_panel(Color("1c151ee0"), Color("997a54"), 1)
	balance_box.position = Vector2(220, 54)
	balance_box.size = Vector2(200, 24)
	balance_box.visible = false
	add_child(balance_box)

	var bal_v := VBoxContainer.new()
	bal_v.add_theme_constant_override("separation", 2)
	balance_box.add_child(bal_v)
	balance_lbl = _make_label("Balance", 8, Color("f0e4cc"))
	balance_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bal_v.add_child(balance_lbl)

	balance_bar_ctrl = Control.new()
	balance_bar_ctrl.custom_minimum_size = Vector2(184, 7)
	balance_bar_ctrl.set_script(_make_balance_draw_script())
	balance_bar_ctrl.set_meta("hud", self)
	bal_v.add_child(balance_bar_ctrl)

	# Toast & Interaction prompt near bottom
	toast_lbl = _make_label("", 9, Color("ffd966"))
	toast_lbl.position = Vector2(40, 314)
	toast_lbl.size = Vector2(560, 16)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(toast_lbl)

	prompt_lbl = _make_label("", 9, Color("ffffff"))
	prompt_lbl.position = Vector2(40, 329)
	prompt_lbl.size = Vector2(560, 15)
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(prompt_lbl)

	var controls_lbl := _make_label("A/D: Move  |  Space: Jump  |  E: Interact/Place  |  Q/R: Drop/Turn  |  Z: Undo  |  H: Hint  |  J: Journal  |  F5: Restart", 7, Color("9a8f9e"))
	controls_lbl.position = Vector2(10, 346)
	controls_lbl.size = Vector2(620, 12)
	controls_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(controls_lbl)

	# Clue Journal Modal
	journal_overlay = _make_panel(Color("171119f2"), Color("c99846"), 2)
	journal_overlay.position = Vector2(90, 44)
	journal_overlay.size = Vector2(460, 266)
	journal_overlay.visible = false
	add_child(journal_overlay)

	var j_vbox := VBoxContainer.new()
	j_vbox.add_theme_constant_override("separation", 4)
	journal_overlay.add_child(j_vbox)

	var j_head := HBoxContainer.new()
	j_vbox.add_child(j_head)
	var j_title := _make_label("CLUE JOURNAL — THE ROOM REMEMBERS", 10, Color("f0c663"))
	j_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	j_head.add_child(j_title)
	j_head.add_child(_make_small_btn("Close [J]", _toggle_journal))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(440, 224)
	j_vbox.add_child(scroll)

	journal_list = VBoxContainer.new()
	journal_list.add_theme_constant_override("separation", 5)
	journal_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(journal_list)

	# Win Overlay
	win_overlay = _make_panel(Color("161118f2"), Color("f0c663"), 2)
	win_overlay.position = Vector2(150, 76)
	win_overlay.size = Vector2(340, 196)
	win_overlay.visible = false
	add_child(win_overlay)

	var w_vbox := VBoxContainer.new()
	w_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	w_vbox.add_theme_constant_override("separation", 8)
	win_overlay.add_child(w_vbox)

	var w_title := _make_label("LEVEL COMPLETE", 16, Color("f5cb5c"))
	w_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w_vbox.add_child(w_title)

	var w_sub := _make_label("One small move changed everything.", 10, Color("f4ece0"))
	w_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w_vbox.add_child(w_sub)

	win_stats_lbl = _make_label("", 9, Color("b8c4d4"))
	win_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w_vbox.add_child(win_stats_lbl)

	var play_again := _make_small_btn("Play Again", _on_restart_pressed)
	play_again.custom_minimum_size = Vector2(110, 24)
	play_again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	w_vbox.add_child(play_again)

func _connect_state() -> void:
	GameState.stage_changed.connect(func(_s): _refresh_riddle())
	GameState.inventory_changed.connect(_refresh_inventory)
	GameState.journal_updated.connect(_refresh_journal)
	GameState.status_message.connect(_show_toast)
	GameState.hint_shown.connect(func(txt, tier): _show_toast("Hint " + str(tier) + "/3: " + txt, 6.5))
	GameState.game_completed.connect(_on_game_completed)

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_lbl.text = ""

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("hint"):
		_on_hint_pressed()
	elif event.is_action_pressed("journal"):
		_toggle_journal()
	elif event.is_action_pressed("undo"):
		_on_undo_pressed()
	elif event.is_action_pressed("restart"):
		_on_restart_pressed()

func _refresh_riddle() -> void:
	var data := GameState.get_current_riddle()
	riddle_title_lbl.text = data.get("title", "")
	riddle_text_lbl.text = data.get("riddle", "")
	_refresh_journal()

func _refresh_inventory() -> void:
	var key_str := "YES" if GameState.has_key else "--"
	var mag_str := "YES" if GameState.has_magnet else "--"
	var met_str := str(GameState.metal_collected.size()) + "/3"
	inv_lbl.text = "Key: %s   Mag: %s\nMetal Pieces: %s" % [key_str, mag_str, met_str]

func _refresh_journal() -> void:
	if journal_list == null:
		return
	for ch in journal_list.get_children():
		ch.queue_free()

	for entry in GameState.journal_entries:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 1)
		var status_tag := "[SOLVED] " if entry["solved"] else "[ACTIVE] "
		var title_col := Color("7bed9f") if entry["solved"] else Color("f0c663")
		box.add_child(_make_label(status_tag + entry["title"], 9, title_col))
		var r_lbl := _make_label("Riddle: " + entry["riddle"], 8, Color("e8dfd1"))
		r_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(r_lbl)
		if entry["solved"] and not String(entry["consequence"]).is_empty():
			var c_lbl := _make_label("Consequence: " + entry["consequence"], 8, Color("9ec5e8"))
			c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(c_lbl)
		journal_list.add_child(box)

func _on_balance_updated(torque: float, norm: float, is_balanced: bool) -> void:
	var show_bal := GameState.stone_fell and not GameState.room_balanced
	balance_box.visible = show_bal
	if not show_bal:
		return
	_bal_norm = norm
	_bal_ok = is_balanced
	if is_balanced:
		balance_lbl.text = "BALANCED! Hold steady..."
		balance_lbl.add_theme_color_override("font_color", Color("7bed9f"))
	elif torque < 0.0:
		balance_lbl.text = "Tilted LEFT  (Move weight Right)"
		balance_lbl.add_theme_color_override("font_color", Color("f7d794"))
	else:
		balance_lbl.text = "Tilted RIGHT (Move weight Left)"
		balance_lbl.add_theme_color_override("font_color", Color("f7d794"))
	balance_bar_ctrl.queue_redraw()

func _on_prompt_updated(txt: String) -> void:
	prompt_lbl.text = txt

func _show_toast(msg: String, dur: float = 4.2) -> void:
	toast_lbl.text = msg
	_toast_timer = dur

func _on_hint_pressed() -> void:
	GameState.request_next_hint()
	SoundManager.play("riddle", -11.0)

func _toggle_journal() -> void:
	journal_overlay.visible = not journal_overlay.visible
	if journal_overlay.visible:
		_refresh_journal()

func _on_undo_pressed() -> void:
	if room != null:
		room.undo_last_move()

func _on_restart_pressed() -> void:
	GameState.reset_all()
	get_tree().reload_current_scene()

func _on_game_completed() -> void:
	var secs := int(GameState.elapsed_time)
	var mins := secs / 60
	var rem := secs % 60
	win_stats_lbl.text = "Time: %02d:%02d   |   Moves: %d   |   Hints Used: %d" % [mins, rem, GameState.moves_count, GameState.hints_used]
	win_overlay.visible = true

func _make_panel(bg: Color, border: Color, bw: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_content_margin_all(4)
	p.add_theme_stylebox_override("panel", sb)
	return p

func _make_label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l

func _make_small_btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 8)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("3a2b38")
	sb.border_color = Color("997a54")
	sb.set_border_width_all(1)
	sb.set_content_margin_all(2)
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color("543f52")
	b.add_theme_stylebox_override("hover", sbh)
	b.pressed.connect(cb)
	return b

func _make_balance_draw_script() -> GDScript:
	var s := GDScript.new()
	s.source_code = """extends Control
func _draw():
	var h = get_meta("hud")
	var w = size.x
	draw_rect(Rect2(0, 2, w, 3), Color("3c303d"))
	# Center tolerance zone
	var mid = w * 0.5
	draw_rect(Rect2(mid - 14, 1, 28, 5), Color("55e68b") if h._bal_ok else Color("5c6b57"))
	# Needle
	var nx = clampf(mid + h._bal_norm * (mid - 4.0), 3.0, w - 3.0)
	draw_rect(Rect2(nx - 2, 0, 4, 7), Color("ffd966"))
"""
	s.reload()
	return s
