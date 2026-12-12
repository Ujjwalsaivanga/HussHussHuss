extends Node

## CP1-R AudioManager Verification Harness
## Keys 1-6: CP1 manual triggers | Key 7: Test A (high steals low) | Key 8: Test B (low cannot steal high)
## In headless mode (or with --run-cp1-tests), executes all CP1-R checks (items 1-9 + API smoke check) and quits.

func _ready() -> void:
	if DisplayServer.get_name() == "headless" or "--run-cp1-tests" in OS.get_cmdline_user_args():
		call_deferred("_run_all_cp1r_checks")


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_1:
			AudioManager.PlaySFX("ui", "success")
		KEY_2:
			AudioManager.PlaySFX("world", "knock")
		KEY_3:
			AudioManager.PlaySFX("story", "clang")
		KEY_4:
			AudioManager.PlaySFX("footsteps", "player_run")
		KEY_5:
			AudioManager.PlayVoice("darling_hide")
		KEY_6:
			AudioManager.PlayMusic("calm")
		KEY_7:
			_run_test_a()
		KEY_8:
			_run_test_b()


func _make_dummy_wav(seconds: float = 1.0) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(int(8000.0 * seconds))
	data.fill(0)
	wav.data = data
	return wav


func _seed_missing_test_streams() -> void:
	var dummy_wav := _make_dummy_wav(2.0)
	var test_paths: Array[String] = [
		"res://assets/audio/sfx/ui/success.wav",
		"res://assets/audio/sfx/story/clang.wav",
		"res://assets/audio/sfx/footsteps/player_run.wav",
		"res://assets/audio/music/calm.ogg",
	]
	for p in test_paths:
		if not AudioManager._stream_cache.has(p) and not ResourceLoader.exists(p):
			print("[TEST] seeding in-memory dummy stream for missing asset: %s" % p)
			AudioManager._stream_cache[p] = dummy_wav


func _count_pool_usage() -> Dictionary:
	var in_use_count: int = 0
	var priorities: Array[int] = []
	var buses: Dictionary = {}
	for entry in AudioManager.Pool:
		if entry["in_use"]:
			in_use_count += 1
			priorities.append(entry["priority"])
			var b: String = entry["player"].bus
			buses[b] = buses.get(b, 0) + 1
	return {"in_use": in_use_count, "priorities": priorities, "buses": buses}


func _run_test_a() -> void:
	print("\n--- TEST A: high steals low (clang 9 > footstep 2) ---")
	AudioManager.StopAllSFX()
	for i in range(10):
		AudioManager.PlaySFX("footsteps", "player_run")
	var before := _count_pool_usage()
	print("[TEST A] before steal: in_use=%d priorities=%s" % [before["in_use"], str(before["priorities"])])
	AudioManager.PlaySFX("story", "clang")
	var after := _count_pool_usage()
	print("[TEST A] after steal: in_use=%d buses=%s" % [after["in_use"], str(after["buses"])])


func _run_test_b() -> void:
	print("\n--- TEST B: low cannot steal high (footstep 2 <= ui 10) ---")
	AudioManager.StopAllSFX()
	for i in range(10):
		AudioManager.PlaySFX("ui", "success")
	var before := _count_pool_usage()
	print("[TEST B] before drop: in_use=%d priorities=%s" % [before["in_use"], str(before["priorities"])])
	AudioManager.PlaySFX("footsteps", "player_run")
	var after := _count_pool_usage()
	print("[TEST B] after drop: in_use=%d buses=%s" % [after["in_use"], str(after["buses"])])


func _run_all_cp1r_checks() -> void:
	print("\n=== CP1-R VERIFICATION START ===")
	print("[API SMOKE] linear_to_db(0.5) = %s" % str(linear_to_db(0.5)))
	print("[API SMOKE] AudioServer.get_bus_index('Music') = %d" % AudioServer.get_bus_index("Music"))

	print("\n--- CP1 Step 7: Real asset path calls ---")
	AudioManager.PlaySFX("ui", "success")
	AudioManager.PlaySFX("world", "knock")
	AudioManager.PlaySFX("story", "clang")
	AudioManager.PlaySFX("footsteps", "player_run")
	AudioManager.PlayVoice("darling_hide")
	AudioManager.PlayMusic("calm")

	print("\n--- Item 5: Missing resource test ---")
	AudioManager.PlaySFX("ui", "does_not_exist")

	# Seed in-memory streams for any missing assets so items 4, 6, 7, 8 can be verified
	_seed_missing_test_streams()

	print("\n--- Item 4: Resource caching test ---")
	AudioManager.PlaySFX("ui", "success")
	AudioManager.PlaySFX("ui", "success")

	_run_test_a()
	_run_test_b()

	print("\n--- Item 7: StopAllSFX ---")
	AudioManager.StopAllSFX()
	var any_playing := false
	for entry in AudioManager.Pool:
		if entry["player"].is_playing():
			any_playing = true
	print("[TEST 7] StopAllSFX -> any pooled player is_playing() == %s" % str(any_playing))

	print("\n--- Item 8: StopAllMusic ---")
	AudioManager.PlayMusic("calm")
	print("[TEST 8] after PlayMusic('calm'): music_player.is_playing() == %s" % str(AudioManager._music_player.is_playing()))
	AudioManager.StopAllMusic()
	print("[TEST 8] after StopAllMusic(): music_player.is_playing() == %s" % str(AudioManager._music_player.is_playing()))

	print("=== CP1-R VERIFICATION END ===")
	get_tree().quit()
