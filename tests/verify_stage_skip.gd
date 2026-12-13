extends SceneTree

var _failures: Array[String] = []


func _fail(msg: String) -> void:
	_failures.append(msg)
	printerr("FAIL: ", msg)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var gs := root.get_node_or_null("GameState")
	_assert(gs != null, "GameState autoload must exist")
	if gs == null:
		quit(1)
		return
	var overlay := gs.get("_stage_skip_overlay") as StageSkipOverlay
	_assert(overlay != null, "GameState should attach StageSkipOverlay automatically")
	if overlay == null:
		quit(1)
		return

	# Check Tab / F9 toggle & pause handling
	overlay.set_menu_open(true)
	_assert(bool(overlay.get("_menu_open")) and paused, "Opening StageSkipOverlay should pause tree")
	overlay.set_menu_open(false)
	_assert(not bool(overlay.get("_menu_open")) and not paused, "Closing StageSkipOverlay should unpause tree")

	var expected := [
		{"id": "intro", "room": "attic", "step": 0},
		{"id": "chase_bedroom", "room": "bedroom", "step": 11},
		{"id": "attic", "room": "attic", "step": 0},
		{"id": "living_fire", "room": "living", "step": 0},
		{"id": "lamp_seesaw", "room": "bedroom", "step": 2},
		{"id": "miniature_double", "room": "bedroom", "step": 4},
		{"id": "living_box", "room": "living", "step": 4},
		{"id": "kitchen_sink", "room": "kitchen", "step": 5},
		{"id": "spot_diff", "room": "bedroom", "step": 6},
		{"id": "kitchen_cloth", "room": "kitchen", "step": 7},
		{"id": "suitcase", "room": "bedroom", "step": 8},
		{"id": "merge_dc", "room": "bedroom", "step": 8},
		{"id": "after_hs_dream", "room": "bedroom", "step": 10},
		{"id": "drawer_key", "room": "bedroom", "step": 10},
		{"id": "chase_kitchen", "room": "kitchen", "step": 11},
		{"id": "hide_seek", "room": "bedroom", "step": 8},
		{"id": "intro", "room": "attic", "step": 0},
	]

	for entry in expected:
		var sid := String(entry["id"])
		overlay.jump_to_stage(sid)
		await process_frame
		await process_frame
		_assert(not paused, "Tree must be unpaused after jumping to '%s'" % sid)
		_assert(String(gs.get("current_room")) == String(entry["room"]), "Stage '%s' should target room '%s' (got '%s')" % [sid, entry["room"], String(gs.get("current_room"))])
		_assert(int(gs.get("story_step")) == int(entry["step"]), "Stage '%s' should set story_step=%d (got %d)" % [sid, int(entry["step"]), int(gs.get("story_step"))])
		if sid == "intro":
			_assert(current_scene != null and current_scene is IntroSequence, "Stage 'intro' must load IntroSequence")

	# Clean up controllers & audio before quit
	overlay.jump_to_stage("attic")
	await process_frame
	var hs := HideAndSeekController.get_or_create(self)
	if hs != null:
		hs.force_reset_for_stage_skip(false)
	var fc := FinalChaseController.get_or_create(self)
	if fc != null:
		fc.force_reset_for_stage_skip()
	var am := root.get_node_or_null("AudioManager")
	if am != null and am.has_method("stop_all_audio_for_ending"):
		am.call("stop_all_audio_for_ending")

	if _failures.is_empty():
		print("STAGE_SKIP_ALL_CHECKS_PASSED")
		quit(0)
	else:
		quit(1)
