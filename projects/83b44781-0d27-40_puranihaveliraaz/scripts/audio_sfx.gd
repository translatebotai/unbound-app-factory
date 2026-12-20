class_name AudioSFX
extends Node

## Clean procedural AudioStreamWAV SFX bank.
## STRICTLY zero AudioStreamGenerator usage (no white noise / hiss).

var _player_footstep: AudioStreamPlayer
var _player_ui: AudioStreamPlayer
var _player_world: AudioStreamPlayer
var _player_heartbeat: AudioStreamPlayer

var _sfx_step_a: AudioStreamWAV
var _sfx_step_b: AudioStreamWAV
var _sfx_pickup: AudioStreamWAV
var _sfx_door: AudioStreamWAV
var _sfx_locked: AudioStreamWAV
var _sfx_fuse: AudioStreamWAV
var _sfx_safe_break: AudioStreamWAV
var _sfx_torch: AudioStreamWAV
var _sfx_hide: AudioStreamWAV
var _sfx_heartbeat: AudioStreamWAV
var _sfx_escaped: AudioStreamWAV
var _sfx_caught: AudioStreamWAV

var _step_toggle: bool = false
const SAMPLE_RATE := 22050


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player_footstep = _make_player(-10.0)
	_player_ui = _make_player(-4.0)
	_player_world = _make_player(-3.0)
	_player_heartbeat = _make_player(-5.0)

	_sfx_step_a = _gen_wood_step(118.0, 0.095)
	_sfx_step_b = _gen_wood_step(96.0, 0.105)
	_sfx_pickup = _gen_chime([523.25, 659.25, 783.99], 0.09, 0.24)
	_sfx_door = _gen_door_open()
	_sfx_locked = _gen_locked_rattle()
	_sfx_fuse = _gen_power_up()
	_sfx_safe_break = _gen_metal_clang()
	_sfx_torch = _gen_click(920.0, 0.045)
	_sfx_hide = _gen_wood_step(160.0, 0.18)
	_sfx_heartbeat = _gen_heartbeat()
	_sfx_escaped = _gen_chime([440.0, 554.37, 659.25, 880.0], 0.14, 0.45)
	_sfx_caught = _gen_caught_sting()


func _make_player(vol_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = vol_db
	p.bus = "Master"
	add_child(p)
	return p


func play_footstep() -> void:
	_step_toggle = not _step_toggle
	_player_footstep.stream = _sfx_step_a if _step_toggle else _sfx_step_b
	_player_footstep.pitch_scale = randf_range(0.93, 1.07)
	_player_footstep.play()


func play_pickup() -> void:
	_player_ui.stream = _sfx_pickup
	_player_ui.pitch_scale = 1.0
	_player_ui.play()


func play_door() -> void:
	_player_world.stream = _sfx_door
	_player_world.pitch_scale = 1.0
	_player_world.play()


func play_locked() -> void:
	_player_world.stream = _sfx_locked
	_player_world.pitch_scale = 1.0
	_player_world.play()


func play_fuse_on() -> void:
	_player_world.stream = _sfx_fuse
	_player_world.pitch_scale = 1.0
	_player_world.play()


func play_safe_break() -> void:
	_player_world.stream = _sfx_safe_break
	_player_world.pitch_scale = 1.0
	_player_world.play()


func play_torch() -> void:
	_player_ui.stream = _sfx_torch
	_player_ui.pitch_scale = randf_range(0.96, 1.04)
	_player_ui.play()


func play_hide() -> void:
	_player_world.stream = _sfx_hide
	_player_world.pitch_scale = 0.85
	_player_world.play()


func play_heartbeat() -> void:
	if not _player_heartbeat.playing:
		_player_heartbeat.stream = _sfx_heartbeat
		_player_heartbeat.play()


func play_escaped() -> void:
	_player_ui.stream = _sfx_escaped
	_player_ui.pitch_scale = 1.0
	_player_ui.play()


func play_caught() -> void:
	_player_world.stream = _sfx_caught
	_player_world.pitch_scale = 1.0
	_player_world.play()


func _pack_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var s := clampf(samples[i], -0.95, 0.95)
		var v := int(round(s * 32767.0))
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _gen_wood_step(base_freq: float, dur: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 34.0) * minf(1.0, t / 0.004)
		var freq := lerpf(base_freq * 1.45, base_freq * 0.65, minf(1.0, t / dur))
		var sig := sin(TAU * freq * t) * 0.7 + sin(TAU * freq * 2.1 * t) * 0.18
		buf[i] = sig * env * 0.42
	return _pack_wav(buf)


func _gen_click(freq: float, dur: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 75.0) * minf(1.0, t / 0.002)
		buf[i] = sin(TAU * freq * t) * env * 0.35
	return _pack_wav(buf)


func _gen_chime(notes: Array, step_dur: float, tail_dur: float) -> AudioStreamWAV:
	var total := step_dur * float(notes.size() - 1) + tail_dur
	var n := int(SAMPLE_RATE * total)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var acc := 0.0
		for j in range(notes.size()):
			var start := float(j) * step_dur
			if t >= start:
				var dt := t - start
				var env := exp(-dt * 9.0) * minf(1.0, dt / 0.008)
				var f := float(notes[j])
				acc += (sin(TAU * f * dt) * 0.75 + sin(TAU * f * 2.0 * dt) * 0.18) * env
		buf[i] = acc * 0.28
	return _pack_wav(buf)


func _gen_door_open() -> AudioStreamWAV:
	var dur := 0.46
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var env := sin(PI * clampf(t / dur, 0.0, 1.0))
		var freq := 145.0 + sin(t * 17.0) * 18.0 + t * 65.0
		var sig := sin(TAU * freq * t) * 0.55 + sin(TAU * (freq * 1.5) * t) * 0.2
		var thud := 0.0
		if t < 0.08:
			thud = sin(TAU * 90.0 * t) * exp(-t * 42.0) * 0.55
		buf[i] = (sig * env * 0.24) + thud * 0.4
	return _pack_wav(buf)


func _gen_locked_rattle() -> AudioStreamWAV:
	var dur := 0.28
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var hit1 := exp(-t * 45.0) * sin(TAU * 165.0 * t)
		var hit2 := 0.0
		if t > 0.11:
			var dt := t - 0.11
			hit2 = exp(-dt * 48.0) * sin(TAU * 140.0 * dt)
		buf[i] = (hit1 + hit2) * 0.42
	return _pack_wav(buf)


func _gen_power_up() -> AudioStreamWAV:
	var dur := 0.65
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var env := minf(1.0, t / 0.02) * exp(-t * 2.8)
		var clunk := sin(TAU * 110.0 * t) * exp(-t * 36.0) * 0.6
		var rise_f := lerpf(120.0, 440.0, clampf(t / 0.5, 0.0, 1.0))
		var hum := sin(TAU * rise_f * t) * 0.45 + sin(TAU * 60.0 * t) * 0.25
		buf[i] = (hum * env * 0.45) + clunk * 0.35
	return _pack_wav(buf)


func _gen_metal_clang() -> AudioStreamWAV:
	var dur := 0.52
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 8.5) * minf(1.0, t / 0.002)
		var sig := sin(TAU * 420.0 * t) * 0.45
		sig += sin(TAU * 697.0 * t) * 0.30
		sig += sin(TAU * 1090.0 * t) * 0.20 * exp(-t * 14.0)
		buf[i] = sig * env * 0.42
	return _pack_wav(buf)


func _gen_heartbeat() -> AudioStreamWAV:
	var dur := 0.58
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var b1 := exp(-t * 22.0) * minf(1.0, t / 0.008) * sin(TAU * lerpf(72.0, 42.0, minf(1.0, t / 0.14)) * t)
		var b2 := 0.0
		if t > 0.21:
			var dt := t - 0.21
			b2 = exp(-dt * 26.0) * minf(1.0, dt / 0.008) * sin(TAU * lerpf(64.0, 38.0, minf(1.0, dt / 0.13)) * dt) * 0.78
		buf[i] = (b1 + b2) * 0.68
	return _pack_wav(buf)


func _gen_caught_sting() -> AudioStreamWAV:
	var dur := 0.85
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var env := minf(1.0, t / 0.015) * exp(-t * 2.4)
		var s1 := sin(TAU * 116.54 * t)
		var s2 := sin(TAU * 123.47 * t)
		var s3 := sin(TAU * 233.08 * t) * 0.5
		buf[i] = (s1 + s2 + s3) * env * 0.30
	return _pack_wav(buf)
