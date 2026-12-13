extends Node

## CP2 Music State Machine Verification Harness (also retains CP1-R keys 1-8)
## In headless mode (or with --run-cp2-tests), executes all 8 CP2 tests and quits.

var _music_seeded_from_memory: bool = false


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or "--run-cp2-tests" in OS.get_cmdline_user_args():
		call_deferred("_run_all_cp2_checks")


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
			AudioManager.PlayMusic("unsettling")
		KEY_8:
			AudioManager.PlayMusic("chase")
		KEY_9:
			_run_all_cp2_checks()


func _make_dummy_wav(seconds: float = 10.0) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(int(8000.0 * seconds))
	data.fill(0)
	wav.data = data
	return wav


func _seed_missing_music_streams() -> void:
	var music_paths: Array[String] = [
		"res://assets/audio/music/calm.ogg",
		"res://assets/audio/music/unsettling.ogg",
		"res://assets/audio/music/chase.ogg",
	]
	for p in music_paths:
		var wav_p := p.replace(".ogg", ".wav")
		if not AudioManager._stream_cache.has(p) and not AudioManager._stream_cache.has(wav_p) and not ResourceLoader.exists(p) and not ResourceLoader.exists(wav_p):
			print("[TEST] seeding 10s in-memory dummy stream for missing asset: %s" % p)
			var dummy := _make_dummy_wav(10.0)
			dummy.resource_path = p
			AudioManager._stream_cache[p] = dummy
			_music_seeded_from_memory = true


func _run_all_cp2_checks() -> void:
	print("\n=== CP2 MUSIC STATE MACHINE VERIFICATION START ===")
	_seed_missing_music_streams()
	print("[CP2] music_seeded_from_memory = %s" % str(_music_seeded_from_memory))

	# 1. Initial state
	print("\n--- CP2 Test 1: Initial state (PlayMusic('calm')) ---")
	AudioManager.PlayMusic("calm")
	print("[CP2-1] is_playing=%s, _current_music_state=%s, volume_db=%.2f" % [
		str(AudioManager._music_player.is_playing()),
		AudioManager._current_music_state,
		AudioManager._music_player.volume_db,
	])

	# 2. Idempotent no-op
	print("\n--- CP2 Test 2: Idempotent no-op (PlayMusic('calm') again) ---")
	var stream_before: int = AudioManager._music_player.stream.get_instance_id()
	var pos_before: float = AudioManager._music_player.get_playback_position()
	AudioManager.PlayMusic("calm")
	var stream_after: int = AudioManager._music_player.stream.get_instance_id()
	print("[CP2-2] stream_id_unchanged=%s (before=%d, after=%d), pos_before=%.4f" % [
		str(stream_before == stream_after), stream_before, stream_after, pos_before
	])

	# 3. Crossfade calm -> unsettling (sample at 0s, 0.4s, 0.8s)
	print("\n--- CP2 Test 3: Crossfade calm -> unsettling (0.8s) ---")
	AudioManager.PlayMusic("unsettling")
	var v0: float = AudioManager._music_player.volume_db
	await get_tree().create_timer(0.4).timeout
	var v04: float = AudioManager._music_player.volume_db
	await get_tree().create_timer(0.45).timeout
	var v08: float = AudioManager._music_player.volume_db
	print("[CP2-3] volume_db samples: t=0s -> %.2f, t=0.4s -> %.2f, t=0.85s -> %.2f (target MUSIC_VOLUME_DB=%.2f)" % [
		v0, v04, v08, AudioManager.MUSIC_VOLUME_DB
	])

	# 4. Hard cut unsettling -> chase
	print("\n--- CP2 Test 4: Hard cut unsettling -> chase ---")
	AudioManager.PlayMusic("chase")
	var v_immediate: float = AudioManager._music_player.volume_db
	await get_tree().create_timer(0.05).timeout
	var v_005: float = AudioManager._music_player.volume_db
	print("[CP2-4] volume_db immediate=%.2f, at 0.05s=%.2f (target=%.2f), state=%s" % [
		v_immediate, v_005, AudioManager.MUSIC_VOLUME_DB, AudioManager._current_music_state
	])

	# 5. Idempotent chase
	print("\n--- CP2 Test 5: Idempotent chase ---")
	AudioManager.PlayMusic("chase")

	# 6. Stop
	print("\n--- CP2 Test 6: Stop ---")
	AudioManager.PlayMusic("stop")
	print("[CP2-6] is_playing=%s, _current_music_state=%s" % [
		str(AudioManager._music_player.is_playing()),
		AudioManager._current_music_state,
	])

	# 7. Ducking during playback
	print("\n--- CP2 Test 7: Ducking during playback ---")
	AudioManager.PlayMusic("calm")
	await get_tree().create_timer(1.0).timeout
	var music_bus_idx: int = AudioServer.get_bus_index("Music")
	AudioManager.SetTaskPanelOpen(true)
	var ducked_db: float = AudioServer.get_bus_volume_db(music_bus_idx)
	AudioManager.SetTaskPanelOpen(false)
	var restored_db: float = AudioServer.get_bus_volume_db(music_bus_idx)
	print("[CP2-7] bus_idx=%d, ducked_db=%.2f (expected %.2f), restored_db=%.2f (expected %.2f)" % [
		music_bus_idx,
		ducked_db, AudioManager.MUSIC_VOLUME_DB - 4.0,
		restored_db, AudioManager.MUSIC_VOLUME_DB,
	])

	# 8. Rapid state change (calm -> unsettling -> chase while tween is active)
	print("\n--- CP2 Test 8: Rapid state change (calm -> unsettling -> chase) ---")
	AudioManager.PlayMusic("stop")
	AudioManager.PlayMusic("calm")
	await get_tree().create_timer(0.1).timeout
	AudioManager.PlayMusic("unsettling")
	await get_tree().create_timer(0.2).timeout
	var tween_valid_before: bool = AudioManager._music_tween != null and AudioManager._music_tween.is_valid()
	print("[CP2-8] before chase: _music_tween.is_valid()=%s" % str(tween_valid_before))

	AudioManager.PlayMusic("chase")
	var tween_killed_immediate: bool = AudioManager._music_tween == null or not AudioManager._music_tween.is_valid()
	var vol_immediate: float = AudioManager._music_player.volume_db
	var stream_immediate: String = AudioManager._music_player.stream.resource_path.get_file()
	var state_immediate: String = AudioManager._current_music_state
	print("[CP2-8] immediate after chase: tween_killed=%s, volume_db=%.2f, stream=%s, state=%s" % [
		str(tween_killed_immediate), vol_immediate, stream_immediate, state_immediate
	])

	await get_tree().create_timer(0.1).timeout
	var tween_killed_after: bool = AudioManager._music_tween == null or not AudioManager._music_tween.is_valid()
	var vol_after: float = AudioManager._music_player.volume_db
	var stream_after_wait: String = AudioManager._music_player.stream.resource_path.get_file()
	var state_after_wait: String = AudioManager._current_music_state
	print("[CP2-8] after 0.1s wait: tween_killed=%s, volume_db=%.2f, stream=%s, state=%s" % [
		str(tween_killed_after), vol_after, stream_after_wait, state_after_wait
	])

	print("=== CP2 MUSIC STATE MACHINE VERIFICATION END ===")
	get_tree().quit()
