class_name HaveliBuilder
extends RefCounted

const HALF_W: float = 12.0
const HALF_D: float = 10.0
const WALL_HEIGHT: float = 4.0
const WALL_THICK: float = 0.3
const DOOR_W: float = 1.4
const DOOR_H: float = 2.5
const EXIT_DOOR_W: float = 1.8
const EXIT_DOOR_H: float = 2.7

var _root: Node3D

var exit_door_node: Node3D
var fuse_box_node: Node3D
var fuse_nodes: Array[Node3D] = []
var doors: Array[Node3D] = []
var hiding_spots: Array[Node3D] = []
var candle_lights: Array[OmniLight3D] = []
var candle_base_energies: Array[float] = []
var patrol_waypoints: Array[Vector3] = []

var _mat_wall: StandardMaterial3D
var _mat_floor: StandardMaterial3D
var _mat_ceiling: StandardMaterial3D
var _mat_trim: StandardMaterial3D
var _mat_wood: StandardMaterial3D
var _mat_door: StandardMaterial3D
var _mat_stone: StandardMaterial3D
var _mat_carpet: StandardMaterial3D
var _mat_velvet: StandardMaterial3D
var _mat_metal: StandardMaterial3D
var _mat_brass: StandardMaterial3D
var _mat_wax: StandardMaterial3D
var _mat_flame: StandardMaterial3D
var _mat_fuse_glow: StandardMaterial3D
var _mat_indicator_red: StandardMaterial3D
var _mat_indicator_green: StandardMaterial3D
var _mat_book_mats: Array[StandardMaterial3D] = []


func build(root: Node3D) -> void:
	_root = root
	fuse_nodes.clear()
	doors.clear()
	hiding_spots.clear()
	candle_lights.clear()
	candle_base_energies.clear()
	patrol_waypoints.clear()

	_init_materials()
	_build_shell()
	_build_foyer()
	_build_parlor()
	_build_study()
	_build_dining()
	_build_kitchen()
	_build_courtyard()
	_build_objectives_and_hiding()
	_init_patrol_waypoints()


func _init_materials() -> void:
	_mat_wall = StandardMaterial3D.new()
	_mat_wall.albedo_texture = _make_plaster_texture()
	_mat_wall.roughness = 0.92
	_mat_wall.uv1_scale = Vector3(3.0, 1.5, 1.0)

	_mat_floor = StandardMaterial3D.new()
	_mat_floor.albedo_texture = _make_tile_texture()
	_mat_floor.roughness = 0.78
	_mat_floor.uv1_scale = Vector3(8.0, 7.0, 1.0)

	_mat_ceiling = StandardMaterial3D.new()
	_mat_ceiling.albedo_texture = _make_wood_texture(Color(0.18, 0.12, 0.08), Color(0.09, 0.06, 0.04))
	_mat_ceiling.roughness = 0.88
	_mat_ceiling.uv1_scale = Vector3(6.0, 5.0, 1.0)

	_mat_trim = StandardMaterial3D.new()
	_mat_trim.albedo_texture = _make_wood_texture(Color(0.16, 0.10, 0.06), Color(0.07, 0.04, 0.02))
	_mat_trim.roughness = 0.72

	_mat_wood = StandardMaterial3D.new()
	_mat_wood.albedo_texture = _make_wood_texture(Color(0.29, 0.18, 0.10), Color(0.16, 0.09, 0.05))
	_mat_wood.roughness = 0.68

	_mat_door = StandardMaterial3D.new()
	_mat_door.albedo_texture = _make_wood_texture(Color(0.22, 0.12, 0.07), Color(0.10, 0.05, 0.03))
	_mat_door.roughness = 0.62

	_mat_stone = StandardMaterial3D.new()
	_mat_stone.albedo_texture = _make_stone_texture()
	_mat_stone.roughness = 0.9

	_mat_carpet = StandardMaterial3D.new()
	_mat_carpet.albedo_texture = _make_carpet_texture(Color(0.38, 0.09, 0.08), Color(0.68, 0.50, 0.22))
	_mat_carpet.roughness = 0.96

	_mat_velvet = StandardMaterial3D.new()
	_mat_velvet.albedo_texture = _make_carpet_texture(Color(0.11, 0.18, 0.17), Color(0.58, 0.46, 0.24))
	_mat_velvet.roughness = 0.94

	_mat_metal = StandardMaterial3D.new()
	_mat_metal.albedo_color = Color(0.18, 0.18, 0.19)
	_mat_metal.metallic = 0.85
	_mat_metal.roughness = 0.42

	_mat_brass = StandardMaterial3D.new()
	_mat_brass.albedo_color = Color(0.68, 0.52, 0.22)
	_mat_brass.metallic = 0.82
	_mat_brass.roughness = 0.34

	_mat_wax = StandardMaterial3D.new()
	_mat_wax.albedo_color = Color(0.84, 0.78, 0.64)
	_mat_wax.roughness = 0.55

	_mat_flame = StandardMaterial3D.new()
	_mat_flame.albedo_color = Color(1.0, 0.76, 0.30)
	_mat_flame.emission_enabled = true
	_mat_flame.emission = Color(1.0, 0.62, 0.18)
	_mat_flame.emission_energy_multiplier = 4.2
	_mat_flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_mat_fuse_glow = StandardMaterial3D.new()
	_mat_fuse_glow.albedo_color = Color(0.88, 0.92, 0.65)
	_mat_fuse_glow.emission_enabled = true
	_mat_fuse_glow.emission = Color(0.95, 0.78, 0.25)
	_mat_fuse_glow.emission_energy_multiplier = 1.6
	_mat_fuse_glow.roughness = 0.3

	_mat_indicator_red = StandardMaterial3D.new()
	_mat_indicator_red.albedo_color = Color(0.9, 0.12, 0.1)
	_mat_indicator_red.emission_enabled = true
	_mat_indicator_red.emission = Color(0.95, 0.12, 0.08)
	_mat_indicator_red.emission_energy_multiplier = 2.4

	_mat_indicator_green = StandardMaterial3D.new()
	_mat_indicator_green.albedo_color = Color(0.16, 0.85, 0.32)
	_mat_indicator_green.emission_enabled = true
	_mat_indicator_green.emission = Color(0.18, 0.95, 0.36)
	_mat_indicator_green.emission_energy_multiplier = 2.4

	_mat_book_mats.clear()
	var book_colors: Array[Color] = [
		Color(0.36, 0.11, 0.10),
		Color(0.14, 0.22, 0.15),
		Color(0.15, 0.16, 0.28),
		Color(0.38, 0.27, 0.14),
		Color(0.28, 0.16, 0.24),
	]
	for bc: Color in book_colors:
		var bm := StandardMaterial3D.new()
		bm.albedo_color = bc
		bm.roughness = 0.85
		_mat_book_mats.append(bm)


func _make_plaster_texture() -> ImageTexture:
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var damp: float = clampf((float(y) - 76.0) / 52.0, 0.0, 1.0)
		for x in range(w):
			var n1: float = sin(float(x) * 0.17 + float(y) * 0.11) * 0.5 + 0.5
			var n2: float = sin(float(x) * 0.43 - float(y) * 0.29) * 0.5 + 0.5
			var grain: float = (n1 * 0.6 + n2 * 0.4) * 0.08
			var base_r: float = 0.44 + grain - damp * 0.14
			var base_g: float = 0.38 + grain - damp * 0.13
			var base_b: float = 0.30 + grain * 0.8 - damp * 0.11
			img.set_pixel(x, y, Color(clampf(base_r, 0.0, 1.0), clampf(base_g, 0.0, 1.0), clampf(base_b, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _make_wood_texture(base_col: Color, dark_col: Color) -> ImageTexture:
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var plank_edge: bool = (y % 32 == 0) or (y % 32 == 1)
		for x in range(w):
			var streak: float = sin(float(y) * 0.55 + sin(float(x) * 0.09) * 2.2) * 0.5 + 0.5
			var fine: float = sin(float(y) * 1.9 + float(x) * 0.05) * 0.5 + 0.5
			var t: float = streak * 0.7 + fine * 0.3
			var col: Color = base_col.lerp(dark_col, t * 0.65)
			if plank_edge:
				col = dark_col.darkened(0.35)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _make_tile_texture() -> ImageTexture:
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var tx: int = x / 64
			var ty: int = y / 64
			var lx: int = x % 64
			var ly: int = y % 64
			var is_grout: bool = (lx < 2 or ly < 2 or lx > 62 or ly > 62)
			if is_grout:
				img.set_pixel(x, y, Color(0.11, 0.09, 0.08))
			else:
				var checker: bool = ((tx + ty) % 2) == 0
				var grit: float = (sin(float(x) * 0.27 + float(y) * 0.31) * 0.5 + 0.5) * 0.06
				var col: Color
				if checker:
					col = Color(0.28 + grit, 0.25 + grit, 0.21 + grit)
				else:
					col = Color(0.19 + grit, 0.16 + grit, 0.13 + grit)
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _make_stone_texture() -> ImageTexture:
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var row: int = y / 32
		var offset: int = (row % 2) * 32
		for x in range(w):
			var bx: int = (x + offset) % 64
			var by: int = y % 32
			var mortar: bool = (bx < 2 or by < 2)
			if mortar:
				img.set_pixel(x, y, Color(0.14, 0.13, 0.11))
			else:
				var rough: float = (sin(float(x) * 0.38 + float(y) * 0.41) * 0.5 + 0.5) * 0.08
				var tone: float = 0.28 + rough + float((row * 3 + ((x + offset) / 64)) % 3) * 0.02
				img.set_pixel(x, y, Color(tone, tone * 0.94, tone * 0.85))
	return ImageTexture.create_from_image(img)


func _make_carpet_texture(base_col: Color, accent_col: Color) -> ImageTexture:
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var border: bool = (x < 10 or x >= w - 10 or y < 10 or y >= h - 10)
			var inner_border: bool = (x >= 16 and x < 20) or (x >= w - 20 and x < w - 16) or (y >= 16 and y < 20) or (y >= h - 20 and y < h - 16)
			var dx: float = absf(float(x) - 64.0)
			var dy: float = absf(float(y) - 64.0)
			var diamond: float = dx + dy
			var weave: float = (sin(float(x) * 1.4) * cos(float(y) * 1.4)) * 0.03
			var col: Color = base_col
			if border:
				col = base_col.darkened(0.32)
			elif inner_border:
				col = accent_col
			elif diamond < 28.0 and diamond > 22.0:
				col = accent_col
			elif diamond < 12.0:
				col = accent_col.darkened(0.18)
			elif ((x / 16) + (y / 16)) % 2 == 0 and dx > 28.0 and dy > 28.0:
				col = base_col.lightened(0.08)
			col = Color(clampf(col.r + weave, 0.0, 1.0), clampf(col.g + weave, 0.0, 1.0), clampf(col.b + weave, 0.0, 1.0))
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _make_portrait_texture(creepy: bool) -> ImageTexture:
	var w := 96
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg := Color(0.08, 0.05, 0.05) if creepy else Color(0.11, 0.09, 0.07)
	for y in range(h):
		for x in range(w):
			var head_d: float = ((float(x) - 48.0) / 18.0) * ((float(x) - 48.0) / 18.0) + ((float(y) - 46.0) / 24.0) * ((float(y) - 46.0) / 24.0)
			var body_d: float = ((float(x) - 48.0) / 34.0) * ((float(x) - 48.0) / 34.0) + ((float(y) - 108.0) / 38.0) * ((float(y) - 108.0) / 38.0)
			var col: Color = bg
			if body_d < 1.0:
				col = Color(0.14, 0.09, 0.09) if creepy else Color(0.16, 0.14, 0.12)
			if head_d < 1.0:
				var shade: float = clampf(1.0 - head_d * 0.48, 0.45, 1.0)
				col = Color(0.56 * shade, 0.46 * shade, 0.39 * shade) if not creepy else Color(0.46 * shade, 0.42 * shade, 0.38 * shade)
			# Eyes
			var le: float = Vector2(float(x) - 40.0, float(y) - 43.0).length()
			var re: float = Vector2(float(x) - 56.0, float(y) - 43.0).length()
			if le < 3.5 or re < 3.5:
				col = Color(0.75, 0.09, 0.07) if creepy else Color(0.08, 0.07, 0.06)
			if creepy and le < 1.6 or (creepy and re < 1.6):
				col = Color(1.0, 0.85, 0.7)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _build_shell() -> void:
	var shell := Node3D.new()
	shell.name = "Architecture"
	_root.add_child(shell)

	# Floor and ceiling slabs
	_add_solid_box(shell, "Floor", Vector3(0.0, -0.1, 0.0), Vector3(HALF_W * 2.0 + 0.6, 0.2, HALF_D * 2.0 + 0.6), _mat_floor)
	_add_solid_box(shell, "Ceiling", Vector3(0.0, WALL_HEIGHT + 0.1, 0.0), Vector3(HALF_W * 2.0 + 0.6, 0.2, HALF_D * 2.0 + 0.6), _mat_ceiling)

	# Exposed ceiling timber beams
	for i in range(-2, 3):
		var bx: float = float(i) * 4.0
		_add_visual_box(shell, "BeamNS_%d" % i, Vector3(bx, WALL_HEIGHT - 0.14, 0.0), Vector3(0.28, 0.28, HALF_D * 2.0), _mat_trim)
	for j in range(-1, 2):
		var bz: float = float(j) * 5.0
		_add_visual_box(shell, "BeamEW_%d" % j, Vector3(0.0, WALL_HEIGHT - 0.16, bz), Vector3(HALF_W * 2.0, 0.24, 0.24), _mat_trim)

	# Outer walls
	_add_solid_box(shell, "WallNorth", Vector3(0.0, WALL_HEIGHT * 0.5, -HALF_D), Vector3(HALF_W * 2.0 + WALL_THICK, WALL_HEIGHT, WALL_THICK), _mat_wall)
	_add_solid_box(shell, "WallWest", Vector3(-HALF_W, WALL_HEIGHT * 0.5, 0.0), Vector3(WALL_THICK, WALL_HEIGHT, HALF_D * 2.0 + WALL_THICK), _mat_wall)
	_add_solid_box(shell, "WallEast", Vector3(HALF_W, WALL_HEIGHT * 0.5, 0.0), Vector3(WALL_THICK, WALL_HEIGHT, HALF_D * 2.0 + WALL_THICK), _mat_wall)

	# South wall with Main Exit Door
	_build_wall_with_door_x(shell, "WallSouth", HALF_D, -HALF_W, HALF_W, 0.0, EXIT_DOOR_W, EXIT_DOOR_H)
	exit_door_node = _create_door(shell, "MainExitDoor", Vector3(-EXIT_DOOR_W * 0.5, 0.0, HALF_D), 0.0, EXIT_DOOR_W, EXIT_DOOR_H, true)

	# West wing divider (separates Parlor & Study from Foyer & Courtyard)
	_build_wall_with_door_z(shell, "WallWestDivider_S", -4.0, 0.0, HALF_D, 5.0, DOOR_W, DOOR_H)
	_create_door(shell, "DoorParlor", Vector3(-4.0, 0.0, 5.0 - DOOR_W * 0.5), -PI * 0.5, DOOR_W, DOOR_H, false)

	_build_wall_with_door_z(shell, "WallWestDivider_N", -4.0, -HALF_D, 0.0, -2.2, DOOR_W, DOOR_H)
	_create_door(shell, "DoorStudy", Vector3(-4.0, 0.0, -2.2 - DOOR_W * 0.5), -PI * 0.5, DOOR_W, DOOR_H, false)

	# East wing divider (separates Dining & Kitchen from Foyer & Courtyard)
	_build_wall_with_door_z(shell, "WallEastDivider_S", 4.0, 0.0, HALF_D, 5.0, DOOR_W, DOOR_H)
	_create_door(shell, "DoorDining", Vector3(4.0, 0.0, 5.0 - DOOR_W * 0.5), -PI * 0.5, DOOR_W, DOOR_H, false)

	_build_wall_with_door_z(shell, "WallEastDivider_N", 4.0, -HALF_D, 0.0, -5.0, DOOR_W, DOOR_H)
	_create_door(shell, "DoorKitchen", Vector3(4.0, 0.0, -5.0 - DOOR_W * 0.5), -PI * 0.5, DOOR_W, DOOR_H, false)

	# West cross wall (Parlor / Study)
	_build_wall_with_door_x(shell, "WallParlorStudy", 0.0, -HALF_W, -4.0, -8.0, DOOR_W, DOOR_H)
	_create_door(shell, "DoorParlorStudy", Vector3(-8.0 - DOOR_W * 0.5, 0.0, 0.0), 0.0, DOOR_W, DOOR_H, false)

	# East cross wall (Dining / Kitchen)
	_build_wall_with_door_x(shell, "WallDiningKitchen", 0.0, 4.0, HALF_W, 8.8, DOOR_W, DOOR_H)
	_create_door(shell, "DoorDiningKitchen", Vector3(8.8 - DOOR_W * 0.5, 0.0, 0.0), 0.0, DOOR_W, DOOR_H, false)

	# Perimeter skirting baseboards
	_add_visual_box(shell, "SkirtN", Vector3(0.0, 0.09, -HALF_D + 0.17), Vector3(HALF_W * 2.0, 0.18, 0.05), _mat_trim)
	_add_visual_box(shell, "SkirtW", Vector3(-HALF_W + 0.17, 0.09, 0.0), Vector3(0.05, 0.18, HALF_D * 2.0), _mat_trim)
	_add_visual_box(shell, "SkirtE", Vector3(HALF_W - 0.17, 0.09, 0.0), Vector3(0.05, 0.18, HALF_D * 2.0), _mat_trim)


func _build_foyer() -> void:
	var foyer := Node3D.new()
	foyer.name = "Foyer"
	_root.add_child(foyer)

	_add_visual_box(foyer, "FoyerRunner", Vector3(0.0, 0.01, 4.6), Vector3(2.4, 0.02, 8.8), _mat_carpet)
	_add_pillar(foyer, "ArchPillarW", Vector3(-2.6, 0.0, 0.0))
	_add_pillar(foyer, "ArchPillarE", Vector3(2.6, 0.0, 0.0))
	_add_visual_box(foyer, "ArchLintel", Vector3(0.0, WALL_HEIGHT - 0.35, 0.0), Vector3(5.6, 0.32, 0.44), _mat_stone)

	# Decorative side tables flanking the entry hall
	_add_table(foyer, "FoyerTableW", Vector3(-2.6, 0.0, 8.8), 0.65, 0.65, 0.8)
	_add_candle(foyer, "FoyerCandleW", Vector3(-2.6, 0.8, 8.8), true, 1.15)
	_add_table(foyer, "SpawnSideTable", Vector3(2.6, 0.0, 8.8), 0.65, 0.65, 0.8)
	_add_candle(foyer, "SpawnCandle", Vector3(2.6, 0.8, 8.8), true, 1.25)


func _build_parlor() -> void:
	var parlor := Node3D.new()
	parlor.name = "Parlor"
	_root.add_child(parlor)

	_add_visual_box(parlor, "ParlorRug", Vector3(-8.0, 0.01, 5.0), Vector3(4.6, 0.02, 4.2), _mat_carpet)

	# Center tea table and candle
	_add_table(parlor, "TeaTable", Vector3(-8.0, 0.0, 5.0), 1.8, 1.1, 0.58)
	_add_candle(parlor, "ParlorCandle", Vector3(-8.0, 0.58, 5.0), true, 1.4)

	# Small side table for Fuse #1
	_add_table(parlor, "ParlorSideTable", Vector3(-9.5, 0.0, 2.2), 1.0, 0.75, 0.82)

	# Stone hearth fireplace on west wall
	_add_solid_box(parlor, "HearthBase", Vector3(-11.45, 0.14, 4.6), Vector3(0.9, 0.28, 2.4), _mat_stone)
	_add_solid_box(parlor, "HearthLeft", Vector3(-11.55, 0.95, 3.65), Vector3(0.7, 1.4, 0.4), _mat_stone)
	_add_solid_box(parlor, "HearthRight", Vector3(-11.55, 0.95, 5.55), Vector3(0.7, 1.4, 0.4), _mat_stone)
	_add_solid_box(parlor, "HearthMantel", Vector3(-11.45, 1.65, 4.6), Vector3(0.85, 0.18, 2.6), _mat_trim)
	_build_framed_painting(parlor, "HearthPortrait", Vector3(-11.83, 2.65, 4.6), PI * 0.5, 1.3, 1.5, true)
	_add_candle(parlor, "MantelCandleA", Vector3(-11.35, 1.74, 3.85), true, 0.9)
	_add_candle(parlor, "MantelCandleB", Vector3(-11.35, 1.74, 5.35), false, 0.0)


func _build_study() -> void:
	var study := Node3D.new()
	study.name = "Study"
	_root.add_child(study)

	_add_visual_box(study, "StudyRug", Vector3(-8.0, 0.01, -5.2), Vector3(4.2, 0.02, 3.8), _mat_velvet)

	# Tall bookshelves along west and north walls
	_add_bookshelf(study, "ShelfWestA", Vector3(-11.48, 0.0, -3.0), PI * 0.5)
	_add_bookshelf(study, "ShelfWestB", Vector3(-11.48, 0.0, -7.2), PI * 0.5)
	_add_bookshelf(study, "ShelfNorthA", Vector3(-9.4, 0.0, -9.48), 0.0)

	# Study desk and chair (holds Fuse #2)
	_add_table(study, "StudyDesk", Vector3(-8.0, 0.0, -6.5), 2.1, 0.95, 0.82)
	_add_chair(study, "StudyChair", Vector3(-8.0, 0.0, -7.55), 0.0)
	_add_candle(study, "StudyCandle", Vector3(-8.75, 0.82, -6.5), true, 1.35)

	_build_framed_painting(study, "StudyPainting", Vector3(-11.83, 2.2, -5.1), PI * 0.5, 1.1, 1.4, false)


func _build_dining() -> void:
	var dining := Node3D.new()
	dining.name = "DiningRoom"
	_root.add_child(dining)

	_add_visual_box(dining, "DiningRug", Vector3(8.0, 0.01, 5.4), Vector3(4.4, 0.02, 5.8), _mat_carpet)

	# Grand dining table and chairs
	_add_table(dining, "DiningTable", Vector3(8.0, 0.0, 5.4), 1.6, 4.0, 0.82)
	_add_candle(dining, "DiningCandleA", Vector3(8.0, 0.82, 4.2), true, 1.35)
	_add_candle(dining, "DiningCandleB", Vector3(8.0, 0.82, 6.6), true, 1.2)

	for i in range(3):
		var cz: float = 4.0 + float(i) * 1.4
		_add_chair(dining, "ChairW_%d" % i, Vector3(6.8, 0.0, cz), PI * 0.5)
		_add_chair(dining, "ChairE_%d" % i, Vector3(9.2, 0.0, cz), -PI * 0.5)

	# Sideboard cabinet (holds Fuse #3)
	_add_table(dining, "Sideboard", Vector3(10.85, 0.0, 2.6), 0.78, 1.9, 0.88)
	_build_framed_painting(dining, "DiningPortrait", Vector3(11.83, 2.2, 5.4), -PI * 0.5, 1.5, 1.8, false)


func _build_kitchen() -> void:
	var kitchen := Node3D.new()
	kitchen.name = "KitchenStorage"
	_root.add_child(kitchen)

	# Countertops along north wall
	_add_solid_box(kitchen, "CounterNorth", Vector3(7.4, 0.46, -9.3), Vector3(4.2, 0.92, 0.95), _mat_wood)
	_add_visual_box(kitchen, "CounterTop", Vector3(7.4, 0.94, -9.3), Vector3(4.3, 0.06, 1.0), _mat_stone)
	_add_candle(