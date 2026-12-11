extends Node

const SAMPLE_RATE := 22050

var _sounds: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var muted: bool = false

func _ready() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_build_all_sounds()

func _exit_tree() -> void:
	for p in _players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_players.clear()
	_sounds.clear()

func play(sound_name: String, volume_db: float = -8.0, pitch_scale: float = 1.0) -> void:
	if muted or not _sounds.has(sound_name):
		return
	if _players.is_empty():
		return
	var p := _players[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _players.size()
	p.stream = _sounds[sound_name]
	p.volume_db = volume_db
	p.pitch_scale = pitch_scale
	p.play()

func _build_all_sounds() -> void:
	_sounds["step"] = _make_tone_noise(0.055, 130.0, 75.0, 0.35, 0.45)
	_sounds["jump"] = _make_sweep(0.11, 210.0, 420.0, 0.35, "triangle")
	_sounds["pickup"] = _make_sweep(0.09, 360.0, 580.0, 0.35, "sine")
	_sounds["drop"] = _make_tone_noise(0.09, 170.0, 90.0, 0.4, 0.25)
	_sounds["book_slide"] = _make_tone_noise(0.18, 220.0, 140.0, 0.25, 0.35)
	_sounds["stone_roll"] = _make_tone_noise(0.42, 115.0, 62.0, 0.45, 0.45)
	_sounds["creak"] = _make_sweep(0.32, 145.0, 98.0, 0.32, "saw")
	_sounds["click"] = _make_sweep(0.04, 920.0, 420.0, 0.4, "square")
	_sounds["tick"] = _make_sweep(0.035, 1100.0, 680.0, 0.28, "triangle")
	_sounds["key"] = _make_arpeggio([880.0, 1318.5, 1760.0], 0.055, 0.32)
	_sounds["magnet"] = _make_arpeggio([520.0, 780.0], 0.06, 0.34)
	_sounds["compartment"] = _make_sweep(0.28, 180.0, 310.0, 0.35, "triangle")
	_sounds["wind"] = _make_tone_noise(0.55, 260.0, 190.0, 0.12, 0.55)
	_sounds["pinwheel"] = _make_arpeggio([440.0, 554.37, 659.25], 0.07, 0.28)
	_sounds["unlock"] = _make_arpeggio([392.0, 523.25, 659.25, 783.99], 0.08, 0.38)
	_sounds["puzzle_solved"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.085, 0.36)
	_sounds["riddle"] = _make_arpeggio([440.0, 587.33], 0.09, 0.25)
	_sounds["error"] = _make_sweep(0.14, 190.0, 120.0, 0.3, "saw")

func _make_sweep(duration: float, f0: float, f1: float, amp: float, wave: String) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(max(count - 1, 1))
		var freq := lerpf(f0, f1, t)
		phase += freq / SAMPLE_RATE
		var env := (1.0 - t) * minf(t * 20.0, 1.0)
		var s := 0.0
		match wave:
			"sine":
				s = sin(phase * TAU)
			"triangle":
				s = 1.0 - 4.0 * absf(fposmod(phase, 1.0) - 0.5)
			"square":
				s = 1.0 if fposmod(phase, 1.0) < 0.5 else -1.0
			"saw":
				s = 2.0 * fposmod(phase, 1.0) - 1.0
		var sample := int(clampf(s * env * amp, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)
	return _wrap_wav(data)

func _make_tone_noise(duration: float, f0: float, f1: float, tone_amp: float, noise_amp: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f0 * 100.0)
	for i in range(count):
		var t := float(i) / float(max(count - 1, 1))
		var freq := lerpf(f0, f1, t)
		phase += freq / SAMPLE_RATE
		var env := (1.0 - t) * minf(t * 25.0, 1.0)
		var tone := sin(phase * TAU) * tone_amp
		var nz := rng.randf_range(-1.0, 1.0) * noise_amp
		var sample := int(clampf((tone + nz) * env, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)
	return _wrap_wav(data)

func _make_arpeggio(freqs: Array, note_len: float, amp: float) -> AudioStreamWAV:
	var note_samples := int(note_len * SAMPLE_RATE)
	var total := note_samples * freqs.size()
	var data := PackedByteArray()
	data.resize(total * 2)
	var idx := 0
	for f_val in freqs:
		var freq := float(f_val)
		var phase := 0.0
		for i in range(note_samples):
			var t := float(i) / float(max(note_samples - 1, 1))
			phase += freq / SAMPLE_RATE
			var env := (1.0 - t * 0.85) * minf(t * 30.0, 1.0)
			var s := (sin(phase * TAU) * 0.75 + sin(phase * TAU * 2.0) * 0.25)
			var sample := int(clampf(s * env * amp, -1.0, 1.0) * 32767.0)
			data.encode_s16(idx * 2, sample)
			idx += 1
	return _wrap_wav(data)

func _wrap_wav(pcm_data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm_data
	return wav
