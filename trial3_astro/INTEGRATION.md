# Drop-In Integration Guide (`ujjwal` branch — *The Butterfly Effect*)

This module follows the exact folder convention, renderer (`4.4`, `GL Compatibility`, `1280x720`), and audio subsystem (`AudioManager` + `StoryAudio` autoloads) of the `ujjwal` branch.

## Zero-Conflict Folder Mapping

Copy both folders directly into the `ujjwal` repo root (`HUSSHUSS2/`):
- `assets/sprites/miniature/` -> `assets/sprites/miniature/` (zero filename collision with `attic_bg.png`, `bedroom_bg.png`, `girl_sprite.png`, `cat_sprite.png`)
- `src/miniature/` -> `src/miniature/` (`MiniaturePuzzle.tscn`, `MiniaturePuzzle.gd`, `MiniatureTaskModal.tscn`, `MiniatureTaskModal.gd`, `LivelyBot.gd`, `SfxSynth.gd`)

## AudioManager & StoryAudio Auto-Wiring

When mounted in `ujjwal` (where `/root/AudioManager` & `/root/StoryAudio` autoloads exist), `MiniaturePuzzle` automatically plays the real project `.wav` cues and bus ducking:
- Modal Open / Close -> `StoryAudio.on_task_open()` / `on_task_close()` (`-4 dB` Music ducking)
- Stage 1 Relic Ripple -> `AudioManager.PlaySFX("story", "chit_shimmer")`
- Gong Tilt -> `StoryAudio.on_miniature_tilt()` (`world/miniature_tilt` + `story/room_rumble`)
- Plug Crack / Grab -> `AudioManager.PlaySFX("ui", "interact")`
- Gate Break -> `AudioManager.PlaySFX("world", "door_open")`
- Stage 2 Countdown (`<= 10s`) -> `AudioManager.PlaySFX("ui", "tick")`
- Walk / Jump -> `AudioManager.PlaySFX("footsteps", "player_run")` (throttled `0.28s`, priority `2`)
- Stage Cleared -> `StoryAudio.on_task_success()`
- Tipped / Drained / Timeout / Void -> `StoryAudio.on_task_fail()` (+ `story/rumble` on capsize)
- Standalone (without `AudioManager`): automatically uses `MiniatureSfxSynth`.

## Launch from Any 2D Room (`E - Interact`)

```gdscript
const MiniatureModalScene := preload("res://src/miniature/MiniatureTaskModal.tscn")

var _modal: MiniatureTaskModal
var _saved_state: Dictionary = {}

func _open_miniature_task() -> void:
	if _modal == null:
		_modal = MiniatureModalScene.instantiate()
		add_child(_modal)
		_modal.task_completed.connect(_on_miniature_done)
		_modal.task_closed.connect(_on_miniature_closed)
		_modal.stage_completed.connect(_on_stage_done)
		if not _saved_state.is_empty():
			_modal.apply_state(_saved_state)
	_modal.open_task(true) # true = mirrored A/D controls

func _on_miniature_closed() -> void:
	_saved_state = _modal.get_state()
```
