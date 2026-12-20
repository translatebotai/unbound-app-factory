extends Node

## Centralized audio + voice-over + subtitle manager.
## Synthesizes crisp horror SFX as AudioStreamWAV buffers at startup so every
## footstep, click, door rattle, chime, and ambient drone works reliably on
## Android 60FPS with zero runtime dropouts, AND loads res://audio/*.mp3 voice
## lines gracefully whenever packaged by Unbound Studio.

signal subtitle_changed(text: String, visible_now: bool)

var muted: bool = false

var _ambient_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _footstep_player: AudioStreamPlayer
var _voice_player: AudioStreamPlayer

var _sfx_cache: Dictionary = {}
var _subtitle_timer: float = 0.0
var _subtitle_active: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.bus = "Master"
	_ambient_player.volume_db = -14.0
	add_child(_ambient_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = "Master"
	_sfx_player.volume_db = -5.0
	add_child(_sfx_player)

	_footstep_player = AudioStreamPlayer.new()
	_footstep_player.bus = "Master"
	_footstep_player.volume_db = -15.0
	add_child(_footstep_player)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "Master"
	_voice_player.volume_db = -1.5
	add_child(_voice_player)

	_build_procedural_sfx()
	_start_ambient()


func _process(delta: float) -> void:
	if _subtitle_active:
		_subtitle_timer -= delta
		if _subtitle_timer <= 0.0:
			_subtitle_active = false
			subtitle_changed.emit("", false)


func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(0, muted)


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func play_sfx(sfx_name: String, pitch_variance: float = 0.0) -> void:
	if not _sfx_cache.has(sfx_name):
		return
	_sfx_player.stream = _sfx_cache[sfx_name]
	_sfx_player.pitch_scale = 1.0 + _rng.randf_range(-pitch_variance, pitch_variance)
	_sfx_player.play()


func play_footstep() -> void:
	if not _sfx_cache.has("footstep"):
		return
	_footstep_player.stream = _sfx_cache["footstep"]
	_footstep_player.pitch_scale = _rng.randf_range(0.84, 1.18)
	_footstep_player.play()


func play_voice(file_stem: String, subtitle_text: String, duration: float = 4.2) -> void:
	subtitle_changed.emit(subtitle_text, true)
	_subtitle_timer = duration
	_subtitle_active = true

	var stream := _load_audio_file(file_stem)
	if stream != null:
		_voice_player.stream = stream
		_voice_player.play()


func clear_subtitle() -> void:
	_subtitle_active = false
	_subtitle_timer = 0.0
	subtitle_changed.emit("", false)


func _load_audio_file(file_stem: String) -> AudioStream:
	var candidates := [
		"res://audio/%s.mp3" % file_stem,
		"res://audio/%s.wav" % file_stem,
		"res://audio/%s.ogg" % file_stem,
	]
	for path in candidates:
		if ResourceLoader.exists(path):
			var loaded := ResourceLoader.load(path)
			if loaded is AudioStream:
				return loaded
	return null


func _start_ambient() -> void:
	var drone: AudioStreamWAV = _sfx_cache.get("ambient", null)
	if drone != null:
		_ambient_player.stream = drone
		_ambient_player.play()


func _build_procedural_sfx() -> void:
	_sfx_cache["ambient"] = _synth_ambient_drone(4.0, 22050)
	_sfx_cache["footstep"] = _synth_footstep(0.16, 22050)
	_sfx_cache["torch_click"] = _synth_click(0.055, 22050)
	_sfx_cache["key_pickup"] = _synth_key_chime(0.85, 22050)
	_sfx_cache["door_locked"] = _synth_door_rattle(0.42, 22050)
	_sfx_cache["door_open"] = _synth_door_unlock(1.15, 22050)


func _make_wav(samples: PackedFloat32Array, mix_rate: int, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var s := clampf(samples[i], -1.0, 1.0)
		var v := int(round(s * 32767.0))
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _synth_ambient_drone(duration: float, rate: int) -> AudioStreamWAV:
	var count := int(duration * rate)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t := float(i) / float(rate)
		var lfo := 0.55 + 0.45 * sin(TAU * 0.25 * t)
		var sub := sin(TAU * 41.0 * t) * 0.36
		var low := sin(TAU * 61.5 * t) * 0.22 * lfo
		var eerie := sin(TAU * 123.5 * t + sin(TAU * 0.5 * t) * 0.4) * 0.08
		var hiss := (_rng.randf_range(-1.0, 1.0)) * 0.025
		buf[i] = (sub + low + eerie + hiss) * 0.65
	return _make_wav(buf, rate, true)


func _synth_footstep(duration: float, rate: int) -> AudioStreamWAV:
	var count := int(duration * rate)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var prev := 0.0
	for i in range(count):
		var t := float(i) / float(rate)
		var env := exp(-t * 28.0)
		var thud := sin(TAU * (92.0 - t * 240.0) * t) * 0.65
		var raw_noise := _rng.randf_range(-1.0, 1.0)
		prev = prev * 0.72 + raw_noise * 0.28
		buf[i] = (thud + prev * 0.55) * env * 0.85
	return _make_wav(buf, rate)


func _synth_click(duration: float, rate: int) -> AudioStreamWAV:
	var count := int(duration * rate)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t := float(i) / float(rate)
		var env := exp(-t * 85.0)
		var snap := sin(TAU * 1650.0 * t) * 0.45 + sin(TAU * 680.0 * t) * 0.35
		var noise := _rng.randf_range(-1.0, 1.0) * 0.4
		buf[i] = (snap + noise) * env * 0.75
	return _make_wav(buf, rate)


func _synth_key_chime(duration: float, rate: int) -> AudioStreamWAV:
	var count := int(duration * rate)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t := float(i) / float(rate)
		var env1 := exp(-t * 5.2)
		var env2 := exp(-maxf(0.0, t - 0.11) * 4.5) * (1.0 if t >= 0.11 else 0.0)
		var env3 := exp(-maxf(0.0, t - 0.22) * 3.8) * (1.0 if t >= 0.22 else 0.0)
		var n1 := sin(TAU * 880.0 * t) * 0.34 * env1
		var n2 := sin(TAU * 1174.66 * t) * 0.30 * env2
		var n3 := sin(TAU * 1760.0 * t) * 0.24 * env3
		var shimmer := sin(TAU * 2637.0 * t) * 0.10 * env3
		buf[i] = clampf(n1 + n2 + n3 + shimmer, -1.0, 1.0)
	return _make_wav(buf, rate)


func _synth_door_rattle(duration: float, rate: int) -> AudioStreamWAV:
	var count := int(duration * rate)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t := float(i) / float(rate)
		var pulse := 1.0 if (t < 0.09 or (t > 0.16 and t < 0.28)) else 0.15
		var env := exp(-fmod(t, 0.16) * 26.0) * pulse
		var clank := sin(TAU * 180.0 * t) * 0.55 + sin(TAU * 420.0 * t) * 0.30
		var noise := _rng.randf_range(-1.0, 1.0) * 0.35
		buf[i] = (clank + noise) * env * 0.80
	return _make_wav(buf, rate)


func _synth_door_unlock(duration: float, rate: int) -> AudioStreamWAV:
	var count := int(duration * rate)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t := float(i) / float(rate)
		var latch := sin(TAU * 520.0 * t) * exp(-t * 25.0) * 0.55
		var creak_t := maxf(0.0, t - 0.15)
		var creak_env := (1.0 if t > 0.15 else 0.0) * sin(clampf(creak_t / 0.95, 0.0, 1.0) * PI)
		var creak_freq := 145.0 + sin(creak_t * 14.0) * 24.0 + creak_t * 35.0
		var creak := sin(TAU * creak_freq * creak_t) * 0.22 * creak_env
		var bloom := sin(TAU * 523.25 * creak_t) * 0.14 * creak_env + sin(TAU * 659.25 * creak_t) * 0.12 * creak_env
		buf[i] = clampf(latch + creak + bloom, -1.0, 1.0)
	return _make_wav(buf, rate)
