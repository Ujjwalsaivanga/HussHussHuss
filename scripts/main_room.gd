class_name MainRoom
extends Node2D

const ROOM_HALF_W := 298.0
const DESK_X := 68.0
const DESK_HALF_W := 36.0
const DESK_TOP_Y := -36.0
const BALANCE_TOLERANCE := 135.0

var room_pivot: Node2D
var bg_canvas: Node2D
var fx_canvas: Node2D
var player: Player

# Weighted / movable props
var weighted_items: Array[Interactable] = []
var all_items: Dictionary = {}

# Named key objects
var book_red: Interactable
var stone: Interactable
var bookshelf: Interactable
var book_on_shelf_sprite: Sprite2D
var small_table: Interactable
var chair: Interactable
var backpack: Interactable
var book_stack: Interactable
var flowerpot: Interactable
var cardboard_box: Interactable
var desk: Interactable
var bed: Interactable

var wall_switch: Interactable
var lamp: Interactable
var mirror: Interactable
var wall_symbol: Interactable
var compartment: Interactable
var magnet_item: Interactable

var clock_node: Node2D
var pendulum_pivot: Node2D
var hidden_key: Interactable

var metal_pieces: Array[Interactable] = []
var wood_button: Interactable
var window_latch: Interactable
var window_node: Sprite2D
var curtains: Interactable
var fan: Interactable
var pinwheel: Interactable
var pinwheel_rotor: Node2D
var exit_door: Interactable

# Live simulation state
var current_torque: float = 0.0
var target_tilt: float = 0.0
var current_tilt: float = 0.0
var _balance_hold_timer: float = 0.0
var _symbol_lit_timer: float = 0.0
var _pinwheel_timer: float = 0.0
var _pinwheel_speed: float = 0.0
var _pendulum_time: float = 0.0
var _clock_tick_accum: float = 0.0
var _shake_amount: float = 0.0

# Raycast / light state for visual rendering
var _beam_segments: Array[PackedVector2Array] = []
var _light_hits_symbol: bool = false
var _wind_reaches_pinwheel: bool = false

# Ambient dust & loose papers
var _dust_motes: Array[Dictionary] = []
var _wind_particles: Array[Dictionary] = []
var _loose_papers: Array[Dictionary] = []
var _fly_metal_targets: Array[Dictionary] = []

signal balance_updated(torque: float, normalized: float, is_balanced: bool)
signal prompt_updated(text: String)

func _ready() -> void:
	_build_room_hierarchy()
	_populate_furniture_and_props()
	_init_particles()
	_connect_signals()
	_update_torque_and_tilt(1.0)
	SoundManager.play("riddle", -10.0)

func _build_room_hierarchy() -> void:
	# Outer dark frame background
	var backdrop := ColorRect.new()
	backdrop.color = Color("161218")
	backdrop.size = Vector2(640, 360)
	backdrop.z_index = -20
	add_child(backdrop)

	room_pivot = Node2D.new()
	room_pivot.position = Vector2(320, 308)
	add_child(room_pivot)

	bg_canvas = Node2D.new()
	bg_canvas.z_index = -10
	bg_canvas.set_script(_make_bg_draw_script())
	bg_canvas.set_meta("room", self)
	room_pivot.add_child(bg_canvas)

	_create_room_colliders()

	fx_canvas = Node2D.new()
	fx_canvas.z_index = 25
	fx_canvas.set_script(_make_fx_draw_script())
	fx_canvas.set_meta("room", self)
	room_pivot.add_child(fx_canvas)

	player = Player.new()
	player.position = Vector2(-180, 0)
	player.z_index = 15
	room_pivot.add_child(player)

func _create_room_colliders() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	room_pivot.add_child(body)

	# Floor
	_add_rect_col(body, Vector2(0, 12), Vector2(620, 24))
	# Ceiling
	_add_rect_col(body, Vector2(0, -252), Vector2(620, 16))
	# Left & right walls
	_add_rect_col(body, Vector2(-306, -120), Vector2(16, 260))
	_add_rect_col(body, Vector2(306, -120), Vector2(16, 260))

func _add_rect_col(body: StaticBody2D, pos: Vector2, sz: Vector2) -> void:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = sz
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)

func _populate_furniture_and_props() -> void:
	# 1. Bed (left)
	bed = _make_item({
		"id": "bed", "name": "Bed", "tex": "bed",
		"pos": Vector2(-238, 0), "size": Vector2(84, 38),
		"platform": true, "pw": 76.0, "py": -24.0, "inspect": true
	})
	bed.z_index = 1

	# 2. Misplaced red book on bed
	book_red = _make_item({
		"id": "book_red", "name": "Misplaced Book", "tex": "book_red",
		"pos": Vector2(-212, -24), "size": Vector2(12, 16),
		"pickup": true, "mass": 0.5
	})
	book_red.rotation_degrees = -12.0
	book_red.z_index = 8

	# 3. Bookshelf (center-left)
	bookshelf = _make_item({
		"id": "bookshelf", "name": "Bookshelf", "tex": "bookshelf",
		"pos": Vector2(-128, 0), "size": Vector2(54, 86),
		"active": true, "platform": true, "pw": 50.0, "py": -86.0
	})
	bookshelf.z_index = 2
	# Add middle walkable shelf ledge at y = -52 so player uses chair (-28) -> shelf (-52) -> top (-86)
	var mid_col := CollisionShape2D.new()
	var mid_rect := RectangleShape2D.new()
	mid_rect.size = Vector2(50, 4)
	mid_col.shape = mid_rect
	mid_col.position = Vector2(0, -50)
	mid_col.one_way_collision = true
	mid_col.one_way_collision_margin = 4.0
	bookshelf.platform_body.add_child(mid_col)

	# Visual red book slot when returned
	book_on_shelf_sprite = Sprite2D.new()
	book_on_shelf_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	book_on_shelf_sprite.texture = PixelArt.get_tex("book_red")
	book_on_shelf_sprite.position = Vector2(10, -72)
	book_on_shelf_sprite.visible = false
	bookshelf.add_child(book_on_shelf_sprite)

	# 4. Decorative Stone perched on top of bookshelf
	stone = _make_item({
		"id": "stone", "name": "Decorative Stone", "tex": "stone",
		"pos": Vector2(-110, -86), "size": Vector2(12, 10),
		"inspect": true
	})
	stone.z_index = 9

	# 5. Wall Switch (initially hidden behind small_table at x = -76)
	wall_switch = _make_item({
		"id": "wall_switch", "name": "Wall Switch", "tex": "wall_switch_off",
		"pos": Vector2(-76, -12), "size": Vector2(12, 16),
		"active": true
	})
	wall_switch.z_index = 0

	# 6. Small Table (hides wall switch, heavy weight)
	small_table = _make_item({
		"id": "small_table", "name": "Small Table", "tex": "small_table",
		"pos": Vector2(-76, 0), "size": Vector2(28, 24),
		"pickup": true, "mass": 4.0, "platform": true, "pw": 26.0, "py": -24.0,
		"blocks_light": true, "can_desk": false
	})
	small_table.z_index = 5

	# 7. Backpack (far left, heavy weight)
	backpack = _make_item({
		"id": "backpack", "name": "Backpack", "tex": "backpack",
		"pos": Vector2(-275, 0), "size": Vector2(18, 20),
		"pickup": true, "mass": 4.0
	})
	backpack.z_index = 6

	# 8. Stack of Books (center-left)
	book_stack = _make_item({
		"id": "book_stack", "name": "Stack of Books", "tex": "book_stack",
		"pos": Vector2(-42, 0), "size": Vector2(18, 16),
		"pickup": true, "mass": 2.0, "blocks_light": true
	})
	book_stack.z_index = 6

	# 9. Wall Clock with swinging pendulum (center-left upper wall)
	clock_node = Node2D.new()
	clock_node.position = Vector2(-24, -122)
	clock_node.z_index = 1
	room_pivot.add_child(clock_node)
	var clock_spr := Sprite2D.new()
	clock_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clock_spr.texture = PixelArt.get_tex("clock")
	clock_node.add_child(clock_spr)
	pendulum_pivot = Node2D.new()
	pendulum_pivot.position = Vector2(0, 8)
	clock_node.add_child(pendulum_pivot)
	var pend_spr := Sprite2D.new()
	pend_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pend_spr.texture = PixelArt.get_tex("pendulum")
	pend_spr.position = Vector2(0, 9)
	pendulum_pivot.add_child(pend_spr)

	# 10. Hidden Brass Key (appears behind upper-left bookshelf after Balance solved)
	hidden_key = _make_item({
		"id": "hidden_key", "name": "Brass Key", "tex": "key",
		"pos": Vector2(-150, -76), "size": Vector2(12, 12),
		"active": true
	})
	hidden_key.visible = false
	hidden_key.z_index = 10

	# 11. Chair (center)
	chair = _make_item({
		"id": "chair", "name": "Chair", "tex": "chair",
		"pos": Vector2(12, 0), "size": Vector2(20, 28),
		"pickup": true, "mass": 3.0, "platform": true, "pw": 18.0, "py": -28.0,
		"blocks_light": true, "can_desk": false
	})
	chair.z_index = 6

	# 12. Study Desk (center-right)
	desk = _make_item({
		"id": "desk", "name": "Study Desk", "tex": "desk",
		"pos": Vector2(DESK_X, 0), "size": Vector2(76, 36),
		"platform": true, "pw": 74.0, "py": DESK_TOP_Y, "inspect": true
	})
	desk.z_index = 2

	# 13. Desk Lamp (on left edge of desk)
	lamp = _make_item({
		"id": "lamp", "name": "Desk Lamp", "tex": "lamp_off",
		"pos": Vector2(46, DESK_TOP_Y), "size": Vector2(22, 24),
		"active": true, "rotatable": true
	})
	lamp.z_index = 7
	_update_lamp_visual()

	# 14. Mirror (wall-mounted center-right)
	mirror = _make_item({
		"id": "mirror", "name": "Wall Mirror", "tex": "mirror",
		"pos": Vector2(132, -104), "size": Vector2(16, 28),
		"active": true, "rotatable": true
	})
	mirror.z_index = 4
	_update_mirror_visual()

	# 15. Hidden Wall Symbol (high center wall)
	wall_symbol = _make_item({
		"id": "wall_symbol", "name": "Wall Carving", "tex": "symbol_dark",
		"pos": Vector2(30, -142), "size": Vector2(24, 20),
		"inspect": true
	})
	wall_symbol.z_index = 1

	# 16. Hidden Wall Compartment & Magnet
	compartment = _make_item({
		"id": "compartment", "name": "Wall Compartment", "tex": "compartment_closed",
		"pos": Vector2(158, -38), "size": Vector2(22, 22),
		"active": true
	})
	compartment.z_index = 3

	magnet_item = _make_item({
		"id": "magnet", "name": "Horseshoe Magnet", "tex": "magnet",
		"pos": Vector2(158, -42), "size": Vector2(12, 10),
		"active": true
	})
	magnet_item.visible = false
	magnet_item.z_index = 8

	# 17. Flowerpot (floor, weight + light blocker)
	flowerpot = _make_item({
		"id": "flowerpot", "name": "Flowerpot", "tex": "flowerpot",
		"pos": Vector2(128, 0), "size": Vector2(16, 22),
		"pickup": true, "mass": 2.0, "blocks_light": true, "blocks_wind": true
	})
	flowerpot.z_index = 6

	# 18. Cardboard Box (starts on right side of desk, blocks wind to pinwheel!)
	cardboard_box = _make_item({
		"id": "cardboard_box", "name": "Cardboard Box", "tex": "cardboard_box",
		"pos": Vector2(102, DESK_TOP_Y), "size": Vector2(24, 22),
		"pickup": true, "mass": 1.5, "platform": true, "pw": 22.0, "py": -22.0,
		"blocks_light": true, "blocks_wind": true
	})
	cardboard_box.z_index = 7

	# 19. Paper Pinwheel (center-right of desk)
	pinwheel = _make_item({
		"id": "pinwheel", "name": "Paper Pinwheel", "tex": "pinwheel",
		"pos": Vector2(80, DESK_TOP_Y), "size": Vector2(16, 22),
		"inspect": true
	})
	pinwheel.z_index = 6
	pinwheel_rotor = Node2D.new()
	pinwheel_rotor.position = Vector2(0, -15)
	pinwheel_rotor.set_script(_make_pinwheel_rotor_script())
	pinwheel.add_child(pinwheel_rotor)

	# 20. Magnetic Metal Pieces (3) + Non-magnetic Decoy
	var clip := _make_item({
		"id": "paperclip", "name": "Paperclip", "tex": "paperclip",
		"pos": Vector2(-192, 0), "size": Vector2(10, 8),
		"magnetic": true, "inspect": true
	})
	var pin := _make_item({
		"id": "metal_pin", "name": "Metal Pin", "tex": "metal_pin",
		"pos": Vector2(56, 0), "size": Vector2(10, 8),
		"magnetic": true, "inspect": true
	})
	var washer := _make_item({
		"id": "washer", "name": "Steel Washer", "tex": "washer",
		"pos": Vector2(228, 0), "size": Vector2(10, 8),
		"magnetic": true, "inspect": true
	})
	metal_pieces = [clip, pin, washer]
	for mp in metal_pieces:
		mp.z_index = 7

	wood_button = _make_item({
		"id": "wood_button", "name": "Wooden Button", "tex": "wood_button",
		"pos": Vector2(-254, 0), "size": Vector2(8, 6),
		"inspect": true
	})
	wood_button.z_index = 7

	# 21. Window, Curtains, Latch, Small Fan
	window_node = Sprite2D.new()
	window_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	window_node.texture = PixelArt.get_tex("window_closed")
	window_node.position = Vector2(190, -78)
	window_node.z_index = -2
	room_pivot.add_child(window_node)

	curtains = _make_item({
		"id": "curtains", "name": "Curtains", "tex": "curtain_closed",
		"pos": Vector2(190, -48), "size": Vector2(52, 60),
		"active": true
	})
	curtains.z_index = 2

	window_latch = _make_item({
		"id": "window_latch", "name": "Window Latch", "tex": "latch_off",
		"pos": Vector2(226, -34), "size": Vector2(18, 20),
		"active": true
	})
	window_latch.z_index = 3

	fan = _make_item({
		"id": "fan", "name": "Small Fan", "tex": "fan_off",
		"pos": Vector2(152, 0), "size": Vector2(20, 24),
		"active": true, "rotatable": true, "pickup": true, "mass": 1.5
	})
	fan.z_index = 7
	_update_fan_visual()

	# 22. Exit Door (far right)
	exit_door = _make_item({
		"id": "exit_door", "name": "Exit Door", "tex": "door_closed",
		"pos": Vector2(272, 0), "size": Vector2(40, 82),
		"active": true
	})
	exit_door.z_index = 2

	# Register weighted objects for torque math
	weighted_items = [backpack, small_table, book_stack, chair, flowerpot, cardboard_box, fan]
	# Note: fan initial pos = 152, mass = 1.5 -> +228 torque; let's check initial balance!
	# Initial torque: -1100 - 304 - 84 + 36 + 256 + 153 + 228 = -815 -> still strongly tilted left!

func _make_item(cfg: Dictionary) -> Interactable:
	var item := Interactable.new()
	item.object_id = cfg.get("id", "")
	item.display_name = cfg.get("name", "")
	item.mass = cfg.get("mass", 0.0)
	item.pickupable = cfg.get("pickup", false)
	item.rotatable = cfg.get("rotatable", false)
	item.activatable = cfg.get("active", false)
	item.inspect_only = cfg.get("inspect", false)
	item.blocks_light = cfg.get("blocks_light", false)
	item.blocks_wind = cfg.get("blocks_wind", false)
	item.bounds_size = cfg.get("size", Vector2(20, 20))
	item.has_platform = cfg.get("platform", false)
	item.platform_width = cfg.get("pw", 20.0)
	item.platform_top_y = cfg.get("py", -20.0)
	item.magnetic = cfg.get("magnetic", false)
	item.can_place_on_desk = cfg.get("can_desk", true)
	item.position = cfg.get("pos", Vector2.ZERO)
	room_pivot.add_child(item)
	item.setup_visual(cfg.get("tex", "stone"), true)
	all_items[item.object_id] = item
	return item

func _init_particles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(18):
		_dust_motes.append({
			"pos": Vector2(rng.randf_range(115.0, 230.0), rng.randf_range(-130.0, -10.0)),
			"speed": rng.randf_range(4.0, 11.0),
			"phase": rng.randf_range(0.0, TAU)
		})
	for i in range(22):
		_wind_particles.append({
			"pos": Vector2(rng.randf_range(40.0, 205.0), rng.randf_range(-90.0, -25.0)),
			"len": rng.randf_range(8.0, 18.0),
			"speed": rng.randf_range(65.0, 125.0)
		})
	for i in range(3):
		_loose_papers.append({
			"base_x": 124.0 + i * 26.0,
			"y": -2.0 if i != 1 else -37.0,
			"phase": float(i) * 1.4
		})

func _connect_signals() -> void:
	player.action_interact.connect(_on_player_interact)
	player.action_drop_or_rotate.connect(_on_player_drop_or_rotate)
	player.nearest_changed.connect(_on_nearest_changed)

func _on_nearest_changed(item: Interactable) -> void:
	_refresh_prompt(item)

func _refresh_prompt(item: Interactable) -> void:
	if item == null:
		if player.held_item != null:
			prompt_updated.emit("[E] Place " + player.held_item.display_name + "   [Q] Drop")
		else:
			prompt_updated.emit("")
		return

	if player.held_item != null:
		if player.held_item == book_red and item == bookshelf:
			prompt_updated.emit("[E] Return Book to Bookshelf")
			return
		prompt_updated.emit("[E] Place " + player.held_item.display_name + "   [Q] Drop")
		return

	if item == wall_switch and not GameState.switch_revealed:
		prompt_updated.emit("")
		return

	prompt_updated.emit(item.get_prompt_text(false))

func _process(delta: float) -> void:
	_update_torque_and_tilt(delta)
	_update_pendulum(delta)
	_update_light_and_symbol(delta)
	_update_magnet_attraction(delta)
	_update_wind_and_pinwheel(delta)
	_update_particles(delta)
	_update_shake(delta)
	bg_canvas.queue_redraw()
	fx_canvas.queue_redraw()

func _update_shake(delta: float) -> void:
	if _shake_amount > 0.0:
		_shake_amount = maxf(_shake_amount - delta * 14.0, 0.0)
		room_pivot.position = Vector2(320, 308) + Vector2(randf_range(-_shake_amount, _shake_amount), randf_range(-_shake_amount, _shake_amount))
	else:
		room_pivot.position = Vector2(320, 308)

func _update_torque_and_tilt(delta: float) -> void:
	current_torque = compute_torque()
	var norm := clampf(current_torque / 900.0, -1.0, 1.0)
	var is_bal := absf(current_torque) <= BALANCE_TOLERANCE

	if not GameState.stone_fell:
		target_tilt = 0.0
	elif GameState.room_balanced:
		target_tilt = 0.0
	else:
		# Smoothly tilt up to +/- 5.5 degrees
		target_tilt = deg_to_rad(norm * 5.5)

		if GameState.current_stage == GameState.Stage.BALANCE:
			if is_bal:
				_balance_hold_timer += delta
				if _balance_hold_timer >= 0.65:
					_solve_balance_puzzle()
			else:
				_balance_hold_timer = maxf(_balance_hold_timer - delta * 2.0, 0.0)

	current_tilt = lerpf(current_tilt, target_tilt, minf(delta * 4.5, 1.0))
	room_pivot.rotation = current_tilt
	player.up_direction = Vector2.UP.rotated(current_tilt)
	balance_updated.emit(current_torque, norm, is_bal)

func compute_torque() -> float:
	var total := 0.0
	for item in weighted_items:
		if item != null and not item.is_held:
			total += item.mass * item.position.x
	return total

func _update_pendulum(delta: float) -> void:
	if GameState.room_balanced:
		_pendulum_time += delta * 3.4
		pendulum_pivot.rotation = sin(_pendulum_time) * 0.28
		_clock_tick_accum += delta
		if _clock_tick_accum >= 0.92:
			_clock_tick_accum = 0.0
			SoundManager.play("tick", -22.0, randf_range(0.96, 1.04))
	else:
		pendulum_pivot.rotation = lerpf(pendulum_pivot.rotation, current_tilt * -1.4, minf(delta * 4.0, 1.0))

func _update_light_and_symbol(delta: float) -> void:
	_beam_segments.clear()
	_light_hits_symbol = false

	if not GameState.lamp_on:
		return

	var lamp_origin := lamp.position + Vector2(0, -18)
	var dirs := [
		Vector2(-0.78, 0.62).normalized(), # 0: down-left (default)
		Vector2(0.83, -0.56).normalized(), # 1: up-right -> hits mirror at (132, -104)
		Vector2(1.0, 0.05).normalized(),   # 2: right
		Vector2(-0.7, -0.7).normalized()   # 3: up-left
	]
	var dir: Vector2 = dirs[GameState.lamp_angle_idx % dirs.size()]
	var hit := _cast_light_ray(lamp_origin, dir, 360.0)
	_beam_segments.append(PackedVector2Array([lamp_origin, hit["point"]]))

	if hit["target"] == "mirror":
		var mirror_dirs := [
			Vector2(-0.98, 0.12).normalized(),  # 0: horizontal left
			Vector2(-0.91, -0.41).normalized(), # 1: up-left -> hits wall_symbol at (30, -142)
			Vector2(-0.35, 0.93).normalized(),  # 2: down-left
			Vector2(0.8, 0.6).normalized()      # 3: down-right
		]
		var bounce_dir: Vector2 = mirror_dirs[GameState.mirror_angle_idx % mirror_dirs.size()]
		var hit2 := _cast_light_ray(hit["point"] + bounce_dir * 4.0, bounce_dir, 320.0)
		_beam_segments.append(PackedVector2Array([hit["point"], hit2["point"]]))
		if hit2["target"] == "wall_symbol":
			_light_hits_symbol = true

	if GameState.current_stage == GameState.Stage.LIGHT_SHADOW and not GameState.symbol_revealed:
		if _light_hits_symbol:
			_symbol_lit_timer += delta
			if _symbol_lit_timer >= 0.45:
				_solve_light_puzzle()
		else:
			_symbol_lit_timer = maxf(_symbol_lit_timer - delta * 2.0, 0.0)

func _cast_light_ray(origin: Vector2, dir: Vector2, max_dist: float) -> Dictionary:
	var best_t := max_dist
	var best_target := ""

	# Check mirror circle/rect
	var mirror_rect := Rect2(mirror.position.x - 8, mirror.position.y - 28, 16, 28)
	var tm := _ray_rect_intersect(origin, dir, mirror_rect)
	if tm > 2.0 and tm < best_t:
		best_t = tm
		best_target = "mirror"

	# Check wall symbol rect
	var sym_rect := Rect2(wall_symbol.position.x - 12, wall_symbol.position.y - 20, 24, 20)
	var ts := _ray_rect_intersect(origin, dir, sym_rect)
	if ts > 2.0 and ts < best_t:
		best_t = ts
		best_target = "wall_symbol"

	# Check movable light blockers
	for key_id in all_items:
		var it: Interactable = all_items[key_id]
		if it.blocks_light and not it.is_held:
			var r := it.get_world_rect_in_room()
			var tb := _ray_rect_intersect(origin, dir, r)
			if tb > 2.0 and tb < best_t:
				best_t = tb
				best_target = "blocker:" + it.object_id

	# Room walls/ceiling/floor bounds
	var room_bounds := Rect2(-298, -244, 596, 244)
	var tr := _ray_exit_rect(origin, dir, room_bounds)
	if tr > 0.0 and tr < best_t:
		best_t = tr
		best_target = "wall"

	return {"point": origin + dir * best_t, "target": best_target}

func _ray_rect_intersect(ro: Vector2, rd: Vector2, rect: Rect2) -> float:
	var inv_x := 1.0 / rd.x if absf(rd.x) > 0.0001 else 1e9
	var inv_y := 1.0 / rd.y if absf(rd.y) > 0.0001 else 1e9
	var t1 := (rect.position.x - ro.x) * inv_x
	var t2 := (rect.end.x - ro.x) * inv_x
	var t3 := (rect.position.y - ro.y) * inv_y
	var t4 := (rect.end.y - ro.y) * inv_y
	var tmin := maxf(minf(t1, t2), minf(t3, t4))
	var tmax := minf(maxf(t1, t2), maxf(t3, t4))
	if tmax < 0.0 or tmin > tmax:
		return -1.0
	return tmin if tmin > 0.0 else tmax

func _ray_exit_rect(ro: Vector2, rd: Vector2, rect: Rect2) -> float:
	var best := 1e9
	if rd.x > 0.0001:
		best = minf(best, (rect.end.x - ro.x) / rd.x)
	elif rd.x < -0.0001:
		best = minf(best, (rect.position.x - ro.x) / rd.x)
	if rd.y > 0.0001:
		best = minf(best, (rect.end.y - ro.y) / rd.y)
	elif rd.y < -0.0001:
		best = minf(best, (rect.position.y - ro.y) / rd.y)
	return best

func _update_magnet_attraction(delta: float) -> void:
	# Animate metal pieces flying to player magnet
	for i in range(_fly_metal_targets.size() - 1, -1, -1):
		var entry: Dictionary = _fly_metal_targets[i]
		var mp: Interactable = entry["node"]
		entry["t"] += delta * 4.0
		mp.position = mp.position.lerp(player.position + Vector2(0, -18), minf(delta * 14.0, 1.0))
		if mp.position.distance_to(player.position + Vector2(0, -18)) < 8.0 or entry["t"] > 0.5:
			mp.visible = false
			mp.set_held(true)
			_fly_metal_targets.remove_at(i)

	if not GameState.has_magnet:
		return

	var magnet_pos := player.position + Vector2(0, -14)
	for mp in metal_pieces:
		if not mp.visible or mp.is_held:
			continue
		if GameState.metal_collected.has(mp.object_id):
			continue
		if magnet_pos.distance_to(mp.position) <= 44.0:
			GameState.add_metal_piece(mp.object_id)
			SoundManager.play("magnet", -8.0, randf_range(0.95, 1.12))
			GameState.emit_status("Magnet pulled in " + mp.display_name + " (" + str(GameState.metal_collected.size()) + "/3)!")
			_fly_metal_targets.append({"node": mp, "t": 0.0})

func _update_wind_and_pinwheel(delta: float) -> void:
	_wind_reaches_pinwheel = evaluate_airflow()

	if _wind_reaches_pinwheel:
		_pinwheel_speed = lerpf(_pinwheel_speed, 14.0, delta * 3.0)
		if GameState.current_stage == GameState.Stage.WIND and not GameState.pinwheel_activated:
			_pinwheel_timer += delta
			if _pinwheel_timer >= 1.2:
				_solve_wind_puzzle()
	else:
		_pinwheel_speed = lerpf(_pinwheel_speed, 0.8 if GameState.window_open and GameState.curtains_open else 0.0, delta * 2.5)
		_pinwheel_timer = maxf(_pinwheel_timer - delta, 0.0)

	pinwheel_rotor.rotation += _pinwheel_speed * delta

func evaluate_airflow() -> bool:
	if not GameState.window_open or not GameState.curtains_open:
		return false
	if not GameState.fan_on or GameState.fan_angle_idx != 0:
		return false
	if fan.is_held:
		return false
	# Fan must be to the right of pinwheel within reasonable horizontal reach & not blocked
	if fan.position.x <= pinwheel.position.x + 16.0 or fan.position.x > 240.0:
		return false

	# Check wind corridor from fan/window toward pinwheel for wind blockers (like cardboard_box on desk!)
	var corridor := Rect2(pinwheel.position.x + 8.0, DESK_TOP_Y - 26.0, fan.position.x - pinwheel.position.x - 16.0, 36.0)
	for key_id in all_items:
		var it: Interactable = all_items[key_id]
		if it == fan or it == pinwheel or not it.blocks_wind or it.is_held:
			continue
		if corridor.intersects(it.get_world_rect_in_room()):
			return false
	return true

func _update_particles(delta: float) -> void:
	for m in _dust_motes:
		m["phase"] += delta * 1.4
		m["pos"].y += sin(m["phase"]) * delta * 4.0
		m["pos"].x += cos(m["phase"] * 0.7) * delta * 3.0

	if GameState.window_open and GameState.curtains_open:
		var boost := 1.75 if GameState.fan_on and GameState.fan_angle_idx == 0 else 0.75
		for w in _wind_particles:
			w["pos"].x -= w["speed"] * boost * delta
			if w["pos"].x < 25.0:
				w["pos"].x = 205.0
	for lp in _loose_papers:
		lp["phase"] += delta * (7.5 if GameState.window_open and GameState.curtains_open else 1.2)

# ========================
# PLAYER INTERACTIONS
# ========================

func _on_player_interact(target: Interactable) -> void:
	if GameState.current_stage == GameState.Stage.COMPLETED:
		return

	# 1. If player is holding an object
	if player.held_item != null:
		var held := player.held_item
		# Special placement: returning misplaced book to bookshelf
		if held == book_red and target == bookshelf:
			_return_book_to_shelf()
			return
		# Otherwise place held object down cleanly
		_place_held_item()
		return

	if target == null:
		return

	# 2. Check special activatable interactions
	match target.object_id:
		"bookshelf":
			if GameState.book_returned:
				GameState.emit_status("All books sit neatly in place.")
			else:
				GameState.emit_status("One book is missing from the top shelf.")
		"wall_switch":
			if not GameState.switch_revealed:
				return
			_toggle_wall_switch()
		"lamp":
			_cycle_lamp_angle(1)
		"mirror":
			_cycle_mirror_angle(1)
		"fan":
			_toggle_fan()
		"hidden_key":
			_collect_hidden_key()
		"compartment":
			if not GameState.compartment_open:
				GameState.emit_status("A concealed panel. It seems locked by something.")
			elif not GameState.has_magnet:
				_collect_magnet()
			else:
				GameState.emit_status("The compartment is empty.")
		"magnet":
			_collect_magnet()
		"window_latch":
			_use_window_latch()
		"curtains":
			_toggle_curtains()
		"exit_door":
			_try_open_exit_door()
		_:
			if target.pickupable:
				_pick_up_item(target)
			elif target.inspect_only:
				_inspect_item(target)

func _on_player_drop_or_rotate(target: Interactable, dir: int) -> void:
	if GameState.current_stage == GameState.Stage.COMPLETED:
		return

	if player.held_item != null:
		if dir < 0:
			_drop_held_item()
		else:
			if player.held_item == fan:
				_rotate_fan(dir)
		return

	if target == null:
		return

	match target.object_id:
		"lamp":
			_cycle_lamp_angle(dir)
		"mirror":
			_cycle_mirror_angle(dir)
		"fan":
			_rotate_fan(dir)

func _pick_up_item(item: Interactable) -> void:
	GameState.record_move({
		"type": "move",
		"item_id": item.object_id,
		"pos": item.position,
		"rot": item.rotation_degrees
	})
	player.held_item = item
	item.set_held(true)
	item.rotation_degrees = 0.0
	item.z_index = 20
	SoundManager.play("pickup", -9.0)
	_check_switch_visibility()
	_refresh_prompt(player.nearest_item)

func _place_held_item() -> void:
	var item := player.held_item
	if item == null:
		return
	var target_x := clampf(player.position.x + player.facing * 14.0, -284.0, 284.0)
	var target_y := 0.0
	if item.can_place_on_desk and absf(target_x - DESK_X) <= DESK_HALF_W - 6.0 and player.position.y <= -10.0:
		target_y = DESK_TOP_Y

	item.position = Vector2(target_x, target_y)
	item.set_held(false)
	item.z_index = 6
	player.held_item = null
	SoundManager.play("drop", -9.0)
	_check_switch_visibility()
	_refresh_prompt(player.nearest_item)

func _drop_held_item() -> void:
	var item := player.held_item
	if item == null:
		return
	item.position = Vector2(clampf(player.position.x, -284.0, 284.0), 0.0)
	item.set_held(false)
	item.z_index = 6
	player.held_item = null
	SoundManager.play("drop", -10.0)
	_check_switch_visibility()
	_refresh_prompt(player.nearest_item)

func _check_switch_visibility() -> void:
	if not GameState.switch_revealed:
		if absf(small_table.position.x - (-76.0)) >= 24.0 or small_table.is_held:
			GameState.switch_revealed = true
			wall_switch.z_index = 4
			GameState.emit_status("Moving the small table uncovered a wall switch!")
			SoundManager.play("click", -10.0)

func _inspect_item(item: Interactable) -> void:
	match item.object_id:
		"stone":
			if GameState.stone_fell:
				GameState.emit_status("The heavy decorative stone acts as a fulcrum under the floor.")
			else:
				GameState.emit_status("A smooth stone balanced precariously on top of the bookshelf.")
		"wall_symbol":
			if GameState.symbol_revealed:
				GameState.emit_status("The butterfly carving glows warmly.")
			else:
				GameState.emit_status("A faint carved glyph high on the wall, obscured in shadow.")
		"pinwheel":
			if GameState.pinwheel_activated:
				GameState.emit_status("The spinning pinwheel holds down the hidden desk button.")
			else:
				GameState.emit_status("A paper pinwheel resting over a tiny spring button on the desk.")
		"wood_button":
			GameState.emit_status("An ordinary wooden button. Magnets won't affect it.")
		"paperclip", "metal_pin", "washer":
			GameState.emit_status(item.display_name + ": small metal piece. Needs something magnetic to gather.")
		"bed":
			GameState.emit_status("A cozy bed. A red book was left out of place on the blanket.")
		"desk":
			GameState.emit_status("A sturdy study desk with a lamp and a paper pinwheel.")

# ========================
# PUZZLE CONSEQUENCE STEPS
# ========================

func _return_book_to_shelf() -> void:
	if GameState.book_returned:
		return
	player.held_item = null
	book_red.visible = false
	book_red.set_held(true)
	book_on_shelf_sprite.visible = true
	GameState.book_returned = true
	SoundManager.play("book_slide", -6.0)
	GameState.emit_status("You slid the book into place... something shifted on top!")

	# Animate stone rolling off bookshelf and dropping to center pivot (0, 0)
	var tw := create_tween()
	tw.tween_property(stone, "position", Vector2(-94, -86), 0.25)
	tw.tween_property(stone, "position", Vector2(0, 0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		GameState.stone_fell = true
		_shake_amount = 4.5
		SoundManager.play("stone_roll", -5.0)
		SoundManager.play("creak", -6.0)
		GameState.emit_status("The stone fell into the center pivot! The bedroom begins to tilt!")
		GameState.advance_to(GameState.Stage.BALANCE)
		SoundManager.play("riddle", -9.0)
	)

func _solve_balance_puzzle() -> void:
	if GameState.room_balanced:
		return
	GameState.room_balanced = true
	_shake_amount = 2.0
	SoundManager.play("puzzle_solved", -7.0)
	GameState.emit_status("The floor settled level! The wall clock chimes and knocks a key behind the shelf!")

	# Animate key popping out from clock to behind upper-left bookshelf
	hidden_key.position = clock_node.position + Vector2(-8, 12)
	hidden_key.visible = true
	GameState.key_dropped = true
	var tw := create_tween()
	tw.tween_property(hidden_key, "position", Vector2(-150, -76), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		SoundManager.play("key", -10.0)
		GameState.advance_to(GameState.Stage.HIDDEN_KEY)
		SoundManager.play("riddle", -9.0)
	)

func _collect_hidden_key() -> void:
	if GameState.has_key:
		return
	# Ensure player is actually elevated (on chair/bookshelf) rather than grabbing from floor
	if player.position.y > -20.0:
		GameState.emit_status("Too high to reach from the floor! Use furniture to climb closer.")
		SoundManager.play("error", -12.0)
		return
	GameState.has_key = true
	hidden_key.visible = false
	hidden_key.set_held(true)
	GameState.inventory_changed.emit()
	SoundManager.play("key", -6.0)
	SoundManager.play("puzzle_solved", -8.0)
	_check_switch_visibility()
	GameState.emit_status("Collected the Brass Key!")
	GameState.advance_to(GameState.Stage.LIGHT_SHADOW)
	SoundManager.play("riddle", -9.0)

func _toggle_wall_switch() -> void:
	GameState.lamp_on = not GameState.lamp_on
	wall_switch.setup_visual("wall_switch_on" if GameState.lamp_on else "wall_switch_off", true)
	lamp.setup_visual("lamp_on" if GameState.lamp_on else "lamp_off", true)
	SoundManager.play("click", -7.0)
	GameState.emit_status("Desk lamp switched " + ("ON." if GameState.lamp_on else "OFF."))

func _cycle_lamp_angle(dir: int) -> void:
	GameState.lamp_angle_idx = posmod(GameState.lamp_angle_idx + dir, 4)
	_update_lamp_visual()
	SoundManager.play("click", -10.0)
	var names := ["Down-Left", "Up-Right (toward Mirror)", "Right", "Up-Left"]
	GameState.emit_status("Lamp aimed: " + names[GameState.lamp_angle_idx])

func _update_lamp_visual() -> void:
	var idx := GameState.lamp_angle_idx % 4
	lamp.sprite.flip_h = (idx == 0 or idx == 3)
	var tilts := [-12.0, -16.0, 6.0, 14.0]
	lamp.sprite.rotation_degrees = tilts[idx]

func _cycle_mirror_angle(dir: int) -> void:
	GameState.mirror_angle_idx = posmod(GameState.mirror_angle_idx + dir, 4)
	_update_mirror_visual()
	SoundManager.play("click", -10.0)
	var names := ["Left", "Up-Left (toward Wall Carving)", "Down-Left", "Down-Right"]
	GameState.emit_status("Mirror angled: " + names[GameState.mirror_angle_idx])

func _update_mirror_visual() -> void:
	var rots := [-5.0, 22.0, -32.0, 48.0]
	mirror.sprite.rotation_degrees = rots[GameState.mirror_angle_idx % rots.size()]

func _solve_light_puzzle() -> void:
	if GameState.symbol_revealed:
		return
	GameState.symbol_revealed = true
	wall_symbol.setup_visual("symbol_lit", true)
	GameState.compartment_open = true
	compartment.setup_visual("compartment_open", true)
	magnet_item.visible = true
	SoundManager.play("compartment", -6.0)
	SoundManager.play("puzzle_solved", -8.0)
	GameState.emit_status("The butterfly glyph glowed! A secret wall compartment slid open!")
	GameState.advance_to(GameState.Stage.MAGNET)
	SoundManager.play("riddle", -9.0)

func _collect_magnet() -> void:
	if GameState.has_magnet:
		return
	GameState.has_magnet = true
	magnet_item.visible = false
	magnet_item.set_held(true)
	GameState.inventory_changed.emit()
	SoundManager.play("magnet", -6.0)
	GameState.emit_status("Picked up the Horseshoe Magnet! Walk near small metal pieces to pull them in.")

func _use_window_latch() -> void:
	if GameState.window_open:
		GameState.emit_status("The window latch is already open.")
		return
	if not GameState.has_magnet or GameState.metal_collected.size() < 3:
		GameState.emit_status("Needs 3 magnetic metal pieces to bridge the counterweight (" + str(GameState.metal_collected.size()) + "/3).")
		SoundManager.play("error", -12.0)
		return
	GameState.latch_activated = true
	GameState.window_open = true
	window_latch.setup_visual("latch_on", true)
	window_node.texture = PixelArt.get_tex("window_open")
	SoundManager.play("unlock", -7.0)
	SoundManager.play("wind", -8.0)
	SoundManager.play("puzzle_solved", -8.0)
	GameState.emit_status("Window latch released! Evening wind rushes into the room.")
	GameState.advance_to(GameState.Stage.WIND)
	SoundManager.play("riddle", -9.0)

func _toggle_curtains() -> void:
	GameState.curtains_open = not GameState.curtains_open
	curtains.setup_visual("curtain_open" if GameState.curtains_open else "curtain_closed", true)
	SoundManager.play("wind" if GameState.curtains_open else "drop", -9.0)
	GameState.emit_status("Curtains " + ("tied open." if GameState.curtains_open else "drawn closed."))

func _toggle_fan() -> void:
	GameState.fan_on = not GameState.fan_on
	_update_fan_visual()
	SoundManager.play("click", -8.0)
	GameState.emit_status("Small Fan switched " + ("ON." if GameState.fan_on else "OFF."))

func _rotate_fan(dir: int) -> void:
	GameState.fan_angle_idx = posmod(GameState.fan_angle_idx + dir, 2)
	_update_fan_visual()
	SoundManager.play("click", -10.0)
	GameState.emit_status("Fan aimed " + ("Left (toward Desk)." if GameState.fan_angle_idx == 0 else "Right (toward Window)."))

func _update_fan_visual() -> void:
	fan.setup_visual("fan_on" if GameState.fan_on else "fan_off", true)
	fan.sprite.flip_h = (GameState.fan_angle_idx == 0)

func _solve_wind_puzzle() -> void:
	if GameState.pinwheel_activated:
		return
	GameState.pinwheel_activated = true
	GameState.door_power_on = true
	SoundManager.play("pinwheel", -7.0)
	SoundManager.play("puzzle_solved", -7.0)
	GameState.emit_status("The spinning pinwheel pressed the hidden desk button! Exit door power is ON.")
	GameState.advance_to(GameState.Stage.FINAL_EXIT)
	SoundManager.play("riddle", -9.0)

func _try_open_exit_door() -> void:
	if GameState.door_unlocked:
		return
	if not GameState.has_key and not GameState.door_power_on:
		GameState.emit_status("The exit door is locked both mechanically and electronically.")
		SoundManager.play("error", -12.0)
		return
	if not GameState.has_key:
		GameState.emit_status("The electronic bolt is green, but you still need the Brass Key!")
		SoundManager.play("error", -12.0)
		return
	if not GameState.door_power_on:
		GameState.emit_status("You have the Brass Key, but the electronic lock still has no power!")
		SoundManager.play("error", -12.0)
		return

	GameState.door_unlocked = true
	exit_door.setup_visual("door_open", true)
	SoundManager.play("unlock", -5.0)
	SoundManager.play("puzzle_solved", -6.0)
	GameState.emit_status("Every small move connected together. The exit is open!")
	GameState.advance_to(GameState.Stage.COMPLETED)

func undo_last_move() -> void:
	if player.held_item != null:
		_drop_held_item()
		return
	var entry := GameState.pop_undo()
	if entry.is_empty():
		GameState.emit_status("Nothing to undo.")
		return
	if entry.get("type") == "move":
		var id: String = entry["item_id"]
		if all_items.has(id):
			var it: Interactable = all_items[id]
			it.position = entry["pos"]
			it.rotation_degrees = entry["rot"]
			it.set_held(false)
			SoundManager.play("drop", -10.0)
			GameState.emit_status("Undid movement of " + it.display_name + ".")
			_check_switch_visibility()

# ========================
# CUSTOM PIXEL-ART DRAWING
# ========================

func _make_bg_draw_script() -> GDScript:
	var s := GDScript.new()
	s.source_code = """extends Node2D
func _draw():
	var r = get_meta("room")
	# Warm bedroom wall
	draw_rect(Rect2(-300, -246, 600, 246), Color("3e303b"))
	# Subtle wallpaper vertical stripes
	for x in range(-288, 290, 24):
		draw_rect(Rect2(x, -246, 8, 176), Color("453642"))
	# Lower wainscot wood paneling
	draw_rect(Rect2(-300, -70, 600, 70), Color("30232b"))
	draw_rect(Rect2(-300, -72, 600, 3), Color("5e3e2d"))
	# Baseboard & wooden floorboards
	draw_rect(Rect2(-304, 0, 608, 16), Color("69422b"))
	for x in range(-296, 296, 32):
		draw_line(Vector2(x, 0), Vector2(x, 16), Color("4f301e"), 1.0)
	draw_line(Vector2(-304, 0), Vector2(304, 0), Color("1c161d"), 2.0)
	# Outer room walls & ceiling beams
	draw_rect(Rect2(-308, -252, 10, 268), Color("291d24"))
	draw_rect(Rect2(298, -252, 10, 268), Color("291d24"))
	draw_rect(Rect2(-308, -254, 616, 10), Color("291d24"))
	# Center fulcrum bracket under the floor
	var fulcrum_col := Color("a8b5c4") if GameState.stone_fell else Color("54434e")
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 22), Vector2(10, 22), Vector2(0, 12)]), fulcrum_col)
	# Subtle wire from wall switch (-76, -18) to desk lamp (46, -36)
	var wire_col := Color("d6a449") if GameState.lamp_on else Color("5c4a54")
	draw_polyline(PackedVector2Array([Vector2(-76, -18), Vector2(-76, -6), Vector2(46, -6), Vector2(46, -36)]), wire_col, 1.0)
	# Sunbeam through window
	var beam_alpha := 0.14 if GameState.curtains_open else 0.05
	draw_colored_polygon(PackedVector2Array([Vector2(170, -106), Vector2(210, -106), Vector2(145, 0), Vector2(85, 0)]), Color(1.0, 0.9, 0.65, beam_alpha))
	# Rug under bed/center-left
	draw_rect(Rect2(-190, -2, 130, 3), Color("8c4545"))
	# Hidden desk button indicator under pinwheel
	var btn_col := Color("55e68b") if GameState.pinwheel_activated else Color("b5524c")
	draw_rect(Rect2(77, -38, 6, 3), btn_col)
"""
	s.reload()
	return s

func _make_pinwheel_rotor_script() -> GDScript:
	var s := GDScript.new()
	s.source_code = """extends Node2D
func _draw():
	draw_rect(Rect2(-5, -5, 5, 5), Color("e05d53"))
	draw_rect(Rect2(0, -5, 5, 5), Color("f0d55b"))
	draw_rect(Rect2(0, 0, 5, 5), Color("5698c4"))
	draw_rect(Rect2(-5, 0, 5, 5), Color("6ab04c"))
	draw_rect(Rect2(-1, -1, 2, 2), Color("1c161d"))
"""
	s.reload()
	return s

func _make_fx_draw_script() -> GDScript:
	var s := GDScript.new()
	s.source_code = """extends Node2D
func _draw():
	var r = get_meta("room")
	# Dust motes
	for m in r._dust_motes:
		draw_rect(Rect2(m["pos"], Vector2(1.5, 1.5)), Color(1.0, 0.94, 0.78, 0.45))

	# Lamp light beams & reflections
	for seg in r._beam_segments:
		draw_line(seg[0], seg[1], Color(1.0, 0.92, 0.55, 0.28), 10.0)
		draw_line(seg[0], seg[1], Color(1.0, 0.96, 0.78, 0.65), 3.0)

	# Magnet aura around player when active
	if GameState.has_magnet and GameState.current_stage == GameState.Stage.MAGNET:
		var mp = r.player.position + Vector2(0, -16)
		draw_arc(mp, 20.0 + sin(Time.get_ticks_msec() * 0.008) * 3.0, 0.0, TAU, 20, Color(0.55, 0.85, 1.0, 0.45), 1.0)

	# Wind ribbons & fluttering loose papers
	if GameState.window_open and GameState.curtains_open:
		for w in r._wind_particles:
			var p = w["pos"]
			draw_line(p, p + Vector2(-w["len"], 1.5), Color(0.75, 0.92, 1.0, 0.5), 1.0)
		for lp in r._loose_papers:
			var yoff = absf(sin(lp["phase"])) * -5.0
			var xoff = cos(lp["phase"] * 0.7) * 3.0
			draw_rect(Rect2(Vector2(lp["base_x"] + xoff, lp["y"] + yoff), Vector2(8, 3)), Color("f4ede0"))

	# Door status LEDs (Key + Power)
	var dx = r.exit_door.position.x
	var key_col = Color("55e68b") if GameState.has_key else Color("d9534f")
	var pwr_col = Color("55e68b") if GameState.door_power_on else Color("d9534f")
	draw_rect(Rect2(dx - 12, -52, 4, 4), key_col)
	draw_rect(Rect2(dx - 6, -52, 4, 4), pwr_col)
"""
	s.reload()
	return s
