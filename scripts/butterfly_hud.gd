class_name ButterflyHUD
extends CanvasLayer

var _riddle_title: Label
var _riddle_text: Label
var _stage_lbl: Label
var _inv_lbl: Label
var _balance_panel: PanelContainer
var _balance_bar: ProgressBar
var _balance_lbl: Label
var _prompt_panel: PanelContainer
var _prompt_lbl: Label
var _toast_lbl: Label
var _toast_timer: float = 0.0

func _ready() -> void:
	_build_ui()

func _cozy_panel() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.10, 0.08, 0.88)
	sb.border_color = Color("#e8c896")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _build_ui() -> void:
	# Top-left title badge
	var tl := PanelContainer.new()
	tl.add_theme_stylebox_override("panel", _cozy_panel())
	tl.position = Vector2(18, 16)
	add_child(tl)
	var tl_lbl := Label.new()
	tl_lbl.text = "THE BUTTERFLY EFFECT  —  One Move. Infinite Consequences."
	tl_lbl.add_theme_font_size_override("font_size", 14)
	tl_lbl.add_theme_color_override("font_color", Color("#ffe3a3"))
	tl.add_child(tl_lbl)

	# Stage progress pill
	var sp := PanelContainer.new()
	sp.add_theme_stylebox_override("panel", _cozy_panel())
	sp.position = Vector2(18, 56)
	add_child(sp)
	_stage_lbl = Label.new()
	_stage_lbl.text = "Stage 1 / 7"
	_stage_lbl.add_theme_font_size_override("font_size", 12)
	_stage_lbl.add_theme_color_override("font_color", Color("#a8e6cf"))
	sp.add_child(_stage_lbl)

	# Top-right inventory & lock strip
	var tr := PanelContainer.new()
	tr.add_theme_stylebox_override("panel", _cozy_panel())
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -450
	tr.offset_right = -18
	tr.offset_top = 16
	add_child(tr)
	_inv_lbl = Label.new()
	_inv_lbl.add_theme_font_size_override("font_size", 13)
	_inv_lbl.add_theme_color_override("font_color", Color("#f7ebd2"))
	tr.add_child(_inv_lbl)

	# Top-center Balance Meter (hidden until Puzzle 1)
	_balance_panel = PanelContainer.new()
	_balance_panel.add_theme_stylebox_override("panel", _cozy_panel())
	_balance_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_balance_panel.offset_left = -190
	_balance_panel.offset_right = 190
	_balance_panel.offset_top = 58
	_balance_panel.visible = false
	add_child(_balance_panel)

	var b_box := VBoxContainer.new()
	b_box.add_theme_constant_override("separation", 4)
	_balance_panel.add_child(b_box)
	_balance_lbl = Label.new()
	_balance_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_balance_lbl.add_theme_font_size_override("font_size", 13)
	_balance_lbl.add_theme_color_override("font_color", Color("#ffe3a3"))
	b_box.add_child(_balance_lbl)
	_balance_bar = ProgressBar.new()
	_balance_bar.min_value = -50.0
	_balance_bar.max_value = 50.0
	_balance_bar.value = 0.0
	_balance_bar.show_percentage = false
	_balance_bar.custom_minimum_size = Vector2(340, 12)
	b_box.add_child(_balance_bar)

	# Bottom-left Riddle Card
	var bl := PanelContainer.new()
	bl.add_theme_stylebox_override("panel", _cozy_panel())
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.offset_left = 18
	bl.offset_right = 460
	bl.offset_top = -112
	bl.offset_bottom = -16
	add_child(bl)

	var rbox := VBoxContainer.new()
	rbox.add_theme_constant_override("separation", 3)
	bl.add_child(rbox)
	_riddle_title = Label.new()
	_riddle_title.add_theme_font_size_override("font_size", 13)
	_riddle_title.add_theme_color_override("font_color", Color("#ffe3a3"))
	rbox.add_child(_riddle_title)
	_riddle_text = Label.new()
	_riddle_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_riddle_text.add_theme_font_size_override("font_size", 14)
	_riddle_text.add_theme_color_override("font_color", Color("#fff6e3"))
	rbox.add_child(_riddle_text)

	# Bottom-right Prompt & Controls
	var br := VBoxContainer.new()
	br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br.offset_left = -460
	br.offset_right = -18
	br.offset_top = -96
	br.offset_bottom = -16
	br.alignment = BoxContainer.ALIGNMENT_END
	br.add_theme_constant_override("separation", 6)
	add_child(br)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.add_theme_stylebox_override("panel", _cozy_panel())
	_prompt_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_prompt_panel.visible = false
	br.add_child(_prompt_panel)
	_prompt_lbl = Label.new()
	_prompt_lbl.add_theme_font_size_override("font_size", 14)
	_prompt_lbl.add_theme_color_override("font_color", Color("#ffffff"))
	_prompt_panel.add_child(_prompt_lbl)

	var ctrl := Label.new()
	ctrl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ctrl.add_theme_font_size_override("font_size", 12)
	ctrl.add_theme_color_override("font_color", Color("#f2dec0"))
	ctrl.text = "WASD / Arrows: Move   •   E: Interact / Carry   •   Q: Rotate Lamp   •   R: Reset"
	br.add_child(ctrl)

	# Toast Banner
	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_left = -340
	_toast_lbl.offset_right = 340
	_toast_lbl.offset_top = 112
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 18)
	_toast_lbl.add_theme_color_override("font_color", Color("#fff2cc"))
	_toast_lbl.add_theme_color_override("font_outline_color", Color("#2a1610"))
	_toast_lbl.add_theme_constant_override("outline_size", 5)
	_toast_lbl.visible = false
	add_child(_toast_lbl)

func set_riddle(title: String, quote: String, stage_num: int = 1) -> void:
	_riddle_title.text = title
	_riddle_text.text = "\"%s\"" % quote
	if _stage_lbl:
		_stage_lbl.text = "COMPLETE!" if stage_num > 7 else "Stage %d / 7" % stage_num

func update_inventory(has_key: bool, has_magnet: bool, metal_count: int, lock_on: bool) -> void:
	var parts: Array[String] = []
	parts.append("Key: %s" % ("YES" if has_key else "No"))
	parts.append("Magnet: %s" % ("YES" if has_magnet else "No"))
	parts.append("Metal: %d/3" % metal_count)
	parts.append("Door Lock: %s" % ("ON" if lock_on else "OFF"))
	_inv_lbl.text = "  |  ".join(parts)

func show_balance(visible_flag: bool, left_t: float, right_t: float, angle_deg: float) -> void:
	_balance_panel.visible = visible_flag
	if visible_flag:
		_balance_bar.value = clampf((right_t - left_t) * 2.5, -50.0, 50.0)
		_balance_lbl.text = "Left: %.0f  |  Right: %.0f   (Tilt: %+.1f°)" % [left_t, right_t, angle_deg]

func set_prompt(txt: String) -> void:
	if txt == "":
		_prompt_panel.visible = false
	else:
		_prompt_lbl.text = txt
		_prompt_panel.visible = true

func show_toast(msg: String, dur: float = 3.0) -> void:
	_toast_lbl.text = msg
	_toast_lbl.visible = true
	_toast_timer = dur

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_lbl.visible = false
