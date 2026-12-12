# Drop-In Integration Guide (`ujjwal` branch — *The Butterfly Effect*)

This module matches the `ujjwal` branch's folder structure (`src/` + `assets/sprites/miniature/`), renderer (`4.4`, `GL Compatibility`, `1280x720`), and audio system (`AudioManager` + `StoryAudio` autoloads).

## Copy Folders Into `ujjwal` Root
- `assets/sprites/miniature/` -> `assets/sprites/miniature/` (zero filename conflicts)
- `src/miniature/` -> `src/miniature/`

## Separate Standalone Levels (Run or Place Any Level Independently!)

Each of the 4 levels can be run standalone (`F6` in Godot Editor) or embedded anywhere as a 2D task overlay modal:

| Level | Standalone 3D Scene | 2D Task Overlay Modal |
|---|---|---|
| 1. First Ripple | `res://src/miniature/levels/Level1_InvertedIntro.tscn` | `res://src/miniature/modals/Modal_Level1_InvertedIntro.tscn` |
| 2. Floodgate Chain (60s) | `res://src/miniature/levels/Level2_PourTheWorld.tscn` | `res://src/miniature/modals/Modal_Level2_PourTheWorld.tscn` |
| 3. Counterbalance | `res://src/miniature/levels/Level3_SeesawBalance.tscn` | `res://src/miniature/modals/Modal_Level3_SeesawBalance.tscn` |
| 4. Far Threshold (Relay) | `res://src/miniature/levels/Level4_RelayBridge.tscn` | `res://src/miniature/modals/Modal_Level4_RelayBridge.tscn` |
| All 4 Campaign | `res://src/miniature/MiniaturePuzzle.tscn` | `res://src/miniature/MiniatureTaskModal.tscn` |

In `single_level_mode = true` (already enabled on all `levels/` and `modals/`), clearing that single puzzle immediately emits `puzzle_completed` / `task_completed` instead of advancing to the next stage.
