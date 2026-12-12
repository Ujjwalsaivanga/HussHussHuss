extends RoomBase

const LADDER_POS := Vector2(492.0, 154.0)
const DOOR_POS := Vector2(76.0, 154.0)
const LAMP_POS := Vector2(276.0, 166.0)
const LAMP_INTERACT_RADIUS := 54.0

var _tex := {}
var _lamp_sprite: Sprite2D
var _lamp_mat: ShaderMaterial
var _lamp_modal: MiniatureTaskModal
var _lamp_won_pending_restore: bool = false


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
	if _backdrop != null:
		_backdrop.queue_redraw()


func _process(delta: float) -> void:
	super._process(delta)
	if _lamp_mat != null and player != null:
		var show_outline := not _modal_open and _can_interact_lamp() and player.global_position.distance_to(_lamp_world_pos()) <= LAMP_INTERACT_RADIUS
		_lamp_mat.set_shader_parameter("outline_alpha", 1.0 if show_outline else 0.0)


func _can_interact_lamp() -> bool:
	var gs := _get_game_state()
	if gs == null or bool(gs.lamp_puzzle_solved):
		return false
	return bool(gs.chit_collected) or gs.has_item("chit_riddle")


func _lamp_world_pos() -> Vector2:
	return room_world.to_global(LAMP_POS) if room_world != null else LAMP_POS


func _get_room_interactable() -> Dictionary:
	if player == null or not _can_interact_lamp():
		return {}
	if player.global_position.distance_to(_lamp_world_pos()) <= LAMP_INTERACT_RADIUS:
		return {"type": "lamp_puzzle", "label": "E - Use Table Lamp (First Ripple)"}
	return {}


func _on_room_interact(data: Dictionary) -> void:
	if String(data.get("type", "")) == "lamp_puzzle":
		_open_lamp_puzzle()


func _on_room_click_custom(room_local_pos: Vector2) -> bool:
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
