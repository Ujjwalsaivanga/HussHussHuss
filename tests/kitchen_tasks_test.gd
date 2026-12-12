extends SceneTree

var _failures: Array[String] = []


func _init() -> void:
	await process_frame
	var gs := root.get_node("GameState")
	var audio := root.get_node("AudioManager")
	gs.inventory.clear()
	gs.set_held_item("")
	gs.story_step = 4
	gs.sink_fixed = false
	gs.cloth_pulled = false
	gs.code_paper_found = false
	gs.warning_read = true
	gs.cutscene_warning_played = true
	gs.set_objective("Check the kitchen. Something is leaking.")
	var music_state := String(audio.get("_current_music_state"))

	var packed := load("res://scenes/Kitchen.tscn") as PackedScene
	var kitchen := packed.instantiate() as RoomBase
	root.add_child(kitchen)
	await process_frame

	_check(not bool(gs.sink_fixed), "sink should start leaking")
	_check(String(gs.objective_text) == "Check the kitchen. Something is leaking.", "kitchen entry should keep the step-6 objective")
	_check(not kitchen.call("_can_use_cloth"), "cloth should be unavailable before the sink is fixed")
	kitchen.player.global_position = kitchen.room_world.to_global(Vector2(356.0, 202.0))
	var blocked_press := InputEventKey.new()
	blocked_press.keycode = KEY_E
	blocked_press.pressed = true
	kitchen.call("_unhandled_input", blocked_press)
	_check(kitchen._dialogue_panel.visible and "too loud" in kitchen._dialogue_label.text.to_lower(), "blocked cloth interaction should explain that the sink must be fixed")

	kitchen.call("_open_note_panel")
	await create_timer(0.38).timeout
	var panel: KitchenTaskPanel = kitchen.get("_task_panel")
	var note_label := _find_label(panel, "Hot rises, so Red looks to the sky.")
	_check(note_label != null and note_label.text == "Hot rises, so Red looks to the sky.\nCold sinks, so Blue looks to the ground.\nGreen goes with the flow,\nand the flow runs to the right.", "fridge note should show its exact riddle text")
	_check(gs.has_item("sink_note"), "first fridge-note read should add sink_note")
	_check(String(gs.held_item) == "sink_note", "the readable fridge note should be visible in the inventory slot")
	kitchen.get("_task_panel").close_panel()
	await create_timer(0.32).timeout
	_check("instructions for the sink" in kitchen._dialogue_label.text.to_lower(), "first note read should show its dialogue")

	kitchen.call("_open_sink_panel")
	await create_timer(0.38).timeout
	var directions: Array = panel.get("_directions")
	var valves: Array = panel.get("_valves")
	var solution: Array[int] = [0, 2, 1]
	_check(directions != solution, "the randomized valves must not start solved")
	var before_reverse := int(directions[0])
	var reverse_click := InputEventMouseButton.new()
	reverse_click.button_index = MOUSE_BUTTON_RIGHT
	reverse_click.pressed = true
	valves[0].call("_gui_input", reverse_click)
	_check(int(directions[0]) == posmod(before_reverse - 1, 4), "right-click should rotate a valve counter-clockwise")
	for i in range(solution.size()):
		var turns := posmod(solution[i] - int(directions[i]), 4)
		for _turn in range(turns):
			panel.call("_on_valve_turned", 1, i)
	_check(int(panel.get("_correct_count")) == 3, "turning all valves to the solution should stop the leak")
	await create_timer(1.2).timeout
	_check(bool(gs.sink_fixed), "solving the valves should set sink_fixed")
	_check(int(gs.story_step) == 6, "fixing the sink should advance the story to step 6")
	_check(String(gs.objective_text) == "Look around the kitchen for anything else.", "sink completion objective should be updated")
	_check(not kitchen._modal_open, "sink panel should release movement control after closing")
	_check(bool(kitchen.call("_can_use_cloth")), "cloth should become available after the sink is fixed")
	await create_timer(3.1).timeout
	_check(float(kitchen.get("_puddle_alpha")) < 0.02, "the puddle should fade away over three seconds")

	kitchen.call("_open_cloth_panel")
	await create_timer(0.38).timeout
	panel = kitchen.get("_task_panel")
	var cloth_start := Vector2(168.0, 86.0)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = cloth_start
	panel.call("_on_cloth_gui_input", press)
	var motion := InputEventMouseMotion.new()
	motion.position = cloth_start + Vector2(128.0, 0.0)
	panel.call("_on_cloth_gui_input", motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = motion.position
	panel.call("_on_cloth_gui_input", release)
	await create_timer(0.4).timeout
	_check(bool(gs.cloth_pulled), "dragging the cloth beyond the threshold should reveal the paper")
	_check(bool(panel.get("_paper_revealed")), "cloth pull should reveal the underlying paper")
	_check(bool(kitchen.get("_paper_sprite").visible), "the revealed paper should remain reachable in the kitchen if the panel is closed")

	var paper_click := InputEventMouseButton.new()
	paper_click.button_index = MOUSE_BUTTON_LEFT
	paper_click.pressed = true
	paper_click.position = Vector2(372.0, 91.0)
	panel.call("_on_cloth_gui_input", paper_click)
	_check(bool(gs.code_paper_found) and gs.has_item("code_paper"), "clicking the revealed paper should add code_paper")
	_check(String(gs.suitcase_code) == "2718", "GameState should expose suitcase code 2718")
	_check(String(gs.objective_text) == "Open the suitcase in the bedroom.", "paper pickup objective should be updated")
	var code_label := _find_label(panel, "I never end, and I never repeat.")
	_check(code_label != null and code_label.text == "I never end, and I never repeat.\nStart with the two, then the seven, the one, the eight.\nCarry me upstairs to the case that has travelled far.\nIt opens only for the number that Euler loved.", "code-paper panel should show the exact riddle")
	_check(panel._footer.text == "[ ] [ ] [ ] [ ]", "code paper should show four empty code boxes")
	var hint_button := panel.get("_hint_button") as Button
	var hint_text := panel.get("_hint_text") as Label
	_check(hint_button != null and hint_button.text == "Hint", "code-paper panel should have an optional Hint button")
	if hint_button != null:
		hint_button.emit_signal("pressed")
	_check(hint_text != null and hint_text.visible and hint_text.text == "Euler's number begins 2.718...", "Hint should reveal the optional Euler clue")

	panel.close_panel()
	await create_timer(0.32).timeout
	_check("Four numbers" in kitchen._dialogue_label.text, "paper pickup should show the four-number dialogue")
	_check(kitchen.call("_on_inventory_item_clicked", gs), "inventory click should reopen the code paper")
	await create_timer(0.38).timeout
	_check(int(panel.get("_mode")) == KitchenTaskPanel.Mode.CODE_PAPER, "inventory reread should reopen the same paper panel")
	panel.close_panel()
	await create_timer(0.32).timeout
	_check(String(audio.get("_current_music_state")) == music_state, "kitchen tasks must not start or stop music")

	kitchen.queue_free()
	await process_frame
	if _failures.is_empty():
		print("KITCHEN_TASKS_ALL_CHECKS_PASSED")
		quit(0)
	else:
		for failure in _failures:
			push_error(failure)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _find_label(node: Node, prefix: String) -> Label:
	if node is Label and (node as Label).text.begins_with(prefix):
		return node as Label
	for child in node.get_children():
		var found := _find_label(child, prefix)
		if found != null:
			return found
	return null
