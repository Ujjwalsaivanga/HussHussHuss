# Drop-In Integration Guide — *The Butterfly Effect*

`trial4_companion` is formatted to match *The Butterfly Effect* (`GL Compatibility`, `1280x720`, Godot `4.4+`) and integrates directly with the main game's `AudioManager` and `StoryAudio` autoloads.

## Option A — Launch as an Among-Us-Style Task Overlay (Recommended for 2D Rooms)

1. Copy these folders into the main game project root (`HUSSHUSS2/`):
   - `assets/sprites/` (`cat_sheet.png`, `character_sheet.png`, `exit_door.png`, `gong.png`, `plank.png`, `stone_tile.png`, `water_tile.png`) — zero filename collisions with `attic_bg.png`, `girl_sprite.png`, `cat_sprite.png`, `bedroom_bg.png`.
   - `scripts/` (`LivelyBot.gd`, `LivelyCat.gd`, `SfxSynth.gd`, `SubPuzzleSmallBeginnings.gd`, `SubPuzzleTaskModal.gd`)
   - `scenes/` (`SubPuzzle_SmallBeginnings.tscn`, `SubPuzzleTaskModal.tscn`)

2. In any 2D room scene (e.g., Bedroom / Attic / Living Room), launch the miniature puzzle when the player presses `E`:

```gdscript
const MiniatureModalScene := preload("res://scenes/SubPuzzleTaskModal.tscn")

var _miniature_modal: SubPuzzleTaskModal
var _miniature_state: Dictionary = {}

func _open_miniature_puzzle() -> void:
	if _miniature_modal == null:
		_miniature_modal = MiniatureModalScene.instantiate()
		add_child(_miniature_modal)
		_miniature_modal.task_completed.connect(_on_miniature_completed)
		_miniature_modal.task_closed.connect(_on_miniature_closed)
		_miniature_modal.caption_emitted.connect(_on_miniature_caption)
		if not _miniature_state.is_empty():
			_miniature_modal.apply_state(_miniature_state)
	_miniature_modal.open_task(true) # true = Girl uses mirrored A/D

func _on_miniature_completed(consequences_count: int) -> void:
	# e.g. restore gravity, trigger counterpart event, show diary/chit clue
	pass

func _on_miniature_closed() -> void:
	_miniature_state = _miniature_modal.get_state()

func _on_miniature_caption(text: String) -> void:
	# Optional: forward to Section 13 Caption Bar
	pass
```

## Option B — Mount Directly Inside a 3D Scene or Change Scene

Instantiate `res://scenes/SubPuzzle_SmallBeginnings.tscn` (`SubPuzzleSmallBeginnings`):

- **Exported Properties**
  - `standalone_hud := true` — set `false` when using your own HUD/dialogue box.
  - `manage_camera := true` — set `false` if the parent scene owns `Camera3D`.
  - `girl_mirrored := true` — set `false` once gravity returns to normal.
  - `puzzle_active := true` — pauses simulation & input while dialogue/menus are open.
  - `show_close_button := false` — shows top-right `✕ [Esc]` button in standalone HUD.
  - `use_main_game_audio := true` — automatically routes SFX/ducking through `/root/AudioManager` and `/root/StoryAudio` when present, with `SfxSynth` fallback when standalone.
- **Signals**: `puzzle_completed(consequences_count)`, `puzzle_closed`, `puzzle_reset`, `consequence_triggered(step_name)`, `caption_emitted(text)`
- **Methods**: `open_puzzle(mirrored)`, `close_puzzle()`, `reset_puzzle()`, `set_mirrored(mirrored)`, `set_puzzle_active(active)`, `is_solved()`, `get_state()`, `apply_state(dict)`
