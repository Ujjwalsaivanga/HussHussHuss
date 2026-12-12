extends Node

## CP3 Act 1-2 Story Sequence Verification Harness
## Walks through all 21 StoryAudio beats in narrative order using real disk assets.


func _ready() -> void:
	call_deferred("_run_story_sequence")


func _beat_task_open() -> void:
	StoryAudio.on_task_open()
	var bus_idx: int = AudioServer.get_bus_index("Music")
	print("[STORY-15] Music bus volume_db after on_task_open = %.2f" % AudioServer.get_bus_volume_db(bus_idx))


func _beat_task_close() -> void:
	StoryAudio.on_task_close()
	var bus_idx: int = AudioServer.get_bus_index("Music")
	print("[STORY-17] Music bus volume_db after on_task_close = %.2f" % AudioServer.get_bus_volume_db(bus_idx))


func _beat_stop_all_music() -> void:
	StoryAudio.on_stop_all_music()
	print("[STORY-21] music is_playing() == %s" % str(AudioManager._music_player.is_playing()))


func _run_story_sequence() -> void:
	print("[STORY-01] on_game_start")
	StoryAudio.on_game_start()
	await get_tree().create_timer(1.0).timeout

	var beats: Array[Array] = [
		["STORY-02", "on_miniature_tilt", Callable(StoryAudio, "on_miniature_tilt")],
		["STORY-03", "on_floor_gives_way", Callable(StoryAudio, "on_floor_gives_way")],
		["STORY-04", "on_landing_thud", Callable(StoryAudio, "on_landing_thud")],
		["STORY-05", "on_fire_lit", Callable(StoryAudio, "on_fire_lit")],
		["STORY-06", "on_broom_pickup", Callable(StoryAudio, "on_broom_pickup")],
		["STORY-07", "on_broom_sweep", Callable(StoryAudio, "on_broom_sweep")],
		["STORY-08", "on_chit_revealed", Callable(StoryAudio, "on_chit_revealed")],
		["STORY-09", "on_paper_rustle", Callable(StoryAudio, "on_paper_rustle")],
		["STORY-10", "on_counterpart_appears", Callable(StoryAudio, "on_counterpart_appears")],
		["STORY-11", "on_glass_drop", Callable(StoryAudio, "on_glass_drop")],
		["STORY-12", "on_glass_shatter", Callable(StoryAudio, "on_glass_shatter")],
		["STORY-13", "on_box_open", Callable(StoryAudio, "on_box_open")],
		["STORY-14", "on_diary_page_turn", Callable(StoryAudio, "on_diary_page_turn")],
		["STORY-15", "on_task_open", Callable(self, "_beat_task_open")],
		["STORY-16", "on_task_success", Callable(StoryAudio, "on_task_success")],
		["STORY-17", "on_task_close", Callable(self, "_beat_task_close")],
		["STORY-18", "on_task_fail", Callable(StoryAudio, "on_task_fail")],
		["STORY-19", "on_item_pickup", Callable(StoryAudio, "on_item_pickup")],
		["STORY-20", "on_item_combine", Callable(StoryAudio, "on_item_combine")],
		["STORY-21", "on_stop_all_music", Callable(self, "_beat_stop_all_music")],
	]

	for beat in beats:
		print("[%s] %s" % [beat[0], beat[1]])
		beat[2].call()
		await get_tree().create_timer(0.9).timeout

	print("=== CP3 STORY SEQUENCE COMPLETE ===")
	get_tree().quit()
