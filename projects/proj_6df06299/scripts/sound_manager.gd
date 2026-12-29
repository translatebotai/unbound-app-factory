extends Node

var sfx_enabled: bool = true
var vibration_enabled: bool = true

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _shot_sfx_cd: float = 0.0
var _hit_sfx_cd: float = 0.0
var _vibe_cd: float = 0.0

func _ready() -> void:
	_streams["gun_shot"] = _make_gun_shot_wav()
	_streams["hit_tick"] = _make_hit_tick_wav()
	_streams["enemy_die"] = _make_enemy_die_wav()
	_streams["gate_good"] = _make_gate_chime_wav(true)
	_streams["gate_bad"] = _make_gate_chime_wav(false)
	_streams["squad_hurt"] = _make_squad_hurt_wav()
	_streams["boss_roar"] = _make_boss_roar_wav()
	_streams["boss_explode"] = _make_boss_explode_wav()
	_streams["stage_win"] = _make_stage_win_wav()
	_streams["game_over"] = _make_game_over_wav()

	for i in range(10):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

func _process(delta: float) -> void:
	_shot_sfx_cd = maxf(0.0, _shot_sfx_cd - delta)
	_hit_sfx_cd = maxf(0.0, _hit_sfx_cd - delta)
	_vibe_cd = maxf(0.0, _vibe_cd - delta)

func vibrate(duration_ms: int, force: bool = false) -> void:
	if not vibration_enabled:
		return
	if not force and _vibe_cd > 0.0:
		return
	_vibe_cd = 0.09 if not force else 0.14
	Input.vibrate_handheld(duration_ms)

func play_gun_shot(squad_size: int = 1) -> void:
	if _shot_sfx_cd > 0.0:
		return
	_shot_sfx_cd = 0.075
	var vol: float = clampf(-11.0 + float(mini(squad_size, 20)) * 0.25, -11.0, -5.5)
	_play("gun_shot", vol, randf_range(0.92, 1.12))
	vibrate(10, false)

func play_hit() -> void:
	if _hit_sfx_cd > 0.0:
		return
	_hit_sfx_cd = 0.055
	_play("hit_tick", -10.5, randf_range(0.88, 1.16))

func play_enemy_die() -> void:
	_play("enemy_die", -7.0, randf_range(0.85, 1.15))
	vibrate(18, false)

func play_gate_good() -> void:
	_play("gate_good", -4.0, 1.0)
	vibrate(32, true)

func play_gate_bad() -> void:
	_play("gate_bad", -3.5, 1.0)
	vibrate(60, true)

func play_squad_hurt() -> void:
	_play("squad_hurt", -3.0, randf_range(0.9, 1.08))
	vibrate(75, true)

func play_boss_roar() -> void:
	_play("boss_roar", -1.5, 1.0)
	vibrate(120, true)

func play_boss_explode() -> void:
	_play("boss_explode", 0.0, 1.0)
	vibrate(180, true)

func play_stage_win() -> void:
	_play("stage_win", -2.5, 1.0)
	vibrate(90, true)

func play_game_over() -> void:
	_play("game_over", -2.5, 1.0)
	vibrate(140, true)

func _play(key: String, vol_db: float, pitch: float) -> void:
	if not sfx_enabled or not _streams.has(key):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[key]
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return
	_players[0].stream = _streams[key]
	_players[0].volume_db = vol_db
	_players[0].pitch_scale = pitch
	_players[0].play()

# --- PROCEDURAL WAV SYNTHESIS ---

func _pack_wav(samples: PackedFloat32Array, sr: int = 22050) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var s16: int = clampi(int(clampf(samples[i], -1.0, 1.0) * 32767.0), -32768, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav

func _make_gun_shot_wav() -> AudioStreamWAV:
	var sr: int = 22050
	var n: int = int(float(sr) * 0.085)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var env: float = exp(-t * 48.0)
		var punch: float = sin(TAU * lerpf(280.0, 75.0, minf(1.0, t * 20.0)) * t) * exp(-t * 36.0)
		var crack: float = randf_range(-1.0, 1.0) * env
		out[i] = (crack * 0.58 + punch * 0.52) * 0.85
	return _pack_wav(out, sr)

func _make_hit_tick_wav() -> AudioStreamWAV:
	var sr: int = 22050
	var n: int = int(float(sr) * 0.05)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var env: float = exp(-t * 70.0)
		out[i] = sin(TAU * lerpf(420.0, 140.0, t * 20.0) * t) * env * 0.65
	return _pack_wav(out, sr)

func _make_enemy_die_wav() -> AudioStreamWAV:
	var sr: int = 22050
	var n: int = int(float(sr) * 0.16)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var env: float = exp(-t * 22.0)
		var body: float = sin(TAU * lerpf(240.0, 55.0, t / 0.16) * t)
		var noise: float = randf_range(-1.0, 1.0) * 0.35
		out[i] = (body * 0.65 + noise) * env * 0.78
	return _pack_wav(out, sr)

func _make_gate_chime_wav(good: bool) -> AudioStreamWAV:
	var sr: int = 22050
	var dur: float = 0.24
	var n: int = int(float(sr) * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var env: float = (1.0 - t / dur)
		var f: float = (520.0 if t < 0.10 else 780.0) if good else (220.0 if t < 0.11 else 145.0)
		var wave: float = sin(TAU * f * t) + (0.3 * sin(TAU * f * 2.0 * t) if good else 0.35 * sin(TAU * f * 1.5 * t))
		out[i] = wave * env * 0.55
	return _pack_wav(out, sr)

func _make_squad_hurt_wav() -> AudioStreamWAV:
	var sr: int = 22050
	var n: int = int(float(sr) * 0.18)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var env: float = exp(-t * 18.0)
		var f: float = lerpf(180.0, 62.0, t / 0.18)
		out[i] = (sin(TAU * f * t) * 0.7 + randf_range(-0.4, 0.4)) * env * 0.85
	return _pack_wav(out, sr)

func _make_boss_roar_wav() -> AudioStreamWAV:
	var sr: int = 22050
	var dur: float = 0.65
	var n: int = int(float(sr) * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0))
		var f: float = lerpf(115.0, 52.0, t / dur) + sin(TAU * 18.0 * t) * 8.0
		var growl: float = sin(TAU * f * t) * 0.55 + sin(TAU * f * 1.98 * t) * 0.25 + randf_range(-0.35, 0.35)
		out[i] = growl * env * 0.82
	return _pack_wav(out, sr)

func _make_boss_explode_wav() -> AudioStreamWAV:
	var sr: int = 22050
	var dur: float = 0.75
	var n: int = int(float(sr) * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(sr)
		var env: float = exp(-t * 4.5)
		prev = prev * 0.72 + randf_range(-1.0, 1.0) * 0.28
		var boom: float = sin(TAU * lerpf(95.0, 28.0, minf(1.0, t * 2.0)) * t)
		out[i] = (prev * 0.75 + boom * 0.55) * env * 0.95
	return _pack_wav(out, sr)

func _make_stage_win_wav() -> AudioStreamWAV:
	var sr: int = 22050
	var dur: float = 0.55
	var n: int = int(float(sr) * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
	for i in range(n):
		var t: float = float(i) / float(sr)
		var idx: int = clampi(int(t / 0.13), 0, notes.size() - 1)
		var env: float = 1.0 - (t / dur) * 0.7
		var f: float = notes[idx]
		out[i] = (sin(TAU * f * t) * 0.65 + sin(TAU * f * 2.0 * t) * 0.2) * env * 0.65
	return _pack_wav(out, sr)

func _make_game_over_wav() -> AudioStreamWAV:
	var sr: int = 22050
	var dur: float = 0.55
	var n: int = int(float(sr) * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var notes: Array[float] = [349.23, 311.13, 261.63, 196.0]
	for i in range(n):
		var t: float = float(i) / float(sr)
		var idx: int = clampi(int(t / 0.135), 0, notes.size() - 1)
		var env: float = 1.0 - (t / dur) * 0.6
		var f: float = notes[idx]
		out[i] = sin(TAU * f * t) * env * 0.6
	return _pack_wav(out, sr)
