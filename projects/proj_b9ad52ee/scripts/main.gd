extends Node3D

const WALL_HEIGHT := 3.4
const WALL_THICK := 0.28

var _mat_wall: StandardMaterial3D
var _mat_floor: StandardMaterial3D
var _mat_ceiling: StandardMaterial3D
var _mat_wood_prop: StandardMaterial3D
var _mat_gold: StandardMaterial3D
var _mat_fuse: StandardMaterial3D
var _mat_exit_door: StandardMaterial3D

func _ready() -> void:
	Engine.max_fps = 60
	get_tree().paused = false
	_create_materials()
	_setup_environment()
	_build_haveli_rooms()
	_build_props_and_items()
	var player := _spawn_player()
	_spawn_monster()

	var hud_script := load("res://scripts/hud.gd")
	var hud: CanvasLayer = hud_script.new()
	add_child(hud)
	hud.bind_player(player)
	hud.play_voice_line("intro_wakeup", "Yeh darwaza band hai... mujhe chupchap haveli ki sunehri chabi dhoondhni hogi!")

func load_glb_or_fallback(glb_path: String, fallback_builder: Callable) -> Node3D:
	if ResourceLoader.exists(glb_path):
		var res = load(glb_path)
		if res is PackedScene:
			var inst = res.instantiate()
			if inst != null:
				return inst
	return fallback_builder.call()

func _create_materials() -> void:
	_mat_wall = StandardMaterial3D.new()
	_mat_wall.albedo_color = Color(0.24, 0.20, 0.17)
	_mat_wall.roughness = 0.92

	_mat_floor = StandardMaterial3D.new()
	_mat_floor.albedo_color = Color(0.16, 0.12, 0.09)
	_mat_floor.roughness = 0.85

	_mat_ceiling = StandardMaterial3D.new()
	_mat_ceiling.albedo_color = Color(0.11, 0.09, 0.08)
	_mat_ceiling.roughness = 0.95

	_mat_wood_prop = StandardMaterial3D.new()
	_mat_wood_prop.albedo_color = Color(0.32, 0.20, 0.11)
	_mat_wood_prop.roughness = 0.78

	_mat_gold = StandardMaterial3D.new()
	_mat_gold.albedo_color = Color(1.0, 0.82, 0.18)
	_mat_gold.metallic = 0.85
	_mat_gold.roughness = 0.25
	_mat_gold.emission_enabled = true
	_mat_gold.emission = Color(0.45, 0.34, 0.04)

	_mat_fuse = StandardMaterial3D.new()
	_mat_fuse.albedo_color = Color(0.2, 0.85, 0.95)
	_mat_fuse.emission_enabled = true
	_mat_fuse.emission = Color(0.08, 0.45, 0.6)

	_mat_exit_door = StandardMaterial3D.new()
	_mat_exit_door.albedo_color = Color(0.38, 0.14, 0.09)
	_mat_exit_door.metallic = 0.25
	_mat_exit_door.roughness = 0.65

func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.11, 0.10, 0.13)
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color(0.03, 0.03, 0.04)
	env.fog_density = 0.045
	env.volumetric_fog_enabled = false
	we.environment = env
	add_child(we)

func _add_solid_box(center: Vector3, size: Vector3, mat: Material, parent_node: Node3D = self) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = center
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	parent_node.add_child(body)
	return body

func _add_wall_with_doorway_x(x_pos: float, z_min: float, z_max: float, door_z_min: float, door_z_max: float) -> void:
	var door_h := 2.45
	if door_z_min > z_min:
		var len_a := door_z_min - z_min
		_add_solid_box(Vector3(x_pos, WALL_HEIGHT * 0.5, z_min + len_a * 0.5), Vector3(WALL_THICK, WALL_HEIGHT, len_a), _mat_wall)
	if z_max > door_z_max:
		var len_b := z_max - door_z_max
		_add_solid_box(Vector3(x_pos, WALL_HEIGHT * 0.5, door_z_max + len_b * 0.5), Vector3(WALL_THICK, WALL_HEIGHT, len_b), _mat_wall)
	var door_w := door_z_max - door_z_min
	var top_h := WALL_HEIGHT - door_h
	_add_solid_box(Vector3(x_pos, door_h + top_h * 0.5, (door_z_min + door_z_max) * 0.5), Vector3(WALL_THICK, top_h, door_w), _mat_wall)

func _add_wall_with_doorway_z(z_pos: float, x_min: float, x_max: float, door_x_min: float, door_x_max: float) -> void:
	var door_h := 2.45
	if door_x_min > x_min:
		var len_a := door_x_min - x_min
		_add_solid_box(Vector3(x_min + len_a * 0.5, WALL_HEIGHT * 0.5, z_pos), Vector3(len_a, WALL_HEIGHT, WALL_THICK), _mat_wall)
	if x_max > door_x_max:
		var len_b := x_max - door_x_max
		_add_solid_box(Vector3(door_x_max + len_b * 0.5, WALL_HEIGHT * 0.5, z_pos), Vector3(len_b, WALL_HEIGHT, WALL_THICK), _mat_wall)
	var door_w := door_x_max - door_x_min
	var top_h := WALL_HEIGHT - door_h
	_add_solid_box(Vector3((door_x_min + door_x_max) * 0.5, door_h + top_h * 0.5, z_pos), Vector3(door_w, top_h, WALL_THICK), _mat_wall)

func _add_room_light(pos: Vector3, col: Color, energy: float, light_range: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = col
	light.light_energy = energy
	light.omni_range = light_range
	light.shadow_enabled = false
	add_child(light)

func _build_havel