extends Node
## Procedural Horror SFX + Voice Manifest Audio Engine (zero external asset failures on Android).

const SAMPLE_RATE := 22050

var ambient_player: AudioStreamPlayer
var heartbeat_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var sfx_player_2: AudioStreamPlayer
var voice_player: AudioStreamPlayer

var sfx_heartbeat: AudioStreamWAV
var sfx_door_creak: AudioStreamWAV
var sfx_wood_break: AudioStreamWAV
var sfx_pickup: AudioStreamWAV
var sfx_click: AudioStreamWAV
var sfx_footstep_player: AudioStreamWAV
var sfx_footstep_ghost: AudioStreamWAV
var sfx_jumpscare: AudioStreamWAV
var sfx_victory: AudioStreamWAV
var sfx_whisper_low: AudioStreamWAV
var sfx_ghost_echo: AudioStreamWAV
var sfx_locked: AudioStreamWAV

var voice_manifest: Dictionary = {}
var heartbeat_timer: float = 0.0
var heartbeat_intensity: float = 0.0  # 0.0 calm -> 1.0 extreme danger

signal subtitle_requested(speaker: String, text: String, subtitle_hi: String, duration: float, is_ghost: bool)

func _ready() -> void:
	ambient_player = _make_player(-13.0)
	heartbeat_player = _make_player(-8.0)
	sfx_player = _make_player(-3.0)
	sfx_player_2 = _make_player(-5.0)
	voice_player = _make_player(-1.5)

	_load_voice_manifest()
	_synthesize_all()

	var drone := _make_ambient_drone(4.0)
	if ambient_player != null and drone != null:
		ambient_player.stream = drone
		ambient_player.play()


func _make_player(db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = db
	add_child(p)
	return p


func _load_voice_manifest() -> void:
	var path := "res://audio/voice_manifest.json"
	if ResourceLoader.exists(path) or FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var raw_text := f.get_as_text()
			if raw_text.strip_edges() != "":
				var parsed = JSON.parse_string(raw_text)
				if parsed is Dictionary:
					voice_manifest = parsed
	if not voice_manifest.has("dialogues") or not (voice_manifest["dialogues"] is Dictionary):
		voice_manifest = {
			"dialogues": {
				"intro_wakeup": {
					"speaker": "Aap",
					"text": "Yeh main kahan phans gaya... is shaapit haveli se bhaagna hoga!",
					"subtitle_hi": "ये मैं कहाँ फँस गया... इस शापित हवेली से भागना होगा!",
					"duration": 3.2,
					"tone": "whisper_low"
				},
				"ghost_taunt": {
					"speaker": "Bhootni",
					"text": "Kahan chhupa hai tu... main aa rahi hoon!",
					"subtitle_hi": "कहाँ छुपा है तू... मैं आ रही हूँ!",
					"duration": 3.0,
					"tone": "ghost_echo"
				}
			}
		}


func _process(delta: float) -> void:
	if heartbeat_player == null or sfx_heartbeat == null:
		return
	if heartbeat_intensity > 0.05:
		var interval := lerpf(1.25, 0.34, clampf(heartbeat_intensity, 0.0, 1.0))
		heartbeat_timer -= delta
		if heartbeat_timer <= 0.0:
			heartbeat_timer = interval
			heartbeat_player.volume_db = lerpf(-18.0, 0.5, clampf(heartbeat_intensity, 0.0, 1.0))
			heartbeat_player.pitch_scale = lerpf(0.9, 1.18, clampf(heartbeat_intensity, 0.0, 1.0))
			heartbeat_player.stream = sfx_heartbeat
			heartbeat_player.play()
	else:
		heartbeat_timer = 0.25


func set_heartbeat_intensity(val: float) -> void:
	heartbeat_intensity = clampf(val, 0.0, 1.0)


func play_voice_cue(cue_id: String) -> float:
	var raw_dialogues = voice_manifest.get("dialogues", {})
	if not (raw_dialogues is Dictionary) or not raw_dialogues.has(cue_id):
		return 2.0
	var raw_entry = raw_dialogues.get(cue_id, null)
	if not (raw_entry is Dictionary):
		return 2.0
	var entry: Dictionary = raw_entry
	var speaker: String = str(entry.get("speaker", ""))
	var text: String = str(entry.get("text", ""))
	var subtitle_hi: String = str(entry.get("subtitle_hi", text))
	var duration: float = float(entry.get("duration", 2.8))
	var audio_file: String = str(entry.get("audio_file", ""))
	var tone: String = str(entry.get("tone", "whisper_low"))

	subtitle_requested.emit(speaker, text, subtitle_hi, duration, tone == "ghost_echo")

	if voice_player == null:
		return duration

	if audio_file != "" and ResourceLoader.exists(audio_file):
		var loaded = load(audio_file)
		if loaded is AudioStream:
			voice_player.stream = loaded
			voice_player.play()
			return duration

	# Fallback procedural eerie whisper/echo tone so dialogues always have audible presence
	if tone == "ghost_echo" and sfx_ghost_echo != null:
		voice_player.stream = sfx_ghost_echo
		voice_player.volume_db = -3.0
		voice_player.play()
	elif tone == "relief" and sfx_victory != null:
		voice_player.stream = sfx_victory
		voice_player.volume_db = -4.0
		voice_player.play()
	elif sfx_whisper_low != null:
		voice_player.stream = sfx_whisper_low
		voice_player.volume_db = -9.0
		voice_player.play()
	return duration


func _safe_play(player: AudioStreamPlayer, stream: AudioStream, pitch: float, db: float) -> void:
	if player == null or stream == null:
		return
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = db
	player.play()


func play_door_creak() -> void:
	_safe_play(sfx_player, sfx_door_creak, randf_range(0.9, 1.08), -2.0)


func play_wood_break() -> void:
	_safe_play(sfx_player, sfx_wood_break, randf_range(0.92, 1.05), 1.0)


func play_pickup() -> void:
	_safe_play(sfx_player_2, sfx_pickup, 1.0, -3.0)


func play_click() -> void:
	_safe_play(sfx_player_2, sfx_click, randf_range(0.95, 1.05), -6.0)


func play_locked() -> void:
	_safe_play(sfx_player_2, sfx_locked, 1.0, -4.0)


func play_player_step() -> void:
	_safe_play(sfx_player_2, sfx_footstep_player, randf_range(0.85, 1.15), -14.0)


func play_ghost_step(distance: float) -> void:
	if distance > 15.0:
		return
	var vol := lerpf(0.0, -24.0, clampf(distance / 15.0, 0.0, 1.0))
	_safe_play(sfx_player, sfx_footstep_ghost, randf_range(0.75, 0.95), vol)


func play_jumpscare() -> void:
	_safe_play(sfx_player, sfx_jumpscare, 1.0, 2.0)


func play_victory() -> void:
	_safe_play(sfx_player, sfx_victory, 1.0, -1.0)


func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	if samples.is_empty():
		return AudioStreamWAV.new()
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _synthesize_all() -> void:
	sfx_heartbeat = _make_heartbeat()
	sfx_door_creak = _make_door_creak()
	sfx_wood_break = _make_wood_break()
	sfx_pickup = _make_pickup()
	sfx_click = _make_click()
	sfx_footstep_player = _make_footstep(0.09, 130.0)
	sfx_footstep_ghost = _make_footstep(0.16, 72.0)
	sfx_jumpscare = _make_jumpscare()
	sfx_victory = _make_victory()
	sfx_whisper_low = _make_whisper(1.4, 150.0)
	sfx_ghost_echo = _make_ghost_echo()
	sfx_locked = _make_locked()


func _make_ambient_drone(duration: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * duration)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	var lp := 0.0
	for i in range(n):
		var t := float(i) / SAMPLE_RATE
		var lfo := 0.5 + 0.5 * sin(TAU * (1.0 / duration) * t)
		var drone := sin(TAU * 46.0 * t) * 0.28 + sin(TAU * 69.0 * t) * 0.14 + sin(TAU * 93.5 * t) * 0.06
		var wind := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.985 + wind * 0.015
		buf[i] = (drone * (0.65 + 0.35 * lfo) + lp * 2.2) * 0.55
	return _make_wav(buf, true)


func _make_heartbeat() -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * 0.45)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / SAMPLE_RATE
		var beat1 := exp(-t * 28.0) * sin(TAU * (58.0 - t * 90.0) * t)
		var t2 := maxf(0.0, t - 0.16)
		var beat2 := 0.0
		if t >= 0.16:
			beat2 = exp(-t2 * 30.0) * sin(TAU * (50.0 - t2 * 70.0) * t2) * 0.72
		buf[i] = clampf((beat1 + beat2) * 1.15, -1.0, 1.0)
	return _make_wav(buf)


func _make_door_creak() -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * 0.85)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 202
	for i in range(n):
		var t := float(i) / SAMPLE_RATE
		var env := sin(PI * clampf(t / 0.85, 0.0, 1.0))
		var freq := 210.0 + sin(t * 9.0) * 65.0 + t * 140.0
		phase += TAU * freq / SAMPLE_RATE
		var rasp := sin(phase) + 0.45 * sin(phase * 2.03) + 0.25 * rng.randf_range(-1.0, 1.0)
		var pulse := 0.55 + 0.45 * sin(t * 36.0)
		buf[i] = rasp * env * pulse * 0.35
	return _make_wav(buf)


func _make_wood_break() -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * 0.55)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	for i in range(n):
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t * 11.0)
		var crack := sin(TAU * 95.0 * exp(-t * 8.0) * t) * 0.6
		var splinter := rng.randf_range(-1.0, 1.0) * (0.7 + 0.3 * sin(t * 120.0))
		buf[i] = (crack + splinter * 0.65) * env * 0.9
	return _make_wav(buf)


func _make_pickup() -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * 0.35)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / SAMPLE_RATE
		var f := 720.0 if t < 0.1 else 1080.0
		var env := exp(-t * 8.0)
		buf[i] = (sin(TAU * f * t) + 0.35 * sin(TAU * f * 1.5 * t)) * env * 0.45
	return _make_wav(buf)


func _make_click() -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * 0.05)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	for i in range(n):
		var t := float(i) / SAMPLE_RATE
		buf[i] = (sin(TAU * 1600.0 * t) * 0.5 + rng.randf_range(-0.5, 0.5)) * exp(-t * 110.0)
	return _make_wav(buf)


func _make_locked() -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * 0.25)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / SAMPLE_RATE
		var hit := 1.0 if (t < 0.08 or (t > 0.12 and t < 0.22)) else 0.0
		buf[i] = sin(TAU * 190.0 * t) * hit * exp(-fmod(t, 0.12) * 28.0) * 0.5
	return _make_wav(buf)


func _make_footstep(dur: float, freq: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	for i in range(n):
		var t := float(i) / SAMPLE_RATE
		var env := exp(-t * (28.0 if dur < 0.12 else 18.0))
		buf[i] = (sin(TAU * freq * t) * 0.55 + rng.randf_range(-0.45, 0.45)) * env * 0.65
	return _make_wav(buf)


func _make_jumpscare() -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * 1.45)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 666
	for i in range(n):
		var t := float(i) / SAMPLE_RATE
		var env := clampf(t / 0.02, 0.0, 1.0) * exp(-t * 1.8)
		var shriek := sin(TAU * (620.0 + sin(t * 42.0) * 220.0) * t)
		var disharm := sin(TAU * 913.0 * t) * 0.7 + sin(TAU * 141.0 * t) * 0.9
		var hiss := rng.randf_range(-1.0, 1.0) * 0.55
		buf[i] = clampf((shriek * 0.55 + disharm * 0.4 + hiss * 0.45) * env * 0.85, -1.0, 1.0)
	return _make_wav(buf)


func _make_victory() -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * 2.2)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var freqs := [261.63, 329.63, 392.0, 523.25]
	for i in range(n):
		var t := float(i) / SAMPLE_RATE
		var s := 0.0
		for k in range(freqs.size()):
			var start_t := float(k) * 0.16
			if t >= start_t:
				var dt := t - start_t
				s += sin(TAU * freqs[k] * dt) * exp(-dt * 1.8) * 0.25
		buf[i] = clampf(s, -1.0, 1.0)
	return _make_wav(buf)


func _make_whisper(dur: float, base_freq: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var bp := 0.0
	for i in range(n):
		var t := float(i) / SAMPLE_RATE
		var env := sin(PI * clampf(t / dur, 0.0, 1.0)) * (0.65 + 0.35 * sin(t * 9.0))
		var noise := rng.randf_range(-1.0, 1.0)
		bp = bp * 0.88 + noise * 0.12
		var tone := sin(TAU * base_freq * t) * 0.12
		buf[i] = (bp * 1.8 + tone) * env * 0.55
	return _make_wav(buf)


func _make_ghost_echo() -> AudioStreamWAV:
	var dur := 2.4
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var lp := 0.0
	for i in range(n):
		var t := float(i) / SAMPLE_RATE
		var env := sin(PI * clampf(t / dur, 0.0, 1.0))
		var wail := sin(TAU * (310.0 - t * 65.0 + sin(t * 6.5) * 32.0) * t) * 0.42
		var overtone := sin(TAU * (468.0 - t * 90.0) * t) * 0.22
		var breath := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.93 + breath * 0.07
		var echo := 0.65 + 0.35 * sin(t * 14.0)
		buf[i] = clampf((wail + overtone + lp * 1.6) * env * echo * 0.65, -1.0, 1.0)
	return _make_wav(buf)