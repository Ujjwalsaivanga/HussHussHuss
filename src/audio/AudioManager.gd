extends Node

## AudioManager (Godot 4.x Autoload Singleton)
## CP2: Music state machine (0.8s crossfade, hard cut to chase), buses, 10-player pool, strict priority stealing.

const POOL_SIZE: int = 10

const MUSIC_VOLUME_DB: float = -4.5
const CROSSFADE_HALF_SEC: float = 0.4
const CROSSFADE_DIP_DB: float = 12.0
const DEFAULT_SFX_DB: float = -3.0
const DEFAULT_FOOTSTEPS_DB: float = -1.0
const DEFAULT_VOICE_DB: float = 0.0
const TASK_PANEL_DUCK_DB: float = -4.0
const MUTED_DB: float = -80.0
const TENSION_MUSIC_PATH: String = "res://assets/audio/tension_music.ogg"
const TENSION_TASK_SFX: Array[String] = [
	"sink_drip",
	"sink_leak",
	"sink_fixed",
	"water_gush",
	"valve_turn",
	"valve_lock",
	"cloth_rustle",
	"paper_rustle",
	"marker_scribble",
	"diff_found",
	"wrong_mark",
	"board_complete",
	"paper_slide",
	"item_reveal",
	"evil_laugh",
	"mother_whisper",
	"light_buzz",
	"electrical_crackle",
	"house_rumble",
	"cat_hiss",
	"footsteps_far",
	"door_slam_far",
	"door_close",
	"door_lock",
	"heartbeat",
	"footsteps_close",
	"knock_1",
	"knock_2",
	"knock_3",
	"frame_drop",
	"creak",
	"chair_slide",
	"clock_tick",
	"item_drop",
	"whisper",
	"item_hang",
	"dreamcatcher_chime",
	"drawer_unlock",
	"drawer_slide",
	"key_pickup",
	"inventory_add",
	"key_clang",
	"key_shine",
	"bulb_pop",
	"key_unlock",
	"caught_sting",
	"bedroom_crash",
	"fire_crackle",
	"ending_whisper",
	"footsteps_heavy",
	"counterpart_footsteps",
	"breath_heavy",
	"whispers",
]
const TENSION_TASK_SFX_DB: float = -4.5

const PRIORITY_UI: int = 10
const PRIORITY_VOICE: int = 10
const PRIORITY_STORY: int = 9
const PRIORITY_WORLD: int = 5
const PRIORITY_FOOTSTEPS: int = 2

const CATEGORY_TO_BUS: Dictionary = {
	"ui": "SFX/UI",
	"world": "SFX/World",
	"story": "SFX/Story",
	"footsteps": "SFX/Footsteps",
}

const CATEGORY_PRIORITY: Dictionary = {
	"ui": PRIORITY_UI,
	"world": PRIORITY_WORLD,
	"story": PRIORITY_STORY,
	"footsteps": PRIORITY_FOOTSTEPS,
}

# Pre-allocated SFX/Voice pool: Array of {player, in_use, priority, started_at}
var Pool: Array[Dictionary] = []
var _loop_players: Dictionary = {}

# Dedicated music player pre-allocated in _ready() (not from Pool)
var _music_player: AudioStreamPlayer = null
var _current_music_state: String = "stop"
var _music_tween: Tween = null
var _warning_audio_fade: Tween = null
var _warning_audio_transition: Tween = null

# Stream cache keyed by resource path
var _stream_cache: Dictionary = {}

# Track base Music bus volume and task panel ducking state
var _music_base_db: float = MUSIC_VOLUME_DB
var _task_panel_open: bool = false
var _pre_puzzle_music_state: String = "stop"
var _warning_cutscene_active: bool = false
var _tension_mode: bool = false
var _chase_mode: bool = false
var _chase_fade_tween: Tween = null
var _missing_sfx_slots: Array[String] = []
var _named_loop_players: Dictionary = {}
var _spatial_panner: AudioEffectPanner = null
var _spatial_player: AudioStreamPlayer = null


func _ready() -> void:
	_ensure_buses()
	_apply_default_bus_volumes()
	_print_bus_tree()
	_init_pool()
	_init_music_player()


func _ensure_buses() -> void:
	# Top-level buses routed to Master
	for bus_name in ["Music", "SFX", "Voice"]:
		_ensure_bus(bus_name, "Master")

	# SFX sub-buses routed to SFX
	for sub_bus in ["SFX/UI", "SFX/World", "SFX/Story", "SFX/Footsteps", "SFX/Spatial"]:
		_ensure_bus(sub_bus, "SFX")
	var sp_idx := AudioServer.get_bus_index("SFX/Spatial")
	if sp_idx != -1 and AudioServer.get_bus_effect_count(sp_idx) == 0:
		_spatial_panner = AudioEffectPanner.new()
		AudioServer.add_bus_effect(sp_idx, _spatial_panner)
	elif sp_idx != -1 and AudioServer.get_bus_effect_count(sp_idx) > 0:
		var eff := AudioServer.get_bus_effect(sp_idx, 0)
		if eff is AudioEffectPanner:
			_spatial_panner = eff as AudioEffectPanner


func _ensure_bus(bus_name: String, send_to: String) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		push_warning("audio: missing bus '%s', creating at runtime" % bus_name)
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)

	if AudioServer.get_bus_send(idx) != send_to:
		AudioServer.set_bus_send(idx, send_to)


func _apply_default_bus_volumes() -> void:
	_set_bus_db("Music", _music_base_db)
	_set_bus_db("SFX", DEFAULT_SFX_DB)
	_set_bus_db("SFX/Footsteps", DEFAULT_FOOTSTEPS_DB)
	_set_bus_db("Voice", DEFAULT_VOICE_DB)


func _print_bus_tree() -> void:
	print("[AudioManager] Bus tree:")
	print("  Master")
	print("  ├── Music")
	print("  ├── Voice")
	print("  └── SFX")
	print("      ├── SFX/UI")
	print("      ├── SFX/World")
	print("      ├── SFX/Story")
	print("      └── SFX/Footsteps")


func _set_bus_db(bus_name: String, db: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		push_error("audio: invalid bus index for '%s'" % bus_name)
		return
	AudioServer.set_bus_volume_db(idx, db)


func _init_pool() -> void:
	Pool.clear()
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "PoolPlayer_%d" % i
		add_child(player)
		var entry: Dictionary = {
			"player": player,
			"in_use": false,
			"priority": 0,
			"started_at": 0.0,
		}
		player.finished.connect(_on_player_finished.bind(entry))
		Pool.append(entry)
	print("[AudioManager] Pool initialized: %d players" % Pool.size())


func _init_music_player() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = "Music"
	_music_player.volume_db = MUSIC_VOLUME_DB
	add_child(_music_player)


func _kill_music_tween() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
		print("[AudioManager] killed active music tween")
	_music_tween = null


func _on_player_finished(entry: Dictionary) -> void:
	entry["in_use"] = false


func _steal_or_play(new_priority: int, clip_name: String) -> Dictionary:
	# 1. Return first free player
	for entry in Pool:
		if not entry["in_use"]:
			return entry

	# 2. Victim selection: lowest priority, tie-break by oldest started_at (smallest timestamp)
	var victim: Dictionary = Pool[0]
	for entry in Pool:
		if entry["priority"] < victim["priority"]:
			victim = entry
		elif entry["priority"] == victim["priority"] and entry["started_at"] < victim["started_at"]:
			victim = entry

	var victim_priority: int = victim["priority"]

	# 3. Strict steal decision: steal ONLY if new_priority > victim_priority
	if new_priority > victim_priority:
		print("[AudioManager] stole slot for <%s> (priority %d > victim %d)" % [clip_name, new_priority, victim_priority])
		var victim_player: AudioStreamPlayer = victim["player"]
		victim_player.stop()
		victim["in_use"] = false
		return victim

	push_warning("audio: dropped <%s> (pool full, priority %d <= victim %d)" % [clip_name, new_priority, victim_priority])
	return {}


func _load_stream(path: String) -> AudioStream:
	if _stream_cache.has(path):
		print("[AudioManager] cache hit: %s" % path)
		return _stream_cache[path]

	if not ResourceLoader.exists(path):
		push_warning("audio: missing file %s" % path)
		return null

	var stream: AudioStream = ResourceLoader.load(path) as AudioStream
	if stream == null:
		push_warning("audio: missing file %s" % path)
		return null

	_stream_cache[path] = stream
	return stream


func PlayMusic(state: String) -> void:
	if state == "stop":
		StopAllMusic()
		return

	if _tension_mode and state != "tension" and not _chase_mode:
		return
	if state not in ["calm", "unsettling", "chase", "chase_music", "puzzle", "tension", "intro_calm", "dramatic"]:
		push_warning("audio: unknown music state '%s'" % state)
		return

	if state == _current_music_state:
		print("[AudioManager] PlayMusic(%s) — already playing, no-op" % state)
		return

	var path: String = TENSION_MUSIC_PATH if state == "tension" else "res://assets/audio/music/%s.ogg" % state
	if state in ["chase", "chase_music"]:
		path = "res://assets/audio/music/chase.ogg"
	elif state != "tension" and not _stream_cache.has(path) and not ResourceLoader.exists(path):
		var wav_path: String = "res://assets/audio/music/%s.wav" % state
		if _stream_cache.has(wav_path) or ResourceLoader.exists(wav_path):
			path = wav_path
	var stream: AudioStream = _load_stream(path)
	if stream == null:
		return

	if stream is AudioStreamWAV:
		var wav_stream := stream as AudioStreamWAV
		if wav_stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			wav_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav_stream.loop_begin = 0
			wav_stream.loop_end = int(round(wav_stream.get_length() * float(wav_stream.mix_rate)))

	if state == "tension":
		var ogg_stream := stream as AudioStreamOggVorbis
		if ogg_stream != null:
			ogg_stream.loop = true
		_kill_music_tween()
		_current_music_state = state
		_music_player.stop()
		_music_player.bus = "Music"
		_music_player.stream = stream
		_music_player.volume_db = -34.0
		_music_player.play()
		_music_tween = create_tween()
		_music_tween.tween_property(_music_player, "volume_db", -20.0, 0.3)
		_music_tween.tween_property(_music_player, "volume_db", MUSIC_VOLUME_DB, 0.3)
		return

	var prev_state: String = _current_music_state
	_kill_music_tween()
	_current_music_state = state
	_music_player.bus = "Music"

	# From silence or hard cut to chase/chase_music/dramatic: immediate playback at MUSIC_VOLUME_DB, no crossfade
	if prev_state == "stop" or state in ["chase", "chase_music", "dramatic"]:
		_music_player.stop()
		_music_player.stream = stream
		_music_player.volume_db = MUSIC_VOLUME_DB
		_music_player.play()
		if state in ["chase", "chase_music", "dramatic"]:
			print("[AudioManager] PlayMusic(%s) — hard cut, volume_db=%.2f" % [state, _music_player.volume_db])
		else:
			print("[AudioManager] PlayMusic(%s) — started from stop, volume_db=%.2f" % [state, _music_player.volume_db])
		return

	# Crossfade (0.8s total: 0.4s dip down, swap stream, 0.4s back up)
	print("[AudioManager] PlayMusic(%s -> %s) — starting 0.8s crossfade" % [prev_state, state])
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", MUSIC_VOLUME_DB - CROSSFADE_DIP_DB, CROSSFADE_HALF_SEC)
	_music_tween.tween_callback(func() -> void:
		print("[AudioManager] crossfade midpoint — swapped to <%s>" % stream.resource_path.get_file())
		_music_player.stream = stream
		_music_player.play()
	)
	_music_tween.tween_property(_music_player, "volume_db", MUSIC_VOLUME_DB, CROSSFADE_HALF_SEC)


func PlaySFX(category: String, clip: String, vol_offset_db: float = 0.0) -> void:
	var key: String = category.to_lower()
	if not CATEGORY_TO_BUS.has(key):
		push_warning("audio: unknown SFX category '%s'" % category)
		return
	var task_sfx_allowed := _tension_mode and key in ["world", "story"] and clip in TENSION_TASK_SFX
	if _warning_cutscene_active or (_tension_mode and key not in ["ui", "footsteps"] and not task_sfx_allowed):
		return

	var path: String = "res://assets/audio/sfx/%s/%s.wav" % [key, clip]
	var stream: AudioStream = _load_stream(path)
	if stream == null:
		return
	if stream is AudioStreamWAV and (stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED:
		var one_shot_wav := stream.duplicate() as AudioStreamWAV
		if one_shot_wav != null:
			one_shot_wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
			stream = one_shot_wav
	if task_sfx_allowed and key == "world":
		_set_bus_db("SFX/World", TENSION_TASK_SFX_DB)

	var new_priority: int = CATEGORY_PRIORITY[key]
	var entry: Dictionary = _steal_or_play(new_priority, clip)
	if entry.is_empty():
		return

	var player: AudioStreamPlayer = entry["player"]
	entry["in_use"] = true
	entry["priority"] = new_priority
	entry["started_at"] = Time.get_ticks_msec() / 1000.0

	player.bus = CATEGORY_TO_BUS[key]
	player.stream = stream
	player.pitch_scale = randf_range(0.93, 1.04) if key == "footsteps" else 1.0
	if clip == "fire_crackle":
		player.volume_db = -10.0 + vol_offset_db
	elif clip == "fire_lit":
		player.volume_db = vol_offset_db
	else:
		player.volume_db = vol_offset_db
	# TEMP TEST LOG — remove in CP6
	print("[AudioManager] PlaySFX(%s,%s) → %s" % [category, clip, path])
	player.play()


## Plays a named SFX slot if a matching .wav/.ogg file exists across sfx or voice; silent when missing.
func PlayNamedSFX(slot: String, preferred_category: String = "ui", vol_offset_db: float = 0.0, pitch_override: float = 1.0) -> bool:
	var clip := slot.strip_edges().to_lower()
	if clip.is_empty():
		return false
	var categories: Array[String] = [preferred_category.to_lower()]
	for fallback_cat in ["ui", "world", "story", "footsteps", "voice"]:
		if not categories.has(fallback_cat):
			categories.append(fallback_cat)
	for cat in categories:
		if not CATEGORY_TO_BUS.has(cat) and cat != "voice":
			continue
		for ext in ["wav", "ogg"]:
			var path := "res://assets/audio/sfx/%s/%s.%s" % [cat, clip, ext]
			if cat == "voice":
				path = "res://assets/audio/voice/%s.%s" % [clip, ext]
			if ResourceLoader.exists(path):
				var stream := _load_stream(path)
				if stream == null:
					continue
				if is_equal_approx(pitch_override, 1.0) and cat != "voice":
					PlaySFX(cat, clip, vol_offset_db)
				else:
					if stream is AudioStreamWAV and (stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED:
						var one_shot := stream.duplicate() as AudioStreamWAV
						if one_shot != null:
							one_shot.loop_mode = AudioStreamWAV.LOOP_DISABLED
							stream = one_shot
					var prio: int = PRIORITY_VOICE if cat == "voice" else int(CATEGORY_PRIORITY.get(cat, PRIORITY_STORY))
					var entry := _steal_or_play(prio, clip)
					if not entry.is_empty():
						var player: AudioStreamPlayer = entry["player"]
						entry["in_use"] = true
						entry["priority"] = prio
						entry["started_at"] = Time.get_ticks_msec() / 1000.0
						player.bus = "Voice" if cat == "voice" else CATEGORY_TO_BUS.get(cat, "SFX/Story")
						player.stream = stream
						player.pitch_scale = pitch_override
						player.volume_db = vol_offset_db
						player.play()
						return true
				return true
	if not _missing_sfx_slots.has(clip):
		_missing_sfx_slots.append(clip)
	return false


func PlayCreepyVoiceEffect(pitch: float = 0.72, vol_db: float = -3.0) -> void:
	# Plays ending_whisper in creepy voice; layers distorted low-pitched sting/laugh when voice file is absent
	var clip_played := PlayNamedSFX("ending_whisper", "voice", vol_db, pitch)
	if not clip_played:
		PlayNamedSFX("creepy_sting", "story", -8.0, 0.74)
		PlayNamedSFXFadeOut("evil_laugh", "story", 1.8, -10.0)


func get_missing_sfx_slots() -> Array[String]:
	return _missing_sfx_slots.duplicate()


func start_chase_music(fade_out_sec: float = 0.5) -> void:
	_warning_cutscene_active = false
	_tension_mode = false
	_chase_mode = true
	_apply_default_bus_volumes()
	for bus_name in ["SFX/UI", "SFX/World", "SFX/Story", "SFX/Spatial"]:
		_set_bus_db(bus_name, 0.0)
	if _chase_fade_tween != null and _chase_fade_tween.is_valid():
		_chase_fade_tween.kill()
	_kill_music_tween()
	if _music_player != null and _music_player.playing and fade_out_sec > 0.02:
		_chase_fade_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_chase_fade_tween.tween_property(_music_player, "volume_db", -40.0, fade_out_sec)
		_chase_fade_tween.tween_callback(func() -> void:
			_current_music_state = "stop"
			if _music_player != null:
				_music_player.pitch_scale = 1.0
			PlayMusic("chase")
		)
	else:
		_current_music_state = "stop"
		if _music_player != null:
			_music_player.pitch_scale = 1.0
		PlayMusic("chase")


func SetChaseMusicUrgency(urgency: float) -> void:
	if _music_player == null or not _chase_mode:
		return
	var u := clampf(urgency, 0.0, 1.0)
	_music_player.pitch_scale = lerpf(1.0, 1.16, u)
	if _chase_fade_tween == null or not _chase_fade_tween.is_valid():
		_music_player.volume_db = MUSIC_VOLUME_DB + lerpf(0.0, 2.2, u)


func PlayNamedLoopSFX(slot: String, preferred_category: String = "world", volume_db: float = 0.0, pitch: float = 1.0) -> bool:
	var clip := slot.strip_edges().to_lower()
	if clip.is_empty():
		return false
	if _named_loop_players.has(clip):
		var ex := _named_loop_players[clip] as AudioStreamPlayer
		if is_instance_valid(ex):
			ex.volume_db = volume_db
			ex.pitch_scale = pitch
			if not ex.playing:
				ex.play()
			return true
		_named_loop_players.erase(clip)
	var categories: Array[String] = [preferred_category.to_lower()]
	for fb in ["world", "story", "footsteps", "ui"]:
		if not categories.has(fb):
			categories.append(fb)
	for cat in categories:
		if not CATEGORY_TO_BUS.has(cat):
			continue
		for ext in ["wav", "ogg"]:
			var path := "res://assets/audio/sfx/%s/%s.%s" % [cat, clip, ext]
			if ResourceLoader.exists(path):
				var stream := _load_stream(path)
				if stream == null:
					continue
				var dup := stream.duplicate() as AudioStream
				if dup != null:
					stream = dup
				if stream is AudioStreamWAV:
					var wav_stream := stream as AudioStreamWAV
					wav_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
					wav_stream.loop_begin = 0
					wav_stream.loop_end = int(round(wav_stream.get_length() * float(wav_stream.mix_rate)))
				elif stream is AudioStreamOggVorbis:
					(stream as AudioStreamOggVorbis).loop = true
				var p := AudioStreamPlayer.new()
				p.name = "NamedLoop_%s" % clip
				p.bus = CATEGORY_TO_BUS[cat]
				p.stream = stream
				p.volume_db = volume_db
				p.pitch_scale = pitch
				add_child(p)
				_named_loop_players[clip] = p
				p.play()
				return true
	if not _missing_sfx_slots.has(clip):
		_missing_sfx_slots.append(clip)
	return false


func SetNamedLoopSFXParams(slot: String, volume_db: float, pitch: float = 1.0) -> void:
	var clip := slot.strip_edges().to_lower()
	var p := _named_loop_players.get(clip) as AudioStreamPlayer
	if is_instance_valid(p):
		p.volume_db = volume_db
		p.pitch_scale = pitch


func StopNamedLoopSFX(slot: String) -> void:
	var clip := slot.strip_edges().to_lower()
	var p := _named_loop_players.get(clip) as AudioStreamPlayer
	if is_instance_valid(p):
		p.stop()
		p.queue_free()
	_named_loop_players.erase(clip)


func PlaySpatialNamedSFX(slot: String, pan: float, vol_offset_db: float = 0.0) -> bool:
	var clip := slot.strip_edges().to_lower()
	if clip.is_empty():
		return false
	for cat in ["story", "world", "voice", "ui"]:
		for ext in ["wav", "ogg"]:
			var path := "res://assets/audio/sfx/%s/%s.%s" % [cat, clip, ext]
			if ResourceLoader.exists(path):
				var stream := _load_stream(path)
				if stream == null:
					continue
				if _spatial_panner != null:
					_spatial_panner.pan = clampf(pan, -1.0, 1.0)
				if _spatial_player == null or not is_instance_valid(_spatial_player):
					_spatial_player = AudioStreamPlayer.new()
					_spatial_player.name = "SpatialSFXPlayer"
					_spatial_player.bus = "SFX/Spatial"
					add_child(_spatial_player)
				_spatial_player.stop()
				_spatial_player.stream = stream
				_spatial_player.volume_db = vol_offset_db
				_spatial_player.play()
				return true
	if not _missing_sfx_slots.has(clip):
		_missing_sfx_slots.append(clip)
	return false


func stop_all_audio_for_ending() -> void:
	_chase_mode = false
	_tension_mode = false
	_warning_cutscene_active = false
	if _chase_fade_tween != null and _chase_fade_tween.is_valid():
		_chase_fade_tween.kill()
	StopAllMusic()
	if _music_player != null:
		_music_player.pitch_scale = 1.0
	StopAllSFX()
	for p in _named_loop_players.values():
		if is_instance_valid(p):
			(p as AudioStreamPlayer).stop()
			(p as AudioStreamPlayer).queue_free()
	_named_loop_players.clear()
	if _spatial_player != null and is_instance_valid(_spatial_player):
		_spatial_player.stop()
	_apply_default_bus_volumes()
	for bus_name in ["SFX/UI", "SFX/World", "SFX/Story", "SFX/Spatial"]:
		_set_bus_db(bus_name, 0.0)


func PlayNamedSFXFadeOut(slot: String, preferred_category: String = "story", fade_sec: float = 1.1, peak_db: float = 0.0) -> bool:
	if not PlayNamedSFX(slot, preferred_category, peak_db):
		return false
	var clip := slot.strip_edges().to_lower()
	for entry in Pool:
		var p: AudioStreamPlayer = entry["player"]
		if p != null and p.playing and p.stream != null and clip in p.stream.resource_path.to_lower():
			var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tw.tween_property(p, "volume_db", -42.0, maxf(0.2, fade_sec))
			tw.finished.connect(func() -> void:
				if is_instance_valid(p):
					p.stop()
					p.volume_db = 0.0
			)
			break
	return true


## Smoothly ducks active music player to a linear ratio (e.g. 0.30 = 30%, 0.60 = 60%, 1.0 = full).
func SetMusicLinearDuck(ratio: float, fade_sec: float = 0.4) -> void:
	if _music_player == null:
		return
	_kill_music_tween()
	var target_db := MUSIC_VOLUME_DB + linear_to_db(clampf(ratio, 0.05, 1.0))
	if fade_sec <= 0.01:
		_music_player.volume_db = target_db
		return
	_music_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_music_tween.tween_property(_music_player, "volume_db", target_db, fade_sec)


func PlayLoopSFX(category: String, clip: String, volume_db: float = 0.0) -> bool:
	var key := category.to_lower()
	if not CATEGORY_TO_BUS.has(key):
		push_warning("audio: unknown SFX category '%s'" % category)
		return false
	var task_sfx_allowed := _tension_mode and key == "world" and clip in TENSION_TASK_SFX
	if _warning_cutscene_active or (_tension_mode and key not in ["ui", "footsteps"] and not task_sfx_allowed):
		return false

	var slot := "%s/%s" % [key, clip]
	if _loop_players.has(slot):
		var existing := _loop_players[slot] as AudioStreamPlayer
		if is_instance_valid(existing):
			existing.volume_db = volume_db
			if not existing.playing:
				existing.play()
			return true
		_loop_players.erase(slot)

	var path := "res://assets/audio/sfx/%s/%s.wav" % [key, clip]
	var stream := _load_stream(path)
	if stream == null:
		return false
	var dup_loop := stream.duplicate() as AudioStream
	if dup_loop != null:
		stream = dup_loop
	if stream is AudioStreamWAV:
		var wav_stream := stream as AudioStreamWAV
		wav_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav_stream.loop_begin = 0
		wav_stream.loop_end = int(round(wav_stream.get_length() * float(wav_stream.mix_rate)))
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	if task_sfx_allowed:
		_set_bus_db("SFX/World", TENSION_TASK_SFX_DB)

	var player := AudioStreamPlayer.new()
	player.name = "Loop_%s_%s" % [key, clip]
	player.bus = CATEGORY_TO_BUS[key]
	player.stream = stream
	player.volume_db = volume_db
	add_child(player)
	_loop_players[slot] = player
	player.play()
	return true


func SetLoopSFXVolume(category: String, clip: String, volume_db: float) -> void:
	var player := _loop_players.get("%s/%s" % [category.to_lower(), clip]) as AudioStreamPlayer
	if is_instance_valid(player):
		player.volume_db = volume_db


func StopLoopSFX(category: String, clip: String) -> void:
	var slot := "%s/%s" % [category.to_lower(), clip]
	var player := _loop_players.get(slot) as AudioStreamPlayer
	if is_instance_valid(player):
		player.stop()
		player.queue_free()
	_loop_players.erase(slot)


func PlayVoice(clip: String) -> void:
	if _warning_cutscene_active or _tension_mode:
		return
	var path: String = "res://assets/audio/voice/%s.wav" % clip
	var stream: AudioStream = _load_stream(path)
	if stream == null:
		return

	var entry: Dictionary = _steal_or_play(PRIORITY_VOICE, clip)
	if entry.is_empty():
		return

	var player: AudioStreamPlayer = entry["player"]
	entry["in_use"] = true
	entry["priority"] = PRIORITY_VOICE
	entry["started_at"] = Time.get_ticks_msec() / 1000.0

	player.bus = "Voice"
	player.stream = stream
	player.pitch_scale = 1.0
	player.volume_db = 0.0
	player.play()


func SetTaskPanelOpen(open: bool) -> void:
	_task_panel_open = open
	var target_db: float = _music_base_db + (TASK_PANEL_DUCK_DB if open else 0.0)
	_set_bus_db("Music", target_db)


func StopAllMusic() -> void:
	if _tension_mode:
		return
	_kill_music_tween()
	_current_music_state = "stop"
	_pre_puzzle_music_state = "stop"
	if _music_player != null:
		_music_player.stop()


func EnterPuzzleMusic() -> void:
	if _current_music_state in ["chase", "chase_music"]:
		return
	if _current_music_state != "puzzle":
		_pre_puzzle_music_state = _current_music_state
	PlayMusic("puzzle")


func ExitPuzzleMusic() -> void:
	if _current_music_state != "puzzle":
		return
	var restore_state: String = _pre_puzzle_music_state
	_pre_puzzle_music_state = "stop"
	if restore_state.is_empty() or restore_state == "stop":
		StopAllMusic()
	else:
		PlayMusic(restore_state)


func StopAllSFX() -> void:
	for entry in Pool:
		var player: AudioStreamPlayer = entry["player"]
		player.stop()
		entry["in_use"] = false
	for player in _loop_players.values():
		if is_instance_valid(player):
			player.stop()
			player.queue_free()
	_loop_players.clear()
	for p in _named_loop_players.values():
		if is_instance_valid(p):
			(p as AudioStreamPlayer).stop()
			(p as AudioStreamPlayer).queue_free()
	_named_loop_players.clear()


func begin_warning_cutscene() -> void:
	_warning_cutscene_active = true
	_tension_mode = true
	if _warning_audio_fade != null and _warning_audio_fade.is_valid():
		_warning_audio_fade.kill()
	if _warning_audio_transition != null and _warning_audio_transition.is_valid():
		_warning_audio_transition.kill()
	_kill_music_tween()

	_warning_audio_fade = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_warning_audio_fade.tween_property(_music_player, "volume_db", MUTED_DB, 0.4)
	_warning_audio_fade.tween_method(func(db: float) -> void: _set_bus_db("SFX", db), DEFAULT_SFX_DB, MUTED_DB, 0.4)
	_warning_audio_fade.tween_method(func(db: float) -> void: _set_bus_db("Voice", db), DEFAULT_VOICE_DB, MUTED_DB, 0.4)

	_warning_audio_transition = create_tween()
	_warning_audio_transition.tween_interval(0.4)
	_warning_audio_transition.tween_callback(func() -> void:
		StopAllSFX()
		_music_player.stop()
		_current_music_state = "stop"
		PlayMusic("tension")
	)


func end_warning_cutscene() -> void:
	_warning_cutscene_active = false
	_tension_mode = true
	_set_bus_db("SFX", DEFAULT_SFX_DB)
	_set_bus_db("SFX/UI", -8.0)
	_set_bus_db("SFX/Footsteps", -8.0)
	_set_bus_db("SFX/World", MUTED_DB)
	_set_bus_db("SFX/Story", MUTED_DB)
	_set_bus_db("Voice", MUTED_DB)
	if _music_player != null and _current_music_state == "tension":
		_kill_music_tween()
		_music_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_music_tween.tween_property(_music_player, "volume_db", MUSIC_VOLUME_DB - 6.0, 0.5)


func stop_tension() -> void:
	_warning_cutscene_active = false
	_tension_mode = false
	if _warning_audio_fade != null and _warning_audio_fade.is_valid():
		_warning_audio_fade.kill()
	if _warning_audio_transition != null and _warning_audio_transition.is_valid():
		_warning_audio_transition.kill()
	_warning_audio_transition = null
	StopAllMusic()
	_apply_default_bus_volumes()
	for bus_name in ["SFX/UI", "SFX/World", "SFX/Story"]:
		_set_bus_db(bus_name, 0.0)
