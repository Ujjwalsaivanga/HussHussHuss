extends SceneTree

func _init() -> void:
	await process_frame
	var errors: Array[String] = []
	var gs := root.get_node_or_null("GameState")
	if gs == null:
		push_error("GameState autoload missing")
		quit(1)
		return

	var rooms := [
		{"id": "attic", "path": "res://scenes/Attic.tscn"},
		{"id": "bedroom", "path": "res://scenes/Bedroom.tscn"},
		{"id": "living", "path": "res://scenes/LivingRoom.tscn"},
		{"id": "kitchen", "path": "res://scenes/Kitchen.tscn"},
	]

	gs.set("story_step", 0)

	for r in rooms:
		var ps := load(r["path"]) as PackedScene
		if ps == null:
			errors.append("Failed to load scene: " + r["path"])
			continue
		var inst := ps.instantiate() as RoomBase
		root.add_child(inst)
		await process_frame

		var rw: Node2D = inst.get_node_or_null("RoomWorld")
		if rw == null or rw.position != Vector2(0.0, 360.0) or rw.scale != Vector2(1.0, -1.0):
			errors.append(r["id"] + " RoomWorld transform not flipped")
		if inst.player == null or inst.cat == null or rw.is_ancestor_of(inst.player) or rw.is_ancestor_of(inst.cat):
			errors.append(r["id"] + " Player/Cat placement invalid")
		if inst._hud_layer == null or rw.is_ancestor_of(inst._hud_layer):
			errors.append(r["id"] + " HUD layer invalid")

		var missing_raw: Variant = inst.get("_missing_assets")
		var missing: Array = missing_raw if missing_raw is Array else []
		print("ROOM=", r["id"], " missing_assets=", missing)
		if not missing.is_empty():
			errors.append(r["id"] + " missing assets: " + str(missing))

		inst.queue_free()
		await process_frame

	# --- End-to-end Torch Pickup & Light Torch Panel test in flipped LivingRoom ---
	var liv_ps := load("res://scenes/LivingRoom.tscn") as PackedScene
	var liv := liv_ps.instantiate() as RoomBase
	root.add_child(liv)
	await process_frame

	# 1. Fireplace without torch -> dialogue says fire is too small to carry
	liv.player.global_position = liv.room_world.to_global(Vector2(320.0, 170.0))
	liv.call("_interact_fireplace")
	await process_frame
	if not liv._dialogue_panel.visible or not ("too small" in liv._dialogue_label.text.to_lower()):
		errors.append("Expected 'too small to carry' dialogue when interacting with fireplace without torch")

	# 2. Pick up unlit torch beside fireplace
	liv.player.global_position = liv.room_world.to_global(Vector2(284.0, 174.0))
	var nearby: Dictionary = liv.call("_get_room_interactable")
	if String(nearby.get("type", "")) != "pickup_torch":
		errors.append("WorldTorch pickup not detected when near fireplace")
	liv.call("_pickup_world_torch")
	await create_timer(0.55).timeout
	if not bool(gs.get("torch_collected")) or not gs.call("has_item", "torch_unlit"):
		errors.append("torch_unlit not added to GameState after pickup")
	if String(gs.get("objective_text")) != "Light the torch at the fireplace.":
		errors.append("Objective mismatch after pickup: " + String(gs.get("objective_text")))

	# 3. Trigger LightTorchPanel at fireplace
	liv.player.global_position = liv.room_world.to_global(Vector2(320.0, 170.0))
	liv.call("_interact_fireplace")
	await create_timer(0.45).timeout
	var panel: LightTorchPanel = liv.get("_light_panel")
	if panel == null or not panel.visible:
		errors.append("LightTorchPanel did not open")
	else:
		if panel.panel_box.scale != Vector2.ONE:
			errors.append("LightTorchPanel box is scaled/mirrored unexpectedly: " + str(panel.panel_box.scale))
		# Simulate dragging torch head into FLAME_ZONE_CENTER and holding 1.25s
		panel.torch_node.position = LightTorchPanel.FLAME_ZONE_CENTER - LightTorchPanel.TORCH_HEAD_LOCAL_OFFSET
		await create_timer(1.3).timeout
		if panel.get("_phase") != LightTorchPanel.Phase.IGNITING:
			errors.append("LightTorchPanel did not enter IGNITING after 1.2s hold")
		# Wait for 0.39s ignition + 0.8s wait + 0.3s close + 0.45s fly to inventory
		await create_timer(2.1).timeout
		if panel.visible:
			errors.append("LightTorchPanel did not close after ignition")
		if not bool(gs.get("torch_lit")) or not gs.call("has_item", "torch_lit") or gs.call("has_item", "torch_unlit"):
			errors.append("torch_lit did not replace torch_unlit in inventory")
		if int(gs.get("story_step")) != 3:
			errors.append("Expected story_step == 3, got %d" % int(gs.get("story_step")))
		if String(gs.get("held_item")) != "torch_lit":
			errors.append("held_item should be torch_lit")
		if String(gs.get("objective_text")) != "Take the firestick to the attic.":
			errors.append("Objective mismatch after lighting: " + String(gs.get("objective_text")))
		if liv.player.torch_light.enabled:
			errors.append("Player torch_light should NOT be enabled outside dark attic")

	liv.queue_free()
	await process_frame

	# 4. Enter Attic while holding torch_lit -> torch_light enabled, then place torch in ring
	var attic_ps := load("res://scenes/Attic.tscn") as PackedScene
	var attic := attic_ps.instantiate() as RoomBase
	root.add_child(attic)
	await process_frame
	if not attic.player.torch_light.enabled:
		errors.append("Player torch_light should be enabled inside dark Attic while holding torch_lit")

	# Move player near wall holder ring and place lit torch
	attic.player.global_position = attic.room_world.to_global(Vector2(64.0, 154.0))
	var ring_inter: Dictionary = attic.call("_get_room_interactable")
	if String(ring_inter.get("type", "")) != "place_torch_ring":
		errors.append("Expected place_torch_ring prompt near Attic holder, got: " + str(ring_inter))
	attic.call("_place_torch_in_ring")
	await create_timer(0.75).timeout

	if not bool(gs.get("torch_placed_in_holder")):
		errors.append("torch_placed_in_holder should be true after placing torch")
	if gs.call("has_item", "torch_lit"):
		errors.append("torch_lit should be removed from inventory after placing in ring")
	if attic.player.cone_light.enabled or attic.player.torch_light.enabled:
		errors.append("Player dark lights should be disabled once Attic is illuminated")
	var holder_light: PointLight2D = attic.get_node_or_null("HolderLight")
	if holder_light == null or not holder_light.enabled:
		errors.append("Attic HolderLight should be enabled after placing torch")
	var cm: CanvasModulate = attic.get_node_or_null("CanvasModulate")
	if cm == null or cm.color.r < 0.7:
		errors.append("Attic CanvasModulate did not brighten: " + str(cm.color if cm else Color.BLACK))

	# Test player footstep timer triggers without errors while moving
	attic.player.velocity = Vector2(115.0, 0.0)
	attic.player.set("_footstep_timer", 0.0)
	attic.player.call("_physics_process", 0.016)

	# 4b. Test DustHeap without broom -> "Too much dust to push by hand."
	attic.player.global_position = attic.room_world.to_global(Vector2(246.0, 224.0))
	attic.call("_interact_dust_heap")
	await process_frame
	if not ("Too much dust to push by hand." in attic._dialogue_label.text):
		errors.append("Expected 'Too much dust to push by hand.' without broom, got: " + attic._dialogue_label.text)

	# 4c. Pick up clean broom
	attic.player.global_position = attic.room_world.to_global(Vector2(566.0, 220.0))
	attic.call("_pickup_world_broom")
	await create_timer(0.5).timeout
	if String(gs.get("held_item")) != "clean_broom":
		errors.append("clean_broom not held after pickup")

	# 4d. Open DustSweepPanel while flipped -> verify unmirrored, selective brush erase, 85% reveal, glowing chit + riddle
	attic.player.global_position = attic.room_world.to_global(Vector2(246.0, 224.0))
	attic.call("_interact_dust_heap")
	await create_timer(0.45).timeout
	var sp: DustSweepPanel = attic.get("_sweep_panel")
	if sp == null or not sp.visible:
		errors.append("DustSweepPanel did not open")
	else:
		if sp.panel_box.scale != Vector2.ONE:
			errors.append("DustSweepPanel scale mirrored/unexpected: " + str(sp.panel_box.scale))
		# Erase one horizontal stroke at center and verify selective masking (brushed center alpha=0, untouched top-left alpha=1)
		sp.call("_erase_segment", Vector2(140.0, 120.0), Vector2(220.0, 120.0))
		var mask_img: Image = sp.get("_mask_img")
		if mask_img.get_pixel(143, 67).a > 0.1:
			errors.append("DustSweepPanel brush did not erase center mask pixel")
		if mask_img.get_pixel(5, 5).a < 0.9:
			errors.append("DustSweepPanel erased outside brush path")
		# Sweep full pile across grid to exceed 85%
		for sy in range(60, 175, 16):
			sp.call("_erase_segment", Vector2(45.0, float(sy)), Vector2(315.0, float(sy)))
		await create_timer(1.7).timeout
		if sp.visible:
			errors.append("DustSweepPanel did not close after reveal")
		if not bool(gs.get("dust_cleared")):
			errors.append("dust_cleared not set after sweep")
		if String(gs.get("objective_text")) != "Look at that glow.":
			errors.append("Objective mismatch after dust clear: " + String(gs.get("objective_text")))
		if attic.get("_chit_pickup") == null or not attic.chit_world_light.enabled:
			errors.append("World glowing chit or ChitWorldLight missing after dust sweep")

		# Pick up glowing chit -> Riddle text
		attic.call("_pickup_glowing_chit")
		await create_timer(0.5).timeout
		if not bool(gs.get("chit_collected")) or not ("I hang above the bed" in attic._dialogue_label.text):
			errors.append("Chit riddle dialogue did not appear")

	attic.queue_free()
	await process_frame

	# 5. Test Bedroom Lamp Puzzle (Stage.SEESAW after chit_collected) -> restore_gravity() at story_step >= 4
	var bed_ps := load("res://scenes/Bedroom.tscn") as PackedScene
	var bed := bed_ps.instantiate() as RoomBase
	root.add_child(bed)
	await process_frame

	bed.player.global_position = bed.room_world.to_global(Vector2(276.0, 182.0))
	gs.set("chit_collected", false)
	gs.call("remove_item", "chit_riddle")
	if not (bed.call("_get_room_interactable") as Dictionary).is_empty():
		errors.append("Bedroom lamp prompt appeared before collecting Attic chit_riddle")

	gs.set("chit_collected", true)
	gs.call("add_item", "chit_riddle")
	gs.call("set_held_item", "chit_riddle")
	var lamp_inter: Dictionary = bed.call("_get_room_interactable")
	if String(lamp_inter.get("type", "")) != "lamp_puzzle":
		errors.append("Bedroom lamp_puzzle prompt missing near table_lamp: " + str(lamp_inter))

	bed.call("_open_lamp_puzzle")
	await process_frame
	var lamp_modal: MiniatureTaskModal = bed.get("_lamp_modal")
	if lamp_modal == null or not bed.get("_modal_open") or not bed.player.movement_locked:
		errors.append("Bedroom lamp puzzle modal did not open cleanly")
	else:
		if int(lamp_modal.get_state().get("stage", -1)) != MiniaturePuzzle.Stage.SEESAW or not lamp_modal.puzzle.single_level_mode:
			errors.append("Bedroom lamp modal did not launch Stage.SEESAW in single_level_mode")
		# Cancel without solving -> gravity remains flipped
		lamp_modal.close_task()
		await process_frame
		if bool(gs.get("lamp_puzzle_solved")) or int(gs.get("story_step")) >= 4:
			errors.append("Closing lamp modal early should not mark solved or restore gravity")

		# Re-open and solve Stage.SEESAW -> auto-closes after 1.2s and triggers restore_gravity()
		bed.call("_open_lamp_puzzle")
		await process_frame
		lamp_modal = bed.get("_lamp_modal")
		lamp_modal.puzzle.call("_finish_current_stage", MiniaturePuzzle.Stage.SEESAW, MiniaturePuzzle.Stage.RELAY)
		await create_timer(1.45).timeout
		if bed.get("_lamp_modal") != null or bed.get("_modal_open"):
			errors.append("Bedroom lamp modal did not close after win")
		if not bool(gs.get("lamp_puzzle_solved")) or gs.call("has_item", "chit_riddle"):
			errors.append("Lamp solved state or chit_riddle consumption missing after win")
		if int(gs.get("story_step")) != 4:
			errors.append("Expected story_step == 4 after lamp win, got %d" % int(gs.get("story_step")))
		if String(gs.get("objective_text")) != "Inspect the miniature showcase in the bedroom.":
			errors.append("Objective mismatch after lamp win: " + String(gs.get("objective_text")))

		await create_timer(1.5).timeout
		if bed.player.movement_locked:
			errors.append("Player remained movement-locked after restore_gravity() finished")
		if bed.room_world.scale != Vector2.ONE or bed.room_world.position != Vector2.ZERO:
			errors.append("restore_gravity() failed after lamp win")
	bed.queue_free()

	if errors.is_empty():
		print("ALL_CHECKS_PASSED")
		quit(0)
	else:
		for e in errors:
			push_error("CHECK_FAILED: " + e)
		quit(1)
