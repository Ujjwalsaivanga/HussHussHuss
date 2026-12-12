# Drop-In Integration Guide (`trial3_astro`) — *The Butterfly Effect*

`trial3_astro` includes the mirrored left-right controls + 3 balance stages (**1. Pour the World**, **2. Weight × Distance Seesaw**, **3. Walking Tortoise Counterweight**) with `LivelyBot` blinking/eye-tracking/walk animations, swaying 3D grass, and elevated drone camera.

Configured for **`GL Compatibility`** (`4.4+`, `1280x720`) to match *The Butterfly Effect* (`HUSSHUSS2`), with automatic `/root/AudioManager` & `/root/StoryAudio` support.

## Launch as a 2D Task Overlay (`PendulumTaskModal.tscn`)

1. Copy `assets/sprites/`, `scripts/` (`LivelyBot.gd`, `Main.gd`, `PendulumTaskModal.gd`), and `scenes/` (`Main.tscn`, `PendulumTaskModal.tscn`) into your Godot project.
2. Instantiate `PendulumTaskModal.tscn` from any 2D room script on `E - Interact`:

```gdscript
const PendulumModalScene := preload("res://scenes/PendulumTaskModal.tscn")

var _modal: PendulumTaskModal
var _saved_state: Dictionary = {}

func _open_balance_task() -> void:
	if _modal == null:
		_modal = PendulumModalScene.instantiate()
		add_child(_modal)
		_modal.task_completed.connect(_on_balance_done)
		_modal.task_closed.connect(_on_balance_closed)
		_modal.stage_completed.connect(_on_stage_done)
		if not _saved_state.is_empty():
			_modal.apply_state(_saved_state)
	_modal.open_task(true) # true = mirrored A/D

func _on_balance_closed() -> void:
	_saved_state = _modal.get_state()
```

## Direct Scene / `PendulumSubPuzzle` Exports & Signals
- Exports on `Main.gd` (`PendulumSubPuzzle`): `standalone_hud`, `manage_camera`, `mirrored_controls`, `puzzle_active`, `hud_layer`, `use_main_game_audio`
- Signals: `stage_completed(stage_idx)`, `puzzle_completed`, `puzzle_failed(reason)`, `puzzle_closed`, `caption_emitted(text)`
- Methods: `open_puzzle(mirrored)`, `close_puzzle()`, `set_puzzle_active(active)`, `set_mirrored(mirrored)`, `is_solved()`, `get_state()`, `apply_state(dict)`
