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
	var am := root.get_node_or_null("AudioManager")
	var gs := root.get_node_or_null("GameState")
	_assert(am != null and gs != null, "Autoloads AudioManager & GameState present")
	if am == null or gs == null:
		quit(1)
		return

	# 1. Fireplace continuous loop in LivingRoom (Item 2)
	gs.set("story_step", 4)
	var liv_ps := load("res://scenes/LivingRoom.tscn") as PackedScene
	var liv := liv_ps.instantiate() as RoomBase
	root.add_child(liv)
	await process_frame
	var loop_dict: Dictionary = am.get("_loop_players")
	var fp_player := loop_dict.get("world/fire_crackle") as AudioStreamPlayer
	_assert(fp_player != null and is_instance_valid(fp_player) and fp_player.playing, "Fireplace loop should play continuously in LivingRoom")
	_assert(fp_player != null and fp_player.volume_db <= -10.0, "Fireplace loop should stay gentle/low volume (<= -10 dB)")
	if fp_player != null and fp_player.stream is AudioStreamWAV:
		_assert((fp_player.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "fire_crackle loop player should have LOOP_FORWARD enabled")
	am.call("PlaySFX", "world", "fire_crackle")
	for pe in am.get("Pool"):
		var pp := pe["player"] as AudioStreamPlayer
		if pp != null and pp.stream is AudioStreamWAV:
			_assert((pp.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_DISABLED, "One-shot PoolPlayer must never inherit LOOP_FORWARD from loop cache")
	liv.queue_free()
	await process_frame
	_assert(not am.get("_loop_players").has("world/fire_crackle"), "Fireplace loop should stop when exiting LivingRoom")

	# 2. Marker sound in Spot the Difference (Item 12)
	am.set("_tension_mode", true)
	var nb_ps := load("res://scenes/NoticeBoardPanel.tscn") as PackedScene
	var nb := nb_ps.instantiate() as NoticeBoardPanel
	root.add_child(nb)
	nb.open_board()
	for _w in range(40):
		await create_timer(0.05).timeout
		if int(nb.get("_stage")) == NoticeBoardPanel.Stage.ACTIVE:
			break
	var rect_a: Rect2 = nb.call("_get_photo_rect", 0)
	nb.call("_handle_pointer_down", rect_a.get_center())
	_assert(float(nb.get("_scribble_cooldown")) > 0.1, "Pressing marker on photo should trigger marker_scribble cooldown")
	_assert(not am.call("get_missing_sfx_slots").has("marker_scribble"), "marker_scribble.wav should load cleanly during tension mode")
	nb.queue_free()
	await process_frame

	# 3. Rolling the cloth sound in KitchenTaskPanel (Item 14)
	var kt := KitchenTaskPanel.new()
	root.add_child(kt)
	kt.open_cloth()
	await create_timer(0.45).timeout
	var start_pt := Vector2(168.0, 86.0)
	var mb_down := InputEventMouseButton.new()
	mb_down.button_index = MOUSE_BUTTON_LEFT
	mb_down.pressed = true
	mb_down.position = start_pt
	kt.call("_on_cloth_gui_input", mb_down)
	var mm := InputEventMouseMotion.new()
	mm.position = start_pt + Vector2(16.0, 4.0)
	kt.call("_on_cloth_gui_input", mm)
	_assert(float(kt.get("_cloth_roll_sfx_cd")) > 0.1, "Dragging/rolling the cloth should trigger cloth_rustle roll SFX")
	kt.queue_free()
	await process_frame

	# 4. Bedroom crash after hide-and-seek cutscene fade-in (Item 17)
	var hs := HideAndSeekController.get_or_create(self)
	_assert(hs != null, "HideAndSeekController should instantiate")
	hs.set("_phase", HideAndSeekController.Phase.CUTSCENE_FADE_IN)
	hs.set("_phase_time", 0.0)
	hs.set("_crash_played", false)
	await create_timer(0.24).timeout
	_assert(bool(hs.get("_crash_played")), "Bedroom crash should trigger during post-cutscene fade-in")
	_assert(not am.call("get_missing_sfx_slots").has("bedroom_crash"), "bedroom_crash.wav must exist and play cleanly")
	hs.set("_phase", HideAndSeekController.Phase.IDLE)

	# 5. Drawer opening and Key shine SFX (Items 19 & 21)
	var dp := BedroomDrawerPanel.new()
	root.add_child(dp)
	dp.open_drawer(true)
	await create_timer(0.45).timeout
	_assert(int(dp.get("_last_glint_cycle")) >= 0, "Sparkle glint sound should fire in sync with golden key glint")
	var key_rect: Rect2 = dp.get("_key_rect")
	dp.call("_update_hover", key_rect.get_center())
	_assert(bool(dp.get("_prev_key_hovered")), "Hovering golden key should trigger key_shine preview shimmer")
	dp.call("trigger_key_pickup")
	await create_timer(0.25).timeout
	dp.call("close_zoom_out")
	await create_timer(0.40).timeout
	for slot_req in ["key_shine", "key_pickup", "drawer_slide", "drawer_unlock", "diff_found", "wrong_mark", "board_complete"]:
		var played_ok: bool = am.call("PlayNamedSFX", slot_req, "world")
		_assert(played_ok, "Required sound slot '%s' should load and play cleanly" % slot_req)
	dp.queue_free()
	await process_frame

	# 6. Chase Music (chase.ogg) & dynamic urgency intensity (Item 20)
	am.call("start_chase_music", 0.0)
	am.call("SetChaseMusicUrgency", 1.0)
	var mp := am.get("_music_player") as AudioStreamPlayer
	_assert(mp != null and mp.playing, "Chase music player should actively play")
	_assert(String(am.get("_current_music_state")) == "chase", "Should select chase music state")
	_assert(mp != null and mp.stream != null and mp.stream.resource_path == "res://assets/audio/music/chase.ogg", "chase.ogg must be loaded for chase music")
	_assert(mp != null and mp.pitch_scale >= 1.15, "Urgency scaling should accelerate chase music pitch toward 1.16x")
	am.call("stop_all_audio_for_ending")

	if _failures.is_empty():
		print("MEMBER2_SOUND_ALL_CHECKS_PASSED")
		quit(0)
	else:
		quit(1)
