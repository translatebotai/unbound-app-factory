class_name HaveliBuilder
extends Node3D

const WALL_HEIGHT: float = 3.4
const WALL_THICK: float = 0.30
const DOOR_WIDTH: float = 1.25
const DOOR_HEIGHT: float = 2.25

var doors: Array[Interactable] = []
var interactables: Array[Interactable] = []
var exit_door: Interactable = null
var flicker_lights: Array[OmniLight3D] = []
var _flicker_base_energies: Array[float] = []
var _flicker_phases: Array[float] = []
var _built: bool = false

var _mat_wall: StandardMaterial3D
var _mat_wall_stain: StandardMaterial3D
var _mat_floor_wood: StandardMaterial3D
var _mat_floor_tile: StandardMaterial3D
var _mat_ceiling: StandardMaterial3D
var _mat_carpet: StandardMaterial3D
var _mat_trim: StandardMaterial3D
var _mat_table_wood: StandardMaterial3D
var _mat_gold: StandardMaterial3D
var _mat_iron: StandardMaterial3D
var _mat_fabric_cream: StandardMaterial3D
var _mat_fabric_red: StandardMaterial3D
var _mat_parchment: StandardMaterial3D
var _mat_stone: StandardMaterial3D
var _mat_glass_glow: StandardMaterial3D
var _mat_canvas_dark: StandardMaterial3D
var _mat_canvas_muted: StandardMaterial3D

func _ready() -> void:
	build_haveli()

func build_haveli() -> void:
	if _built:
		return
	_built = true
	_init_materials()
	_build_floors_and_ceilings()
	_build_outer_and_inner_walls()
	_build_doors()
	_build_bedroom_props()
	_build_corridor_props()
	_build_store_room_props()
	_build_exit_hall_props()
	_build_ceiling_lights()

func _process(_delta: float) -> void:
	update_flicker_lights(Time.get_ticks_msec() * 0.001)

func update_flicker_lights(t: float) -> void:
	for i in range(flicker_lights.size()):
		var light: OmniLight3D = flicker_lights[i]
		if not is_instance_valid(light):
			continue
		var base_e: float = _flicker_base_energies[i]
		var phase: float = _flicker_phases[i]
		var wave: float = sin(t * 7.3 + phase) * 0.06 + sin(t * 17.9 + phase * 1.7) * 0.04
		var dip: float = 0.0
		if sin(t * 1.3 + phase * 2.3) > 0.96:
			dip = -0.22
		light.light_energy = maxf(0.15, base_e * (1.0 + wave + dip))

func _init_materials() -> void:
	_mat_wall = _make_plaster_material(Color(0.56, 0.50, 0.42, 1.0), Color(0.42, 0.36, 0.30, 1.0), 0.92, 11)
	_mat_wall_stain = _make_plaster_material(Color(0.43, 0.39, 0.33, 1.0), Color(0.24, 0.22, 0.18, 1.0), 0.95, 29)
	_mat_floor_wood = _make_wood_material(Color(0.27, 0.17, 0.10, 1.0), Color(0.16, 0.10, 0.06, 1.0), 0.78, 41)
	_mat_floor_tile = _make_tile_material(Color(0.32, 0.30, 0.27, 1.0), Color(0.18, 0.17, 0.15, 1.0), 0.74)
	_mat_ceiling = _make_plaster_material(Color(0.26, 0.23, 0.20, 1.0), Color(0.16, 0.14, 0.12, 1.0), 0.96, 53)
	_mat_carpet = _make_carpet_material(Color(0.38, 0.09, 0.08, 1.0), Color(0.22, 0.05, 0.04, 1.0), Color(0.56, 0.42, 0.18, 1.0))
	_mat_trim = _make_wood_material(Color(0.15, 0.09, 0.05, 1.0), Color(0.08, 0.05, 0.03, 1.0), 0.68, 67)
	_mat_table_wood = _make_wood_material(Color(0.30, 0.18, 0.10, 1.0), Color(0.18, 0.10, 0.05, 1.0), 0.62, 73)
	_mat_gold = _make_solid_material(Color(0.82, 0.63, 0.22, 1.0), 0.32, 0.85)
	_mat_iron = _make_solid_material(Color(0.18, 0.19, 0.21, 1.0), 0.48, 0.78)
	_mat_fabric_cream = _make_solid_material(Color(0.68, 0.62, 0.50, 1.0), 0.92, 0.0)
	_mat_fabric_red = _make_solid_material(Color(0.45, 0.11, 0.10, 1.0), 0.88, 0.0)
	_mat_parchment = _make_solid_material(Color(0.82, 0.74, 0.56, 1.0), 0.85, 0.0)
	_mat_stone = _make_plaster_material(Color(0.40, 0.37, 0.33, 1.0), Color(0.26, 0.24, 0.21, 1.0), 0.88, 89)
	_mat_canvas_dark = _make_solid_material(Color(0.16, 0.12, 0.10, 1.0), 0.75, 0.0)
	_mat_canvas_muted = _make_solid_material(Color(0.28, 0.21, 0.16, 1.0), 0.78, 0.0)

	_mat_glass_glow = StandardMaterial3D.new()
	_mat_glass_glow.albedo_color = Color(1.0, 0.84, 0.48, 1.0)
	_mat_glass_glow.emission_enabled = true
	_mat_glass_glow.emission = Color(1.0, 0.72, 0.32, 1.0)
	_mat_glass_glow.emission_energy_multiplier = 2.6
	_mat_glass_glow.roughness = 0.25

func _make_solid_material(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mat.metallic = metal
	return mat

func _make_plaster_material(base_col: Color, stain_col: Color, rough: float, seed_val: int) -> StandardMaterial3D:
	var size: int = 128
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val
	for y in range(size):
		var damp: float = clampf((float(y) / float(size) - 0.55) * 1.4, 0.0, 0.65)
		for x in range(size):
			var n: float = rng.randf() * 0.20 + sin(float(x) * 0.11 + float(seed_val)) * 0.06 + cos(float(y) * 0.09) * 0.06
			var t: float = clampf(n + damp * 0.65, 0.0, 1.0)
			img.set_pixel(x, y, base_col.lerp(stain_col, t))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = rough
	mat.uv1_scale = Vector3(2.0, 1.5, 1.0)
	return mat

func _make_wood_material(col_a: Color, col_b: Color, rough: float, seed_val: int) -> StandardMaterial3D:
	var size: int = 128
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val
	for y in range(size):
		var plank_seam: float = 1.0 if (y % 16 == 0) else 0.0
		var plank_tint: float = fmod(float((y / 16) * 37 + seed_val), 10.0) * 0.04
		for x in range(size):
			var grain: float = sin(float(y) * 0.55 + sin(float(x) * 0.08) * 1.8) * 0.5 + 0.5
			var noise: float = rng.randf() * 0.08
			var t: float = clampf(grain * 0.55 + plank_tint + noise, 0.0, 1.0)
			var c: Color = col_a.lerp(col_b, t)
			if plank_seam > 0.5:
				c = col_b.darkened(0.35)
			img.set_pixel(x, y, c)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = rough
	mat.uv1_scale = Vector3(2.0, 2.0, 1.0)
	return mat

func _make_tile_material(col_a: Color, col_b: Color, rough: float) -> StandardMaterial3D:
	var size: int = 128
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var tx: int = x / 32
			var ty: int = y / 32
			var grout: bool = (x % 32 == 0 or y % 32 == 0 or x % 32 == 31 or y % 32 == 31)
			if grout:
				img.set_pixel(x, y, col_b.darkened(0.35))
			elif (tx + ty) % 2 == 0:
				img.set_pixel(x, y, col_a)
			else:
				img.set_pixel(x, y, col_b)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = rough
	mat.uv1_scale = Vector3(3.0, 3.0, 1.0)
	return mat

func _make_carpet_material(col_main: Color, col_dark: Color, col_gold: Color) -> StandardMaterial3D:
	var size: int = 128
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var border: bool = (x < 8 or x >= size - 8 or y < 8 or y >= size - 8)
			var inner_line: bool = (x == 12 or x == size - 13 or y == 12 or y == size - 13)
			var diamond: bool = ((absi((x % 32) - 16) + absi((y % 32) - 16)) < 6)
			if inner_line:
				img.set_pixel(x, y, col_gold)
			elif border:
				img.set_pixel(x, y, col_dark)
			elif diamond:
				img.set_pixel(x, y, col_gold.lerp(col_main, 0.45))
			else:
				img.set_pixel(x, y, col_main if ((x + y) % 4 != 0) else col_dark.lerp(col_main, 0.55))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.96
	mat.uv1_scale = Vector3(2.0, 1.0, 1.0)
	return mat

func load_glb_or_fallback(path: String, fallback_builder: Callable) -> Node3D:
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is PackedScene:
			var inst: Node = (res as PackedScene).instantiate()
			if inst is Node3D:
				return inst as Node3D
	var built: Variant = fallback_builder.call()
	if built is Node3D:
		return built as Node3D
	return Node3D.new()

func fit_model_to_height(model: Node3D, target_height: float, bottom_align: bool = true) -> Node3D:
	var wrapper: Node3D = Node3D.new()
	wrapper.add_child(model)
	var bounds: Dictionary = {"valid": false, "aabb": AABB()}
	_accumulate_aabb(model, Transform3D.IDENTITY, bounds)
	if bool(bounds["valid"]):
		var aabb: AABB = bounds["aabb"] as AABB
		if aabb.size.y > 0.001:
			var s: float = target_height / aabb.size.y
			model.scale = Vector3(s, s, s)
			var center_x: float = (aabb.position.x + aabb.size.x * 0.5) * s
			var center_z: float = (aabb.position.z + aabb.size.z * 0.5) * s
			var offset_y: float = -aabb.position.y * s if bottom_align else -(aabb.position.y + aabb.size.y * 0.5) * s
			model.position = Vector3(-center_x, offset_y, -center_z)
	return wrapper

func _accumulate_aabb(node: Node, parent_xform: Transform3D, bounds: Dictionary) -> void:
	var current_xform: Transform3D = parent_xform
	if node is Node3D:
		current_xform = parent_xform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			var local_aabb: AABB = mi.mesh.get_aabb()
			var transformed_aabb: AABB = current_xform * local_aabb
			if not bool(bounds["valid"]):
				bounds["aabb"] = transformed_aabb
				bounds["valid"] = true
			else:
				bounds["aabb"] = (bounds["aabb"] as AABB).merge(transformed_aabb)
	for child in node.get_children():
		_accumulate_aabb(child, current_xform, bounds)

func _add_solid_box(parent: Node3D, p_name: String, pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = p_name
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

func _add_visual_box(parent: Node3D, p_name: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = p_name
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _add_visual_cylinder(parent: Node3D, p_name: String, pos: Vector3, top_r: float, bottom_r: float, height: float, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = p_name
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bottom_r
	mesh.height = height
	mesh.radial_segments = 12
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _add_wall_segment(p_name: String, p_start: Vector2, p_end: Vector2, y_bottom: float, y_top: float, mat: Material) -> void:
	var delta: Vector2 = p_end - p_start
	var length: float = delta.length()
	var height: float = y_top - y_bottom
	if length < 0.01 or height < 0.01:
		return
	var dir: Vector2 = delta / length
	var mid_xz: Vector2 = (p_start + p_end) * 0.5
	var center: Vector3 = Vector3(mid_xz.x, (y_bottom + y_top) * 0.5, mid_xz.y)
	var horizontal: bool = absf(dir.x) > 0.5
	var size: Vector3 = Vector3(length, height, WALL_THICK) if horizontal else Vector3(WALL_THICK, height, length)
	_add_solid_box(self, p_name, center, size, mat)

func _add_wall_with_door(p_name: String, p_start: Vector2, p_end: Vector2, door_center_xz: Vector2, door_w: float, door_h: float, mat: Material) -> void:
	var dir: Vector2 = (p_end - p_start).normalized()
	var d_start: Vector2 = door_center_xz - dir * (door_w * 0.5)
	var d_end: Vector2 = door_center_xz + dir * (door_w * 0.5)

	if p_start.distance_to(d_start) > 0.02:
		_add_wall_segment(p_name + "_Left", p_start, d_start, 0.0, WALL_HEIGHT, mat)
	if d_end.distance_to(p_end) > 0.02:
		_add_wall_segment(p_name + "_Right", d_end, p_end, 0.0, WALL_HEIGHT, mat)
	_add_wall_segment(p_name + "_Lintel", d_start, d_end, door_h, WALL_HEIGHT, mat)

	# Dark wooden doorframe trim posts
	var horizontal: bool = absf(dir.x) > 0.5
	var post_size: Vector3 = Vector3(0.11, door_h, WALL_THICK + 0.08) if horizontal else Vector3(WALL_THICK + 0.08, door_h, 0.11)
	_add_solid_box(self, p_name + "_PostL", Vector3(d_start.x, door_h * 0.5, d_start.y), post_size, _mat_trim)
	_add_solid_box(self, p_name + "_PostR", Vector3(d_end.x, door_h * 0.5, d_end.y), post_size, _mat_trim)
	var top_size: Vector3 = Vector3(door_w + 0.18, 0.12, WALL_THICK + 0.09) if horizontal else Vector3(WALL_THICK + 0.09, 0.12, door_w + 0.18)
	_add_solid_box(self, p_name + "_TopTrim", Vector3(door_center_xz.x, door_h + 0.04, door_center_xz.y), top_size, _mat_trim)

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
	_add_visual_box(grp, "Canvas", Vector3(0.0, 0.0, 0.032), Vector3(width, height, 0.02), _mat_canvas_dark if