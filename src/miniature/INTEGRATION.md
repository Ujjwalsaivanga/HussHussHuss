# Drop-In Integration Guide (`trial3` / `vasist_5` — *The Butterfly Effect*)

The modular puzzle package now lives directly in the root Godot 4.8 project (`640x360` viewport, `Forward Plus` renderer):

- `res://src/miniature/` — 3D puzzle controller, responsive HUD, 2D modal wrapper, standalone level scenes, and standalone modal scenes
- `res://assets/sprites/miniature/` — pixel props, tiles, and character sheet

## 1. Run Any Level Separately (or Trigger Anywhere)

Each level runs independently (`F6` in Godot Editor) or as a drop-in 2D overlay modal over `res://scenes/Main.tscn` (automatically scaled to `640x360` and pausing background movement while open):

| Level | `MiniaturePuzzle.Stage` | Standalone 3D Scene | Drop-In 2D Task Modal |
| --- | --- | --- | --- |
| 1. First Ripple | `MiniaturePuzzle.Stage.INTRO` (`0`) | `res://src/miniature/levels/Level1_InvertedIntro.tscn` | `res://src/miniature/modals/Modal_Level1_InvertedIntro.tscn` |
| 2. Floodgate Chain (60s) | `MiniaturePuzzle.Stage.POUR` (`1`) | `res://src/miniature/levels/Level2_PourTheWorld.tscn` | `res://src/miniature/modals/Modal_Level2_PourTheWorld.tscn` |
| 3. Counterbalance | `MiniaturePuzzle.Stage.SEESAW` (`2`) | `res://src/miniature/levels/Level3_SeesawBalance.tscn` | `res://src/miniature/modals/Modal_Level3_SeesawBalance.tscn` |
| 4. Far Threshold (Relay) | `MiniaturePuzzle.Stage.RELAY` (`3`) | `res://src/miniature/levels/Level4_RelayBridge.tscn` | `res://src/miniature/modals/Modal_Level4_RelayBridge.tscn` |
| Full 4-Level Campaign | `INTRO -> RELAY -> VICTORY` | `res://src/miniature/MiniaturePuzzle.tscn` | `res://src/miniature/MiniatureTaskModal.tscn` |

In `single_level_mode = true` (enabled on all `levels/*.tscn`, `modals/*.tscn`, and `MiniatureTaskModal.launch(...)`), solving that level emits `puzzle_completed` / `task_completed` immediately without advancing to another stage.

## 2. Trigger Any Level from Any Task in `scripts/Main.gd`

Inside `_handle_interact()` in `res://scripts/Main.gd` (lines ~1094–1170), replace or extend any task branch (`"read_chit"`, `"kitchen_sink"`, `"moms_box"`, `"vision_board"`, or `"miniature"`) with a one-liner:

```gdscript
# Example: launch Level 2 ("Floodgate Chain") on the "kitchen_sink" task
elif t == "kitchen_sink":
	MiniatureTaskModal.launch(
		self,
		MiniaturePuzzle.Stage.POUR,
		func() -> void:
			state["sinkFixed"] = true # update your task state here
	)
```

Or drop any of the pre-configured per-level modal scenes in `res://src/miniature/modals/`:

```gdscript
# Example: load a specific standalone modal scene on any task
var modal := preload("res://src/miniature/modals/Modal_Level3_SeesawBalance.tscn").instantiate()
modal.auto_close_on_win_sec = 1.2
modal.task_completed.connect(func() -> void:
	state["miniatureInspected"] = true
)
modal.task_closed.connect(modal.queue_free)
add_child(modal)
```

### Suggested Room/Task Mapping

- `"read_chit"` (Attic) -> `MiniaturePuzzle.Stage.INTRO` (`Modal_Level1_InvertedIntro.tscn`)
- `"kitchen_sink"` (Kitchen) -> `MiniaturePuzzle.Stage.POUR` (`Modal_Level2_PourTheWorld.tscn`)
- `"moms_box"` / `"vision_board"` (Attic / Living) -> `MiniaturePuzzle.Stage.SEESAW` (`Modal_Level3_SeesawBalance.tscn`)
- `"miniature"` (Bedroom showcase) -> `MiniaturePuzzle.Stage.RELAY` (`Modal_Level4_RelayBridge.tscn`)

## 3. Background Pause, Input, and Resolution Behavior

- **Automatic Pause**: `MiniatureTaskModal` uses `process_mode = Node.PROCESS_MODE_ALWAYS` and `pause_background_tree = true`, so opening any puzzle modal over `Main.tscn` freezes player and cat updates underneath and restores the previous pause state on `Close [Esc]` or completion.
- **Responsive Scaling**: Both `MiniaturePuzzle.gd` (anchor-based HUD) and `MiniatureTaskModal.tscn` (`Panel` anchored `0.04..0.96`) adapt cleanly to `640x360` (`vasist_5`) and `1280x720`.
- **Audio**: Uses `AudioManager` / `StoryAudio` autoloads if present in `project.godot`, otherwise falls back cleanly to `MiniatureSfxSynth`.
