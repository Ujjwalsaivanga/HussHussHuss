extends Node

const SAMPLE_RATE := 22050

enum MusicPhase {
	COZY = 1,
	MYSTICAL = 2,
	MYSTERY = 3,
	TENSE = 4,
	CHASE = 5,
	SILENCE = 6,
}

var _sfx: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0

var _music_player: AudioStreamPlayer
var _music_streams: Dictionary = {}
var current_phase: int = MusicPhase.COZY
var muted: bool = false

func _ready() -> void:
	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	add_child(_music_player)

	_build_sfx()
	_build_music_phases()
	set_music_phase(MusicPhase.COZY)

func _exit_tree() -> void:
	if is_instance_valid(_music_player):
		_music_player.stop()
		_music_player.stream = null
	for p in _sfx_players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_sfx_players.clear()
	_sfx.clear()
	_music_streams.clear()

func set_music_phase(phase: int) -> void:
	if current_phase == phase and _music_player.playing:
		return
	current_phase = phase
	if muted or phase == MusicPhase.SILENCE:
		_music_player.stop()
		return
	if _music_streams.has(phase):
		_music_player.stream = _music_streams[phase]
		_music_player.volume_db = -14.0 if phase != MusicPhase.CHASE else -10.0
		_music_player.play()

func toggle_mute() -> bool:
	muted = not muted
	if muted:
		_music_player.stop()
	else:
		set_music_phase(current_phase)
	return muted

func play_sfx(name: String, volume_db: float = -7.0, pitch: float = 1.0) -> void:
	if muted or _sfx_players.is_empty():
		return
	# Optional user asset override if supplied later
	var custom_path := "res://assets/audio/" + name + ".wav"
	var stream: AudioStream = null
	if ResourceLoader.exists(custom_path):
		stream = load(custom_path)
	elif _sfx.has(name):
		stream = _sfx[name]
	if stream == null:
		return
	var p := _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()

# Backward-compatible helper alias
func play(name: String, volume_db: float = -8.0, pitch: float = 1.0) -> void:
	play_sfx(name, volume_db, pitch)

func _build_sfx() -> void:
	# Layer 2: Environmental SFX
	_sfx["step"] = _tone_noise(0.055, 130.0, 80.0, 0.3, 0.45)
	_sfx["jump"] = _sweep(0.11, 210.0, 390.0, 0.3, "triangle")
	_sfx["door_open"] = _tone_noise(0.22, 160.0, 110.0, 0.3, 0.35)
	_sfx["door_close"] = _tone_noise(0.16, 110.0, 55.0, 0.45, 0.4)
	_sfx["glass_shatter"] = _shatter_sound(0.52)
	_sfx["tap_drip"] = _sweep(0.08, 950.0, 1450.0, 0.28, "sine")
	_sfx["fire_light"] = _tone_noise(0.45, 180.0, 95.0, 0.15, 0.55)
	_sfx["broom_sweep"] = _tone_noise(0.26, 220.0, 140.0, 0.08, 0.45)
	_sfx["barricade"] = _tone_noise(0.24, 125.0, 65.0, 0.4, 0.45)
	_sfx["knock"] = _tone_noise(0.14, 115.0, 52.0, 0.65, 0.35)
	_sfx["crash"] = _shatter_sound(0.75)
	_sfx["clang_rumble"] = _clang_and_rumble(1.6)
	_sfx["click"] = _sweep(0.04, 880.0, 420.0, 0.35, "square")
	_sfx["paper"] = _tone_noise(0.15, 320.0, 180.0, 0.1, 0.35)
	_sfx["chit"] = _arpeggio([659.25, 987.77, 1318.5], 0.08, 0.3)
	_sfx["chime"] = _arpeggio([523.25, 659.25, 783.99, 1046.5], 0.09, 0.32)
	_sfx["success"] = _arpeggio([440.0, 554.37, 659.25, 880.0], 0.08, 0.34)
	_sfx["error"] = _sweep(0.16, 190.0, 115.0, 0.32, "saw")
	_sfx["tilt"] = _sweep(0.5, 145.0, 82.0, 0.35, "saw")

	# Layer 3: Character Sounds
	_sfx["voice_protag"] = _sweep(0.045, 420.0, 480.0, 0.2, "triangle")
	_sfx["voice_mother"] = _sweep(0.22, 310.0, 260.0, 0.25, "sine")
	_sfx["voice_counterpart"] = _sweep(0.14, 190.0, 140.0, 0.3, "saw")
	_sfx["evil_laugh"] = _evil_laugh_sound(1.1)
	_sfx["whisper_end"] = _tone_noise(1.1, 210.0, 140.0, 0.14, 0.38)

func _build_music_phases() -> void:
	# Recurring motif: E4(329.63), G4(392), B4(493.88), A4(440), G4(392), E4(329.63), D4(293.66), E4(329.63)
	_music_streams[MusicPhase.COZY] = _build_motif_loop(MusicPhase.COZY)
	_music_streams[MusicPhase.MYSTICAL] = _build_motif_loop(MusicPhase.MYSTICAL)
	_music_streams[MusicPhase.MYSTERY] = _build_motif_loop(MusicPhase.MYSTERY)
	_music_streams[MusicPhase.TENSE] = _build_motif_loop(MusicPhase.TENSE)
	_music_streams[MusicPhase.CHASE] = _build_motif_loop(MusicPhase.CHASE)

func _build_motif_loop(phase: int) -> AudioStreamWAV:
	var motif := [329.63, 392.00, 493.88, 440.00, 392.00, 329.63, 293.66, 329.63]
	var step_dur := 0.52
	if phase == MusicPhase.MYSTERY:
		step_dur = 0.62
	elif phase == MusicPhase.TENSE:
		step_dur = 0.44
	elif phase == MusicPhase.CHASE:
		step_dur = 0.24

	var step_samples := int(step_dur * SAMPLE_RATE)
	var total := step_samples * motif.size()
	var data := PackedByteArray()
	data.resize(total * 2)

	var p_mel := 0.0
	var p_bass := 0.0
	var p_bell := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = phase * 101

	for s_idx in range(motif.size()):
		var f := float(motif[s_idx])
		# Distort/flatten notes in darker phases while keeping melody recognizable
		if phase == MusicPhase.MYSTERY and (s_idx % 3 == 1):
			f *= 0.944 # minor / out-of-tune feel
		elif phase == MusicPhase.TENSE and (s_idx % 2 == 1):
			f *= 0.96
		elif phase == MusicPhase.CHASE:
			f *= 0.97 if (s_idx % 2 == 1) else 1.03

		var bass_f := f * 0.25
		if phase >= MusicPhase.MYSTERY:
			bass_f = 82.41 if (s_idx % 2 == 0) else 77.78 # E2 / D#2 tension

		for i in range(step_samples):
			var t := float(i) / float(step_samples)
			p_mel += f / SAMPLE_RATE
			p_bass += bass_f / SAMPLE_RATE
			p_bell += (f * 2.0) / SAMPLE_RATE

			var env := exp(-t * (3.2 if phase == MusicPhase.COZY else 4.5)) * minf(t * 25.0, 1.0)
			var mel := sin(p_mel * TAU) * env * 0.26
			var bass := (sin(p_bass * TAU) * 0.7 + sin(p_bass * TAU * 2.0) * 0.3) * 0.2
			var extra := 0.0

			match phase:
				MusicPhase.COZY:
					# Warm lo-fi soft kick on beats 0, 4
					if (s_idx % 4 == 0) and t < 0.25:
						extra += sin(t * 240.0 * (1.0 - t * 2.0)) * (1.0 - t * 4.0) * 0.22
				MusicPhase.MYSTICAL:
					# Soft bell shimmer + reversed-feel swell
					var rev_env := t * t * (1.0 - t) * 4.0
					extra += sin(p_bell * TAU) * rev_env * 0.16
				MusicPhase.MYSTERY:
					# Low drone + irregular tick
					extra += sin(float(i + s_idx * step_samples) / SAMPLE_RATE * 55.0 * TAU) * 0.12
					if t < 0.04 and (s_idx == 0 or s_idx == 3 or s_idx == 5):
						extra += rng.randf_range(-0.18, 0.18)
				MusicPhase.TENSE:
					# Silence drops on beat 6, pulse otherwise
					if s_idx == 6:
						mel *= 0.1
						bass *= 0.2
					elif t < 0.08:
						extra += rng.randf_range(-0.22, 0.22) * (1.0 - t * 12.0)
				MusicPhase.CHASE:
					# Fast heavy pulse + distorted saw harmonic
					mel += (2.0 * fposmod(p_mel, 1.0) - 1.0) * env * 0.16
					if t < 0.25:
						extra += sin(t * 340.0 * (1.0 - t * 2.0)) * (1.0 - t * 4.0) * 0.32

			var mix := clampf(mel + bass + extra, -0.95, 0.95)
			data.encode_s16((s_idx * step_samples + i) * 2, int(mix * 32767.0))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total
	wav.data = data
	return wav

func _sweep(duration: float, f0: float, f1: float, amp: float, wave: String) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(max(count - 1, 1))
		phase += lerpf(f0, f1, t) / SAMPLE_RATE
		var env := (1.0 - t) * minf(t * 25.0, 1.0)
		var s := 0.0
		match wave:
			"sine": s = sin(phase * TAU)
			"triangle": s = 1.0 - 4.0 * absf(fposmod(phase, 1.0) - 0.5)
			"square": s = 1.0 if fposmod(phase, 1.0) < 0.5 else -1.0
			"saw": s = 2.0 * fposmod(phase, 1.0) - 1.0
		data.encode_s16(i * 2, int(clampf(s * env * amp, -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)

func _tone_noise(duration: float, f0: float, f1: float, t_amp: float, n_amp: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f0 * 31.0)
	for i in range(count):
		var t := float(i) / float(max(count - 1, 1))
		phase += lerpf(f0, f1, t) / SAMPLE_RATE
		var env := (1.0 - t) * minf(t * 25.0, 1.0)
		var s := sin(phase * TAU) * t_amp + rng.randf_range(-1.0, 1.0) * n_amp
		data.encode_s16(i * 2, int(clampf(s * env, -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)

func _shatter_sound(duration: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var p1 := 0.0
	var p2 := 0.0
	for i in range(count):
		var t := float(i) / float(max(count - 1, 1))
		p1 += 2400.0 / SAMPLE_RATE
		p2 += 3750.0 / SAMPLE_RATE
		var env := exp(-t * 5.0)
		var ring := (sin(p1 * TAU) + sin(p2 * TAU)) * 0.25
		var crunch := rng.randf_range(-1.0, 1.0) * 0.55
		data.encode_s16(i * 2, int(clampf((ring + crunch) * env, -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)

func _clang_and_rumble(duration: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var p_clang := 0.0
	var p_clang2 := 0.0
	var p_sub := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 999
	for i in range(count):
		var t := float(i) / float(max(count - 1, 1))
		p_clang += 780.0 / SAMPLE_RATE
		p_clang2 += 1215.0 / SAMPLE_RATE
		p_sub += lerpf(68.0, 42.0, t) / SAMPLE_RATE
		var clang_env := exp(-t * 8.5)
		var rumble_env := (1.0 - t) * minf(t * 8.0, 1.0)
		var clang := (sin(p_clang * TAU) + sin(p_clang2 * TAU) * 0.7) * clang_env * 0.55
		var rumble := (sin(p_sub * TAU) * 0.5 + rng.randf_range(-0.35, 0.35)) * rumble_env
		data.encode_s16(i * 2, int(clampf(clang + rumble, -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)

func _evil_laugh_sound(duration: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(max(count - 1, 1))
		var pulse := fposmod(t * 5.0, 1.0)
		var ha := sin(pulse * PI) * (1.0 - t * 0.4)
		var freq := lerpf(320.0, 165.0, t) + sin(t * 40.0) * 18.0
		phase += freq / SAMPLE_RATE
		var s := (2.0 * fposmod(phase, 1.0) - 1.0) * 0.35 * ha
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)

func _arpeggio(freqs: Array, note_len: float, amp: float) -> AudioStreamWAV:
	var n_samp := int(note_len * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(n_samp * freqs.size() * 2)
	var idx := 0
	for fv in freqs:
		var phase := 0.0
		for i in range(n_samp):
			var t := float(i) / float(max(n_samp - 1, 1))
			phase += float(fv) / SAMPLE_RATE
			var env := (1.0 - t * 0.8) * minf(t * 30.0, 1.0)
			var s := (sin(phase * TAU) * 0.75 + sin(phase * TAU * 2.0) * 0.25) * env * amp
			data.encode_s16(idx * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
			idx += 1
	return _wrap_wav(data)

func _wrap_wav(pcm_data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm_data
	return wav
