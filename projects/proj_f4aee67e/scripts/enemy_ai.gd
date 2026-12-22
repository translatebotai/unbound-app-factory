class_name AureusEnemyUnit
extends Node3D

## Multi-part 3D obstacle, enemy sentinel drone (with NavigationAgent3D),
## and spinning collectible factory/controller for Aureus Runner 3D.

@export var entity_type: String = "sentinel_drone" # sentinel_drone, fire_barrier, rune_wall, coin, shield_orb, magnet_orb
@export var lane: int = 0
@export var hit_radius_x: float = 0.72
@export var hit_height: float = 1.65
@export var hit_depth: float = 0.70
@export var is_jumpable: bool = false

var consumed: bool = false
var bob_phase: float = 0.0
var speed_bonus: float = 0.0

var _nav_agent: NavigationAgent3D
var _spin_parts: Array[Node3D] = []
var _hover_pivot: Node3D
var _target_lane_x: float = 0.0
var _lane_switch_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup(p_type: String, p_lane: int, p_pos: Vector3) -> void:
	entity_type = p_type
	lane = p_lane
	position = p_pos
	_target_lane_x = float(p_lane) * 2.6
	_rng.randomize()
	bob_phase = _rng.randf_range(0.0, TAU)
	_lane_switch_timer = _rng.randf_range(1.1, 2.2)

	match entity_type:
		"fire_barrier":
			hit_radius_x = 1.05
			hit_height = 1.12
			hit_depth = 0.55
			is_jumpable = true
			_build_fire_barrier()
		"rune_wall":
			hit_radius_x = 1.05
			hit_height = 2.85
			hit_depth = 0.72
			is_jumpable = false
			_build_rune_wall()
		"sentinel_drone":
			hit_radius_x = 0.90
			hit_height = 2.15
			hit_depth = 0.85
			is_jumpable = false
			speed_bonus = 4.2
			_build_sentinel_drone()
		"coin":
			hit_radius_x = 0.85
			hit_height = 1.15
			hit_depth = 0.85
			_build_gold_coin()
		"shield_orb":
			hit_radius_x = 0.95
			hit_height = 1.35
			hit_depth = 0.95
			_build_shield_orb()
		"magnet_orb":
			hit_radius_x = 0.95
			hit_height = 1.35
			hit_depth = 0.95
			_build_magnet_orb()


func _add_part(parent: Node3D, mesh: Mesh, mat_key: String, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, cast_sh: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = AureusMaterials.get_mat(mat_key)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_fire_barrier() -> void:
	# Ornate bronze-obsidian side stanchions holding a spinning spiked fire drum
	var post := BoxMesh.new()
	post.size = Vector3(0.24, 1.18, 0.34)
	var cap := PrismMesh.new()
	cap.size = Vector3(0.32, 0.28, 0.38)
	var plinth := BoxMesh.new()
	plinth.size = Vector3(0.36, 0.16, 0.48)

	for s in [-1.0, 1.0]:
		_add_part(self, plinth, "bronze_dark", Vector3(1.06 * s, 0.08, 0))
		_add_part(self, post, "obsidian_pillar", Vector3(1.06 * s, 0.62, 0))
		_add_part(self, cap, "gold_metal", Vector3(1.06 * s, 1.34, 0))
		_add_part(self, SphereMesh.new(), "fire_core", Vector3(1.06 * s, 0.95, 0), Vector3.ZERO, Vector3(0.18, 0.18, 0.18), false)

	# Spinning central spiked fire drum (jumpable height ~0.72m top edge)
	var rotor := Node3D.new()
	rotor.position = Vector3(0, 0.66, 0)
	add_child(rotor)
	_spin_parts.append(rotor)

	var drum := CylinderMesh.new()
	drum.top_radius = 0.20
	drum.bottom_radius = 0.20
	drum.height = 1.98
	drum.radial_segments = 12
	_add_part(rotor, drum, "fire_core", Vector3.ZERO, Vector3(0, 0, 90))

	# Obsidian iron collar bands around fire drum
	var band := TorusMesh.new()
	band.inner_radius = 0.19
	band.outer_radius = 0.255
	for bx in [-0.62, 0.0, 0.62]:
		_add_part(rotor, band, "bronze_dark", Vector3(bx, 0, 0), Vector3(0, 0, 90))

	# Radial conical spikes + flame fins
	var spike := ConeMesh_helper(0.085, 0.34)
	for bx in [-0.72, -0.24, 0.24, 0.72]:
		for a_idx in range(4):
			var ang := float(a_idx) * 90.0 + (45.0 if bx > 0.0 else 0.0)
			var rad := deg_to_rad(ang)
			var sy := sin(rad) * 0.32
			var sz := cos(rad) * 0.32
			_add_part(rotor, spike, "fire_tip" if a_idx % 2 == 0 else "gold_metal", Vector3(bx, sy, sz), Vector3(ang + 90.0, 0, 0))


func ConeMesh_helper(radius: float, height: float) -> CylinderMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.008
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 8
	return cm


func _build_rune_wall() -> void:
	# Towering carved obsidian temple gate wall with glowing gold runes
	var base := BoxMesh.new()
	base.size = Vector3(2.34, 0.34, 0.96)
	_add_part(self, base, "bronze_dark", Vector3(0, 0.17, 0))

	var body := BoxMesh.new()
	body.size = Vector3(2.08, 2.55, 0.74)
	_add_part(self, body, "rune_wall", Vector3(0, 1.56, 0))

	# Side gold pilaster trims
	var pilaster := BoxMesh.new()
	pilaster.size = Vector3(0.22, 2.75, 0.88)
	_add_part(self, pilaster, "gold_metal", Vector3(-1.02, 1.56, 0))
	_add_part(self, pilaster, "gold_metal", Vector3(1.02, 1.56, 0))

	# Ornate stepped temple cornice crown
	var cornice := BoxMesh.new()
	cornice.size = Vector3(2.42, 0.28, 0.98)
	_add_part(self, cornice, "gold_metal", Vector3(0, 2.94, 0))
	var crown := PrismMesh.new()
	crown.size = Vector3(1.5, 0.52, 0.78)
	_add_part(self, crown, "obsidian_pillar", Vector3(0, 3.30, 0))

	# Center glowing warning diamond core
	var gem := BoxMesh.new()
	gem.size = Vector3(0.46, 0.46, 0.16)
	_add_part(self, gem, "fire_core", Vector3(0, 1.72, 0.36), Vector3(0, 0, 45), Vector3.ONE, false)


func _build_sentinel_drone() -> void:
	# NavigationAgent3D enables autonomous lane-tracking obstacle avoidance AI
	_nav_agent = NavigationAgent3D.new()
	_nav_agent.path_desired_distance = 0.4
	_nav_agent.target_desired_distance = 0.4
	_nav_agent.avoidance_enabled = false
	add_child(_nav_agent)

	_hover_pivot = Node3D.new()
	_hover_pivot.position = Vector3(0.0, 1.48, 0.0)
	add_child(_hover_pivot)

	# Armored spherical sentinel chassis
	var core := SphereMesh.new()
	core.radius = 0.56
	core.height = 1.12
	core.radial_segments = 16
	core.rings = 10
	_add_part(_hover_pivot, core, "drone_shell")

	# Heavy brass armored equatorial carapace ring
	var ring := TorusMesh.new()
	ring.inner_radius = 0.48
	ring.outer_radius = 0.64
	_add_part(_hover_pivot, ring, "gold_metal")

	# Menacing crimson mono-eye optic facing the player (+Z)
	var bezel := TorusMesh.new()
	bezel.inner_radius = 0.22
	bezel.outer_radius = 0.31
	_add_part(_hover_pivot, bezel, "bronze_dark", Vector3(0, 0.02, 0.50), Vector3(90, 0, 0))

	var eye := SphereMesh.new()
	eye.radius = 0.22
	eye.height = 0.44
	_add_part(_hover_pivot, eye, "drone_eye", Vector3(0, 0.02, 0.46), Vector3.ZERO, Vector3(1.0, 0.85, 0.5), false)

	# Bottom armored mandible blade & downward thruster glow
	var thruster := ConeMesh_helper(0.18, 0.38)
	_add_part(_hover_pivot, thruster, "fire_core", Vector3(0, -0.68, 0), Vector3(180, 0, 0), Vector3.ONE, false)

	# Twin swept wing struts holding spinning twin rotor blades
	var strut := BoxMesh.new()
	strut.size = Vector3(0.75, 0.10, 0.18)
	var shroud := TorusMesh.new()
	shroud.inner_radius = 0.36
	shroud.outer_radius = 0.43
	var blade := BoxMesh.new()
	blade.size = Vector3(0.74, 0.025, 0.11)

	for s in [-1.0, 1.0]:
		_add_part(_hover_pivot, strut, "bronze_dark", Vector3(0.68 * s, 0.24, 0.0), Vector3(0, 0, 12.0 * s))
		_add_part(_hover_pivot, shroud, "gold_metal", Vector3(1.04 * s, 0.34, 0.0))

		var rotor := Node3D.new()
		rotor.position = Vector3(1.04 * s, 0.38, 0.0)
		_hover_pivot.add_child(rotor)
		_add_part(rotor, blade, "cyan_rail", Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		_add_part(rotor, blade, "cyan_rail", Vector3.ZERO, Vector3(0, 90, 0), Vector3.ONE, false)
		_spin_parts.append(rotor)


func _build_gold_coin() -> void:
	_hover_pivot = Node3D.new()
	_hover_pivot.position = Vector3(0, 0.96, 0)
	add_child(_hover_pivot)
	_spin_parts.append(_hover_pivot)

	# Thick beveled metallic gold coin (metallic=0.95, roughness=0.15)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.40
	disc.bottom_radius = 0.40
	disc.height = 0.11
	disc.radial_segments = 20
	_add_part(_hover_pivot, disc, "gold_coin", Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, false)

	var rim := TorusMesh.new()
	rim.inner_radius = 0.34
	rim.outer_radius = 0.43
	_add_part(_hover_pivot, rim, "gold_coin", Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, false)

	# Embossed diamond sun emblem on both faces
	var emblem := BoxMesh.new()
	emblem.size = Vector3(0.26, 0.26, 0.155)
	_add_part(_hover_pivot, emblem, "visor_cyan", Vector3.ZERO, Vector3(0, 0, 45), Vector3.ONE, false)


func _build_shield_orb() -> void:
	_hover_pivot = Node3D.new()
	_hover_pivot.position = Vector3(0, 1.15, 0)
	add_child(_hover_pivot)

	var core := SphereMesh.new()
	core.radius = 0.32
	core.height = 0.64
	_add_part(_hover_pivot, core, "visor_cyan", Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)

	var r1 := Node3D.new()
	_hover_pivot.add_child(r1)
	var tm := TorusMesh.new()
	tm.inner_radius = 0.44
	tm.outer_radius = 0.51
	_add_part(r1, tm, "gold_coin", Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, false)
	_spin_parts.append(r1)

	var r2 := Node3D.new()
	_hover_pivot.add_child(r2)
	_add_part(r2, tm, "cyan_rail", Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, false)
	_spin_parts.append(r2)


func _build_magnet_orb() -> void:
	_hover_pivot = Node3D.new()
	_hover_pivot.position = Vector3(0, 1.15, 0)
	add_child(_hover_pivot)
	_spin_parts.append(_hover_pivot)

	# Stylized U-shaped cyber magnet inside glowing halo ring
	var leg := BoxMesh.new()
	leg.size = Vector3(0.16, 0.46, 0.16)
	_add_part(_hover_pivot, leg, "magnet_red", Vector3(-0.22, 0.08, 0), Vector3.ZERO, Vector3.ONE, false)
	_add_part(_hover_pivot, leg, "magnet_red", Vector3(0.22, 0.08, 0), Vector3.ZERO, Vector3.ONE, false)

	var base_bar := BoxMesh.new()
	base_bar.size = Vector3(0.60, 0.18, 0.16)
	_add_part(_hover_pivot, base_bar, "magnet_red", Vector3(0, -0.18, 0), Vector3.ZERO, Vector3.ONE, false)

	var tip := BoxMesh.new()
	tip.size = Vector3(0.175, 0.14, 0.175)
	_add_part(_hover_pivot, tip, "visor_cyan", Vector3(-0.22, 0.30, 0), Vector3.ZERO, Vector3.ONE, false)
	_add_part(_hover_pivot, tip, "gold_coin", Vector3(0.22, 0.30, 0), Vector3.ZERO, Vector3.ONE, false)

	var halo := TorusMesh.new()
	halo.inner_radius = 0.50
	halo.outer_radius = 0.55
	_add_part(_hover_pivot, halo, "gold_coin", Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, false)


func update_entity(delta: float, world_speed: float, time_sec: float) -> void:
	position.z += (world_speed + speed_bonus) * delta

	match entity_type:
		"fire_barrier":
			for sp in _spin_parts:
				sp.rotation.x += delta * 5.2
		"sentinel_drone":
			if _hover_pivot != null:
				_hover_pivot.position.y = 1.48 + sin(time_sec * 4.5 + bob_phase) * 0.18
			for i in range(_spin_parts.size()):
				_spin_parts[i].rotation.y += delta * (24.0 if i == 0 else -24.0)
			# Subtle NavigationAgent3D strafe/patrol when approaching runner
			if _nav_agent != null and position.z < -18.0 and position.z > -58.0:
				_lane_switch_timer -= delta
				if _lane_switch_timer <= 0.0:
					_lane_switch_timer = 2.4
				_nav_agent.target_position = Vector3(_target_lane_x, 0.0, position.z + 2.0)
				var next_pos := _nav_agent.get_next_path_position()
				var steer_x := clampf(next_pos.x - position.x, -1.0, 1.0)
				position.x = move_toward(position.x, _target_lane_x, absf(steer_x) * delta * 3.0)
				if _hover_pivot != null:
					_hover_pivot.rotation.z = lerpf(_hover_pivot.rotation.z, -steer_x * 0.18, delta * 8.0)
		"coin":
			for sp in _spin_parts:
				sp.rotation.y += delta * 3.8
				sp.position.y = 0.96 + sin(time_sec * 3.6 + bob_phase) * 0.14
		"shield_orb":
			if _hover_pivot != null:
				_hover_pivot.position.y = 1.18 + sin(time_sec * 3.8 + bob_phase) * 0.16
			if _spin_parts.size() >= 2:
				_spin_parts[0].rotation.y += delta * 3.2
				_spin_parts[1].rotation.x += delta * 3.8
		"magnet_orb":
			if _hover_pivot != null:
				_hover_pivot.rotation.y += delta * 2.8
				_hover_pivot.position.y = 1.18 + sin(time_sec * 3.8 + bob_phase) * 0.16


func overlaps_player(p_pos: Vector3, p_half_w: float = 0.34, p_height: float = 1.75) -> bool:
	if consumed:
		return false
	var dx := absf(position.x - p_pos.x)
	if dx > (hit_radius_x + p_half_w - 0.16):
		return false
	var dz := absf(position.z - p_pos.z)
	if dz > (hit_depth + 0.30):
		return false
	if is_jumpable:
		# Player feet clear the fire barrier when jumping above ~0.92m
		return p_pos.y < (hit_height - 0.18)
	return p_pos.y < (hit_height - 0.12) and (p_pos.y + p_height) > 0.12