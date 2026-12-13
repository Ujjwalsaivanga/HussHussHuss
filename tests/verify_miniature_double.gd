extends SceneTree

const DoubleScript := preload("res://scripts/MiniatureDoubleSequence.gd")

var _failures: Array[String] = []


func _fail(msg: String) -> void:
	_failures.append(msg)
	printerr("FAIL: ", msg)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)


func _initialize() -> void:
	call_deferred("_run_checks")


func _run_checks() -> void:
	var gs := root.get_node_or_null("GameState")
	if gs != null:
		gs.story_step = 4
		gs.lamp_puzzle_solved = true
		gs.miniature_double_seen = false

	# 1. Verify standalone scene fixed camera, 2.2x throw zoom inset, Beat 5 note reveal ("I WILL REPLACE YOU SOON."), Beat 6 ending hold
	var packed := load("res://scenes/MiniatureDoubleSequence.tscn") as PackedScene
	_assert(packed != null, "MiniatureDoubleSequence.tscn should load")
	if packed == null:
		quit(1)
		return

	var seq: Node2D = packed.instantiate()
	root.add_child(seq)
	await process_frame
	await process_frame

	_assert(seq._missing_assets.is_empty(), "No missing assets: %s" % str(seq._missing_assets))
	_assert(seq._cam != null and seq._cam.position.is_equal_approx(Vector2(320.0, 180.0)) and seq._cam.zoom.is_equal_approx(Vector2.ONE), "Main room camera must stay strictly fixed at center 1.0x zoom")
	_assert(seq._double_sprite != null and seq._double_sprite.scale.x < 0.5, "Miniature double must remain visibly smaller inside miniature house")

	var beats_seen := {}
	var saw_zoom_inset := false
	var saw_paper_fly := false
	var saw_creepy_smile := false
	var saw_unfolded_note := false
	for _i in range(210):
		await create_timer(0.1).timeout
		beats_seen[seq._beat] = true
		if not (seq._cam.position.is_equal_approx(Vector2(320.0, 180.0)) and seq._cam.zoom.is_equal_approx(Vector2.ONE)):
			_fail("Main room camera moved or zoomed during playback!")
		if seq._zoom_inset_panel.visible:
			saw_zoom_inset = true
		if seq._double_sprite.texture == seq._tex.get("double_creepy"):
			saw_creepy_smile = true
		if seq._beat == DoubleScript.Beat.PAPER_BALL and seq._paper_ball_node.visible:
			saw_paper_fly = true
		if seq._beat == DoubleScript.Beat.REVEAL_MESSAGE and seq._note_panel.visible:
			saw_unfolded_note = true
		if seq._beat == DoubleScript.Beat.ENDING_SHOT and seq._can_finish:
			break

	_assert(beats_seen.has(DoubleScript.Beat.DISCOVERY), "Beat 1 DISCOVERY observed")
	_assert(beats_seen.has(DoubleScript.Beat.SPOT_DOUBLE), "Beat 2 SPOT_DOUBLE observed")
	_assert(beats_seen.has(DoubleScript.Beat.CREEPY_SMILE), "Beat 3 CREEPY_SMILE observed")
	_assert(beats_seen.has(DoubleScript.Beat.PAPER_BALL), "Beat 4 PAPER_BALL observed")
	_assert(beats_seen.has(DoubleScript.Beat.REVEAL_MESSAGE), "Beat 5 REVEAL_MESSAGE observed")
	_assert(beats_seen.has(DoubleScript.Beat.ENDING_SHOT), "Beat 6 ENDING_SHOT observed")
	_assert(saw_zoom_inset, "2.2x Showcase zoom inset should highlight double and paper throw clearly")
	_assert(saw_creepy_smile, "Miniature girl should develop wide creepy smile")
	_assert(saw_paper_fly, "Paper ball should travel downwards out of showcase")
	_assert(saw_unfolded_note and seq._note_panel.visible, "Unfolded handwritten note ('I WILL REPLACE YOU SOON.') must remain visible in ending shot")
	_assert(seq._double_sprite.texture == seq._tex.get("double_creepy"), "Miniature double should retain creepy smile in ending shot")
	_assert(seq._girl_sprite.texture == seq._tex.get("girl_fear"), "Original girl should appear shocked/frightened in ending shot")
	seq.queue_free()
	await process_frame

	# 2. Verify full post-lamp -> gravity restored -> walk toward showcase -> inspect -> MiniatureDoubleSequence chain in Bedroom
	var am := root.get_node_or_null("AudioManager")
	if am != null and am.has_method("PlayMusic"):
		am.PlayMusic("calm")
	if gs != null:
		gs.story_step = 3
		gs.chit_collected = true
		gs.add_item("chit_riddle")
		gs.lamp_puzzle_solved = false
		gs.miniature_double_seen = false

	var bed_ps := load("res://scenes/Bedroom.tscn") as PackedScene
	var bed := bed_ps.instantiate() as RoomBase
	_assert(bed != null, "Bedroom.tscn should instantiate cleanly")
	if bed == null:
		quit(1)
		return
	root.add_child(bed)
	await process_frame

	# Before solving lamp, showcase must NOT be inspectable
	bed.player.global_position = bed.room_world.to_global(Vector2(346.0, 198.0))
	_assert(not bed.call("_can_inspect_showcase"), "Showcase must stay locked before lamp puzzle is solved")
	_assert(String(bed.call("_get_room_interactable").get("type", "")) != "showcase_double", "Showcase interactable must stay hidden before lamp solve")

	# Solve lamp puzzle (Stage.SEESAW) at table lamp -> triggers story_step 4 and 1.2s restore_gravity()
	bed.player.global_position = bed.room_world.to_global(Vector2(276.0, 182.0))
	bed.call("_open_lamp_puzzle")
	await process_frame
	var lamp_modal: MiniatureTaskModal = bed.get("_lamp_modal")
	_assert(lamp_modal != null, "Bedroom lamp puzzle modal should open")
	if lamp_modal != null:
		_assert(int(lamp_modal.get_state().get("stage", -1)) == MiniaturePuzzle.Stage.SEESAW, "Bedroom lamp modal should run Stage.SEESAW (Counterbalance)")
		lamp_modal.puzzle.call("_finish_current_stage", MiniaturePuzzle.Stage.SEESAW, MiniaturePuzzle.Stage.RELAY)
		await create_timer(1.35).timeout

	# Mid-gravity-restore (_is_restoring == true), showcase must still stay locked
	_assert(bed.get("_is_restoring"), "Expected restore_gravity() to be actively animating right after lamp modal closes")
	bed.player.global_position = bed.room_world.to_global(Vector2(346.0, 198.0))
	_assert(not bed.call("_can_inspect_showcase"), "Showcase must stay locked while gravity is still restoring")

	# Wait for restore_gravity() to settle cleanly, then place Girl back at lamp (70px away)
	await create_timer(1.35).timeout
	_assert(not bed.get("_is_restoring"), "Gravity restore animation should finish cleanly")
	bed.player.global_position = bed.room_world.to_global(Vector2(276.0, 188.0))
	await process_frame
	_assert(gs != null and gs.story_step == 4 and gs.lamp_puzzle_solved, "Lamp task should set story_step == 4 and lamp_puzzle_solved")
	_assert(bed._showcase_hint_node != null and bed._showcase_hint_node.visible, "Showcase silhouette glint should beckon once gravity is restored")
	_assert(bed.call("_get_room_interactable").is_empty(), "Girl at lamp (70px away) must walk toward showcase before prompt activates")

	# Walk Girl toward the miniature showcase -> showcase interactable activates immediately & click/E launches animation
	bed.player.global_position = bed.room_world.to_global(Vector2(346.0, 198.0))
	await process_frame
	var inter: Dictionary = bed.call("_get_room_interactable")
	_assert(String(inter.get("type", "")) == "showcase_double", "Expected showcase_double interactable after walking to showcase, got: %s" % str(inter))

	bed.call("_on_room_click_custom", Vector2(346.0, 140.0))
	await process_frame
	_assert(bed._double_seq != null and is_instance_valid(bed._double_seq), "Clicking/inspecting showcase after gravity restore should launch embedded MiniatureDoubleSequence")
	bed._double_seq.call("_finish_sequence")
	await process_frame
	_assert(gs != null and gs.miniature_double_seen, "Finishing showcase inspection should set GameState.miniature_double_seen = true")
	_assert(bed.player._current_emotion == Player.Emotion.FEARED, "Girl should look Feared in Bedroom after seeing miniature double note")
	_assert(bed._get_room_interactable().is_empty(), "Showcase should not re-trigger after miniature_double_seen")
	_assert(bed._showcase_hint_node == null or not bed._showcase_hint_node.visible, "Showcase glint should hide after inspection")

	bed.queue_free()
	await process_frame

	if _failures.is_empty():
		print("MINIATURE_DOUBLE_ALL_CHECKS_PASSED")
		quit(0)
	else:
		quit(1)
