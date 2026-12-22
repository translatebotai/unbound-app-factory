class_name HaveliBuilder
extends Node

## Procedural architectural builder for the haunted haveli.
## Constructs rooms, doorways, furniture, candles, paintings,
## hiding almirahs, electrical fuses, the fuse box, and the exit key.

const WALL_HEIGHT: float = 3.8
const WALL_THICK: float = 0.3
const HALF_W: float = 12.0
const HALF_D: float = 10.0
const DOOR_W: float = 1.5
const DOOR_H: float = 2.45
const EXIT_DOOR_W: float = 1.8
const EXIT_DOOR_H: float = 2.6

const INTERACTABLE_SCRIPT_PATH: String = "res://scripts/interactable.gd"

var _root: Node3D
var _interactable_script: Script

# Shared PBR materials
var _mat_wall: StandardMaterial3D
var _mat_floor: StandardMaterial3D
var _mat_ceiling: StandardMaterial3D
var _mat_wood: StandardMaterial3D
var _mat_trim: StandardMaterial3D
var _mat_stone: StandardMaterial3D
var _mat_carpet: StandardMaterial3D
var _mat_velvet: StandardMaterial3D
var _mat_brass: StandardMaterial3D
var _mat_iron: StandardMaterial3D
var _mat_wax: StandardMaterial3D
var _mat_flame: StandardMaterial3D
var _mat_fuse_glow: StandardMaterial3D
var _mat_key_gold: StandardMaterial3D
var _mat_fuse_box: StandardMaterial3D
var _mat_painting_normal: StandardMaterial3D
var _mat_painting_creepy: StandardMaterial3D

# References gathered during build for game logic
var candle_lights: Array[OmniLight3D] = []
var doors: Array[Node3D] = []
var hide_spots: Array[Node3D] = []
var interactables: Array[Node3D] = []
var fuse_box_node: Node3D
var exit_door_node: Node3D
var patrol_waypoints: Array[Vector3] = []


func build(root: Node3D) -> Dictionary:
	_root = root
	candle_lights.clear()
	doors.clear()
	hide_spots.clear()
	interactables.clear()
	patrol_waypoints.clear()
	fuse_box_node = null
	exit_door_node = null

	if ResourceLoader.exists(INTERACTABLE_SCRIPT_PATH):
		_interactable_script = load(INTERACTABLE_SCRIPT_PATH) as Script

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

	return {
		"candles": candle_lights,
		"doors": doors,
		"hide_spots": hide_spots,
		"interactables": interactables,
		"fuse_box": fuse_box_node,
		"exit_door": exit_door_node,
		"patrol_waypoints": patrol_waypoints,
	}


func get_patrol_waypoints() -> Array[Vector3]:
	return patrol_waypoints


func _init_materials() -> void:
	_mat_wall = _make_textured_mat(Color(0.32, 0.28, 0.23), 0.92, 0.02, _gen_plaster_texture())
	_mat_floor = _make_textured_mat(Color(0.20, 0.14, 0.10), 0.72, 0.06, _gen_tile_texture())
	_mat_ceiling = _make_mat(Color(0.14, 0.11, 0.09), 0.95, 0.0)
	_mat_wood = _make_textured_mat(Color(0.26, 0.16, 0.09), 0.65, 0.05, _gen_wood_texture())
	_mat_trim = _make_mat(Color(0.15, 0.09, 0.05), 0.58, 0.08)
	_mat_stone = _make_textured_mat(Color(0.28, 0.27, 0.26), 0.88, 0.04, _gen_plaster_texture())
	_mat_carpet = _make_textured_mat(Color(0.34, 0.09, 0.08), 0.96, 0.0, _gen_carpet_texture(Color(0.34, 0.09, 0.08), Color(0.55, 0.40, 0.18)))
	_mat_velvet = _make_textured_mat(Color(0.18, 0.06, 0.12), 0.94, 0.0, _gen_carpet_texture(Color(0.18, 0.06, 0.12), Color(0.42, 0.30, 0.16)))
	_mat_brass = _make_mat(Color(0.68, 0.52, 0.22), 0.32, 0.85)
	_mat_iron = _make_mat(Color(0.14, 0.14, 0.15), 0.48, 0.82)
	_mat_wax = _make_mat(Color(0.86, 0.79, 0.64), 0.62, 0.0)
	_mat_fuse_box = _make_mat(Color(0.20, 0.23, 0.22), 0.55, 0.65)

	_mat_flame = _make_mat(Color(1.0, 0.72, 0.25), 0.2, 0.0)
	_mat_flame.emission_enabled = true
	_mat_flame.emission = Color(1.0, 0.58, 0.14)
	_mat_flame.emission_energy_multiplier = 4.2

	_mat_fuse_glow = _make_mat(Color(0.35, 0.85, 0.95), 0.25, 0.2)
	_mat_fuse_glow.emission_enabled = true
	_mat_fuse_glow.emission = Color(0.25, 0.78, 1.0)
	_mat_fuse_glow.emission_energy_multiplier = 2.6

	_mat_key_gold = _make_mat(Color(0.95, 0.76, 0.22), 0.24, 0.92)
	_mat_key_gold.emission_enabled = true
	_mat_key_gold.emission = Color(0.85, 0.62, 0.12)
	_mat_key_gold.emission_energy_multiplier = 0.85

	_mat_painting_normal = _make_textured_mat(Color(1.0, 1.0, 1.0), 0.78, 0.0, _gen_painting_texture(false))
	_mat_painting_creepy = _make_textured_mat(Color(1.0, 1.0, 1.0), 0.78, 0.0, _gen_painting_texture(true))


func _make_mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


func _make_textured_mat(color: Color, roughness: float, metallic: float, tex: Texture2D) -> StandardMaterial3D:
	var mat := _make_mat(color, roughness, metallic)
	mat.albedo_texture = tex
	mat.uv1_triplanar = false
	return mat


func _gen_plaster_texture() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4101
	for y in range(128):
		for x in range(128):
			var n: float = rng.randf_range(-0.07, 0.07)
			var streak: float = sin(float(x) * 0.09) * 0.02 + cos(float(y) * 0.07) * 0.03
			var stain: float = 0.0
			if y > 96:
				stain = -float(y - 96) / 32.0 * 0.16
			var v: float = clampf(0.86 + n + streak + stain, 0.45, 1.0)
			img.set_pixel(x, y, Color(v, v * 0.97, v * 0.92, 1.0))
	return ImageTexture.create_from_image(img)


func _gen_wood_texture() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5102
	for y in range(128):
		for x in range(128):
			var grain: float = sin(float(x) * 0.18 + sin(float(y) * 0.06) * 2.4) * 0.08
			var plank: float = -0.14 if (x % 32 == 0) else 0.0
			var noise: float = rng.randf_range(-0.03, 0.03)
			var v: float = clampf(0.85 + grain + plank + noise, 0.38, 1.0)
			img.set_pixel(x, y, Color(v, v * 0.88, v * 0.78, 1.0))
	return ImageTexture.create_from_image(img)


func _gen_tile_texture() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6103
	for y in range(128):
		for x in range(128):
			var tx: int = x / 32
			var ty: int = y / 32
			var grout: bool = (x % 32 < 2) or (y % 32 < 2)
			var checker: float = 0.92 if ((tx + ty) % 2 == 0) else 0.74
			var v: float = 0.32 if grout else clampf(checker + rng.randf_range(-0.05, 0.05), 0.4, 1.0)
			img.set_pixel(x, y, Color(v, v * 0.94, v * 0.88, 1.0))
	return ImageTexture.create_from_image(img)


func _gen_carpet_texture(base_col: Color, gold_col: Color) -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var border_dist: int = mini(mini(x, 127 - x), mini(y, 127 - y))
			var col: Color = base_col
			if border_dist >= 6 and border_dist <= 10:
				col = gold_col
			elif border_dist >= 16 and border_dist <= 18:
				col = gold_col.darkened(0.15)
			else:
				var dx: int = absi(x - 64)
				var dy: int = absi(y - 64)
				if dx + dy == 28 or dx + dy == 20 or (dx < 8 and dy < 8 and (dx + dy) % 4 == 0):
					col = gold_col.darkened(0.1)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _gen_painting_texture(creepy: bool) -> ImageTexture:
	var img := Image.create(96, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(96):
			var bg: Color = Color(0.08, 0.06, 0.06) if creepy else Color(0.10, 0.11, 0.12)
			var fx: float = (float(x) - 48.0) / 22.0
			var fy: float = (float(y) - 46.0) / 28.0
			var head_d: float = fx * fx + fy * fy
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
	_add_candle(kitchen, "KitchenCandle", Vector3(6.3, 0.97, -9.3), true, 1.25)

	# Stacked wooden storage crates
	_add_crate(kitchen, "CrateA", Vector3(6.0, 0.0, -2.0), Vector3(0.9, 0.9, 0.9))
	_add_crate(kitchen, "CrateB", Vector3(7.1, 0.0, -1.8), Vector3(0.75, 0.75, 0.75))
	_add_crate(kitchen, "CrateC", Vector3(6.15, 0.9, -2.0), Vector3(0.65, 0.65, 0.65))
	_add_crate(kitchen, "CrateD", Vector3(10.9, 0.0, -1.6), Vector3(0.85, 0.85, 0.85))


func _build_courtyard() -> void:
	var courtyard := Node3D.new()
	courtyard.name = "CourtyardGallery"
	_root.add_child(courtyard)

	_add_visual_box(courtyard, "CourtyardCarpet", Vector3(0.0, 0.01, -7.2), Vector3(4.8, 0.02, 4.4), _mat_velvet)
	_add_pillar(courtyard, "AltarPillarW", Vector3(-2.6, 0.0, -8