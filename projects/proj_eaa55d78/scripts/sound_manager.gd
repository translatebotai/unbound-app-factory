
extends Node

const SAMPLE_RATE := 16000

var streams: Dictionary = {}
var players: Dictionary = {}
var initialized := false


func _ready() -> void:
	call_deferred("_initialize_audio")


func _initialize_audio() -> void:
	if initialized:
		return

	initialized = true

	_make_sound("ambience", 2.0, 0.10, 48.0, true)
	_make_sound("footstep", 0.14, 0.16, 92.0, false)
	_make_sound("creak", 0.42, 0.13, 125.0, false)
	_make_sound("key", 0.24, 0.12, 880.0, false)
	_make_sound("unlock", 0.36, 0.14, 170.0, false)
	_make_sound("heartbeat", 0.32, 0.10, 58.0, false)
	_make_sound("sting", 0.42, 0.16, 220.0, false)

	for sound_id in streams.keys():
		var player := AudioStreamPlayer.new()
		player.stream = streams[sound_id]

		if sound_id == "ambience":
			player.volume_db = -17.0
		else:
			player.volume_db = -13.0

		add_child(player)
		players[sound_id] = player

	play("ambience")


func _make_sound(
	id: String,
	seconds: float,
	volume: float,
	base_hz: float,
	looping: bool
) -> void:

	var count := maxi(1, int(SAMPLE_RATE * seconds))

	# Signed 16-bit PCM = 2 bytes per sample.
	var pcm := PackedByteArray()
	pcm.resize(count * 2)

	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var phase := TAU * base_hz * t
		var sample := 0.0
		var envelope := 1.0

		if looping:
			# Gentle ambient drone.
			sample = sin(phase) * 0.34
			sample += sin(TAU * 53.5 * t) * 0.20
			sample += sin(TAU * 65.0 * t) * 0.08
			sample *= 0.82 + 0.18 * sin(TAU * 0.5 * t)

		else:
			# Smooth attack and release.
			var attack := minf(1.0, t / 0.018)
			var release := clampf(
				(seconds - t) / minf(0.10, seconds * 0.35),
				0.0,
				1.0
			)

			envelope = attack * release

			match id:
				"footstep":
					sample = sin(phase) * 0.62
					sample += sin(TAU * 46.0 * t) * 0.16

				"creak":
					var sweep_hz := base_hz + 28.0 * sin(TAU * 1.4 * t)
					sample = sin(TAU * sweep_hz * t) * 0.58

				"key":
					sample = sin(phase) * 0.55
					sample += sin(TAU * 1320.0 * t) * 0.14

				"unlock":
					sample = sin(phase) * 0.55
					sample += sin(TAU * 255.0 * t) * 0.12

				"heartbeat":
					var pulse := exp(
						-pow(fposmod(t, 0.48) - 0.08, 2.0) * 150.0
					)
					sample = sin(phase) * pulse * 0.58

				"sting":
					sample = sin(phase) * 0.60
					sample += sin(TAU * 330.0 * t) * 0.10

				_:
					sample = sin(phase) * 0.45

		# Keep audio safely below clipping.
		var scaled := clampf(
			sample * envelope * volume,
			-0.85,
			0.85
		)

		# Signed 16-bit integer.
		var signed_sample := clampi(
			roundi(scaled * 32767.0),
			-32768,
			32767
		)

		pcm.encode_s16(i * 2, signed_sample)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm

	if looping:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = count

	streams[id] = wav


func play(id: String) -> void:
	if not initialized:
		return

	if not players.has(id):
		return

	var player: AudioStreamPlayer = players[id]
	player.stop()
	player.play()


func set_heartbeat(active: bool) -> void:
	if not initialized:
		return

	if not players.has("heartbeat"):
		return

	var player: AudioStreamPlayer = players["heartbeat"]

	if active and not player.playing:
		player.play()

	elif not active and player.playing:
		player.stop()
