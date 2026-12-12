extends RoomBase

const LEFT_DOOR_POS := Vector2(68.0, 156.0)

var _tex := {}


func _ready() -> void:
	room_id = "kitchen"
	room_title = "Kitchen"
	default_spawn = Vector2(74.0, 174.0)
	default_facing = Vector2.RIGHT

	_exits = [
		{
			"pos": LEFT_DOOR_POS,
			"radius": 38.0,
			"label": "E - Return to Living Room",
			"target_room": "living",
			"target_tag": "from_kitchen",
			"spawn_tag": "from_living",
			"spawn_pos": default_spawn,
		}
	]

	for key in ["top_trim", "wall", "baseboard", "floor", "clock", "shelves", "upper_cabinets", "knives", "utensils", "rug"]:
		var p: String = "res://assets/kitchen/" + String(key) + ".png"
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
	canvas.draw_rect(Rect2(0.0, 0.0, ROOM_W, ROOM_H), Color("#18141a"))

	var trim_t: Texture2D = _tex.get("top_trim", null)
	var wall_t: Texture2D = _tex.get("wall", null)
	var base_t: Texture2D = _tex.get("baseboard", null)
	var trim_h := float(trim_t.get_height()) if trim_t != null else 15.0
	var base_h := float(base_t.get_height()) if base_t != null else 10.0
	var wall_y := 20.0 + trim_h
	var wall_h := 142.0 - base_h - wall_y

	if trim_t != null:
		_draw_tiled_region(canvas, trim_t, Rect2(20.0, 20.0, 600.0, trim_h))
	if wall_t != null:
		_draw_tiled_region(canvas, wall_t, Rect2(20.0, wall_y, 600.0, wall_h))
	else:
		canvas.draw_rect(Rect2(20.0, 20.0, 600.0, 122.0), Color("#6a645a"))
	if base_t != null:
		_draw_tiled_region(canvas, base_t, Rect2(20.0, 142.0 - base_h, 600.0, base_h))

	var floor_t: Texture2D = _tex.get("floor", null)
	if floor_t != null:
		_draw_tiled_region(canvas, floor_t, FLOOR_RECT)
	else:
		canvas.draw_rect(FLOOR_RECT, Color("#9a8b78"))

	canvas.draw_rect(Rect2(20.0, 20.0, 600.0, 320.0), Color("#3a281d"), false, 4.0)

	# Left door back to Living Room & Backdoor on right
	canvas.draw_rect(Rect2(46.0, 44.0, 44.0, 98.0), Color("#1e1a24"))
	canvas.draw_rect(Rect2(46.0, 44.0, 44.0, 98.0), Color("#6b4932"), false, 3.0)
	canvas.draw_rect(Rect2(554.0, 44.0, 44.0, 98.0), Color("#4f3529"))
	canvas.draw_rect(Rect2(554.0, 44.0, 44.0, 98.0), Color("#2d1a0d"), false, 2.0)

	for wp in [
		{"tex": "clock", "pos": Vector2(106.0, 44.0)},
		{"tex": "shelves", "pos": Vector2(174.0, 48.0)},
		{"tex": "upper_cabinets", "pos": Vector2(288.0, 40.0)},
		{"tex": "knives", "pos": Vector2(304.0, 102.0)},
		{"tex": "utensils", "pos": Vector2(382.0, 102.0)},
	]:
		var wt: Texture2D = _tex.get(wp["tex"], null)
		if wt != null:
			canvas.draw_texture(wt, wp["pos"])

	var rtex: Texture2D = _tex.get("rug", null)
	if rtex != null:
		canvas.draw_texture(rtex, Vector2(350.0 - float(rtex.get_width()) * 0.5, 204.0))
