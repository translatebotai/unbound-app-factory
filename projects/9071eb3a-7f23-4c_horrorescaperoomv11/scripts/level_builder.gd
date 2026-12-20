extends Node3D

## Builds the dark room, wooden table, golden key, and exit door with zero shadow flicker.

const TextureFactory = preload("res://scripts/texture_factory.gd")

func _ready() -> void:
	_build_room()

func _build_room() -> void:
	var floor_mat = StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.12, 0.12, 0.15, 1)
	floor_mat.roughness = 0.8
	floor_mat.metallic = 0.1

	var wall_mat = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.08, 0.09, 0.12, 1)
	wall_mat.roughness = 0.9

	# Floor
	var floor_mesh = MeshInstance3D.new()
	var plane = BoxMesh.new()
	plane.size = Vector3(14.0, 0.4, 14.0)
	floor_mesh.mesh = plane
	floor_mesh.material_override = floor_mat
	floor_mesh.position = Vector3(0, -0.2, 0)
	
	var floor_body = StaticBody3D.new()
	var floor_shape = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(14.0, 0.4, 14.0)
	floor_shape.shape = box_shape
	floor_body.add_child(floor_shape)
	floor_mesh.add_child(floor_body)
	add_child(floor_mesh)

	# Ceiling
	var ceil_mesh = MeshInstance3D.new()
	ceil_mesh.mesh = plane
	ceil_mesh.material_override = wall_mat
	ceil_mesh.position = Vector3(0, 4.2, 0)
	var ceil_body = StaticBody3D.new()
	var ceil_shape = CollisionShape3D.new()
	var c_box = BoxShape3D.new()
	c_box.size = Vector3(14.0, 0.4, 14.0)
	ceil_shape.shape = c_box
	ceil_body.add_child(ceil_shape)
	ceil_mesh.add_child(ceil_body)
	add_child(ceil_mesh)

	# Walls
	_create_wall(Vector3(0, 2.0, -7.0), Vector3(14.0, 4.0, 0.4), wall_mat)
	_create_wall(Vector3(0, 2.0, 7.0), Vector3(14.0, 4.0, 0.4), wall_mat)
	_create_wall(Vector3(-7.0, 2.0, 0.0), Vector3(0.4, 4.0, 14.0), wall_mat)
	_create_wall(Vector3(7.0, 2.0, 0.0), Vector3(0.4, 4.0, 14.0), wall_mat)

	# Corridor leading to exit
	_create_wall(Vector3(-2.5, 2.0, -11.0), Vector3(9.0, 4.0, 0.4), wall_mat)
	_create_wall(Vector3(4.5, 2.0, -11.0), Vector3(5.0, 4.0, 0.4), wall_mat) # Gap for door at x=2.0
	_create_wall(Vector3(-5.0, 2.0, -9.0), Vector3(0.4, 4.0, 4.0), wall_mat)
	_create_wall(Vector3(7.0, 2.0, -9.0), Vector3(0.4, 4.0, 4.0), wall_mat)

	# Wooden Table
	_create_table(Vector3(0, 0, -3.0))

	# Exit Door Frame
	_create_exit_door(Vector3(2.0, 0, -11.0))

	# Ambient OmniLight with zero flicker bias
	var room_light = OmniLight3D.new()
	room_light.light_color = Color(0.9, 0.85, 0.7, 1)
	room_light.light_energy = 0.6
	room_light.omni_range = 8.0
	room_light.shadow_enabled = true
	room_light.shadow_bias = 0.05
	room_light.shadow_normal_bias = 2.0
	room_light.position = Vector3(0, 3.5, 0)
	add_child(room_light)

func _create_wall(pos: Vector3, size: Vector3, mat: Material) -> void:
	var wall = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	wall.mesh = box
	wall.material_override = mat
	wall.position = pos

	var body = StaticBody3D.new()
	var shape = CollisionShape3D.new()
	var bshape = BoxShape3D.new()
	bshape.size = size
	shape.shape = bshape
	body.add_child(shape)
	wall.add_child(body)
	add_child(wall)

func _create_table(pos: Vector3) -> void:
	var table_root = Node3D.new()
	table_root.position = pos

	var wood_mat = StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.32, 0.18, 0.09, 1)
	wood_mat.roughness = 0.6

	# Top
	var top = MeshInstance3D.new()
	var top_mesh = BoxMesh.new()
	top_mesh.size = Vector3(1.6, 0.1, 1.0)
	top.mesh = top_mesh
	top.material_override = wood_mat
	top.position = Vector3(0, 0.9, 0)
	
	var body = StaticBody3D.new()
	var shape = CollisionShape3D.new()
	var bshape = BoxShape3D.new()
	bshape.size = Vector3(1.6, 0.9, 1.0)
	shape.shape = bshape
	body.add_child(shape)
	top.add_child(body)
	table_root.add_child(top)

	# Legs
	for x in [-0.7, 0.7]:
		for z in [-0.4, 0.4]:
			var leg = MeshInstance3D.new()
			var leg_mesh = CylinderMesh.new()
			leg_mesh.top_radius = 0.05
			leg_mesh.bottom_radius = 0.04
			leg_mesh.height = 0.9
			leg.mesh = leg_mesh
			leg.material_override = wood_mat
			leg.position = Vector3(x, 0.45, z)
			table_root.add_child(leg)

	add_child(table_root)

func _create_exit_door(pos: Vector3) -> void:
	var door_scene = preload("res://scripts/exit_door.gd")
	var door_area = door_scene.new()
	door_area.name = "ExitDoorArea"
	door_area.position = pos

	var col = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = Vector3(1.4, 2.6, 1.0)
	col.shape = box
	door_area.add_child(col)

	var door_mesh = MeshInstance3D.new()
	var dmesh = BoxMesh.new()
	dmesh.size = Vector3(1.2, 2.4, 0.15)
	door_mesh.mesh = dmesh
	
	var dmat = StandardMaterial3D.new()
	dmat.albedo_color = Color(0.24, 0.14, 0.08, 1)
	door_mesh.material_override = dmat
	door_area.add_child(door_mesh)

	add_child(door_area)
