extends RoomBase

const LADDER_POS := Vector2(492.0, 154.0)
const DOOR_POS := Vector2(76.0, 154.0)
const LAMP_POS := Vector2(276.0, 166.0)
const LAMP_INTERACT_RADIUS := 54.0
const SUITCASE_POS := Vector2(104.0, 260.0)
const SUITCASE_INTERACT_RADIUS := 54.0

const DREAMCATCHER_HOOK_POS := Vector2(122.0, 132.0)
const DREAMCATCHER_HOOK_RADIUS := 38.0

var _tex := {}
var _lamp_sprite: Sprite2D
var _lamp_mat: ShaderMaterial
var _lamp_modal: MiniatureTaskModal
var _lamp_won_pending_restore: bool = false

# Suitcase & Lock / Tassel UI
var _suitcase_body: StaticBody2D
var _suitcase_sprite: Sprite2D
var _suitcase_mat: ShaderMaterial
var _suitcase_closed_tex: Texture2D
var _suitcase_open_tex: Texture2D
var _lock_ui_tex: Texture2D
var _tassel_tex: Texture2D
var _dreamcatcher_full_tex: Texture2D
var _suitcase_modal: CanvasLayer
var _suitcase_digits: Array[int] = [0, 0, 0, 0]
var _suitcase_digit_labels: Array[Label] = []
var _suitcase_lock_group: VBoxContainer
var _suitcase_open_group: VBoxContainer
var _suitcase_status_label: Label
var _suitcase_tassel_btn: TextureButton


func _ready() -> void:
	room_id = "bedroom"
	room_title = "Bedroom"
	default_spawn = Vector2(492.0, 172.0)
	default_facing = Vector2.DOWN

	_exits = [
		{
			"pos": LADDER_POS,
			"radius": 36.0,
			"label": "E - Climb up to Attic",
			"target_room": "attic",
			"target_tag": "from_bedroom",
			"spawn_tag": "from_attic",
			"spawn_pos": Vector2(492.0, 172.0),
		},
		{
			"pos": DOOR_POS,
			"radius": 38.0,
			"label": "E - Go downstairs to Living Room",
			"target_room": "living",
			"target_tag": "from_bedroom",
			"spawn_tag": "from_living",
			"spawn_pos": Vector2(76.0, 172.0),
		},
	]

	for key in ["room_empty", "door", "notice_board", "window"]:
		var p: String = "res://assets/bedroom/" + String(key) + ".png"
		var t := Player._load_tex(p)
		if t == null:
			_missing_assets.append(p)
		_tex[key] = t

	_setup_room_common()
	_setup_suitcase()
	if player != null:
		player.set_darkness_light_enabled(false)
	if room_world != null:
		_lamp_sprite = room_world.get_node_or_null("Prop_drawer_unit/table_lamp") as Sprite2D
		if _lamp_sprite != null:
			_lamp_mat = _make_outline_mat()
			_lamp_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_lamp_sprite.material = _lamp_mat
	if _backdrop != null:
		_backdrop.queue_redraw()


func _process(delta: float) -> void:
	super._process(delta)
	if _lamp_mat != null and player != null:
		var show_outline := not _modal_open and _can_interact_lamp() and player.global_position.distance_to(_lamp_world_pos()) <= LAMP_INTERACT_RADIUS
		_lamp_mat.set_shader_parameter("outline_alpha", 1.0 if show_outline else 0.0)
	if _suitcase_mat != null and player != null:
		var show_sc_outline := not _modal_open and _can_interact_suitcase() and player.global_position.distance_to(_suitcase_world_pos()) <= SUITCASE_INTERACT_RADIUS
		_suitcase_mat.set_shader_parameter("outline_alpha", 1.0 if show_sc_outline else 0.0)


func _can_interact_lamp() -> bool:
	var gs := _get_game_state()
	if gs == null or bool(gs.lamp_puzzle_solved):
		return false
	return bool(gs.chit_collected) or gs.has_item("chit_riddle")


func _lamp_world_pos() -> Vector2:
	return room_world.to_global(LAMP_POS) if room_world != null else LAMP_POS


func _get_room_interactable() -> Dictionary:
	if player == null:
		return {}
	if _can_interact_lamp() and player.global_position.distance_to(_lamp_world_pos()) <= LAMP_INTERACT_RADIUS:
		return {"type": "lamp_puzzle", "label": "E - Use Table Lamp (First Ripple)"}
	if _can_interact_suitcase() and player.global_position.distance_to(_suitcase_world_pos()) <= SUITCASE_INTERACT_RADIUS:
		var gs := _get_game_state()
		if gs != null and bool(gs.suitcase_unlocked):
			return {"type": "suitcase", "label": "E - Search Open Suitcase"}
		return {"type": "suitcase", "label": "E - Unlock Suitcase"}
	var gs2 := _get_game_state()
	if gs2 != null and bool(gs2.dreamcatcher_restored) and not bool(gs2.dreamcatcher_hung):
		var hook_world := DREAMCATCHER_HOOK_POS
		if room_world != null:
			hook_world = room_world.to_global(DREAMCATCHER_HOOK_POS)
		if player.global_position.distance_to(hook_world) <= DREAMCATCHER_HOOK_RADIUS:
			return {"type": "dreamcatcher_hook", "label": "E - Hang Whole Dreamcatcher"}
	return {}


func _on_room_interact(data: Dictionary) -> void:
	var t := String(data.get("type", ""))
	if t == "lamp_puzzle":
		_open_lamp_puzzle()
	elif t == "suitcase":
		_open_suitcase_modal()
	elif t == "dreamcatcher_hook":
		_hang_dreamcatcher()


func _on_room_click_custom(room_local_pos: Vector2) -> bool:
	if _can_interact_suitcase():
		var sc_rect := Rect2(SUITCASE_POS.x - 24.0, SUITCASE_POS.y - 42.0, 48.0, 44.0)
		if sc_rect.has_point(room_local_pos):
			if player != null and player.global_position.distance_to(_suitcase_world_pos()) <= SUITCASE_INTERACT_RADIUS + 8.0:
				_open_suitcase_modal()
			else:
				var gs := _get_game_state()
				if gs != null:
					gs.say("Girl", "I should walk closer to the suitcase.")
			return true
	if not _can_interact_lamp():
		return false
	var lamp_rect := Rect2(LAMP_POS.x - 24.0, LAMP_POS.y - 76.0, 48.0, 82.0)
	if not lamp_rect.has_point(room_local_pos):
		return false
	if player != null and player.global_position.distance_to(_lamp_world_pos()) <= LAMP_INTERACT_RADIUS + 8.0:
		_open_lamp_puzzle()
	else:
		var gs := _get_game_state()
		if gs != null:
			gs.say("Girl", "I should walk closer to the table lamp.")
	return true


func _open_lamp_puzzle() -> void:
	if not _can_interact_lamp():
		return
	if _lamp_modal != null and is_instance_valid(_lamp_modal):
		return
	_lamp_won_pending_restore = false
	_play_sfx("ui", "interact")
	_lamp_modal = MiniatureTaskModal.launch(
		self,
		MiniaturePuzzle.Stage.INTRO,
		Callable(self, "_on_lamp_puzzle_completed"),
		true,
		1.2
	)
	_lamp_modal.task_closed.connect(_on_lamp_modal_closed)


func _on_lamp_puzzle_completed() -> void:
	_lamp_won_pending_restore = true
	var gs := _get_game_state()
	if gs != null:
		gs.lamp_puzzle_solved = true


func _on_lamp_modal_closed() -> void:
	_lamp_modal = null
	if not _lamp_won_pending_restore:
		return
	_lamp_won_pending_restore = false
	var gs := _get_game_state()
	if gs != null:
		gs.lamp_puzzle_solved = true
		gs.remove_item("chit_riddle")
		gs.set_story_step(4)
		gs.set_objective("Inspect the miniature showcase in the bedroom.")
		gs.say("Girl", "The room fell back into place! Something near the miniature showcase looks different.")


func _draw_backdrop(canvas: Node2D) -> void:
	var bg: Texture2D = _tex.get("room_empty", null)
	if bg != null:
		canvas.draw_texture_rect(bg, Rect2(0.0, 0.0, ROOM_W, ROOM_H), false)
	else:
		canvas.draw_rect(Rect2(0.0, 0.0, ROOM_W, ROOM_H), Color("#261f2d"))
		canvas.draw_rect(FLOOR_RECT, Color("#6e4d37"))

	var dtex: Texture2D = _tex.get("door", null)
	if dtex != null:
		canvas.draw_texture_rect(dtex, Rect2(46.0, 142.0 - float(dtex.get_height()), float(dtex.get_width()), float(dtex.get_height())), false)

	var nbtex: Texture2D = _tex.get("notice_board", null)
	if nbtex != null:
		canvas.draw_texture_rect(nbtex, Rect2(390.0, 48.0, float(nbtex.get_width()), float(nbtex.get_height())), false)

	_draw_bedroom_ladder(canvas)

	var wtex: Texture2D = _tex.get("window", null)
	if wtex != null:
		canvas.draw_texture_rect(wtex, Rect2(534.0, 36.0, float(wtex.get_width()), float(wtex.get_height())), false)

	# Wall hook beside the door for the restored Dreamcatcher
	canvas.draw_rect(Rect2(120.0, 74.0, 4.0, 4.0), Color(0.28, 0.22, 0.18, 0.9))
	canvas.draw_rect(Rect2(121.0, 75.0, 2.0, 2.0), Color(0.75, 0.62, 0.42, 0.95))
	var gs := _get_game_state()
	if gs != null and bool(gs.dreamcatcher_hung) and _dreamcatcher_full_tex != null:
		canvas.draw_texture_rect(_dreamcatcher_full_tex, Rect2(101.0, 72.0, 42.0, 56.0), false)


func _setup_suitcase() -> void:
	if room_world == null:
		return
	_suitcase_closed_tex = Player._load_tex("res://assets/bedroom/suitcase_closed.png")
	_suitcase_open_tex = Player._load_tex("res://assets/bedroom/suitcase_open.png")
	_lock_ui_tex = Player._load_tex("res://assets/bedroom/suitcase_lock_ui.png")
	_tassel_tex = Player._load_tex("res://assets/items/tassel.png")
	_dreamcatcher_full_tex = Player._load_tex("res://assets/bedroom/dreamcatcher_detailed.png")

	_suitcase_body = StaticBody2D.new()
	_suitcase_body.name = "BedroomSuitcase"
	_suitcase_body.position = SUITCASE_POS
	_suitcase_body.z_as_relative = false
	_suitcase_body.z_index = roundi(SUITCASE_POS.y)
	room_world.add_child(_suitcase_body)

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(36.0, 16.0)
	col.shape = shape
	col.position = Vector2(0.0, -6.0)
	_suitcase_body.add_child(col)

	var shadow := Sprite2D.new()
	shadow.texture = Player._create_oval_shadow_tex(40, 12, 0.25)
	shadow.position = Vector2(0.0, 1.0)
	shadow.z_index = -1
	_suitcase_body.add_child(shadow)

	_suitcase_sprite = Sprite2D.new()
	_suitcase_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_suitcase_mat = _make_outline_mat()
	_suitcase_sprite.material = _suitcase_mat
	_suitcase_body.add_child(_suitcase_sprite)
	_refresh_suitcase_sprite()


func _refresh_suitcase_sprite() -> void:
	if _suitcase_sprite == null:
		return
	var gs := _get_game_state()
	var is_open := gs != null and bool(gs.suitcase_unlocked)
	var t := _suitcase_open_tex if is_open else _suitcase_closed_tex
	if t != null:
		_suitcase_sprite.texture = t
		_suitcase_sprite.position = Vector2(0.0, -float(t.get_height()) * 0.5)


func _suitcase_world_pos() -> Vector2:
	return room_world.to_global(SUITCASE_POS) if room_world != null else SUITCASE_POS


func _can_interact_suitcase() -> bool:
	var gs := _get_game_state()
	if gs == null:
		return false
	return not bool(gs.tassel_collected)


func _open_suitcase_modal() -> void:
	if _suitcase_modal != null and is_instance_valid(_suitcase_modal):
		return
	_modal_open = true
	_play_sfx("ui", "interact")

	_suitcase_modal = CanvasLayer.new()
	_suitcase_modal.layer = 22
	add_child(_suitcase_modal)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.015, 0.04, 0.72)
	_suitcase_modal.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(110.0, 24.0)
	panel.size = Vector2(420.0, 312.0)
	_suitcase_modal.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	panel.add_child(root)

	var hdr := HBoxContainer.new()
	root.add_child(hdr)
	var title := Label.new()
	title.text = "Vintage Travel Suitcase"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 12)
	hdr.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(_close_suitcase_modal)
	hdr.add_child(close_btn)

	_suitcase_status_label = Label.new()
	_suitcase_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_suitcase_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_suitcase_status_label.add_theme_font_size_override("font_size", 9)
	_suitcase_status_label.add_theme_color_override("font_color", Color("#f0cf82"))
	root.add_child(_suitcase_status_label)

	# Lock View
	_suitcase_lock_group = VBoxContainer.new()
	_suitcase_lock_group.alignment = BoxContainer.ALIGNMENT_CENTER
	_suitcase_lock_group.add_theme_constant_override("separation", 6)
	root.add_child(_suitcase_lock_group)

	if _lock_ui_tex != null:
		var lock_pic := TextureRect.new()
		lock_pic.texture = _lock_ui_tex
		lock_pic.custom_minimum_size = Vector2(90.0, 72.0)
		lock_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_suitcase_lock_group.add_child(lock_pic)

	var dials_row := HBoxContainer.new()
	dials_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dials_row.add_theme_constant_override("separation", 12)
	_suitcase_lock_group.add_child(dials_row)

	_suitcase_digit_labels.clear()
	for i in range(4):
		var col_box := VBoxContainer.new()
		col_box.alignment = BoxContainer.ALIGNMENT_CENTER
		dials_row.add_child(col_box)

		var up_btn := Button.new()
		up_btn.text = "▲"
		up_btn.focus_mode = Control.FOCUS_NONE
		up_btn.pressed.connect(_step_suitcase_digit.bind(i, 1))
		col_box.add_child(up_btn)

		var dlbl := Label.new()
		dlbl.text = str(_suitcase_digits[i])
		dlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dlbl.add_theme_font_size_override("font_size", 14)
		col_box.add_child(dlbl)
		_suitcase_digit_labels.append(dlbl)

		var dn_btn := Button.new()
		dn_btn.text = "▼"
		dn_btn.focus_mode = Control.FOCUS_NONE
		dn_btn.pressed.connect(_step_suitcase_digit.bind(i, -1))
		col_box.add_child(dn_btn)

	var unlock_btn := Button.new()
	unlock_btn.text = "Unlock Suitcase"
	unlock_btn.focus_mode = Control.FOCUS_NONE
	unlock_btn.pressed.connect(_try_unlock_suitcase)
	_suitcase_lock_group.add_child(unlock_btn)

	# Open Suitcase Interior View (Tassel pickup)
	_suitcase_open_group = VBoxContainer.new()
	_suitcase_open_group.alignment = BoxContainer.ALIGNMENT_CENTER
	_suitcase_open_group.add_theme_constant_override("separation", 8)
	root.add_child(_suitcase_open_group)

	if _suitcase_open_tex != null:
		var open_pic := TextureRect.new()
		open_pic.texture = _suitcase_open_tex
		open_pic.custom_minimum_size = Vector2(180.0, 118.0)
		open_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		open_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		open_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_suitcase_open_group.add_child(open_pic)

	_suitcase_tassel_btn = TextureButton.new()
	_suitcase_tassel_btn.texture_normal = _tassel_tex
	_suitcase_tassel_btn.custom_minimum_size = Vector2(54.0, 54.0)
	_suitcase_tassel_btn.ignore_texture_size = true
	_suitcase_tassel_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_suitcase_tassel_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_suitcase_tassel_btn.focus_mode = Control.FOCUS_NONE
	_suitcase_tassel_btn.pressed.connect(_collect_tassel_from_suitcase)
	_suitcase_open_group.add_child(_suitcase_tassel_btn)

	var take_btn := Button.new()
	take_btn.text = "Take Missing Tassel"
	take_btn.focus_mode = Control.FOCUS_NONE
	take_btn.pressed.connect(_collect_tassel_from_suitcase)
	_suitcase_open_group.add_child(take_btn)

	var gs := _get_game_state()
	var unlocked := gs != null and bool(gs.suitcase_unlocked)
	_suitcase_lock_group.visible = not unlocked
	_suitcase_open_group.visible = unlocked
	_suitcase_status_label.text = "Inside the suitcase... the missing tassel!" if unlocked else "Packed for a journey never made,\nIn the living room where shadows fade.\nFour secret digits hold it tight—\nUnlock what’s hidden out of sight."


func _step_suitcase_digit(idx: int, delta: int) -> void:
	_suitcase_digits[idx] = posmod(_suitcase_digits[idx] + delta, 10)
	if idx < _suitcase_digit_labels.size():
		_suitcase_digit_labels[idx].text = str(_suitcase_digits[idx])
	_play_sfx("ui", "tick")


func _try_unlock_suitcase() -> void:
	var entered := "%d%d%d%d" % [_suitcase_digits[0], _suitcase_digits[1], _suitcase_digits[2], _suitcase_digits[3]]
	var gs := _get_game_state()
	var target_code := String(gs.suitcase_code) if gs != null else "7392"
	if entered == target_code:
		_play_sfx("ui", "success")
		if gs != null:
			gs.suitcase_unlocked = true
		_refresh_suitcase_sprite()
		_suitcase_lock_group.visible = false
		_suitcase_open_group.visible = true
		_suitcase_status_label.text = "Unlocked! There's a crimson tassel tucked inside!"
	else:
		_play_sfx("ui", "fail")
		_suitcase_status_label.text = "Wrong code (%s). Check the chit under the kitchen tablecloth." % entered


func _collect_tassel_from_suitcase() -> void:
	_play_sfx("ui", "success")
	var gs := _get_game_state()
	if gs != null:
		gs.tassel_collected = true
		gs.add_item("tassel")
		gs.set_held_item("tassel")
		if _tassel_tex != null:
			play_fly_to_inventory(Vector2(320.0, 180.0), _tassel_tex, Vector2(1.0, 1.0))
		if gs.has_item("dreamcatcher_incomplete"):
			gs.set_objective("Open Bag [B] and join the Tassel with Mom's Dreamcatcher!")
			gs.say("Girl", "Found the missing crimson tassel! Press B to join it with Mom's half dreamcatcher!")
		else:
			gs.set_objective("Find Mom's half Dreamcatcher in the Living Room box, then join them in Bag [B]!")
			gs.say("Girl", "Found the missing crimson tassel! Now I need Mom's half dreamcatcher from the Living Room.")
	_close_suitcase_modal()


func _hang_dreamcatcher() -> void:
	var gs := _get_game_state()
	if gs == null or not bool(gs.dreamcatcher_restored) or bool(gs.dreamcatcher_hung):
		return
	gs.dreamcatcher_hung = true
	gs.remove_item("dreamcatcher_restored")
	_play_sfx("ui", "success")
	gs.set_objective("Mom's whole Dreamcatcher is back on the wall!")
	gs.say("Girl", "Mom's dreamcatcher is finally whole and hanging safely on my wall.")
	if _backdrop != null:
		_backdrop.queue_redraw()


func _close_suitcase_modal() -> void:
	_modal_open = false
	if _suitcase_modal != null and is_instance_valid(_suitcase_modal):
		_suitcase_modal.queue_free()
	_suitcase_modal = null


func _draw_bedroom_ladder(canvas: Node2D) -> void:
	var lx := 480.0
	var top_y := 32.0
	var bot_y := 146.0
	canvas.draw_rect(Rect2(lx - 6.0, top_y - 12.0, 36.0, 14.0), Color("#15101c"))
	canvas.draw_rect(Rect2(lx - 6.0, top_y - 12.0, 36.0, 14.0), Color("#6b4a32"), false, 2.0)
	canvas.draw_rect(Rect2(lx, top_y, 3.0, bot_y - top_y), Color("#8f643e"))
	canvas.draw_rect(Rect2(lx + 21.0, top_y, 3.0, bot_y - top_y), Color("#8f643e"))
	var ry := top_y + 10.0
	while ry < bot_y - 4.0:
		canvas.draw_rect(Rect2(lx + 3.0, ry, 18.0, 3.0), Color("#b58456"))
		ry += 14.0
