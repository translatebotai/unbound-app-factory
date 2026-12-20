class_name LevelBuilder
extends Node3D

## Builds the complete 3D Horror Escape Room environment:
## - Main dark room (10m x 10m x 3.4m)
## - Long claustrophobic corridor (3.6m x 16m x 3.4m)
## - Every floor, wall, ceiling, table, crate, and pillar has matching
##   StaticBody3D + CollisionShape3D so the player can NEVER fall through or clip.
## - Atmospheric props: wooden table with flickering candle, wall frames, crates,
##   corridor ribs, overhead emergency caged bulbs with subtle horror flicker.

const KEY_TABLE_POS := Vector3(-2.85, 0.0, -1.45)
const EXIT_DOOR_POS := Vector3(0.0, 0.0, -20.85)
const PLAYER_SPAWN_POS := Vector3(0.0, 0.0, 3.15)

var _flicker_lights: Array[Dictionary] = []
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_build_safety_floor()
	_build_main_room()
	_build_corridor()
	_build_wooden_table()
	_build_room_props()
	_build_corridor_details()


func get_key_world_position() -> Vector3:
	return KEY_TABLE_POS + Vector3(0.0, 1.02, 0.0)


func get_exit_door_position() -> Vector3:
	return EXIT_DOOR_POS


func get_player_spawn_position() -> Vector3:
	return PLAYER_SPAWN_POS


func _process(delta: float) -> void:
	_time += delta
	for entry in _flicker_lights:
		var light: OmniLight3D = entry["light"]
		var base_e: float = entry["base"]
		var phase: float = entry["phase"]
		var mode: String = entry["mode"]
		if mode == "candle":
			var wave := sin(_time * 9.3 + phase) * 0.14 + sin(_time * 17.7 + phase) * 0.08
			light.light_energy = maxf(0.45, base_e + wave)
		else:
			# Eerie fluorescent emergency lamp flicker
			var glitch := 1.0
			var n := sin(_time * 2.1 + phase) * sin(_time * 14.3 + phase)
			if n > 0.86:
				glitch = 0.25
			elif n > 0.72:
				glitch = 0.65
			light.light_energy = lerpf(light.light_energy, base_e * glitch, minf(1.0, delta * 18.0))


func _build_safety_floor() -> void:
	# Absolute failsafe WorldBoundaryShape3D beneath the level geometry
	var safety := StaticBody3D.new()
	safety.name = "SafetyWorldBoundary"
	safety.position = Vector3(0.0, -0.45, 0.0)
	add_child(safety)

	var col := CollisionShape3D.new()
	var plane := WorldBoundaryShape3D.new()
	plane.plane = Plane(Vector3.UP, 0.0)
	col.shape = plane
	safety.add_child(col)


func _build_main_room() -> void:
	var floor_mat := TextureFactory.get_material("floor_wood", Vector3(0.45, 0.45, 0.45))
	var wall_mat := TextureFactory.get_material("wall_concrete", Vector3(0.32, 0.32, 0.32))
	var ceil_mat := TextureFactory.get_material("ceiling", Vector3(0.28, 0.28, 0.28))
	var trim_mat := TextureFactory.get_material("dark_trim")

	# Floor (top surface exact Y = 0.0)
	_add_box("RoomFloor", Vector3(0.0, -0.2, 0.0), Vector3(10.6, 0.4, 10.6), floor_mat)
	# Ceiling (bottom surface exact Y = 3.4)
	_add_box("RoomCeiling", Vector3(0.0, 3.6, 0.0), Vector3(10.6, 0.4, 10.6), ceil_mat)

	# South Wall (behind player spawn)
	_add_box("RoomWallSouth", Vector3(0.0, 1.7, 5.15), Vector3(10.6, 3.4, 0.3), wall_mat)
	# West Wall
	_add_box("RoomWallWest", Vector3(-5.15, 1.7, 0.0), Vector3(0.3, 3.4, 10.6), wall_mat)
	# East Wall
	_add_box("RoomWallEast", Vector3(5.15, 1.7, 0.0), Vector3(0.3, 3.4, 10.6), wall_mat)

	# North Wall split around corridor doorway (opening X = -1.2 to +1.2, height 2.6m)
	_add_box("RoomWallNorthLeft", Vector3(-3.25, 1.7, -5.15), Vector3(4.1, 3.4, 0.3), wall_mat)
	_add_box("RoomWallNorthRight", Vector3(3.25, 1.7, -5.15), Vector3(4.1, 3.4, 0.3), wall_mat)
	_add_box("RoomWallNorthLintel", Vector3(0.0, 3.0, -5.15), Vector3(2.4, 0.8, 0.3), wall_mat)

	# Architectural doorframe into corridor
	_add_visual_box(Vector3(-1.26, 1.3, -5.05), Vector3(0.18, 2.6, 0.38), trim_mat)
	_add_visual_box(Vector3(1.26, 1.3, -5.05), Vector3(0.18, 2.6, 0.38), trim_mat)
	_add_visual_box(Vector3(0.0, 2.65, -5.05), Vector3(2.74, 0.20, 0.38), trim_mat)

	# Baseboards inside room
	_add_visual_box(Vector3(0.0, 0.09, 4.96), Vector3(10.0, 0.18, 0.08), trim_mat)
	_add_visual_box(Vector3(-4.96, 0.09, 0.0), Vector3(0.08, 0.18, 10.0), trim_mat)
	_add_visual_box(Vector3(4.96, 0.09, 0.0), Vector3(0.08, 0.18, 10.0), trim_mat)
	_add_visual_box(Vector3(-3.1, 0.09, -4.96), Vector3(3.8, 0.18, 0.08), trim_mat)
	_add_visual_box(Vector3(3.1, 0.09, -4.96), Vector3(3.8, 0.18, 0.08), trim_mat)

	# Subtle dim room fill bulb above doorway entrance so corridor beckons player
	_add_caged_lamp(Vector3(0.0, 3.22, -4.25), Color(0.95, 0.72, 0.42), 1.35, 7.5, "flicker")


func _build_corridor() -> void:
	var floor_mat := TextureFactory.get_material("corridor_tile", Vector3(0.55, 0.55, 0.55))
	var wall_mat := TextureFactory.get_material("wall_corridor", Vector3(0.32, 0.32, 0.32))
	var ceil_mat := TextureFactory.get_material("ceiling", Vector3(0.28, 0.28, 0.28))
	var trim_mat := TextureFactory.get_material("dark_trim")

	# Corridor spans Z = -5.0 to -21.0 (length 16.0m), width 3.6m (X = -1.8 to +1.8)
	_add_box("CorridorFloor", Vector3(0.0, -0.2, -13.1), Vector3(4.2, 0.4, 16.6), floor_mat)
	_add_box("CorridorCeiling", Vector3(0.0, 3.6, -13.1), Vector3(4.2, 0.4, 16.6), ceil_mat)

	_add_box("CorridorWallWest", Vector3(-1.95, 1.7, -13.1), Vector3(0.3, 3.4, 16.6), wall_mat)
	_add_box("CorridorWallEast", Vector3(1.95, 1.7, -13.1), Vector3(0.3, 3.4, 16.6), wall_mat)
	# Back wall behind exit door
	_add_box("CorridorWallEnd", Vector3(0.0, 1.7, -21.20), Vector3(4.2, 3.4, 0.3), wall_mat)

	# Narrow wall segments framing the exit door sides inside corridor
	_add_box("CorridorEndLeft", Vector3(-1.42, 1.7, -20.85), Vector3(0.92, 3.4, 0.28), wall_mat)
	_add_box("CorridorEndRight", Vector3(1.42, 1.7, -20.85), Vector3(0.92, 3.4, 0.28), wall_mat)
	_add_box("CorridorEndTop", Vector3(0.0, 3.05, -20.85), Vector3(1.96, 0.72, 0.28), wall_mat)

	# Baseboards along corridor
	_add_visual_box(Vector3(-1.77, 0.09, -13.0), Vector3(0.07, 0.18, 16.0), trim_mat)
	_add_visual_box(Vector3(1.77, 0.09, -13.0), Vector3(0.07, 0.18, 16.0), trim_mat)


func _build_wooden_table() -> void:
	var table_mat := TextureFactory.get_material("table_wood", Vector3(0.85, 0.85, 0.85))
	var paper_mat := TextureFactory.get_material("paper")
	var wax_mat := TextureFactory.get_material("candle_wax")

	var table_root := Node3D.new()
	table_root.name = "WoodenTable"
	table_root.position = KEY_TABLE_POS
	add_child(table_root)

	# Tabletop (height 0.78m)
	_add_box_to(table_root, Vector3(0.0, 0.78, 0.0), Vector3(1.70, 0.09, 0.96), table_mat)
	# Under-apron rail
	_add_visual_box_to(table_root, Vector3(0.0, 0.69, 0.0), Vector3(1.46, 0.10, 0.74), table_mat)

	# 4 solid legs touching exact floor Y = 0.0
	var leg_offsets := [
		Vector3(-0.72, 0.37, -0.36),
		Vector3(0.72, 0.37, -0.36),
		Vector3(-0.72, 0.37, 0.36),
		Vector3(0.72, 0.37, 0.36),
	]
	for off in leg_offsets:
		_add_box_to(table_root, off, Vector3(0.11, 0.74, 0.11), table_mat)

	# Old cryptic note lying beside the key
	var note := MeshInstance3D.new()
	var nm := BoxMesh.new()
	nm.size = Vector3(0.32, 0.01, 0.24)
	note.mesh = nm
	note.material_override = paper_mat
	note.position = Vector3(0.42, 0.832, 0.14)
	note.rotation.y = deg_to_rad(-18.0)
	table_root.add_child(note)

	# Flickering candle drawing the player's eye directly to the golden key
	var candle := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.036
	cm.bottom_radius = 0.042
	cm.height = 0.18
	candle.mesh = cm
	candle.material_override = wax_mat
	candle.position = Vector3(-0.56, 0.915, -0.22)
	table_root.add_child(candle)

	var flame := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.024
	fm.height = 0.068
	flame.mesh = fm
	var flame_mat := StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.albedo_color = Color(1.0, 0.78, 0.28)
	flame.material_override = flame_mat
	flame.position = Vector3(-0.56, 1.038, -0.22)
	table_root.add_child(flame)

	var candle_light := OmniLight3D.new()
	candle_light.light_color = Color(1.0, 0.68, 0.30)
	candle_light.light_energy = 1.35
	candle_light.omni_range = 5.2
	candle_light.omni_attenuation = 1.25
	candle_light.shadow_enabled = false
	candle_light.position = Vector3(-0.56, 1.12, -0.22)
	table_root.add_child(candle_light)
	_flicker_lights.append({
		"light": candle_light,
		"base": 1.35,
		"phase": _rng.randf_range(0.0, TAU),
		"mode": "candle",
	})


func _build_room_props() -> void:
	var crate_mat := TextureFactory.get_material("crate_wood", Vector3(0.9, 0.9, 0.9))
	var trim_mat := TextureFactory.get_material("dark_trim")
	var art_mat := TextureFactory.get_material("blood_frame")

	# Stacked wooden crates in NE and SW corners for flashlight depth & shadows
	_add_box("CrateNE1", Vector3(3.75, 0.45, -3.55), Vector3(0.90, 0.90, 0.90), crate_mat)
	_add_box("CrateNE2", Vector3(3.65, 1.20, -3.45), Vector3(0.60, 0.60, 0.60), crate_mat)
	_add_box("CrateSE1", Vector3(3.95, 0.40, 2.55), Vector3(0.80, 0.80, 0.80), crate_mat)
	_add_box("CrateSW1", Vector3(-3.90, 0.50, 3.20), Vector3(1.0, 1.0, 0.85), crate_mat)

	# Eerie framed dark paintings on East & West walls
	_add_wall_frame(Vector3(-4.97, 1.85, 0.4), Vector3(0.06, 1.25, 0.95), trim_mat, art_mat)
	_add_wall_frame(Vector3(4.97, 1.85, -0.6), Vector3(0.06, 1.15, 1.45), trim_mat, art_mat)


func _build_corridor_details() -> void:
	var iron_mat := TextureFactory.get_material("iron_metal", Vector3(0.8, 0.8, 0.8))

	# Repeating structural concrete/iron ribs down corridor
	for z_pos in [-8.0, -12.0, -16.0, -19.5]:
		_add_box("RibW_%s" % z_pos, Vector3(-1.68, 1.7, z_pos), Vector3(0.24, 3.4, 0.28), iron_mat)
		_add_box("RibE_%s" % z_pos, Vector3(1.68, 1.7, z_pos), Vector3(0.24, 3.4, 0.28), iron_mat)
		_add_visual_box(Vector3(0.0, 3.26, z_pos), Vector3(3.6, 0.26, 0.28), iron_mat)

	# Overhead flickering emergency lamps guiding the eye toward the exit door
	_add_caged_lamp(Vector3(0.0, 3.22, -9.8), Color(0.86, 0.82, 0.68), 1.45, 7.2, "flicker")
	_add_caged_lamp(Vector3(0.0, 3.22, -16.2), Color(0.92, 0.56, 0.42), 1.35, 7.2, "flicker")

	# Overhead ceiling pipe running along West corridor wall
	var pipe := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.055
	pm.bottom_radius = 0.055
	pm.height = 15.8
	pm.radial_segments = 8
	pipe.mesh = pm
	pipe.material_override = iron_mat
	pipe.rotation.x = PI * 0.5
	pipe.position = Vector3(-1.58, 3.05, -13.0)
	add_child(pipe)


func _add_caged_lamp(pos: Vector3, col: Color, energy: float, range_m: float, mode: String) -> void:
	var bulb := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.11
	bm.height = 0.22
	bulb.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	bulb.material_override = mat
	bulb.position = pos
	add_child(bulb)

	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = energy
	light.omni_range = range_m
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	light.position = pos + Vector3(0.0, -0.22, 0.0)
	add_child(light)

	_flicker_lights.append({
		"light": light,
		"base": energy,
		"phase": _rng.randf_range(0.0, TAU),
		"mode": mode,
	})


func _add_wall_frame(pos: Vector3, size: Vector3, frame_mat: Material, canvas_mat: Material) -> void:
	_add_visual_box(pos, size, frame_mat)
	var inner_size := Vector3(size.x + 0.02, size.y - 0.14, size.z - 0.14)
	_add_visual_box(pos, inner_size, canvas_mat)


func _add_box(node_name: String, pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	add_child(body)

	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = mat
	body.add_child(mesh)

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	body.add_child(col)


func _add_box_to(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	parent.add_child(body)

	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = mat
	body.add_child(mesh)

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	body.add_child(col)


func _add_visual_box(pos: Vector3, size: Vector3, mat: Material) -> void:
	_add_visual_box_to(self, pos, size, mat)


func _add_visual_box_to(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = mat
	mesh.position = pos
	parent.add_child(mesh)
