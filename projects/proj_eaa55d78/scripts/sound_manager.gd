extends Node
class_name SoundManagerClass

const SAMPLE_RATE := 11025
var streams: Dictionary = {}
var players: Dictionary = {}
var initialized := false

func _ready() -> void:
    call_deferred("_initialize_audio")

func _initialize_audio() -> void:
    if initialized:
        return
    initialized = true
    _make_sound("ambience", 2.0, 0.11, 48.0, true)
    _make_sound("footstep", 0.14, 0.25, 92.0, false)
    _make_sound("creak", 0.42, 0.25, 125.0, false)
    _make_sound("key", 0.32, 0.22, 880.0, false)
    _make_sound("unlock", 0.42, 0.27, 170.0, false)
    _make_sound("heartbeat", 0.32, 0.18, 58.0, false)
    _make_sound("sting", 0.48, 0.42, 42.0, false)
    for sound_id in streams.keys():
        var player := AudioStreamPlayer.new()
        player.stream = streams[sound_id]
        player.volume_db = -8.0 if sound_id == "ambience" else -2.0
        add_child(player)
        players[sound_id] = player
    play("ambience")

func _make_sound(id: String, seconds: float, volume: float, base_hz: float, looping: bool) -> void:
    var count := int(SAMPLE_RATE * seconds)
    var pcm := PackedByteArray()
    pcm.resize(count)
    for i in range(count):
        var t := float(i) / float(SAMPLE_RATE)
        var envelope := 1.0
        if not looping:
            envelope = minf(1.0, t * 24.0) * pow(maxf(0.0, 1.0 - t / seconds), 1.35)
        var sample := 0.0
        match id:
            "ambience":
                sample = sin(TAU * base_hz * t) * 0.22
                sample += sin(TAU * 53.3 * t) * 0.13
                sample += sin(TAU * 0.23 * t) * 0.10
            "footstep":
                sample = sin(TAU * base_hz * t) * 0.55 + sin(TAU * 41.0 * t) * 0.18
            "creak":
                sample = sin(TAU * (base_hz + 65.0 * sin(t * 5.0)) * t) * 0.48
            "key":
                sample = sin(TAU * base_hz * t) * 0.5 + sin(TAU * 1320.0 * t) * 0.2
            "unlock":
                sample = sin(TAU * base_hz * t) * 0.45 + sin(TAU * 63.0 * t) * 0.25
            "heartbeat":
                var pulse := exp(-pow(fposmod(t, 0.48) - 0.08, 2.0) * 150.0)
                sample = sin(TAU * base_hz * t) * pulse
            _:
                sample = sin(TAU * (base_hz + 90.0 * t) * t) * 0.55
        var normalized := clampf(sample * volume * envelope, -1.0, 1.0)
        # AudioStreamWAV 8-bit PCM is unsigned.
        pcm[i] = clampi(int((normalized * 0.5 + 0.5) * 255.0), 0, 255)
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_8_BITS
    wav.mix_rate = SAMPLE_RATE
    wav.stereo = false
    wav.data = pcm
    if looping:
        wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
        wav.loop_begin = 0
        wav.loop_end = count
    streams[id] = wav

func play(id: String) -> void:
    if not initialized or not players.has(id):
        return
    var player: AudioStreamPlayer = players[id]
    player.stop()
    player.play()

func set_heartbeat(active: bool) -> void:
    if not initialized or not players.has("heartbeat"):
        return
    var player: AudioStreamPlayer = players["heartbeat"]
    if active and not player.playing:
        player.play()
    elif not active and player.playing:
        player.stop()
