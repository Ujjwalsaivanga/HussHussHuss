extends Node2D

const ButterflyPlayer = preload("res://scripts/butterfly_player.gd")
const ButterflyCat = preload("res://scripts/butterfly_cat.gd")
const ButterflyRoomBuilder = preload("res://scripts/butterfly_room_builder.gd")
const ButterflyHUD = preload("res://scripts/butterfly_hud.gd")

const RIDDLES := [
	{"title": "Riddle 01 — The Misplaced Thing", "text": "I have a spine but no bones. Put me where I belong."},
	{"title": "Riddle 02 — The Balance", "text": "Too much on one side, too little on the other. Move the weight until neither side is stronger."},
	{"title": "Riddle 03 — The Hidden Key", "text": "I hide behind the stories you have read. Move what holds them, and find what fell."},
	{"title": "Riddle 04 — Light & Shadow", "text": "I have no shape of my own, yet I follow everything. Shine light where the wall keeps a secret."},
	{"title": "Riddle 05 — The Magnet", "text": "I pull without touching. Bring together what cannot resist me, and feed the window latch."},
	{"title": "Riddle 06 — The Wind", "text": "You cannot see me, but I move everything. Clear my path from the window to the pinwheel."},
	{"title": "Final Riddle — The Exit", "text": "What began with one misplaced thing must now bring everything together at the door."},
]

@onready var hud: ButterflyHUD = $ButterflyHUD

var _room_pivot: Node2D
var _ysort: Node2D
var _builder: ButterflyRoomBuilder
var _player: ButterflyPlayer
var _cat: ButterflyCat

# Stage & Persistent State
var _stage: int = 0 # 0..6, 7 = complete
var _room_tilt_deg: float = 0.0
var _book_carried: bool = false
var _book_node: Sprite2D
var _stone_node: Polygon2D
var _bookshelf: Sprite2D
var _bookshelf_shifted: bool = false
var _side_table: Sprite2D
var _side_table_moved: bool = false
var _key_node: Sprite2D
var _key_revealed: bool = false
var _has_key: bool = false

var _lamp_node: Sprite2D
var _lamp_on: bool = false
var _lamp_angle_deg: float = -20.0 # -90 points up-right at symbol
var _lamp_cone: Polygon2D
var _symbol_revealed: bool = false
var _magnet_node: Polygon2D
var _has_magnet: bool = false
var _metal_nodes: Array[Dictionary] = []
var _metal_collected: int = 0
var _window_open: bool = false
var _wind_lines: Array[Polygon2D] = []
var _pinwheel: Node2D
var _pinwheel_spin_t: float = 0.0
var _lock_powered: bool = false

# Movable/weighted objects
var _carried_obj: Dictionary = {}
var _movables: Array[Dictionary] = []
var _dust_motes: Array[Dictionary] = []

func _ready() -> void:
	_room_pivot = Node2D.new()
	_room_pivot.position = Vector2(640, 360)
	add_child(_room_pivot)

	var world_offset := Node2D.new()
	world_offset.position = Vector2(-640, -360)
	_room_pivot.add_child(world_offset)

	_builder = ButterflyRoomBuilder.new()
	add_child(_builder)
	_builder.build_room(world_offset)

	_ysort = Node2D.new()
	_ysort.y_sort_enabled = true
	world_offset.add_child(_ysort)

	_populate_furniture()

	_player = ButterflyPlayer.new()
	_player.position = Vector2(210, 440)
	_ysort.add_child(_player)
	_player.interact_pressed.connect(_on_interact)
	_player.alt_pressed.connect(_on_alt_action)

	_cat = ButterflyCat.new()
	_cat.position = Vector2(160, 455)
	_cat.target = _player
	_ysort.add_child(_cat)

	_set_stage(0)
	_update_hud_inv()

func _add_decor(path: String, pos: Vector2, sc: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.position = pos
	s.scale = sc
	_ysort.add_child(s)
	return s

func _add_movable(id: String, label: String, path: String, pos: Vector2, sc: Vector2, weight: float) -> Dictionary:
	var s := _add_decor(path, pos, sc)
	var d := {"id": id, "label": label, "node": s, "weight": weight}
	_movables.append(d)
	return d

func _populate_furniture() -> void:
	# Cozy bedroom decor (matching interior_shop_reference.jpg warmth)
	_add_decor("res://assets/butterfly_effect_room_assets/03_bedroom/32_small_rug.png", Vector2(260, 470), Vector2(0.85, 0.85))
	_add_decor("res://assets/butterfly_effect_room_assets/04_living_room/22_rectangular_rug.png", Vector2(740, 460), Vector2(0.95, 0.85))
	_add_decor("res://assets/butterfly_effect_room_assets/03_bedroom/01_double_bed.png", Vector2(145, 290), Vector2(0.62, 0.62))
	_add_decor("res://assets/butterfly_effect_room_assets/03_bedroom/13_brown_teddy_bear.png", Vector2(125, 262), Vector2(0.32, 0.32))
	_add_decor("res://assets/butterfly_effect_room_assets/03_bedroom/02_bedside_dresser.png", Vector2(88, 495), Vector2(0.48, 0.48))
	_add_decor("res://assets/butterfly_effect_room_assets/04_living_room/01_orange_two_seater_sofa.png", Vector2(220, 610), Vector2(0.58, 0.58))

	# Bookshelf & Side Table (Stage 2)
	_bookshelf = _add_decor("res://assets/butterfly_effect_room_assets/04_living_room/02_wooden_bookshelf.png", Vector2(360, 200), Vector2(0.55, 0.55))
	_side_table = _add_decor("res://assets/butterfly_effect_room_assets/04_living_room/03_wooden_side_table.png", Vector2(455, 232), Vector2(0.45, 0.45))

	# Study Desk & Pinwheel
	_add_decor("res://assets/butterfly_effect_room_assets/02_kitchen/03_kitchen_countertop.png", Vector2(775, 275), Vector2(0.56, 0.56))
	_pinwheel = Node2D.new()
	_pinwheel.position = Vector2(785, 235)
	_ysort.add_child(_pinwheel)
	var stick := Polygon2D.new()
	stick.polygon = PackedVector2Array([Vector2(-2, 0), Vector2(2, 0), Vector2(2, 26), Vector2(-2, 26)])
	stick.color = Color("#7b4d38")
	_pinwheel.add_child(stick)
	for i in range(4):
		var blade := Polygon2D.new()
		blade.polygon = PackedVector2Array([Vector2(0, 0), Vector2(14, -6), Vector2(18, 4)])
		blade.color = Color("#ff8a7a") if i % 2 == 0 else Color("#ffd166")
		blade.rotation = i * PI * 0.5
		_pinwheel.add_child(blade)

	# Misplaced Book (Stage 0)
	_book_node = _add_decor("res://assets/butterfly_effect_room_assets/03_bedroom/22_blue_green_book.png", Vector2(265, 510), Vector2(0.38, 0.38))

	# Decorative Stone Pivot (appears when book is returned)
	_stone_node = Polygon2D.new()
	_stone_node.polygon = PackedVector2Array([Vector2(-14, 0), Vector2(0, -16), Vector2(14, 0), Vector2(8, 10), Vector2(-8, 10)])
	_stone_node.color = Color("#8f95a3")
	_stone_node.position = Vector2(360, 150)
	_stone_node.visible = false
	_ysort.add_child(_stone_node)

	# Hidden Key behind bookshelf (Stage 2)
	_key_node = _add_decor("res://assets/butterfly_effect_room_assets/01_attic_room/11_chest_trinkets.png", Vector2(358, 198), Vector2(0.28, 0.28))
	_key_node.visible = false

	# Floor Lamp & Light Cone (Stage 3)
	_lamp_node = _add_decor("res://assets/butterfly_effect_room_assets/03_bedroom/05_floor_lamp.png", Vector2(675, 255), Vector2(0.55, 0.55))
	_lamp_cone = Polygon2D.new()
	_lamp_cone.polygon = PackedVector2Array([Vector2(0, 0), Vector2(210, -55), Vector2(210, 55)])
	_lamp_cone.color = Color(1.0, 0.93, 0.62, 0.30)
	_lamp_cone.position = Vector2(0, -48)
	_lamp_cone.rotation_degrees = _lamp_angle_deg
	_lamp_cone.visible = false
	_lamp_node.add_child(_lamp_cone)

	# Magnet in wall compartment (Stage 4)
	_magnet_node = Polygon2D.new()
	_magnet_node.polygon = PackedVector2Array([Vector2(-10, -10), Vector2(10, -10), Vector2(10, 10), Vector2(-10, 10)])
	_magnet_node.color = Color("#e85252")
	_magnet_node.position = Vector2(786, 178)
	_magnet_node.visible = false
	_ysort.add_child(_magnet_node)

	# 3 Metal Pieces (Stage 4)
	for mp in [Vector2(560, 535), Vector2(860, 545), Vector2(1035, 425)]:
		var m := Polygon2D.new()
		m.polygon = PackedVector2Array([Vector2(-8, -4), Vector2(8, -4), Vector2(8, 4), Vector2(-8, 4)])
		m.color = Color("#b8c8db")
		m.position = mp
		_ysort.add_child(m)
		_metal_nodes.append({"node": m, "collected": false})

	# Wind lines (Stage 5)
	for i in range(4):
		var wl := Polygon2D.new()
		wl.polygon = PackedVector2Array([Vector2(-24, -2), Vector2(24, -2), Vector2(24, 2), Vector2(-24, 2)])
		wl.color = Color(0.82, 0.96, 1.0, 0.55)
		wl.position = Vector2(920 - i * 38, 170 + i * 18)
		wl.rotation_degrees = -26.0
		wl.visible = false
		_ysort.add_child(wl)
		_wind_lines.append(wl)

	# Movable Weighted Objects (used in Stage 1 Balance & Stage 5 Wind!)
	_add_movable("storage_box", "Storage Box (3)", "res://assets/butterfly_effect_room_assets/01_attic_room/05_small_storage_box.png", Vector2(245, 390), Vector2(0.45, 0.45), 3.0)
	_add_movable("books_stack", "Stack of Books (2)", "res://assets/butterfly_effect_room_assets/03_bedroom/21_stack_of_books.png", Vector2(410, 480), Vector2(0.42, 0.42), 2.0)
	_add_movable("stool", "Wooden Stool (2)", "res://assets/butterfly_effect_room_assets/04_living_room/04_small_folding_stool.png", Vector2(510, 415), Vector2(0.42, 0.42), 2.0)
	_add_movable("plant", "Potted Plant (2)", "res://assets/butterfly_effect_room_assets/04_living_room/13_small_potted_plant.png", Vector2(870, 470), Vector2(0.45, 0.45), 2.0)
	_add_movable("crate", "Large Crate (4)", "res://assets/butterfly_effect_room_assets/01_attic_room/02_large_wooden_crate.png", Vector2(885, 255), Vector2(0.55, 0.55), 4.0)

	# Floating dust motes in afternoon sunbeams
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in range(14):
		var mote := Polygon2D.new()
		mote.polygon = PackedVector2Array([Vector2(-2, -2), Vector2(2, -2), Vector2(2, 2), Vector2(-2, 2)])
		mote.color = Color(1.0, 0.95, 0.78, 0.48)
		var base_pos := Vector2(rng.randf_range(160.0, 460.0), rng.randf_range(460.0, 620.0)) if i < 9 else Vector2(rng.randf_range(880.0, 1030.0), rng.randf_range(490.0, 620.0))
		mote.position = base_pos
		_ysort.add_child(mote)
		_dust_motes.append({"node": mote, "base": base_pos, "phase": rng.randf_range(0.0, TAU)})

func _set_stage(s: int) -> void:
	_stage = s
	if s < RIDDLES.size():
		hud.set_riddle(RIDDLES[s]["title"], RIDDLES[s]["text"], s + 1)

func _update_hud_inv() -> void:
	hud.update_inventory(_has_key, _has_magnet, _metal_collected, _lock_powered)

func _on_alt_action() -> void:
	# [Q] rotates the floor lamp if nearby
	if _player.global_position.distance_to(_lamp_node.global_position) < 95.0:
		_lamp_angle_deg = wrapf(_lamp_angle_deg - 25.0, -160.0, 20.0)
		_lamp_cone.rotation_degrees = _lamp_angle_deg
		_check_lamp_aim()

func _on_interact() -> void:
	if _stage >= 7:
		return

	# Drop carried movable object
	if not _carried_obj.is_empty():
		var obj_node: Sprite2D = _carried_obj["node"]
		obj_node.reparent(_ysort)
		obj_node.position = _player.position + Vector2(0, 10)
		obj_node.scale *= 1.15
		_carried_obj = {}
		return

	var p := _player.position

	# Stage 0: Misplaced Book -> Bookshelf
	if _stage == 0:
		if not _book_carried and p.distance_to(_book_node.position) < 75.0:
			_book_carried = true
			_book_node.reparent(_player.get_hold_anchor())
			_book_node.position = Vector2.ZERO
			hud.show_toast("Picked up the misplaced book!", 2.0)
			return
		if _book_carried and p.distance_to(_bookshelf.position) < 110.0:
			_book_carried = false
			_book_node.reparent(_ysort)
			_book_node.position = _bookshelf.position + Vector2(-12, -16)
			_stone_node.visible = true
			var tw := create_tween()
			tw.tween_property(_stone_node, "position", Vector2(640, 240), 0.7).set_trans(Tween.TRANS_BOUNCE)
			_cat.meow("Meow! The floor is tilting!")
			hud.show_toast("A decorative stone rolled into the center pivot!", 2.8)
			_set_stage(1)
			return

	# Stage 2: Move Side Table, Shift Bookshelf, Grab Key
	if _stage >= 2 and not _side_table_moved and p.distance_to(_side_table.position) < 95.0:
		_side_table_moved = true
		var tw := create_tween()
		tw.tween_property(_side_table, "position", Vector2(545, 295), 0.45)
		hud.show_toast("Moved the side table! A lamp switch is exposed.", 2.4)
		return
	if _stage >= 2 and not _bookshelf_shifted and p.distance_to(_bookshelf.position) < 110.0:
		_bookshelf_shifted = true
		var tw := create_tween()
		tw.tween_property(_bookshelf, "position", Vector2(280, 200), 0.5)
		_key_node.visible = true
		_key_revealed = true
		hud.show_toast("Shifted the bookshelf—the fallen key glints behind it!", 2.6)
		return
	if _key_revealed and not _has_key and p.distance_to(_key_node.position) < 85.0:
		_has_key = true
		_key_node.visible = false
		_update_hud_inv()
		hud.show_toast("Collected the Brass Key!", 2.4)
		if _stage == 2:
			_set_stage(3)
		return

	# Stage 3: Toggle Floor Lamp
	if _stage >= 3 and p.distance_to(_lamp_node.position) < 95.0:
		_lamp_on = not _lamp_on
		_lamp_cone.visible = _lamp_on
		_check_lamp_aim()
		return

	# Stage 4: Grab Magnet & Feed Window Latch
	if _symbol_revealed and not _has_magnet and p.distance_to(_magnet_node.position) < 95.0:
		_has_magnet = true
		_magnet_node.visible = false
		_update_hud_inv()
		hud.show_toast("Picked up the Magnet! Walk near metal pieces.", 2.6)
		return
	if _stage == 4 and _has_magnet and _metal_collected >= 3 and p.distance_to(Vector2(924, 195)) < 105.0:
		_window_open = true
		_builder.curtain_left.position.x -= 16
		_builder.curtain_right.position.x += 16
		for wl in _wind_lines:
			wl.visible = true
		_cat.meow("Brrr! Fresh breeze!")
		hud.show_toast("Window latched open! Wind rushes into the room.", 2.8)
		_set_stage(5)
		return

	# Stage 6: Exit Door
	if p.distance_to(Vector2(1120, 195)) < 105.0:
		if _has_key and _lock_powered:
			_stage = 7
			hud.set_riddle("LEVEL COMPLETE", "One small move changed everything.", 8)
			hud.show_toast("LEVEL COMPLETE — You escaped the room! Press [R] to replay.", 6.0)
			_cat.meow("Purrfect!")
		elif not _lock_powered:
			hud.show_toast("The electronic door lock has no power yet.", 2.2)
		else:
			hud.show_toast("The door is powered, but you still need the Brass Key!", 2.2)
		return

	# Otherwise pick up nearest movable weighted object
	var best := _find_nearest_movable(85.0)
	if not best.is_empty():
		_carried_obj = best
		var obj_node: Sprite2D = best["node"]
		obj_node.reparent(_player.get_hold_anchor())
		obj_node.position = Vector2.ZERO
		obj_node.scale /= 1.15

func _find_nearest_movable(max_d: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_d
	for m in _movables:
		var d := _player.position.distance_to(m["node"].position)
		if d < best_d:
			best_d = d
			best = m
	return best

func _check_lamp_aim() -> void:
	if _lamp_on and not _symbol_revealed and _lamp_angle_deg <= -60.0 and _lamp_angle_deg >= -125.0:
		_symbol_revealed = true
		_builder.hidden_symbol.modulate.a = 1.0
		_builder.compartment_door.visible = false
		_magnet_node.visible = true
		hud.show_toast("Hidden symbol revealed! A wall compartment opened!", 2.8)
		_cat.meow("Ooh, shiny magnet!")
		if _stage == 3:
			_set_stage(4)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		get_tree().reload_current_scene()

func _process(delta: float) -> void:
	# Gentle sunbeam dust motes
	var sec := Time.get_ticks_msec() * 0.001
	for dm in _dust_motes:
		var n: Polygon2D = dm["node"]
		var b: Vector2 = dm["base"]
		var ph: float = dm["phase"]
		n.position = b + Vector2(sin(sec * 0.7 + ph) * 8.0, cos(sec * 0.5 + ph) * 5.0)
	# Stage 1: Room Balance Physics (Torque = Weight * Distance from x=640)
	if _stage == 1:
		var left_t := 0.0
		var right_t := 0.0
		for m in _movables:
			var mx: float = m["node"].global_position.x - 640.0
			var dist := absf(mx) / 120.0
			if mx < 0.0:
				left_t += m["weight"] * dist
			else:
				right_t += m["weight"] * dist
		var diff := right_t - left_t
		var target_tilt := clampf(diff * 0.45, -4.5, 4.5)
		_room_tilt_deg = lerpf(_room_tilt_deg, target_tilt, 4.0 * delta)
		_room_pivot.rotation_degrees = _room_tilt_deg
		hud.show_balance(true, left_t, right_t, _room_tilt_deg)

		if absf(diff) <= 1.8 and _carried_obj.is_empty():
			_room_tilt_deg = 0.0
			_room_pivot.rotation_degrees = 0.0
			hud.show_balance(false, left_t, right_t, 0.0)
			hud.show_toast("Balanced! The wall clock ticks and knocks a key behind the bookshelf!", 3.2)
			_cat.meow("Steady!")
			_set_stage(2)
	else:
		_room_pivot.rotation_degrees = lerpf(_room_pivot.rotation_degrees, 0.0, 5.0 * delta)
		hud.show_balance(false, 0, 0, 0)

	# Clock pendulum swings once Stage >= 2
	if _stage >= 2:
		_builder.clock_pendulum.rotation = sin(Time.get_ticks_msec() * 0.004) * 0.25

	# Magnet attraction in Stage 4
	if _has_magnet and _metal_collected < 3:
		for m in _metal_nodes:
			if m["collected"]:
				continue
			var node: Polygon2D = m["node"]
			var d := _player.position.distance_to(node.position)
			if d < 120.0:
				node.position = node.position.lerp(_player.position, 8.0 * delta)
				if d < 26.0:
					m["collected"] = true
					node.visible = false
					_metal_collected += 1
					_update_hud_inv()
					hud.show_toast("Metal piece attracted! (%d/3)" % _metal_collected, 1.8)

	# Wind & Pinwheel in Stage 5
	if _window_open and not _lock_powered:
		var crate_blocking := false
		for m in _movables:
			if m["id"] == "crate":
				var cp: Vector2 = m["node"].position
				if cp.x > 760.0 and cp.x < 960.0 and cp.y < 330.0:
					crate_blocking = true
		for i in range(_wind_lines.size()):
			var wl := _wind_lines[i]
			wl.position.x -= 95.0 * delta
			wl.position.y += 45.0 * delta
			if wl.position.x < (810.0 if crate_blocking else 760.0):
				wl.position = Vector2(930 - i * 18, 160 + i * 10)
		if not crate_blocking:
			_pinwheel.rotation += 9.0 * delta
			_pinwheel_spin_t += delta
			if _pinwheel_spin_t >= 1.5:
				_lock_powered = true
				_builder.door_led.color = Color("#59e88a")
				_update_hud_inv()
				hud.show_toast("The pinwheel powered the electronic door lock!", 3.0)
				_set_stage(6)
	elif _lock_powered:
		_pinwheel.rotation += 6.0 * delta

	_update_prompt()

func _update_prompt() -> void:
	if not _carried_obj.is_empty():
		hud.set_prompt("[E] Put down %s" % _carried_obj["label"])
		return
	var p := _player.position
	if _stage == 0 and not _book_carried and p.distance_to(_book_node.position) < 75.0:
		hud.set_prompt("[E] Pick up Misplaced Book")
	elif _stage == 0 and _book_carried and p.distance_to(_bookshelf.position) < 110.0:
		hud.set_prompt("[E] Return Book to Bookshelf")
	elif _stage >= 2 and not _side_table_moved and p.distance_to(_side_table.position) < 95.0:
		hud.set_prompt("[E] Move Side Table")
	elif _stage >= 2 and not _bookshelf_shifted and p.distance_to(_bookshelf.position) < 110.0:
		hud.set_prompt("[E] Shift Bookshelf")
	elif _key_revealed and not _has_key and p.distance_to(_key_node.position) < 85.0:
		hud.set_prompt("[E] Collect Brass Key")
	elif _stage >= 3 and p.distance_to(_lamp_node.position) < 95.0:
		hud.set_prompt("[E] Toggle Lamp  |  [Q] Rotate Light")
	elif _symbol_revealed and not _has_magnet and p.distance_to(_magnet_node.position) < 95.0:
		hud.set_prompt("[E] Take Magnet")
	elif _stage == 4 and _has_magnet and _metal_collected >= 3 and p.distance_to(Vector2(924, 195)) < 105.0:
		hud.set_prompt("[E] Place Metal Pieces in Window Latch")
	elif p.distance_to(Vector2(1120, 195)) < 105.0:
		hud.set_prompt("[E] Unlock & Exit Door")
	else:
		var near := _find_nearest_movable(85.0)
		if not near.is_empty():
			hud.set_prompt("[E] Move %s" % near["label"])
		else:
			hud.set_prompt("")
