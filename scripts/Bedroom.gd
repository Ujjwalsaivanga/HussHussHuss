extends RoomBase

const LADDER_POS := Vector2(492.0, 154.0)
const DOOR_POS := Vector2(76.0, 154.0)
const LAMP_POS := Vector2(276.0, 166.0)
const LAMP_INTERACT_RADIUS := 54.0
const SHOWCASE_POS := Vector2(346.0, 188.0)
const SHOWCASE_INTERACT_RADIUS := 56.0

var _tex := {}
var _lamp_sprite: Sprite2D
var _lamp_mat: ShaderMaterial
var _lamp_modal: MiniatureTaskModal
var _lamp_won_pending_restore: bool = false
var _showcase_sprite: Sprite2D
var _showcase_mat: ShaderMaterial
var _showcase_hint_node: Node2D
var _showcase_pulse_t: float = 0.0
var _double_seq: MiniatureDoubleSequence = null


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
	if player != null:
		player.set_darkness_light_enabled(false)
	if room_world != null:
		_lamp_sprite = room_world.get_node_or_null("Prop_drawer_unit/table_lamp") as Sprite2D
		if _lamp_sprite != null:
			_lamp_mat = _make_outline_mat()
			_lamp_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_lamp_sprite.material = _lamp_mat
		var sc_body := room_world.get_node_or_null("Prop_miniature_showcase")
		if sc_body != null:
			for ch in sc_body.get_children():
				if ch is Sprite2D and (ch as Sprite2D).texture != null and (ch as Sprite2D).texture.get_height() >= 60:
					_showcase_sprite = ch as Sprite2D
					break
		if _showcase_sprite != null:
			_showcase_mat = _make_outline_mat()
			_showcase_mat.set_shader_parameter("outline_color", Color("#a8d6ff"))
			_showcase_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_showcase_sprite.material = _showcase_mat
		if sc_body != null:
			_showcase_hint_node = Node2D.new()
			_showcase_hint_node.name = "ShowcaseDoubleHint"
			_showcase_hint_node.position = Vector2(0.0, -56.0)
			_showcase_hint_node.z_index = 2
			_showcase_hint_node.visible = false
			_showcase_hint_node.draw.connect(_draw_showcase_hint)
			sc_body.add_child(_showcase_hint_node)
	if _backdrop != null:
		_backdrop.queue_redraw()


func _process(delta: float) -> void:
	super._process(delta)
	var dt := minf(delta, 0.05)
	_showcase_pulse_t += dt
	if _lamp_mat != null and player != null:
		var show_outline := not _modal_open and _can_interact_lamp() and player.global_position.distance_to(_lamp_world_pos()) <= LAMP_INTERACT_RADIUS
		_lamp_mat.set_shader_parameter("outline_alpha", 1.0 if show_outline else 0.0)
	var can_sc := _can_inspect_showcase()
	if _showcase_hint_node != null:
		_showcase_hint_node.visible = can_sc and not _modal_open
		if _showcase_hint_node.visible:
			_showcase_hint_node.queue_redraw()
	if _showcase_mat != null and player != null:
		if not _modal_open and can_sc:
			var near_sc := player.global_position.distance_to(_showcase_world_pos()) <= SHOWCASE_INTERACT_RADIUS
			if near_sc:
				_showcase_mat.set_shader_parameter("outline_color", Color("#ffe08a"))
				_showcase_mat.set_shader_parameter("outline_alpha", 1.0)
				if _dialogue_panel != null and _dialogue_panel.visible and _dialogue_label != null and "miniature showcase" in _dialogue_label.text:
					_dialogue_panel.visible = false
			else:
				_showcase_mat.set_shader_parameter("outline_color", Color("#a8d6ff"))
				_showcase_mat.set_shader_parameter("outline_alpha", 0.42 + 0.34 * sin(_showcase_pulse_t * 4.5))
		else:
			_showcase_mat.set_shader_parameter("outline_alpha", 0.0)


func _draw_showcase_hint() -> void:
	if _showcase_hint_node == null:
		return
	var pulse := 0.55 + 0.35 * sin(_showcase_pulse_t * 4.2)
	_showcase_hint_node.draw_rect(Rect2(-6.0, -14.0, 12.0, 18.0), Color(0.18, 0.09, 0.30, 0.55 * pulse))
	_showcase_hint_node.draw_rect(Rect2(-2.0, -9.0, 2.0, 2.0), Color(1.0, 0.28, 0.36, 0.85 * pulse))
	_showcase_hint_node.draw_rect(Rect2(1.0, -9.0, 2.0, 2.0), Color(1.0, 0.28, 0.36, 0.85 * pulse))


func _can_interact_lamp() -> bool:
	var gs := _get_game_state()
	if gs == null or bool(gs.lamp_puzzle_solved):
		return false
	return bool(gs.chit_collected) or gs.has_item("chit_riddle")


func _lamp_world_pos() -> Vector2:
	return room_world.to_global(LAMP_POS) if room_world != null else LAMP_POS


func _can_inspect_showcase() -> bool:
	var gs := _get_game_state()
	if gs == null or _is_restoring:
		return false
	return bool(gs.lamp_puzzle_solved) and not bool(gs.miniature_double_seen)


func _showcase_world_pos() -> Vector2:
	return room_world.to_global(SHOWCASE_POS) if room_world != null else SHOWCASE_POS


func _get_room_interactable() -> Dictionary:
	if player == null:
		return {}
	if _can_interact_lamp() and player.global_position.distance_to(_lamp_world_pos()) <= LAMP_INTERACT_RADIUS:
		return {"type": "lamp_puzzle", "label": "E / Click - Use Table Lamp (Counterbalance)"}
	if _can_inspect_showcase() and player.global_position.distance_to(_showcase_world_pos()) <= SHOWCASE_INTERACT_RADIUS:
		return {"type": "showcase_double", "label": "E / Click - Inspect Miniature Showcase"}
	return {}


func _on_room_interact(data: Dictionary) -> void:
	var t := String(data.get("type", ""))
	if t == "lamp_puzzle":
		_open_lamp_puzzle()
	elif t == "showcase_double":
		_open_miniature_double_sequence()


func _on_room_click_custom(room_local_pos: Vector2) -> bool:
	if _can_interact_lamp():
		var lamp_rect := Rect2(LAMP_POS.x - 24.0, LAMP_POS.y - 76.0, 48.0, 82.0)
		if lamp_rect.has_point(room_local_pos):
			if player != null and player.global_position.distance_to(_lamp_world_pos()) <= LAMP_INTERACT_RADIUS + 8.0:
				_open_lamp_puzzle()
			else:
				var gs := _get_game_state()
				if gs != null:
					gs.say("Girl", "I should walk closer to the table lamp.")
			return true
	if _can_inspect_showcase():
		var sc_rect := Rect2(SHOWCASE_POS.x - 32.0, SHOWCASE_POS.y - 96.0, 64.0, 102.0)
		if sc_rect.has_point(room_local_pos):
			if player != null and player.global_position.distance_to(_showcase_world_pos()) <= SHOWCASE_INTERACT_RADIUS + 8.0:
				_open_miniature_double_sequence()
			else:
				var gs := _get_game_state()
				if gs != null:
					gs.say("Girl", "I should walk closer to inspect the miniature showcase.")
			return true
	return false


func _open_miniature_double_sequence() -> void:
	if not _can_inspect_showcase():
		return
	if _double_seq != null and is_instance_valid(_double_seq):
		return
	if player != null:
		var look_dir := _showcase_world_pos() - player.global_position
		if look_dir.length_squared() > 1.0:
			player.set_facing(look_dir)
	_play_sfx("ui", "interact")
	set_modal_open(true)
	if _hud_layer != null:
		_hud_layer.visible = false
	_double_seq = MiniatureDoubleSequence.launch(self)
	_double_seq.sequence_finished.connect(_on_miniature_double_finished)


func _on_miniature_double_finished() -> void:
	_double_seq = null
	if _hud_layer != null:
		_hud_layer.visible = true
	set_modal_open(false)
	if player != null:
		player.set_emotion(Player.Emotion.FEARED)
	var gs := _get_game_state()
	if gs != null:
		gs.miniature_double_seen = true
		gs.set_objective("Head downstairs to the Living Room.")
		gs.say("Girl", "A crumpled paper ball near my feet... How did she throw something into the real world?!")


func _open_lamp_puzzle() -> void:
	if not _can_interact_lamp():
		return
	if _lamp_modal != null and is_instance_valid(_lamp_modal):
		return
	_lamp_won_pending_restore = false
	_play_sfx("ui", "interact")
	_lamp_modal = MiniatureTaskModal.launch(
		self,
		MiniaturePuzzle.Stage.SEESAW,
		Callable(self, "_on_lamp_puzzle_completed"),
		true,
		1.2
	)
	_lamp_modal.lbl_caption.text = "Counterbalance the plank with the heavy boxes, jump the hurdle, and reach the gate to restore gravity!"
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
