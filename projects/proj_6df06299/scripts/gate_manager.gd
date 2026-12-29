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
var _flash_panel_mat: StandardMaterial3D
var _frame_mat: StandardMaterial3D

func setup(squad_ref: Node, world_ref: Node) -> void:
	_squad = squad_ref
	_world = world_ref

func _ready() -> void:
	# Unshaded vivid saturated panels stay super readable against dark road
	_good_panel_mat = _make_gate_mat(Color(0.05, 0.44, 0.96, 0.78))
	_buff_panel_mat = _make_gate_mat(Color(0.08, 0.74, 0.30, 0.78))
	_bad_panel_mat = _make_gate_mat(Color(0.90, 0.10, 0.14, 0.80))
	_flash_panel_mat = _make_gate_mat(Color(1.0, 0.96, 0.78, 0.90))

	_frame_mat = StandardMaterial3D.new()
	_frame_mat.albedo_color = Color(0.14, 0.17, 0.22)
	_frame_mat.metallic = 0.55
	_frame_mat.roughness = 0.38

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

func try_hit_bullet(prev_pos: Vector3, next_pos: Vector3, _dmg: float) -> bool:
	if _pairs.is_empty():
		return false

	var z_min: float = minf(prev_pos.z, next_pos.z) - 0.55
	var z_max: float = maxf(prev_pos.z, next_pos.z) + 0.55

	for pair in _pairs:
		if bool(pair["triggered"]):
			continue
		var node: Node3D = pair["node"] as Node3D
		var gz: float = node.position.z
		if gz >= z_min and gz <= z_max and absf(next_pos.x) <= 5.15:
			var g: Dictionary = pair["left"] if next_pos.x < 0.0 else pair["right"]
			_apply_bullet_hit_to_gate(g)
			return true

	return false

func _apply_bullet_hit_to_gate(g: Dictionary) -> void:
	g["pulse"] = 1.0
	g["flash"] = 0.055
	g["hit_acc"] = int(g["hit_acc"]) + 1
	SoundManager.play_hit()

	var needed: int = int(g["hits_per_step"])
	if int(g["hit_acc"]) < needed:
		return
	g["hit_acc"] = 0

	var op: String = String(g["op"])
	var flipped_positive: bool = false

	match op:
		"count":
			var old_v: int = int(g["val"])
			var new_v: int = mini(old_v + 1, 50)
			if new_v == 0:
				new_v = 1
			g["val"] = float(new_v)
			if old_v < 0 and new_v > 0:
				g["style"] = "good"
				flipped_positive = true
		"mul":
			var cur_m: int = int(g["val"])
			if cur_m < 4:
				g["val"] = float(cur_m + 1)
		"rate":
			g["val"] = minf(float(g["val"]) + 0.25, 2.8)
		"dmg":
			g["val"] = minf(float(g["val"]) + 1.0, 35.0)

	_refresh_gate_visual(g)
	if flipped_positive:
		SoundManager.play_gate_good()

func _process(delta: float) -> void:
	if not GameState.is_playing or _pairs.is_empty():
		return

	var move_spd: float = 12.0
	if _world != null:
		move_spd = maxf(9.0, float(_world.scroll_speed))

	var squad_x: float = 0.0
	if _squad != null:
		squad_x = float(_squad.squad_x)

	var i: int = _pairs.size() - 1
	while i >= 0:
		var pair: Dictionary = _pairs[i]
		var node: Node3D = pair["node"] as Node3D
		node.position.z += move_spd * delta

		for side_key in ["left", "right"]:
			var g: Dictionary = pair[side_key]
			var pulse: float = maxf(0.0, float(g["pulse"]) - delta * 8.0)
			g["pulse"] = pulse
			var groot: Node3D = g["root"] as Node3D
			var sc: float = 1.0 + pulse * 0.06
			groot.scale = Vector3(sc, sc, 1.0)

			var fl: float = maxf(0.0, float(g["flash"]) - delta)
			g["flash"] = fl
			var panel: MeshInstance3D = g["panel"] as MeshInstance3D
			if fl > 0.0:
				panel.material_override = _flash_panel_mat
			else:
				panel.material_override = _get_style_mat(String(g["style"]))

		if not bool(pair["triggered"]) and node.position.z >= -0.35:
			pair["triggered"] = true
			var chosen: Dictionary = pair["left"] if squad_x < 0.0 else pair["right"]
			_trigger_gate_effect(chosen)
			node.queue_free()
			_pairs.remove_at(i)
			i -= 1
			continue

		if node.position.z > 6.0:
			node.queue_free()
			_pairs.remove_at(i)
		i -= 1

func _trigger_gate_effect(chosen: Dictionary) -> void:
	var op: String = String(chosen["op"])
	var val: float = float(chosen["val"])
	if op == "count":
		var iv: int = int(val)
		if iv > 0:
			GameState.apply_gate("add", float(iv))
		elif iv < 0:
			GameState.apply_gate("sub", float(absi(iv)))
	else:
		GameState.apply_gate(op, val)

func _roll_pair_choices(stage_num: int, pair_idx: int) -> Array[Dictionary]:
	# Left & Right shootable gates: mix negative red gates you can shoot into blue + positive/buff gates
	var start_neg: int = -(8 + randi_range(2, 8) + stage_num * 2)
	var start_pos: int = 2 + randi_range(0, 3)

	var a: Dictionary
	var b: Dictionary

	match pair_idx % 3:
		0:
			a = _make_cfg("count", float(start_neg), "bad", 2)
			b = _make_cfg("count", float(start_pos), "good", 2)
		1:
			a = _make_cfg("count", float(start_neg - 2), "bad", 2)
			b = _make_cfg("rate", 0.65, "buff", 6)
		_:
			a = _make_cfg("mul", 2.0, "good", 16)
			b = _make_cfg("dmg", float(3 + stage_num), "buff", 4)

	if randf() < 0.5:
		return [a, b]
	return [b, a]

func _make_cfg(op: String, val: float, style: String, hits_per_step: int) -> Dictionary:
	return {
		"op": op,
		"val": val,
		"style": style,
		"hits_per_step": hits_per_step,
		"hit_acc": 0,
		"pulse": 0.0,
		"flash": 0.0
	}

func _format_label(g: Dictionary) -> String:
	var op: String = String(g["op"])
	var v: float = float(g["val"])
	match op:
		"count":
			var iv: int = int(v)
			return "+%d" % iv if iv > 0 else "%d" % iv
		"mul":
			return "x%d" % int(v)
		"rate":
			return "FIRE RATE\n+%d%%" % int(roundf(v * 20.0))
		"dmg":
			return "DAMAGE\n+%d" % int(v)
		_:
			return "+%d" % int(v)

func _refresh_gate_visual(g: Dictionary) -> void:
	var lbl: Label3D = g["label"] as Label3D
	if lbl != null:
		lbl.text = _format_label(g)
	var panel: MeshInstance3D = g["panel"] as MeshInstance3D
	if panel != null and float(g["flash"]) <= 0.0:
		panel.material_override = _get_style_mat(String(g["style"]))

func _get_style_mat(style: String) -> StandardMaterial3D:
	if style == "buff":
		return _buff_panel_mat
	if style == "bad":
		return _bad_panel_mat
	return _good_panel_mat

func _build_single_gate(parent: Node3D, x_pos: float, cfg: Dictionary) -> void:
	var g := Node3D.new()
	g.position = Vector3(x_pos, 0.0, 0.0)
	parent.add_child(g)

	var panel := MeshInstance3D.new()
	var pbm := BoxMesh.new()
	pbm.size = Vector3(GATE_WIDTH - 0.30, GATE_HEIGHT - 0.25, 0.14)
	panel.mesh = pbm
	panel.material_override = _get_style_mat(String(cfg["style"]))
	panel.position = Vector3(0.0, GATE_HEIGHT * 0.5, 0.0)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(panel)

	var half_w: float = GATE_WIDTH * 0.5
	for sx in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.24, GATE_HEIGHT + 0.14, 0.30)
		post.mesh = pm
		post.material_override = _frame_mat
		post.position = Vector3(sx * (half_w - 0.12), (GATE_HEIGHT + 0.14) * 0.5, 0.0)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(post)

	var top_bar := MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(GATE_WIDTH + 0.08, 0.26, 0.34)
	top_bar.mesh = tbm
	top_bar.material_override = _frame_mat
	top_bar.position = Vector3(0.0, GATE_HEIGHT + 0.08, 0.0)
	top_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(top_bar)

	var lbl := Label3D.new()
	lbl.text = _format_label(cfg)
	lbl.font_size = 128
	lbl.outline_size = 24
	lbl.modulate = Color.WHITE
	lbl.outline_modulate = Color(0.04, 0.05, 0.08)
	lbl.position = Vector3(0.0, GATE_HEIGHT * 0.54, 0.16)
	g.add_child(lbl)

	cfg["root"] = g
	cfg["panel"] = panel
	cfg["label"] = lbl

func _make_gate_mat(albedo: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
