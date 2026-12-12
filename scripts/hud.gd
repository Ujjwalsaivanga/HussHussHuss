class_name GameHUD
extends CanvasLayer

var world: HouseWorld

# Top Clue & Chase Timer
var clue_panel: PanelContainer
var clue_lbl: Label
var chase_panel: PanelContainer
var chase_lbl: Label
var chase_bar: ProgressBar

# Inventory strip (top-right)
var inv_panel: PanelContainer
var inv_hbox: HBoxContainer
var combine_btn: Button

# Warning banner
var warning_lbl: Label
var _warning_timer: float = 0.0

# Bottom Interaction Prompt & Sound Captions & Dialogue Box
var prompt_lbl: Label
var caption_lbl: Label
var _caption_timer: float = 0.0

var dialogue_panel: PanelContainer
var speaker_lbl: Label
var dialogue_lbl: Label
var _dialogue_queue: Array = []

# Chase Failure & Ending Overlays
var fail_overlay: ColorRect
var end_overlay: ColorRect
var end_msg_lbl: Label
var end_sub_lbl: Label
var end_replay_btn: Button

func _ready() -> void:
	layer = 15
	_build_ui()
	_connect_signals()
	_refresh_clue(GameState.get_current_clue())
	_refresh_inventory()

func bind_world(w: HouseWorld) -> void:
	world = w
	world.prompt_updated.connect(func(txt: String): prompt_lbl.text = txt)
	world.chase_timer_updated.connect(_on_chase_timer)
	world.chase_failed.connect(_on_chase_failed)
	world.ending_reached.connect(_on_ending_reached)

func _build_ui() -> void:
	# Top-left clue banner (subtle, continuous progression — no room select)
	clue_panel = _panel(Color("19131cd8"), Color("7a5b45"), 1)
	clue_panel.position = Vector2(8, 8)
	clue_panel.size = Vector2(360, 34)
	add_child(clue_panel)

	clue_lbl = _lbl("", 8, Color("f0e4cc"))
	clue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clue_lbl.custom_minimum_size = Vector2(348, 22)
	clue_panel.add_child(clue_lbl)

	# Top-right inventory + mute/restart
	inv_panel = _panel(Color("19131cd8"), Color("8f6e49"), 1)
	inv_panel.position = Vector2(376, 8)
	inv_panel.size = Vector2(256, 36)
	add_child(inv_panel)

	var inv_v := HBoxContainer.new()
	inv_v.add_theme_constant_override("separation", 4)
	inv_panel.add_child(inv_v)

	inv_hbox = HBoxContainer.new()
	inv_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_hbox.add_theme_constant_override("separation", 4)
	inv_v.add_child(inv_hbox)

	combine_btn = _btn("Combine", func(): GameState.combine_dreamcatcher())
	combine_btn.visible = false
	inv_v.add_child(combine_btn)

	inv_v.add_child(_btn("Mute", func(): SoundManager.toggle_mute()))

	# Top-center Chase Timer Bar
	chase_panel = _panel(Color("260e14eb"), Color("ff4757"), 2)
	chase_panel.position = Vector2(180, 48)
	chase_panel.size = Vector2(280, 32)
	chase_panel.visible = false
	add_child(chase_panel)

	var ch_v := VBoxContainer.new()
	ch_v.add_theme_constant_override("separation", 2)
	chase_panel.add_child(ch_v)
	chase_lbl = _lbl("ESCAPE! — 20.0 seconds remaining", 9, Color("ff9f9f"))
	chase_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ch_v.add_child(chase_lbl)

	chase_bar = ProgressBar.new()
	chase_bar.min_value = 0.0
	chase_bar.max_value = GameState.CHASE_DURATION
	chase_bar.value = GameState.CHASE_DURATION
	chase_bar.show_percentage = false
	chase_bar.custom_minimum_size = Vector2(264, 8)
	ch_v.add_child(chase_bar)

	# Center warning flash ("GETTING CLOSER...")
	warning_lbl = _lbl("", 15, Color("ff4757"))
	warning_lbl.position = Vector2(80, 102)
	warning_lbl.size = Vector2(480, 28)
	warning_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(warning_lbl)

	# Sound Captions (distinct from Dialogue Box, unobtrusive near bottom)
	caption_lbl = _lbl("", 9, Color("d4c49e"))
	caption_lbl.position = Vector2(60, 272)
	caption_lbl.size = Vector2(520, 16)
	caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(caption_lbl)

	# Interaction prompt
	prompt_lbl = _lbl("", 9, Color("ffffff"))
	prompt_lbl.position = Vector2(80, 326)
	prompt_lbl.size = Vector2(480, 16)
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(prompt_lbl)

	var ctrl_hint := _lbl("A/D: Move   Space: Jump   E: Interact   F5: Restart", 7, Color("8f8494"))
	ctrl_hint.position = Vector2(80, 344)
	ctrl_hint.size = Vector2(480, 12)
	ctrl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(ctrl_hint)

	# Dialogue Box at bottom of screen
	dialogue_panel = _panel(Color("140f17f2"), Color("d4a450"), 2)
	dialogue_panel.position = Vector2(70, 288)
	dialogue_panel.size = Vector2(500, 62)
	dialogue_panel.visible = false
	add_child(dialogue_panel)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 2)
	dialogue_panel.add_child(dv)

	var dh := HBoxContainer.new()
	dv.add_child(dh)
	speaker_lbl = _lbl("Nora", 9, Color("f5cb5c"))
	speaker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(speaker_lbl)
	dh.add_child(_lbl("Press E to continue", 8, Color("a498a8")))

	dialogue_lbl = _lbl("", 9, Color("f4ece0"))
	dialogue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_lbl.custom_minimum_size = Vector2(484, 34)
	dv.add_child(dialogue_lbl)

	# Chase Failure Overlay ("SHE FOUND YOU." -> Retry Chase Only)
	fail_overlay = ColorRect.new()
	fail_overlay.color = Color(0.06, 0.01, 0.02, 0.88)
	fail_overlay.size = Vector2(640, 360)
	fail_overlay.visible = false
	add_child(fail_overlay)

	var fv := VBoxContainer.new()
	fv.position = Vector2(160, 118)
	fv.size = Vector2(320, 120)
	fv.alignment = BoxContainer.ALIGNMENT_CENTER
	fv.add_theme_constant_override("separation", 10)
	fail_overlay.add_child(fv)
	var ft := _lbl("SHE FOUND YOU.", 16, Color("ff4757"))
	ft.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fv.add_child(ft)
	var fs := _lbl("Restarting from the moment you grabbed the Golden Key...", 9, Color("d8ccd8"))
	fs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fv.add_child(fs)
	var retry_btn := _btn("Retry Escape", func():
		fail_overlay.visible = false
		GameState.is_modal_open = false
		GameState.restart_chase_only()
	)
	retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry_btn.custom_minimum_size = Vector2(120, 26)
	fv.add_child(retry_btn)

	# Ending Overlay ("THIS IS NOT OVER.")
	end_overlay = ColorRect.new()
	end_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	end_overlay.size = Vector2(640, 360)
	end_overlay.visible = false
	add_child(end_overlay)

	var ev := VBoxContainer.new()
	ev.position = Vector2(120, 118)
	ev.size = Vector2(400, 130)
	ev.alignment = BoxContainer.ALIGNMENT_CENTER
	ev.add_theme_constant_override("separation", 10)
	end_overlay.add_child(ev)

	end_msg_lbl = _lbl("", 18, Color("f5ece0"))
	end_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(end_msg_lbl)

	end_sub_lbl = _lbl("", 9, Color("b8a8b8"))
	end_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(end_sub_lbl)

	end_replay_btn = _btn("Play Again", func():
		GameState.reset_all()
		get_tree().reload_current_scene()
	)
	end_replay_btn.visible = false
	end_replay_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	end_replay_btn.custom_minimum_size = Vector2(120, 26)
	ev.add_child(end_replay_btn)

func _connect_signals() -> void:
	GameState.clue_updated.connect(_refresh_clue)
	GameState.inventory_changed.connect(_refresh_inventory)
	GameState.dialogue_requested.connect(_enqueue_dialogue)
	GameState.caption_emitted.connect(_show_caption)
	GameState.warning_banner.connect(_show_warning)

func _process(delta: float) -> void:
	if _caption_timer > 0.0:
		_caption_timer -= delta
		if _caption_timer <= 0.0:
			caption_lbl.text = ""
	if _warning_timer > 0.0:
		_warning_timer -= delta
		if _warning_timer <= 0.0:
			warning_lbl.text = ""

func _unhandled_input(event: InputEvent) -> void:
	if dialogue_panel.visible and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_advance_dialogue()
		return
	if event.is_action_pressed("restart"):
		GameState.reset_all()
		get_tree().reload_current_scene()

func _refresh_clue(txt: String) -> void:
	clue_lbl.text = txt

func _refresh_inventory() -> void:
	for ch in inv_hbox.get_children():
		ch.queue_free()

	if GameState.inventory.is_empty():
		inv_hbox.add_child(_lbl("Bag: (Empty)", 8, Color("8f8494")))
	else:
		for item_id in GameState.inventory:
			var tr := TextureRect.new()
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.custom_minimum_size = Vector2(18, 20)
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.tooltip_text = GameState.get_item_label(item_id)
			match item_id:
				"dreamcatcher_incomplete": tr.texture = PixelArt.get_tex("icon_dreamcatcher_inc")
				"dreamcatcher_restored": tr.texture = PixelArt.get_tex("icon_dreamcatcher_full")
				"code_paper": tr.texture = PixelArt.get_tex("icon_code_paper")
				"missing_tassel": tr.texture = PixelArt.get_tex("icon_tassel")
				"golden_key": tr.texture = PixelArt.get_tex("icon_golden_key")
			inv_hbox.add_child(tr)
	combine_btn.visible = GameState.can_combine_dreamcatcher()

func _enqueue_dialogue(entries: Array) -> void:
	for e in entries:
		_dialogue_queue.append(e)
	if not dialogue_panel.visible:
		_advance_dialogue()

func _advance_dialogue() -> void:
	if _dialogue_queue.is_empty():
		dialogue_panel.visible = false
		GameState.is_modal_open = false
		return
	var entry: Dictionary = _dialogue_queue.pop_front()
	var spk: String = entry.get("speaker", "Narration")
	speaker_lbl.text = spk
	match spk:
		"Mother":
			speaker_lbl.add_theme_color_override("font_color", Color("9ec5e8"))
			SoundManager.play_sfx("voice_mother", -11.0)
		"Counterpart":
			speaker_lbl.add_theme_color_override("font_color", Color("ff6b81"))
			SoundManager.play_sfx("voice_counterpart", -10.0)
		_:
			speaker_lbl.add_theme_color_override("font_color", Color("f5cb5c"))
			SoundManager.play_sfx("voice_protag", -15.0)
	dialogue_lbl.text = entry.get("text", "")
	dialogue_panel.visible = true
	GameState.is_modal_open = true

func _show_caption(txt: String, dur: float) -> void:
	caption_lbl.text = txt
	_caption_timer = dur

func _show_warning(txt: String, col: Color) -> void:
	warning_lbl.add_theme_color_override("font_color", col)
	warning_lbl.text = txt
	_warning_timer = 2.8

func _on_chase_timer(time_left: float, active: bool) -> void:
	chase_panel.visible = active
	if active:
		chase_lbl.text = "ESCAPE! — %.1f seconds remaining" % time_left
		chase_bar.value = time_left

func _on_chase_failed() -> void:
	GameState.is_modal_open = true
	fail_overlay.visible = true

func _on_ending_reached() -> void:
	GameState.is_modal_open = true
	chase_panel.visible = false
	dialogue_panel.visible = false
	end_overlay.visible = true
	end_msg_lbl.text = ""
	end_sub_lbl.text = ""
	end_replay_btn.visible = false

	# Music stops suddenly -> silence -> "THIS IS NOT OVER." -> whisper + distant laugh + 3 knocks
	SoundManager.set_music_phase(SoundManager.MusicPhase.SILENCE)
	var tw := create_tween()
	tw.tween_property(end_overlay, "color:a", 1.0, 1.2)
	await tw.finished
	await get_tree().create_timer(1.6).timeout

	end_msg_lbl.text = "THIS IS NOT OVER."
	SoundManager.play_sfx("whisper_end", -7.0)
	end_sub_lbl.text = "[Low whisper: \"It's not over...\"]"
	await get_tree().create_timer(1.4).timeout

	SoundManager.play_sfx("evil_laugh", -15.0)
	end_sub_lbl.text = "[A distant distorted laugh fades into the dark...]"
	await get_tree().create_timer(1.4).timeout

	for i in range(3):
		SoundManager.play_sfx("knock", -5.0)
		end_sub_lbl.text = "[KNOCK. KNOCK. KNOCK.]"
		await get_tree().create_timer(0.6).timeout

	end_replay_btn.visible = true

func _panel(bg: Color, border: Color, bw: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_content_margin_all(4)
	p.add_theme_stylebox_override("panel", sb)
	return p

func _lbl(txt: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func _btn(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", 8)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("3a2b3d")
	sb.border_color = Color("c99846")
	sb.set_border_width_all(1)
	sb.set_content_margin_all(3)
	b.add_theme_stylebox_override("normal", sb)
	b.pressed.connect(cb)
	return b
