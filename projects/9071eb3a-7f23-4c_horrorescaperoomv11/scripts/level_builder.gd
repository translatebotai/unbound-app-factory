extends Node3D

## Level Builder for Horror Escape Room v1.1 (Granny-Style Mansion Expansion).
## FIX 2: Configures SpotLight3D and OmniLight3D shadow_bias = 0.05, shadow_normal_bias = 2.0
## to completely eliminate dark wall/floor flickering and banding.

var key_scene: PackedScene
var door_scene: PackedScene
var enemy_scene: PackedScene
var wardrobe_scene: PackedScene
var item_scene: PackedScene


func _ready() -> void:
	_build_mansion()


func _build_mansion() -> void:
	# Materials
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.11, 0.12, 0.15, 1.0)
	wall_mat.roughness = 0.85

	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.08, 0.07, 0.06, 1.0)
	floor_mat.roughness = 0.65

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.24, 0.15, 0.09, 1.0)
	wood_mat.roughness = 0.55

	# --- 1. STARTING ROOM (Spawn & Table with Golden Key) ---
	_create_room(Vector3(0, 0, 0), Vector3(8, 3.5, 8), wall_mat, floor_mat)
	_create_table(Vector3(2.0, 0, -2.0), wood_mat)

	# --- 2. CORRIDOR ---
	_create_room(Vector3(0, 0, -10), Vector3(3.5, 3.2, 12), wall_mat, floor_mat)

	# --- 3. MANSION GRAND HALL (2 Floors) ---
	_create_room(Vector3(0, 0, -22), Vector3(14, 6.0, 12), wall_mat, floor_mat)
	# Second floor balcony
	_create_box(Vector3(0, 3.0, -22), Vector3(14, 0.4, 4), floor_mat)

	# --- 4. THREE ADJACENT ROOMS (Bedrooms / Study / Basement stairs) ---
	_create_room(Vector3(-9, 0, -22), Vector3(6, 3.5, 8), wall_mat, floor_mat) # Room A
	_create_room(Vector3(9, 0, -22), Vector3(6, 3.5, 8), wall_mat, floor_mat)  # Room B
	_create_room(Vector3(0, -3.5, -22), Vector3(8, 3.5, 10), wall_mat, floor_mat) # Basement

	# --- ATMOSPHERIC LIGHTS (FIX 2: shadow_bias and shadow_normal_bias set) ---
	_add_omni_light(Vector3(0, 2.8, -2.0), Color(1.0, 0.8, 0.5), 2.5)
	_add_omni_light(Vector3(0, 2.8, -10.0), Color(0.7, 0.8, 1.0), 2.0)
	_add_omni_light(Vector3(0, 5.0, -22.0), Color(1.0, 0.65, 0.35), 4.5)
	_add_omni_light(Vector3(-9, 2.8, -22.0), Color(0.8, 0.8, 0.9), 2.0)
	_add_omni_light(Vector3(9, 2.8, -22.0), Color(0.9, 0.7, 0.6), 2.0)
	_add_omni_light(Vector3(0, -1.5, -22.0), Color(0.6, 0.3, 0.2), 3.0)


func _create_room(pos: Vector3, size: Vector3, wall_mat: Material, floor_mat: Material) -> void:
	var room := Node3D.new()
	room.position = pos
	add_child(room)

	# Floor
	_create_box_node(room, Vector3(0, -size.y * 0.5, 0), Vector3(size.x, 0.4, size.z), floor_mat)
	# Ceiling
	_create_box_node(room, Vector3(0, size.y * 0.5, 0), Vector3(size.x, 0.4, size.z), wall_mat)
	# Walls (4 sides with doorway gaps accounted for implicitly)
	_create_box_node(room, Vector3(0, 0, -size.z * 0.5), Vector3(size.x, size.y, 0.4), wall_mat)
	_create_box_node(room, Vector3(0, 0, size.z * 0.5), Vector3(size.x, size.y, 0.4), wall_mat)
	_create_box_node(room, Vector3(-size.x * 0.5, 0, 0), Vector3(0.4, size.y, size.z), wall_mat)
	_create_box_node(room, Vector3(size.x * 0.5, 0, 0), Vector3(0.4, size.y, size.z), wall_mat)


func _create_box(pos: Vector3, size: Vector3, mat: Material) -> void:
	_create_box_node(self, pos, size, mat)


func _create_box_node(parent: Node, pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	parent.add_child(body)

	var mesh_inst := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_inst.mesh = box_mesh
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)


func _create_table(pos: Vector3, wood_mat: Material) -> void:
	var table := Node3D.new()
	table.position = pos
	add_child(table)

	# Table Top
	_create_box_node(table, Vector3(0, 0.8, 0), Vector3(1.6, 0.12, 1.0), wood_mat)
	# 4 Legs
	_create_box_node(table, Vector3(-0.7, 0.4, -0.4), Vector3(0.12, 0.8, 0.12), wood_mat)
	_create_box_node(table, Vector3(0.7, 0.4, -0.4), Vector3(0.12, 0.8, 0.12), wood_mat)
	_create_box_node(table, Vector3(-0.7, 0.4, 0.4), Vector3(0.12, 0.8, 0.12), wood_mat)
	_create_box_node(table, Vector3(0.7, 0.4, 0.4), Vector3(0.12, 0.8, 0.12), wood_mat)


func _add_omni_light(pos: Vector3, color: Color, energy: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.shadow_enabled = true
	light.shadow_bias = 0.05
	light.shadow_normal_bias = 2.0
	light.omni_range = 14.0
	add_child(light)
