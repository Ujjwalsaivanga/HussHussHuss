extends Node

## StoryAudio (Godot 4.x Autoload Singleton)
## CP3 (REVISED): Semantic story-beat wrapper on top of AudioManager using audio-checklist.md assets only.


# Act 1 — Opening & Attic
func on_game_start() -> void:
	AudioManager.PlayMusic("calm")


func on_miniature_tilt() -> void:
	AudioManager.PlaySFX("world", "miniature_tilt")
	AudioManager.PlaySFX("story", "room_rumble")


func on_floor_gives_way() -> void:
	AudioManager.PlaySFX("story", "room_rumble")


func on_landing_thud() -> void:
	AudioManager.PlaySFX("story", "rumble")


func on_fire_lit() -> void:
	AudioManager.PlaySFX("world", "fire_lit")


func on_broom_pickup() -> void:
	AudioManager.PlaySFX("ui", "interact")


func on_broom_sweep() -> void:
	pass  # no dedicated asset; silent per audio-checklist.md


func on_chit_revealed() -> void:
	AudioManager.PlaySFX("story", "chit_shimmer")


func on_gravity_restored() -> void:
	AudioManager.PlaySFX("story", "gravity_restore")


func on_paper_rustle() -> void:
	pass  # no dedicated asset; silent per audio-checklist.md


# Act 1 — Return & Counterpart
func on_counterpart_appears() -> void:
	AudioManager.PlaySFX("story", "rumble")
	AudioManager.PlayMusic("unsettling")


func on_glass_drop() -> void:
	pass  # no dedicated asset; silent per audio-checklist.md


func on_glass_shatter() -> void:
	AudioManager.PlaySFX("world", "glass_shatter")


# Act 1 — Mother's Diary
func on_box_open() -> void:
	AudioManager.PlaySFX("world", "door_open")


func on_sink_leak_alert() -> void:
	AudioManager.PlaySFX("story", "room_rumble")
	AudioManager.PlaySFX("world", "sink_leak")
	AudioManager.PlayMusic("unsettling")


func on_sink_fixed() -> void:
	AudioManager.PlaySFX("world", "sink_fixed")
	AudioManager.PlaySFX("ui", "success")


func on_diary_page_turn() -> void:
	pass  # no dedicated asset; silent per audio-checklist.md


# Act 2 — Task mini-games
func on_task_open() -> void:
	AudioManager.SetTaskPanelOpen(true)
	AudioManager.PlaySFX("ui", "interact")
	AudioManager.EnterPuzzleMusic()


func on_task_close() -> void:
	AudioManager.SetTaskPanelOpen(false)
	AudioManager.ExitPuzzleMusic()


func on_task_success() -> void:
	AudioManager.PlaySFX("ui", "success")


func on_task_fail() -> void:
	AudioManager.PlaySFX("ui", "fail")


func on_item_pickup() -> void:
	AudioManager.PlaySFX("ui", "success")


func on_item_combine() -> void:
	AudioManager.PlaySFX("ui", "success")
	AudioManager.PlaySFX("story", "chit_shimmer")


# Utility
func on_stop_all_music() -> void:
	AudioManager.StopAllMusic()
