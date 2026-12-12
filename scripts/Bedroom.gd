extends RoomBase

const LADDER_POS := Vector2(492.0, 154.0)
const DOOR_POS := Vector2(76.0, 154.0)

var _tex := {}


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
	if _backdrop != null:
		_backdrop.queue_redraw()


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
