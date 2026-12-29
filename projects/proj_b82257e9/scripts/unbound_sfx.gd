extends Node

const MIX_RATE := 22050
var _stream_cache: Dictionary = {}
var _loop_players: Dictionary = {}

func play(sfx_name: String, volume_db: float = -4.0, loop_audio: bool = false) -> AudioStreamPlayer:
	var key := sfx_name.to_lower().strip_edges()
	var stream := _resolve_stream(key, loop_audio)
	if stream == null:
		return null
	if loop_audio and _loop_players.has(key):
		var prev = _loop_players[key]
		if is_instance_valid(prev) and prev is AudioStreamPlayer:
			if not prev.playing:
				prev.play()
			return prev
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	add_child(player)
	if loop_audio:
		_loop_players[key] = player
	else:
		player.finished.connect(player.queue_free)
	player.play()
	return player

func play_at(sfx_name: String, world_pos: Vector3, volume_db: float = -2.0) -> AudioStreamPlayer3D:
	var key := sfx_name.to_lower().strip_edges()
	var stream := _resolve_stream(key, false)
	if stream == null:
		return null
	var p3d := AudioStreamPlayer3D.new()
	p3d.stream = stream
	p3d.volume_db = volume_db
	add_child(p3d)
	p3d.global_position = world_pos
	p3d.finished.connect(p3d.queue_free)
	p3d.play()
	return p3d

func stop_loop(sfx_name: String) -> void:
	var key := sfx_name.to_lower().strip_edges()
	if _loop_players.has(key):
		var p = _loop_players[key]
		_loop_players.erase(key)
		if is_instance_valid(p):
			p.stop()
			p.queue_free()

func _resolve_stream(key: String, loop_audio: bool) -> AudioStream:
	for ext in ["wav", "ogg", "mp3"]:
		var candidate := "res://audio/%s.%s" % [key, ext]
		if ResourceLoader.exists(candidate):
			var loaded = load(candidate)
			if loaded is AudioStream:
				return loaded
	var cache_key := "%s_%s" % [key, str(loop_audio)]
	if _stream_cache.has(cache_key):
		return _stream_cache[cache_key]
	var wav := _build_procedural_wav(key, loop_audio)
	_stream_cache[cache_key] = wav
	return wav

func _build_procedural_wav(key: String, loop_audio: bool) -> AudioStreamWAV:
	var dur := 0.25
	match key:
		"footstep": dur = 0.11
		"door_creak": dur = 0.55
		"pickup": dur = 0.24
		"unlock": dur = 0.28
		"heartbeat": dur = 0.55
		"jumpscare": dur = 0.65
		"ambient_drone": dur = 2.00
		"button_click": dur = 0.06
		"engine_hum": dur = 1.00
		"explosion": dur = 0.85
		_: dur = 0.22
	var total := int(dur * MIX_RATE)
	var data := PackedByteArray()
	data.resize(total * 2)
	for i in range(total):
		var t := float(i) / float(MIX_RATE)
		var sample_f := clampf(_synth_sample(key, t, dur), -0.95, 0.95)
		var s_int := clampi(int(sample_f * 32767.0), -32767, 32767)
		data[i * 2] = s_int & 0xFF
		data[i * 2 + 1] = (s_int >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	if loop_audio or key == "ambient_drone" or key == "engine_hum":
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = total
	return wav

func _synth_sample(key: String, t: float, dur: float) -> float:
	var u := t / maxf(dur, 0.001)
	var noise := sin(t * 14713.3 + sin(t * 5921.7) * 29.0)
	match key:
		"footstep":
			return sin(TAU * (110.0 - 55.0 * u) * t) * exp(-28.0 * t) * 0.65 + noise * exp(-42.0 * t) * 0.22
		"door_creak":
			var sweep := 175.0 + 90.0 * sin(13.0 * t) + 60.0 * u
			return sin(TAU * sweep * t) * sin(PI * u) * 0.48
		"pickup":
			var f := 587.33 if u < 0.42 else 880.0
			return (sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.0 * t)) * exp(-7.5 * t) * 0.45
		"unlock":
			var tone := sin(TAU * 740.0 * t) * exp(-18.0 * t) + 0.6 * sin(TAU * 1180.0 * maxf(t - 0.1, 0.0)) * exp(-14.0 * maxf(t - 0.1, 0.0))
			return tone * 0.5
		"heartbeat":
			var lub := exp(-32.0 * pow(t - 0.06, 2.0)) if t < 0.18 else exp(-28.0 * pow(t - 0.27, 2.0))
			return sin(TAU * 54.0 * t) * lub * 0.8
		"jumpscare":
			var sting := sin(TAU * 311.0 * t) + sin(TAU * 440.0 * t) + sin(TAU * 622.0 * t)
			return (sting * 0.26 + noise * 0.45) * exp(-3.4 * t)
		"ambient_drone":
			return (sin(TAU * 65.0 * t) * 0.5 + sin(TAU * 97.5 * t) * 0.3 + sin(TAU * 130.0 * t) * 0.2) * (0.28 + 0.06 * sin(TAU * 0.5 * t))
		"button_click":
			return sin(TAU * 920.0 * t) * exp(-60.0 * t) * 0.55
		"engine_hum":
			return (sin(TAU * 75.0 * t) * 0.5 + sin(TAU * 150.0 * t) * 0.28 + sin(TAU * 225.0 * t) * 0.14) * 0.38
		"explosion":
			return (sin(TAU * 52.0 * t) * 0.55 + noise * 0.6) * exp(-4.8 * t)
		_:
			return sin(TAU * 440.0 * t) * exp(-12.0 * t) * 0.4