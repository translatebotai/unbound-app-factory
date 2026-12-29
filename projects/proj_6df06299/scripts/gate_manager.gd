extends Node3D

const GATE_LEFT_X: float = -2.65
const GATE_RIGHT_X: float = 2.65
const GATE_WIDTH: float = 4.95
const GATE_HEIGHT: float = 3.10
const GATE_SPAWN_Z: float = -66.0

var _squad: Node = null
var _world: Node = null
var _pairs: Array[Dictionary] = []

var _good_panel_mat: StandardMaterial3D
var _buff_panel_mat: StandardMaterial3D
var _bad_panel_mat: StandardMaterial3D
var _frame_mat: StandardMaterial3D

func setup(squad_ref: Node, world_ref: Node) -> void:
	_squad = squad_ref
	_world = world_ref

func _ready() -> void:
	_good_panel_mat = _make_gate_mat(Color(0.10, 0.58, 1.0, 0.42), Color(0.14, 0.72, 1.0))
	_buff_panel_mat = _make_gate_mat(Color(0.14, 0.86, 0.42, 0.44), Color(0.20, 0.96, 0.48))
	_bad_panel_mat = _make_gate_mat(Color(0.95, 0.16, 0.18, 0.46), Color(1.0, 0.22, 0.20))

	_frame_mat = StandardMaterial3D.new()
	_frame_mat.albedo_color = Color(0.84, 0.88, 0.94)
	_frame_mat.metallic = 0.72
	_frame_mat.roughness = 0.28

func reset_for_stage() -> void:
	for pair in _pairs:
		var n: Node = pair["node"] as Node
		if is_instance_valid(n):
			n.queue_free()
	_pairs.clear()

func spawn_gate_pair(stage_num: int, pair_idx: int) -> void:
	var pair_root := Node3D.new()
	pair_root.position = Vector3(0.0, 0.0, GATE_SPAWN_Z)
	add_child(pair_root)

	var choices: Array[Dictionary] = _roll_pair_choices(stage_num, pair_idx)
	var left_cfg: Dictionary = choices[0]
	var right_cfg: Dictionary = choices[1]

	_build_single_gate(pair_root, GATE_LEFT_X, left_cfg)
	_build_single_gate(pair_root, GATE_RIGHT_X, right_cfg)

	_pairs.append({
		"node": pair_root,
		"left": left_cfg,
		"right": right_cfg,
		"triggered": false
	})

func _process(delta: float) -> void:
	if not GameState.is_playing or _pairs.is_empty():
		return

	var move_spd: float = 12.5
	if _world != null:
		move_spd = maxf(9.5, float(_world.scroll_speed))

	var squad_x: float = 0.0
	if _squad != null:
		squad_x = float(_squad.squad_x)

	var i: int = _pairs.size() - 1
	while i >= 0:
		var pair: Dictionary = _pairs[i]
		var node: Node3D = pair["node"] as Node3D
		node.position.z += move_spd * delta

		if not bool(pair["triggered"]) and node.position.z >= -0.35:
			pair["triggered"] = true
			var chosen: Dictionary = pair["left"] if squad_x < 0.0 else pair["right"]
			GameState.apply_gate(String(chosen["op"]), float(chosen["val"]))
			node.queue_free()
			_pairs.remove_at(i)
			i -= 1
			continue

		if node.position.z > 6.0:
			node.queue_free()
			_pairs.remove_at(i)
		i -= 1

func _roll_pair_choices(stage_num: int, pair_idx: int) -> Array[Dictionary]:
	# Always guarantee at least 1 strong positive option; mix multiply, add, weapon buffs & traps
	var good_pool: Array[Dictionary] = [
		{"op": "add", "val": float(3 + randi_range(0, 3) + stage_num), "text": "+%d", "style": "good"},
		{"op": "mul", "val": 2.0, "text": "x2", "style": "good"},
		{"op": "rate", "val": 0.9, "text": "FIRE\nRATE +", "style": "buff"},
		{"op": "dmg", "val": float(4 + stage_num * 2), "text": "DAMAGE\n+%d", "style": "buff"}
	]

	var second_pool: Array[Dictionary] = [
		{"op": "add", "val": float(4 + randi_range(1, 5)), "text": "+%d", "style": "good"},
		{"op": "sub", "val": float(2 + randi_range(1, 3) + stage_num / 2), "text": "-%d", "style": "bad"},
		{"op": "div", "val": 2.0, "text": "/2", "style": "bad"},
		{"op": "rate", "val": 1.1, "text": "SPEED\nFIRE +", "style": "buff"}
	]

	var a: Dictionary = good_pool[(pair_idx + randi()) % good_pool.size()].duplicate()
	var b: Dictionary = second_pool[randi() % second_pool.size()].duplicate()

	# Avoid exact duplicate on both sides
	if String(a["op"]) == String(b["op"]):
		b = {"op": "add", "val": float(5 + stage_num), "text": "+%d", "style": "good"}

	_format_gate_text(a)
	_format_gate_text(b)

	if randf() < 0.5:
		return [a, b]
	return [b, a]

func _format_gate_text(cfg: Dictionary) -> void:
	var tmpl: String = String(cfg["text"])
	if tmpl.contains("%d"):
		cfg["label"] = tmpl % int(cfg["val"])
	else:
		cfg["label"] = tmpl

func _build_single_gate(parent: Node3D, x_pos: float, cfg: Dictionary) -> void:
	var g := Node3D.new()
	g.position = Vector3(x_pos, 0.0, 0.0)
	parent.add_child(g)

	var style: String = String(cfg["style"])
	var pmat: StandardMaterial3D = _good_panel_mat
	if style == "buff":
		pmat = _buff_panel_mat
	elif style == "bad":
		pmat = _bad_panel_mat

	# Semi-transparent glowing barrier
	var panel := MeshInstance3D.new()
	var pbm := BoxMesh.new()
	pbm.size = Vector3(GATE_WIDTH - 0.30, GATE_HEIGHT - 0.25, 0.14)
	panel.mesh = pbm
	panel.material_override = pmat
	panel.position = Vector3(0.0, GATE_HEIGHT * 0.5, 0.0)
	g.add_child(panel)

	# Metallic side posts & top crossbar
	var half_w: float = GATE_WIDTH * 0.5
	for sx in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.22, GATE_HEIGHT + 0.12, 0.28)
		post.mesh = pm
		post.material_override = _frame_mat
		post.position = Vector3(sx * (half_w - 0.11), (GATE_HEIGHT + 0.12) * 0.5, 0.0)
		g.add_child(post)

	var top_bar := MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(GATE_WIDTH + 0.06, 0.24, 0.32)
	top_bar.mesh = tbm
	top_bar.material_override = _frame_mat
	top_bar.position = Vector3(0.0, GATE_HEIGHT + 0.08, 0.0)
	g.add_child(top_bar)

	# Big bold floating text
	var lbl := Label3D.new()
	lbl.text = String(cfg["label"])
	lbl.font_size = 112
	lbl.outline_size = 18
	lbl.modulate = Color.WHITE
	lbl.outline_modulate = Color(0.04, 0.06, 0.10)
	lbl.position = Vector3(0.0, GATE_HEIGHT * 0.54, 0.14)
	g.add_child(lbl)

func _make_gate_mat(albedo: Color, emis: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission = emis
	m.emission_enabled = true
	m.emission_energy_multiplier = 1.65
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
