class_name AureusAudioSynth
extends Node

## Self-contained procedural audio synthesizer using AudioStreamGenerator.
## Generates crisp metallic coin chimes, airy jump/lane whooshes, power-up
## solar chords, shield shatters, and crash booms with zero external files.

const MIX_RATE := 22050.0
const BUFFER_LENGTH := 0.25

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _active_voices: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var muted: bool = false


func _ready() -> void:
	_rng.randomize()
	_player = AudioStreamPlayer.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = MIX_RATE
	stream.buffer_length = BUFFER_LENGTH
	_player.stream = stream
	_player.volume_db = -3.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback


func _process(_delta: float) -> void:
	if _playback == null or not _player.playing:
		return
	var frames_avail := _playback.get_frames_available()
	if frames_avail <= 0:
		return
	if _active_voices.is_empty():
		var silent_count := mini(frames_avail, 512)
		for _i in range(silent_count):
			_playback.push_frame(Vector2.ZERO)
		return

	var dt := 1.0 / MIX_RATE
	var push_count := mini(frames_avail, 768)
	for _i in range(push_count):
		var mix := 0.0
		var v_idx := _active_voices.size() - 1
		while v_idx >= 0:
			var v: Dictionary = _active_voices[v_idx]
			var t: float = v["t"]
			var dur: float = v["dur"]
			if t >= dur:
				_active_voices.remove_at(v_idx)
				v_idx -= 1
				continue
			var env := 1.0 - (t / dur)
			var sample := 0.0
			var vtype: String = v["type"]
			var freq: float = lerpf(v["f0"], v["f1"], t / dur)
			var phase: float = v["phase"] + freq * dt
			v["phase"] = phase
			if vtype == "sine":
				sample = sin(phase * TAU) * env * env
			elif vtype == "tri":
				var p := fmod(phase, 1.0)
				sample = (4.0 * absf(p - 0.5) - 1.0) * env
			elif vtype == "noise":
				sample = (_rng.randf() * 2.0 - 1.0) * env * env
			elif vtype == "boom":
				var n := (_rng.randf() * 2.0 - 1.0) * 0.48
				sample = (sin(phase * TAU) * 0.72 + n) * pow(env, 1.4)
			elif vtype == "chime":
				sample = (sin(phase * TAU) * 0.7 + sin(phase * TAU * 2.01) * 0.3) * pow(env, 1.7)
			mix += sample * float(v["gain"])
			v["t"] = t + dt
			_active_voices[v_idx] = v
			v_idx -= 1

		mix = clampf(mix, -0.92, 0.92)
		_playback.push_frame(Vector2(mix, mix))


func _spawn_voice(vtype: String, f0: float, f1: float, dur: float, gain: float, delay: float = 0.0) -> void:
	if muted or _playback == null:
		return
	if _active_voices.size() > 14:
		_active_voices.pop_front()
	_active_voices.append({
		"type": vtype,
		"f0": f0,
		"f1": f1,
		"dur": dur,
		"gain": gain,
		"t": -delay if delay > 0.0 else 0.0,
		"phase": 0.0,
	})


func play_coin(combo_pitch: float = 1.0) -> void:
	var p := clampf(combo_pitch, 0.9, 1.6)
	_spawn_voice("chime", 980.0 * p, 1020.0 * p, 0.14, 0.24)
	_spawn_voice("sine", 1480.0 * p, 1520.0 * p, 0.16, 0.16, 0.0)


func play_jump() -> void:
	_spawn_voice("sine", 190.0, 560.0, 0.22, 0.22)
	_spawn_voice("noise", 120.0, 220.0, 0.16, 0.08)


func play_land() -> void:
	_spawn_voice("boom", 140.0, 58.0, 0.11, 0.16)


func play_lane_shift() -> void:
	_spawn_voice("tri", 260.0, 420.0, 0.09, 0.10)
	_spawn_voice("noise", 100.0, 100.0, 0.07, 0.05)


func play_powerup() -> void:
	_spawn_voice("chime", 523.25, 523.25, 0.28, 0.20)
	_spawn_voice("chime", 659.25, 659.25, 0.32, 0.18)
	_spawn_voice("chime", 783.99, 1046.5, 0.42, 0.22)


func play_shield_break() -> void:
	_spawn_voice("chime", 1200.0, 280.0, 0.32, 0.28)
	_spawn_voice("boom", 180.0, 45.0, 0.36, 0.36)


func play_crash() -> void:
	_spawn_voice("boom", 150.0, 32.0, 0.58, 0.48)
	_spawn_voice("noise", 100.0, 100.0, 0.42, 0.24)
	_spawn_voice("tri", 220.0, 55.0, 0.48, 0.20)


func play_button() -> void:
	_spawn_voice("chime", 660.0, 880.0, 0.09, 0.16)