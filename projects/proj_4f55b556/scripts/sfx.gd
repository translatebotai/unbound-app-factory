extends Node
## Lightweight procedural audio synthesizer for zero-dependency Android APK builds.

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}


func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

	_streams["coin"] = _make_tone_seq([784.0, 1046.5, 1318.5], [0.055, 0.055, 0.14], 0.30, "sine")
	_streams["jump"] = _make_sweep(210.0, 520.0, 0.13, 0.22)
	_streams["dash"] = _make_sweep(420.0, 150.0, 0.14, 0.20)
	_streams["bounce"] = _make_sweep(260.0, 680.0, 0.16, 0.28)
	_streams["hurt"] = _make_sweep(190.0, 72.0, 0.24, 0.36)
	_streams["victory"] = _make_tone_seq([523.25, 659.25, 783.99, 1046.5], [0.10, 0.10, 0.12, 0.32], 0.28, "triangle")
	_streams["gameover"] = _make_tone_seq([311.13, 277.18, 220.0], [0.16, 0.18, 0.35], 0.26, "triangle")


func play_sound(sound_name: String, pitch_jitter: float = 0.03) -> void:
	if not _streams.has(sound_name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[sound_name]
			p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
			p.play()
			return
	_players[0].stream = _streams[sound_name]
	_players[0].pitch_scale = 1.0
	_players[0].play()


func _make_sweep(freq_start: float, freq_end: float, duration: float, volume: float) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var num_samples: int = int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(num_samples * 2)
	var phase: float = 0.0

	for i in range(num_samples):
		var t: float = float(i) / float(num_samples)
		var env: float = (1.0 - t) * minf(1.0, t * 18.0)
		var freq: float = lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(sample_rate)
		var val: float = sin(phase) * env * volume
		var sample_i16: int = clampi(int(val * 32767.0), -32767, 32767)
		data.encode_s16(i * 2, sample_i16)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav


func _make_tone_seq(freqs: Array, durations: Array, volume: float, wave: String) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_dur: float = 0.0
	for d in durations:
		total_dur += float(d)
	var total_samples: int = int(sample_rate * total_dur)
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var write_idx: int = 0
	var phase: float = 0.0

	for n in range(freqs.size()):
		var freq: float = float(freqs[n])
		var dur: float = float(durations[n])
		var count: int = int(sample_rate * dur)
		for i in range(count):
			if write_idx >= total_samples:
				break
			var t: float = float(i) / float(max(count, 1))
			var env: float = pow(1.0 - t, 1.35) * minf(1.0, t * 25.0)
			phase += TAU * freq / float(sample_rate)
			var raw: float = sin(phase)
			if wave == "triangle":
				raw = (2.0 / PI) * asin(sin(phase))
			var sample_i16: int = clampi(int(raw * env * volume * 32767.0), -32767, 32767)
			data.encode_s16(write_idx * 2, sample_i16)
			write_idx += 1

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav