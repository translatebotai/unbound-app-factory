extends Node

var _engine_player: AudioStreamPlayer
var _horn_player: AudioStreamPlayer
var _voice_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _voice_streams: Dictionary = {}

var _horn_held: bool = false
var _horn_hold_time: float = 0.0
var _horn_is_pressure: bool = false

var _voice_queue: Array[Dictionary] = []
var _voice_wait_timer: float = 0.0
var _crash_voice_cd: float = 0.0
var _pickup_dialogue_idx: int = 0

const AUDIO_FILES: Dictionary = {
	"engine": "res://assets/audio/engine_loop.ogg",
	"horn_pressure": "res://assets/audio/horn_pressure.mp3",
	"horn_normal": "res://assets/audio/horn_normal.mp3",
	"air_brake": "res://assets/audio/air_brake.mp3",
	"door_open": "res://assets/audio/door_open.mp3",
	"npc_horn_1": "res://assets/audio/npc_horn_1.mp3",
	"npc_horn_2": "res://assets/audio/npc_horn_2.mp3",
	"indicator_tick": "res://assets/audio/indicator_tick.mp3",
	"crash_hit": "res://assets/audio/crash_hit.mp3",
	"fuel_fill": "res://assets/audio/fuel_fill.mp3",
	"repair_sfx": "res://assets/audio/repair_sfx.mp3"
}

const VOICE_FILES: Dictionary = {
	"pax_q1": "res://assets/audio/voices/pax_q1.mp3",
	"cond_a1": "res://assets/audio/voices/cond_a1.mp3",
	"pax_q2": "res://assets/audio/voices/pax_q2.mp3",
	"cond_a2": "res://assets/audio/voices/cond_a2.mp3",
	"pax_q3": "res://assets/audio/voices/pax_q3.mp3",
	"cond_a3": "res://assets/audio/voices/cond_a3.mp3",
	"pax_q4": "res://assets/audio/voices/pax_q4.mp3",
	"cond_a4": "res://assets/audio/voices/cond_a4.mp3",
	"pax_q5": "res://assets/audio/voices/pax_q5.mp3",
	"cond_a5": "res://assets/audio/voices/cond_a5.mp3",
	"dhaba_stop": "res://assets/audio/voices/dhaba_stop.mp3",
	"dhaba_call": "res://assets/audio/voices/dhaba_call.mp3",
	"dhaba_reply1": "res://assets/audio/voices/dhaba_reply1.mp3",
	"dhaba_reply2": "res://assets/audio/voices/dhaba_reply2.mp3",
	"crash_1": "res://assets/audio/voices/crash_1.mp3",
	"crash_2": "res://assets/audio/voices/crash_2.mp3",
	"crash_3": "res://assets/audio/voices/crash_3.mp3",
	"trip_done": "res://assets/audio/voices/trip_done.mp3"
}

const VOICE_LINES: Dictionary = {
	"pax_q1": ["Sawari", "Bhaiya, yeh bus Bhopal jayegi na?"],
	"cond_a1": ["Conductor", "Haan bhai sahab, baitho jaldi, seedha Bhopal jayegi!"],
	"pax_q2": ["Sawari", "Bhaiya, aage wale chauraha par utar doge kya?"],
	"cond_a2": ["Conductor", "Haan haan chadh jao, sab jagah rukti hai, andar chalo!"],
	"pax_q3": ["Mahila Sawari", "Bhaiya, aage wali seat khali hai kya?"],
	"cond_a3": ["Conductor", "Haan didi, aage ki seat khali hai, aaram se baith jao."],
	"pax_q4": ["Buzurg Baba", "Beta, zara aaram se rokna, mujhe bhi Bhopal jana hai."],
	"cond_a4": ["Conductor", "Aaiye Babuji, aaram se chadhiye, sambhal ke baithna."],
	"pax_q5": ["Student", "Bhaiya, college mod tak ka kitna kiraya lagega?"],
	"cond_a5": ["Conductor", "45 rupaye lagenge bhai, chalo jaldi andar baitho!"],
	"dhaba_stop": ["Conductor", "Chalo bhaiyon, dhaba aa gaya! 10 minute ka chai-nashta aur fresh hone ka break hai, jaldi aa jana!"],
	"dhaba_call": ["Conductor", "Chalo bhai baitho jaldi, gaadi nikal rahe hain, sab andar aao!"],
	"dhaba_reply1": ["Sawari", "Haan bhai sahab aa rahe hain, bas aa rahe hain!"],
	"dhaba_reply2": ["Mahila Sawari", "Ruko bhaiya ruko, hum bhi aa rahe hain!"],
	"crash_1": ["Sawari", "Arre bhaiya dekh ke chalao! Sab log gir jayenge!"],
	"crash_2": ["Sawari", "Aaram se chalao driver sahab, gaadi thok di kya!"],
	"crash_3": ["Mahila Sawari", "Arre dheere chalao bhaiya, bachhon ko chot lag jayegi!"],
	"trip_done": ["Conductor", "Bhopal Bus Stand aa gaya hai bhaiyon! Apna saman dekh kar aaram se utariye."]
}

func _ready() -> void:
	_load_all_streams()
	_load_voice_streams()
	_streams["conductor_bell"] = _make_conductor_bell_wav()
	_streams["bump_thump"] = _make_bump_thump_wav()

	_engine_player = AudioStreamPlayer.new()
	_engine_player.volume_db = -9.5
	add_child(_engine_player)

	_horn_player = AudioStreamPlayer.new()
	_horn_player.volume_db = -1.5
	add_child(_horn_player)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.volume_db = 1.5
	add_child(_voice_player)

	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		_sfx_players.append(p)

	start_engine()

func _process(delta: float) -> void:
	_crash_voice_cd = maxf(0.0, _crash_voice_cd - delta)

	if _horn_held:
		_horn_hold_time += delta
		if not _horn_player.playing:
			var key: String = "horn_pressure" if _horn_is_pressure else "horn_normal"
			if _streams.has(key):
				_horn_player.stream = _streams[key]
				_horn_player.play()

	_process_voice_queue(delta)

func _load_audio_safe(path: String, loop_audio: bool = false) -> AudioStream:
	# 1. Agar Godot .import cache maujood hai, toh normal load() safe hai
	if FileAccess.file_exists(path + ".import") and ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is AudioStream:
			if loop_audio and res is AudioStreamOggVorbis:
				(res as AudioStreamOggVorbis).loop = true
			elif loop_audio and res is AudioStreamMP3:
				(res as AudioStreamMP3).loop = true
			return res as AudioStream

	# 2. Warna raw file bytes se seedha AudioStream banao (Zero ResourceLoader error!)
	if FileAccess.file_exists(path):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		if bytes.size() > 128:
			# Ogg ("OggS")
			if bytes[0] == 79 and bytes[1] == 103 and bytes[2] == 103 and bytes[3] == 83:
				var ogg: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_buffer(bytes)
				if ogg != null:
					ogg.loop = loop_audio
					return ogg
			# WAV ("RIFF")
			elif bytes[0] == 82 and bytes[1] == 73 and bytes[2] == 70 and bytes[3] == 70:
				return _parse_pcm_wav(bytes, loop_audio)
			# MP3 (ID3 / MPEG frame)
			else:
				var mp3 := AudioStreamMP3.new()
				mp3.data = bytes
				mp3.loop = loop_audio
				return mp3
	return null

func _parse_pcm_wav(bytes: PackedByteArray, loop_audio: bool) -> AudioStreamWAV:
	if bytes.size() < 44:
		return null
	var channels: int = bytes.decode_u16(22)
	var sample_rate: int = bytes.decode_u32(24)
	var bits: int = bytes.decode_u16(34)
	if bits != 16 or sample_rate <= 0:
		return null
	var offset: int = 12
	while offset + 8 <= bytes.size():
		var chunk_id: String = bytes.slice(offset, offset + 4).get_string_from_ascii()
		var chunk_size: int = bytes.decode_u32(offset + 4)
		offset += 8
		if chunk_size <= 0:
			break
		if chunk_id == "data":
			var end_idx: int = mini(offset + chunk_size, bytes.size())
			var wav := AudioStreamWAV.new()
			wav.format = AudioStreamWAV.FORMAT_16_BITS
			wav.mix_rate = sample_rate
			wav.stereo = (channels >= 2)
			wav.data = bytes.slice(offset, end_idx)
			if loop_audio:
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = wav.data.size() / (2 * maxi(1, channels))
			return wav
		offset += chunk_size
	return null

func _load_all_streams() -> void:
	for key in AUDIO_FILES.keys():
		var k: String = String(key)
		var path: String = String(AUDIO_FILES[k])
		var stream: AudioStream = _load_audio_safe(path, k == "engine")
		if stream != null:
			_streams[k] = stream
		else:
			_streams[k] = _make_fallback_tone(k)

func _load_voice_streams() -> void:
	for key in VOICE_FILES.keys():
		var k: String = String(key)
		var path: String = String(VOICE_FILES[k])
		var stream: AudioStream = _load_audio_safe(path, false)
		if stream != null:
			_voice_streams[k] = stream

func start_engine() -> void:
	if _streams.has("engine"):
		_engine_player.stream = _streams["engine"]
		if not _engine_player.playing:
			_engine_player.play()

func update_engine_pitch(speed_kmh: float, throttle: float) -> void:
	if not _engine_player.playing and _streams.has("engine"):
		_engine_player.play()
	var target_pitch: float = clampf(0.84 + (speed_kmh / 72.0) + (absf(throttle) * 0.22), 0.80, 2.05)
	_engine_player.pitch_scale = lerpf(_engine_player.pitch_scale, target_pitch, 0.12)

func play_horn(pressure: bool = false) -> void:
	var key: String = "horn_pressure" if pressure else "horn_normal"
	if not _streams.has(key):
		return
	_horn_is_pressure = pressure
	_horn_held = true
	_horn_hold_time = 0.0
	_horn_player.stream = _streams[key]
	_horn_player.play(0.0)

func stop_horn() -> void:
	_horn_held = false
	if _horn_hold_time > 1.1 and _horn_player.playing:
		_horn_player.stop()

func play_sfx(key: String, volume_db: float = -4.0) -> void:
	if not _streams.has(key):
		return
	for p in _sfx_players:
		if not p.playing:
			p.stream = _streams[key]
			p.volume_db = volume_db
			p.play()
			return
	_sfx_players[0].stream = _streams[key]
	_sfx_players[0].volume_db = volume_db
	_sfx_players[0].play()

func play_conductor_bell() -> void:
	play_sfx("conductor_bell", -2.5)

func play_bump_thump() -> void:
	play_sfx("bump_thump", -2.0)

# --- HINDI VOICE DIALOGUE SYSTEM ---

func queue_voice(voice_key: String, interrupt: bool = false) -> void:
	if interrupt:
		_voice_queue.clear()
		if _voice_player.playing:
			_voice_player.stop()
		_voice_wait_timer = 0.0
	var speaker: String = "Bus"
	var line_txt: String = ""
	if VOICE_LINES.has(voice_key):
		var pair: Array = VOICE_LINES[voice_key]
		speaker = String(pair[0])
		line_txt = String(pair[1])
	_voice_queue.append({"key": voice_key, "speaker": speaker, "text": line_txt})

func play_pickup_dialogue(npc_role: String = "") -> void:
	var q_key: String = "pax_q1"
	var a_key: String = "cond_a1"
	if npc_role == "female":
		q_key = "pax_q3"
		a_key = "cond_a3"
	elif npc_role == "elder":
		q_key = "pax_q4"
		a_key = "cond_a4"
	elif npc_role == "student":
		q_key = "pax_q5"
		a_key = "cond_a5"
	else:
		var pick: int = _pickup_dialogue_idx % 2
		_pickup_dialogue_idx += 1
		if pick == 1:
			q_key = "pax_q2"
			a_key = "cond_a2"
	queue_voice(q_key, true)
	queue_voice(a_key, false)

func play_dhaba_stop_voice() -> void:
	queue_voice("dhaba_stop", true)

func play_dhaba_return_dialogue() -> void:
	queue_voice("dhaba_call", true)
	queue_voice("dhaba_reply1", false)
	queue_voice("dhaba_reply2", false)

func play_crash_reaction() -> void:
	if _crash_voice_cd > 0.0:
		return
	_crash_voice_cd = 4.5
	var opts: Array[String] = ["crash_1", "crash_2", "crash_3"]
	queue_voice(opts[randi() % opts.size()], true)

func play_trip_complete_voice() -> void:
	queue_voice("trip_done", true)

func _process_voice_queue(delta: float) -> void:
	if _voice_wait_timer > 0.0:
		_voice_wait_timer -= delta
		return
	if _voice_player.playing:
		return
	if _voice_queue.is_empty():
		return

	var item: Dictionary = _voice_queue.pop_front()
	var key: String = String(item["key"])
	var speaker: String = String(item["speaker"])
	var txt: String = String(item["text"])

	if _voice_streams.has(key):
		var stream: AudioStream = _voice_streams[key] as AudioStream
		_voice_player.stream = stream
		_voice_player.play()
		var clip_len: float = clampf(stream.get_length(), 1.8, 7.5)
		GameState.show_subtitle(speaker, txt, clip_len + 0.35)
		_voice_wait_timer = 0.28
	else:
		GameState.show_subtitle(speaker, txt, 2.4)
		_voice_wait_timer = 2.5

# --- PROCEDURAL AUDIO SYNTHESIZERS (BELL, BUMP & FALLBACKS) ---

func _make_conductor_bell_wav() -> AudioStreamWAV:
	var sr: int = 22050
	var dur: float = 0.46
	var frames: int = int(float(sr) * dur)
	var data := PackedByteArray()
	data.resize(frames * 2)

	for i in range(frames):
		var t: float = float(i) / float(sr)
		var sig: float = 0.0
		if t < 0.20:
			var env1: float = exp(-t * 16.0)
			sig = (sin(TAU * 2380.0 * t) * 0.55 + sin(TAU * 4760.0 * t) * 0.25 + sin(TAU * 3520.0 * t) * 0.20) * env1
		elif t >= 0.21:
			var t2: float = t - 0.21
			var env2: float = exp(-t2 * 14.0)
			sig = (sin(TAU * 2420.0 * t2) * 0.55 + sin(TAU * 4840.0 * t2) * 0.25 + sin(TAU * 3580.0 * t2) * 0.20) * env2
		var s16: int = clampi(int(sig * 0.65 * 32767.0), -32768, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav

func _make_bump_thump_wav() -> AudioStreamWAV:
	var sr: int = 22050
	var dur: float = 0.22
	var frames: int = int(float(sr) * dur)
	var data := PackedByteArray()
	data.resize(frames * 2)

	for i in range(frames):
		var t: float = float(i) / float(sr)
		var env: float = exp(-t * 18.0)
		var freq: float = lerpf(115.0, 46.0, clampf(t / dur, 0.0, 1.0))
		var sig: float = sin(TAU * freq * t) * env * 0.72
		var s16: int = clampi(int(sig * 32767.0), -32768, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav

func _make_fallback_tone(key: String) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var duration: float = 0.35
	var freq: float = 220.0
	var is_loop: bool = false

	match key:
		"engine":
			duration = 0.6
			freq = 62.0
			is_loop = true
		"horn_pressure":
			duration = 0.7
			freq = 390.0
		"horn_normal":
			duration = 0.45
			freq = 280.0
		"air_brake", "door_open":
			duration = 0.3
			freq = 900.0
		"indicator_tick":
			duration = 0.08
			freq = 750.0
		"crash_hit":
			duration = 0.25
			freq = 95.0
		_:
			duration = 0.25
			freq = 330.0

	var frames: int = int(float(sample_rate) * duration)
	var data := PackedByteArray()
	data.resize(frames * 2)

	for i in range(frames):
		var t: float = float(i) / float(sample_rate)
		var env: float = 1.0 if is_loop else (1.0 - (float(i) / float(frames)))
		var val: float = sin(TAU * freq * t) * 0.35 * env
		var s16: int = clampi(int(val * 32767.0), -32768, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	if is_loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = frames
	return wav
