class_name TaskOverlay
extends CanvasLayer

signal task_finished(task_id: String, completed: bool)

var root_panel: PanelContainer
var title_lbl: Label
var subtitle_lbl: Label
var feedback_lbl: Label
var body_holder: Control
var close_btn: Button

var active_task_id: String = ""

# Task 1: Sink valves
var valve_angles: Array[float] = [1.8, 3.6, 5.1]
var valve_speeds: Array[float] = [2.6, -3.1, 3.5]
var valve_locked: Array[bool] = [false, false, false]
var valve_draw_ctrl: Control

# Task 2: Diary
var diary_page: int = 0

# Task 3: Notice board spot-the-difference
var diff_spots: Array[Rect2] = [
	Rect2(34, 48, 28, 28),  # 1. Missing flower / extra sun ray
	Rect2(96, 22, 30, 28),  # 2. Shifted window / clock
	Rect2(72, 74, 34, 34),  # 3. Silhouette inside miniature!
]
var diff_found: Array[bool] = [false, false, false]
var spot_draw_ctrl: Control

# Task 4: Dining cloth
var cloth_lifted: bool = false

# Task 5: Suitcase keypad
var entered_code: String = ""
var suitcase_unlocked: bool = false

# Task 6: Drawer search
var drawer_moved: Array[bool] = [false, false]

func _ready() -> void:
	layer = 20
	visible = false
	_build_frame()

func _build_frame() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.07, 0.68)
	dim.size = Vector2(640, 360)
	add_child(dim)

	root_panel = PanelContainer.new()
	root_panel.position = Vector2(110, 34)
	root_panel.size = Vector2(420, 276)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1f1924")
	sb.border_color = Color("d4a450")
	sb.set_border_width_all(3)
	sb.set_content_margin_all(10)
	root_panel.add_theme_stylebox_override("panel", sb)
	add_child(root_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	root_panel.add_child(vbox)

	var head := HBoxContainer.new()
	vbox.add_child(head)
	title_lbl = _lbl("TASK", 12, Color("f5cb5c"))
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_lbl)

	close_btn = _btn("X", func(): close_task(false))
	close_btn.custom_minimum_size = Vector2(22, 20)
	head.add_child(close_btn)

	subtitle_lbl = _lbl("", 9, Color("e8dfd1"))
	subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(subtitle_lbl)

	body_holder = Control.new()
	body_holder.custom_minimum_size = Vector2(394, 178)
	body_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(body_holder)

	feedback_lbl = _lbl("", 10, Color("7bed9f"))
	feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(feedback_lbl)

func open_task(task_id: String) -> void:
	active_task_id = task_id
	visible = true
	GameState.is_modal_open = true
	feedback_lbl.text = ""
	_clear_body()

	match task_id:
		"sink":
			_setup_sink_task()
		"diary":
			_setup_diary_task()
		"notice_board":
			_setup_notice_board_task()
		"dining_cloth":
			_setup_dining_cloth_task()
		"suitcase":
			_setup_suitcase_task()
		"drawer":
			_setup_drawer_task()

func close_task(completed: bool) -> void:
	var finished_id := active_task_id
	active_task_id = ""
	visible = false
	GameState.is_modal_open = false
	_clear_body()
	task_finished.emit(finished_id, completed)

func _clear_body() -> void:
	for ch in body_holder.get_children():
		ch.queue_free()
	valve_draw_ctrl = null
	spot_draw_ctrl = null

func _process(delta: float) -> void:
	if not visible or active_task_id != "sink":
		return
	for i in range(3):
		if not valve_locked[i]:
			valve_angles[i] = wrapf(valve_angles[i] + valve_speeds[i] * delta, 0.0, TAU)
	if valve_draw_ctrl != null:
		valve_draw_ctrl.queue_redraw()

# ==========================
# 1. LEAKING SINK (3 VALVES)
# ==========================
func _setup_sink_task() -> void:
	title_lbl.text = "KITCHEN SINK — FIX THE LEAK"
	subtitle_lbl.text = "Stop each rotating valve indicator inside the GREEN zone at the top."
	valve_angles = [1.8, 3.6, 5.1]
	valve_locked = [false, false, false]

	valve_draw_ctrl = Control.new()
	valve_draw_ctrl.size = Vector2(394, 130)
	valve_draw_ctrl.set_script(_make_valve_draw_script())
	valve_draw_ctrl.set_meta("overlay", self)
	body_holder.add_child(valve_draw_ctrl)

	var hbox := HBoxContainer.new()
	hbox.position = Vector2(24, 136)
	hbox.size = Vector2(346, 32)
	hbox.add_theme_constant_override("separation", 28)
	body_holder.add_child(hbox)

	for i in range(3):
		var b := _btn("STOP VALVE " + str(i + 1), func(): stop_valve(i))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(b)

func stop_valve(idx: int) -> void:
	if valve_locked[idx]:
		return
	# Target is top (-PI/2 => 3*PI/2 = 4.712)
	var diff := absf(angle_difference(valve_angles[idx], -PI * 0.5))
	if diff <= 0.52:
		valve_locked[idx] = true
		valve_angles[idx] = -PI * 0.5
		SoundManager.play_sfx("click")
		feedback_lbl.add_theme_color_override("font_color", Color("7bed9f"))
		feedback_lbl.text = "Valve %d sealed!" % (idx + 1)
		if valve_locked[0] and valve_locked[1] and valve_locked[2]:
			feedback_lbl.text = "Leak Fixed!"
			SoundManager.play_sfx("success")
			await get_tree().create_timer(0.65).timeout
			if active_task_id == "sink":
				close_task(true)
	else:
		SoundManager.play_sfx("tap_drip")
		feedback_lbl.add_theme_color_override("font_color", Color("ff7675"))
		feedback_lbl.text = "Missed! Wait for the green zone and retry."

# ==========================
# 2. MOM'S STUFF & DIARY
# ==========================
func _setup_diary_task() -> void:
	title_lbl.text = "STORAGE BOX — 'MOM'S STUFF'"
	diary_page = 0
	_render_diary_page()

func _render_diary_page() -> void:
	_clear_body()
	if diary_page == 0:
		subtitle_lbl.text = "Inside the dusty box lies an old diary with a tucked-in photograph..."
		var photo := Control.new()
		photo.size = Vector2(394, 136)
		photo.set_script(_make_mom_photo_script())
		body_holder.add_child(photo)

		var next_btn := _btn("Turn Page ->", func():
			diary_page = 1
			SoundManager.play_sfx("paper")
			_render_diary_page()
		)
		next_btn.position = Vector2(140, 144)
		next_btn.size = Vector2(114, 26)
		body_holder.add_child(next_btn)
	else:
		subtitle_lbl.text = "Mother's Diary — Final Entry:"
		var page := PanelContainer.new()
		page.position = Vector2(30, 10)
		page.size = Vector2(334, 122)
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color("f0e2c8")
		psb.border_color = Color("8a6845")
		psb.set_border_width_all(2)
		psb.set_content_margin_all(12)
		page.add_theme_stylebox_override("panel", psb)
		body_holder.add_child(page)

		var txt := _lbl("\"I thought it only mimicked me.\n\nIt doesn't copy you forever.\nEventually, it takes your place.\"", 11, Color("3b2226"))
		txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		page.add_child(txt)

		var done_btn := _btn("Close Diary", func():
			SoundManager.play_sfx("paper")
			close_task(true)
		)
		done_btn.position = Vector2(140, 144)
		done_btn.size = Vector2(114, 26)
		body_holder.add_child(done_btn)

# ==========================
# 3. NOTICE BOARD SPOT-THE-DIFF
# ==========================
func _setup_notice_board_task() -> void:
	title_lbl.text = "BEDROOM NOTICE BOARD — FAMILY PHOTOGRAPH"
	subtitle_lbl.text = "Use the Red Marker: click the 3 differences on the RIGHT photo (0/3)."
	diff_found = [false, false, false]

	spot_draw_ctrl = Control.new()
	spot_draw_ctrl.position = Vector2(22, 4)
	spot_draw_ctrl.size = Vector2(350, 166)
	spot_draw_ctrl.set_script(_make_spot_diff_script())
	spot_draw_ctrl.set_meta("overlay", self)
	spot_draw_ctrl.gui_input.connect(_on_spot_input)
	body_holder.add_child(spot_draw_ctrl)

func _on_spot_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Right photo starts at local x = 186
		var local_p: Vector2 = event.position - Vector2(186, 8)
		if local_p.x < 0 or local_p.y < 0:
			return
		var hit := false
		for i in range(diff_spots.size()):
			if not diff_found[i] and diff_spots[i].has_point(local_p):
				mark_difference(i)
				hit = true
				break
		if not hit:
			SoundManager.play_sfx("error", -12.0)
			feedback_lbl.add_theme_color_override("font_color", Color("ff7675"))
			feedback_lbl.text = "Look closer at the right-side photo!"

func mark_difference(idx: int) -> void:
	if diff_found[idx]:
		return
	diff_found[idx] = true
	SoundManager.play_sfx("click")
	if spot_draw_ctrl != null:
		spot_draw_ctrl.queue_redraw()
	var count := 0
	for f in diff_found:
		if f:
			count += 1
	subtitle_lbl.text = "Use the Red Marker: click the 3 differences on the RIGHT photo (%d/3)." % count
	feedback_lbl.add_theme_color_override("font_color", Color("7bed9f"))
	feedback_lbl.text = "Difference %d circled!" % count
	if count == 3:
		feedback_lbl.text = "All 3 differences found! Found Mother's Incomplete Dreamcatcher!"
		SoundManager.play_sfx("success")
		await get_tree().create_timer(0.75).timeout
		if active_task_id == "notice_board":
			close_task(true)

# ==========================
# 4. KITCHEN DINING CLOTH
# ==========================
func _setup_dining_cloth_task() -> void:
	title_lbl.text = "KITCHEN COUNTER — DINING CLOTH"
	cloth_lifted = false
	_render_dining_cloth()

func _render_dining_cloth() -> void:
	_clear_body()
	if not cloth_lifted:
		subtitle_lbl.text = "Something papery crinkles underneath the checkered dining cloth."
		var lift_action := func():
			cloth_lifted = true
			SoundManager.play_sfx("paper")
			_render_dining_cloth()

		var cloth_tex := TextureRect.new()
		cloth_tex.texture = PixelArt.get_tex("ui_dining_cloth")
		cloth_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cloth_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cloth_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cloth_tex.position = Vector2(97, 8)
		cloth_tex.size = Vector2(200, 120)
		cloth_tex.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cloth_tex.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				lift_action.call()
		)
		body_holder.add_child(cloth_tex)

		var cloth_btn := _btn("Lift Dining Cloth", lift_action)
		cloth_btn.position = Vector2(105, 136)
		cloth_btn.size = Vector2(184, 30)
		body_holder.add_child(cloth_btn)
	else:
		subtitle_lbl.text = "A folded note was hidden beneath the cloth!"
		var lifted_tex := TextureRect.new()
		lifted_tex.texture = PixelArt.get_tex("ui_dining_cloth_lifted")
		lifted_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lifted_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lifted_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lifted_tex.position = Vector2(24, 16)
		lifted_tex.size = Vector2(150, 98)
		body_holder.add_child(lifted_tex)

		var note_tex := TextureRect.new()
		note_tex.texture = PixelArt.get_tex("ui_code_paper")
		note_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		note_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		note_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		note_tex.position = Vector2(198, 12)
		note_tex.size = Vector2(160, 106)
		body_holder.add_child(note_tex)

		var lbl := _lbl("CODE:\n" + GameState.SUITCASE_CODE, 15, Color("382124"))
		lbl.position = Vector2(198, 36)
		lbl.size = Vector2(160, 58)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body_holder.add_child(lbl)

		var take := _btn("Take Folded Code Paper", func():
			SoundManager.play_sfx("success")
			close_task(true)
		)
		take.position = Vector2(105, 134)
		take.size = Vector2(184, 30)
		body_holder.add_child(take)

# ==========================
# 5. LIVING ROOM SUITCASE
# ==========================
func _setup_suitcase_task() -> void:
	title_lbl.text = "LIVING ROOM SUITCASE — COMBINATION LOCK"
	entered_code = ""
	suitcase_unlocked = false
	_render_suitcase()

func _render_suitcase() -> void:
	_clear_body()
	if not suitcase_unlocked:
		var note_hint := "  (Inventory Note: " + GameState.SUITCASE_CODE + ")" if GameState.has_item("code_paper") else "  (You need a 4-digit code)"
		subtitle_lbl.text = "Enter the 4-digit combination." + note_hint

		var disp := _lbl(entered_code.rpad(4, "_"), 18, Color("7bed9f"))
		disp.position = Vector2(20, 4)
		disp.size = Vector2(140, 30)
		disp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body_holder.add_child(disp)

		var lock_tex := TextureRect.new()
		lock_tex.texture = PixelArt.get_tex("ui_suitcase_lock")
		lock_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lock_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_tex.position = Vector2(28, 38)
		lock_tex.size = Vector2(124, 106)
		body_holder.add_child(lock_tex)

		var grid := GridContainer.new()
		grid.columns = 3
		grid.position = Vector2(190, 6)
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		body_holder.add_child(grid)

		for d in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "CLR", "0", "OK"]:
			var b := _btn(d, func(): _press_keypad(d))
			b.custom_minimum_size = Vector2(46, 28)
			grid.add_child(b)
	else:
		subtitle_lbl.text = "The suitcase clicked open! Inside rests a woven crimson tassel."
		var open_tex := TextureRect.new()
		open_tex.texture = PixelArt.get_tex("ui_suitcase_open")
		open_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		open_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		open_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		open_tex.position = Vector2(28, 10)
		open_tex.size = Vector2(168, 114)
		body_holder.add_child(open_tex)

		var tassel_tex := TextureRect.new()
		tassel_tex.texture = PixelArt.get_tex("ui_missing_tassel")
		tassel_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tassel_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tassel_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tassel_tex.position = Vector2(226, 12)
		tassel_tex.size = Vector2(110, 110)
		body_holder.add_child(tassel_tex)

		var take := _btn("Collect Missing Tassel", func():
			SoundManager.play_sfx("success")
			close_task(true)
		)
		take.position = Vector2(105, 132)
		take.size = Vector2(184, 34)
		body_holder.add_child(take)

func _press_keypad(key_str: String) -> void:
	SoundManager.play_sfx("click")
	if key_str == "CLR":
		entered_code = ""
		_render_suitcase()
	elif key_str == "OK":
		submit_suitcase_code(entered_code)
	else:
		if entered_code.length() < 4:
			entered_code += key_str
			_render_suitcase()

func submit_suitcase_code(code_str: String) -> void:
	if code_str == GameState.SUITCASE_CODE:
		suitcase_unlocked = true
		feedback_lbl.add_theme_color_override("font_color", Color("7bed9f"))
		feedback_lbl.text = "Suitcase unlocked!"
		SoundManager.play_sfx("chime")
		_render_suitcase()
	else:
		entered_code = ""
		feedback_lbl.add_theme_color_override("font_color", Color("ff7675"))
		feedback_lbl.text = "Incorrect combination."
		SoundManager.play_sfx("error")
		_render_suitcase()

# ==========================
# 6. BEDROOM DRAWER SEARCH
# ==========================
func _setup_drawer_task() -> void:
	title_lbl.text = "BEDROOM DRAWER — SEARCH INSIDE"
	subtitle_lbl.text = "Push aside the items inside the drawer to see what is buried."
	drawer_moved = [false, false]
	_render_drawer()

func _render_drawer() -> void:
	_clear_body()
	if not drawer_moved[0] or not drawer_moved[1]:
		if not drawer_moved[0]:
			var b1 := _btn("Move Old Scarf", func():
				drawer_moved[0] = true
				SoundManager.play_sfx("paper")
				_render_drawer()
			)
			b1.position = Vector2(45, 36)
			b1.size = Vector2(140, 82)
			body_holder.add_child(b1)
		if not drawer_moved[1]:
			var b2 := _btn("Slide Hairbrush", func():
				drawer_moved[1] = true
				SoundManager.play_sfx("click")
				_render_drawer()
			)
			b2.position = Vector2(205, 42)
			b2.size = Vector2(140, 82)
			body_holder.add_child(b2)
	else:
		subtitle_lbl.text = "Something gleams at the bottom of the drawer!"
		var key_btn := _btn("GRAB GOLDEN FRONT-DOOR KEY", func():
			close_task(true)
		)
		key_btn.position = Vector2(82, 56)
		key_btn.size = Vector2(230, 46)
		body_holder.add_child(key_btn)

# ==========================
# HELPERS & DRAW SCRIPTS
# ==========================
func _lbl(txt: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func _btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", 9)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("3a2b3d")
	sb.border_color = Color("c99846")
	sb.set_border_width_all(1)
	sb.set_content_margin_all(4)
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color("553e59")
	b.add_theme_stylebox_override("hover", sbh)
	b.pressed.connect(cb)
	return b

func _make_valve_draw_script() -> GDScript:
	var s := GDScript.new()
	s.source_code = """extends Control
func _draw():
	var ov = get_meta("overlay")
	for i in range(3):
		var c = Vector2(68 + i * 128, 66)
		draw_circle(c, 40.0, Color("2e2430"))
		draw_arc(c, 40.0, 0.0, TAU, 32, Color("8a7866"), 2.0)
		# Green target zone at top (-PI/2)
		draw_arc(c, 35.0, -PI * 0.5 - 0.5, -PI * 0.5 + 0.5, 16, Color("55e68b") if ov.valve_locked[i] else Color("2ecc71"), 6.0)
		var ang = ov.valve_angles[i]
		var tip = c + Vector2(cos(ang), sin(ang)) * 34.0
		draw_line(c, tip, Color("ffd966") if ov.valve_locked[i] else Color("ff6b6b"), 3.0)
		draw_circle(c, 6.0, Color("c9a255"))
"""
	s.reload()
	return s

func _make_mom_photo_script() -> GDScript:
	var s := GDScript.new()
	s.source_code = """extends Control
func _draw():
	# Polaroid photo frame
	draw_rect(Rect2(118, 6, 158, 124), Color("f5ebd8"))
	draw_rect(Rect2(126, 14, 142, 92), Color("3c2d3b"))
	# Smiling mother silhouette holding the miniature room!
	draw_rect(Rect2(178, 28, 30, 30), Color("f2c7a5"))
	draw_rect(Rect2(174, 22, 38, 14), Color("4a2e2b"))
	draw_rect(Rect2(184, 42, 4, 4), Color("1c161d"))
	draw_rect(Rect2(198, 42, 4, 4), Color("1c161d"))
	draw_rect(Rect2(186, 50, 12, 3), Color("c9433d")) # smile
	draw_rect(Rect2(170, 58, 46, 48), Color("88a684"))
	# Miniature room in her hands
	draw_rect(Rect2(178, 72, 34, 22), Color("5c3e32"))
	draw_rect(Rect2(181, 75, 28, 14), Color("483847"))
	draw_rect(Rect2(184, 81, 10, 6), Color("d46b5c"))
	draw_rect(Rect2(198, 78, 7, 10), Color("f0c663"))
"""
	s.reload()
	return s

func _make_spot_diff_script() -> GDScript:
	var s := GDScript.new()
	s.source_code = """extends Control
func _draw():
	var ov = get_meta("overlay")
	for side in range(2):
		var ox = 10 + side * 176
		var oy = 8
		draw_rect(Rect2(ox, oy, 154, 148), Color("f5ebd8"))
		draw_rect(Rect2(ox + 6, oy + 6, 142, 124), Color("3f3342"))
		# Sofa & figures (shared)
		draw_rect(Rect2(ox + 20, oy + 88, 110, 32), Color("6b8068"))
		# Mother
		draw_rect(Rect2(ox + 48, oy + 48, 20, 40), Color("88a684"))
		draw_rect(Rect2(ox + 50, oy + 32, 16, 16), Color("f2c7a5"))
		# Child
		draw_rect(Rect2(ox + 82, oy + 62, 16, 26), Color("d47164"))
		draw_rect(Rect2(ox + 83, oy + 48, 14, 14), Color("f2c7a5"))
		# Diff 1: Flower vase on left side
		if side == 0:
			draw_rect(Rect2(ox + 40, oy + 54, 12, 16), Color("e05d53"))
		else:
			draw_rect(Rect2(ox + 40, oy + 54, 12, 16), Color("55e68b")) # changed color/plant!
		# Diff 2: Wall clock on top right
		if side == 0:
			draw_circle(Vector2(ox + 110, oy + 34), 11.0, Color("e6bd5c"))
		else:
			draw_circle(Vector2(ox + 110, oy + 34), 11.0, Color("c9433d")) # red clock!
		# Diff 3: Miniature showcase on right - tiny figure appears inside in right photo!
		draw_rect(Rect2(ox + 76, oy + 82, 24, 16), Color("5c3e32"))
		if side == 1:
			draw_rect(Rect2(ox + 84, oy + 84, 8, 12), Color("ff4757"))
	# Draw red marker circles for found differences
	for i in range(3):
		if ov.diff_found[i]:
			var r: Rect2 = ov.diff_spots[i]
			var center = Vector2(186, 8) + r.position + r.size * 0.5
			draw_arc(center, 16.0, 0.0, TAU, 24, Color("ff3838"), 2.5)
"""
	s.reload()
	return s
