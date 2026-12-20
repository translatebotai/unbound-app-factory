extends Node

## Centralized audio + Hindi/Hinglish voice-over + subtitle manager.
## Pure clean SFX and discrete voice playback with zero background hiss.

signal subtitle_changed(text: String, visible_now: bool)

var muted: bool = false

var _sfx_player: AudioStreamPlayer
var _footstep_player: AudioStreamPlayer
var _voice_player: AudioStreamPlayer

var _sfx_cache: Dictionary = {}
var _subtitle_timer: float = 0.0
var _subtitle_active: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = "Master"
	_sfx_player.volume_db = -4.0
	add_child(_sfx_player)

	_footstep_player = AudioStreamPlayer.new()
	_footstep_player.bus = "Master"
	_footstep_player.volume_db = -12.0
	add_child(_footstep_player)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "Master"
	_voice_player.volume_db = 0.0
	add_child(_voice_player)

	_build_procedural_sfx()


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
	_footstep_player.pitch_scale = _rng.randf_range(0.85, 1.15)
	_footstep_player.play()


func play_voice(file_stem: String, subtitle_text: String, duration: float = 4.5) -> void:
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
		"res://audio/%s.wav" % file_stem,
		"res://audio/hi_%s.wav" % file_stem,
		"res://audio/%s.mp3" % file_stem,
		"res://audio/hi_%s.mp3" % file_stem,
	]
	for path in candidates:
		if ResourceLoader.exists(path):
			var loaded := ResourceLoader.load(path)
			if loaded is AudioStream:
				return loaded
	return null


func _build_procedural_sfx() -> void:
	_sfx_cache["footstep"] = _synth_footstep(0.14, 22050)
	_sfx_cache["torch_click"] = _synth_click(0.05, 22050)
	_sfx_cache["key_pickup"] = _synth_key_chime(0.8, 22050)
	_sfx_cache["door_locked"] = _synth_door_rattle(0.38, 22050)
	_sfx_cache["door_open"] = _synth_door_unlock(1.1, 22050)


func _synth_footstep(duration: float, mix_rate: int) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var count := int(duration * mix_rate)
	samples.resize(count)
	for i in range(count):
		var t := float(i) / mix_rate
		var env := exp(-t * 18.0)
		var noise := randf_range(-1.0, 1.0) * env
		samples[i] = noise * 0.45
	return _make_wav(samples, mix_rate)


func _synth_click(duration: float, mix_rate: int) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var count := int(duration * mix_rate)
	samples.resize(count)
	for i in range(count):
		var t := float(i) / mix_rate
		var env := exp(-t * 60.0)
		samples[i] = sin(t * 1200.0 * TAU) * env * 0.6
	return _make_wav(samples, mix_rate)


func _synth_key_chime(duration: float, mix_rate: int) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var count := int(duration * mix_rate)
	samples.resize(count)
	for i in range(count):
		var t := float(i) / mix_rate
		var env := exp(-t * 5.0)
		var tone1 = sin(t * 1318.5 * TAU) * 0.5
		var tone2 = sin(t * 2637.0 * TAU) * 0.3
		samples[i] = (tone1 + tone2) * env * 0.5
	return _make_wav(samples, mix_rate)


func _synth_door_rattle(duration: float, mix_rate: int) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var count := int(duration * mix_rate)
	samples.resize(count)
	for i in range(count):
		var t := float(i) / mix_rate
		var env := exp(-t * 8.0)
		var rumble = sin(t * 90.0 * TAU) * 0.6
		var rattle = randf_range(-0.4, 0.4)
		samples[i] = (rumble + rattle) * env * 0.5
	return _make_wav(samples, mix_rate)


func _synth_door_unlock(duration: float, mix_rate: int) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var count := int(duration * mix_rate)
	samples.resize(count)
	for i in range(count):
		var t := float(i) / mix_rate
		var env := exp(-t * 4.0)
		var sweep = 220.0 + t * 440.0
		var tone = sin(t * sweep * TAU) * 0.6
		samples[i] = tone * env * 0.5
	return _make_wav(samples, mix_rate)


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
