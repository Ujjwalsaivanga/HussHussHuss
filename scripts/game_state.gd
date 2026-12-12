extends Node

enum Stage {
	OPENING_MINIATURE = 0,
	ATTIC_LIGHT = 1,
	ATTIC_CLEAN = 2,
	ATTIC_CHIT = 3,
	COUNTERPART_DROP = 4,
	TASK_SINK = 5,
	TASK_DIARY = 6,
	TASK_NOTICE_BOARD = 7,
	TASK_DINING_CLOTH = 8,
	TASK_SUITCASE = 9,
	RESTORE_DREAMCATCHER = 10,
	HIDE_WARNING = 11,
	BARRICADE_KITCHEN = 12,
	KITCHEN_KNOCKS = 13,
	HANG_DREAMCATCHER = 14,
	SEARCH_DRAWER = 15,
	FINAL_CHASE = 16,
	ENDING = 17,
}

signal stage_changed(new_stage: int)
signal inventory_changed
signal dialogue_requested(entries: Array)
signal caption_emitted(text: String, duration: float)
signal clue_updated(clue_text: String)
signal warning_banner(text: String, color: Color)
signal chase_restart_requested

const SUITCASE_CODE := "4729"
const CHASE_DURATION := 20.0

var current_stage: int = Stage.OPENING_MINIATURE

# Story & world flags
var miniature_tilted: bool = false
var attic_lit: bool = false
var has_broom: bool = false
var attic_cleaned: bool = false
var chit_read: bool = false
var counterpart_dropped_glass: bool = false
var sink_fixed: bool = false
var diary_read: bool = false
var notice_board_done: bool = false
var dining_cloth_done: bool = false
var suitcase_done: bool = false
var dreamcatcher_restored: bool = false
var kitchen_door_closed: bool = false
var barricade_count: int = 0
var knocks_done: bool = false
var dreamcatcher_hung: bool = false
var has_golden_key: bool = false
var bedroom_door_open_chase: bool = false
var front_door_unlocked: bool = false

# Confirmed inventory items (uncluttered)
# Possible IDs: "dreamcatcher_incomplete", "dreamcatcher_restored", "code_paper", "missing_tassel", "golden_key"
var inventory: Array[String] = []
var selected_inv_item: String = ""

var elapsed_time: float = 0.0
var chase_failures: int = 0
var is_modal_open: bool = false

const CLUES := {
	Stage.OPENING_MINIATURE: "Explore your bedroom. Look at the miniature room showcase.",
	Stage.ATTIC_LIGHT: "It's pitch dark in the attic. Light the fireplace.",
	Stage.ATTIC_CLEAN: "Find the broomstick and sweep away the dusty mess.",
	Stage.ATTIC_CHIT: "A glowing chit appeared in the dust. Inspect it.",
	Stage.COUNTERPART_DROP: "Head down the hatch back to your bedroom.",
	Stage.TASK_SINK: "Clue: 'Where water drips and never rests, three turns will seal the stream.' (Kitchen)",
	Stage.TASK_DIARY: "Clue: 'High in the living room sits what Mother kept behind.'",
	Stage.TASK_NOTICE_BOARD: "Clue: 'Look closely at the family memories pinned on your bedroom board.'",
	Stage.TASK_DINING_CLOTH: "Clue: 'Beneath the kitchen table's cloth, numbers wait in silence.'",
	Stage.TASK_SUITCASE: "Clue: 'What was locked in the living room knows the kitchen's numbers.'",
	Stage.RESTORE_DREAMCATCHER: "Combine the Missing Tassel with the Dreamcatcher in your inventory.",
	Stage.HIDE_WARNING: "Run right to the Kitchen and shut the door behind you!",
	Stage.BARRICADE_KITCHEN: "Push kitchen objects against the closed door to barricade it!",
	Stage.KITCHEN_KNOCKS: "Wait quietly... then open the kitchen door when it is safe.",
	Stage.HANG_DREAMCATCHER: "A crash came from your bedroom! Return there and hang the dreamcatcher.",
	Stage.SEARCH_DRAWER: "A bedroom drawer popped open. Search inside it.",
	Stage.FINAL_CHASE: "RUN! Open the bedroom door [E], leap the clutter, and unlock the Front Door!",
	Stage.ENDING: ""
}

func reset_all() -> void:
	current_stage = Stage.OPENING_MINIATURE
	miniature_tilted = false
	attic_lit = false
	has_broom = false
	attic_cleaned = false
	chit_read = false
	counterpart_dropped_glass = false
	sink_fixed = false
	diary_read = false
	notice_board_done = false
	dining_cloth_done = false
	suitcase_done = false
	dreamcatcher_restored = false
	kitchen_door_closed = false
	barricade_count = 0
	knocks_done = false
	dreamcatcher_hung = false
	has_golden_key = false
	bedroom_door_open_chase = false
	front_door_unlocked = false
	inventory.clear()
	selected_inv_item = ""
	elapsed_time = 0.0
	chase_failures = 0
	is_modal_open = false
	stage_changed.emit(current_stage)
	inventory_changed.emit()
	clue_updated.emit(get_current_clue())

func _process(delta: float) -> void:
	if current_stage != Stage.ENDING:
		elapsed_time += delta

func advance_to(next_stage: int) -> void:
	if next_stage <= current_stage:
		return
	current_stage = next_stage
	stage_changed.emit(current_stage)
	clue_updated.emit(get_current_clue())

func get_current_clue() -> String:
	return String(CLUES.get(current_stage, ""))

func add_item(item_id: String) -> void:
	if not inventory.has(item_id):
		inventory.append(item_id)
		inventory_changed.emit()

func remove_item(item_id: String) -> void:
	if inventory.has(item_id):
		inventory.erase(item_id)
		if selected_inv_item == item_id:
			selected_inv_item = ""
		inventory_changed.emit()

func has_item(item_id: String) -> bool:
	return inventory.has(item_id)

func can_combine_dreamcatcher() -> bool:
	return has_item("dreamcatcher_incomplete") and has_item("missing_tassel")

func combine_dreamcatcher() -> bool:
	if not can_combine_dreamcatcher():
		return false
	remove_item("dreamcatcher_incomplete")
	remove_item("missing_tassel")
	add_item("dreamcatcher_restored")
	dreamcatcher_restored = true
	SoundManager.play_sfx("chime")
	if current_stage == Stage.RESTORE_DREAMCATCHER:
		advance_to(Stage.HIDE_WARNING)
	return true

func get_item_label(item_id: String) -> String:
	match item_id:
		"dreamcatcher_incomplete": return "Dreamcatcher (Incomplete)"
		"dreamcatcher_restored": return "Restored Dreamcatcher"
		"code_paper": return "Code Paper (" + SUITCASE_CODE + ")"
		"missing_tassel": return "Missing Tassel"
		"golden_key": return "Golden Key"
	return item_id

func say(entries: Array) -> void:
	dialogue_requested.emit(entries)

func caption(text: String, duration: float = 3.2) -> void:
	caption_emitted.emit(text, duration)

func show_warning(text: String, col: Color = Color("e05656")) -> void:
	warning_banner.emit(text, col)

func restart_chase_only() -> void:
	chase_failures += 1
	bedroom_door_open_chase = false
	front_door_unlocked = false
	current_stage = Stage.FINAL_CHASE
	stage_changed.emit(current_stage)
	clue_updated.emit(get_current_clue())
	chase_restart_requested.emit()
