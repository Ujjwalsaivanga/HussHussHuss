class_name MiniatureSfxSynth
extends Node

var _player: AudioStreamPlayer
var _gen: AudioStreamGenerator
var _pb: AudioStreamGeneratorPlayback


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_player = AudioStreamPlayer.new()
	_gen = AudioStreamGenerator.new()
	_gen.mix_rate = 22050.0
	_gen.buffer_length = 0.25
	_player.stream = _gen
	_player.volume_db = -9.0
	if AudioServer.get_bus_index("SFX") != -1:
		_player.bus = "SFX"
	add_child(_player)
	_player.play()
	_pb = _player.get_stream_playback() as AudioStreamGeneratorPlayback


func _tone(freq_start: float, freq_end: float, dur: float, noise_mix: float = 0.0, gain: float = 0.26) -> void:
	if _pb == null:
		return
	var rate: float = _gen.mix_rate
	var count: int = mini(int(dur * rate), _pb.get_frames_available())
	var phase := 0.0
	for i in range(count):
		var t: float = float(i) / maxf(float(count), 1.0)
		var f: float = lerpf(freq_start, freq_end, t)
		phase += f / rate
		var env: float = (1.0 - t) * (1.0 - t)
		var sig: float = sin(phase * TAU) * (1.0 - noise_mix) + randf_range(-1.0, 1.0) * noise_mix
		var sample := sig * env * gain
		_pb.push_frame(Vector2(sample, sample))


func play_chit() -> void:
	_tone(740.0, 1180.0, 0.14, 0.04, 0.24)


func play_gong() -> void:
	_tone(185.0, 140.0, 0.24, 0.08, 0.34)


func play_plug() -> void:
	_tone(240.0, 420.0, 0.11, 0.12, 0.26)


func play_gate() -> void:
	_tone(320.0, 160.0, 0.18, 0.45, 0.26)


func play_tick() -> void:
	_tone(1100.0, 880.0, 0.045, 0.0, 0.18)


func play_step() -> void:
	_tone(105.0, 68.0, 0.055, 0.45, 0.09)


func play_jump() -> void:
	_tone(290.0, 560.0, 0.09, 0.0, 0.18)


func play_success() -> void:
	_tone(523.0, 1046.0, 0.24, 0.0, 0.26)


func play_fail() -> void:
	_tone(280.0, 110.0, 0.26, 0.18, 0.26)
