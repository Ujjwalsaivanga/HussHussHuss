extends Node

enum Stage {
	OPENING_BOOK = 0,
	BALANCE = 1,
	HIDDEN_KEY = 2,
	LIGHT_SHADOW = 3,
	MAGNET = 4,
	WIND = 5,
	FINAL_EXIT = 6,
	COMPLETED = 7,
}

signal stage_changed(new_stage: int)
signal journal_updated
signal inventory_changed
signal status_message(text: String)
signal hint_shown(hint_text: String, tier: int)
signal game_completed

const RIDDLES := {
	Stage.OPENING_BOOK: {
		"title": "I. The Misplaced Book",
		"riddle": "\"I have a spine but no bones. Put me where I belong.\"",
		"hints": [
			"Look near the bed on the left side of the room.",
			"A bright red book has been left out of place.",
			"Pick up the misplaced book with [E] and place it into the empty slot on the bookshelf."
		],
		"consequence": "Returning the book dislodged a decorative stone, revealing the room rests on a central balance pivot."
	},
	Stage.BALANCE: {
		"title": "II. The Balance",
		"riddle": "\"Too much on one side, too little on the other. Move the weight until neither side is stronger.\"",
		"hints": [
			"Watch the tilt meter and which side of the bedroom sinks lower.",
			"Both mass and distance from the center stone affect torque (Weight x Distance).",
			"Carry heavy items like the backpack, small table, or chair across the center pivot to level the floor."
		],
		"consequence": "Leveling the floor restarted the wall clock, whose swinging pendulum knocked a brass key behind the bookshelf."
	},
	Stage.HIDDEN_KEY: {
		"title": "III. The Hidden Key",
		"riddle": "\"I hide behind the stories you have read. Move what holds them, and find what fell.\"",
		"hints": [
			"Check behind the upper-left corner of the tall bookshelf.",
			"The small table blocks easy access, and the key sits too high to grab from the floor.",
			"Move the small table aside (revealing a wall switch!), drag the chair beside the shelf, jump up, and press [E] near the glinting key."
		],
		"consequence": "Moving the small table uncovered a wall switch wired to the desk lamp, and you retrieved the brass key."
	},
	Stage.LIGHT_SHADOW: {
		"title": "IV. The Light and the Shadow",
		"riddle": "\"I have no shape of my own, yet I follow everything. Find me where the light cannot reach.\"",
		"hints": [
			"Flip the wall switch near the desk to power the desk lamp.",
			"Notice the faint carved panel high on the center-right wall and the mirror nearby.",
			"Aim the lamp at the mirror with [E]/[Q], rotate the mirror so the reflected beam hits the hidden symbol, and clear any blocking props."
		],
		"consequence": "Illuminating the hidden butterfly glyph opened a concealed wall compartment holding a horseshoe magnet."
	},
	Stage.MAGNET: {
		"title": "V. The Magnet",
		"riddle": "\"I pull without touching. I attract what cannot resist me. Find what I can bring together.\"",
		"hints": [
			"Grab the horseshoe magnet from the open wall compartment.",
			"Walk near small glinting metal items around the room while carrying the magnet—ignore wooden or rubber clutter.",
			"Collect all 3 metal pieces (paperclip, pin, washer), then bring them to the window latch mechanism on the right."
		],
		"consequence": "The metal pieces bridged the counterweight latch, swinging the bedroom window open to the evening breeze."
	},
	Stage.WIND: {
		"title": "VI. The Wind",
		"riddle": "\"You cannot see me, but I move everything. Give me a path, and I will show you the way.\"",
		"hints": [
			"Observe the fluttering loose papers and curtains to see where air flows from the open window.",
			"The paper pinwheel on the desk needs a clear, strong breeze to press the button beneath it.",
			"Open the curtains [E], move the blocking cardboard box away from the desk path, and switch on/aim the desk fan [E]/[Q] toward the pinwheel."
		],
		"consequence": "The spinning pinwheel depressed a hidden desk button, powering the electronic bolt on the exit door."
	},
	Stage.FINAL_EXIT: {
		"title": "VII. The Exit",
		"riddle": "\"You changed the room without changing its walls. What began with one misplaced thing must now bring everything together.\"",
		"hints": [
			"Check the exit door on the far right side of the bedroom.",
			"Both the mechanical lock (brass key) and electronic bolt (pinwheel power) must be ready.",
			"Approach the exit door and press [E] to unlock it and leave the room."
		],
		"consequence": "Every small shift connected together, unlocking the exit at last."
	},
}

var current_stage: int = Stage.OPENING_BOOK
var hint_tier_by_stage: Dictionary = {}

# Persistent world state
var book_returned: bool = false
var stone_fell: bool = false
var room_balanced: bool = false
var key_dropped: bool = false
var has_key: bool = false
var switch_revealed: bool = false
var lamp_on: bool = false
var lamp_angle_idx: int = 0
var mirror_angle_idx: int = 1
var symbol_revealed: bool = false
var compartment_open: bool = false
var has_magnet: bool = false
var metal_collected: Array[String] = []
var latch_activated: bool = false
var window_open: bool = false
var curtains_open: bool = false
var fan_on: bool = false
var fan_angle_idx: int = 0
var pinwheel_activated: bool = false
var door_power_on: bool = false
var door_unlocked: bool = false

# Tracking & recovery
var journal_entries: Array[Dictionary] = []
var undo_stack: Array[Dictionary] = []
var moves_count: int = 0
var hints_used: int = 0
var elapsed_time: float = 0.0
var is_running: bool = true

func _process(delta: float) -> void:
	if is_running and current_stage != Stage.COMPLETED:
		elapsed_time += delta

func reset_all() -> void:
	current_stage = Stage.OPENING_BOOK
	hint_tier_by_stage.clear()
	book_returned = false
	stone_fell = false
	room_balanced = false
	key_dropped = false
	has_key = false
	switch_revealed = false
	lamp_on = false
	lamp_angle_idx = 0
	mirror_angle_idx = 1
	symbol_revealed = false
	compartment_open = false
	has_magnet = false
	metal_collected.clear()
	latch_activated = false
	window_open = false
	curtains_open = false
	fan_on = false
	fan_angle_idx = 0
	pinwheel_activated = false
	door_power_on = false
	door_unlocked = false
	journal_entries.clear()
	undo_stack.clear()
	moves_count = 0
	hints_used = 0
	elapsed_time = 0.0
	is_running = true
	_add_journal_entry(Stage.OPENING_BOOK, RIDDLES[Stage.OPENING_BOOK]["title"], RIDDLES[Stage.OPENING_BOOK]["riddle"], "")
	stage_changed.emit(current_stage)
	inventory_changed.emit()
	journal_updated.emit()

func _ready() -> void:
	_add_journal_entry(Stage.OPENING_BOOK, RIDDLES[Stage.OPENING_BOOK]["title"], RIDDLES[Stage.OPENING_BOOK]["riddle"], "")

func advance_to(next_stage: int) -> void:
	if next_stage <= current_stage:
		return
	var prev := current_stage
	if RIDDLES.has(prev):
		_mark_journal_solved(prev, RIDDLES[prev]["consequence"])
	current_stage = next_stage
	if RIDDLES.has(next_stage):
		_add_journal_entry(next_stage, RIDDLES[next_stage]["title"], RIDDLES[next_stage]["riddle"], "")
	stage_changed.emit(current_stage)
	journal_updated.emit()
	if next_stage == Stage.COMPLETED:
		is_running = false
		game_completed.emit()

func get_current_riddle() -> Dictionary:
	if RIDDLES.has(current_stage):
		return RIDDLES[current_stage]
	return {
		"title": "Level Complete",
		"riddle": "One small move changed everything.",
		"hints": []
	}

func request_next_hint() -> String:
	if not RIDDLES.has(current_stage):
		return ""
	var hints: Array = RIDDLES[current_stage]["hints"]
	var tier: int = int(hint_tier_by_stage.get(current_stage, 0))
	if tier < hints.size():
		tier += 1
		hint_tier_by_stage[current_stage] = tier
		hints_used += 1
	var text: String = hints[clampi(tier - 1, 0, hints.size() - 1)]
	hint_shown.emit(text, tier)
	return text

func record_move(undo_entry: Dictionary) -> void:
	moves_count += 1
	undo_stack.push_back(undo_entry)
	if undo_stack.size() > 30:
		undo_stack.pop_front()

func pop_undo() -> Dictionary:
	if undo_stack.is_empty():
		return {}
	return undo_stack.pop_back()

func emit_status(msg: String) -> void:
	status_message.emit(msg)

func add_metal_piece(piece_id: String) -> void:
	if not metal_collected.has(piece_id):
		metal_collected.append(piece_id)
		inventory_changed.emit()

func _add_journal_entry(stage_id: int, title: String, riddle: String, consequence: String) -> void:
	for e in journal_entries:
		if e["stage"] == stage_id:
			return
	journal_entries.append({
		"stage": stage_id,
		"title": title,
		"riddle": riddle,
		"consequence": consequence,
		"solved": false
	})

func _mark_journal_solved(stage_id: int, consequence: String) -> void:
	for e in journal_entries:
		if e["stage"] == stage_id:
			e["solved"] = true
			e["consequence"] = consequence
			return
