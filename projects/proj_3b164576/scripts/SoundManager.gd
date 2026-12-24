extends Node
const RATE := 22050
var s := {}
var heart: AudioStreamPlayer
var chase: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	s.drone = _make(4.0, func(t): return 0.18*sin(TAU*55*t)+0.12*sin(TAU*55.5*t)+0.07*sin(TAU*82.5*t)+0.05*sin(TAU*110*t)*sin(TAU*0.25*t), true)
	s.step = _make(0.12, func(t): return (randf()-0.5)*exp(-t*45)+0.5*sin(TAU*110*t)*exp(-t*35))
	s.door = _make(0.9, func(t): return 0.3*signf(sin(TAU*(90*t+50*t*t)))*(0.5+0.5*sin(TAU*13*t))*(1.0-t/0.9))
	s.key = _make(0.6, func(t): return 0.3*(sin(TAU*1320*t)+sin(TAU*1980*t))*exp(-t*6))
	s.clank = _make(0.5, func(t): return (0.3*sin(TAU*310*t)+0.3*sin(TAU*787*t)+(randf()-0.5)*0.4)*exp(-t*10))
	s.heart = _make(0.9, func(t): return 0.9*sin(TAU*55*t)*(exp(-t*20)+exp(-absf(t-0.25)*30)*0.7), true)
	s.sting = _make(1.6, func(t): return (sin(TAU*233*t)+sin(TAU*247*t)+sin(TAU*466*t)+sin(TAU*932*t)+sin(TAU*1397*t))*0.3*exp(-t*2.5))
	s.scream = _make(1.4, func(t): return (fmod(t*(850.0-250.0*t)+0.4*sin(TAU*9*t),1.0)-0.5+(randf()-0.5)*0.9)*minf(1.0,(1.4-t)*3))
	s.chase = _make(1.6, func(t): return sin(TAU*65*t)*exp(-fmod(t,0.2)*18)*0.8+0.12*sin(TAU*440*t)*sin(TAU*5*t), true)
	s.whisper = _make(1.8, func(t): return ((randf()-0.5)*(sin(TAU*700*t)+sin(TAU*1150*t))*0.5+0.2*sin(TAU*85*t)*sin(TAU*600*t))*absf(sin(TAU*2.2*t)))
	s.crash = _make(0.8, func(t): return ((randf()-0.5)+0.4*sin(TAU*2100*t)+0.3*sin(TAU*3300*t))*exp(-t*7))
	s.thud = _make(0.5, func(t): return (sin(TAU*60*t)+(randf()-0.5)*0.5)*exp(-t*12))
	play("drone")
	heart = play("heart")
	heart.volume_db = -80
	chase = play("chase")
	chase.volume_db = -80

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