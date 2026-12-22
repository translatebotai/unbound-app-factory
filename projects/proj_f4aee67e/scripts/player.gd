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

const LANE_WIDTH := 2.6
const GRAVITY := 38.0
const JUMP_VELOCITY := 14.2
const FAST_FALL_SPEED := -24.0
const SWIPE_THRESHOLD := 44.0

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
	var has_col := false
	for c in get_children():
		if c is CollisionShape3D:
			has_col = true
			break
	if not has_col:
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.86, 1.85, 0.65)
		col.shape = box
		col.position = Vector3(0.0, 0.925, 0.0)
		add_child(col)


func _make_mesh_part(parent: Node3D, mesh: Mesh, mat_key: String, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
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

	# Pelvis & waist belt armor (origin at hip height ~0.95m)
	_pelvis = Node3D.new()
	_pelvis.position = Vector3(0.0, 0.96, 0.0)
	_visual_root.add_child(_pelvis)

	var belt_mesh := CylinderMesh.new()
	belt_mesh.top_radius = 0.25
	belt_mesh.bottom_radius = 0.23
	belt_mesh.height = 0.16
	belt_mesh.radial_segments = 10
	_make_mesh_part(_pelvis, belt_mesh, "armor_dark", Vector3(0, 0.04, 0))

	var belt_gold := TorusMesh.new()
	belt_gold.inner_radius = 0.20
	belt_gold.outer_radius = 0.265
	_make_mesh_part(_pelvis, belt_gold, "gold_metal", Vector3(0, 0.07, 0))

	# Front & back tasset armored waist flaps
	var flap := PrismMesh.new()
	flap.size = Vector3(0.24, 0.30, 0.05)
	_make_mesh_part(_pelvis, flap, "armor_dark", Vector3(0, -0.10, -0.22), Vector3(14, 0, 180))
	_make_mesh_part(_pelvis, flap, "gold_metal", Vector3(0, -0.07, -0.235), Vector3(14, 0, 180), Vector3(0.72, 0.72, 0.72))
	_make_mesh_part(_pelvis, flap, "armor_dark", Vector3(-0.22, -0.08, 0.0), Vector3(0, 90, 168))
	_make_mesh_part(_pelvis, flap, "armor_dark", Vector3(0.22, -0.08, 0.0), Vector3(0, -90, 168))

	# Torso (chestplate + solar core + collar + jetpack spine fins)
	_torso = Node3D.new()
	_torso.position = Vector3(0.0, 0.12, 0.0)
	_pelvis.add_child(_torso)

	var chest_core := BoxMesh.new()
	chest_core.size = Vector3(0.54, 0.56, 0.34)
	_make_mesh_part(_torso, chest_core, "armor_dark", Vector3(0, 0.30, 0))

	# Tapered V-shaped sculpted chest plates
	var abs_mesh := BoxMesh.new()
	abs_mesh.size = Vector3(0.36, 0.26, 0.30)
	_make_mesh_part(_torso, abs_mesh, "armor_titanium", Vector3(0, 0.06, 0.01))

	var chevron := BoxMesh.new()
	chevron.size = Vector3(0.30, 0.08, 0.09)
	_make_mesh_part(_torso, chevron, "gold_metal", Vector3(-0.14, 0.36, -0.17), Vector3(0, 10, -28))
	_make_mesh_part(_torso, chevron, "gold_metal", Vector3(0.14, 0.36, -0.17), Vector3(0, -10, 28))
	_make_mesh_part(_torso, chevron, "gold_metal", Vector3(-0.14, 0.24, -0.16), Vector3(0, 8, -28), Vector3(0.8, 0.85, 1))
	_make_mesh_part(_torso, chevron, "gold_metal", Vector3(0.14, 0.24, -0.16), Vector3(0, -8, 28), Vector3(0.8, 0.85, 1))

	# Back solar reactor core (highly visible from 3rd-person chase camera!)
	var pack_mesh := CylinderMesh.new()
	pack_mesh.top_radius = 0.20
	pack_mesh.bottom_radius = 0.16
	pack_mesh.height = 0.38
	pack_mesh.radial_segments = 8
	_make_mesh_part(_torso, pack_mesh, "armor_dark", Vector3(0, 0.34, 0.18), Vector3(6, 0, 0))

	var back_ring := TorusMesh.new()
	back_ring.inner_radius = 0.09
	back_ring.outer_radius = 0.145
	_make_mesh_part(_torso, back_ring, "gold_metal", Vector3(0, 0.35, 0.27), Vector3(90, 0, 0))

	var core_orb := SphereMesh.new()
	core_orb.radius = 0.085
	core_orb.height = 0.17
	_solar_core_mesh = _make_mesh_part(_torso, core_orb, "visor_cyan", Vector3(0, 0.35, 0.27))

	# Front chest solar gem
	_make_mesh_part(_torso, core_orb, "visor_cyan", Vector3(0, 0.34, -0.19), Vector3.ZERO, Vector3(0.75, 0.75, 0.4))

	# Gold sculpted collar
	var collar := TorusMesh.new()
	collar.inner_radius = 0.14
	collar.outer_radius = 0.22
	_make_mesh_part(_torso, collar, "gold_metal", Vector3(0, 0.59, 0.0), Vector3(12, 0, 0))

	# Angled back shoulder stabilizer fins
	var fin_mesh := PrismMesh.new()
	fin_mesh.size = Vector3(0.06, 0.34, 0.18)
	_make_mesh_part(_torso, fin_mesh, "gold_metal", Vector3(-0.22, 0.58, 0.18), Vector3(-24, 0, 22))
	_make_mesh_part(_torso, fin_mesh, "gold_metal", Vector3(0.22, 0.58, 0.18), Vector3(-24, 0, -22))

	# Head & Cyber-Knight Helmet
	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.65, 0.0)
	_torso.add_child(_head)

	var helm := SphereMesh.new()
	helm.radius = 0.21
	helm.height = 0.42
	helm.radial_segments = 14
	helm.rings = 10
	_make_mesh_part(_head, helm, "armor_dark", Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(0.92, 1.05, 1.06))

	# Glowing cyan visor wrapping around front
	var visor := BoxMesh.new()
	visor.size = Vector3(0.32, 0.085, 0.14)
	_make_mesh_part(_head, visor, "visor_cyan", Vector3(0, 0.19, -0.155))

	# Gold helmet cheek plates & crown crest
	var jaw := BoxMesh.new()
	jaw.size = Vector3(0.28, 0.11, 0.20)
	_make_mesh_part(_head, jaw, "gold_metal", Vector3(0, 0.08, -0.11))

	var crest := PrismMesh.new()
	crest.size = Vector3(0.055, 0.26, 0.38)
	_make_mesh_part(_head, crest, "gold_metal", Vector3(0, 0.36, 0.06), Vector3(-16, 0, 0))

	var crest_glow := BoxMesh.new()
	crest_glow.size = Vector3(0.03, 0.06, 0.32)
	_make_mesh_part(_head, crest_glow, "visor_cyan", Vector3(0, 0.34, 0.06), Vector3(-16, 0, 0))

	# Flowing multi-segment golden cape (4 articulated segments)
	var cape_anchor := Node3D.new()
	cape_anchor.position = Vector3(0.0, 0.56, 0.20)
	_torso.add_child(cape_anchor)

	var prev_parent: Node3D = cape_anchor
	var seg_widths := [0.46, 0.54, 0.62, 0.68]
	var seg_lengths := [0.24, 0.27, 0.30, 0.32]
	_cape_segments.clear()
	for i in range(4):
		var seg := Node3D.new()
		seg.position = Vector3(0.0, -seg_lengths[i - 1] if i > 0 else 0.0, 0.02 if i == 0 else 0.0)
		prev_parent.add_child(seg)
		var cloth := BoxMesh.new()
		cloth.size = Vector3(seg_widths[i], seg_lengths[i], 0.024)
		_make_mesh_part(seg, cloth, "cape_gold", Vector3(0.0, -seg_lengths[i] * 0.5, 0.0))
		# Thin gold edge trim on bottom cape segment
		if i == 3:
			var trim := BoxMesh.new()
			trim.size = Vector3(seg_widths[i] + 0.02, 0.045, 0.032)
			_make_mesh_part(seg, trim, "visor_cyan", Vector3(0.0, -seg_lengths[i] + 0.02, 0.0))
		_cape_segments.append(seg)
		prev_parent = seg

	# Articulated Arms (Left & Right)
	var l_arm := _build_arm(-1)
	_l_shoulder = l_arm["shoulder"]
	_l_elbow = l_arm["elbow"]
	var r_arm := _build_arm(1)
	_r_shoulder = r_arm["shoulder"]
	_r_elbow = r_arm["elbow"]

	# Articulated Legs (Left & Right)
	var l_leg := _build_leg(-1)
	_l_hip = l_leg["hip"]
	_l_knee = l_leg["knee"]
	var r_leg := _build_leg(1)
	_r_hip = r_leg["hip"]
	_r_knee = r_leg["knee"]


func _build_arm(side: int) -> Dictionary:
	var shoulder := Node3D.new()
	shoulder.position = Vector3(0.37 * side, 0.49, 0.0)
	_torso.add_child(shoulder)

	# Layered sculpted pauldron shoulder armor
	var pauldron := SphereMesh.new()
	pauldron.radius = 0.145
	pauldron.height = 0.24
	_make_mesh_part(shoulder, pauldron, "gold_metal", Vector3(0.04 * side, 0.04, 0.0), Vector3(0, 0, -18 * side), Vector3(1.15, 0.85, 1.05))
	var p_trim := BoxMesh.new()
	p_trim.size = Vector3(0.18, 0.045, 0.22)
	_make_mesh_part(shoulder, p_trim, "visor_cyan", Vector3(0.07 * side, -0.02, 0.0), Vector3(0, 0, -24 * side))

	# Upper arm
	var upper := CylinderMesh.new()
	upper.top_radius = 0.078
	upper.bottom_radius = 0.068
	upper.height = 0.30
	upper.radial_segments = 10
	_make_mesh_part(shoulder, upper, "armor_dark", Vector3(0, -0.15, 0))

	var elbow := Node3D.new()
	elbow.position = Vector3(0, -0.30, 0)
	shoulder.add_child(elbow)

	# Elbow joint cap
	var e_cap := SphereMesh.new()
	e_cap.radius = 0.072
	e_cap.height = 0.144
	_make_mesh_part(elbow, e_cap, "gold_metal")

	# Forearm gauntlet
	var fore := CylinderMesh.new()
	fore.top_radius = 0.074
	fore.bottom_radius = 0.062
	fore.height = 0.30
	fore.radial_segments = 10
	_make_mesh_part(elbow, fore, "armor_titanium", Vector3(0, -0.15, 0))

	var wrist_ring := TorusMesh.new()
	wrist_ring.inner_radius = 0.055
	wrist_ring.outer_radius = 0.082
	_make_mesh_part(elbow, wrist_ring, "visor_cyan", Vector3(0, -0.25, 0))

	# Gauntlet fist
	var hand := BoxMesh.new()
	hand.size = Vector3(0.10, 0.11, 0.11)
	_make_mesh_part(elbow, hand, "gold_metal", Vector3(0, -0.33, 0))

	return {"shoulder": shoulder, "elbow": elbow}


func _build_leg(side: int) -> Dictionary:
	var hip := Node3D.new()
	hip.position = Vector3(0.16 * side, -0.04, 0.0)
	_pelvis.add_child(hip)

	# Thigh armor
	var thigh := CylinderMesh.new()
	thigh.top_radius = 0.115
	thigh.bottom_radius = 0.092
	thigh.height = 0.43
	thigh.radial_segments = 10
	_make_mesh_part(hip, thigh, "armor_dark", Vector3(0, -0.22, 0))

	var t_plate := BoxMesh.new()
	t_plate.size = Vector3(0.11, 0.28, 0.10)
	_make_mesh_part(hip, t_plate, "gold_metal", Vector3(0.03 * side, -0.20, -0.07))

	var knee := Node3D.new()
	knee.position = Vector3(0, -0.44, 0)
	hip.add_child(knee)

	# Knee guard
	var k_guard := BoxMesh.new()
	k_guard.size = Vector3(0.125, 0.13, 0.12)
	_make_mesh_part(knee, k_guard, "gold_metal", Vector3(0, 0.0, -0.065), Vector3(12, 0, 0))

	# Shin greaves
	var shin := CylinderMesh.new()
	shin.top_radius = 0.092
	shin.bottom_radius = 0.075
	shin.height = 0.42
	shin.radial_segments = 10
	_make_mesh_part(knee, shin, "armor_titanium", Vector3(0, -0.21, 0))

	# Sculpted Armored Boot with heel thruster glow
	var boot := BoxMesh.new()
	boot.size = Vector3(0.15, 0.11, 0.30)
	_make_mesh_part(knee, boot, "armor_dark", Vector3(0, -0.44, -0.06))
	var toe_cap := BoxMesh.new()
	toe_cap.size = Vector3(0.135, 0.085, 0.12)
	_make_mesh_part(knee, toe_cap, "gold_metal", Vector3(0, -0.445, -0.18))
	var thruster := BoxMesh.new()
	thruster.size = Vector3(0.09, 0.045, 0.06)
	_make_mesh_part(knee, thruster, "visor_cyan", Vector3(0, -0.44, 0.10))

	return {"hip": hip, "knee": knee}


func _build_powerup_visuals() -> void:
	# Aegis Shield translucent energy sphere + spinning gold-cyan gyro ring
	_shield_dome = Node3D.new()
	_shield_dome.position = Vector3(0.0, 1.05, 0.0)
	_shield_dome.visible = false
	add_child(_shield_dome)

	var dome_mesh := SphereMesh.new()
	dome_mesh.radius = 1.25
	dome_mesh.height = 2.5
	dome_mesh.radial_segments = 20
	dome_mesh.rings = 14
	var dome_mi := MeshInstance3D.new()
	dome_mi.mesh = dome_mesh
	dome_mi.material_override = AureusMaterials.get_mat("shield_shell")
	dome_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_dome.add_child(dome_mi)

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.20
	ring_mesh.outer_radius = 1.27
	_shield_ring = MeshInstance3D.new()
	_shield_ring.mesh = ring_mesh
	_shield_ring.material_override = AureusMaterials.get_mat("cyan_rail")
	_shield_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_dome.add_child(_shield_ring)

	# Magnet Aura twin tilted golden rings around waist
	_magnet_aura = Node3D.new()
	_magnet_aura.position = Vector3(0.0, 0.96, 0.0)
	_magnet_aura.visible = false
	add_child(_magnet_aura)

	var mag_ring_m := TorusMesh.new()
	mag_ring_m.inner_radius = 0.85
	mag_ring_m.outer_radius = 0.92
	var m1 := MeshInstance3D.new()
	m1.mesh = mag_ring_m
	m1.material_override = AureusMaterials.get_mat("gold_coin")
	m1.rotation_degrees = Vector3(22, 0, 18)
	m1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_magnet_aura.add_child(m1)

	var m2 := MeshInstance3D.new()
	m2.mesh = mag_ring_m
	m2.material_override = AureusMaterials.get_mat("magnet_red")
	m2.rotation_degrees = Vector3(-22, 45, -18)
	m2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_magnet_aura.add_child(m2)


func _build_foot_trail() -> void:
	_foot_particles = GPUParticles3D.new()
	_foot_particles.amount = 28
	_foot_particles.lifetime = 0.36
	_foot_particles.position = Vector3(0.0, 0.12, 0.20)
	_foot_particles.emitting = true

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.35, 1.0)
	pm.spread = 28.0
	pm.initial_velocity_min = 3.2
	pm.initial_velocity_max = 7.5
	pm.gravity = Vector3(0.0, -3.5, 0.0)
	pm.scale_min = 0.06
	pm.scale_max = 0.15
	pm.color = Color(1.0, 0.82, 0.28, 0.9)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.30, 0.05, 0.10)
	_foot_particles.process_material = pm

	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.14, 0.14, 0.32)
	spark_mesh.material = AureusMaterials.get_mat("spark_cyan")
	_foot_particles.draw_pass_1 = spark_mesh
	add_child(_foot_particles)


func reset_runner() -> void:
	target_lane = 0
	position = Vector3(0.0, 0.05, 0.0)
	velocity = Vector3.ZERO
	is_dead = false
	is_running = true
	_death_time = 0.0
	_bank_angle = 0.0
	_squash = Vector3.ONE
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_visual_root.rotation = Vector3.ZERO
	_visual_root.position = Vector3.ZERO
	_visual_root.scale = Vector3.ONE
	set_shield_visual(false)
	set_magnet_visual(false)
	_foot_particles.emitting = true


func set_shield_visual(active: bool) -> void:
	shield_active = active
	if _shield_dome != null:
		_shield_dome.visible = active


func set_magnet_visual(active: bool) -> void:
	magnet_active = active
	if _magnet_aura != null:
		_magnet_aura.visible = active


func move_left() -> void:
	if is_dead or is_demo_mode:
		return
	if target_lane > -1:
		target_lane -= 1
		lane_changed.emit(target_lane)


func move_right() -> void:
	if is_dead or is_demo_mode:
		return
	if target_lane < 1:
		target_lane += 1
		lane_changed.emit(target_lane)


func trigger_jump() -> void:
	if is_dead or is_demo_mode:
		return
	_jump_buffer_timer = 0.16


func trigger_dive() -> void:
	if is_dead or is_demo_mode:
		return
	if not is_on_floor():
		velocity.y = FAST_FALL_SPEED


func die() -> void:
	is_dead = true
	is_running = false
	_death_time = 0.0
	_foot_particles.emitting = false
	set_shield_visual(false)
	set_magnet_visual(false)


func _input(event: InputEvent) -> void:
	if is_dead or is_demo_mode:
		return

	# Keyboard controls for desktop preview / testing
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_LEFT, KEY_A]:
			move_left()
		elif event.keycode in [KEY_RIGHT, KEY_D]:
			move_right()
		elif event.keycode in [KEY_UP, KEY_W, KEY_SPACE]:
			trigger_jump()
		elif event.keycode in [KEY_DOWN, KEY_S]:
			trigger_dive()
		elif event.keycode in [KEY_E, KEY_SHIFT]:
			powerup_requested.emit()
		return

	# Avoid double-triggering from emulated mouse events on touch devices
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseMotion and event.device == InputEvent.DEVICE_ID_EMULATION:
		return

	var vp_h := get_viewport().get_visible_rect().size.y

	# Direct multi-touch swipe detection
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			# Reserve bottom 20% for dedicated HUD touch buttons
			if st.position.y > vp_h * 0.80:
				return
			if not _touch_active:
				_touch_active = true
				_touch_index = st.index
				_touch_start = st.position
				_touch_swiped = false
		else:
			if st.index == _touch_index:
				_touch_active = false
				_touch_index = -1
				_touch_swiped = false
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _touch_active and sd.index == _touch_index and not _touch_swiped:
			_evaluate_swipe(sd.position - _touch_start)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if mb.position.y > vp_h * 0.80:
					return
				_touch_active = true
				_touch_start = mb.position
				_touch_swiped = false
			else:
				_touch_active = false
				_touch_swiped = false
	elif event is InputEventMouseMotion and _touch_active and not _touch_swiped:
		_evaluate_swipe((event as InputEventMouseMotion).position - _touch_start)


func _evaluate_swipe(delta_vec: Vector2) -> void:
	if delta_vec.length() < SWIPE_THRESHOLD:
		return
	_touch_swiped = true
	if absf(delta_vec.x) > absf(delta_vec.y):
		if delta_vec.x < 0.0:
			move_left()
		else:
			move_right()
	else:
		if delta_vec.y < 0.0:
			trigger_jump()
		else:
			trigger_dive()


func _physics_process(delta: float) -> void:
	if is_dead:
		_animate_death(delta)
		return

	# Gravity & floor check
	var on_floor := is_on_floor()
	if on_floor:
		_coyote_timer = 0.10
		if not _was_on_floor:
			_squash = Vector3(1.16, 0.82, 1.16)
			landed.emit()
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		velocity.y -= GRAVITY * delta

	if _jump_buffer_timer > 0.0:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
		if _coyote_timer > 0.0:
			velocity.y = JUMP_VELOCITY
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			_squash = Vector3(0.84, 1.20, 0.84)
			jumped.emit()

	# Smooth horizontal lane spring-follow
	var target_x := float(target_lane) * LANE_WIDTH
	var dx := target_x - position.x
	velocity.x = dx * 15.5
	velocity.z = 0.0

	# Clamp runner inside bridge boundaries
	move_and_slide()
	position.x = clampf(position.x, -LANE_WIDTH - 0.3, LANE_WIDTH + 0.3)
	position.z = 0.0

	# Keep foot trail emitting only when grounded
	_foot_particles.emitting = is_on_floor() and is_running

	# Update procedural skeletal animations & banking
	_was_on_floor = is_on_floor()
	_animate_guardian(delta, dx, is_on_floor())
	_animate_powerups(delta)


func _animate_guardian(delta: float, dx: float, on_floor: bool) -> void:
	# Smooth banking roll & yaw twist during lane shifts
	var target_bank := clampf(-dx * 0.14, -0.34, 0.34)
	_bank_angle = lerpf(_bank_angle, target_bank, minf(1.0, delta * 14.0))
	_squash = _squash.lerp(Vector3.ONE, minf(1.0, delta * 12.0))

	_visual_root.rotation.z = _bank_angle
	_visual_root.rotation.y = -_bank_angle * 0.45
	_visual_root.scale = _squash

	var speed_norm := clampf(current_speed / 22.0, 0.8, 2.0)

	if on_floor:
		_run_cycle += delta * 13.5 * speed_norm
		var s := sin(_run_cycle)
		var c := cos(_run_cycle)
		var bob := absf(s) * 0.12

		_pelvis.position.y = 0.94 + bob
		_pelvis.rotation.y = s * 0.14
		_torso.rotation.x = -0.26 - 0.04 * absf(c) # heroic forward sprint lean
		_torso.rotation.y = -s * 0.22
		_head.rotation.x = 0.22

		# Leg stride swing
		_l_hip.rotation.x = s * 0.92
		_l_knee.rotation.x = maxf(0.0, -c) * 1.15 + 0.12
		_r_hip.rotation.x = -s * 0.92
		_r_knee.rotation.x = maxf(0.0, c) * 1.15 + 0.12

		# Opposite arm pump
		_l_shoulder.rotation.x = -s * 0.85
		_l_shoulder.rotation.z = 0.12
		_l_elbow.rotation.x = -0.78 - maxf(0.0, s) * 0.48
		_r_shoulder.rotation.x = s * 0.85
		_r_shoulder.rotation.z = -0.12
		_r_elbow.rotation.x = -0.78 - maxf(0.0, -s) * 0.48
	else:
		# Athletic heroic jump pose
		_run_cycle += delta * 6.0
		var rising := clampf(velocity.y / JUMP_VELOCITY, -1.0, 1.0)
		_pelvis.position.y = lerpf(_pelvis.position.y, 1.02, minf(1.0, delta * 10.0))
		_torso.rotation.x = lerpf(_torso.rotation.x, -0.34 if rising > 0.0 else -0.12, minf(1.0, delta * 8.0))
		_head.rotation.x = 0.18

		_l_hip.rotation.x = lerpf(_l_hip.rotation.x, -0.95, minf(1.0, delta * 10.0))
		_l_knee.rotation.x = lerpf(_l_knee.rotation.x, 1.25, minf(1.0, delta * 10.0))
		_r_hip.rotation.x = lerpf(_r_hip.rotation.x, 0.52, minf(1.0, delta * 10.0))
		_r_knee.rotation.x = lerpf(_r_knee.rotation.x, 0.65, minf(1.0, delta * 10.0))

		_l_shoulder.rotation.x = lerpf(_l_shoulder.rotation.x, -1.15, minf(1.0, delta * 10.0))
		_l_elbow.rotation.x = -0.45
		_r_shoulder.rotation.x = lerpf(_r_shoulder.rotation.x, 0.65, minf(1.0, delta * 10.0))
		_r_elbow.rotation.x = -0.60

	# Flowing segmented golden cape physics wave
	var wind_pitch := clampf(0.75 + speed_norm * 0.32 - (0.0 if on_floor else velocity.y * 0.045), 0.38, 1.42)
	for i in range(_cape_segments.size()):
		var seg := _cape_segments[i]
		var wave := sin(_run_cycle * 1.45 - float(i) * 0.85) * (0.14 + float(i) * 0.06)
		var sway := _bank_angle * 0.35 + cos(_run_cycle * 0.9 - float(i) * 0.6) * 0.06
		seg.rotation.x = (wind_pitch if i == 0 else 0.10) + wave
		seg.rotation.z = sway


func _animate_powerups(delta: float) -> void:
	if _shield_dome != null and _shield_dome.visible:
		_shield_dome.rotation.y += delta * 2.2
		if _shield_ring != null:
			_shield_ring.rotation.x += delta * 3.1
	if _magnet_aura != null and _magnet_aura.visible:
		_magnet_aura.rotation.y -= delta * 3.4
	if _solar_core_mesh != null:
		var pulse := 1.0 + sin(_run_cycle * 0.8) * 0.08
		_solar_core_mesh.scale = Vector3.ONE * pulse


func _animate_death(delta: float) -> void:
	_death_time += delta
	var t := clampf(_death_time * 2.6, 0.0, 1.0)
	_visual_root.rotation.x = lerpf(0.0, 1.38, t)
	_visual_root.position.y = lerpf(0.0, -0.35, t)
	_visual_root.rotation.z = sin(_death_time * 12.0) * 0.15 * (1.0 - t)