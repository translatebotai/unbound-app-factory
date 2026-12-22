class_name AureusEnemyUnit
extends Node3D

## Multi-part 3D obstacles, enemy sentinel drones, and spinning collectible factory.

@export var entity_type: String = "sentinel_drone"
@export var lane: int = 0
@export var hit_radius_x: float = 0.72
@export var hit_height: float = 1.65
@export var hit_depth: float = 0.70
@export var is_jumpable: bool = false

var consumed: bool = false
var bob_phase: float = 0.0
var speed_bonus: float = 0.0

var _spin_parts: Array[Node3D] = []
var _target_lane_x: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup(p_type: String, p_lane: int, p_pos: Vector3) -> void:
	entity_type = p_type
	lane = p_lane
	position = p_pos
	_target_lane_x = float(p_lane) * 2.6
	_rng.randomize()
	bob_phase = _rng.randf_range(0.0, TAU)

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


func _build_rune_wall() -> void:
	var wall := BoxMesh.new()
	wall.size = Vector3(2.35, 2.75, 0.55)
	_add_part(self, wall, "rune_wall", Vector3(0, 1.375, 0))


func _build_sentinel_drone() -> void:
	var body := SphereMesh.new()
	body.radius = 0.52
	body.height = 1.04
	_add_part(self, body, "armor_dark", Vector3(0, 1.6, 0))

	var eye := SphereMesh.new()
	eye.radius = 0.22
	eye.height = 0.44
	_add_part(self, eye, "fire_tip", Vector3(0, 1.6, -0.42))

	var rotor := Node3D.new()
	rotor.position = Vector3(0, 2.18, 0)
	add_child(rotor)
	_spin_parts.append(rotor)

	var blade := BoxMesh.new()
	blade.size = Vector3(1.4, 0.06, 0.22)
	_add_part(rotor, blade, "gold_metal", Vector3.ZERO)


func _build_gold_coin() -> void:
	var coin := CylinderMesh.new()
	coin.top_radius = 0.42
	coin.bottom_radius = 0.42
	coin.height = 0.12
	coin.radial_segments = 16
	var mi := _add_part(self, coin, "gold_metal", Vector3(0, 1.0, 0), Vector3(90, 0, 0))
	_spin_parts.append(mi)


func _build_shield_orb() -> void:
	var orb := SphereMesh.new()
	orb.radius = 0.46
	orb.height = 0.92
	var mi := _add_part(self, orb, "shield_dome", Vector3(0, 1.1, 0))
	_spin_parts.append(mi)


func _build_magnet_orb() -> void:
	var orb := SphereMesh.new()
	orb.radius = 0.46
	orb.height = 0.92
	var mi := _add_part(self, orb, "magnet_aura", Vector3(0, 1.1, 0))
	_spin_parts.append(mi)


func _process(delta: float) -> void:
	bob_phase += delta * 3.5
	if entity_type == "coin" or entity_type == "shield_orb" or entity_type == "magnet_orb":
		position.y = 0.85 + sin(bob_phase) * 0.25

	for p in _spin_parts:
		if entity_type == "coin":
			p.rotate_object_local(Vector3(0, 1, 0), delta * 4.5)
		elif entity_type == "sentinel_drone":
			p.rotate_y(delta * 14.0)
		elif entity_type == "fire_barrier":
			p.rotate_z(delta * 6.0)