class_name HaveliBuilder
extends Node3D

const WALL_HEIGHT: float = 3.6
const WALL_THICKNESS: float = 0.28
const DOOR_WIDTH: float = 1.38
const DOOR_HEIGHT: float = 2.38

var interactables: Array[Interactable] = []
var doors: Array[Interactable] = []
var exit_door: Interactable = null
var flicker_lights: Array[OmniLight3D] = []
var candle_flames: Array[MeshInstance3D] = []

var _mat_floor_wood: StandardMaterial3D
var _mat_floor_tile: StandardMaterial3D
var _mat_ceiling: StandardMaterial3D
var _mat_carpet: StandardMaterial3D
var _mat_wall: StandardMaterial3D
var _mat_wall_stain: StandardMaterial3D
var _mat_trim: StandardMaterial3D
var _mat_table_wood: StandardMaterial3D
var _mat_dark_wood: StandardMaterial3D
var _mat_gold: StandardMaterial3D
var _mat_iron: StandardMaterial3D
var _mat_rust: StandardMaterial3D
var _mat_canvas_dark: StandardMaterial3D
var _mat_canvas_portrait: StandardMaterial3D
var _mat_cloth_bed: StandardMaterial3D
var _mat_pillow: StandardMaterial3D
var _mat_crate: StandardMaterial3D
var _mat_sack: StandardMaterial3D
var _mat_stone: StandardMaterial3D
var _mat_wax: StandardMaterial3D
var _mat_glow_warm: StandardMaterial3D
var _mat_flame: StandardMaterial3D
var _mat_paper: StandardMaterial3D
var _mat_glass_dim: StandardMaterial3D

func build_all() -> void:
	_clear_existing()
	_build_materials()
	_build_floors_and_ceilings()
	_build_outer_and_inner_walls()
	_build_doors()
	_build_bedroom_props()
	_build_corridor_props()
	_build_store_room_props()
	_build_exit_hall_props()
	_build_ceiling_lights()

func _clear_existing() -> void:
	interactables.clear()
	doors.clear()
	flicker_lights.clear()
	candle_flames.clear()
	exit_door = null
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()

func _make_mat(color: Color, roughness_val: float = 0.85, metallic_val: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness_val
	mat.metallic = metallic_val
	return mat

func _make_emissive_mat(color: Color, emission_col: Color, energy: float, roughness_val: float = 0.35) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness_val
	mat.emission_enabled = true
	mat.emission = emission_col
	mat.emission_energy_multiplier = energy
	return mat

func _build_materials() -> void:
	_mat_floor_wood = _make_mat(Color(0.22, 0.14, 0.09, 1.0), 0.78, 0.04)
	_mat_floor_tile = _make_mat(Color(0.20, 0.19, 0.18, 1.0), 0.68, 0.05)
	_mat_ceiling = _make_mat(Color(0.18, 0.15, 0.13, 1.0), 0.94, 0.0)
	_mat_carpet = _make_mat(Color(0.36, 0.08, 0.09, 1.0), 0.96, 0.0)
	_mat_wall = _make_mat(Color(0.33, 0.28, 0.22, 1.0), 0.92, 0.0)
	_mat_wall_stain = _make_mat(Color(0.25, 0.22, 0.17, 1.0), 0.96, 0.0)
	_mat_trim = _make_mat(Color(0.14, 0.09, 0.06, 1.0), 0.74, 0.05)
	_mat_table_wood = _make_mat(Color(0.27, 0.16, 0.09, 1.0), 0.72, 0.05)
	_mat_dark_wood = _make_mat(Color(0.15, 0.09, 0.05, 1.0), 0.68, 0.08)
	_mat_gold = _make_mat(Color(0.76, 0.58, 0.22, 1.0), 0.34, 0.85)
	_mat_iron = _make_mat(Color(0.16, 0.16, 0.18, 1.0), 0.52, 0.82)
	_mat_rust = _make_mat(Color(0.30, 0.15, 0.09, 1.0), 0.82, 0.45)
	_mat_canvas_dark = _make_mat(Color(0.08, 0.07, 0.06, 1.0), 0.88, 0.0)
	_mat_canvas_portrait = _make_mat(Color(0.24, 0.18, 0.13, 1.0), 0.85, 0.0)
	_mat_cloth_bed = _make_mat(Color(0.34, 0.14, 0.14, 1.0), 0.95, 0.0)
	_mat_pillow = _make_mat(Color(0.62, 0.56, 0.46, 1.0), 0.94, 0.0)
	_mat_crate = _make_mat(Color(0.30, 0.21, 0.12, 1.0), 0.88, 0.0)
	_mat_sack = _make_mat(Color(0.42, 0.34, 0.23, 1.0), 0.96, 0.0)
	_mat_stone = _make_mat(Color(0.32, 0.30, 0.27, 1.0), 0.86, 0.02)
	_mat_wax = _make_mat(Color(0.78, 0.72, 0.58, 1.0), 0.55, 0.0)
	_mat_paper = _make_mat(Color(0.68, 0.61, 0.47, 1.0), 0.92, 0.0)
	_mat_glass_dim = _make_mat(Color(0.26, 0.31, 0.28, 0.58), 0.20, 0.15)
	_mat_glass_dim.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_glow_warm = _make_emissive_mat(Color(1.0, 0.88, 0.62, 1.0), Color(1.0, 0.76, 0.38, 1.0), 3.6, 0.2)
	_mat_flame = _make_emissive_mat(Color(1.0, 0.75, 0.28, 1.0), Color(1.0, 0.58, 0.16, 1.0), 4.8, 0.1)

func load_glb_or_fallback(path: String, fallback: Callable) -> Node3D:
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is PackedScene:
			var inst: Node = (res as PackedScene).instantiate()
			if inst is Node3D:
				return inst as Node3D
			if inst != null:
				inst.queue_free()
	var built: Variant = fallback.call()
	if built is Node3D:
		return built as Node3D
	return Node3D.new()

func _collect_mesh_aabb(node: Node, parent_xform: Transform3D, result: Dictionary) -> void:
	var local_xform: Transform3D = parent_xform
	if node is Node3D:
		local_xform = parent_xform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			var mesh_aabb: AABB = mi.mesh.get_aabb()
			var corners: Array[Vector3] = [
				mesh_aabb.position,
				mesh_aabb.position + Vector3(mesh_aabb.size.x, 0.0, 0.0),
				mesh_aabb.position + Vector3(0.0, mesh_aabb.size.y, 0.0),
				mesh_aabb.position + Vector3(0.0, 0.0, mesh_aabb.size.z),
				mesh_aabb.position + Vector3(mesh_aabb.size.x, mesh_aabb.size.y, 0.0),
				mesh_aabb.position + Vector3(mesh_aabb.size.x, 0.0, mesh_aabb.size.z),
				mesh_aabb.position + Vector3(0.0, mesh_aabb.size.y, mesh_aabb.size.z),
				mesh_aabb.position + mesh_aabb.size
			]
			for c: Vector3 in corners:
				var p: Vector3 = local_xform * c
				if not bool(result["init"]):
					result["min"] = p
					result["max"] = p
					result["init"] = true
				else:
					var mn: Vector3 = result["min"]
					var mx: Vector3 = result["max"]
					result["min"] = Vector3(minf(mn.x, p.x), minf(mn.y, p.y), minf(mn.z, p.z))
					result["max"] = Vector3(maxf(mx.x, p.x), maxf(mx.y, p.y), maxf(mx.z, p.z))
	for child: Node in node.get_children():
		_collect_mesh_aabb(child, local_xform, result)

func fit_model_to_height(model: Node3D, target_height: float, bottom_align: bool = true) -> Node3D:
	var wrapper: Node3D = Node3D.new()
	wrapper.add_child(model)
	var data: Dictionary = {"init": false, "min": Vector3.ZERO, "max": Vector3.ZERO}
	_collect_mesh_aabb(model, Transform3D.IDENTITY, data)
	if not bool(data["init"]):
		return wrapper
	var mn: Vector3 = data["min"]
	var mx: Vector3 = data["max"]
	var size: Vector3 = mx - mn
	if size.y > 0.001:
		var s: float = target_height / size.y
		model.scale = Vector3(s, s, s)
		var center_xz: Vector2 = Vector2((mn.x + mx.x) * 0.5, (mn.z + mx.z) * 0.5) * s
		var bottom_y: float = mn.y * s if bottom_align else ((mn.y + mx.y) * 0.5) * s
		model.position = Vector3(-center_xz.x, -bottom_y, -center_xz.y)
	return wrapper

func _add_visual_box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = node_name
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _add_visual_cylinder(parent: Node3D, node_name: String, pos: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = node_name
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 14
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _add_solid_box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 1
	parent.add_child(body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)
	return body

func _add_solid_cylinder(parent: Node3D, node_name: String, pos: Vector3, radius: float, height: float, mat: Material) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 1
	parent.add_child(body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	col.shape = shape
	body.add_child(col)

	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 14
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)
	return body

func _add_wall_segment(seg_name: String, p1: Vector2, p2: Vector2, y_bottom: float, y_top: float, mat: Material) -> void:
	var delta: Vector2 = p2 - p1
	var length: float = delta.length()
	var height: float = y_top - y_bottom
	if length <= 0.01 or height <= 0.01:
		return
	var mid: Vector2 = (p1 + p2) * 0.5
	var wall: StaticBody3D = _add_solid_box(
		self,
		seg_name,
		Vector3(mid.x, (y_bottom + y_top) * 0.5, mid.y),
		Vector3(length, height, WALL_THICKNESS),
		mat
	)
	wall.rotation.y = -atan2(delta.y, delta.x)

func _add_wall_with_door(wall_name: String, p1: Vector2, p2: Vector2, door_center: Vector2, door_w: float, door_h: float, mat: Material) -> void:
	var delta: Vector2 = p2 - p1
	if delta.length() <= 0.01:
		return
	var dir: Vector2 = delta.normalized()
	var angle_y: float = -atan2(dir.y, dir.x)
	var d_left: Vector2 = door_center - dir * (door_w * 0.5)
	var d_right: Vector2 = door_center + dir * (door_w * 0.5)

	_add_wall_segment(wall_name + "_L", p1, d_left, 0.0, WALL_HEIGHT, mat)
	_add_wall_segment(wall_name + "_R", d_right, p2, 0.0, WALL_HEIGHT, mat)
	_add_wall_segment(wall_name + "_Top", d_left, d_right, door_h, WALL_HEIGHT, mat)

	# Doorway wooden frame jambs and lintel
	var frame: Node3D = Node3D.new()
	frame.name = wall_name + "_DoorFrame"
	frame.position = Vector3(door_center.x, 0.0, door_center.y)
	frame.rotation.y = angle_y
	add_child(frame)
	_add_visual_box(frame, "Jamb_L", Vector3(-door_w * 0.5 - 0.05, door_h * 0.5, 0.0), Vector3(0.10, door_h, WALL_THICKNESS + 0.08), _mat_trim)
	_add_visual_box(frame, "Jamb_R", Vector3(door_w * 0.5 + 0.05, door_h * 0.5, 0.0), Vector3(0.10, door_h, WALL_THICKNESS + 0.08), _mat_trim)
	_add_visual_box(frame, "Lintel", Vector3(0.0, door_h + 0.06, 0.0), Vector3(door_w + 0.24, 0.14, WALL_THICKNESS + 0.10), _mat_trim)

func _build_floors_and_ceilings() -> void:
	# Room 1: Bedroom (-6..0, 2..8)
	_add_solid_box(self, "Floor_Bedroom", Vector3(-3.0, -0.15, 5.0), Vector3(6.3, 0.3, 6.3), _mat_floor_wood)
	_add_solid_box(self, "Ceiling_Bedroom", Vector3(-3.0, WALL_HEIGHT + 0.15, 5.0), Vector3(6.3, 0.3, 6.3), _mat_ceiling)

	# Room 2: Corridor (-6..6, -2..2)
	_add_solid_box(self, "Floor_Corridor", Vector3(0.0, -0.15, 0.0), Vector3(12.3, 0.3, 4.3), _mat_floor_wood)
	_add_solid_box(self, "Ceiling_Corridor", Vector3(0.0, WALL_HEIGHT + 0.15, 0.0), Vector3(12.3, 0.3, 4.3), _mat_ceiling)

	# Long weathered red haveli carpet runner in Corridor (pure visual, zero snag)
	var runner: MeshInstance3D = MeshInstance3D.new()
	var runner_mesh: BoxMesh = BoxMesh.new()
	runner_mesh.size = Vector3(10.6, 0.025, 1.5)
	runner.mesh = runner_mesh
	runner.material_override = _mat_carpet
	runner.position = Vector3(0.0, 0.012, 0.0)
	add_child(runner)

	# Room 3: Store Room (-6..0, -8..-2)
	_add_solid_box(self, "Floor_Store", Vector3(-3.0, -0.15, -5.0), Vector3(6.3, 0.3, 6.3), _mat_floor_tile)
	_add_solid_box(self, "Ceiling_Store", Vector3(-3.0, WALL_HEIGHT + 0.15, -5.0), Vector3(6.3, 0.3, 6.3), _mat_ceiling)

	# Room 4: Main Exit Hall (0..6, -8..-2)
	_add_solid_box(self, "Floor_ExitHall", Vector3(3.0, -0.15, -5.0), Vector3(6.3, 0.3, 6.3), _mat_floor_tile)
	_add_solid_box(self, "Ceiling_ExitHall", Vector3(3.0, WALL_HEIGHT + 0.15, -5.0), Vector3(6.3, 0.3, 6.3), _mat_ceiling)

	# Small bedroom rug
	var bed_rug: MeshInstance3D = MeshInstance3D.new()
	var br_mesh: BoxMesh = BoxMesh.new()
	br_mesh.size = Vector3(2.8, 0.025, 3.2)
	bed_rug.mesh = br_mesh
	bed_rug.material_override = _mat_carpet
	bed_rug.position = Vector3(-3.0, 0.012, 5.2)
	add_child(bed_rug)

func _build_outer_and_inner_walls() -> void:
	# Bedroom outer walls
	_add_wall_segment("Wall_Bed_South", Vector2(-6.0, 8.0), Vector2(0.0, 8.0), 0.0, WALL_HEIGHT, _mat_wall)
	_add_wall_segment("Wall_Bed_West", Vector2(-6.0, 2.0), Vector2(-6.0, 8.0), 0.0, WALL_HEIGHT, _mat_wall)
	_add_wall_segment("Wall_Bed_East", Vector2(0.0, 2.0), Vector2(0.0, 8.0), 0.0, WALL_HEIGHT, _mat_wall_stain)
	# Bedroom <-> Corridor door wall
	_add_wall_with_door("Wall_Bed_North", Vector2(-6.0, 2.0), Vector2(0.0, 2.0), Vector2(-3.0, 2.0), DOOR_WIDTH, DOOR_HEIGHT, _mat_wall)

	# Corridor South East / West / East outer walls
	_add_wall_segment("Wall_Corr_SouthE", Vector2(0.0, 2.0), Vector2(6.0, 2.0), 0.0, WALL_HEIGHT, _mat_wall_stain)
	_add_wall_segment("Wall_Corr_West", Vector2(-6.0, -2.0), Vector2(-6.0, 2.0), 0.0, WALL_HEIGHT, _mat_wall)
	_add_wall_segment("Wall_Corr_East", Vector2(6.0, -2.0), Vector2(6.0, 2.0), 0.0, WALL_HEIGHT, _mat_wall)

	# Corridor <-> Store Room door wall
	_add_wall_with_door("Wall_Store_South", Vector2(-6.0, -2.0), Vector2(0.0, -2.0), Vector2(-3.0, -2.0), DOOR_WIDTH, DOOR_HEIGHT, _mat_wall_stain)
	# Corridor <-> Exit Hall door wall
	_add_wall_with_door("Wall_Exit_South", Vector2(0.0, -2.0), Vector2(6.0, -2.0), Vector2(3.0, -2.0), DOOR_WIDTH, DOOR_HEIGHT, _mat_wall)

	# Store Room & Exit Hall dividing wall + outer walls
	_add_wall_segment("Wall_North_Divider", Vector2(0.0, -8.0), Vector2(0.0, -2.0), 0.0, WALL_HEIGHT, _mat_wall_stain)
	_add_wall_segment("Wall_Store_West", Vector2(-6.0, -8.0), Vector2(-6.0, -2.0), 0.0, WALL_HEIGHT, _mat_wall_stain)
	_add_wall_segment("Wall_Store_North", Vector2(-6.0, -8.0), Vector2(0.0, -8.0), 0.0, WALL_HEIGHT, _mat_wall_stain)
	_add_wall_segment("Wall_Exit_East", Vector2(6.0, -8.0), Vector2(6.0, -2.0), 0.0, WALL_HEIGHT, _mat_wall)
	_add_wall_with_door("Wall_Exit_North", Vector2(0.0, -8.0), Vector2(6.0, -8.0), Vector2(3.0, -8.0), 1.9, 2.6, _mat_wall)

	# Exterior darkness vestibule behind Main Exit Door so player sees glowing escape moonlit fog when it opens!
	_add_solid_box(self, "Escape_Ground", Vector3(3.0, -0.15, -10.5), Vector3(6.5, 0.3, 5.0), _mat_floor_tile)
	var escape_glow: OmniLight3D = OmniLight3D.new()
	escape_glow.position = Vector3(3.0, 2.2, -10.2)
	escape_glow.light_color = Color(0.55, 0.85, 1.0, 1.0)
	escape_glow.light_energy = 2.4
	escape_glow.omni_range = 8.0
	escape_glow.shadow_enabled = false
	add_child(escape_glow)

	# Baseboards / skirting along walls for rich architectural depth
	_add_solid_box(self, "Skirt_Bed_S", Vector3(-3.0, 0.08, 7.82), Vector3(5.8, 0.16, 0.06), _mat_trim)
	_add_solid_box(self, "Skirt_Corr_S", Vector3(3.0, 0.08, 1.82), Vector3(5.8, 0.16, 0.06), _mat_trim)
	_add_solid_box(self, "Skirt_Exit_N_L", Vector3(1.0, 0.08, -7.82), Vector3(2.0, 0.16, 0.06), _mat_trim)
	_add_solid_box(self, "Skirt_Exit_N_R", Vector3(5.0, 0.08, -7.82), Vector3(2.0, 0.16, 0.06), _mat_trim)

func _build_door_fallback(width: float, height: float) -> Node3D:
	var root: Node3D = Node3D.new()
	var panel: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(width, height, 0.11)
	panel.mesh = mesh
	panel.material_override = _mat_table_wood
	panel.position = Vector3(0.0, height * 0.5, 0.0)
	root.add_child(panel)

	var handle: MeshInstance3D = MeshInstance3D.new()
	var h_mesh: SphereMesh = SphereMesh.new()
	h_mesh.radius = 0.055
	handle.mesh = h_mesh
	handle.material_override = _mat_gold
	handle.position = Vector3(width * 0.36, 1.05, 0.09)
	root.add_child(handle)
	return root

func _create_door(door_name: String, center_pos: Vector3, door_w: float, door_h: float, swing_dir: float, is_exit: bool) -> Interactable:
	var inter: Interactable = Interactable.new()
	inter.name = door_name
	inter.position = center_pos
	inter.kind = Interactable.Kind.EXIT_DOOR if is_exit else Interactable.Kind.DOOR
	inter.display_label = "Main Exit Darwaza" if is_exit else "Darwaza Kholo"
	inter.door_swing_angle = swing_dir * 1.62
	add_child(inter)

	var pivot: Node3D = Node3D.new()
	pivot.name = "HingePivot"
	pivot.position = Vector3(-door_w * 0.5, 0.0, 0.0)
	inter.add_child(pivot)
	inter.pivot_node = pivot

	var raw_door: Node3D = load_glb_or_fallback("res://assets/models/door_wood.glb", func() -> Node3D: return _build_door_fallback(door_w, door_h))
	var fitted: Node3D = fit_model_to_height(raw_door, door_h, true)
	fitted.position = Vector3(door_w * 0.5, 0.0, 0.0)
	pivot.add_child(fitted)

	# Solid wood backing/handle guarantee so door is clearly readable against dark shadows
	var body: StaticBody3D = StaticBody3D.new()
	body.name = door_name + "_Body"
	body.collision_layer = 3 # World (1) + Interactable (2)
	body.collision_mask = 1
	body.position = Vector3(door_w * 0.5, door_h * 0.5, 0.0)
	body.set_meta("interactable", inter)
	pivot.add_child(body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(door_w, door_h, 0.16)
	col.shape = shape
	body.add_child(col)
	inter.collision_shape = col

	# Interaction brass knob marker
	var knob: MeshInstance3D = MeshInstance3D.new()
	var k_mesh: SphereMesh = SphereMesh.new()
	k_mesh.radius = 0.055
	knob.mesh = k_mesh
	knob.material_override = _mat_gold
	knob.position = Vector3(door_w * 0.86, 1.05, 0.11)
	pivot.add_child(knob)

	var knob_b: MeshInstance3D = MeshInstance3D.new()
	knob_b.mesh = k_mesh
	knob_b.material_override = _mat_gold
	knob_b.position = Vector3(door_w * 0.86, 1.05, -0.11)
	pivot.add_child(knob_b)

	if is_exit:
		var lock_grp: Node3D = Node3D.new()
		lock_grp.name = "GoldenPadlock"
		lock_grp.position = Vector3(door_w * 0.5, 1.25, 0.16)
		pivot.add_child(lock_grp)

		var lock_body: MeshInstance3D = MeshInstance3D.new()
		var lb_mesh: BoxMesh = BoxMesh.new()
		lb_mesh.size = Vector3(0.28, 0.30, 0.10)
		lock_body.mesh = lb_mesh
		lock_body.material_override = _mat_gold
		lock_grp.add_child(lock_body)

		var bar: MeshInstance3D = MeshInstance3D.new()
		var bar_mesh: BoxMesh = BoxMesh.new()
		bar_mesh.size = Vector3(1.55, 0.12, 0.08)
		bar.mesh = bar_mesh
		bar.material_override = _mat_iron
		bar.position = Vector3(0.0, 0.0, -0.03)
		lock_grp.add_child(bar)

		inter.padlock_node = lock_grp
		exit_door = inter

	doors.append(inter)
	interactables.append(inter)
	return inter

func _build_doors() -> void:
	# Bedroom Door -> Corridor
	_create_door("Door_Bedroom", Vector3(-3.0, 0.0, 2.0), DOOR_WIDTH, DOOR_HEIGHT, -1.0, false)
	# Store Room Door -> Corridor
	_create_door("Door_Store", Vector3(-3.0, 0.0, -2.0), DOOR_WIDTH, DOOR_HEIGHT, 1.0, false)
	# Exit Hall Door -> Corridor
	_create_door("Door_ExitHall", Vector3(3.0, 0.0, -2.0), DOOR_WIDTH, DOOR_HEIGHT, 1.0, false)
	# Main Exit Door -> Escape Vestibule
	_create_door("Door_MainExit", Vector3(3.0, 0.0, -8.0), 1.9, 2.6, 1.0, true)

func _build_framed_painting(parent: Node3D, p_name: String, pos: Vector3, rot_y: float, width: float, height: float, dark_canvas: bool) -> void:
	var grp: Node3D = Node3D.new()
	grp.name = p_name
	grp.position = pos
	grp.rotation.y = rot_y
	parent.add_child(grp)

	_add_visual_box(grp, "Frame", Vector3(0.0, 0.0, 0.0), Vector3(width + 0.14, height + 0.14, 0.05), _mat_gold)
	_add_visual_box(grp, "InnerTrim", Vector3(0.0, 0.0, 0.02), Vector3(width + 0.06, height + 0.06, 0.03), _mat_trim)
	_add_visual_box(grp, "Canvas", Vector3(0.0, 0.0, 0.032), Vector3(width, height, 0.02), _mat_canvas_dark if dark_canvas else _mat_canvas_portrait)

	if not dark_canvas:
		_add_visual_box(grp, "PortraitShoulders", Vector3(0.0, -height * 0.24, 0.044), Vector3(width * 0.56, height * 0.34, 0.01), _mat_trim)
		_add_visual_cylinder(grp, "PortraitHead", Vector3(0.0, height * 0.08, 0.046), width * 0.14, 0.015, _mat_paper)

func _add_candle(parent: Node3D, c_name: String, pos: Vector3, add_light: bool = false, light_energy: float = 0.65) -> void:
	var grp: Node3D = Node3D.new()
	grp.name = c_name
	grp.position = pos
	parent.add_child(grp)

	_add_visual_cylinder(grp, "Holder", Vector3(0.0, 0.015, 0.0), 0.075, 0.03, _mat_gold)
	_add_visual_cylinder(grp, "Wax", Vector3(0.0, 0.11, 0.0), 0.03, 0.16, _mat_wax)
	var flame: MeshInstance3D = _add_visual_cylinder(grp, "Flame", Vector3(0.0, 0.22, 0.0), 0.016, 0.06, _mat_flame)
	candle_flames.append(flame)

	if add_light:
		var omni: OmniLight3D = OmniLight3D.new()
		omni.position = Vector3(0.0, 0.28, 0.0)
		omni.light_color = Color(1.0, 0.68, 0.32, 1.0)
		omni.light_energy = light_energy
		omni.omni_range = 4.6
		omni.shadow_enabled = false
		grp.add_child(omni)
		flicker_lights.append(omni)

func _add_table(parent: Node3D, t