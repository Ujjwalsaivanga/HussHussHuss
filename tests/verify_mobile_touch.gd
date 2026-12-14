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

	var prev_mode := String(gs.get("touch_controls_mode"))
	var touch_hud := gs.get("_touch_hud") as CanvasLayer
	_assert(touch_hud != null, "GameState must mount MobileTouchHUD")
	if touch_hud == null:
		quit(1)
		return

	# 1. Settings toggle in MainMenu + Touch mode cycle
	var mm_ps := load("res://scenes/MainMenu.tscn") as PackedScene
	var mm := mm_ps.instantiate()
	root.add_child(mm)
	current_scene = mm
	await process_frame
	gs.call("set_touch_controls_mode", "auto")
	mm.call("_open_settings")
	mm.call("_on_touch_mode_pressed")
	_assert(String(gs.get("touch_controls_mode")) == "on", "Settings touch toggle auto -> on")
	_assert(bool(gs.call("is_touch_controls_visible")), "Touch mode 'on' must report visible")
	touch_hud._process(0.016)
	_assert(not touch_hud.visible, "MobileTouchHUD should stay hidden on MainMenu")
	mm.call("_on_touch_mode_pressed")
	_assert(String(gs.get("touch_controls_mode")) == "off", "Settings touch toggle on -> off")
	mm.call("_on_touch_mode_pressed")
	_assert(String(gs.get("touch_controls_mode")) == "auto", "Settings touch toggle off -> auto")
	mm.call("_on_touch_mode_pressed") # Back to "on" for active room testing
	mm.queue_free()
	await process_frame

	# 2. LivingRoom multitouch: Stick (index 0) + ACT/E hold (index 1) simultaneously
	gs.call("set_story_step", 4)
	var liv_ps := load("res://scenes/LivingRoom.tscn") as PackedScene
	var liv := liv_ps.instantiate() as RoomBase
	root.add_child(liv)
	current_scene = liv
	await process_frame
	liv.player.global_position = liv.room_world.to_global(Vector2(320.0, 260.0))
	liv.player.force_update_transform()
	await create_timer(0.1).timeout
	touch_hud._process(0.016)
	_assert(touch_hud.visible and String(touch_hud.get("_mode")) == "room", "MobileTouchHUD should show in room mode")

	var tr := root.get_final_transform()
	var st_stick := InputEventScreenTouch.new()
	st_stick.index = 0
	st_stick.pressed = true
	st_stick.position = tr * (MobileTouchHUD.STICK_CENTER + Vector2(24.0, 0.0))
	touch_hud._input(st_stick)
	_assert((gs.get("touch_move_vec") as Vector2).x > 0.5, "Stick right touch must update touch_move_vec.x")
	_assert((liv.player.call("_read_move_input") as Vector2).x > 0.5, "Player._read_move_input must read touch_move_vec")

	var st_act := InputEventScreenTouch.new()
	st_act.index = 1
	st_act.pressed = true
	st_act.position = tr * MobileTouchHUD.ACT_CENTER
	touch_hud._input(st_act)
	_assert(bool(gs.get("touch_interact_held")), "Finger 1 on ACT must set touch_interact_held while finger 0 stays on stick")
	_assert((gs.get("touch_move_vec") as Vector2).x > 0.5, "Multitouch finger 1 must not cancel finger 0 stick")

	# Release fingers cleanly
	st_stick.pressed = false
	touch_hud._input(st_stick)
	st_act.pressed = false
	touch_hud._input(st_act)
	_assert((gs.get("touch_move_vec") as Vector2).is_zero_approx(), "Releasing stick must zero touch_move_vec")
	_assert(not bool(gs.get("touch_interact_held")), "Releasing ACT must clear touch_interact_held")

	# 3. Dialogue tap dismissal
	liv.call("_show_dialogue", "Girl", "Test tap close")
	_assert(liv._dialogue_panel.visible, "Dialogue panel should open")
	var dlg_tap := InputEventMouseButton.new()
	dlg_tap.button_index = MOUSE_BUTTON_LEFT
	dlg_tap.pressed = true
	dlg_tap.position = Vector2(20.0, 20.0)
	liv._dialogue_panel.gui_input.emit(dlg_tap)
	_assert(not liv._dialogue_panel.visible, "Tapping DialoguePanel should dismiss it")

	# 4. Kitchen valve touch buttons (< / >) in KitchenTaskPanel
	var kt := KitchenTaskPanel.new()
	root.add_child(kt)
	kt.open_sink()
	for _w in range(25):
		await create_timer(0.05).timeout
		if int(kt.get("_phase")) == KitchenTaskPanel.Phase.ACTIVE:
			break
	var before_dir: int = int(kt.get("_directions")[0])
	kt.call("_on_valve_turned", -1, 0)
	var after_dir: int = int(kt.get("_directions")[0])
	_assert(after_dir == posmod(before_dir - 1, 4), "CCW valve turn callback must rotate valve counter-clockwise without right-click")
	kt.queue_free()
	await process_frame

	# 5. MiniatureTaskModal visibility in miniature_modal group
	var modal: MiniatureTaskModal = MiniatureTaskModal.launch(liv, MiniaturePuzzle.Stage.SEESAW, Callable(), true, 1.0)
	await process_frame
	touch_hud._process(0.016)
	_assert(modal.is_in_group("miniature_modal"), "MiniatureTaskModal must join 'miniature_modal' group")
	_assert(touch_hud.visible and String(touch_hud.get("_mode")) == "miniature", "MobileTouchHUD must stay active over Seesaw modal")
	_assert(absf(float(modal.puzzle.call("_get_move_x"))) < 0.01, "Miniature puzzle move x should start at 0")
	gs.set("touch_move_vec", Vector2(1.0, 0.0))
	_assert(absf(float(modal.puzzle.call("_get_move_x")) + 1.0) < 0.01, "Miniature puzzle mirrored _get_move_x must read touch_move_vec")
	modal.close_task()
	await process_frame

	# 6. HideAndSeek cutscene -> skip_only mode (while room scene is active)
	var hs := HideAndSeekController.get_or_create(self)
	if hs != null:
		hs.set("_phase", HideAndSeekController.Phase.CUTSCENE_PLAYING)
		touch_hud._process(0.016)
		_assert(touch_hud.visible and String(touch_hud.get("_mode")) == "skip_only", "HideAndSeek cutscene must expose Skip touch button")
		hs.force_reset_for_stage_skip(false)

	liv.queue_free()
	await process_frame

	# Restore clean settings before exit
	gs.call("set_touch_controls_mode", prev_mode)
	gs.call("reset_touch_inputs")
	var am := root.get_node_or_null("AudioManager")
	if am != null and am.has_method("stop_all_audio_for_ending"):
		am.call("stop_all_audio_for_ending")

	if _failures.is_empty():
		print("MOBILE_TOUCH_ALL_CHECKS_PASSED")
		quit(0)
	else:
		quit(1)
