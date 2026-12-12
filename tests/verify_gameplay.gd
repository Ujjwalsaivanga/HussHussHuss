extends Node

var failures: Array[String] = []

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failures.append("ASSERT FAILED: " + msg)
		push_error("ASSERT FAILED: " + msg)

func _dismiss_dialogue(hud: GameHUD) -> void:
	while hud.dialogue_panel.visible:
		hud._advance_dialogue()
		await get_tree().process_frame

func _ready() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	_assert(scene != null, "Load main.tscn")
	var main := scene.instantiate()
	get_tree().root.add_child(main)

	await get_tree().process_frame
	await get_tree().process_frame

	var world: HouseWorld = main.get_child(0) as HouseWorld
	var tasks: TaskOverlay = main.get_child(1) as TaskOverlay
	var hud: GameHUD = main.get_child(2) as GameHUD
	_assert(world != null and tasks != null and hud != null, "HouseWorld, TaskOverlay, GameHUD instantiated")
	_assert(GameState.current_stage == GameState.Stage.OPENING_MINIATURE, "Starts at OPENING_MINIATURE")

	await _dismiss_dialogue(hud)

	# 1. Tilt miniature -> fall into attic
	world.player.position = world.showcase.position
	world._on_player_interact(world.showcase)
	var w := 0.0
	while GameState.current_stage != GameState.Stage.ATTIC_LIGHT and w < 3.0:
		await get_tree().create_timer(0.05).timeout
		w += 0.05
	_assert(GameState.current_stage == GameState.Stage.ATTIC_LIGHT, "Tilted miniature -> fell into Attic")
	_assert(world.player.position.y < -150.0, "Player is in attic")
	_assert(world.pet_cat.position.y < -150.0, "Pet cat followed player to attic")
	await _dismiss_dialogue(hud)

	# 2. Light fireplace -> broom -> clean -> chit -> hatch
	world._on_player_interact(world.attic_fireplace)
	_assert(GameState.attic_lit and GameState.current_stage == GameState.Stage.ATTIC_CLEAN, "Attic fireplace lit")
	await _dismiss_dialogue(hud)

	world._on_player_interact(world.broom_item)
	_assert(GameState.has_broom, "Picked up broomstick")
	await _dismiss_dialogue(hud)
	world._on_player_interact(world.dust_mess)
	_assert(GameState.attic_cleaned and GameState.current_stage == GameState.Stage.ATTIC_CHIT, "Cleaned mess -> glowing chit")
	world._on_player_interact(world.glowing_chit)
	_assert(GameState.chit_read and GameState.current_stage == GameState.Stage.COUNTERPART_DROP, "Read glowing chit")
	await _dismiss_dialogue(hud)

	# 3. Return via hatch -> counterpart drops glass
	world._on_player_interact(world.attic_hatch)
	_assert(world.player.position.y >= -10.0 and world.pet_cat.position.y >= -10.0, "Returned downstairs with cat")
	w = 0.0
	while not GameState.counterpart_dropped_glass and w < 3.5:
		await get_tree().create_timer(0.05).timeout
		w += 0.05
	_assert(GameState.counterpart_dropped_glass, "Counterpart dropped glass -> real glass shattered")
	_assert(GameState.current_stage == GameState.Stage.TASK_SINK, "Stage -> TASK_SINK")
	await _dismiss_dialogue(hud)

	# 4. Task 1: Kitchen sink 3 valves
	world._on_player_interact(world.kitchen_sink)
	_assert(tasks.visible and tasks.active_task_id == "sink", "Sink task overlay opened")
	for i in range(3):
		tasks.valve_angles[i] = -PI * 0.5
		tasks.stop_valve(i)
	w = 0.0
	while not GameState.sink_fixed and w < 2.0:
		await get_tree().create_timer(0.05).timeout
		w += 0.05
	_assert(GameState.sink_fixed and GameState.current_stage == GameState.Stage.TASK_DIARY, "Sink fixed -> TASK_DIARY")
	await _dismiss_dialogue(hud)

	# 5. Task 2: Storage box & Mother's diary
	world._on_player_interact(world.storage_box)
	_assert(tasks.visible and tasks.active_task_id == "diary", "Diary overlay opened")
	tasks.close_task(true)
	_assert(GameState.diary_read and GameState.current_stage == GameState.Stage.TASK_NOTICE_BOARD, "Diary read -> TASK_NOTICE_BOARD")
	await _dismiss_dialogue(hud)

	# 6. Task 3: Notice board spot-the-difference
	world._on_player_interact(world.notice_board)
	_assert(tasks.visible and tasks.active_task_id == "notice_board", "Notice board overlay opened")
	for i in range(3):
		tasks.mark_difference(i)
	w = 0.0
	while not GameState.notice_board_done and w < 2.0:
		await get_tree().create_timer(0.05).timeout
		w += 0.05
	_assert(GameState.has_item("dreamcatcher_incomplete"), "Obtained incomplete dreamcatcher")
	_assert(GameState.current_stage == GameState.Stage.TASK_DINING_CLOTH, "Stage -> TASK_DINING_CLOTH")
	await _dismiss_dialogue(hud)

	# 7. Task 4: Dining cloth -> Code paper
	world._on_player_interact(world.dining_cloth)
	_assert(tasks.visible and tasks.active_task_id == "dining_cloth", "Dining cloth overlay opened")
	tasks.close_task(true)
	_assert(GameState.has_item("code_paper"), "Collected folded code paper")
	_assert(GameState.current_stage == GameState.Stage.TASK_SUITCASE, "Stage -> TASK_SUITCASE")
	await _dismiss_dialogue(hud)

	# 8. Task 5: Suitcase -> Tassel
	world._on_player_interact(world.suitcase)
	_assert(tasks.visible and tasks.active_task_id == "suitcase", "Suitcase keypad opened")
	tasks.submit_suitcase_code("0000")
	_assert(not tasks.suitcase_unlocked, "Wrong code rejected")
	tasks.submit_suitcase_code(GameState.SUITCASE_CODE)
	_assert(tasks.suitcase_unlocked, "Correct code unlocked suitcase")
	tasks.close_task(true)
	_assert(GameState.has_item("missing_tassel"), "Collected missing tassel")
	_assert(GameState.current_stage == GameState.Stage.RESTORE_DREAMCATCHER, "Stage -> RESTORE_DREAMCATCHER")
	await _dismiss_dialogue(hud)

	# 9. Combine dreamcatcher + tassel -> Hide warning
	_assert(GameState.combine_dreamcatcher(), "Combined tassel & dreamcatcher")
	_assert(GameState.has_item("dreamcatcher_restored"), "Inventory has restored dreamcatcher")
	_assert(GameState.current_stage == GameState.Stage.HIDE_WARNING, "Stage -> HIDE_WARNING")
	await _dismiss_dialogue(hud)

	# 10. Kitchen door close -> Barricade -> 3 Knocks -> Reopen
	world.player.position = Vector2(370, 0)
	world._on_player_interact(world.kitchen_door)
	_assert(GameState.kitchen_door_closed and GameState.current_stage == GameState.Stage.BARRICADE_KITCHEN, "Kitchen door closed")
	world._on_player_interact(world.kitchen_chair)
	world._on_player_interact(world.kitchen_crate)
	_assert(GameState.barricade_count == 2 and GameState.current_stage == GameState.Stage.KITCHEN_KNOCKS, "Door barricaded -> knocking begins")

	w = 0.0
	while not GameState.knocks_done and w < 4.5:
		await get_tree().create_timer(0.05).timeout
		w += 0.05
	_assert(GameState.knocks_done, "3 knocks & mother voice completed")
	await _dismiss_dialogue(hud)

	world._on_player_interact(world.kitchen_door)
	_assert(GameState.current_stage == GameState.Stage.HANG_DREAMCATCHER, "Reopened door -> loud crash in bedroom")
	_assert(not world.mini_counterpart_spr.visible, "Miniature is empty at bedroom discovery")
	await _dismiss_dialogue(hud)

	# 11. Hang dreamcatcher -> Drawer opens -> Golden key -> CLANG + Final Chase
	world._on_player_interact(world.wall_hook)
	_assert(GameState.dreamcatcher_hung and GameState.current_stage == GameState.Stage.SEARCH_DRAWER, "Dreamcatcher hung -> drawer opened")
	await _dismiss_dialogue(hud)

	world._on_player_interact(world.bedroom_drawer)
	_assert(tasks.visible and tasks.active_task_id == "drawer", "Drawer search opened")
	tasks.close_task(true)
	w = 0.0
	while GameState.current_stage != GameState.Stage.FINAL_CHASE and w < 2.5:
		await get_tree().create_timer(0.05).timeout
		w += 0.05
	_assert(GameState.has_golden_key and GameState.current_stage == GameState.Stage.FINAL_CHASE, "Golden key -> FINAL_CHASE active")
	_assert(world.counterpart.active, "Counterpart pursuing player")
	_assert(hud.chase_panel.visible, "Chase timer visible")

	# 12. Verify chase fail & restart only restarts chase
	world._on_counterpart_caught()
	_assert(hud.fail_overlay.visible, "Failure overlay shown when caught")
	GameState.restart_chase_only()
	hud.fail_overlay.visible = false
	GameState.is_modal_open = false
	_assert(GameState.current_stage == GameState.Stage.FINAL_CHASE and GameState.has_golden_key and GameState.sink_fixed, "Chase restart preserves puzzle progress")

	# 13. Open bedroom door (unlocked!) -> unlock front door -> Ending
	world._on_player_interact(world.bedroom_door)
	_assert(GameState.bedroom_door_open_chase, "Bedroom door opened with single E press")
	world._on_player_interact(world.front_door)
	_assert(GameState.front_door_unlocked and GameState.current_stage == GameState.Stage.ENDING, "Front door unlocked -> ENDING")
	_assert(hud.end_overlay.visible, "Ending overlay triggered")

	main.queue_free()
	await get_tree().process_frame
	PixelArt.clear_cache()

	if failures.is_empty():
		print("ALL GDD PROTOTYPE VERIFICATION CHECKS PASSED (12 stages + cat + tasks + chase retry + ending)")
		get_tree().quit(0)
	else:
		for f in failures:
			print(f)
		get_tree().quit(1)
