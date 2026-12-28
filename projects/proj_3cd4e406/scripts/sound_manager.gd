extends Node

var _engine_player: AudioStreamPlayer
var _horn_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}

var _horn_held: bool = false
var _horn_hold_time: float = 0.0
var _horn_is_pressure: bool = false

const AUDIO_FILES := {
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

func _ready() -> void:
	_load_all_streams()

	_engine_player = AudioStreamPlayer.new()
	_engine_player.volume_db = -9.0
	add_child(_engine_player)

	_horn_player = AudioStreamPlayer.new()
	_horn_player.volume_db = -1.5
	add_child(_horn_player)

	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		_sfx_players.append(p)

	start_engine()

func _process(delta: float) -> void:
	if _horn_held:
		_horn_hold_time += delta
		if not _horn_player.playing:
			var key: String = "horn_pressure" if _horn_is_pressure else "horn_normal"
			if _streams.has(key):
				_horn_player.stream = _streams[key]
				_horn_player.play()

func _load_all_streams() -> void:
	for key in AUDIO_FILES.keys():
		var path: String = String(AUDIO_FILES[key])
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			if stream != null:
				if key == "engine" and stream is AudioStreamOggVorbis:
					(stream as AudioStreamOggVorbis).loop = true
				_streams[key] = stream
				continue
		_streams[key] = _make_fallback_tone(String(key))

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
	# Agar player ne sirf single tap kiya (< 1.1s), toh poora horn bajne do!
	# Agar lambi der hold karke chhoda, toh turant band kar do.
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

	var frames: int = int(sample_rate * duration)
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
