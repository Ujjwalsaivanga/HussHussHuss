class_name SfxSynth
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
	_player.volume_db = -8.0
	if AudioServer.get_bus_index("SFX") != -1:
		_player.bus = "SFX"
	add_child(_player)
	_player.play()
	_pb = _player.get_stream_playback() as AudioStreamGeneratorPlayback


func _tone(freq_start: float, freq_end: float, dur: float, noise_mix: float = 0.0, gain: float = 0.28) -> void:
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


func play_pebble() -> void:
	_tone(920.0, 540.0, 0.08, 0.05, 0.24)


func play_gong() -> void:
	_tone(185.0, 140.0, 0.24, 0.08, 0.36)


func play_fire() -> void:
	_tone(320.0, 180.0, 0.16, 0.65, 0.22)


func play_obsidian() -> void:
	_tone(780.0, 220.0, 0.2, 0.25, 0.32)


func play_meow() -> void:
	_tone(560.0, 790.0, 0.12, 0.0, 0.2)


func play_jump() -> void:
	_tone(290.0, 560.0, 0.09, 0.0, 0.18)


func play_win() -> void:
	_tone(523.0, 1046.0, 0.24, 0.0, 0.28)
