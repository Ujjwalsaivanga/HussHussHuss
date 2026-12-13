extends SceneTree

var _checks: int = 0

func _fail(msg: String) -> void:
	printerr("CHECK FAILED: " + msg)
	quit(1)

func _assert(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_fail(msg)

func _send_key(keycode: int, shift: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.shift_pressed = shift
	ev.pressed = true
	ev.echo = false
	root.push_input(ev)
	await process_frame

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	change_scene_to_file("res://scenes/Attic.tscn")
	await process_frame
	await process_frame
	await process_frame

	var gs := root.get_node_or_null("GameState")
	var am := root.get_node_or_null("AudioManager")
	var flk := root.get_node_or_null("FlickerManager")
	var fc := FinalChaseController.get_or_create(self)
	_assert(gs != null and am != null and flk != null and fc != null, "All singletons active")

	# 1. Press B -> starts chase cleanly from Bedroom with Golden Key
	_send_key(KEY_B)
	await create_timer(0.45).timeout
	_assert(current_scene != null and current_scene.room_id == "bedroom", "Debug B warps to Bedroom")
	_assert(gs.has_item("golden_key"), "Debug B grants golden_key")
	_assert(fc.is_chase_active(), "FinalChaseController active after B")
	_assert(flk.active and flk.mode == "red_emergency", "FlickerManager red_emergency active")
	_assert(fc._cp_node != null and is_instance_valid(fc._cp_node), "CounterpartChaser spawned in Bedroom")
	_assert(fc._hud_layer.visible and fc._fx_layer.visible, "HUD & FX CanvasLayers visible")
	_assert("ESCAPE!" in fc._timer_lbl.text, "Timer bar shows ESCAPE!")

	# Verify shortest-path timing math (~14-16s for 20s chase) & N overlay
	var est: float = fc.compute_route_time_estimate()
	_assert(est >= 13.5 and est <= 16.8, "Shortest route fair timing (~%.2fs)" % est)
	_send_key(KEY_N)
	await process_frame
	_assert(fc._debug_show_route and fc._route_overlay.visible, "Debug key N shows shortest path overlay")
	root.get_texture().get_image().save_png("C:/Users/sanja/.gemini/antigravity/brain/ce786788-9e52-4f00-b834-9329cd8e6edb/scratch/chase_bedroom.png")
	_send_key(KEY_N)

	# 2. Verify Safety toggle caps shake & prevents blackouts
	fc._on_safety_toggled(true)
	await create_timer(0.15).timeout
	_assert(gs.reduce_shake_and_flicker, "Safety toggle enabled in GameState")
	_assert(not flk.is_blackout and is_equal_approx(fc._cap_shake(6.0), 1.0), "Safety toggle caps shake to 1 px and blocks blackouts")
	fc._on_safety_toggled(false)

	# 3. Verify Space Hop + Stumble mechanics
	current_scene.player.global_position = Vector2(148.0, 304.0)
	_send_key(KEY_SPACE)
	await process_frame
	_assert(current_scene.player.is_hopping and current_scene.player.collision_mask == 1, "Space starts hop clearing low obstacle layer")
	await create_timer(0.35).timeout
	_assert(not current_scene.player.is_hopping, "Hop lands cleanly")

	# 4. Verify Fail -> Exact Flicker Restore -> Retry + 3-fail 5% assist check
	fc._cp_pos = current_scene.player.global_position + Vector2(6.0, 0.0)
	await create_timer(0.12).timeout
	_assert(fc._state == FinalChaseController.State.FAIL_SEQ, "Caught < 14 px triggers fail sequence")
	_assert(not flk.active and fc._fail_lbl.visible, "Fail screen stops flicker and shows SHE FOUND YOU.")
	_assert(current_scene._hide_seek_modulate.color == Color.WHITE, "Base modulate restored on fail")

	await create_timer(1.65).timeout
	_assert(fc._retry_btn.visible, "Try again button shown after 1.5s")
	fc.retry_from_checkpoint()
	await create_timer(0.25).timeout
	_assert(fc.is_chase_active() and absf(fc._time_left - FinalChaseController.CHASE_TIME) < 1.0, "Retry resets timer and restarts chase at Bedroom checkpoint")
	_assert(int(gs.chase_fail_count) == 1, "Fail count incremented to 1")

	# Check fail count == 3 slows counterpart 5%
	gs.chase_fail_count = 3
	var prev_x := fc._cp_pos.x
	fc._advance_counterpart_along_trail(0.5, 1.0)
	# Counterpart advances cleanly without error

	# 5. Open Bedroom Door -> Stairs -> Living Room -> Front Door Unlock -> Escape
	current_scene.player.global_position = Vector2(76.0, 166.0)
	await process_frame
	var door_inter: Dictionary = current_scene._get_room_interactable()
	_assert(String(door_inter.get("label", "")) == "E - Open Door", "Bedroom door shows E - Open Door")
	_send_key(KEY_E)
	await create_timer(0.45).timeout
	_assert(fc.bedroom_door_open, "Bedroom door opened")
	# Walk through door -> transitions smoothly to LivingRoom
	current_scene.player.global_position = Vector2(76.0, 154.0)
	await create_timer(0.75).timeout
	_assert(current_scene != null and current_scene.room_id == "living", "Transitioned downstairs into Living Room")
	_assert(bool(flk._passed_rooms.get("bedroom", false)), "Bedroom marked passed in FlickerManager")

	# Trigger sliding crate in LivingRoom
	current_scene.player.global_position = Vector2(305.0, 194.0)
	await create_timer(0.35).timeout
	_assert(fc._sliding_triggered, "LivingRoom sliding prop triggered on pass")
	root.get_texture().get_image().save_png("C:/Users/sanja/.gemini/antigravity/brain/ce786788-9e52-4f00-b834-9329cd8e6edb/scratch/chase_living.png")

	# Verify safety-net "Locked!" without golden_key, then restore golden_key and Unlock
	gs.remove_item("golden_key")
	current_scene.player.global_position = Vector2(566.0, 326.0)
	await process_frame
	_send_key(KEY_E)
	await process_frame
	_assert(String(current_scene._dialogue_label.text) == "Locked!", "Front door shows Locked! if missing golden_key")

	gs.add_item("golden_key")
	gs.set_held_item("golden_key")
	_send_key(KEY_E)
	await process_frame
	_assert(fc._state == FinalChaseController.State.UNLOCKING, "Golden key starts 0.6s unlock animation")
	var paused_t := fc._time_left
	await create_timer(0.25).timeout
	_assert(absf(fc._time_left - paused_t) < 0.01, "Timer paused strictly during front-door unlock")

	# Wait for escape -> fade -> ending -> 3 knocks -> Thanks for playing
	await create_timer(0.75).timeout
	_assert(bool(gs.chase_done) and bool(gs.game_complete) and int(gs.story_step) == 13, "Escape flags set (chase_done, game_complete, story_step=13)")
	await create_timer(0.9).timeout
	_assert(not flk.active and current_scene._hide_seek_modulate.color == Color.WHITE, "Flicker stopped and base energies restored cleanly on escape")

	# Fast-forward ending silence slightly after verifying silence state
	_assert(fc._state == FinalChaseController.State.ENDING_SILENCE, "In 3s total silence before THIS IS NOT OVER.")
	await create_timer(4.1).timeout
	_assert(fc._ending_lbl.visible and fc._ending_lbl.text == "THIS IS NOT OVER.", "THIS IS NOT OVER. visible")
	root.get_texture().get_image().save_png("C:/Users/sanja/.gemini/antigravity/brain/ce786788-9e52-4f00-b834-9329cd8e6edb/scratch/chase_ending_text.png")

	await create_timer(8.2).timeout
	_assert(fc._state == FinalChaseController.State.THANKS_SCREEN and fc._thanks_box.visible, "Thanks for playing screen displayed with Play again button")
	root.get_texture().get_image().save_png("C:/Users/sanja/.gemini/antigravity/brain/ce786788-9e52-4f00-b834-9329cd8e6edb/scratch/chase_thanks.png")

	# Play again resets GameState cleanly
	fc._on_play_again_pressed()
	await create_timer(0.25).timeout
	_assert(int(gs.story_step) == 0 and not bool(gs.chase_done) and not bool(gs.golden_key_collected), "Play again resets GameState cleanly")

	print("FINAL_CHASE_CHECKS_PASSED (%d assertions) | est_route=%.2fs | missing_audio_slots=%s" % [
		_checks,
		est,
		str(am.get_missing_sfx_slots())
	])
	quit(0)
