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

	# 1. Test full 4-Act hybrid interactive flow of IntroSequence
	var ps := load("res://scenes/IntroSequence.tscn") as PackedScene
	if ps == null:
		push_error("Failed to load IntroSequence.tscn")
		quit(1)
		return

	var intro := ps.instantiate() as IntroSequence
	intro.set("_skip_to_room_on_finish", false)
	root.add_child(intro)
	await process_frame

	var missing: Array = intro.get("_missing_assets")
	if not missing.is_empty():
		errors.append("IntroSequence missing assets: " + str(missing))
	if String(am.get("_current_music_state")) != "calm":
		errors.append("Expected calm music on intro start, got: " + String(am.get("_current_music_state")))

	# Advance cleanly to WAIT_PULL_BOX (or wait ~2.7s natural pacing)
	await create_timer(2.8).timeout
	if int(intro.get("_beat")) != IntroSequence.Beat.WAIT_PULL_BOX:
		errors.append("Expected WAIT_PULL_BOX beat after establish, got: %d" % int(intro.get("_beat")))

	if not bool(intro.call("trigger_pull_box")):
		errors.append("trigger_pull_box failed")
	await create_timer(2.0).timeout
	if int(intro.get("_beat")) != IntroSequence.Beat.WAIT_TILT_MINI:
		errors.append("Expected WAIT_TILT_MINI beat after box open, got: %d" % int(intro.get("_beat")))

	if not bool(intro.call("trigger_tilt_miniature")):
		errors.append("trigger_tilt_miniature failed")

	# Wait through MINI_SELF_TILT + WORLD_TILT + FLOOR_SPLIT + FALLING + ATTIC_LANDING + ATTIC_REVEAL -> DONE
	var waited := 0.0
	var saw_world_tilt := false
	var saw_attic := false
	while waited < 16.0 and int(intro.get("_beat")) != IntroSequence.Beat.DONE:
		await create_timer(0.25).timeout
		waited += 0.25
		var b := int(intro.get("_beat"))
		if b == IntroSequence.Beat.WORLD_TILT:
			saw_world_tilt = true
		elif b == IntroSequence.Beat.ATTIC_LANDING or b == IntroSequence.Beat.ATTIC_REVEAL:
			saw_attic = true

	if not saw_world_tilt or not saw_attic or int(intro.get("_beat")) != IntroSequence.Beat.DONE:
		errors.append("Intro did not complete all acts cleanly (world_tilt=%s, attic=%s, final_beat=%d)" % [str(saw_world_tilt), str(saw_attic), int(intro.get("_beat"))])
	if int(gs.get("story_step")) != 0 or String(gs.get("current_room")) != "attic":
		errors.append("Expected handoff at story_step=0 in attic, got step=%d room=%s" % [int(gs.get("story_step")), String(gs.get("current_room"))])

	intro.queue_free()
	await process_frame

	# 2. Test instant Skip path directly transitions cleanly
	var intro2 := ps.instantiate() as IntroSequence
	intro2.set("_skip_to_room_on_finish", false)
	root.add_child(intro2)
	await process_frame
	intro2.call("skip_intro")
	if int(intro2.get("_beat")) != IntroSequence.Beat.DONE:
		errors.append("skip_intro did not finish immediately")
	intro2.queue_free()
	await process_frame

	if errors.is_empty():
		print("INTRO_ALL_CHECKS_PASSED")
		quit(0)
	else:
		for e in errors:
			push_error("INTRO_CHECK_FAILED: " + e)
		quit(1)
