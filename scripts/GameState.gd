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
const WET_NOTE_TEXT := "Look behind the memories you pinned beside your bed.\nTwo frames, one truth.\nFind what changed, and see what was hiding."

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
var hide_seek_started: bool = false
var hide_seek_active: bool = false
var hide_seek_phase: int = 0
var hide_seek_done: bool = false
var hide_seek_elapsed: float = 0.0
var hide_seek_nudged: bool = false
var hide_seek_triggered_events: Array[String] = []

var inventory: Array[String] = []
var held_item: String = ""
var objective_text: String = "Explore the house."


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


func change_room(room_id: String, entry_tag: String = "") -> void:
	var scene_path: String = ROOM_SCENES.get(room_id, "")
	if scene_path.is_empty():
		return
	current_room = room_id
	spawn_tag = entry_tag
	get_tree().change_scene_to_file(scene_path)
