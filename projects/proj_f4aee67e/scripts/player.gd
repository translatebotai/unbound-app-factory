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

var target_lane: int = 0
var current_speed: float = 20.0
var is_running: bool = true
var is_dead: bool = false
var is_demo_mode: bool = true

var shield_active: bool = false
var magnet_active: bool = false

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_on_floor: bool = true
var _run_cycle: float = 0.0
var _bank_angle: float = 0.0
var _squash: Vector3 = Vector3.ONE
var _death_time: float = 0.0

var _touch_active: bool = false
var _touch_index: int = -1
var _touch_start: Vector2 = Vector2.ZERO
var _touch_swiped: bool = false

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

	_pelvis = Node3D.new()
	_pelvis.position = Vector3(0.0, 0.96, 0.0)
	_visual_root.add_child(_pelvis)

	var belt_mesh := CylinderMesh.new()
	belt_mesh.top_radius = 0.25
	belt_mesh.bottom_radius = 0.23
	belt_mesh.height = 0.16
	belt_mesh.radial_segments = 10
	_make_mesh_part(_pelvis, belt_mesh, "armor_dark", Vector3(0.0, 0.04, 0.0))

	var belt_gold := TorusMesh.new()
	belt_gold.inner_radius = 0.20
	belt_gold.outer_radius = 0.265
	_make_mesh_part(_pelvis, belt_gold, "gold_metal", Vector3(0.0, 0.07, 0.0))

	var flap := PrismMesh.new()
	flap.size = Vector3(0.24, 0.30, 0.05)
	_make_mesh_part(_pelvis, flap, "armor_dark", Vector3(0.0, -0.10, -0.22), Vector3(14.0, 0.0, 180.0))
	_make_mesh_part(_pelvis, flap, "gold_metal", Vector3(0.0, -0.07, -0.235), Vector3(14.0, 0.0, 180.0), Vector3(0.72, 0.72, 0.72))
	_make_mesh_part(_pelvis, flap, "armor_dark", Vector3(-0.22, -0.08, 0.0), Vector3(0.0, 90.0, 168.0))
	_make_mesh_part(_pelvis, flap, "armor_dark", Vector3(0.22, -0.08, 0.0), Vector3(0.0, -90.0, 168.0))

	_torso = Node3D.new()
	_torso.position = Vector3(0.0, 0.22, 0.0)
	_pelvis.add_child(_torso)

	var chest_mesh := BoxMesh.new()
	chest_mesh.size = Vector3(0.54, 0.58, 0.36)
	_make_mesh_part(_torso, chest_mesh, "armor_dark", Vector3(0.0, 0.26, 0.0))

	var chest_plate := BoxMesh.new()
	chest_plate.size = Vector3(0.48, 0.46, 0.12)
	_make_mesh_part(_torso, chest_plate, "gold_metal", Vector3(0.0, 0.28, -0.15))

	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.11
	core_mesh.height = 0.22
	_solar_core_mesh = _make_mesh_part(_torso, core_mesh, "armor_cyan_glow", Vector3(0.0, 0.28, -0.20))

	var shoulder_pad := SphereMesh.new()
	shoulder_pad.radius = 0.18
	shoulder_pad.height = 0.30
	_make_mesh_part(_torso, shoulder_pad, "gold_metal", Vector3(-0.36, 0.48, 0.0))
	_make_mesh_part(_torso, shoulder_pad, "gold_metal", Vector3(0.36, 0.48, 0.0))

	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.62, 0.0)
	_torso.add_child(_head)

	var helm_mesh := BoxMesh.new()
	helm_mesh.size = Vector3(0.34, 0.38, 0.36)
	_make_mesh_part(_head, helm_mesh, "armor_dark", Vector3(0.0, 0.20, 0.0))

	var crest := PrismMesh.new()
	crest.size = Vector3(0.10, 0.32, 0.42)
	_make_mesh_part(_head, crest, "gold_metal", Vector3(0.0, 0.44, 0.0), Vector3(0.0, 0.0, 0.0))

	var visor := BoxMesh.new()
	visor.size = Vector3(0.28, 0.10, 0.12)
	_make_mesh_part(_head, visor, "armor_cyan_glow", Vector3(0.0, 0.20, -0.16))

	_l_shoulder = Node3D.new()
	_l_shoulder.position = Vector3(-0.36, 0.38, 0.0)
	_torso.add_child(_l_shoulder)
	var upper_arm := CylinderMesh.new()
	upper_arm.top_radius = 0.09
	upper_arm.bottom_radius = 0.075
	upper_arm.height = 0.42
	_make_mesh_part(_l_shoulder, upper_arm, "armor_dark", Vector3(0.0, -0.21, 0.0))

	_l_elbow = Node3D.new()
	_l_elbow.position = Vector3(0.0, -0.42, 0.0)
	_l_shoulder.add_child(_l_elbow)
	var lower_arm := CylinderMesh.new()
	lower_arm.top_radius = 0.075
	lower_arm.bottom_radius = 0.06
	lower_arm.height = 0.40
	_make_mesh_part(_l_elbow, lower_arm, "gold_metal", Vector3(0.0, -0.20, 0.0))

	_r_shoulder = Node3D.new()
	_r_shoulder.position = Vector3(0.36, 0.38, 0.0)
	_torso.add_child(_r_shoulder)
	_make_mesh_part(_r_shoulder, upper_arm, "armor_dark", Vector3(0.0, -0.21, 0.0))

	_r_elbow = Node3D.new()
	_r_elbow.position = Vector3(0.0, -0.42, 0.0)
	_r_shoulder.add_child(_r_elbow)
	_make_mesh_part(_r_elbow, lower_arm, "gold_metal", Vector3(0.0, -0.20, 0.0))

	_l_hip = Node3D.new()
	_l_hip.position = Vector3(-0.16, -0.04, 0.0)
	_pelvis.add_child(_l_hip)
	var upper_leg := CylinderMesh.new()
	upper_leg.top_radius = 0.11
	upper_leg.bottom_radius = 0.09
	upper_leg.height = 0.48
	_make_mesh_part(_l_hip, upper_leg, "armor_dark", Vector3(0.0, -0.24, 0.0))

	_l_knee = Node3D.new()
	_l_knee.position = Vector3(0.0, -0.48, 0.0)
	_l_hip.add_child(_l_knee)
	var lower_leg := CylinderMesh.new()
	lower_leg.top_radius = 0.09
	lower_leg.bottom_radius = 0.07
	lower_leg.height = 0.46
	_make_mesh_part(_l_knee, lower_leg, "gold_metal", Vector3(0.0, -0.23, 0.0))

	_r_hip = Node3D.new()
	_r_hip.position = Vector3(0.16, -0.04, 0.0)
	_pelvis.add_child(_r_hip)
	_make_mesh_part(_r_hip, upper_leg, "armor_dark", Vector3(0.0, -0.24, 0.0))

	_r_knee = Node3D.new()
	_r_knee.position = Vector3(0.0, -0.48, 0.0)
	_r_hip.add_child(_r_knee)
	_make_mesh_part(_r_knee, lower_leg, "gold_metal", Vector3(0.0, -0.23, 0.0))

	var cape_root := Node3D.new()
	cape_root.position = Vector3(0.0, 0.52, 0.18)
	_torso.add_child(cape_root)
	var cseg_mesh := BoxMesh.new()
	cseg_mesh.size = Vector3(0.42, 0.32, 0.08)
	var parent_joint := cape_root
	for i in range(4):
		var cs := Node3D.new()
		cs.position = Vector3(0.0, -0.28 if i > 0 else 0.0, 0.0)
		parent_joint.add_child(cs)
		_make_mesh_part(cs, cseg_mesh, "gold_metal", Vector3(0.0, -0.16, 0.0), Vector3(12.0, 0.0, 0.0))
		_cape_segments.append(cs)
		parent_joint = cs


func _build_powerup_visuals() -> void:
	_shield_dome = Node3D.new()
	_shield_dome.visible = false
	add_child(_shield_dome)
	var smesh := SphereMesh.new()
	smesh.radius = 1.35
	smesh.height = 2.7
	var mi := MeshInstance3D.new()
	mi.mesh = smesh
	mi.material_override = AureusMaterials.get_mat("shield_dome")
	mi.position = Vector3(0.0, 0.95, 0.0)
	_shield_dome.add_child(mi)

	var tmesh := TorusMesh.new()
	tmesh.inner_radius = 1.30
	tmesh.outer_radius = 1.42
	_shield_ring = MeshInstance3D.new()
	_shield_ring.mesh = tmesh
	_shield_ring.material_override = AureusMaterials.get_mat("gold_metal")
	_shield_ring.position = Vector3(0.0, 0.95, 0.0)
	_shield_dome.add_child(_shield_ring)

	_magnet_aura = Node3D.new()
	_magnet_aura.visible = false
	add_child(_magnet_aura)
	var amesh := CylinderMesh.new()
	amesh.top_radius = 2.4
	amesh.bottom_radius = 2.4
	amesh.height = 0.1
	var ami := MeshInstance3D.new()
	ami.mesh = amesh
	ami.material_override = AureusMaterials.get_mat("magnet_aura")
	ami.position = Vector3(0.0, 0.1, 0.0)
	_magnet_aura.add_child(ami)


func _build_foot_trail() -> void:
	_foot_particles = GPUParticles3D.new()
	var pmat := ParticleProcessMaterial.new()
	pmat.direction = Vector3(0, 0, 1)
	pmat.spread = 25.0
	pmat.initial_velocity_min = 2.0
	pmat.initial_velocity_max = 5.0
	pmat.gravity = Vector3(0, 2.0, 0)
	pmat.scale_min = 0.08
	pmat.scale_max = 0.2
	pmat.color = Color(0.1, 0.85, 1.0)

	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.1, 0.1, 0.1)

	_foot_particles.process_material = pmat
	_foot_particles.draw_pass_1 = mesh
	_foot_particles.amount = 16
	_foot_particles.lifetime = 0.4
	_foot_particles.position = Vector3(0.0, 0.1, 0.4)
	add_child(_foot_particles)


func set_shield(active: bool) -> void:
	shield_active = active
	if _shield_dome:
		_shield_dome.visible = active


func set_magnet(active: bool) -> void:
    magnet_active = active
    if _magnet_aura:
        _magnet_aura.visible = active


func shift_lane(dir: int) -> void:
    if is_dead:
        return
    target_lane = clampi(target_lane + dir, -1, 1)
    emit_signal("lane_changed", target_lane)


func try_jump() -> void:
    if is_dead:
        return
    if is_on_floor() or _coyote_timer > 0.0:
        velocity.y = JUMP_VELOCITY
        _coyote_timer = 0.0
        _jump_buffer_timer = 0.0
        _squash = Vector3(0.7, 1.35, 0.7)
        emit_signal("jumped")
    else:
        _jump_buffer_timer = 0.18


func _input(event: InputEvent) -> void:
    if is_demo_mode or is_dead:
        return

    if event is InputEventScreenTouch:
        var st := event as InputEventScreenTouch
        if st.pressed:
            _touch_active = true
            _touch_index = st.index
            _touch_start = st.position
            _touch_swiped = false
        else:
            if st.index == _touch_index:
                if not _touch_swiped:
                    # Tap anywhere to jump
                    try_jump()
                _touch_active = false
                _touch_index = -1

    elif event is InputEventScreenDrag:
        var sd := event as InputEventScreenDrag
        if _touch_active and sd.index == _touch_index and not _touch_swiped:
            var diff := sd.position - _touch_start
            if absf(diff.x) > SWIPE_THRESHOLD:
                _touch_swiped = true
                if diff.x > 0.0:
                    shift_lane(1)
                else:
                    shift_lane(-1)
            elif diff.y < -SWIPE_THRESHOLD:
                _touch_swiped = true
                try_jump()
            elif diff.y > SWIPE_THRESHOLD:
                _touch_swiped = true
                velocity.y = FAST_FALL_SPEED


func _physics_process(delta: float) -> void:
    if is_demo_mode:
        _run_cycle += delta * 14.0
        _update_animation(delta)
        return

    if is_dead:
        _death_time += delta
        _visual_root.rotation.x = lerp_angle(_visual_root.rotation.x, deg_to_rad(-85.0), delta * 6.0)
        _visual_root.position.y = lerp(_visual_root.position.y, 0.2, delta * 6.0)
        return

    # Gravity
    if not is_on_floor():
        velocity.y -= GRAVITY * delta
        _coyote_timer = maxf(0.0, _coyote_timer - delta)
        _was_on_floor = false
    else:
        if not _was_on_floor:
            emit_signal("landed")
            _squash = Vector3(1.25, 0.8, 1.25)
            if _jump_buffer_timer > 0.0:
                try_jump()
        _coyote_timer = 0.12
        _was_on_floor = true

    if _jump_buffer_timer > 0.0:
        _jump_buffer_timer -= delta
        if is_on_floor():
            try_jump()

    # Lane movement interpolation
    var target_x := float(target_lane) * LANE_WIDTH
    position.x = move_toward(position.x, target_x, current_speed * 1.8 * delta)

    # Lane tilt banking
    var lane_diff := target_x - position.x
    var target_bank := -lane_diff * 0.22
    _bank_angle = lerp(_bank_angle, target_bank, 14.0 * delta)
    _visual_root.rotation.z = _bank_angle

    # Squash & stretch spring recovery
    _squash = _squash.lerp(Vector3.ONE, 12.0 * delta)
    _visual_root.scale = _squash

    velocity.z = 0.0
    set_velocity(velocity)
    move_and_slide()

    # Run animation cycle
    var on_flr := is_on_floor()
    if on_flr:
        _run_cycle += delta * (18.0 + current_speed * 0.35)
    else:
        _run_cycle = 0.0

    _update_animation(delta)

    if _shield_ring:
        _shield_ring.rotate_y(delta * 3.0)


func _update_animation(delta: float) -> void:
    if is_demo_mode:
        _run_cycle += delta * 12.0

    var c := _run_cycle
    var leg_swing := sin(c) * 0.75
    var arm_swing := cos(c) * 0.65

    if _l_hip and _r_hip:
        _l_hip.rotation.x = leg_swing
        _r_hip.rotation.x = -leg_swing
    if _l_shoulder and _r_shoulder:
        _l_shoulder.rotation.x = -arm_swing
        _r_shoulder.rotation.x = arm_swing

    # Torso subtle breathing/lean
    if _torso:
        _torso.rotation.x = 0.12 + (sin(c * 2.0) * 0.04)

    # Cape wave simulation
    for i in range(_cape_segments.size()):
        var cs := _cape_segments[i]
        var wave := sin(_run_cycle * 1.5 - float(i) * 0.6) * 0.25
        cs.rotation.x = deg_to_rad(14.0) + wave