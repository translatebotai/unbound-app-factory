class_name RoadMath
extends RefCounted

const ROUTE_LENGTH: float = 5500.0
const ROAD_HALF_WIDTH: float = 10.5

# Narmada River Bridge span (bus climbs 7.5m high over the river!)
const BRIDGE_START_Z: float = 2420.0
const BRIDGE_DECK_START_Z: float = 2560.0
const BRIDGE_DECK_END_Z: float = 2760.0
const BRIDGE_END_Z: float = 2900.0
const BRIDGE_HEIGHT: float = 7.5

static func get_center_x(z: float) -> float:
	# Smooth start & finish straight sections
	var start_blend: float = smoothstep(140.0, 420.0, z)
	var end_blend: float = 1.0 - smoothstep(5050.0, 5350.0, z)
	var mask: float = start_blend * end_blend

	# Gentle highway S-curves (easy & fun to steer a 10m bus!)
	var c1: float = sin((z - 140.0) * 0.0024) * 52.0
	var c2: float = sin((z - 600.0) * 0.0052) * 22.0
	return (c1 + c2) * mask

static func get_elevation_y(z: float) -> float:
	if z <= BRIDGE_START_Z or z >= BRIDGE_END_Z:
		return 0.0
	if z < BRIDGE_DECK_START_Z:
		var t_up: float = (z - BRIDGE_START_Z) / (BRIDGE_DECK_START_Z - BRIDGE_START_Z)
		return smoothstep(0.0, 1.0, t_up) * BRIDGE_HEIGHT
	if z <= BRIDGE_DECK_END_Z:
		return BRIDGE_HEIGHT
	var t_down: float = (z - BRIDGE_DECK_END_Z) / (BRIDGE_END_Z - BRIDGE_DECK_END_Z)
	return (1.0 - smoothstep(0.0, 1.0, t_down)) * BRIDGE_HEIGHT

static func get_road_yaw(z: float) -> float:
	var dz: float = 2.0
	var dx: float = get_center_x(z + dz) - get_center_x(z - dz)
	return atan2(dx, dz * 2.0)

static func get_road_pitch(z: float) -> float:
	var dz: float = 2.0
	var dy: float = get_elevation_y(z + dz) - get_elevation_y(z - dz)
	return atan2(dy, dz * 2.0)

static func get_road_transform(z: float) -> Transform3D:
	var origin := Vector3(get_center_x(z), get_elevation_y(z), z)
	var yaw: float = get_road_yaw(z)
	var basis := Basis(Vector3.UP, yaw)
	return Transform3D(basis, origin)

static func road_to_world(z: float, lateral_x: float, y_offset: float = 0.0) -> Vector3:
	# lateral_x > 0 is Left side (+X in road frame), lateral_x < 0 is Right side (-X)
	var xf: Transform3D = get_road_transform(z)
	return xf * Vector3(lateral_x, y_offset, 0.0)

static func world_to_lateral(world_pos: Vector3) -> float:
	var xf: Transform3D = get_road_transform(world_pos.z)
	var local_p: Vector3 = xf.affine_inverse() * world_pos
	return local_p.x
