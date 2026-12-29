extends Node3D

const SOLDIER_GLB_PATH: String = "res://assets/models/player_soldier.glb"
const LANE_CLAMP_X: float = 4.55
const BULLET_SPEED: float = 54.0
const BULLET_MAX_DIST_Z: float = -66.0
const SOLDIER_MODEL_YAW_DEG: float = 180.0

var squad_x: float = 0.0
var _target_x: float = 0.0
var _drag_touch_id: int = -1
var _mouse_dragging: bool = false

var _squad_root: Node3D
var _count_label: Label3D
var _soldiers: Array[Dictionary] = []
var _soldier_scene: PackedScene = null

var _bullets_root: Node3D
var _bullets: Array[Dictionary] = []
var _bullet_mesh: BoxMesh
var _bullet_mat: StandardMaterial3D
var _muzzle_mesh: SphereMesh
var _muzzle_mat: StandardMaterial3D

var _enemy_manager: Node = null
var _gate_manager: Node = null
var _world: Node = null
var _fire_timer: float = 0.0
var _anim_time: float = 0.0
var _muzzle_flash_timer: float = 0.0
var _recoil_kick: float = 0.0

func setup(enemy_mgr_ref: Node, gate_mgr_ref: Node, world_ref: Node) -> void:
	_enemy_manager = enemy_mgr_ref
	_gate_manager = gate_mgr_ref
	_world = world_ref

func _ready() -> void:
	_load_soldier_asset()
	_setup_bullet_resources()

	_squad_root = Node3D.new()
	_squad_root.name = "SquadRoot"
	add_child(_squad_root)

	_bullets_root = Node3D.new()
	_bullets_root.name = "BulletsRoot"
	add_child(_bullets_root)

	_count_label = Label3D.new()
	_count_label.text = "3"
	_count_label.font_size = 78
	_count_label.outline_size = 16
	_count_label.modulate = Color(0.25, 0.94, 1.0)
	_count_label.outline_modulate = Color(0.04, 0.06, 0.10)
	_count_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_count_label.position = Vector3(0.0, 2.70, 0.7)
	_squad_root.add_child(_count_label)

	GameState.squad_changed.connect(_on_squad_changed)
	reset_for_stage()

func reset_for_stage() -> void:
	squad_x = 0.0
	_target_x = 0.0
	_drag_touch_id = -1
	_mouse_dragging = false
	_fire_timer = 0.12
	_recoil_kick = 0.0
	_clear_bullets()
	_sync_visual_soldiers(GameState.squad_count)
	_squad_root.position = Vector3(0.0, 0.0, 0.0)
	_update_count_badge()

func get_squad_center() -> Vector3:
	return Vector3(squad_x, 0.8, 0.0)

func get_squad_radius() -> float:
	var vis_cnt: int = mini(GameState.squad_count, GameState.MAX_VISUAL_SQUAD)
	return clampf(0.55 + sqrt(float(vis_cnt)) * 0.36, 0.65, 2.35)

func _unhandled_input(event: InputEvent) -> void:
	if not GameState.is_playing:
		return
	var vp_w: float = maxf(320.0, get_viewport().get_visible_rect().size.x)
	var sensitivity: float = (LANE_CLAMP_X * 2.15) / vp_w

	if event is InputEventScreenTouch:
		var te: InputEventScreenTouch = event as InputEventScreenTouch
		if te.pressed and _drag_touch_id == -1:
			_drag_touch_id = te.index
		elif not te.pressed and te.index == _drag_touch_id:
			_drag_touch_id = -1
	elif event is InputEventScreenDrag:
		var de: InputEventScreenDrag = event as InputEventScreenDrag
		if de.index == _drag_touch_id or _drag_touch_id == -1:
			_drag_touch_id = de.index
			_target_x += de.relative.x * sensitivity
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_dragging = mb.pressed
	elif event is InputEventMouseMotion and _mouse_dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_target_x += mm.relative.x * sensitivity

func _process(delta: float) -> void:
	_anim_time += delta
	_update_bullets(delta)

	if not GameState.is_playing:
		return

	var kb_dir: float = Input.get_axis("ui_left", "ui_right")
	if absf(kb_dir) > 0.05:
		_target_x += kb_dir * 10.5 * delta

	var max_x: float = maxf(1.2, LANE_CLAMP_X - get_squad_radius() * 0.65)
	_target_x = clampf(_target_x, -max_x, max_x)
	var prev_x: float = squad_x
	squad_x = lerpf(squad_x, _target_x, clampf(delta * 16.0, 0.0, 1.0))
	var lean_x: float = clampf((squad_x - prev_x) / maxf(delta, 0.001) * 0.02, -0.22, 0.22)

	_squad_root.position.x = squad_x
	if _world != null and _world.has_method("set_follow_x"):
		_world.set_follow_x(squad_x)

	_animate_soldiers(delta, lean_x)
	_process_auto_fire(delta)

func _animate_soldiers(delta: float, lean_x: float) -> void:
	_muzzle_flash_timer = maxf(0.0, _muzzle_flash_timer - delta)
	_recoil_kick = lerpf(_recoil_kick, 0.0, clampf(delta * 18.0, 0.0, 1.0))
	var show_flash: bool = _muzzle_flash_timer > 0.0

	for s in _soldiers:
		var holder: Node3D = s["node"] as Node3D
		var target_pos: Vector3 = s["slot"] as Vector3
		var phase: float = float(s["phase"])
		var has_rig_anim: bool = bool(s["has_anim"])

		var cur_p: Vector3 = holder.position
		cur_p.x = lerpf(cur_p.x, target_pos.x, clampf(delta * 10.0, 0.0, 1.0))
		cur_p.z = lerpf(cur_p.z, target_pos.z, clampf(delta * 10.0, 0.0, 1.0))

		if has_rig_anim:
			cur_p.y = 0.0
			holder.rotation = Vector3(_recoil_kick, 0.0, -lean_x)
		else:
			# Grounded sprint stride (feet stay close to ground shadow, shoulders/hips twist)
			var step_wave: float = sin(_anim_time * 13.5 + phase)
			cur_p.y = absf(step_wave) * 0.045
			holder.rotation.x = -0.10 + _recoil_kick
			holder.rotation.y = step_wave * 0.14
			holder.rotation.z = -lean_x + cos(_anim_time * 13.5 + phase) * 0.09

		holder.position = cur_p

		var flash_node: MeshInstance3D = s["flash"] as MeshInstance3D
		if flash_node != null:
			flash_node.visible = show_flash and bool(s["is_shooter"])

func _process_auto_fire(delta: float) -> void:
	if GameState.squad_count <= 0 or _soldiers.is_empty():
		return
	_fire_timer -= delta
	if _fire_timer > 0.0:
		return

	_fire_timer = 1.0 / maxf(1.5, GameState.fire_rate)

	var visual_shots: int = clampi(_soldiers.size(), 1, 7)
	var total_volley_dmg: float = float(GameState.squad_count) * GameState.bullet_damage
	var dmg_per_bullet: float = total_volley_dmg / float(visual_shots)

	for s in _soldiers:
		s["is_shooter"] = false

	var step: float = float(_soldiers.size()) / float(visual_shots)
	for i in range(visual_shots):
		var s_idx: int = clampi(int(float(i) * step), 0, _soldiers.size() - 1)
		var s: Dictionary = _soldiers[s_idx]
		s["is_shooter"] = true
		var holder: Node3D = s["node"] as Node3D
		var spawn_pos: Vector3 = holder.global_position + Vector3(0.0, 1.08, -0.75)
		_spawn_bullet(spawn_pos, dmg_per_bullet)

	_muzzle_flash_timer = 0.045
	_recoil_kick = 0.09
	SoundManager.play_gun_shot(GameState.squad_count)

func _spawn_bullet(pos: Vector3, dmg: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _bullet_mesh
	mi.material_override = _bullet_mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bullets_root.add_child(mi)
	_bullets.append({"node": mi, "pos": pos, "dmg": dmg})

func _update_bullets(delta: float) -> void:
	var i: int = _bullets.size() - 1
	while i >= 0:
		var b: Dictionary = _bullets[i]
		var prev_pos: Vector3 = b["pos"] as Vector3
		var next_pos: Vector3 = prev_pos + Vector3(0.0, 0.0, -BULLET_SPEED * delta)
		b["pos"] = next_pos
		var node: MeshInstance3D = b["node"] as MeshInstance3D
		node.position = next_pos

		var hit: bool = false
		if _enemy_manager != null and _enemy_manager.has_method("try_hit_bullet"):
			hit = _enemy_manager.try_hit_bullet(prev_pos, next_pos, float(b["dmg"]))
		if not hit and _gate_manager != null and _gate_manager.has_method("try_hit_bullet"):
			hit = _gate_manager.try_hit_bullet(prev_pos, next_pos, float(b["dmg"]))

		if hit or next_pos.z < BULLET_MAX_DIST_Z:
			node.queue_free()
			_bullets.remove_at(i)
		i -= 1

func _clear_bullets() -> void:
	for b in _bullets:
		var n: Node = b["node"] as Node
		if is_instance_valid(n):
			n.queue_free()
	_bullets.clear()

func _on_squad_changed(new_count: int, _delta_val: int) -> void:
	_sync_visual_soldiers(new_count)
	_update_count_badge()

func _update_count_badge() -> void:
	if _count_label != null:
		_count_label.text = "%d" % GameState.squad_count
		_count_label.visible = GameState.squad_count > 0

func _sync_visual_soldiers(logical_count: int) -> void:
	var desired: int = clampi(logical_count, 0, GameState.MAX_VISUAL_SQUAD)

	while _soldiers.size() < desired:
		var idx: int = _soldiers.size()
		var holder := Node3D.new()
		var vis_info: Dictionary = _instantiate_soldier_visual()
		var visual: Node3D = vis_info["node"] as Node3D
		holder.add_child(visual)

		var flash := MeshInstance3D.new()
		flash.mesh = _muzzle_mesh
		flash.material_override = _muzzle_mat
		flash.position = Vector3(0.18, 1.05, -0.78)
		flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flash.visible = false
		holder.add_child(flash)

		var slot: Vector3 = _compute_formation_slot(idx)
		holder.position = slot
		_squad_root.add_child(holder)

		_soldiers.append({
			"node": holder,
			"flash": flash,
			"slot": slot,
			"phase": randf_range(0.0, TAU),
			"is_shooter": false,
			"has_anim": bool(vis_info["has_anim"])
		})

	while _soldiers.size() > desired:
		var last: Dictionary = _soldiers.pop_back()
		var n: Node = last["node"] as Node
		if is_instance_valid(n):
			n.queue_free()

	for i in range(_soldiers.size()):
		_soldiers[i]["slot"] = _compute_formation_slot(i)

func _compute_formation_slot(index: int) -> Vector3:
	if index == 0:
		return Vector3.ZERO
	var golden_angle: float = 2.399963
	var r: float = 0.62 * sqrt(float(index))
	var theta: float = float(index) * golden_angle
	return Vector3(cos(theta) * r * 1.12, 0.0, sin(theta) * r * 0.92)

func _load_soldier_asset() -> void:
	if ResourceLoader.exists(SOLDIER_GLB_PATH):
		var res: Resource = load(SOLDIER_GLB_PATH)
		if res is PackedScene:
			_soldier_scene = res as PackedScene

func _instantiate_soldier_visual() -> Dictionary:
	if _soldier_scene != null:
		var inst: Node = _soldier_scene.instantiate()
		if inst is Node3D:
			var n3d: Node3D = inst as Node3D
			var wrap := Node3D.new()
			wrap.add_child(n3d)
			_normalize_model_to_height(n3d, 1.65, SOLDIER_MODEL_YAW_DEG)
			var played: bool = _try_play_glb_run_anim(n3d)
			return {"node": wrap, "has_anim": played}

	return {"node": _build_fallback_soldier(), "has_anim": false}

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
		if low.contains("run") or low.contains("walk") or low.contains("sprint"):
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

func _build_fallback_soldier() -> Node3D:
	var root := Node3D.new()
	var blue := StandardMaterial3D.new()
	blue.albedo_color = Color(0.14, 0.46, 0.92)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.14, 0.18)

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.48, 0.88, 0.34)
	body.mesh = bm
	body.material_override = blue
	body.position = Vector3(0.0, 0.85, 0.0)
	root.add_child(body)

	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.20
	head.mesh = sm
	head.material_override = blue
	head.position = Vector3(0.0, 1.46, 0.0)
	root.add_child(head)

	var gun := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.12, 0.14, 0.72)
	gun.mesh = gm
	gun.material_override = dark
	gun.position = Vector3(0.20, 1.02, -0.45)
	root.add_child(gun)
	return root

func _setup_bullet_resources() -> void:
	_bullet_mesh = BoxMesh.new()
	_bullet_mesh.size = Vector3(0.10, 0.10, 0.95)

	_bullet_mat = StandardMaterial3D.new()
	_bullet_mat.albedo_color = Color(1.0, 0.82, 0.18)
	_bullet_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_muzzle_mesh = SphereMesh.new()
	_muzzle_mesh.radius = 0.14
	_muzzle_mesh.height = 0.28

	_muzzle_mat = StandardMaterial3D.new()
	_muzzle_mat.albedo_color = Color(1.0, 0.92, 0.45)
	_muzzle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
