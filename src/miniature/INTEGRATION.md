# Drop-In Integration Guide (`ujjwal` branch — *The Butterfly Effect*)

The 4-level miniature puzzle package lives in `res://src/miniature/` with sprites in `res://assets/sprites/miniature/`. It auto-wires `/root/AudioManager` & `/root/StoryAudio`, scales cleanly to `640x360` (`GL Compatibility`), and automatically syncs with `RoomBase.set_modal_open(...)` so player movement & room prompts lock while music continues playing ducked.

## 1. Standalone Scenes (`F6` or Task Modals)

| Level | `MiniaturePuzzle.Stage` | Standalone 3D Scene | Drop-In 2D Task Modal |
| --- | --- | --- | --- |
| 1. First Ripple | `MiniaturePuzzle.Stage.INTRO` (`0`) | `res://src/miniature/levels/Level1_InvertedIntro.tscn` | `res://src/miniature/modals/Modal_Level1_InvertedIntro.tscn` |
| 2. Floodgate Chain (60s) | `MiniaturePuzzle.Stage.POUR` (`1`) | `res://src/miniature/levels/Level2_PourTheWorld.tscn` | `res://src/miniature/modals/Modal_Level2_PourTheWorld.tscn` |
| 3. Counterbalance | `MiniaturePuzzle.Stage.SEESAW` (`2`) | `res://src/miniature/levels/Level3_SeesawBalance.tscn` | `res://src/miniature/modals/Modal_Level3_SeesawBalance.tscn` |
| 4. Far Threshold (Relay) | `MiniaturePuzzle.Stage.RELAY` (`3`) | `res://src/miniature/levels/Level4_RelayBridge.tscn` | `res://src/miniature/modals/Modal_Level4_RelayBridge.tscn` |
| Full 4-Level Campaign | `INTRO -> RELAY -> VICTORY` | `res://src/miniature/MiniaturePuzzle.tscn` | `res://src/miniature/MiniatureTaskModal.tscn` |

In `single_level_mode = true` (enabled on all `levels/*.tscn`, `modals/*.tscn`, and `MiniatureTaskModal.launch(...)`), solving that level emits `puzzle_completed` / `task_completed` immediately without advancing to another stage.

## 2. Launch Any Level from Any Room (`Attic.gd`, `Bedroom.gd`, `LivingRoom.gd`, `Kitchen.gd`)

Inside `_on_room_interact(data: Dictionary)` (in any `RoomBase` subclass), open any individual level as a modal overlay in one call:

```gdscript
# Example: launch a miniature puzzle level from a room interactable
elif t == "miniature":
	MiniatureTaskModal.launch(
		self,
		MiniaturePuzzle.Stage.INTRO, # INTRO, POUR, SEESAW, or RELAY
		func() -> void:
			var gs := _get_game_state()
			if gs != null:
				gs.say("Girl", "Everything shifted in miniature...")
	)
```

Or instantiate a standalone modal scene directly (`Modal_Level*.tscn`):

```gdscript
var modal := preload("res://src/miniature/modals/Modal_Level2_PourTheWorld.tscn").instantiate()
modal.auto_close_on_win_sec = 1.2
modal.task_completed.connect(func() -> void:
	# update GameState here
	pass
)
modal.task_closed.connect(modal.queue_free)
add_child(modal)
```

## 3. Notes for `ujjwal` Architecture

- **Audio integration**: `MiniaturePuzzle` automatically calls `StoryAudio.on_task_open()`, `StoryAudio.on_task_close()`, `StoryAudio.on_miniature_tilt()`, and `AudioManager.PlaySFX(...)` (falling back to `MiniatureSfxSynth` only when run outside a project with `AudioManager`).
- **RoomBase locking**: When added as a child of a `RoomBase` scene (`Attic`, `Bedroom`, `LivingRoom`, `Kitchen`), `MiniatureTaskModal` calls `set_modal_open(true)` on open and `set_modal_open(false)` on close instead of pausing the `SceneTree`, so `AudioManager` music and SFX keep playing normally while player movement is locked.
- **Any fallback parent**: If mounted on a scene without `set_modal_open`, it automatically falls back to `get_tree().paused = true`.
