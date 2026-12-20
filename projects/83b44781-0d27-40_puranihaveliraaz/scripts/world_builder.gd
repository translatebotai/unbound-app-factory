class_name WorldBuilder
extends Node3D

## Procedurally builds the 3-floor atmospheric 3D Haveli:
## - Ground Floor (Y = 0.0): Grand Hall, Main Exit Gate, Fuse Box, Kitchen (Crowbar), 2 Almirahs
## - Upper Floor (Y = 3.6): Wide Wooden Stairs UP, Bedroom (Basement Key), Study Room (Locked Safe -> Golden Key)
## - Basement (Y = -3.4): Locked Basement Door, Stairs DOWN, Dark Cellar (Main Power Fuse), 1 Almirah
## Every floor, ramp, wall, furniture piece, and door has matching StaticBody3D + CollisionShape3D.

var interactables: Array[Dictionary] = []
var lantern_lights: Array[OmniLight3D] = []
var fuse_box_led: MeshInstance3D
var basement_door_pivot: Node3D
var basement_door_collider: CollisionShape3D
var main_gate_pivot: Node3D
var main_gate_collider: CollisionShape3D
var safe_door_pivot: Node3D

var _pickup_nodes: Dictionary = {}
var _almirah_spots: Dictionary = {}

# Shared Materials (mobile gl_compatibility tuned)
var _mat_wall_stone: StandardMaterial3D
var _mat_wall_plaster: StandardMaterial3D
var _mat_wall_basement: StandardMaterial3D
var _mat_wood_floor: StandardMaterial3D
var _mat_wood_dark: StandardMaterial3D
var _mat_wood_trim: StandardMaterial3D
var _mat_tile_kitchen: StandardMaterial3D
var _mat_stone_floor: StandardMaterial3D
var _mat_ceiling: StandardMaterial3D
var _mat_metal_dark: StandardMaterial3D
var _mat_gold: StandardMaterial3D
var _mat_cyan_glow: StandardMaterial3D
var _mat_red_rug: StandardMaterial3D
var _mat_bed_cloth: StandardMaterial3D
var _mat_lantern_glass: StandardMaterial3D


func build_haveli() -> void:
	_init_materials()
	_build_environment()
	_build_ground_floor()
	_build_stairs_up()
	_build_upper_floor()
	_build_basement_stairs_and_cellar()
	_build_doors_and_props()
	_build_pickups()
	_build_lanterns()


func _init_materials() -> void:
	_mat_wall_stone = _make_mat(Color(0.28, 0.24, 0.21), 0.9, 0.05)
	_mat_wall_plaster = _make_mat(Color(0.36, 0.29, 0.23), 0.88, 0.02)
	_mat_wall_basement = _make_mat(Color(0.18, 0.19, 0.20), 0.95, 0.05)
	_mat_wood_floor = _make_mat(Color(0.26, 0.16, 0.09), 0.72, 0.05)
	_mat_wood_dark = _make_mat(Color(0.15, 0.09, 0.05), 0.68, 0.08)
	_mat_wood_trim = _make_mat(Color(0.34, 0.20, 0.10), 0.62, 0.08)
	_mat_tile_kitchen = _make_mat(Color(0.32, 0.29, 0.26), 0.65, 0.06)
	_mat_stone_floor = _make_mat(Color(0.16, 0.16, 0.17), 0.92, 0.06)
	_mat_ceiling = _make_mat(Color(0.14, 0.11, 0.09), 0.94, 0.0)
	_mat_metal_dark = _make_mat(Color(0.20, 0.22, 0.24), 0.45, 0.78)
	_mat_gold = _make_mat(Color(0.98, 0.78, 0.24), 0.25, 0.92, Color(0.85, 0.58, 0.12), 1.4)
	_mat_cyan_glow = _make_mat(Color(0.35, 0.92, 1.0), 0.25, 0.4, Color(0.20, 0.85, 1.0), 2.1)
	_mat_red_rug = _make_mat(Color(0.42, 0.10, 0.09), 0.95, 0.0)
	_mat_bed_cloth = _make_mat(Color(0.44, 0.34, 0.28), 0.92, 0.0)
	_mat_lantern_glass = _make_mat(Color(1.0, 0.78, 0.42), 0.2, 0.0, Color(1.0, 0.65, 0.22), 2.2)


func _make_mat(albedo: Color, rough: float, metal: float, emission: Color = Color(0, 0, 0), emit_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = rough
	m.metallic = metal
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emit_energy
	return m


func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.024, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.18, 0.16)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.08, 0.06, 0.055)
	env.fog_density = 0.024
	world_env.environment = env
	add_child(world_env)

	# Very subtle moonlight/fill DirectionalLight3D (no shadows to prevent mobile shadow flicker)
	var dir_light := DirectionalLight3D.new()
	dir_light.light_color = Color(0.55, 0.50, 0.68)
	dir_light.light_energy = 0.28
	dir_light.shadow_enabled = false
	dir_light.rotation_degrees = Vector3(-55, 35, 0)
	add_child(dir_light)


func _add_box(pos: Vector3, sz: Vector3, mat: Material, with_collision: bool = true, node_name: String = "Block") -> Node3D:
	var root := StaticBody3D.new() if with_collision else Node3D.new()
	root.name = node_name
	root.position = pos

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = sz
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	root.add_child(mesh_inst)

	if with_collision:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = sz
		col.shape = shape
		root.add_child(col)

	add_child(root)
	return root


func _add_slab_bounds(x0: float, x1: float, y_top: float, thickness: float, z0: float, z1: float, mat: Material, node_name: String = "Slab") -> void:
	var sx := absf(x1 - x0)
	var sz := absf(z1 - z0)
	var pos := Vector3((x0 + x1) * 0.5, y_top - thickness * 0.5, (z0 + z1) * 0.5)
	_add_box(pos, Vector3(sx, thickness, sz), mat, true, node_name)


func _add_wall_segment(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, mat: Material, node_name: String = "Wall") -> void:
	var sx := maxf(0.25, absf(x1 - x0))
	var sz := maxf(0.25, absf(z1 - z0))
	var sy := absf(y1 - y0)
	var pos := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	_add_box(pos, Vector3(sx, sy, sz), mat, true, node_name)


func _build_ground_floor() -> void:
	# Floors (Y top = 0.0)
	_add_slab_bounds(-12.2, 6.0, 0.0, 0.45, -6.2, 6.2, _mat_wood_floor, "Floor_Hall_West")
	_add_slab_bounds(6.0, 12.2, 0.0, 0.45, -6.2, 6.2, _mat_tile_kitchen, "Floor_Kitchen")

	# Hall Carpet Rug (visual only, flush slightly above floor)
	_add_box(Vector3(0.0, 0.018, 0.2), Vector3(4.6, 0.025, 6.4), _mat_red_rug, false, "Hall_Rug")

	# Outer Perimeter Walls Ground Floor (Y = 0.0 to 3.6)
	# South wall with Main Exit Gate opening X in [-1.5, 1.5]
	_add_wall_segment(-12.2, -1.5, 6.0, 6.0, 0.0, 3.6, _mat_wall_stone, "G_Wall_S_L")
	_add_wall_segment(1.5, 12.2, 6.0, 6.0, 0.0, 3.6, _mat_wall_stone, "G_Wall_S_R")
	_add_wall_segment(-1.5, 1.5, 6.0, 6.0, 2.7, 3.6, _mat_wood_dark, "G_Gate_Lintel")

	# North wall with Basement Door opening X in [-1.5, 1.5]
	_add_wall_segment(-12.2, -1.5, -6.0, -6.0, 0.0, 3.6, _mat_wall_stone, "G_Wall_N_L")
	_add_wall_segment(1.5, 12.2, -6.0, -6.0, 0.0, 3.6, _mat_wall_stone, "G_Wall_N_R")
	_add_wall_segment(-1.5, 1.5, -6.0, -6.0, 2.65, 3.6, _mat_wood_dark, "G_BaseDoor_Lintel")

	# West & East outer walls
	_add_wall_segment(-12.0, -12.0, -6.2, 6.2, 0.0, 3.6, _mat_wall_stone, "G_Wall_W")
	_add_wall_segment(12.0, 12.0, -6.2, 6.2, 0.0, 3.6, _mat_wall_stone, "G_Wall_E")

	# Hall / Kitchen divider wall (X = 6.0), open doorway Z in [-1.6, 1.6]
	_add_wall_segment(6.0, 6.0, -6.0, -1.6, 0.0, 3.6, _mat_wall_plaster, "G_Div_Kitchen_N")
	_add_wall_segment(6.0, 6.0, 1.6, 6.0, 0.0, 3.6, _mat_wall_plaster, "G_Div_Kitchen_S")
	_add_wall_segment(6.0, 6.0, -1.6, 1.6, 2.8, 3.6, _mat_wood_trim, "G_Div_Kitchen_Lintel")

	# Hall / West Stair Lobby divider wall (X = -6.0), open doorway Z in [-1.6, 1.6]
	_add_wall_segment(-6.0, -6.0, -6.0, -1.6, 0.0, 3.6, _mat_wall_plaster, "G_Div_West_N")
	_add_wall_segment(-6.0, -6.0, 1.6, 6.0, 0.0, 3.6, _mat_wall_plaster, "G_Div_West_S")
	_add_wall_segment(-6.0, -6.0, -1.6, 1.6, 2.8, 3.6, _mat_wood_trim, "G_Div_West_Lintel")

	# Hall wooden pillars
	for px in [-3.4, 3.4]:
		for pz in [-3.4, 3.4]:
			_add_box(Vector3(px, 1.8, pz), Vector3(0.42, 3.6, 0.42), _mat_wood_dark, true, "Hall_Pillar")

	# Wooden sideboard table in Hall
	_add_box(Vector3(-3.8, 0.45, -4.9), Vector3(2.2, 0.9, 0.85), _mat_wood_dark, true, "Hall_Table")

	# Kitchen counter & table
	_add_box(Vector3(10.3, 0.46, -2.8), Vector3(1.6, 0.92, 4.4), _mat_wood_trim, true, "Kitchen_Counter")
	_add_box(Vector3(8.5, 0.42, 3.6), Vector3(1.8, 0.84, 1.1), _mat_wood_dark, true, "Kitchen_Table")
	# Kitchen overhead cabinet (visual)
	_add_box(Vector3(11.4, 2.25, -2.8), Vector3(0.55, 0.95, 3.8), _mat_wood_dark, true, "Kitchen_Cabinet")


func _build_stairs_up() -> void:
	# Wide wooden stairs from Ground (X=-9.0, Z=4.2, Y=0.0) UP to Upper Floor (X=-9.0, Z=-2.2, Y=3.6)
	var x_center := -9.0
	var width := 2.8
	var z_start := 4.2
	var z_end := -2.2
	var y_start := 0.0
	var y_end := 3.6
	var run_len := absf(z_end - z_start)
	var rise := y_end - y_start
	var slope_len := sqrt(run_len * run_len + rise * rise)
	var angle := atan2(rise, run_len)

	# Visual wooden steps
	var steps := 14
	for i in range(steps):
		var t := float(i + 0.5) / float(steps)
		var sy := lerpf(y_start, y_end, float(i + 1) / float(steps))
		var sz := lerpf(z_start, z_end, t)
		var step_h := rise / float(steps)
		_add_box(Vector3(x_center, sy - step_h * 0.5, sz), Vector3(width, step_h, run_len / float(steps) + 0.04), _mat_wood_trim, false, "StairUp_Step")

	# Smooth SOLID Ramp Collision (exact aligned incline)
	var ramp := StaticBody3D.new()
	ramp.name = "StairUp_RampCollider"
	ramp.position = Vector3(x_center, (y_start + y_end) * 0.5 - 0.14, (z_start + z_end) * 0.5)
	ramp.rotation.x = angle
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width + 0.1, 0.22, slope_len + 0.2)
	col.shape = shape
	ramp.add_child(col)
	add_child(ramp)

	# Side wooden stringers / railings with collision so player can't slip off stairs
	for side_x in [x_center - width * 0.5 - 0.15, x_center + width * 0.5 + 0.15]:
		var rail := StaticBody3D.new()
		rail.name = "StairUp_Rail"
		rail.position = Vector3(side_x, (y_start + y_end) * 0.5 + 0.65, (z_start + z_end) * 0.5)
		rail.rotation.x = angle
		var rm := MeshInstance3D.new()
		var rbox := BoxMesh.new()
		rbox.size = Vector3(0.14, 0.85, slope_len + 0.2)
		rm.mesh = rbox
		rm.material_override = _mat_wood_dark
		rail.add_child(rm)
		var rc := CollisionShape3D.new()
		var rshape := BoxShape3D.new()
		rshape.size = Vector3(0.22, 1.35, slope_len + 0.2)
		rc.shape = rshape
		rail.add_child(rc)
		add_child(rail)


func _build_upper_floor() -> void:
	# Upper floor top Y = 3.6, thickness = 0.4 -> bottom Y = 3.2 (plenty of headroom on Ground floor)
	# Cutout for Upstairs stairwell: X in [-10.55, -7.45], Z in [-2.2, 4.6]
	_add_slab_bounds(-12.2, -10.55, 3.6, 0.4, -6.2, 6.2, _mat_wood_floor, "U_Floor_WestStrip")
	_add_slab_bounds(-10.55, -7.45, 3.6, 0.4, -6.2, -2.2, _mat_wood_floor, "U_Floor_StairLanding")
	_add_slab_bounds(-10.55, -7.45, 3.6, 0.4, 4.6, 6.2, _mat_wood_floor, "U_Floor_SouthStrip")
	_add_slab_bounds(-7.45, 12.2, 3.6, 0.4, -6.2, 6.2, _mat_wood_floor, "U_Floor_Main")

	# Guardrails around the stairwell opening on Upper Floor
	_add_box(Vector3(-7.4, 4.15, 1.2), Vector3(0.18, 1.1, 6.8), _mat_wood_dark, true, "U_Guard_East")
	_add_box(Vector3(-9.0, 4.15, 4.65), Vector3(3.3, 1.1, 0.18), _mat_wood_dark, true, "U_Guard_South")
	_add_box(Vector3(-10.6, 4.15, 1.2), Vector3(0.18, 1.1, 6.8), _mat_wood_dark, true, "U_Guard_West")

	# Upper Floor Ceiling (Y = 7.0)
	_add_slab_bounds(-12.4, 12.4, 7.2, 0.35, -6.4, 6.4, _mat_ceiling, "U_Ceiling")

	# Outer Perimeter Walls (Y = 3.6 to 7.0)
	_add_wall_segment(-12.0, 12.0, 6.0, 6.0, 3.6, 7.0, _mat_wall_stone, "U_Wall_S")
	_add_wall_segment(-12.0, 12.0, -6.0, -6.0, 3.6, 7.0, _mat_wall_stone, "U_Wall_N")
	_add_wall_segment(-12.0, -12.0, -6.0, 6.0, 3.6, 7.0, _mat_wall_stone, "U_Wall_W")
	_add_wall_segment(12.0, 12.0, -6.0, 6.0, 3.6, 7.0, _mat_wall_stone, "U_Wall_E")

	# Interior Partition: Stair Landing / Hallway (X = -6.0, doorway Z in [-5.1, -2.5])
	_add_wall_segment(-6.0, -6.0, -6.0, -5.1, 3.6, 7.0, _mat_wall_plaster, "U_Div_Land_N")
	_add_wall_segment(-6.0, -6.0, -2.5, 6.0, 3.6, 7.0, _mat_wall_plaster, "U_Div_Land_S")
	_add_wall_segment(-6.0, -6.0, -5.1, -2.5, 6.2, 7.0, _mat_wood_trim, "U_Div_Land_Lintel")

	# Bedroom Wall (Z = 0.0 from X=-6 to X=2, doorway X in [-3.8, -1.2])
	_add_wall_segment(-6.0, -3.8, 0.0, 0.0, 3.6, 7.0, _mat_wall_plaster, "U_Bed_N_L")
	_add_wall_segment(-1.2, 2.0, 0.0, 0.0, 3.6, 7.0, _mat_wall_plaster, "U_Bed_N_R")
	_add_wall_segment(-3.8, -1.2, 0.0, 0.0, 6.2, 7.0, _mat_wood_trim, "U_Bed_Lintel")

	# Study Room Divider (X = 2.0 from Z=-6 to Z=6, doorway Z in [-4.0, -1.4])
	_add_wall_segment(2.0, 2.0, -6.0, -4.0, 3.6, 7.0, _mat_wall_plaster, "U_Study_W_N")
	_add_wall_segment(2.0, 2.0, -1.4, 6.0, 3.6, 7.0, _mat_wall_plaster, "U_Study_W_S")
	_add_wall_segment(2.0, 2.0, -4.0, -1.4, 6.2, 7.0, _mat_wood_trim, "U_Study_Lintel")

	# Bedroom Furniture (Bed + Bedside Table holding Basement Key)
	_add_box(Vector3(-2.4, 3.92, 4.1), Vector3(2.1, 0.64, 2.8), _mat_wood_dark, true, "Bed_Frame")
	_add_box(Vector3(-2.4, 4.30, 4.1), Vector3(1.95, 0.24, 2.65), _mat_bed_cloth, true, "Bed_Mattress")
	_add_box(Vector3(-2.4, 4.60, 5.25), Vector3(2.1, 1.0, 0.2), _mat_wood_trim, true, "Bed_Headboard")
	_add_box(Vector3(-0.2, 4.02, 4.4), Vector3(1.0, 0.84, 0.9), _mat_wood_trim, true, "Bedside_Table")
	_add_box(Vector3(-2.2, 3.62, 2.6), Vector3(3.4, 0.03, 2.8), _mat_red_rug, false, "Bedroom_Rug")

	# Study Room Furniture (Desk, Bookshelf, Locked Safe)
	_add_box(Vector3(6.6, 4.05, 3.8), Vector3(2.8, 0.9, 1.2), _mat_wood_dark, true, "Study_Desk")
	_add_box(Vector3(11.3, 4.95, 1.8), Vector3(0.7, 2.7, 4.2), _mat_wood_dark, true, "Study_Bookshelf")
	_add_box(Vector3(9.8, 3.92, -4.2), Vector3(1.5, 0.64, 1.2), _mat_wood_trim, true, "Safe_Pedestal")

	# Locked Safe body on pedestal at (9.8, 4.82, -4.2)
	_add_box(Vector3(9.8, 4.82, -4.2), Vector3(1.1, 1.16, 0.92), _mat_metal_dark, true, "Study_Safe_Body")
	safe_door_pivot = Node3D.new()
	safe_door_pivot.name = "Safe_Door_Pivot"
	safe_door_pivot.position = Vector3(9.28, 4.82, -3.72)
	add_child(safe_door_pivot)

	var safe_door := MeshInstance3D.new()
	var sdm := BoxMesh.new()
	sdm.size = Vector3(1.04, 1.08, 0.08)
	safe_door.mesh = sdm
	safe_door.material_override = _mat_metal_dark
	safe_door.position = Vector3(0.52, 0.0, 0.0)
	safe_door_pivot.add_child(safe_door)

	var dial := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.14
	dm.bottom_radius = 0.14
	dm.height = 0.08
	dial.mesh = dm
	dial.material_override = _mat_gold
	dial.rotation_degrees = Vector3(90, 0, 0)
	dial.position = Vector3(0.68, 0.05, 0.07)
	safe_door_pivot.add_child(dial)

	interactables.append({
		"id": "safe",
		"node": safe_door_pivot,
		"pos": Vector3(9.8, 4.8, -3.4),
		"label": "USE",
		"radius": 2.9,
		"enabled": true
	})


func _build_basement_stairs_and_cellar() -> void:
	# Stairwell corridor from Z=-6.0 (Y=0.0) DOWN to Z=-12.6 (Y=-3.4)
	var x_center := 0.0
	var width := 2.9
	var z_start := -6.2
	var z_end := -12.6
	var y_start := 0.0
	var y_end := -3.4
	var run_len := absf(z_end - z_start)
	var rise := absf(y_end - y_start)
	var slope_len := sqrt(run_len * run_len + rise * rise)
	var angle := atan2(rise, run_len)

	# Visual stone steps going down
	var steps := 14
	for i in range(steps):
		var t := float(i + 0.5) / float(steps)
		var sy := lerpf(y_start, y_end, float(i + 1) / float(steps))
		var sz := lerpf(z_start, z_end, t)
		var step_h := rise / float(steps)
		_add_box(Vector3(x_center, sy - step_h * 0.5, sz), Vector3(width, step_h, run_len / float(steps) + 0.05), _mat_stone_floor, false, "StairDown_Step")

	# Smooth SOLID Ramp Collision DOWN
	var ramp := StaticBody3D.new()
	ramp.name = "StairDown_RampCollider"
	ramp.position = Vector3(x_center, (y_start + y_end) * 0.5 - 0.14, (z_start + z_end) * 0.5)
	ramp.rotation.x = -angle
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width + 0.2, 0.24, slope_len + 0.35)
	col.shape = shape
	ramp.add_child(col)
	add_child(ramp)

	# Stairwell enclosure walls + roof
	_add_wall_segment(-1.65, -1.65, -12.8, -6.0, -3.5, 3.6, _mat_wall_basement, "B_Stair_Wall_W")
	_add_wall_segment(1.65, 1.65, -12.8, -6.0, -3.5, 3.6, _mat_wall_basement, "B_Stair_Wall_E")
	_add_slab_bounds(-1.9, 1.9, 3.6, 0.35, -12.8, -6.0, _mat_ceiling, "B_Stair_Roof")

	# Basement Cellar Floor (Y top = -3.4): X in [-7, 7], Z in [-20, -12.4]
	_add_slab_bounds(-7.2, 7.2, -3.4, 0.45, -20.2, -12.3, _mat_stone_floor, "B_Floor")
	# Basement Ceiling (Y bottom = 0.0 -> top = 0.35)
	_add_slab_bounds(-7.2, 7.2, 0.35, 0.35, -20.2, -12.6, _mat_ceiling, "B_Ceiling")

	# Cellar Walls (Y = -3.4 to 0.2)
	_add_wall_segment(-7.0, 7.0, -20.0, -20.0, -3.5, 0.2, _mat_wall_basement, "B_Wall_N")
	_add_wall_segment(-7.0, -7.0, -20.0, -12.5, -3.5, 0.2, _mat_wall_basement, "B_Wall_W")
	_add_wall_segment(7.0, 7.0, -20.0, -12.5, -3.5, 0.2, _mat_wall_basement, "B_Wall_E")
	# South cellar walls flanking stair entry X in [-1.65, 1.65]
	_add_wall_segment(-7.0, -1.65, -12.6, -12.6, -3.5, 0.2, _mat_wall_basement, "B_Wall_S_L")
	_add_wall_segment(1.65, 7.0, -12.6, -12.6, -3.5, 0.2, _mat_wall_basement, "B_Wall_S_R")

	# Cellar props (wooden crates + fuse workbench)
	_add_box(Vector3(4.8, -2.95, -18.2), Vector3(1.8, 0.9, 1.0), _mat_wood_dark, true, "B_Workbench")
	_add_box(Vector3(-3.8, -2.95, -18.6), Vector3(1.2, 0.9, 1.2), _mat_wood_trim, true, "B_Crate_1")
	_add_box(Vector3(-2.4, -3.05, -18.7), Vector3(0.9, 0.7, 0.9), _mat_wood_dark, true, "B_Crate_2")
	_add_box(Vector3(4.4, -2.9, -14.2), Vector3(1.1, 1.0, 1.1), _mat_wood_trim, true, "B_Crate_3")


func _build_doors_and_props() -> void:
	# 1. Main Exit Gate (South Wall X=0, Z=6.0)
	main_gate_pivot = Node3D.new()
	main_gate_pivot.name = "Main_Exit_Gate"
	main_gate_pivot.position = Vector3(-1.45, 0.0, 5.95)
	add_child(main_gate_pivot)

	var gate_body := StaticBody3D.new()
	var gate_mesh := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(2.9, 2.7, 0.26)
	gate_mesh.mesh = gm
	gate_mesh.material_override = _mat_wood_dark
	gate_mesh.position = Vector3(1.45, 1.35, 0.0)
	gate_body.add_child(gate_mesh)

	# Golden trim bars on Main Gate
	var bar_l := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 2.6, 0.32)
	bar_l.mesh = bm
	bar_l.material_override = _mat_gold
	bar_l.position = Vector3(1.45, 1.35, 0.0)
	gate_body.add_child(bar_l)

	main_gate_collider = CollisionShape3D.new()
	var gshape := BoxShape3D.new()
	gshape.size = Vector3(2.9, 2.7, 0.3)
	main_gate_collider.shape = gshape
	main_gate_collider.position = Vector3(1.45, 1.35, 0.0)
	gate_body.add_child(main_gate_collider)
	main_gate_pivot.add_child(gate_body)

	interactables.append({
		"id": "main_gate",
		"node": main_gate_pivot,
		"pos": Vector3(0.0, 1.3, 5.3),
		"label": "USE",
		"radius": 3.0,
		"enabled": true
	})

	# 2. Locked Basement Door (North Wall X=0, Z=-6.0)
	basement_door_pivot = Node3D.new()
	basement_door_pivot.name = "Basement_Door"
	basement_door_pivot.position = Vector3(-1.45, 0.0, -5.95)
	add_child(basement_door_pivot)

	var b_body := StaticBody3D.new()
	var b_mesh := MeshInstance3D.new()
	var bdm := BoxMesh.new()
	bdm.size = Vector3(2.9, 2.65, 0.24)
	b_mesh.mesh = bdm
	b_mesh.material_override = _mat_wood_trim
	b_mesh.position = Vector3(1.45, 1.32, 0.0)
	b_body.add_child(b_mesh)

	var lock_plate := MeshInstance3D.new()
	var lpm := BoxMesh.new()
	lpm.size = Vector3(0.32, 0.42, 0.30)
	lock_plate.mesh = lpm
	lock_plate.material_override = _mat_metal_dark
	lock_plate.position = Vector3(2.35, 1.15, 0.0)
	b_body.add_child(lock_plate)

	basement_door_collider = CollisionShape3D.new()
	var bdshape := BoxShape3D.new()
	bdshape.size = Vector3(2.9, 2.65, 0.3)
	basement_door_collider.shape = bdshape
	basement_door_collider.position = Vector3(1.45, 1.32, 0.0)
	b_body.add_child(basement_door_collider)
	basement_door_pivot.add_child(b_body)

	interactables.append({
		"id": "basement_door",
		"node": basement_door_pivot,
		"pos": Vector3(0.0, 1.25, -5.3),
		"label": "USE",
		"radius": 2.9,
		"enabled": true
	})

	# 3. Power Fuse Box (Hall East Wall at X=5.65, Y=1.45, Z=-3.5)
	_add_box(Vector3(5.68, 1.45, -3.5), Vector3(0.32, 0.92, 0.68), _mat_metal_dark, true, "Fuse_Box")
	fuse_box_led = MeshInstance3D.new()
	var ledm := SphereMesh.new()
	ledm.radius = 0.08
	ledm.height = 0.16
	fuse_box_led.mesh = ledm
	fuse_box_led.material_override = _make_mat(Color(1.0, 0.2, 0.15), 0.2, 0.0, Color(1.0, 0.18, 0.12), 2.4)
	fuse_box_led.position = Vector3(5.50, 1.72, -3.5)
	add_child(fuse_box_led)

	interactables.append({
		"id": "fuse_box",
		"node": fuse_box_led,
		"pos": Vector3(5.1, 1.35, -3.5),
		"label": "USE",
		"radius": 2.8,
		"enabled": true
	})

	# 4. Three Wooden Almirahs (HIDE / EXIT zones)
	_build_almirah("almirah_hall", Vector3(-5.25, 0.0, 3.6), PI * 0.5)
	_build_almirah("almirah_kitchen", Vector3(11.15, 0.0, 3.8), -PI * 0.5)
	_build_almirah("almirah_basement", Vector3(-6.1, -3.4, -15.5), PI * 0.5)


func _build_almirah(id: String, pos: Vector3, rot_y: float) -> void:
	var grp := Node3D.new()
	grp.name = "Almirah_" + id
	grp.position = pos
	grp.rotation.y = rot_y
	add_child(grp)

	var body := StaticBody3D.new()
	var bm := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.5, 2.3, 0.9)
	bm.mesh = box
	bm.material_override = _mat_wood_dark
	bm.position = Vector3(0.0, 1.15, 0.0)
	body.add_child(bm)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.5, 2.3, 0.9)
	col.shape = sh
	col.position = Vector3(0.0, 1.15, 0.0)
	body.add_child(col)
	grp.add_child(body)

	# Double wooden front panels & golden handles
	for dx in [-0.36, 0.36]:
		var panel := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.66, 2.02, 0.06)
		panel.mesh = pm
		panel.material_override = _mat_wood_trim
		panel.position = Vector3(dx, 1.14, 0.46)
		grp.add_child(panel)

		var knob := MeshInstance3D.new()
		var km := SphereMesh.new()
		km.radius = 0.045
		km.height = 0.09
		knob.mesh = km
		knob.material_override = _mat_gold
		knob.position = Vector3(dx * 0.25, 1.12, 0.52)
		grp.add_child(knob)

	var forward := Vector3(sin(rot_y), 0.0, cos(rot_y))
	var hide_cam_pos := pos + Vector3(0.0, 1.48, 0.0) + forward * 0.32
	var exit_pos := pos + forward * 1.35 + Vector3(0.0, 0.08, 0.0)

	_almirah_spots[id] = {
		"hide_pos": hide_cam_pos,
		"exit_pos": exit_pos,
		"look_yaw": rot_y
	}

	interactables.append({
		"id": id,
		"node": grp,
		"pos": pos + forward * 0.9 + Vector3(0.0, 1.2, 0.0),
		"label": "HIDE",
		"radius": 2.7,
		"enabled": true,
		"is_almirah": true
	})


func _build_pickups() -> void:
	# 1. Basement Key (Upper Bedroom bedside table)
	_create_pickup("basement_key", Vector3(-0.2, 4.65, 4.4), _mat_gold, "key", true)
	# 2. Main Power Fuse (Basement workbench)
	_create_pickup("power_fuse", Vector3(4.8, -2.28, -18.2), _mat_cyan_glow, "fuse", true)
	# 3. Crowbar (Ground Kitchen counter)
	_create_pickup("crowbar", Vector3(10.1, 1.08, -2.8), _make_mat(Color(0.88, 0.25, 0.20), 0.35, 0.72, Color(0.65, 0.14, 0.10), 0.9), "crowbar", true)
	# 4. Golden Main Gate Key (Inside Study Room Safe — enabled after safe breaks!)
	_create_pickup("main_key", Vector3(9.8, 4.65, -4.15), _mat_gold, "key", false)


func _create_pickup(id: String, pos: Vector3, mat: Material, kind: String, start_enabled: bool) -> void:
	var holder := Node3D.new()
	holder.name = "Pickup_" + id
	holder.position = pos
	holder.visible = start_enabled
	add_child(holder)

	if kind == "key":
		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 0.09
		rm.outer_radius = 0.15
		ring.mesh = rm
		ring.material_override = mat
		ring.position = Vector3(-0.14, 0.0, 0.0)
		holder.add_child(ring)

		var shaft := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.36, 0.05, 0.05)
		shaft.mesh = sm
		shaft.material_override = mat
		shaft.position = Vector3(0.12, 0.0, 0.0)
		holder.add_child(shaft)

		var tooth := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.06, 0.11, 0.05)
		tooth.mesh = tm
		tooth.material_override = mat
		tooth.position = Vector3(0.24, -0.06, 0.0)
		holder.add_child(tooth)
	elif kind == "fuse":
		var cyl := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.11
		cm.bottom_radius = 0.11
		cm.height = 0.42
		cyl.mesh = cm
		cyl.material_override = mat
		cyl.rotation_degrees = Vector3(0, 0, 90)
		holder.add_child(cyl)
	elif kind == "crowbar":
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.75, 0.06, 0.06)
		bar.mesh = bm
		bar.material_override = mat
		holder.add_child(bar)

		var hook := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.18, 0.06, 0.06)
		hook.mesh = hm
		hook.material_override = mat
		hook.position = Vector3(0.36, 0.06, 0.0)
		hook.rotation_degrees = Vector3(0, 0, 48)
		holder.add_child(hook)

	# Subtle local beacon light (shadow_enabled = false for 60FPS mobile)
	var beacon := OmniLight3D.new()
	beacon.light_color = Color(1.0, 0.85, 0.45) if kind == "key" else (Color(0.35, 0.92, 1.0) if kind == "fuse" else Color(1.0, 0.45, 0.35))
	beacon.light_energy = 1.6
	beacon.omni_range = 3.2
	beacon.shadow_enabled = false
	holder.add_child(beacon)

	_pickup_nodes[id] = holder
	interactables.append({
		"id": id,
		"node": holder,
		"pos": pos,
		"label": "PICK UP",
		"radius": 2.7,
		"enabled": start_enabled
	})


func _build_lanterns() -> void:
	# Ground floor lanterns (Y ceiling ~ 3.2)
	_add_lantern(Vector3(0.0, 2.95, 0.0), Color(1.0, 0.72, 0.38), 2.1, 10.5)
	_add_lantern(Vector3(9.0, 2.95, 0.0), Color(1.0, 0.76, 0.44), 1.65, 8.8)
	_add_lantern(Vector3(-9.0, 2.95, 1.2), Color(1.0, 0.70, 0.36), 1.5, 8.5)

	# Upper floor lanterns
	_add_lantern(Vector3(-2.5, 6.45, -3.0), Color(1.0, 0.74, 0.42), 1.6, 8.5)
	_add_lantern(Vector3(-1.8, 6.45, 3.2), Color(1.0, 0.70, 0.38), 1.7, 9.0)
	_add_lantern(Vector3(7.2, 6.45, -0.5), Color(0.95, 0.80, 0.50), 1.75, 9.8)

	# Basement eerie lanterns
	_add_lantern(Vector3(0.0, -0.38, -15.8), Color(0.55, 0.76, 0.92), 1.35, 9.5)
	_add_lantern(Vector3(4.5, -0.38, -18.0), Color(0.50, 0.88, 1.0), 1.15, 6.5)


func _add_lantern(pos: Vector3, color: Color, energy: float, rng: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	add_child(holder)

	var cord := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.025
	cm.height = 0.45
	cord.mesh = cm
	cord.material_override = _mat_metal_dark
	cord.position = Vector3(0.0, 0.25, 0.0)
	holder.add_child(cord)

	var bulb := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.14
	bm.height = 0.28
	bulb.mesh = bm
	bulb.material_override = _mat_lantern_glass
	holder.add_child(bulb)

	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.1
	l.shadow_enabled = false
	l.position = Vector3(0.0, -0.15, 0.0)
	holder.add_child(l)
	lantern_lights.append(l)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for k in _pickup_nodes.keys():
		var n: Node3D = _pickup_nodes[k]
		if n != null and n.visible:
			n.rotation.y += delta * 1.4
			n.position.y += sin(t * 2.8 + float(k.hash() & 7)) * delta * 0.06


func set_interactable_enabled(id: String, enabled: bool) -> void:
	for item in interactables:
		if item["id"] == id:
			item["enabled"] = enabled
			break


func hide_pickup(id: String) -> void:
	set_interactable_enabled(id, false)
	if _pickup_nodes.has(id):
		var n: Node3D = _pickup_nodes[id]
		if n != null:
			n.visible = false


func reveal_main_key() -> void:
	set_interactable_enabled("main_key", true)
	if _pickup_nodes.has("main_key"):
		var n: Node3D = _pickup_nodes["main_key"]
		if n != null:
			n.visible = true


func open_basement_door() -> void:
	set_interactable_enabled("basement_door", false)
	basement_door_collider.set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_property(basement_door_pivot, "rotation:y", deg_to_rad(-102.0), 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func open_main_gate() -> void:
	set_interactable_enabled("main_gate", false)
	main_gate_collider.set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_property(main_gate_pivot, "rotation:y", deg_to_rad(100.0), 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func open_safe() -> void:
	set_interactable_enabled("safe", false)
	var tw := create_tween()
	tw.tween_property(safe_door_pivot, "rotation:y", deg_to_rad(-118.0), 0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	reveal_main_key()


func restore_power_lights() -> void:
	set_interactable_enabled("fuse_box", false)
	if fuse_box_led != null:
		fuse_box_led.material_override = _make_mat(Color(0.25, 1.0, 0.35), 0.2, 0.0, Color(0.18, 1.0, 0.3), 2.8)
	for l in lantern_lights:
		var tw := create_tween()
		tw.tween_property(l, "light_energy", l.light_energy * 1.42, 0.9)


func get_almirah_spot(id: String) -> Dictionary:
	return _almirah_spots.get(id, {})
