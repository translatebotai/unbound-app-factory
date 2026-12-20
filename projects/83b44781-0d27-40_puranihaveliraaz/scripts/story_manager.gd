class_name StoryManager
extends Node

## Manages the 3-Chapter story progression, timer, inventory, Hinglish subtitles,
## and safe voice-over playback (.wav / .mp3) checking FileAccess.file_exists().

signal objective_changed(chapter_title: String, objective_text: String)
signal subtitle_changed(text: String, visible: bool)
signal inventory_changed(items: Dictionary)
signal game_won(elapsed_seconds: float)
signal game_over(elapsed_seconds: float)
signal power_restored()

enum Chapter {
	CH1_FIND_BASEMENT_KEY = 1,
	CH2_FIND_FUSE = 2,
	CH3_CROWBAR_SAFE = 3,
	CH3_ESCAPE_GATE = 4,
	ESCAPED = 5
}

var current_chapter: Chapter = Chapter.CH1_FIND_BASEMENT_KEY
var elapsed_time: float = 0.0
var is_running: bool = true

var has_basement_key: bool = false
var has_power_fuse: bool = false
var has_crowbar: bool = false
var has_main_key: bool = false
var basement_unlocked: bool = false
var fuse_installed: bool = false
var safe_opened: bool = false

var _vo_player: AudioStreamPlayer
var _subtitle_timer: float = 0.0
var _enemy_vo_cooldown: float = 0.0

const VOICE_LINES := {
	"intro": {
		"path": "res://audio/intro.wav",
		"fallback": "res://audio/intro.mp3",
		"text": "Aankh khuli toh main is purani haveli mein band tha... bahar nikalne ke liye pehle upar ke kamre se basement ki chabi dhundhni hogi.",
		"duration": 7.6
	},
	"basement_key": {
		"path": "res://audio/basement_key.wav",
		"fallback": "res://audio/basement_key.mp3",
		"text": "Basement ki chabi mil gayi! Ab niche basement mein jakar main power fuse dhundhte hain.",
		"duration": 5.5
	},
	"enemy_near": {
		"path": "res://audio/enemy_near.wav",
		"fallback": "res://audio/enemy_near.mp3",
		"text": "Khabardar! Haveli ka pret idhar hi aa raha hai... jaldi paas wali almari mein chhup jao!",
		"duration": 5.5
	},
	"fuse_fixed": {
		"path": "res://audio/fuse_fixed.wav",
		"fallback": "res://audio/fuse_fixed.mp3",
		"text": "Bijli chalu ho gayi! Ab kitchen se crowbar lekar upar study room ki tijori todni hogi.",
		"duration": 5.8
	},
	"main_key": {
		"path": "res://audio/main_key.wav",
		"fallback": "res://audio/main_key.mp3",
		"text": "Main gate ki golden chabi mil gayi! Ab bina ruke seedha main gate ki taraf bhago!",
		"duration": 5.4
	},
	"escaped": {
		"path": "res://audio/escaped.wav",
		"fallback": "res://audio/escaped.mp3",
		"text": "Bach gaye! Tumne is darawni haveli se safely escape kar liya hai.",
		"duration": 4.8
	}
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vo_player = AudioStreamPlayer.new()
	_vo_player.bus = "Master"
	_vo_player.volume_db = 0.0
	add_child(_vo_player)


func start_story() -> void:
	current_chapter = Chapter.CH1_FIND_BASEMENT_KEY
	elapsed_time = 0.0
	is_running = true
	_enemy_vo_cooldown = 0.0
	_emit_inventory()
	objective_changed.emit("ADHYAY 1", "Upar ke Bedroom se Basement ki Chabi dhundho")
	play_voice("intro")


func _process(delta: float) -> void:
	if is_running:
		elapsed_time += delta
	if _enemy_vo_cooldown > 0.0:
		_enemy_vo_cooldown -= delta
	if _subtitle_timer > 0.0:
		_subtitle_timer -= delta
		if _subtitle_timer <= 0.0:
			subtitle_changed.emit("", false)


func on_basement_key_picked() -> void:
	has_basement_key = true
	current_chapter = Chapter.CH2_FIND_FUSE
	_emit_inventory()
	objective_changed.emit("ADHYAY 2", "Basement khol kar Main Power Fuse uthao")
	play_voice("basement_key")


func on_basement_unlocked() -> void:
	basement_unlocked = true
	show_transient_subtitle("Basement ka darwaza khul gaya! Niche jakar Main Power Fuse dhundho.", 3.6)


func on_fuse_picked() -> void:
	has_power_fuse = true
	_emit_inventory()
	objective_changed.emit("ADHYAY 2", "Main Power Fuse ko Hall ke Fuse Box mein lagao")
	show_transient_subtitle("Power Fuse mil gaya! Ab upar Hall ke Fuse Box mein lagao.", 3.6)


func on_fuse_installed() -> void:
	has_power_fuse = false
	fuse_installed = true
	current_chapter = Chapter.CH3_CROWBAR_SAFE
	_emit_inventory()
	power_restored.emit()
	objective_changed.emit("ADHYAY 3", "Kitchen se Crowbar lekar Study Room ki tijori todo")
	play_voice("fuse_fixed")


func on_crowbar_picked() -> void:
	has_crowbar = true
	_emit_inventory()
	if fuse_installed:
		objective_changed.emit("ADHYAY 3", "Upar Study Room jakar tijori Crowbar se todo")
	show_transient_subtitle("Crowbar mil gaya! Isse Study Room ki tijori tod sakte ho.", 3.6)


func on_safe_opened() -> void:
	safe_opened = true
	show_transient_subtitle("Tijori toot gayi! Andar se Golden Main Gate Chabi uthao.", 3.5)


func on_main_key_picked() -> void:
	has_main_key = true
	current_chapter = Chapter.CH3_ESCAPE_GATE
	_emit_inventory()
	objective_changed.emit("ADHYAY 3", "Golden Chabi se Main Gate kholo aur bhago!")
	play_voice("main_key")


func on_enemy_spotted_player() -> void:
	if not is_running:
		return
	if _enemy_vo_cooldown <= 0.0:
		_enemy_vo_cooldown = 16.0
		play_voice("enemy_near")


func on_player_escaped() -> void:
	if not is_running:
		return
	is_running = false
	current_chapter = Chapter.ESCAPED
	objective_changed.emit("SAFE!", "Tum Haveli se bahar nikal gaye!")
	play_voice("escaped")
	game_won.emit(elapsed_time)


func on_player_caught() -> void:
	if not is_running:
		return
	is_running = false
	subtitle_changed.emit("Haveli ke pret ne tumhe pakad liya!", true)
	_subtitle_timer = 4.0
	game_over.emit(elapsed_time)


func show_transient_subtitle(msg: String, dur: float = 3.0) -> void:
	if _vo_player.playing:
		return
	subtitle_changed.emit(msg, true)
	_subtitle_timer = dur


func play_voice(key: String) -> void:
	if not VOICE_LINES.has(key):
		return
	var entry: Dictionary = VOICE_LINES[key]
	var text: String = entry["text"]
	var dur: float = float(entry["duration"])
	subtitle_changed.emit(text, true)
	_subtitle_timer = dur

	var stream := _load_audio_safe(String(entry["path"]))
	if stream == null:
		stream = _load_audio_safe(String(entry["fallback"]))
	if stream != null:
		_vo_player.stop()
		_vo_player.stream = stream
		_vo_player.play()
		var len_sec := stream.get_length()
		if len_sec > 0.5:
			_subtitle_timer = len_sec + 0.6


func _load_audio_safe(res_path: String) -> AudioStream:
	if ResourceLoader.exists(res_path):
		var res := load(res_path)
		if res is AudioStream:
			return res as AudioStream

	if not FileAccess.file_exists(res_path):
		return null

	var f := FileAccess.open(res_path, FileAccess.READ)
	if f == null:
		return null
	var bytes := f.get_buffer(f.get_length())
	f.close()
	if bytes.size() < 44:
		return null

	if res_path.ends_with(".mp3"):
		var mp3 := AudioStreamMP3.new()
		mp3.data = bytes
		return mp3
	elif res_path.ends_with(".wav"):
		return _parse_wav_bytes(bytes)
	return null


func _parse_wav_bytes(bytes: PackedByteArray) -> AudioStreamWAV:
	# Minimal RIFF WAVE PCM parser (supports 16-bit mono/stereo PCM WAV safely)
	if bytes.size() < 44:
		return null
	var riff := bytes.slice(0, 4).get_string_from_ascii()
	var wave := bytes.slice(8, 12).get_string_from_ascii()
	if riff != "RIFF" or wave != "WAVE":
		return null

	var pos := 12
	var channels := 1
	var sample_rate := 24000
	var bits_per_sample := 16
	var data_offset := -1
	var data_size := 0

	while pos + 8 <= bytes.size():
		var chunk_id := bytes.slice(pos, pos + 4).get_string_from_ascii()
		var chunk_size := bytes.decode_u32(pos + 4)
		pos += 8
		if chunk_id == "fmt " and pos + 16 <= bytes.size():
			channels = bytes.decode_u16(pos + 2)
			sample_rate = bytes.decode_u32(pos + 4)
			bits_per_sample = bytes.decode_u16(pos + 14)
		elif chunk_id == "data":
			data_offset = pos
			data_size = mini(int(chunk_size), bytes.size() - pos)
			break
		pos += int(chunk_size)
		if (chunk_size & 1) == 1:
			pos += 1

	if data_offset < 0 or data_size <= 0:
		return null

	var wav := AudioStreamWAV.new()
	wav.mix_rate = sample_rate
	wav.stereo = (channels >= 2)
	wav.format = AudioStreamWAV.FORMAT_16_BITS if bits_per_sample == 16 else AudioStreamWAV.FORMAT_8_BITS
	wav.data = bytes.slice(data_offset, data_offset + data_size)
	return wav


func _emit_inventory() -> void:
	inventory_changed.emit({
		"basement_key": has_basement_key,
		"fuse": has_power_fuse,
		"crowbar": has_crowbar,
		"main_key": has_main_key
	})


static func format_time(sec: float) -> String:
	var s := maxi(0, int(floor(sec)))
	var m := s / 60
	var r := s % 60
	return "%02d:%02d" % [m, r]
