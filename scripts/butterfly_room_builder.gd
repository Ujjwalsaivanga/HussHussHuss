class_name ButterflyRoomBuilder
extends Node2D

var clock_pendulum: Polygon2D
var door_led: Polygon2D
var window_glass: Polygon2D
var curtain_left: Polygon2D
var curtain_right: Polygon2D
var hidden_symbol: Node2D
var compartment_door: Polygon2D

func build_room(parent: Node2D) -> void:
	# Outer warm border (matches interior_shop_reference.jpg)
	_rect(parent, Rect2(0, 0, 1280, 720), Color("#59372a"))
	_rect(parent, Rect2(14, 14, 1252, 692), Color("#8f5d47"))

	# Back wall wallpaper (y: 26..188)
	_rect(parent, Rect2(26, 26, 1228, 162), Color("#e5cb9b"))
	for x in range(34, 1244, 28):
		_rect(parent, Rect2(x, 26, 10, 162), Color("#d8bc86"))
	# Baseboard & top trim
	_rect(parent, Rect2(26, 26, 1228, 12), Color("#6e4332"))
	_rect(parent, Rect2(26, 174, 1228, 14), Color("#7b4d38"))

	# Wooden plank floor (y: 188..690)
	_rect(parent, Rect2(26, 188, 1228, 502), Color("#9b6950"))
	for row in range(12):
		var py := 188 + row * 42
		if row % 2 == 1:
			_rect(parent, Rect2(26, py, 1228, 42), Color("#8e5e46"))
		_rect(parent, Rect2(26, py, 1228, 3), Color("#633b2b"))
		var offset := (row % 2) * 90
		for px in range(120 + offset, 1220, 180):
			_rect(parent, Rect2(px, py, 3, 42), Color("#633b2b"))

	# Framed artwork on back-left wall
	_sprite(parent, "res://assets/butterfly_effect_room_assets/03_bedroom/18_framed_artwork.png", Vector2(118, 92), Vector2(0.45, 0.45))

	# Wall Clock (center-left wall)
	_rect(parent, Rect2(445, 52, 44, 62), Color("#5e392a"))
	_rect(parent, Rect2(451, 58, 32, 32), Color("#f6ebd4"))
	clock_pendulum = Polygon2D.new()
	clock_pendulum.polygon = PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(4, 24), Vector2(-4, 24)])
	clock_pendulum.color = Color("#e0b14c")
	clock_pendulum.position = Vector2(467, 94)
	parent.add_child(clock_pendulum)

	# Hidden Wall Symbol (revealed by Floor Lamp in Puzzle 3)
	hidden_symbol = Node2D.new()
	hidden_symbol.position = Vector2(720, 108)
	hidden_symbol.modulate.a = 0.08
	parent.add_child(hidden_symbol)
	var sym_bg := Polygon2D.new()
	sym_bg.polygon = PackedVector2Array([Vector2(-24, -24), Vector2(24, -24), Vector2(24, 24), Vector2(-24, 24)])
	sym_bg.color = Color("#5d3b2b")
	hidden_symbol.add_child(sym_bg)
	var sym_star := Polygon2D.new()
	sym_star.polygon = PackedVector2Array([Vector2(0, -16), Vector2(14, 0), Vector2(0, 16), Vector2(-14, 0)])
	sym_star.color = Color("#ffe073")
	hidden_symbol.add_child(sym_star)

	# Small wall compartment next to symbol
	_rect(parent, Rect2(768, 92, 36, 36), Color("#4e3124"))
	compartment_door = Polygon2D.new()
	compartment_door.polygon = PackedVector2Array([Vector2(0, 0), Vector2(32, 0), Vector2(32, 32), Vector2(0, 32)])
	compartment_door.color = Color("#8f5d47")
	compartment_door.position = Vector2(770, 94)
	parent.add_child(compartment_door)

	# Window (center-right wall, opens in Puzzle 4)
	_rect(parent, Rect2(860, 48, 128, 96), Color("#5d3a2c"))
	window_glass = Polygon2D.new()
	window_glass.polygon = PackedVector2Array([Vector2(0, 0), Vector2(112, 0), Vector2(112, 80), Vector2(0, 80)])
	window_glass.color = Color("#b8dff0")
	window_glass.position = Vector2(868, 56)
	parent.add_child(window_glass)

	curtain_left = Polygon2D.new()
	curtain_left.polygon = PackedVector2Array([Vector2(0, 0), Vector2(28, 0), Vector2(28, 86), Vector2(0, 86)])
	curtain_left.color = Color("#c86b5e")
	curtain_left.position = Vector2(866, 52)
	parent.add_child(curtain_left)

	curtain_right = Polygon2D.new()
	curtain_right.polygon = PackedVector2Array([Vector2(0, 0), Vector2(28, 0), Vector2(28, 86), Vector2(0, 86)])
	curtain_right.color = Color("#c86b5e")
	curtain_right.position = Vector2(954, 52)
	parent.add_child(curtain_right)

	# Exit Door (right side of back wall, like interior_shop_reference.jpg)
	_rect(parent, Rect2(1078, 44, 86, 144), Color("#6a4232"))
	_rect(parent, Rect2(1086, 52, 70, 134), Color("#f4ede2"))
	_rect(parent, Rect2(1096, 62, 50, 46), Color("#dfd3c3"))
	_rect(parent, Rect2(1096, 120, 50, 52), Color("#dfd3c3"))
	_rect(parent, Rect2(1142, 114, 10, 6), Color("#d9a441"))

	# Electronic lock LED beside Exit Door
	_rect(parent, Rect2(1050, 96, 20, 28), Color("#303642"))
	door_led = Polygon2D.new()
	door_led.polygon = PackedVector2Array([Vector2(-5, -5), Vector2(5, -5), Vector2(5, 5), Vector2(-5, 5)])
	door_led.color = Color("#e85d56")
	door_led.position = Vector2(1060, 110)
	parent.add_child(door_led)

	# Warm afternoon sunbeams on floor (inspired by interior_shop_reference.jpg)
	var beam1 := Polygon2D.new()
	beam1.polygon = PackedVector2Array([Vector2(180, 460), Vector2(490, 460), Vector2(430, 640), Vector2(120, 640)])
	beam1.color = Color(1.0, 0.91, 0.72, 0.14)
	parent.add_child(beam1)

	var beam2 := Polygon2D.new()
	beam2.polygon = PackedVector2Array([Vector2(890, 490), Vector2(1050, 490), Vector2(1020, 630), Vector2(860, 630)])
	beam2.color = Color(1.0, 0.91, 0.72, 0.14)
	parent.add_child(beam2)

	# Room boundary colliders
	_wall(parent, Rect2(0, 0, 1280, 186))
	_wall(parent, Rect2(0, 676, 1280, 44))
	_wall(parent, Rect2(0, 0, 32, 720))
	_wall(parent, Rect2(1248, 0, 32, 720))

func _rect(parent: Node2D, r: Rect2, col: Color) -> void:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([
		Vector2(r.position.x, r.position.y),
		Vector2(r.end.x, r.position.y),
		Vector2(r.end.x, r.end.y),
		Vector2(r.position.x, r.end.y),
	])
	p.color = col
	parent.add_child(p)

func _sprite(parent: Node2D, path: String, pos: Vector2, sc: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.position = pos
	s.scale = sc
	parent.add_child(s)
	return s

func _wall(parent: Node2D, r: Rect2) -> void:
	var body := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var bs := RectangleShape2D.new()
	bs.size = r.size
	cs.shape = bs
	body.position = r.position + r.size * 0.5
	body.add_child(cs)
	parent.add_child(body)
