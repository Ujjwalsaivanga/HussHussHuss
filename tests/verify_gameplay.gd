extends Node

var failures: Array[String] = []

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failures.append("ASSERT FAILED: " + msg)
		push_error("ASSERT FAILED: " + msg)

func _ready() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	_assert(scene != null, "Load main.tscn")
	var main := scene.instantiate()
	get_tree().root.add_child(main)

	await get_tree().process_frame
	await get_tree().process_frame

	var room: MainRoom = main.get_child(0) as MainRoom
	var hud: GameHUD = main.get_child(1) as GameHUD
	_assert(room != null and hud != null, "MainRoom and GameHUD instantiated")
	_assert(GameState.current_stage == GameState.Stage.OPENING_BOOK, "Starts at OPENING_BOOK")

	# 1. Opening: pick up misplaced book and return to bookshelf
	room.player.position = room.book_red.position
	room._on_player_interact(room.book_red)
	_assert(room.player.held_item == room.book_red, "Picked up misplaced book")
	room.player.position = room.bookshelf.position
	room._on_player_interact(room.bookshelf)
	_assert(GameState.book_returned, "Book returned to shelf")

	# Wait for stone drop tween (~0.8s)
	var waited := 0.0
	while not GameState.stone_fell and waited < 2.0:
		await get_tree().create_timer(0.05).timeout
		waited += 0.05
	_assert(GameState.stone_fell, "Decorative stone fell onto center pivot")
	_assert(GameState.current_stage == GameState.Stage.BALANCE, "Stage advanced to BALANCE")
	_assert(room.compute_torque() < -500.0, "Initial room torque is strongly left-heavy")

	# 2. Balance puzzle: move backpack to right side & test undo first
	var orig_bp: Vector2 = room.backpack.position
	room.player.position = room.backpack.position
	room._on_player_interact(room.backpack)
	room.player.position = Vector2(90, 0)
	room._on_player_interact(null)
	_assert(absf(room.backpack.position.x - 104.0) < 20.0, "Backpack placed on right side")
	room.undo_last_move()
	_assert(room.backpack.position.distance_to(orig_bp) < 1.0, "Undo restored backpack position")

	# Solve balance by placing backpack around x=26 and chair at x=-106
	room.player.position = room.backpack.position
	room._on_player_interact(room.backpack)
	room.player.position = Vector2(12, 0)
	room._on_player_interact(null)

	room.player.position = room.chair.position
	room._on_player_interact(room.chair)
	room.player.position = Vector2(-120, 0)
	room._on_player_interact(null)

	var t_bal: float = room.compute_torque()
	_assert(absf(t_bal) <= MainRoom.BALANCE_TOLERANCE, "Torque within tolerance: " + str(t_bal))

	waited = 0.0
	while not GameState.room_balanced and waited < 2.0:
		await get_tree().create_timer(0.05).timeout
		waited += 0.05
	_assert(GameState.room_balanced, "Room balanced and settled")

	waited = 0.0
	while GameState.current_stage != GameState.Stage.HIDDEN_KEY and waited < 2.0:
		await get_tree().create_timer(0.05).timeout
		waited += 0.05
	_assert(GameState.current_stage == GameState.Stage.HIDDEN_KEY, "Clock pendulum dropped key -> HIDDEN_KEY")

	# 3. Hidden Key: verify floor grab fails, elevated grab succeeds; also move small table to uncover switch
	room.player.position = Vector2(-150, 0)
	room._on_player_interact(room.hidden_key)
	_assert(not GameState.has_key, "Cannot grab hidden key from floor")

	room.player.position = room.small_table.position
	room._on_player_interact(room.small_table)
	room.player.position = Vector2(180, 0)
	room._on_player_interact(null)
	_assert(GameState.switch_revealed, "Moving small table uncovered wall switch")

	room.player.position = Vector2(-148, -52)
	room._on_player_interact(room.hidden_key)
	_assert(GameState.has_key, "Collected brass key from upper shelf")
	_assert(GameState.current_stage == GameState.Stage.LIGHT_SHADOW, "Stage advanced to LIGHT_SHADOW")

	# 4. Light & Shadow: turn on wall switch, aim lamp at mirror, verify light hits symbol
	room.player.position = room.wall_switch.position
	room._on_player_interact(room.wall_switch)
	_assert(GameState.lamp_on, "Lamp turned ON via wall switch")

	GameState.lamp_angle_idx = 1
	GameState.mirror_angle_idx = 1
	room._update_lamp_visual()
	room._update_mirror_visual()

	# Check light blocker stops beam
	var saved_pot: Vector2 = room.flowerpot.position
	room.flowerpot.position = Vector2(92, MainRoom.DESK_TOP_Y - 35)
	room._update_light_and_symbol(0.05)
	_assert(not room._light_hits_symbol, "Flowerpot in beam path blocks reflected light")
	room.flowerpot.position = saved_pot

	waited = 0.0
	while not GameState.symbol_revealed and waited < 2.0:
		await get_tree().create_timer(0.05).timeout
		waited += 0.05
	_assert(GameState.symbol_revealed and GameState.compartment_open, "Butterfly symbol illuminated & compartment opened")
	_assert(GameState.current_stage == GameState.Stage.MAGNET, "Stage advanced to MAGNET")

	# 5. Magnet: collect magnet, walk near all 3 metal pieces, trigger latch
	room.player.position = room.compartment.position
	room._on_player_interact(room.compartment)
	_assert(GameState.has_magnet, "Collected horseshoe magnet")

	for mp in room.metal_pieces:
		room.player.position = mp.position
		await get_tree().create_timer(0.1).timeout
	_assert(GameState.metal_collected.size() == 3, "Magnet pulled all 3 metal pieces")

	room.player.position = room.window_latch.position
	room._on_player_interact(room.window_latch)
	_assert(GameState.window_open, "Window latch released and window opened")
	_assert(GameState.current_stage == GameState.Stage.WIND, "Stage advanced to WIND")

	# 6. Wind: open curtains, turn on fan aimed left; verify cardboard_box on desk blocks airflow first
	room.player.position = room.curtains.position
	room._on_player_interact(room.curtains)
	_assert(GameState.curtains_open, "Curtains opened")

	room.player.position = room.fan.position
	room._on_player_interact(room.fan)
	_assert(GameState.fan_on and GameState.fan_angle_idx == 0, "Fan switched ON aiming left")
	_assert(not room.evaluate_airflow(), "Cardboard box on desk blocks wind corridor")

	# Move cardboard box off the desk
	room.player.position = room.cardboard_box.position
	room._on_player_interact(room.cardboard_box)
	room.player.position = Vector2(210, 0)
	room._on_player_interact(null)
	_assert(room.evaluate_airflow(), "Airflow reaches pinwheel once box is cleared")

	waited = 0.0
	while not GameState.pinwheel_activated and waited < 2.5:
		await get_tree().create_timer(0.05).timeout
		waited += 0.05
	_assert(GameState.pinwheel_activated and GameState.door_power_on, "Pinwheel powered exit door")
	_assert(GameState.current_stage == GameState.Stage.FINAL_EXIT, "Stage advanced to FINAL_EXIT")

	# 7. Final Exit: unlock door
	room.player.position = room.exit_door.position
	room._on_player_interact(room.exit_door)
	_assert(GameState.door_unlocked, "Exit door unlocked")
	_assert(GameState.current_stage == GameState.Stage.COMPLETED, "Game reached COMPLETED state")
	_assert(hud.win_overlay.visible, "Win overlay shown")

	# Check progressive hints API
	GameState.reset_all()
	var h1: String = GameState.request_next_hint()
	var h2: String = GameState.request_next_hint()
	_assert(not h1.is_empty() and h1 != h2, "Progressive hints work across tiers")

	main.queue_free()
	await get_tree().process_frame
	PixelArt.clear_cache()

	if failures.is_empty():
		print("ALL VERIFICATION CHECKS PASSED (7 stages + undo + blockers + hints)")
		get_tree().quit(0)
	else:
		for f in failures:
			print(f)
		get_tree().quit(1)
