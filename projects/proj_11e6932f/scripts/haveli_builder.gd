class_name HaveliBuilder
extends RefCounted

const InteractableScript := preload("res://scripts/interactable.gd")

const WALL_HEIGHT: float = 4.2
const WALL_THICK: float = 0.3
const DOOR_WIDTH: float = 1.4
const DOOR_HEIGHT: float = 2.4

var flicker_lights: Array[OmniLight3D] = []
var spawn_position: Vector3 = Vector3(0.0, 0.0, 2.8)
var doors: Array[Node3D] = []
var hide_spots: Array[Node3D] = []
var fuse_box: Node3D = null
var fuse_item: Node3D = null
var key_item: Node3D = null
var exit_door: Node3D = null

var _root: Node3D = null

var _mat_floor: StandardMaterial3D
var _mat_ceiling: StandardMaterial3D
var _mat_wall: StandardMaterial3D
var _mat_trim: StandardMaterial3D
var _mat_wood: StandardMaterial3D
var _mat_door: StandardMaterial3D
var _mat_iron: StandardMaterial3D
var _mat_gold: StandardMaterial3D
var _mat_bedsheet: StandardMaterial3D
var _mat_paper: StandardMaterial3D
var _mat_outside: StandardMaterial3D
var _mat_wax: StandardMaterial3D
var _mat_flame: StandardMaterial3D
var _mat_fuse: StandardMaterial3D
var _mat_fuse_box: StandardMaterial3D
var _mat_status_red: StandardMaterial3D
var _mat_painting_a: StandardMaterial3D
var _mat_painting_b: StandardMaterial3D
var _mat_carpet: StandardMaterial3D


func build(root: Node3D) -> void:
	_root = root
	flicker_lights.clear()
	doors.clear()
	hide_spots.clear()
	fuse_box = null
	fuse_item = null
	key_item = null
	exit_door = null

	_init_materials()
	_build_main_hall()
	_build_bedroom()
	_build_store_room()
	_build_study_room()
	_build_exit_hall()
	_build_doors()
	_build_props_and_items()
	_build_spawn_point()


func _make_mat(color: Color, roughness: float = 0.85, metallic: float = 0.0, use_noise: bool = false, noise_freq: float = 0.05) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if use_noise:
		var noise := FastNoiseLite.new()
		noise.frequency = noise_freq
		noise.fractal_octaves = 3
		var tex := NoiseTexture2D.new()
		tex.width = 128
		tex.height = 128
		tex.seamless = true
		tex.noise = noise
		var ramp := Gradient.new()
		ramp.set_color(0, color.darkened(0.22))
		ramp.set_color(1, color.lightened(0.1))
		tex.color_ramp = ramp
		mat.albedo_color = Color.WHITE
		mat.albedo_texture = tex
	return mat


func _init_materials() -> void:
	_mat_floor = _make_mat(Color(0.22, 0.17, 0.14, 1.0), 0.82, 0.04, true, 0.08)
	_mat_ceiling = _make_mat(Color(0.16, 0.13, 0.11, 1.0), 0.94, 0.0, true, 0.04)
	_mat_wall = _make_mat(Color(0.36, 0.28, 0.22, 1.0), 0.92, 0.0, true, 0.055)
	_mat_trim = _make_mat(Color(0.19, 0.12, 0.08, 1.0), 0.72, 0.05, true, 0.09)
	_mat_wood = _make_mat(Color(0.29, 0.18, 0.1, 1.0), 0.76, 0.02, true, 0.075)
	_mat_door = _make_mat(Color(0.24, 0.13, 0.07, 1.0), 0.68, 0.05, true, 0.07)
	_mat_iron = _make_mat(Color(0.15, 0.15, 0.17, 1.0), 0.45, 0.82)
	_mat_gold = _make_mat(Color(0.84, 0.65, 0.2, 1.0), 0.28, 0.88)
	_mat_bedsheet = _make_mat(Color(0.56, 0.5, 0.44, 1.0), 0.95, 0.0, true, 0.06)
	_mat_paper = _make_mat(Color(0.76, 0.71, 0.6, 1.0), 0.9, 0.0)
	_mat_outside = _make_mat(Color(0.1, 0.13, 0.16, 1.0), 0.96, 0.0, true, 0.06)
	_mat_wax = _make_mat(Color(0.88, 0.82, 0.68, 1.0), 0.65, 0.0)
	_mat_carpet = _make_mat(Color(0.38, 0.1, 0.09, 1.0), 0.96, 0.0, true, 0.1)

	_mat_flame = StandardMaterial3D.new()
	_mat_flame.albedo_color = Color(1.0, 0.78, 0.28, 1.0)
	_mat_flame.emission_enabled = true
	_mat_flame.emission = Color(1.0, 0.62, 0.16, 1.0)
	_mat_flame.emission_energy_multiplier = 4.2
	_mat_flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_mat_fuse = StandardMaterial3D.new()
	_mat_fuse.albedo_color = Color(0.85, 0.92, 1.0, 1.0)
	_mat_fuse.emission_enabled = true
	_mat_fuse.emission = Color(0.45, 0.82, 1.0, 1.0)
	_mat_fuse.emission_energy_multiplier = 2.0
	_mat_fuse.roughness = 0.25
	_mat_fuse.metallic = 0.2

	_mat_fuse_box = _make_mat(Color(0.22, 0.24, 0.25, 1.0), 0.55, 0.68, true, 0.12)

	_mat_status_red = StandardMaterial3D.new()
	_mat_status_red.albedo_color = Color(0.95, 0.16, 0.12, 1.0)
	_mat_status_red.emission_enabled = true
	_mat_status_red.emission = Color(1.0, 0.14, 0.08, 1.0)
	_mat_status_red.emission_energy_multiplier = 2.8

	_mat_painting_a = _make_mat(Color(0.28, 0.18, 0.14, 1.0), 0.85, 0.0, true, 0.06)
	_mat_painting_b = _make_mat(Color(0.16, 0.2, 0.24, 1.0), 0.85, 0.0, true, 0.05)


func _build_main_hall() -> void:
	var room := Node3D.new()
	room.name = "MainHall"
	_root.add_child(room)

	_add_solid_box(room, "Floor", Vector3(0.0, -0.15, 0.0), Vector3(12.0, 0.3, 12.0), _mat_floor)
	_add_solid_box(room, "Ceiling", Vector3(0.0, WALL_HEIGHT + 0.15, 0.0), Vector3(12.0, 0.3, 12.0), _mat_ceiling)
	_add_visual_box(room, "HallCarpet", Vector3(0.0, 0.015, 0.0), Vector3(3.4, 0.03, 7.2), _mat_carpet)

	# West wall (X = -6), doorway at Z = 0
	_build_wall_with_door_z(room, "WestWall", -6.0, -6.0, 6.0, 0.0, DOOR_WIDTH, DOOR_HEIGHT)
	# East wall (X = 6), doorway at Z = 0
	_build_wall_with_door_z(room, "EastWall", 6.0, -6.0, 6.0, 0.0, DOOR_WIDTH, DOOR_HEIGHT)
	# South wall (Z = 6), doorway at X = 0
	_build_wall_with_door_x(room, "SouthWall", 6.0, -6.0, 6.0, 0.0, DOOR_WIDTH, DOOR_HEIGHT)
	# North wall (Z = -6), doorway at X = 0 (wider for Exit Hall)
	_build_wall_with_door_x(room, "NorthWall", -6.0, -6.0, 6.0, 0.0, 1.8, 2.6)

	# Decorative corner pillars
	var pillar_positions: Array[Vector3] = [
		Vector3(-5.5, WALL_HEIGHT * 0.5, -5.5),
		Vector3(5.5, WALL_HEIGHT * 0.5, -5.5),
		Vector3(-5.5, WALL_HEIGHT * 0.5, 5.5),
		Vector3(5.5, WALL_HEIGHT * 0.5, 5.5)
	]
	for i in range(pillar_positions.size()):
		_add_solid_box(room, "Pillar_%d" % i, pillar_positions[i], Vector3(0.55, WALL_HEIGHT, 0.55), _mat_trim)

	# Hanging warm lantern in center
	_add_visual_cylinder(room, "LanternChain", Vector3(0.0, 3.65, 0.0), 0.03, 1.1, _mat_iron)
	_add_visual_cylinder(room, "LanternBody", Vector3(0.0, 3.05, 0.0), 0.16, 0.28, _mat_gold)
	var hall_light := OmniLight3D.new()
	hall_light.name = "HallLanternLight"
	hall_light.position = Vector3(0.0, 2.95, 0.0)
	hall_light.light_color = Color(1.0, 0.72, 0.36, 1.0)
	hall_light.light_energy = 1.65
	hall_light.omni_range = 10.5
	hall_light.shadow_enabled = false
	room.add_child(hall_light)
	flicker_lights.append(hall_light)

	_build_framed_painting(room, "HallPaintingN1", Vector3(-3.2, 2.1, -5.8), 0.0, 1.2, 1.5, false)
	_build_framed_painting(room, "HallPaintingN2", Vector3(3.2, 2.1, -5.8), 0.0, 1.2, 1.5, true)
	_build_framed_painting(room, "HallPaintingS1", Vector3(-3.2, 2.1, 5.8), PI, 1.1, 1.4, true)
	_build_framed_painting(room, "HallPaintingS2", Vector3(3.2, 2.1, 5.8), PI, 1.1, 1.4, false)


func _build_bedroom() -> void:
	var room := Node3D.new()
	room.name = "Bedroom"
	_root.add_child(room)

	_add_solid_box(room, "Floor", Vector3(-9.0, -0.15, 0.0), Vector3(6.0, 0.3, 6.0), _mat_floor)
	_add_solid_box(room, "Ceiling", Vector3(-9.0, WALL_HEIGHT + 0.15, 0.0), Vector3(6.0, 0.3, 6.0), _mat_ceiling)
	_add_solid_box(room, "NorthWall", Vector3(-9.0, WALL_HEIGHT * 0.5, -3.0), Vector3(6.0, WALL_HEIGHT, WALL_THICK), _mat_wall)
	_add_solid_box(room, "SouthWall", Vector3(-9.0, WALL_HEIGHT * 0.5, 3.0), Vector3(6.0, WALL_HEIGHT, WALL_THICK), _mat_wall)
	_add_solid_box(room, "WestWall", Vector3(-12.0, WALL_HEIGHT * 0.5, 0.0), Vector3(WALL_THICK, WALL_HEIGHT, 6.3), _mat_wall)

	# Old wooden bed
	_add_solid_box(room, "BedFrame", Vector3(-10.5, 0.25, -1.7), Vector3(2.2, 0.5, 1.25), _mat_wood)
	_add_visual_box(room, "BedSheet", Vector3(-10.5, 0.55, -1.7), Vector3(2.05, 0.12, 1.12), _mat_bedsheet)
	_add_visual_box(room, "BedPillow", Vector3(-11.2, 0.66, -1.7), Vector3(0.45, 0.14, 0.85), _mat_paper)
	_add_visual_box(room, "Headboard", Vector3(-11.55, 0.78, -1.7), Vector3(0.12, 1.1, 1.3), _mat_trim)

	# Bedside table + candle
	_add_table(room, "BedsideTable", Vector3(-10.8, 0.0, 1.9), 0.9, 0.7, 0.75)
	_add_candle(room, "BedroomCandle", Vector3(-10.8, 0.75, 1.9), true, 1.25)

	_build_framed_painting(room, "BedroomPortrait", Vector3(-11.82, 2.05, 0.0), PI * 0.5, 1.1, 1.35, false)


func _build_store_room() -> void:
	var room := Node3D.new()
	room.name = "StoreRoom"
	_root.add_child(room)

	_add_solid_box(room, "Floor", Vector3(0.0, -0.15, 8.5), Vector3(8.0, 0.3, 5.0), _mat_floor)
	_add_solid_box(room, "Ceiling", Vector3(0.0, WALL_HEIGHT + 0.15, 8.5), Vector3(8.0, 0.3, 5.0), _mat_ceiling)
	_add_solid_box(room, "WestWall", Vector3(-4.0, WALL_HEIGHT * 0.5, 8.5), Vector3(WALL_THICK, WALL_HEIGHT, 5.3), _mat_wall)
	_add_solid_box(room, "EastWall", Vector3(4.0, WALL_HEIGHT * 0.5, 8.5), Vector3(WALL_THICK, WALL_HEIGHT, 5.3), _mat_wall)
	_add_solid_box(room, "SouthWall", Vector3(0.0, WALL_HEIGHT * 0.5, 11.0), Vector3(8.3, WALL_HEIGHT, WALL_THICK), _mat_wall)

	# Crates & shelves
	_add_solid_box(room, "Crate1", Vector3(-2.7, 0.45, 9.6), Vector3(1.1, 0.9, 1.1), _mat_wood)
	_add_solid_box(room, "Crate2", Vector3(-2.6, 1.25, 9.7), Vector3(0.75, 0.7, 0.75), _mat_trim)
	_add_solid_box(room, "Shelf", Vector3(2.9, 1.1, 8.6), Vector3(0.7, 2.2, 2.6), _mat_trim)
	_add_solid_box(room, "StoreTable", Vector3(0.0, 0.38, 9.7), Vector3(1.6, 0.76, 0.85), _mat_wood)
	_add_candle(room, "StoreCandle", Vector3(-0.52, 0.76, 9.7), true, 1.25)


func _build_study_room() -> void:
	var room := Node3D.new()
	room.name = "StudyRoom"
	_root.add_child(room)

	_add_solid_box(room, "Floor", Vector3(9.0, -0.15, 0.0), Vector3(6.0, 0.3, 6.0), _mat_floor)
	_add_solid_box(room, "Ceiling", Vector3(9.0, WALL_HEIGHT + 0.15, 0.0), Vector3(6.0, 0.3, 6.0), _mat_ceiling)
	_add_solid_box(room, "NorthWall", Vector3(9.0, WALL_HEIGHT * 0.5, -3.0), Vector3(6.0, WALL_HEIGHT, WALL_THICK), _mat_wall)
	_add_solid_box(room, "SouthWall", Vector3(9.0, WALL_HEIGHT * 0.5, 3.0), Vector3(6.0, WALL_HEIGHT, WALL_THICK), _mat_wall)
	_add_solid_box(room, "EastWall", Vector3(12.0, WALL_HEIGHT * 0.5, 0.0), Vector3(WALL_THICK, WALL_HEIGHT, 6.3), _mat_wall)

	_add_table(room, "StudyDesk", Vector3(10.0, 0.0, 0.0), 1.0, 1.8, 0.78)
	_add_candle(room, "StudyCandle", Vector3(10.0, 0.78, -0.6), true, 1.35)
	_add_solid_box(room, "Bookcase", Vector3(9.0, 1.15, 2.5), Vector3(2.2, 2.3, 0.6), _mat_trim)
	_build_framed_painting(room, "StudyPortrait", Vector3(11.82, 2.1, 0.0), -PI * 0.5, 1.4, 1.7, false)


func _build_exit_hall() -> void:
	var room := Node3D.new()
	room.name = "ExitHall"
	_root.add_child(room)

	_add_solid_box(room, "Floor", Vector3(0.0, -0.15, -8.75), Vector3(7.0, 0.3, 5.5), _mat_floor)
	_add_solid_box(room, "Ceiling", Vector3(0.0, WALL_HEIGHT + 0.15, -8.75), Vector3(7.0, 0.3, 5.5), _mat_ceiling)
	_add_solid_box(room, "WestWall", Vector3(-3.5, WALL_HEIGHT * 0.5, -8.75), Vector3(WALL_THICK, WALL_HEIGHT, 5.8), _mat_wall)
	_add_solid_box(room, "EastWall", Vector3(3.5, WALL_HEIGHT * 0.5, -8.75), Vector3(WALL_THICK, WALL_HEIGHT, 5.8), _mat_wall)
	_build_wall_with_door_x(room, "NorthExitWall", -11.5, -3.5, 3.5, 0.0, 1.9, 2.6)

	_add_candle(room, "ExitCandleW", Vector3(-2.4, 1.1, -10.6), true, 1.1)
	_add_candle(room, "ExitCandleE", Vector3(2.4, 1.1, -10.6), true, 1.1)

	# Outdoor moonlit courtyard beyond the exit door
	_add_solid_box(room, "OutsideGround", Vector3(0.0, -0.15, -15.5), Vector3(14.0, 0.3, 8.0), _mat_outside)
	var moon_glow := OmniLight3D.new()
	moon_glow.name = "EscapeMoonGlow"
	moon_glow.position = Vector3(0.0, 3.5, -14.0)
	moon_glow.light_color = Color(0.55, 0.72, 1.0, 1.0)
	moon_glow.light_energy = 1.6
	moon_glow.omni_range = 14.0
	moon_glow.shadow_enabled = false
	room.add_child(moon_glow)


func _build_doors() -> void:
	_create_door("Door_Bedroom", Vector3(-6.0, 0.0, 0.0), DOOR_WIDTH, DOOR_HEIGHT, true, false, 1.55)
	_create_door("Door_Study", Vector3(6.0, 0.0, 0.0), DOOR_WIDTH, DOOR_HEIGHT, true, false, -1.55)
	_create_door("Door_StoreRoom", Vector3(0.0, 0.0, 6.0), DOOR_WIDTH, DOOR_HEIGHT, false, false, 1.55)
	_create_door("Door_ExitHall", Vector3(0.0, 0.0, -6.0), 1.8, 2.6, false, false, -1.55)
	_create_door("Door_MainExit", Vector3(0.0, 0.0, -11.5), 1.9, 2.6, false, true, -1.65)


func _build_props_and_items() -> void:
	# Center table in Main Hall
	_add_table(_root, "HallCenterTable", Vector3(-2.6, 0.0, -1.8), 1.5, 0.9, 0.78)
	_add_candle(_root, "HallTableCandle1", Vector3(-2.95, 0.78, -1.8), true, 0.95)
	_add_candle(_root, "HallTableCandle2", Vector3(-2.25, 0.78, -1.8), false, 0.0)

	# Fuse pickup inside Store Room
	_create_fuse_item(Vector3(0.25, 0.92, 9.7))

	# Golden Key pickup inside Study Room
	_create_key_item(Vector3(10.0, 0.96, 0.15))

	# Fuse Box on East wall of Exit Hall
	_create_fuse_box(Vector3(3.26, 1.45, -8.8))

	# Hiding spots (Wooden Almira / Wardrobe)
	_create_hide_spot("HideAlmira_Hall", Vector3(-4.8, 0.0, -4.8), Vector3(0.0, 0.0, 1.0), 0.0, "Almira Mein Chhupo")
	_create_hide_spot("HideAlmira_Study", Vector3(8.5, 0.0, -2.3), Vector3(0.0, 0.0, 1.0), 0.0, "Almira Mein Chhupo")


func _build_spawn_point() -> void:
	var spawn := Node3D.new()
	spawn.name = "SpawnPoint"
	spawn.position = spawn_position
	spawn.add_to_group("spawn")
	_root.add_child(spawn)


func _build_wall_with_door_x(parent: Node3D, w_name: String, z_pos: float, x_min: float, x_max: float, door_x: float, door_w: float, door_h: float) -> void:
	var left_end: float = door_x - door_w * 0.5
	var right_start: float = door_x + door_w * 0.5
	var left_len: float = left_end - x_min
	var right_len: float = x_max - right_start
	if left_len > 0.05:
		_add_solid_box(parent, w_name + "_L", Vector3(x_min + left_len * 0.5, WALL_HEIGHT * 0.5, z_pos), Vector3(left_len, WALL_HEIGHT, WALL_THICK), _mat_wall)
	if right_len > 0.05:
		_add_solid_box(parent, w_name + "_R", Vector3(right_start + right_len * 0.5, WALL_HEIGHT * 0.5, z_pos), Vector3(right_len, WALL_HEIGHT, WALL_THICK), _mat_wall)
	var lintel_h: float = WALL_HEIGHT - door_h
	if lintel_h > 0.05:
		_add_solid_box(parent, w_name + "_Top", Vector3(door_x, door_h + lintel_h * 0.5, z_pos), Vector3(door_w + 0.04, lintel_h, WALL_THICK), _mat_wall)

	# Door frame trim
	var frame_depth: float = WALL_THICK + 0.08
	_add_visual_box(parent, w_name + "_FrameL", Vector3(left_end, door_h * 0.5, z_pos), Vector3(0.08, door_h, frame_depth), _mat_trim)
	_add_visual_box(parent, w_name + "_FrameR", Vector3(right_start, door_h * 0.5, z_pos), Vector3(0.08, door_h, frame_depth), _mat_trim)
	_add_visual_box(parent, w_name + "_FrameT", Vector3(door_x, door_h, z_pos), Vector3(door_w + 0.14, 0.09, frame_depth), _mat_trim)


func _build_wall_with_door_z(parent: Node3D, w_name: String, x_pos: float, z_min: float, z_max: float, door_z: float, door_w: float, door_h: float) -> void:
	var back_end: float = door_z - door_w * 0.5
	var front_start: float = door_z + door_w * 0.5
	var back_len: float = back_end - z_min
	var front_len: float = z_max - front_start
	if back_len > 0.05:
		_add_solid_box(parent, w_name + "_B", Vector3(x_pos, WALL_HEIGHT * 0.5, z_min + back_len * 0.5), Vector3(WALL_THICK, WALL_HEIGHT, back_len), _mat_wall)
	if front_len > 0.05:
		_add_solid_box(parent, w_name + "_F", Vector3(x_pos, WALL_HEIGHT * 0.5, front_start + front_len * 0.5), Vector3(WALL_THICK, WALL_HEIGHT, front_len), _mat_wall)
	var lintel_h: float = WALL_HEIGHT - door_h
	if lintel_h > 0.05:
		_add_solid_box(parent, w_name + "_Top", Vector3(x_pos, door_h + lintel_h * 0.5, door_z), Vector3(WALL_THICK, lintel_h, door_w + 0.04), _mat_wall)

	# Door frame trim
	var frame_depth: float = WALL_THICK + 0.08
	_add_visual_box(parent, w_name + "_FrameB", Vector3(x_pos, door_h * 0.5, back_end), Vector3(frame_depth, door_h, 0.08), _mat_trim)
	_add_visual_box(parent, w_name + "_FrameF", Vector3(x_pos, door_h * 0.5, front_start), Vector3(frame_depth, door_h, 0.08), _mat_trim)
	_add_visual_box(parent, w_name + "_FrameT", Vector3(x_pos, door_h, door_z), Vector3(frame_depth, 0.09, door_w + 0.14), _mat_trim)


func _add_solid_box(parent: Node3D, b_name: String, pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = b_name
	body.position = pos
	parent.add_child(body)

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "MeshInstance3D"
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	return body


func _add_visual_box(parent: Node3D, b_name: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = b_name
	mesh_inst.position = pos
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	parent.add_child(mesh_inst)
	return mesh_inst


func _add_visual_cylinder(parent: Node3D, c_name: String, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = c_name
	mesh_inst.position = pos
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 16
	mesh_inst.mesh = cyl
	mesh_inst.material_override = mat
	parent.add_child(mesh_inst)
	return mesh_inst


func _build_framed_painting(parent: Node3D, p_name: String, pos: Vector3, rot_y: float, width: float, height: float, alt_style: bool) -> void:
	var frame := Node3D.new()
	frame.name = p_name
	frame.position = pos
	frame.rotation = Vector3(0.0, rot_y, 0.0)
	parent.add_child(frame)

	var canvas_mat: StandardMaterial3D = _mat_painting_b if alt_style else _mat_painting_a
	_add_visual_box(frame, "Backing", Vector3(0.0, 0.0, 0.0), Vector3(width + 0.14, height + 0.14, 0.05), _mat_trim)
	_add_visual_box(frame, "Canvas", Vector3(0.0, 0.0, 0.03), Vector3(width, height, 0.02), canvas_mat)
	# Silhouette figure hint for vintage portrait feel
	_add_visual_box(frame, "SilhouetteBody", Vector3(0.0, -height * 0.14, 0.042), Vector3(width * 0.42, height * 0.45, 0.01), _mat_iron)
	_add_visual_cylinder(frame, "SilhouetteHead", Vector3(0.0, height * 0.16, 0.045), minf(width, height) * 0.11, 0.015, _mat_paper)
	frame.get_node("SilhouetteHead").rotation = Vector3(PI * 0.5, 0.0, 0.0)

	# Outer gold fillet bars
	var t: float = 0.05
	_add_visual_box(frame, "BorderTop", Vector3(0.0, height * 0.5 + t * 0.5, 0.035), Vector3(width + t * 2.0, t, 0.03), _mat_gold)
	_add_visual_box(frame, "BorderBottom", Vector3(0.0, -height * 0.5 - t * 0.5, 0.035), Vector3(width + t * 2.0, t, 0.03), _mat_gold)
	_add_visual_box(frame, "BorderLeft", Vector3(-width * 0.5 - t * 0.5, 0.0, 0.035), Vector3(t, height, 0.03), _mat_gold)
	_add_visual_box(frame, "BorderRight", Vector3(width * 0.5 + t * 0.5, 0.0, 0.035), Vector3(t, height, 0.03), _mat_gold)


func _add_table(parent: Node3D, t_name: String, pos: Vector3, width: float, depth: float, height: float) -> Node3D:
	var table := Node3D.new()
	table.name = t_name
	table.position = pos
	parent.add_child(table)

	var top_thick: float = 0.07
	var leg_h: float = maxf(0.1, height - top_thick)
	var leg_size: float = 0.08
	var lx: float = maxf(0.05, width * 0.5 - 0.1)
	var lz: float = maxf(0.05, depth * 0.5 - 0.1)

	_add_solid_box(table, "TableTop", Vector3(0.0, height - top_thick * 0.5, 0.0), Vector3(width, top_thick, depth), _mat_wood)
	_add_solid_box(table, "LegFL", Vector3(-lx, leg_h * 0.5, -lz), Vector3(leg_size, leg_h, leg_size), _mat_trim)
	_add_solid_box(table, "LegFR", Vector3(lx, leg_h * 0.5, -lz), Vector3(leg_size, leg_h, leg_size), _mat_trim)
	_add_solid_box(table, "LegBL", Vector3(-lx, leg_h * 0.5, lz), Vector3(leg_size, leg_h, leg_size), _mat_trim)
	_add_solid_box(table, "LegBR", Vector3(lx, leg_h * 0.5, lz), Vector3(leg_size, leg_h, leg_size), _mat_trim)
	return table


func _add_candle(parent: Node3D, c_name: String, pos: Vector3, lit: bool, light_energy: float) -> Node3D:
	var candle := Node3D.new()
	candle.name = c_name
	candle.position = pos
	parent.add_child(candle)

	# Brass holder plate + wax cylinder
	_add_visual_cylinder(candle, "Holder", Vector3(0.0, 0.015, 0.0), 0.08, 0.03, _mat_gold)
	_add_visual_cylinder(candle, "Wax", Vector3(0.0, 0.11, 0.0), 0.032, 0.16, _mat_wax)
	_add_visual_cylinder(candle, "Wick", Vector3(0.0, 0.2, 0.0), 0.005, 0.025, _mat_iron)

	if lit and light_energy > 0.0:
		var flame := _add_visual_cylinder(candle, "Flame", Vector3(0.0, 0.228, 0.0), 0.014, 0.042, _mat_flame)
		flame.name = "Flame"
		var light := OmniLight3D.new()
		light.name = "CandleLight"
		light.position = Vector3(0.0, 0.34, 0.0)
		light.light_color = Color(1.0, 0.66, 0.28, 1.0)
		light.light_energy = light_energy
		light.omni_range = 6.2
		light.shadow_enabled = false
		candle.add_child(light)
		flicker_lights.append(light)

	return candle


func _create_door(d_name: String, pos: Vector3, width: float, height: float, along_z: bool, is_exit_door: bool, open_angle: float) -> Node3D:
	var hinge := Node3D.new()
	hinge.name = d_name
	if along_z:
		hinge.position = pos + Vector3(0.0, 0.0, -width * 0.5)
	else:
		hinge.position = pos + Vector3(-width * 0.5, 0.0, 0.0)
	hinge.add_to_group("doors")
	_root.add_child(hinge)

	var panel_offset: Vector3
	var panel_size: Vector3
	var handle_offset_a: Vector3
	var handle_offset_b: Vector3

	if along_z:
		panel_offset = Vector3(0.0, height * 0.5, width * 0.5)
		panel_size = Vector3(0.09, height, maxf(0.2, width - 0.04))
		handle_offset_a = Vector3(-0.08, height * 0.44, width * 0.82)
		handle_offset_b = Vector3(0.08, height * 0.44, width * 0.82)
	else:
		panel_offset = Vector3(width * 0.5, height * 0.5, 0.0)
		panel_size = Vector3(maxf(0.2, width - 0.04), height, 0.09)
		handle_offset_a = Vector3(width * 0.82, height * 0.44, -0.08)
		handle_offset_b = Vector3(width * 0.82, height * 0.44, 0.08)

	var door_node: Node3D = InteractableScript.new()
	door_node.name = "Interactable"
	door_node.position = panel_offset
	door_node.add_to_group("interactables")
	door_node.add_to_group("doors")
	hinge.add_child(door_node)

	# Ensure physics collision exists regardless of Interactable base class
	var collider_parent: Node3D = door_node
	if not (door_node is CollisionObject3D):
		var static_body := StaticBody3D.new()
		static_body.name = "DoorBody"
		door_node.add_child(static_body)
		collider_parent = static_body

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = panel_size
	col.shape = shape
	collider_parent.add_child(col)

	var panel_mat: StandardMaterial3D = _mat_trim if is_exit_door else _mat_door
	_add_visual_box(door_node, "DoorPanel", Vector3.ZERO, panel_size, panel_mat)

	# Decorative raised bands
	if along_z:
		_add_visual_box(door_node, "BandTop", Vector3(0.0, height * 0.25, 0.0), Vector3(0.11, 0.08, width * 0.82), _mat_iron)
		_add_visual_box(door_node, "BandBot", Vector3(0.0, -height * 0.25, 0.0), Vector3(0.11, 0.08, width * 0.82), _mat_iron)
	else:
		_add_visual_box(door_node, "BandTop", Vector3(0.0, height * 0.25, 0.0), Vector3(width * 0.82, 0.08, 0.11), _mat_iron)
		_add_visual_box(door_node, "BandBot", Vector3(0.0, -height * 0.25, 0.0), Vector3(width * 0.82, 0.08, 0.11), _mat_iron)

	# Door handles (local to hinge)
	var