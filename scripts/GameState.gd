extends Node

signal story_step_changed(new_step: int)
signal gravity_restored
signal inventory_changed
signal held_item_changed(item_id: String)
signal objective_changed(text: String)
signal dialogue_requested(speaker: String, line: String)
signal warning_diary_closed
signal chase_ready

const ATTIC_LIT_HOLDER_TEX := "res://assets/items/torch_6.png"
const TRIGGER_FLAG := "dreamcatcher_restored"
const WARNING_CUTSCENE_OBJECTIVE := "Check the kitchen. Something is leaking."
const RIDDLE_TEXT := "I hang above the bed where you sleep.\nI have no voice, but I answer a turn.\nToo dim, you squint. Too bright, you blink.\nFind the middle, and the world falls back into place."
const BOX_RIDDLE_TEXT := "High above the cupboard where old memories are kept,\nA dusty cardboard box has quietly slept.\nMarked with a name from the days before the start—\nOpen it to find the truth that broke a mother’s heart."
const WET_NOTE_TEXT := "Look behind the memories you pinned beside your bed.\nTwo frames, one truth.\nFind what changed, and see what was hiding."
const SINK_NOTE_TEXT := "Hot rises, so Red looks to the sky.\nCold sinks, so Blue looks to the ground.\nGreen goes with the flow,\nand the flow runs to the right."
const CODE_PAPER_TEXT := "Seven, three, nine, two —\nfour inked digits hidden beneath the blue-checkered cloth.\nCarry me upstairs to the case that has travelled far.\n7392 opens the lock."
const DREAMCATCHER_RIDDLE_TEXT := "The glass is shattered, the cage is bare,\nSomething unseen now walks the air.\nHang the woven charm upon your bedroom wall—\nBefore the shadow claims the hall."
const DREAMCATCHER_CLOTH_RIDDLE_TEXT := "You hold the charm, though a thread is gone—\nSeek the room where morning breaks at dawn.\nA blue-checked cloth lies flat and neat,\nLift its corner for a hidden sheet."

const ROOM_SCENES := {
	"attic": "res://scenes/Attic.tscn",
	"bedroom": "res://scenes/Bedroom.tscn",
	"living": "res://scenes/LivingRoom.tscn",
	"kitchen": "res://scenes/Kitchen.tscn",
}

var story_step: int = 0
var current_room: String = "attic"
var spawn_tag: String = "start"

var torch_collected: bool = false
var torch_lit: bool = false
var torch_placed_in_holder: bool = false
var broom_collected: bool = false
var dust_cleared: bool = false
var chit_collected: bool = false
var lamp_puzzle_solved: bool = false
var cart_placed: bool = false
var cart_position: Vector2 = Vector2(390.0, 272.0)
var box_collected: bool = false
var miniature_double_seen: bool = false
var sink_leak_active: bool = false
var sink_puzzle_solved: bool = false
var warning_read: bool = false
var cutscene_warning_played: bool = false
var sink_fixed: bool = false
var wet_note_found: bool = false
var board_solved: bool = false
var dreamcatcher_collected: bool = false
var board_found_diffs: Array[int] = []
var cloth_pulled: bool = false
var code_paper_found: bool = false
var suitcase_code: String = "7392"
var suitcase_unlocked: bool = false
var tassel_collected: bool = false
var moms_box_opened: bool = false
var dreamcatcher_restored: bool = false
var dreamcatcher_hung: bool = false
var drawer_opened: bool = false
var golden_key_collected: bool = false
var chase_active: bool = false
var chase_done: bool = false
var game_complete: bool = false
var chase_fail_count: int = 0
var reduce_shake_and_flicker: bool = false
var audio_muted: bool = false
var player_speed_multiplier: float = 1.0
const MobileTouchHUDScript := preload("res://scripts/MobileTouchHUD.gd")

var touch_controls_mode: String = "auto" # "auto" | "on" | "off"
var touch_input_detected: bool = false
var touch_move_vec: Vector2 = Vector2.ZERO
var touch_interact_held: bool = false
var touch_skip_held: bool = false
var _touch_hud: CanvasLayer = null
var hide_seek_started: bool = false
var hide_seek_active: bool = false
var hide_seek_phase: int = 0
var hide_seek_done: bool = false
var hide_seek_elapsed: float = 0.0
var hide_seek_nudged: bool = false
var hide_seek_triggered_events: Array[String] = []

var inventory: Array[String] = []
var held_item: String = ""
var objective_text: String = "Find a way to light up the dark attic."


func is_gravity_flipped() -> bool:
	return story_step < 4


func set_story_step(step: int) -> void:
	var prev := story_step
	story_step = step
	story_step_changed.emit(story_step)
	if prev < 4 and story_step >= 4:
		gravity_restored.emit()


func add_item(item_id: String) -> void:
	if not inventory.has(item_id):
		inventory.append(item_id)
		inventory_changed.emit()


func remove_item(item_id: String) -> void:
	if inventory.has(item_id):
		inventory.erase(item_id)
		if held_item == item_id:
			held_item = ""
			held_item_changed.emit(held_item)
		inventory_changed.emit()


func replace_item(old_id: String, new_id: String) -> void:
	var idx := inventory.find(old_id)
	if idx >= 0:
		inventory[idx] = new_id
	elif not inventory.has(new_id):
		inventory.append(new_id)
	if held_item == old_id or held_item.is_empty():
		held_item = new_id
		held_item_changed.emit(held_item)
	inventory_changed.emit()


func has_item(item_id: String) -> bool:
	return inventory.has(item_id)


func set_held_item(item_id: String) -> void:
	if held_item == item_id:
		return
	held_item = item_id
	held_item_changed.emit(held_item)


func set_objective(text: String) -> void:
	objective_text = text
	objective_changed.emit(objective_text)


func say(speaker: String, line: String) -> void:
	dialogue_requested.emit(speaker, line)


func notify_warning_diary_closed() -> void:
	warning_read = true
	warning_diary_closed.emit()


const CHASE_SETTINGS_PATH := "user://chase_settings.cfg"


func _ready() -> void:
	load_chase_settings()
	apply_audio_mute()
	if _touch_hud == null:
		_touch_hud = MobileTouchHUDScript.new()
		add_child(_touch_hud)


func load_chase_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CHASE_SETTINGS_PATH) == OK:
		reduce_shake_and_flicker = bool(cfg.get_value("safety", "reduce_shake_and_flicker", false))
		audio_muted = bool(cfg.get_value("settings", "audio_muted", false))
		player_speed_multiplier = clampf(float(cfg.get_value("settings", "player_speed_multiplier", 1.0)), 0.6, 1.8)
		var tm := String(cfg.get_value("settings", "touch_controls_mode", "auto"))
		touch_controls_mode = tm if tm in ["auto", "on", "off"] else "auto"


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CHASE_SETTINGS_PATH)
	cfg.set_value("safety", "reduce_shake_and_flicker", reduce_shake_and_flicker)
	cfg.set_value("settings", "audio_muted", audio_muted)
	cfg.set_value("settings", "player_speed_multiplier", player_speed_multiplier)
	cfg.set_value("settings", "touch_controls_mode", touch_controls_mode)
	cfg.save(CHASE_SETTINGS_PATH)


func set_touch_controls_mode(mode: String) -> void:
	touch_controls_mode = mode if mode in ["auto", "on", "off"] else "auto"
	if not is_touch_controls_visible():
		reset_touch_inputs()
	_save_settings()


func is_touch_controls_visible() -> bool:
	if touch_controls_mode == "on":
		return true
	if touch_controls_mode == "off":
		return false
	return DisplayServer.is_touchscreen_available() or touch_input_detected


func reset_touch_inputs() -> void:
	touch_move_vec = Vector2.ZERO
	touch_interact_held = false
	touch_skip_held = false
	if _touch_hud != null and is_instance_valid(_touch_hud):
		_touch_hud.clear_active_touches()


func set_reduce_shake_and_flicker(enabled: bool) -> void:
	reduce_shake_and_flicker = enabled
	_save_settings()


func apply_audio_mute() -> void:
	var idx := AudioServer.get_bus_index("Master")
	if idx >= 0:
		AudioServer.set_bus_mute(idx, audio_muted)


func set_audio_muted(muted: bool) -> void:
	audio_muted = muted
	apply_audio_mute()
	_save_settings()


func set_player_speed_multiplier(mult: float) -> void:
	player_speed_multiplier = clampf(mult, 0.6, 1.8)
	_save_settings()


func reset_all_for_replay() -> void:
	story_step = 0
	current_room = "attic"
	spawn_tag = "start"
	torch_collected = false
	torch_lit = false
	torch_placed_in_holder = false
	broom_collected = false
	dust_cleared = false
	chit_collected = false
	lamp_puzzle_solved = false
	cart_placed = false
	cart_position = Vector2(390.0, 272.0)
	box_collected = false
	miniature_double_seen = false
	sink_leak_active = false
	sink_puzzle_solved = false
	warning_read = false
	cutscene_warning_played = false
	sink_fixed = false
	wet_note_found = false
	board_solved = false
	dreamcatcher_collected = false
	board_found_diffs.clear()
	cloth_pulled = false
	code_paper_found = false
	suitcase_unlocked = false
	tassel_collected = false
	moms_box_opened = false
	dreamcatcher_restored = false
	dreamcatcher_hung = false
	drawer_opened = false
	golden_key_collected = false
	chase_active = false
	chase_done = false
	game_complete = false
	chase_fail_count = 0
	hide_seek_started = false
	hide_seek_active = false
	hide_seek_phase = 0
	hide_seek_done = false
	hide_seek_elapsed = 0.0
	hide_seek_nudged = false
	hide_seek_triggered_events.clear()
	reset_touch_inputs()
	inventory.clear()
	held_item = ""
	objective_text = "Find a way to light up the dark attic."
	inventory_changed.emit()
	held_item_changed.emit("")
	objective_changed.emit(objective_text)


func change_room(room_id: String, entry_tag: String = "") -> void:
	var scene_path: String = ROOM_SCENES.get(room_id, "")
	if scene_path.is_empty():
		return
	reset_touch_inputs()
	current_room = room_id
	spawn_tag = entry_tag
	get_tree().change_scene_to_file(scene_path)
