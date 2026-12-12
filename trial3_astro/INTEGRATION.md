# Drop-In Integration Guide (`ujjwal` branch — *The Butterfly Effect*)

This module matches the `ujjwal` branch's folder structure (`src/` + `assets/sprites/miniature/`), renderer (`4.4`, `GL Compatibility`, `1280x720`), and audio system (`AudioManager` + `StoryAudio` autoloads).

## Copy Folders Into `ujjwal` Root
- `assets/sprites/miniature/` -> `assets/sprites/miniature/` (zero filename conflicts)
- `src/miniature/` -> `src/miniature/`

## Standalone Per-Level Scenes (Place Any Level Anywhere!)

Every puzzle is available **both** as a standalone 3D scene (`levels/`) and as a ready-to-drop 2D Among-Us-style overlay modal (`modals/`):

| Puzzle | Standalone 3D Scene | 2D Task Overlay Modal |
|---|---|---|
| 1. First Ripple (Inverted) | `res://src/miniature/levels/Level1_InvertedIntro.tscn` | `res://src/miniature/modals/Modal_Level1_InvertedIntro.tscn` |
| 2. Floodgate Chain (60s) | `res://src/miniature/levels/Level2_PourTheWorld.tscn` | `res://src/miniature/modals/Modal_Level2_PourTheWorld.tscn` |
| 3. Counterbalance Seesaw | `res://src/miniature/levels/Level3_SeesawBalance.tscn` | `res://src/miniature/modals/Modal_Level3_SeesawBalance.tscn` |
| 4. Walking Tortoise | `res://src/miniature/levels/Level4_TortoiseCounterweight.tscn` | `res://src/miniature/modals/Modal_Level4_TortoiseCounterweight.tscn` |
| 5. Far Threshold Relay | `res://src/miniature/levels/Level5_RelayBridge.tscn` | `res://src/miniature/modals/Modal_Level5_RelayBridge.tscn` |
| Full 5-Level Sequence | `res://src/miniature/MiniaturePuzzle.tscn` | `res://src/miniature/MiniatureTaskModal.tscn` |

In `single_level_mode = true` (already enabled on all `levels/` and `modals/`), clearing that single puzzle immediately emits `puzzle_completed` / `task_completed` instead of advancing to the next stage, and hides `[1]..[5]` stage-skip hotkeys.

## Example: Trigger Any Single Level in Any 2D Room (`E - Interact`)

```gdscript
const PourTaskModal := preload("res://src/miniature/modals/Modal_Level2_PourTheWorld.tscn")

var _task_modal: MiniatureTaskModal

func _on_sink_interact() -> void:
	if _task_modal == null:
		_task_modal = PourTaskModal.instantiate()
		add_child(_task_modal)
		_task_modal.task_completed.connect(_on_sink_fixed)
	_task_modal.open_task(true) # true = mirrored A/D controls

func _on_sink_fixed() -> void:
	# Reward item, clue, or story trigger
	pass
```
