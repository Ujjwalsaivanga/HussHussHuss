extends SceneTree

const IntroScript := preload("res://scripts/IntroSequence.gd")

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
	if gs != null and gs.has_method("reset_all"):
		gs.reset_all()

	var packed := load("res://scenes/IntroSequence.tscn") as PackedScene
	_assert(packed != null, "IntroSequence.tscn should load")
	if packed == null:
		quit(1)
		return

	var intro: Node2D = packed.instantiate()
	intro._skip_to_room_on_finish = false
	root.add_child(intro)

	await process_frame
	await process_frame

	var am := root.get_node_or_null("AudioManager")
	_assert(am != null and String(am._current_music_state) == "intro_calm", "Intro should start on 'intro_calm' music (not lofi calm.ogg)")
	_assert(intro._missing_assets.is_empty(), "No missing textures: %s" % str(intro._missing_assets))
	_assert(intro._bed_node != null and intro._bed_node.position.is_equal_approx(Vector2(192.0, 216.0)), "Bedroom bed matches Bedroom.gd coordinate")
	_assert(intro._table_node != null and intro._table_node.position.is_equal_approx(Vector2(276.0, 166.0)), "Bedroom nightstand matches Bedroom.gd coordinate")
	_assert(intro._pedestal_node != null and intro._pedestal_node.position.is_equal_approx(Vector2(346.0, 188.0)), "Bedroom pedestal matches Bedroom.gd showcase coordinate")
	_assert(intro._dresser_node != null and intro._dresser_node.position.is_equal_approx(Vector2(562.0, 176.0)), "Bedroom dresser matches Bedroom.gd coordinate")
	_assert(intro._attic_sort_entities.size() >= 4, "Attic stage includes clutter + broom + dustpile")

	# Wait for ESTABLISH -> WAIT_PULL_BOX
	for _e in range(60):
		await create_timer(0.1).timeout
		if intro._beat == IntroScript.Beat.WAIT_PULL_BOX:
			break
	_assert(intro._beat == IntroScript.Beat.WAIT_PULL_BOX, "Expected WAIT_PULL_BOX after establishing beat, got %s" % str(intro._beat))

	var ok_pull: bool = intro.trigger_pull_box()
	_assert(ok_pull, "trigger_pull_box() should succeed in WAIT_PULL_BOX")
	_assert(intro._beat == IntroScript.Beat.PULL_AND_OPEN, "Expected immediate transition to PULL_AND_OPEN")

	var saw_unbox_card := false
	for _step in range(75):
		await create_timer(0.1).timeout
		if intro._card_active and intro._card_mode == "unbox":
			saw_unbox_card = true
		if intro._beat == IntroScript.Beat.WAIT_TILT_MINI:
			break

	_assert(saw_unbox_card, "Pokemon Key-Item unboxing card should show before WAIT_TILT_MINI")
	_assert(intro._beat == IntroScript.Beat.WAIT_TILT_MINI, "Expected WAIT_TILT_MINI after unboxing sequence, got %s" % str(intro._beat))
	_assert(not intro._card_active and intro._mini_node.visible, "Glass miniature should sit visibly on pedestal in WAIT_TILT_MINI")

	var ok_tilt: bool = intro.trigger_tilt_miniature()
	_assert(ok_tilt, "trigger_tilt_miniature() should succeed in WAIT_TILT_MINI")
	_assert(intro._card_active and intro._card_mode == "tilt", "Miniature inspect card should activate on tilt trigger")

	var saw_world_tilt := false
	var saw_attic := false
	var saw_end_shake := false
	var saw_dramatic_music := false
	var saw_bold_banner := false
	for _i in range(230):
		await create_timer(0.1).timeout
		if intro._event_panel.visible and not intro._event_lbl.text.is_empty():
			saw_bold_banner = true
		if am != null and String(am._current_music_state) == "dramatic":
			saw_dramatic_music = true
		if intro._beat == IntroScript.Beat.WORLD_TILT:
			saw_world_tilt = true
		elif intro._beat == IntroScript.Beat.ATTIC_LANDING or intro._beat == IntroScript.Beat.ATTIC_REVEAL:
			saw_attic = true
			if intro._beat == IntroScript.Beat.ATTIC_REVEAL and intro._shake_t > 0.0 and intro._shake_amp >= 4.0:
				saw_end_shake = true
		elif intro._beat == IntroScript.Beat.DONE:
			break

	_assert(saw_world_tilt, "Should enter WORLD_TILT during Act 3")
	_assert(saw_attic, "Should enter Attic reveal/landing during Act 4")
	_assert(saw_end_shake, "Should trigger strong camera/UI shake during final ATTIC_REVEAL")
	_assert(saw_dramatic_music, "Should switch to intense 'dramatic' music when miniature moves")
	_assert(saw_bold_banner, "Should display bold transition text banners during events")
	_assert(intro._beat == IntroScript.Beat.DONE, "Should finish in DONE, got %s" % str(intro._beat))
	_assert(am != null and String(am._current_music_state) == "calm", "Post-intro transition should switch back to normal 'calm' (calm.ogg) music, got %s" % (String(am._current_music_state) if am != null else "null"))
	_assert(intro._attic_pivot.scale.y < -0.95, "Attic final orientation should match upside-down Attic.tscn")

	if gs != null:
		_assert(gs.story_step == 0, "GameState.story_step should be 0 on intro finish")
		_assert(gs.current_room == "attic", "GameState.current_room should be attic on intro finish")

	var intro2: Node2D = packed.instantiate()
	intro2._skip_to_room_on_finish = false
	root.add_child(intro2)
	await process_frame
	intro2.skip_intro()
	_assert(intro2._beat == IntroScript.Beat.DONE, "skip_intro() should transition straight to DONE")
	intro2.queue_free()
	intro.queue_free()
	await process_frame

	if _failures.is_empty():
		print("INTRO_ALL_CHECKS_PASSED")
		quit(0)
	else:
		quit(1)
