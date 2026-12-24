extends Node
class_name SoundManagerClass

var streams: Dictionary = {}
var players: Dictionary = {}
var sample_rate := 22050

func _ready() -> void:
    _make_sound("ambience", 7.0, 0.16, 48.0, true)
    _make_sound("footstep", 0.13, 0.30, 95.0, false)
    _make_sound("creak", 1.1, 0.32, 130.0, false)
    _make_sound("key", 0.42, 0.28, 880.0, false)
    _make_sound("unlock", 0.65, 0.35, 180.0, false)
    _make_sound("heartbeat", 0.48, 0.22, 58.0, false)
    _make_sound("sting", 1.6, 0.55, 42.0, false)
    for key in streams.keys():
        var p := AudioStreamPlayer.new()
        p.stream = streams[key]
        p.volume_db = -7.0 if key == "ambience" else -2.0
        add_child(p)
        players[key] = p
    play("ambience")

func _make_sound(id: String, seconds: float, volume: float, base_hz: float, looping: bool) -> void:
    var count := int(sample_rate * seconds)
    var bytes := PackedByteArray()
    bytes.resize(count * 2)
    for i in range(count):
        var t := float(i) / sample_rate
        var env := 1.0
        if not looping:
            env = minf(1.0, t * 24.0) * pow(maxf(0.0, 1.0 - t / seconds), 1.4)
        var sample := 0.0
        if id == "ambience":
            sample = sin(TAU * base_hz * t) * 0.22 + sin(TAU * 53.3 * t) * 0.13 + sin(TAU * 71.0 * t) * 0.08
            sample += sin(TAU * 0.23 * t) * 0.12
        elif id == "footstep":
            sample = sin(TAU * base_hz * t) * 0.55 + sin(TAU * 41.0 * t) * 0.18
        elif id == "creak":
            sample = sin(TAU * (base_hz + 90.0 * sin(t * 5.0)) * t) * 0.45
        elif id == "key":
            sample = sin(TAU * base_hz * t) * 0.5 + sin(TAU * 1320.0 * t) * 0.2
        elif id == "unlock":
            sample = sin(TAU * base_hz * t) * 0.45 + sin(TAU * 63.0 * t) * 0.25
        elif id == "heartbeat":
            var pulse := exp(-pow(fposmod(t, 0.48) - 0.08, 2.0) * 150.0)
            sample = sin(TAU * base_hz * t) * pulse
        else:
            sample = sin(TAU * (base_hz + 110.0 * t) * t) * 0.5 + sin(TAU * 37.0 * t) * 0.3
        var value := clampf(sample * volume * env, -1.0, 1.0)
        var pcm := int(value * 32767.0)
        bytes[i * 2] = pcm & 0xff
        bytes[i * 2 + 1] = (pcm >> 8) & 0xff
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = sample_rate
    stream.stereo = false
    stream.data = bytes
    if looping:
        stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
        stream.loop_begin = 0
        stream.loop_end = count
    streams[id] = stream

func play(id: String) -> void:
    if players.has(id):
        var p: AudioStreamPlayer = players[id]
        p.stop()
        p.play()

func set_heartbeat(active: bool) -> void:
    if not players.has("heartbeat"):
        return
    var p: AudioStreamPlayer = players["heartbeat"]
    if active and not p.playing:
        p.play()
    elif not active and p.playing:
        p.stop()
