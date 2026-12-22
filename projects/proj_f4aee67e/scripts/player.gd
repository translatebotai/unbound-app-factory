class_name SolarGuardianPlayer
extends CharacterBody3D

## Articulated multi-part 3D humanoid warrior ("Solar Guardian")
## Built from hierarchical Node3D joints with procedural skeletal-style
## running animation, flowing segmented golden cape, jump/dive poses,
## lane-tilt banking, shield dome, magnet aura, neon foot trail, and
## direct multi-touch swipe gesture input.

signal lane_changed(new_lane: int)
signal jumped()
signal landed()
signal powerup_requested()

const LANE_WIDTH: float = 2.6
const GRAVITY: float = 38.0
const JUMP_VELOCITY: float = 14.2
const FAST_FALL_SPEED: float = -24.0
const SWIPE_THRESHOLD: float = 44.0

var target_lane: int = 0 # -1 Left, 0 Center, +1 Right
var current_speed: float = 20.0
var is_running: bool = true
var is_dead: bool = false
var is_demo_mode: bool = true

var shield_active: bool = false
var magnet_active: bool = false

# Responsive feel helpers
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_on_floor: bool = true
var _run_cycle: float = 0.0
var _bank_angle: float = 0.0
var _squash: Vector3 = Vector3.ONE
var _death_time: float = 0.0

# Touch / swipe tracking
var _touch_active: bool = false
var _touch_index: int = -1
var _touch_start: Vector2 = Vector2.ZERO
var _touch_swiped: bool = false

# Hierarchical joint references
var _visual_root: Node3D
var _pelvis: Node3D
var _torso: Node3D
var _head: Node3D
var _l_shoulder: Node3D
var _l_elbow: Node3D
var _r_shoulder: Node3D
var _r_elbow: Node3D
var _l_hip: Node3D
var _l_knee: Node3D
var _r_hip: Node3D
var _r_knee: Node3D
var _cape_segments: Array[Node3D] = []
var _shield_dome: Node3D
var _shield_ring: MeshInstance3D
var _magnet_aura: Node3D
var _foot_particles: GPUParticles3D
var _solar_core_mesh: MeshInstance3D


func _ready() -> void:
	_setup_collision()
	_build_solar_guardian_rig()
	_build_powerup_visuals()
	_build_foot_trail()
	position = Vector3(0.0, 0.05, 0.0)


func _setup_collision() -> void:
	var has_col: bool = false
	for c: Node in get_children():
		if c is CollisionShape3D:
			has_col = true
			break
	if not has_col:
		var col: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(0.86, 1.85, 0.65)
		col.shape = box
		col.position = Vector3(0.0, 0.925, 0.0)
		add_child(col)


func _make_mesh_part(parent: Node3D, mesh: Mesh, mat_key: String, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = AureusMaterials.get_mat(mat_key)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _build_solar_guardian_rig() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	# Pelvis & waist belt armor (origin at hip height ~0.96m)
	_pelvis = Node3D.new()
	_pelvis.position = Vector3(0.0, 0.96, 0.0)
	_visual_root.add_child(_pelvis)

	var belt_mesh: CylinderMesh = CylinderMesh.new()
	belt_mesh.top_radius = 0.25
	belt_mesh.bottom_radius = 0.23
	belt_mesh.height = 0.16
	belt_mesh.radial_segments = 10
	_make_mesh_part(_pelvis, belt_mesh, "armor_dark", Vector3(0.0, 0.04, 0.0))

	var belt_gold: TorusMesh = TorusMesh.new()
	belt_gold.inner_radius = 0.20
	belt_gold.outer_radius = 0.265
	_make_mesh_part(_pelvis, belt_gold, "gold_metal", Vector3(0.0, 0.07, 0.0))

	# Front & side tasset armored waist flaps
	var flap: PrismMesh = PrismMesh.new()
	flap.size = Vector3(0.24, 0.30, 0.05)
	_make_mesh_part(_pelvis, flap, "armor_dark", Vector3(0.0, -0.10, -0.22), Vector3(14.0, 0.0, 180.0))
	_make_mesh_part(_pelvis, flap, "gold_metal", Vector3(0.0, -0.07, -0.235), Vector3(14.0, 0.0, 180.0), Vector3(0.72, 0.72, 0.72))
	_make_mesh_part(_pelvis, flap, "armor_dark", Vector3(-0.22, -0.08, 0.0), Vector3(0.0, 90.0, 168.0))
	_make_mesh_part(_pelvis, flap, "armor_dark", Vector3(0.22, -0.08, 0.0), Vector3(0.0, -90.0, 168.0))

	# Torso (chestplate + solar core + collar + jetpack spine fins)
	_torso = Node3D.new()
	_torso.position = Vector3(0.0, 0.12, 0.0)
	_pelvis.add_child(_torso)

	var chest_core: BoxMesh = BoxMesh.new()
	chest_core.size = Vector3(0.48, 0.44, 0.30)
	_make_mesh_part(_torso, chest_core, "armor_dark", Vector3(0.0, 0.24, 0.0))

	var chest_plate: PrismMesh = PrismMesh.new()
	chest_plate.size = Vector3(0.52, 0.36, 0.16)
	_make_mesh_part(_torso, chest_plate, "gold_metal", Vector3(0.0, 0.28, -0.14), Vector3(-12.0, 0.0, 180.0))

	var collar_ring: TorusMesh = TorusMesh.new()
	collar_ring.inner_radius = 0.14
	collar_ring.outer_radius = 0.22
	_make_mesh_part(_torso, collar_ring, "gold_metal", Vector3(0.0, 0.48, 0.0), Vector3(10.0, 0.0, 0.0))

	# Glowing Solar Core emblem on sternum
	var core_ring: TorusMesh = TorusMesh.new()
	core_ring.inner_radius = 0.065
	core_ring.outer_radius = 0.095
	_make_mesh_part(_torso, core_ring, "gold_metal", Vector3(0.0, 0.30, -0.195), Vector3(90.0, 0.0, 0.0))

	var core_gem: SphereMesh = SphereMesh.new()
	core_gem.radius = 0.068
	core_gem.height = 0.136
	core_gem.radial_segments = 12
	core_gem.rings = 8
	_solar_core_mesh = _make_mesh_part(_torso, core_gem, "visor_cyan", Vector3(0.0, 0.30, -0.195))

	# Back spine thruster housing + golden winglet fins
	var pack_box: BoxMesh = BoxMesh.new()
	pack_box.size = Vector3(0.32, 0.36, 0.16)
	_make_mesh_part(_torso, pack_box, "armor_dark", Vector3(0.0, 0.28, 0.18))

	var fin_mesh: PrismMesh = PrismMesh.new()
	fin_mesh.size = Vector3(0.06, 0.34, 0.18)
	_make_mesh_part(_torso, fin_mesh, "gold_metal", Vector3(-0.14, 0.36, 0.24), Vector3(-24.0, 0.0, 14.0))
	_make_mesh_part(_torso, fin_mesh, "gold_metal", Vector3(0.14, 0.36, 0.24), Vector3(-24.0, 0.0, -14.0))

	var vent_cyl: CylinderMesh = CylinderMesh.new()
	vent_cyl.top_radius = 0.045
	vent_cyl.bottom_radius = 0.065
	vent_cyl.height = 0.12
	vent_cyl.radial_segments = 8
	_make_mesh_part(_torso, vent_cyl, "visor_cyan", Vector3(-0.09, 0.14, 0.23), Vector3(24.0, 0.0, 0.0))
	_make_mesh_part(_torso, vent_cyl, "visor_cyan", Vector3(0.09, 0.14, 0.23), Vector3(24.0, 0.0, 0.0))

	# Articulated Head & Cyber-Solar Helmet with glowing cyan visor
	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.54, 0.0)
	_torso.add_child(_head)

	var neck_cyl: CylinderMesh = CylinderMesh.new()
	neck_cyl.top_radius = 0.085
	neck_cyl.bottom_radius = 0.095
	neck_cyl.height = 0.12
	_make_mesh_part(_head, neck_cyl, "armor_dark", Vector3(0.0, 0.02, 0.0))

	var helm_dome: SphereMesh = SphereMesh.new()
	helm_dome.radius = 0.18
	helm_dome.height = 0.36
	helm_dome.radial_segments = 14
	helm_dome.rings = 10
	_make_mesh_part(_head, helm_dome, "armor_dark", Vector3(0.0, 0.18, 0.0))

	var helm_brow: BoxMesh = BoxMesh.new()
	helm_brow.size = Vector3(0.32, 0.11, 0.24)
	_make_mesh_part(_head, helm_brow, "gold_metal", Vector3(0.0, 0.23, -0.05))

	var visor_mesh: BoxMesh = BoxMesh.new()
	visor_mesh.size = Vector3(0.27, 0.085, 0.14)
	_make_mesh_part(_head, visor_mesh, "visor_cyan", Vector3(0.0, 0.17, -0.115))

	var cheek_mesh: PrismMesh = PrismMesh.new()
	cheek_mesh.size = Vector3(0.07, 0.16, 0.16)
	_make_mesh_part(_head, cheek_mesh, "gold_metal", Vector3(-0.155, 0.13, -0.04), Vector3(12.0, 0.0, 12.0))
	_make_mesh_part(_head, cheek_mesh, "gold_metal", Vector3(0.155, 0.13, -0.04), Vector3(12.0, 0.0, -12.0))

	var crest_mesh: PrismMesh = PrismMesh.new()
	crest_mesh.size = Vector3(0.05, 0.22, 0.32)
	_make_mesh_part(_head, crest_mesh, "gold_metal", Vector3(0.0, 0.36, 0.03), Vector3(-18.0, 0.0, 0.0))

	var crest_trim: BoxMesh = BoxMesh.new()
	crest_trim.size = Vector3(0.03, 0.06, 0.28)
	_make_mesh_part(_head, crest_trim, "visor_cyan", Vector3(0.0, 0.38, 0.04), Vector3(-18.0, 0.0, 0.0))

	# Articulated Left & Right Arms (Shoulder Pauldron -> Upper Arm -> Elbow -> Gauntlet -> Energy Blade)
	_l_shoulder = Node3D.new()
	_l_shoulder.position = Vector3(-0.33, 0.40, 0.0)
	_torso.add_child(_l_shoulder)
	_l_elbow = _build_arm_chain(_l_shoulder, -1.0)

	_r_shoulder = Node3D.new()
	_r_shoulder.position = Vector3(0.33, 0.40, 0.0)
	_torso.add_child(_r_shoulder)
	_r_elbow = _build_arm_chain(_r_shoulder, 1.0)

	# Articulated Left & Right Legs (Hip -> Thigh -> Knee -> Shin Greave -> Armored Boot)
	_l_hip = Node3D.new()
	_l_hip.position = Vector3(-0.15, -0.04, 0.0)
	_pelvis.add_child(_l_hip)
	_l_knee = _build_leg_chain(_l_hip)

	_r_hip = Node3D.new()
	_r_hip.position = Vector3(0.15, -0.04, 0.0)
	_pelvis.add_child(_r_hip)
	_r_knee = _build_leg_chain(_r_hip)

	# Segmented flowing golden cape
	_build_cape()


func _build_arm_chain(shoulder: Node3D, side: float) -> Node3D:
	var pauldron: PrismMesh = PrismMesh.new()
	pauldron.size = Vector3(0.24, 0.16, 0.24)
	_make_mesh_part(shoulder, pauldron, "gold_metal", Vector3(side * 0.04, 0.04, 0.0), Vector3(0.0, 0.0, -side * 16.0))

	var pauldron_trim: BoxMesh = BoxMesh.new()
	pauldron_trim.size = Vector3(0.18, 0.05, 0.18)
	_make_mesh_part(shoulder, pauldron_trim, "armor_dark", Vector3(side * 0.02, 0.0, 0.0))

	var upper_arm: CylinderMesh = CylinderMesh.new()
	upper_arm.top_radius = 0.072
	upper_arm.bottom_radius = 0.062
	upper_arm.height = 0.28
	upper_arm.radial_segments = 10
	_make_mesh_part(shoulder, upper_arm, "armor_dark", Vector3(side * 0.03, -0.14, 0.0))

	var elbow: Node3D = Node3D.new()
	elbow.position = Vector3(side * 0.03, -0.28, 0.0)
	shoulder.add_child(elbow)

	var elbow_joint: SphereMesh = SphereMesh.new()
	elbow_joint.radius = 0.068
	elbow_joint.height = 0.136
	_make_mesh_part(elbow, elbow_joint, "gold_metal")

	var forearm: CylinderMesh = CylinderMesh.new()
	forearm.top_radius = 0.065
	forearm.bottom_radius = 0.055
	forearm.height = 0.26
	forearm.radial_segments = 10
	_make_mesh_part(elbow, forearm, "armor_silver", Vector3(0.0, -0.14, 0.0))

	var gauntlet_cuff: BoxMesh = BoxMesh.new()
	gauntlet_cuff.size = Vector3(0.11, 0.16, 0.13)
	_make_mesh_part(elbow, gauntlet_cuff, "gold_metal", Vector3(side * 0.01, -0.18, 0.0))

	var energy_blade: BoxMesh = BoxMesh.new()
	energy_blade.size = Vector3(0.02, 0.05, 0.24)
	_make_mesh_part(elbow, energy_blade, "visor_cyan", Vector3(side * 0.065, -0.18, -0.05))

	var fist: SphereMesh = SphereMesh.new()
	fist.radius = 0.062
	fist.height = 0.124
	_make_mesh_part(elbow, fist, "armor_dark", Vector3(0.0, -0.29, 0.0))

	return elbow


func _build_leg_chain(hip: Node3D) -> Node3D:
	var hip_joint: SphereMesh = SphereMesh.new()
	hip_joint.radius = 0.095
	hip_joint.height = 0.19
	_make_mesh_part(hip, hip_joint, "armor_dark")

	var thigh: CylinderMesh = CylinderMesh.new()
	thigh.top_radius = 0.105
	thigh.bottom_radius = 0.082
	thigh.height = 0.42
	thigh.radial_segments = 10
	_make_mesh_part(hip, thigh, "armor_dark", Vector3(0.0, -0.21, 0.0))

	var thigh_plate: BoxMesh = BoxMesh.new()
	thigh_plate.size = Vector3(0.14, 0.26, 0.06)
	_make_mesh_part(hip, thigh_plate, "gold_metal", Vector3(0.0, -0.20, -0.095))

	var knee: Node3D = Node3D.new()
	knee.position = Vector3(0.0, -0.44, 0.0)
	hip.add_child(knee)

	var knee_guard: PrismMesh = PrismMesh.new()
	knee_guard.size = Vector3(0.14, 0.14, 0.12)
	_make_mesh_part(knee, knee_guard, "gold_metal", Vector3(0.0, 0.02, -0.08), Vector3(-20.0, 0.0, 0.0))

	var shin: CylinderMesh = CylinderMesh.new()
	shin.top_radius = 0.084
	shin.bottom_radius = 0.068
	shin.height = 0.42
	shin.radial_segments = 10
	_make_mesh_part(knee, shin, "armor_silver", Vector3(0.0, -0.21, 0.0))

	var greave: BoxMesh = BoxMesh.new()
	greave.size = Vector3(0.12, 0.30, 0.06)
	_make_mesh_part(knee, greave, "armor_dark", Vector3(0.0, -0.21, -0.075))

	var boot_sole: BoxMesh = BoxMesh.new()
	boot_sole.size = Vector3(0.15, 0.10, 0.28)
	_make_mesh_part(knee, boot_sole, "armor_dark", Vector3(0.0, -0.44, -0.06))

	var boot_toe: PrismMesh = PrismMesh.new()
	boot_toe.size = Vector3(0.14, 0.08, 0.14)
	_make_mesh_part(knee, boot_toe, "gold_metal", Vector3(0.0, -0.43, -0.17), Vector3(-75.0, 0.0, 0.0))

	return knee


func _build_cape() -> void:
	_cape_segments.clear()
	var parent_node: Node3D = _torso
	var anchor_pos: Vector3 = Vector3(0.0, 0.46, 0.17)
	var widths: Array[float] = [0.46, 0.54, 0.62, 0.68]

	for i: int in range(4):
		var seg_pivot: Node3D = Node3D.new()
		seg_pivot.position = anchor_pos if i == 0 else Vector3(0.0, -0.26, 0.0)
		parent_node.add_child(seg_pivot)

		var seg_mesh: BoxMesh = BoxMesh.new()
		seg_mesh.size = Vector3(widths[i], 0.28, 0.025)
		_make_mesh_part(seg_pivot, seg_mesh, "cape_gold", Vector3(0.0, -0.13, 0.0))

		if i == 3:
			var hem_trim: BoxMesh = BoxMesh.new()
			hem_trim.size = Vector3(widths[i] + 0.04, 0.05, 0.03)
			_make_mesh_part(seg_pivot, hem_trim, "visor_cyan", Vector3(0.0, -0.26, 0.0))

		_cape_segments.append(seg_pivot)
		parent_node = seg_pivot


func _build_powerup_visuals() -> void:
	_shield_dome = Node3D.new()
	_shield_dome.position = Vector3(0.0, 1.05, 0.0)
	_shield_dome.visible = false
	add_child(_shield_dome)

	var dome_mesh: SphereMesh = SphereMesh.new()
	dome_mesh.radius = 1.25
	dome_mesh.height = 2.5
	dome_mesh.radial_segments = 18
	dome_mesh.rings = 12
	var dome_mi: MeshInstance3D = MeshInstance3D.new()
	dome_mi.mesh = dome_mesh
	dome_mi.material_override = AureusMaterials.get_mat("shield_aura")
	dome_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_dome.add_child(dome_mi)

	var ring_mesh: TorusMesh = TorusMesh.new()
	ring_mesh.inner_radius = 1.20
	ring_mesh.outer_radius = 1.28
	_shield_ring = MeshInstance3D.new()
	_shield_ring.mesh = ring_mesh
	_shield_ring.material_override = AureusMaterials.get_mat("visor_cyan")
	_shield_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_dome.add_child(_shield_ring)

	_magnet_aura = Node3D.new()
	_magnet_aura.position = Vector3(0.0, 1.05, 0.0)
	_magnet_aura.visible = false
	add_child(_magnet_aura)

	var mag_ring: TorusMesh = TorusMesh.new()
	mag_ring.inner_radius = 1.05
	mag_ring.outer_radius = 1.12
	for idx: int in range(2):
		var mr: MeshInstance3D = MeshInstance3D.new()
		mr.mesh = mag_ring
		mr.material_override = AureusMaterials.get_mat("gold_glow")
		mr.rotation_degrees = Vector3(35.0 if idx == 0 else -35.0, 0.0, 25.0 if idx == 0 else -25.0)
		mr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_magnet_aura.add_child(mr)


func _build_foot_trail() -> void:
	_foot_particles = GPUParticles3D.new()
	_foot_particles.position = Vector3(0.0, 0.08, 0.25)
	_foot_particles.amount = 28
	_foot_particles.lifetime = 0.45
	_foot_particles.explosiveness = 0.0
	_foot_particles.emitting = true

	var pmat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(0.28, 0.04, 0.18)
	pmat.direction = Vector3(0.0, 0.35, 1.0)
	pmat.spread = 22.0
	pmat.initial_velocity_min = 2.0
	pmat.initial_velocity_max = 4.8
	pmat.gravity = Vector3(0.0, 1.2, 0.0)
	pmat.scale_min = 0.4
	pmat.scale_max = 1.0
	pmat.color = Color(1.0, 0.78, 0.22, 0.85)
	_foot_particles.process_material = pmat

	var spark: BoxMesh = BoxMesh.new()
	spark.size = Vector3(0.08, 0.08, 0.14)
	spark.material = AureusMaterials.get_mat("gold_glow")
	_foot_particles.draw_pass_1 = spark
	add_child(_foot_particles)


func _input(event: InputEvent) -> void:
	if is_dead or is_demo_mode or not is_running:
		return

	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			if not _touch_active:
				_touch_active = true
				_touch_index = touch.index
				_touch_start = touch.position
				_touch_swiped = false
		else:
			if _touch_active and touch.index == _touch_index:
				_touch_active = false
				_touch_index = -1
				_touch_swiped = false

	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if _touch_active and drag.index == _touch_index and not _touch_swiped:
			var delta_vec: Vector2 = drag.position - _touch_start
			if delta_vec.length() >= SWIPE_THRESHOLD:
				_touch_swiped = true
				if absf(delta_vec.x) > absf(delta_vec.y):
					if delta_vec.x < 0.0:
						move_left()
					else:
						move_right()
				else:
					if delta_vec.y < 0.0:
						jump()
					else:
						fast_fall()

	elif event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.keycode == KEY_LEFT or key_ev.keycode == KEY_A:
				move_left()
			elif key_ev.keycode == KEY_RIGHT or key_ev.keycode == KEY_D:
				move_right()
			elif key_ev.keycode == KEY_UP or key_ev.keycode == KEY_W or key_ev.keycode == KEY_SPACE:
				jump()
			elif key_ev.keycode == KEY_DOWN or key_ev.keycode == KEY_S:
				fast_fall()
			elif key_ev.keycode == KEY_E or key_ev.keycode == KEY_SHIFT:
				powerup_requested.emit()


func move_left() -> void:
	shift_lane(-1)


func move_right() -> void:
	shift_lane(1)


func shift_lane(delta_lane: int) -> void:
	if is_dead or not is_running:
		return
	var next_lane: int = clampi(target_lane + delta_lane, -1, 1)
	if next_lane != target_lane:
		target_lane = next_lane
		lane_changed.emit(target_lane)


func jump() -> void:
	if is_dead or not is_running:
		return
	_jump_buffer_timer = 0.14


func fast_fall() -> void:
	if is_dead or not is_running:
		return
	if not is_on_floor():
		velocity.y = minf(velocity.y, FAST_FALL_SPEED)


func set_shield(active: bool) -> void:
	shield_active = active
	if _shield_dome != null:
		_shield_dome.visible = active


func set_magnet(active: bool) -> void:
	magnet_active = active
	if _magnet_aura != null:
		_magnet_aura.visible = active


func die() -> void:
	trigger_death()


func trigger_death() -> void:
	if is_dead:
		return
	is_dead = true
	is_running = false
	_death_time = 0.0
	velocity = Vector3(0.