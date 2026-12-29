extends Node3D

const MODEL_PATHS: Dictionary = {
	"runner": "res://assets/models/enemy_runner.glb",
	"tank": "res://assets/models/enemy_tank.glb",
	"spitter": "res://assets/models/enemy_spitter.glb",
	"juggernaut": "res://assets/models/boss_juggernaut.glb",
	"mech": "res://assets/models/boss_mech.glb",
	"overlord": "res://assets/models/boss_overlord.glb"
}

const LANE_HALF_X: float = 4.65
# 180.0 turns enemies to face directly toward the player squad (+Z)
const ENEMY_MODEL_YAW_DEG: float = 180.0

var _squad: Node = null
var _world: Node = null
var _scenes: Dictionary = {}

var _enemies: Array[Dictionary] = []
var _projectiles: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []

var _enemies_root: Node3D
var _proj_root: Node3D
var _fx_root: Node3D

var _hp_bg_mat: StandardMaterial3D
var _hp_enemy_mat: StandardMaterial3D
var _hp_boss_mat: StandardMaterial3D
var _acid_mat: StandardMaterial3D
var _plasma_mat: StandardMaterial3D
var _void_mat: StandardMaterial3D
var _proj_mesh: SphereMesh
var _fx_mesh: BoxMesh

var _anim_time: float = 0.0

func setup(squad_ref: Node, world_ref: Node) -> void:
	_squad = squad_ref
	_world = world_ref

func _ready() -> void:
	_load_all_models()
	_setup_shared_resources()

	_enemies_root = Node3D.new()
	_enemies_root.name = "EnemiesRoot"
	add_child(_enemies_root)

	_proj_root = Node3D.new()
	_proj_root.name = "EnemyProjectilesRoot"
	add_child(_proj_root)

	_fx_root = Node3D.new()
	_fx_root.name = "EnemyFXRoot"
	add_child(_fx_root)

func reset_for_stage() -> void:
	for e in _enemies:
		var n: Node = e["node"] as Node
		if is_instance_valid(n):
			n.queue_free()
	_enemies.clear()

	for p in _projectiles:
		var n: Node = p["node"] as Node
		if is_instance_valid(n):
			n.queue_free()
	_projectiles.clear()

	for fx in _bursts:
		var n: Node = fx["node"] as Node
		if is_instance_valid(n):
			n.queue_free()
	_bursts.clear()

func has_active_boss() -> bool:
	for e in _enemies:
		if bool(e["is_boss"]):
			return true
	return false

func has_active_enemies() -> bool:
	return not _enemies.is_empty()

func spawn_wave(stage_num: int, wave_idx: int) -> void:
	var base_count: int = clampi(4 + stage_num + wave_idx, 5, 13)
	var spitter_chance: float = 0.24 if stage_num >= 1 else 0.0
	var tank_chance: float = 0.22 + minf(0.18, float(stage_num) * 0.03)

	for i in range(base_count):
		var r: float = randf()
		var etype: String = "runner"
		if r < tank_chance:
			etype = "tank"
		elif r < tank_chance + spitter_chance:
			etype = "spitter"

		var x_pos: float = randf_range(-LANE_HALF_X + 0.5, LANE_HALF_X - 0.5)
		var z_pos: float = -58.0 - float(i) * randf_range(1.6, 2.7)
		_spawn_enemy(etype, Vector3(x_pos, 0.0, z_pos), stage_num, false)

func spawn_boss(stage_num: int) -> void:
	var b_type: String = GameState.get_boss_type_for_stage(stage_num)
	var b_name: String = GameState.get_boss_display_name(b_type)
	var boss: Dictionary = _spawn_enemy(b_type, Vector3(0.0, 0.0, -56.0), stage_num, true)
	GameState.set_boss_state(true, b_name, float(boss["hp"]), float(boss["max_hp"]))
	GameState.banner_message.emit("WARNING: %s!" % b_name, Color(1.0, 0.28, 0.22))
	SoundManager.play_boss_roar()
	if _world != null and _world.has_method("add_shake"):
		_world.add_shake(0.55)

func _spawn_enemy(etype: String, spawn_pos: Vector3, stage_num: int, is_boss: bool) -> Dictionary:
	var hp_mult: float = 1.0 + float(stage_num - 1) * 0.34
	var target_h: float = 1.65
	var max_hp: float = 42.0 * hp_mult
	var spd: float = 7.4
	var hit_r: float = 0.85
	var contact_dmg: int = 1
	var coin_val: int = 4
	var attack_cd: float = 2.6

	match etype:
		"runner":
			target_h = 1.62
			max_hp = 36.0 * hp_mult
			spd = 9.2 + minf(2.5, float(stage_num) * 0.25)
			hit_r = 0.82
			contact_dmg = 1
			coin_val = 4
		"tank":
			target_h = 2.18
			max_hp = 128.0 * hp_mult
			spd = 5.2 + minf(1.5, float(stage_num) * 0.15)
			hit_r = 1.18
			contact_dmg = 3
			coin_val = 9
		"spitter":
			target_h = 1.78
			max_hp = 58.0 * hp_mult
			spd = 6.2
			hit_r = 0.90
			contact_dmg = 2
			coin_val = 7
			attack_cd = randf_range(1.8, 2.8)
		"juggernaut":
			target_h = 3.75
			max_hp = 920.0 * hp_mult
			spd = 4.2
			hit_r = 2.10
			contact_dmg = 5
			coin_val = 40
			attack_cd = 2.8
		"mech":
			target_h = 3.90
			max_hp = 1150.0 * hp_mult
			spd = 3.6
			hit_r = 2.25
			contact_dmg = 6
			coin_val = 50
			attack_cd = 2.2
		"overlord":
			target_h = 4.25
			max_hp = 1420.0 * hp_mult
			spd = 3.4
			hit_r = 2.40
			contact_dmg = 7
			coin_val = 65
			attack_cd = 2.4

	var root := Node3D.new()
	root.position = spawn_pos
	_enemies_root.add_child(root)

	var visual_wrap := Node3D.new()
	var vis_info: Dictionary = _instantiate_enemy_visual(etype, target_h)
	var vis: Node3D = vis_info["node"] as Node3D
	visual_wrap.add_child(vis)
	root.add_child(visual_wrap)

	# Floating 3D Health Bar (no shadow casting)
	var bar_w: float = 2.8 if is_boss else (1.35 if etype == "tank" else 0.98)
	var bar_h: float = 0.22 if is_boss else 0.12
	var bar_root := Node3D.new()
	bar_root.position = Vector3(0.0, target_h + 0.45, 0.0)
	root.add_child(bar_root)

	var bg_mi := MeshInstance3D.new()
	var bg_bm := BoxMesh.new()
	bg_bm.size = Vector3(bar_w + 0.06, bar_h + 0.04, 0.04)
	bg_mi.mesh = bg_bm
	bg_mi.material_override = _hp_bg_mat
	bg_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar_root.add_child(bg_mi)

	var fill_mi := MeshInstance3D.new()
	var fill_bm := BoxMesh.new()
	fill_bm.size = Vector3(bar_w, bar_h, 0.06)
	fill_mi.mesh = fill_bm
	fill_mi.material_override = _hp_boss_mat if is_boss else _hp_enemy_mat
	fill_mi.position = Vector3(0.0, 0.0, 0.02)
	fill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar_root.add_child(fill_mi)

	var entry: Dictionary = {
		"node": root,
		"visual": visual_wrap,
		"hp_fill": fill_mi,
		"bar_w": bar_w,
		"type": etype,
		"is_boss": is_boss,
		"has_anim": bool(vis_info["has_anim"]),
		"hp": max_hp,
		"max_hp": max_hp,
		"speed": spd,
		"hit_r": hit_r,
		"contact_dmg": contact_dmg,
		"coin_val": coin_val,
		"phase": randf_range(0.0, TAU),
		"hit_flash": 0.0,
		"attack_timer": attack_cd,
		"charge_timer": 0.0,
		"slam_cd": 0.0,
		"stage_num": stage_num
	}
	_enemies.append(entry)
	return entry

func try_hit_bullet(prev_pos: Vector3, next_pos: Vector3, dmg: float) -> bool:
	if _enemies.is_empty():
		return false

	var best_idx: int = -1
	var best_z: float = -9999.0
	var z_min: float = minf(prev_pos.z, next_pos.z)
	var z_max: float = maxf(prev_pos.z, next_pos.z)

	for i in range(_enemies.size()):
		var e: Dictionary = _enemies[i]
		var epos: Vector3 = (e["node"] as Node3D).position
		var hr: float = float(e["hit_r"])
		if epos.z >= z_min - hr and epos.z <= z_max + hr:
			if absf(epos.x - next_pos.x) <= hr + 0.22:
				if epos.z > best_z:
					best_z = epos.z
					best_idx = i

	if best_idx == -1:
		return false

	_damage_enemy(best_idx, dmg)
	return true

func _damage_enemy(idx: int, dmg: float) -> void:
	var e: Dictionary = _enemies[idx]
	e["hp"] = float(e["hp"]) - dmg
	e["hit_flash"] = 0.10

	var ratio: float = clampf(float(e["hp"]) / maxf(1.0, float(e["max_hp"])), 0.0, 1.0)
	var fill_mi: MeshInstance3D = e["hp_fill"] as MeshInstance3D
	var bw: float = float(e["bar_w"])
	fill_mi.scale.x = maxf(0.001, ratio)
	fill_mi.position.x = -(1.0 - ratio) * bw * 0.5

	if bool(e["is_boss"]):
		GameState.set_boss_state(true, GameState.boss_name, float(e["hp"]), float(e["max_hp"]))

	if float(e["hp"]) <= 0.0:
		_kill_enemy(idx)
	else:
		SoundManager.play_hit()

func _kill_enemy(idx: int) -> void:
	var e: Dictionary = _enemies[idx]
	var node: Node3D = e["node"] as Node3D
	var death_pos: Vector3 = node.position + Vector3(0.0, 1.1, 0.0)
	var is_boss: bool = bool(e["is_boss"])

	GameState.add_coins(int(e["coin_val"]))
	GameState.kills_in_stage += 1

	var burst_col: Color = Color(1.0, 0.45, 0.12) if is_boss else Color(0.32, 0.96, 0.36)
	_spawn_burst(death_pos, burst_col, 14 if is_boss else 6)

	node.queue_free()
	_enemies.remove_at(idx)

	if is_boss:
		SoundManager.play_boss_explode()
		if _world != null and _world.has_method("add_shake"):
			_world.add_shake(0.95)
		GameState.trigger_stage_clear()
	else:
		SoundManager.play_enemy_die()

func _process(delta: float) -> void:
	_anim_time += delta
	_update_bursts(delta)

	if not GameState.is_playing:
		return

	_update_enemies(delta)
	_update_projectiles(delta)

func _update_enemies(delta: float) -> void:
	var squad_pos: Vector3 = Vector3.ZERO
	var squad_r: float = 1.0
	if _squad != null:
		squad_pos = _squad.get_squad_center()
		squad_r = _squad.get_squad_radius()

	var i: int = _enemies.size() - 1
	while i >= 0:
		var e: Dictionary = _enemies[i]
		var node: Node3D = e["node"] as Node3D
		var vis: Node3D = e["visual"] as Node3D
		var etype: String = String(e["type"])
		var is_boss: bool = bool(e["is_boss"])
		var has_rig_anim: bool = bool(e["has_anim"])
		var spd: float = float(e["speed"])
		var phase: float = float(e["phase"])

		var flash: float = maxf(0.0, float(e["hit_flash"]) - delta)
		e["hit_flash"] = flash
		var punch: float = 1.0 + (flash * 1.35)
		vis.scale = Vector3(punch, 2.0 - punch, punch) if flash > 0.0 else Vector3.ONE

		var pos: Vector3 = node.position
		var move_z_spd: float = spd
		var step_freq: float = 11.0 if etype == "runner" else (5.5 if is_boss else 7.5)

		if etype == "runner":
			pos.x = clampf(pos.x + sin(_anim_time * 4.5 + phase) * 2.2 * delta, -LANE_HALF_X, LANE_HALF_X)
			var steer_to_p: float = clampf(squad_pos.x - pos.x, -1.5, 1.5)
			pos.x = clampf(pos.x + steer_to_p * 0.55 * delta, -LANE_HALF_X, LANE_HALF_X)
		elif etype == "spitter":
			if pos.z > -24.0 and pos.z < -6.0:
				move_z_spd = spd * 0.45
			e["attack_timer"] = float(e["attack_timer"]) - delta
			if float(e["attack_timer"]) <= 0.0 and pos.z > -38.0 and pos.z < -5.0:
				e["attack_timer"] = randf_range(2.4, 3.3)
				_spawn_projectile(pos + Vector3(0.0, 1.25, 0.8), squad_pos.x, 16.5, 1, "acid")
		elif etype == "juggernaut":
			e["attack_timer"] = float(e["attack_timer"]) - delta
			if float(e["attack_timer"]) <= 0.0 and pos.z < -6.0:
				e["attack_timer"] = 3.6
				e["charge_timer"] = 0.85
				SoundManager.play_boss_roar()
			if float(e["charge_timer"]) > 0.0:
				e["charge_timer"] = float(e["charge_timer"]) - delta
				move_z_spd = spd * 2.65
				pos.x = lerpf(pos.x, squad_pos.x, delta * 2.2)
			else:
				pos.x = lerpf(pos.x, squad_pos.x, delta * 0.85)
		elif etype == "mech":
			if pos.z > -22.0 and pos.z < -10.0:
				move_z_spd = spd * 0.42
			pos.x = clampf(sin(_anim_time * 1.4) * 2.8, -LANE_HALF_X + 1.0, LANE_HALF_X - 1.0)
			e["attack_timer"] = float(e["attack_timer"]) - delta
			if float(e["attack_timer"]) <= 0.0 and pos.z > -44.0:
				e["attack_timer"] = 2.15
				_spawn_projectile(pos + Vector3(0.75, 2.2, 1.2), squad_pos.x, 19.5, 2, "plasma")
				_spawn_projectile(pos + Vector3(-0.75, 2.2, 1.2), squad_pos.x + randf_range(-1.4, 1.4), 18.5, 2, "plasma")
		elif etype == "overlord":
			if pos.z > -24.0 and pos.z < -10.0:
				move_z_spd = spd * 0.38
			pos.x = clampf(lerpf(pos.x, squad_pos.x * 0.65, delta * 1.1), -LANE_HALF_X + 1.2, LANE_HALF_X - 1.2)
			e["attack_timer"] = float(e["attack_timer"]) - delta
			if float(e["attack_timer"]) <= 0.0 and pos.z > -46.0:
				e["attack_timer"] = 2.55
				for off_x in [-2.6, 0.0, 2.6]:
					_spawn_projectile(pos + Vector3(0.0, 2.4, 1.3), squad_pos.x + off_x, 18.0, 2, "void")
				if _enemies.size() < 12:
					var s_num: int = int(e["stage_num"])
					_spawn_enemy("runner", Vector3(clampf(pos.x - 2.2, -LANE_HALF_X, LANE_HALF_X), 0.0, pos.z + 1.5), s_num, false)
					_spawn_enemy("runner", Vector3(clampf(pos.x + 2.2, -LANE_HALF_X, LANE_HALF_X), 0.0, pos.z + 1.5), s_num, false)

		if is_boss and pos.z >= -1.8:
			pos.z = -1.8
			e["slam_cd"] = float(e["slam_cd"]) - delta
			if float(e["slam_cd"]) <= 0.0:
				e["slam_cd"] = 1.05
				GameState.damage_squad(int(e["contact_dmg"]))
				if _world != null and _world.has_method("add_shake"):
					_world.add_shake(0.55)
		else:
			pos.z += move_z_spd * delta

		if not has_rig_anim:
			# Grounded shambling/running stride (no floaty hopping)
			var w: float = sin(_anim_time * step_freq + phase)
			vis.position.y = absf(w) * (0.04 if is_boss else 0.055)
			vis.rotation.x = 0.09 # Lean forward toward player (+Z)
			vis.rotation.y = w * (0.10 if is_boss else 0.16)
			vis.rotation.z = cos(_anim_time * step_freq + phase) * (0.07 if is_boss else 0.11)

		node.position = pos

		if not is_boss:
			if pos.z >= -0.9 and pos.z <= 2.4:
				if absf(pos.x - squad_pos.x) <= squad_r + float(e["hit_r"]) * 0.65:
					GameState.damage_squad(int(e["contact_dmg"]))
					if _world != null and _world.has_method("add_shake"):
						_world.add_shake(0.28)
					_spawn_burst(pos + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.25, 0.20), 6)
					node.queue_free()
					_enemies.remove_at(i)
					i -= 1
					continue
			if pos.z > 5.5:
				node.queue_free()
				_enemies.remove_at(i)

		i -= 1

func _spawn_projectile(origin: Vector3, target_x: float, speed: float, dmg: int, kind: String) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _proj_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match kind:
		"plasma":
			mi.material_override = _plasma_mat
			mi.scale = Vector3.ONE * 1.25
		"void":
			mi.material_override = _void_mat
			mi.scale = Vector3.ONE * 1.35
		_:
			mi.material_override = _acid_mat
			mi.scale = Vector3.ONE * 0.95
	mi.position = origin
	_proj_root.add_child(mi)

	var target := Vector3(clampf(target_x, -LANE_HALF_X, LANE_HALF_X), 0.95, 0.0)
	var dir: Vector3 = (target - origin).normalized()
	_projectiles.append({
		"node": mi,
		"pos": origin,
		"vel": dir * speed,
		"dmg": dmg,
		"col": Color(0.4, 1.0, 0.25) if kind == "acid" else (Color(1.0, 0.55, 0.12) if kind == "plasma" else Color(0.76, 0.30, 1.0))
	})

func _update_projectiles(delta: float) -> void:
	var squad_pos: Vector3 = Vector3.ZERO
	var squad_r: float = 1.0
	if _squad != null:
		squad_pos = _squad.get_squad_center()
		squad_r = _squad.get_squad_radius()

	var i: int = _projectiles.size() - 1
	while i >= 0:
		var p: Dictionary = _projectiles[i]
		var pos: Vector3 = (p["pos"] as Vector3) + (p["vel"] as Vector3) * delta
		p["pos"] = pos
		var node: MeshInstance3D = p["node"] as MeshInstance3D
		node.position = pos

		var hit_squad: bool = absf(pos.z) < 1.05 and absf(pos.x - squad_pos.x) <= squad_r + 0.35
		if hit_squad:
			GameState.damage_squad(int(p["dmg"]))
			if _world != null and _world.has_method("add_shake"):
				_world.add_shake(0.32)
			_spawn_burst(pos, p["col"] as Color, 6)
			node.queue_free()
			_projectiles.remove_at(i)
		elif pos.z > 5.0 or pos.y < -1.0:
			node.queue_free()
			_projectiles.remove_at(i)
		i -= 1

func _spawn_burst(pos: Vector3, col: Color, count: int) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for _k in range(count):
		var mi := MeshInstance3D.new()
		mi.mesh = _fx_mesh
		mi.material_override = mat
		mi.position = pos
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fx_root.add_child(mi)
		var vel := Vector3(randf_range(-5.5, 5.5), randf_range(3.0, 7.5), randf_range(-4.5, 4.5))
		_bursts.append({"node": mi, "vel": vel, "life": randf_range(0.28, 0.48)})

func _update_bursts(delta: float) -> void:
	var i: int = _bursts.size() - 1
	while i >= 0:
		var fx: Dictionary = _bursts[i]
		var life: float = float(fx["life"]) - delta
		fx["life"] = life
		var node: Node3D = fx["node"] as Node3D
		if life <= 0.0:
			node.queue_free()
			_bursts.remove_at(i)
		else:
			var vel: Vector3 = fx["vel"] as Vector3
			vel.y -= 18.0 * delta
			fx["vel"] = vel
			node.position += vel * delta
			node.scale = Vector3.ONE * clampf(life * 2.4, 0.1, 1.0)
		i -= 1

func _load_all_models() -> void:
	for key in MODEL_PATHS.keys():
		var k: String = String(key)
		var path: String = String(MODEL_PATHS[k])
		if ResourceLoader.exists(path):
			var res: Resource = load(path)
			if res is PackedScene:
				_scenes[k] = res as PackedScene

func _instantiate_enemy_visual(etype: String, target_h: float) -> Dictionary:
	if _scenes.has(etype):
		var scene: PackedScene = _scenes[etype] as PackedScene
		var inst: Node = scene.instantiate()
		if inst is Node3D:
			var n3d: Node3D = inst as Node3D
			var wrap := Node3D.new()
			wrap.add_child(n3d)
			_normalize_model_to_height(n3d, target_h, ENEMY_MODEL_YAW_DEG)
			var played: bool = _try_play_glb_run_anim(n3d)
			return {"node": wrap, "has_anim": played}
	return {"node": _build_fallback_enemy(etype, target_h), "has_anim": false}

func _try_play_glb_run_anim(root_node: Node) -> bool:
	var ap: AnimationPlayer = _find_anim_player(root_node)
	if ap == null:
		return false
	var list: PackedStringArray = ap.get_animation_list()
	if list.is_empty():
		return false
	var chosen: String = ""
	for a_name in list:
		var low: String = a_name.to_lower()
		if low == "reset":
			continue
		if low.contains("run") or low.contains("walk") or low.contains("move"):
			chosen = a_name
			break
		if chosen == "":
			chosen = a_name
	if chosen == "":
		return false
	var anim: Animation = ap.get_animation(chosen)
	if anim != null:
		anim.loop_mode = Animation.LOOP_LINEAR
	ap.play(chosen)
	return true

func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for c in node.get_children():
		var found: AnimationPlayer = _find_anim_player(c)
		if found != null:
			return found
	return null

func _normalize_model_to_height(model: Node3D, target_h: float, yaw_deg: float) -> void:
	model.rotation_degrees.y = yaw_deg
	var bounds: AABB = _get_hierarchy_aabb(model, Transform3D.IDENTITY)
	if bounds.size.y > 0.01:
		var scale_f: float = target_h / bounds.size.y
		model.scale = Vector3.ONE * scale_f
		var center_x: float = (bounds.position.x + bounds.size.x * 0.5) * scale_f
		var center_z: float = (bounds.position.z + bounds.size.z * 0.5) * scale_f
		var bottom_y: float = bounds.position.y * scale_f
		model.position = Vector3(-center_x, -bottom_y, -center_z)

func _get_hierarchy_aabb(node: Node, parent_xf: Transform3D) -> AABB:
	var xf: Transform3D = parent_xf
	if node is Node3D:
		xf = parent_xf * (node as Node3D).transform
	var combined := AABB()
	var has_any: bool = false

	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			var local_aabb: AABB = mi.mesh.get_aabb()
			var world_aabb: AABB = _transform_aabb(local_aabb, xf)
			combined = world_aabb
			has_any = true

	for child in node.get_children():
		var child_aabb: AABB = _get_hierarchy_aabb(child, xf)
		if child_aabb.size != Vector3.ZERO:
			if not has_any:
				combined = child_aabb
				has_any = true
			else:
				combined = combined.merge(child_aabb)

	return combined if has_any else AABB()

func _transform_aabb(aabb: AABB, xf: Transform3D) -> AABB:
	var p: Vector3 = aabb.position
	var s: Vector3 = aabb.size
	var corners: Array[Vector3] = [
		xf * Vector3(p.x, p.y, p.z),
		xf * Vector3(p.x + s.x, p.y, p.z),
		xf * Vector3(p.x, p.y + s.y, p.z),
		xf * Vector3(p.x, p.y, p.z + s.z),
		xf * Vector3(p.x + s.x, p.y + s.y, p.z),
		xf * Vector3(p.x + s.x, p.y, p.z + s.z),
		xf * Vector3(p.x, p.y + s.y, p.z + s.z),
		xf * Vector3(p.x + s.x, p.y + s.y, p.z + s.z)
	]
	var min_v: Vector3 = corners[0]
	var max_v: Vector3 = corners[0]
	for c in corners:
		min_v = min_v.min(c)
		max_v = max_v.max(c)
	return AABB(min_v, max_v - min_v)

func _build_fallback_enemy(etype: String, h: float) -> Node3D:
	var root := Node3D.new()
	var col: Color = Color(0.24, 0.72, 0.28)
	match etype:
		"tank":
			col = Color(0.42, 0.46, 0.54)
		"spitter":
			col = Color(0.76, 0.88, 0.16)
		"juggernaut":
			col = Color(0.78, 0.16, 0.16)
		"mech":
			col = Color(0.88, 0.44, 0.12)
		"overlord":
			col = Color(0.54, 0.18, 0.82)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(h * 0.45, h, h * 0.35)
	mi.mesh = bm
	mi.material_override = m
	mi.position = Vector3(0.0, h * 0.5, 0.0)
	root.add_child(mi)
	return root

func _setup_shared_resources() -> void:
	_hp_bg_mat = StandardMaterial3D.new()
	_hp_bg_mat.albedo_color = Color(0.08, 0.09, 0.12)
	_hp_bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_hp_enemy_mat = StandardMaterial3D.new()
	_hp_enemy_mat.albedo_color = Color(0.96, 0.22, 0.20)
	_hp_enemy_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_hp_boss_mat = StandardMaterial3D.new()
	_hp_boss_mat.albedo_color = Color(1.0, 0.56, 0.12)
	_hp_boss_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_acid_mat = _unshaded_mat(Color(0.45, 1.0, 0.18))
	_plasma_mat = _unshaded_mat(Color(1.0, 0.52, 0.10))
	_void_mat = _unshaded_mat(Color(0.76, 0.26, 1.0))

	_proj_mesh = SphereMesh.new()
	_proj_mesh.radius = 0.28
	_proj_mesh.height = 0.56

	_fx_mesh = BoxMesh.new()
	_fx_mesh.size = Vector3(0.24, 0.24, 0.24)

func _unshaded_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
