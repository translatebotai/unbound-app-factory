extends Node

signal shot_updated(speaker: String, line: String, time_left: float)

var _stage: Node3D
var _shots: Array[Dictionary] = [
	{"dur": 4.5, "cam": "wide", "speaker": "Babuji", "line": "Ek cutting chai dena, par bill mat banana!", "babu": ["grin", "sip"], "wala": ["neutral", "idle"], "raju": ["grin", "idle"]},
	{"dur": 4.5, "cam": "wala", "speaker": "Tapri Wala", "line": "Chai toh mil jayegi, par udhaar ka register band hai!", "babu": ["confused", "idle"], "wala": ["angry", "point"], "raju": ["grin", "idle"]},
	{"dur": 4.5, "cam": "raju", "speaker": "Raju", "line": "Bhaiya inke paas ₹500 ka note hai, chutta de do!", "babu": ["shock", "recoil"], "wala": ["grin", "talk"], "raju": ["grin", "wave"]},
	{"dur": 5.0, "cam": "babu", "speaker": "Babuji", "line": "Arre jhoot bolta hai! Wallet ghar bhool aaya!", "babu": ["angry", "talk"], "wala": ["shock", "idle"], "raju": ["shock", "recoil"]},
	{"dur": 5.5, "cam": "wide", "speaker": "Tapri Wala", "line": "Theek hai, bartan dhulwao aur chai pee lo!", "babu": ["shock", "recoil"], "wala": ["grin", "point"], "raju": ["grin", "sip"]},
	{"dur": 6.0, "cam": "wide", "speaker": "Narrator", "line": "Tapri Comedy Pilot (30s) — Episode 1 End", "babu": ["confused", "sip"], "wala": ["grin", "idle"], "raju": ["grin", "sip"]}
]
var _idx: int = 0
var _timer: float = 0.0

func setup(stage_ref: Node3D) -> void:
	_stage = stage_ref
	_apply_shot(0)

func _process(delta: float) -> void:
	if _shots.is_empty():
		return
	_timer -= delta
	if _timer <= 0.0:
		_idx = (_idx + 1) % _shots.size()
		_apply_shot(_idx)
	shot_updated.emit(String(_shots[_idx]["speaker"]), String(_shots[_idx]["line"]), maxf(0.0, _timer))

func _apply_shot(i: int) -> void:
	var s: Dictionary = _shots[i]
	_timer = float(s["dur"])
	if _stage != null and _stage.has_method("set_camera"):
		_stage.set_camera(String(s["cam"]))
	var actors: Dictionary = _stage.actors
	for key in ["babu", "wala", "raju"]:
		if actors.has(key):
			var pair: Array = s[key]
			actors[key].set_beat(String(pair[0]), String(pair[1]))
