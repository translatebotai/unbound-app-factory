extends Node
const RATE := 22050
var s := {}
var heart: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	s.drone = _make(4.0, func(t): return 0.18*sin(TAU*55*t)+0.12*sin(TAU*55.5*t)+0.07*sin(TAU*82.5*t)+0.05*sin(TAU*110*t)*sin(TAU*0.25*t), true)
	s.step = _make(0.12, func(t): return (randf()-0.5)*exp(-t*45)+0.5*sin(TAU*110*t)*exp(-t*35))
	s.door = _make(0.9, func(t): return 0.3*signf(sin(TAU*(90*t+50*t*t)))*(0.5+0.5*sin(TAU*13*t))*(1.0-t/0.9))
	s.key = _make(0.6, func(t): return 0.3*(sin(TAU*1320*t)+sin(TAU*1980*t))*exp(-t*6))
	s.clank = _make(0.5, func(t): return (0.3*sin(TAU*310*t)+0.3*sin(TAU*787*t)+(randf()-0.5)*0.4)*exp(-t*10))
	s.heart = _make(0.9, func(t): return 0.9*sin(TAU*55*t)*(exp(-t*20)+exp(-absf(t-0.25)*30)*0.7), true)
	s.sting = _make(1.2, func(t): return 0.5*(signf(sin(TAU*(700-300*t)*t))*0.5+randf()-0.5)*(1.0-t/1.2))
	play("drone")
	heart = play("heart")
	heart.volume_db = -80

func _make(dur: float, f: Callable, loop := false) -> AudioStreamWAV:
	var n := int(dur*RATE)
	var data := PackedByteArray()
	data.resize(n*2)
	for i in n:
		data.encode_s16(i*2, int(clampf(f.call(float(i)/RATE), -1.0, 1.0)*32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w

func play(id: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s[id]
	add_child(p)
	if s[id].loop_mode == AudioStreamWAV.LOOP_DISABLED:
		p.finished.connect(p.queue_free)
	p.play()
	return p
