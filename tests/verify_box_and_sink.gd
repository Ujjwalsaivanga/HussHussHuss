extends SceneTree

func _init() -> void:
	await process_frame
	var errors: Array[String] = []
	var gs := root.get_node_or_null("GameState")
	var am := root.get_node_or_null("AudioManager")
	if gs == null or am == null:
		push_error("GameState or AudioManager autoload missing")
		quit(1)
		return

	# Reset state to step 4 (post-lamp Bedroom -> heading to LivingRoom cart & box)
	gs.set("story_step", 4)
	gs.set("lamp_puzzle_solved", true)
	gs.set("box_collected", false)
	gs.set("sink_leak_active", false)
	gs.set("sink_puzzle_solved", false)
	gs.set("cart_placed", false)
	gs.set("cart_position", Vector2(390.0, 272.0))
	gs.call("remove_item", "moms_box")

	# 1. Verify LivingRoom cupboard box requires cart placed + climbing onto cart
	var liv_ps := load("res://scenes/LivingRoom.tscn") as PackedScene
	var liv := liv_ps.instantiate() as RoomBase
	root.add_child(liv)
	await process_frame

	var box_top: Sprite2D = liv.get("_cupboard_box_top")
	if box_top == null or not box_top.visible:
		errors.append("CupboardBoxTop sprite missing or hidden before pickup")

	# Clicking box before cart is placed -> rejected cleanly
	liv.call("_on_room_click_custom", Vector2(502.0, 76.0))
	await process_frame
	if liv.get("_box_cutscene") != null or bool(gs.get("box_collected")):
		errors.append("Box cutscene should NOT start before cart is placed")

	# Move cart to target, trigger roll/lock audio, & click before climbing -> rejected with climb prompt
	var cart: CharacterBody2D = liv.get("_cart")
	liv.call("_play_cart_roll", 0.5)
	cart.position = Vector2(512.0, 204.0)
	liv.call("_snap_cart_to_target")
	await create_timer(0.25).timeout
	gs.set("cart_placed", true)
	gs.set("cart_position", cart.position)
	liv.player.global_position = cart.global_position + Vector2(24.0, 0.0)
	liv.call("_on_room_click_custom", Vector2(502.0, 76.0))
	await process_frame
	if liv.get("_box_cutscene") != null or not ("Space" in liv._dialogue_label.text):
		errors.append("Expected climb-on-cart prompt when clicking box from floor")

	# Climb onto cart -> interactable updates & clicking top box starts BoxCutscenePanel
	liv.call("_start_cart_jump", true)
	await create_timer(0.4).timeout
	if not bool(liv.get("on_cart")):
		errors.append("Player failed to climb onto placed cart")
	var inter: Dictionary = liv.call("_get_room_interactable")
	if String(inter.get("type", "")) != "cupboard_box":
		errors.append("Expected cupboard_box prompt while standing on placed cart, got: " + str(inter))

	liv.call("_on_room_click_custom", Vector2(502.0, 76.0))
	await process_frame
	var cutscene: BoxCutscenePanel = liv.get("_box_cutscene")
	if cutscene == null or not bool(liv.get("_modal_open")):
		errors.append("BoxCutscenePanel did not start after clicking box from cart")
	else:
		if box_top.visible:
			errors.append("CupboardBoxTop remained visible during box pickup cutscene")
		# Wait through RISING + OPENING -> ALERT animation (~2.65s)
		await create_timer(2.75).timeout
		if int(cutscene.get("_phase")) != BoxCutscenePanel.Phase.ALERT:
			errors.append("BoxCutscenePanel did not reach ALERT phase after box animation")
		if String(am.get("_current_music_state")) != "unsettling":
			errors.append("Expected music state 'unsettling' at sink leak alert, got: " + String(am.get("_current_music_state")))
		await create_timer(0.55).timeout
		if not cutscene._continue_btn.visible:
			errors.append("BoxCutscenePanel Continue button did not appear")
		cutscene._continue_btn.pressed.emit()
		await create_timer(0.35).timeout

	if liv.get("_box_cutscene") != null or bool(liv.get("_modal_open")):
		errors.append("BoxCutscenePanel did not clean up after Continue")
	if not bool(gs.get("box_collected")) or not gs.call("has_item", "moms_box"):
		errors.append("box_collected / moms_box missing after box cutscene")
	if not bool(gs.get("sink_leak_active")) or int(gs.get("story_step")) != 5:
		errors.append("sink_leak_active or story_step == 5 not set after box cutscene")
	if bool(liv.get("on_cart")) or liv.player.movement_locked:
		errors.append("Player remained stuck on cart or movement locked after box cutscene")

	liv.queue_free()
	await process_frame

	# 2. Verify Kitchen sink leak visuals, click/interact, and Stage.POUR puzzle
	var kit_ps := load("res://scenes/Kitchen.tscn") as PackedScene
	var kit := kit_ps.instantiate() as RoomBase
	root.add_child(kit)
	await process_frame

	var kit_missing: Array = kit.get("_missing_assets")
	if not kit_missing.is_empty():
		errors.append("Kitchen missing assets: " + str(kit_missing))
	var sink_spr: Sprite2D = kit.get("_sink_sprite")
	var sink_fx: Node2D = kit.get("_sink_fx_layer")
	if sink_spr == null or not sink_spr.visible or sink_fx == null or not sink_fx.visible:
		errors.append("Kitchen SinkLeakSprite / FX not visible while sink_leak_active == true")

	# Click far from sink -> walk closer prompt
	kit.player.global_position = kit.room_world.to_global(Vector2(100.0, 184.0))
	kit.call("_on_room_click_custom", Vector2(472.0, 124.0))
	await process_frame
	if kit.get("_sink_modal") != null:
		errors.append("Sink puzzle opened from too far away")

	# Walk to sink -> open Stage.POUR via click
	kit.player.global_position = kit.room_world.to_global(Vector2(472.0, 184.0))
	var sink_inter: Dictionary = kit.call("_get_room_interactable")
	if String(sink_inter.get("type", "")) != "fix_sink":
		errors.append("Expected fix_sink prompt near leaking sink, got: " + str(sink_inter))

	kit.call("_on_room_click_custom", Vector2(472.0, 124.0))
	await process_frame
	var sink_modal: MiniatureTaskModal = kit.get("_sink_modal")
	if sink_modal == null or not bool(kit.get("_modal_open")):
		errors.append("Kitchen sink MiniatureTaskModal did not open on click")
	else:
		if int(sink_modal.get_state().get("stage", -1)) != MiniaturePuzzle.Stage.POUR or not sink_modal.puzzle.single_level_mode:
			errors.append("Kitchen sink modal did not launch Stage.POUR in single_level_mode")
		if String(am.get("_current_music_state")) != "puzzle":
			errors.append("Expected puzzle music during Kitchen sink task, got: " + String(am.get("_current_music_state")))

		# Close early -> leak remains active
		sink_modal.close_task()
		await process_frame
		if bool(gs.get("sink_puzzle_solved")) or not bool(gs.get("sink_leak_active")):
			errors.append("Cancelling sink puzzle should keep leak active")

		# Re-open and solve Stage.POUR
		kit.call("_open_sink_puzzle")
		await process_frame
		sink_modal = kit.get("_sink_modal")
		sink_modal.puzzle.call("_finish_current_stage", MiniaturePuzzle.Stage.POUR, MiniaturePuzzle.Stage.SEESAW)
		await create_timer(1.5).timeout

		if kit.get("_sink_modal") != null or bool(kit.get("_modal_open")):
			errors.append("Sink modal did not auto-close after winning Stage.POUR")
		if not bool(gs.get("sink_puzzle_solved")) or bool(gs.get("sink_leak_active")):
			errors.append("Sink leak still active after solving Stage.POUR")
		if int(gs.get("story_step")) != 6:
			errors.append("Expected story_step == 6 after fixing sink, got: %d" % int(gs.get("story_step")))
		if sink_spr.visible or sink_fx.visible:
			errors.append("Sink leak visuals remained visible after sealing sink")
		if String(am.get("_current_music_state")) != "unsettling":
			errors.append("Music did not return to 'unsettling' after closing sink puzzle, got: " + String(am.get("_current_music_state")))

	kit.queue_free()
	await process_frame

	if errors.is_empty():
		print("BOX_AND_SINK_ALL_CHECKS_PASSED")
		quit(0)
	else:
		for e in errors:
			push_error("CHECK_FAILED: " + e)
		quit(1)
