extends Node3D
class_name HaveliBuilder

const InteractableScript = preload("res://scripts/interactable.gd")

const HALF_W: float = 12.0
const HALF_D: float = 10.0
const WALL_HEIGHT: float = 4.0
const WALL_THICK: float = 0.25
const DOOR_W: float = 1.6
const DOOR_H: float = 2.6
const EXIT_DOOR_W: float = 1.8
const EXIT_DOOR_H: float = 2.8

var _root: Node3D = null

var flicker_lights: Array[OmniLight3D] = []
var doors: Array[Node3D] = []
var hide_spots: Array[Node3D] = []
var fuse_items: Array[Node3D] = []
var key_items: Array[Node3D] = []
var fuse_box: Node3D = null
var exit_door: Node3D = null

var player_spawn: Vector3 = Vector3(0.0, 0.1, 7.6)
var enemy_spawn: Vector3 = Vector3(0.0, 0.1, -6.2)
var patrol_points: Array[Vector3] = [
	Vector3(0.0, 0.1, 5.5),
	Vector3(0.0, 0.1, -1.5),
	Vector3(-8.0, 0.1, 4.0),
	Vector3(-8.0, 0.1, -4.5),
	Vector3(0.0, 0.1, -6.5),
	Vector3(8.0, 0.1, -4.5),
	Vector3(8.0, 0.1, 4.0),
]

var _mat_wall: StandardMaterial3D
var _mat_floor: StandardMaterial3D
var _mat_ceiling: StandardMaterial3D
var _mat_trim: StandardMaterial3D
var _mat_wood: StandardMaterial3D
var _mat_door: StandardMaterial3D
var _mat_iron: StandardMaterial3D
var _mat_gold: StandardMaterial3D
var _mat_wax: StandardMaterial3D
var _mat_flame: StandardMaterial3D
var _mat_paper: StandardMaterial3D
var _mat_carpet: StandardMaterial3D
var _mat_velvet: StandardMaterial3D
var _mat_stone: StandardMaterial3D
var _mat_glass: StandardMaterial3D
var _mat_fuse_glow: StandardMaterial3D
var _mat_indicator_off: StandardMaterial3D
var _mat_painting_a: StandardMaterial3D
var _mat_painting_b: StandardMaterial3D


func build_haveli(target_root: Node3D) -> Dictionary:
	return build(target_root)


func build(target_root: Node3D) -> Dictionary:
	_root = target_root
	flicker_lights.clear()
	doors.clear()
	hide_spots.clear()
	fuse_items.clear()
	key_items.clear()
	fuse_box = null
	exit_door = null

	_init_materials()
	_build_shell()
	_build_interior_walls()
	_build_doors()
	_build_foyer()
	_build_parlor()
	_build_study()
	_build_dining()
	_build_kitchen()
	_build_courtyard()
	_build_objectives_and_hiding()

	return {
		"root": _root,
		"flicker_lights": flicker_lights,
		"doors": doors,
		"hide_spots": hide_spots,
		"fuse_items": fuse_items,
		"key_items": key_items,
		"fuse_box": fuse_box,
		"exit_door": exit_door,
		"player_spawn": player_spawn,
		"enemy_spawn": enemy_spawn,
		"patrol_points": patrol_points,
	}


func _make_mat(albedo: Color, roughness: float = 0.85, metallic: float = 0.0, emission: Color = Color(0.0, 0.0, 0.0), emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat


func _init_materials() -> void:
	_mat_wall = _make_mat(Color(0.32, 0.25, 0.19, 1.0), 0.92)
	_mat_floor = _make_mat(Color(0.18, 0.14, 0.11, 1.0), 0.82)
	_mat_ceiling = _make_mat(Color(0.14, 0.11, 0.09, 1.0), 0.96)
	_mat_trim = _make_mat(Color(0.14, 0.09, 0.06, 1.0), 0.72)
	_mat_wood = _make_mat(Color(0.24, 0.15, 0.09, 1.0), 0.76)
	_mat_door = _make_mat(Color(0.21, 0.12, 0.07, 1.0), 0.72)
	_mat_iron = _make_mat(Color(0.14, 0.15, 0.16, 1.0), 0.48, 0.78)
	_mat_gold = _make_mat(Color(0.76, 0.58, 0.22, 1.0), 0.3, 0.88)
	_mat_wax = _make_mat(Color(0.86, 0.8, 0.66, 1.0), 0.65)
	_mat_flame = _make_mat(Color(1.0, 0.72, 0.25, 1.0), 0.2, 0.0, Color(1.0, 0.58, 0.18, 1.0), 4.0)
	_mat_paper = _make_mat(Color(0.72, 0.66, 0.55, 1.0), 0.9)
	_mat_carpet = _make_mat(Color(0.38, 0.08, 0.07, 1.0), 0.95)
	_mat_velvet = _make_mat(Color(0.26, 0.05, 0.09, 1.0), 0.92)
	_mat_stone = _make_mat(Color(0.28, 0.26, 0.24, 1.0), 0.94)
	_mat_glass = _make_mat(Color(0.72, 0.84, 0.88, 0.45), 0.12, 0.1)
	_mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_fuse_glow = _make_mat(Color(1.0, 0.78, 0.3, 1.0), 0.2, 0.0, Color(1.0, 0.68, 0.2, 1.0), 3.2)
	_mat_indicator_off = _make_mat(Color(0.55, 0.12, 0.1, 1.0), 0.35, 0.0, Color(0.85, 0.12, 0.08, 1.0), 1.4)
	_mat_painting_a = _make_mat(Color(0.28, 0.2, 0.16, 1.0), 0.88)
	_mat_painting_b = _make_mat(Color(0.18, 0.2, 0.24, 1.0), 0.88)


func _build_shell() -> void:
	var shell := Node3D.new()
	shell.name = "Shell"
	_root.add_child(shell)

	var total_w: float = HALF_W * 2.0
	var total_d: float = HALF_D * 2.0

	# Floor and ceiling slabs
	_add_solid_box(shell, "Floor", Vector3(0.0, -0.1, 0.0), Vector3(total_w + 0.4, 0.2, total_d + 0.4), _mat_floor)
	_add_solid_box(shell, "Ceiling", Vector3(0.0, WALL_HEIGHT + 0.1, 0.0), Vector3(total_w + 0.4, 0.2, total_d + 0.4), _mat_ceiling)

	# Exposed ceiling rafters
	for z_idx in range(-4, 5):
		var bz: float = float(z_idx) * 2.2
		_add_visual_box(shell, "BeamZ_%d" % z_idx, Vector3(0.0, WALL_HEIGHT - 0.12, bz), Vector3(total_w - 0.2, 0.22, 0.22), _mat_trim)

	# Exterior walls
	_add_solid_box(shell, "WallWest", Vector3(-HALF_W, WALL_HEIGHT * 0.5, 0.0), Vector3(WALL_THICK, WALL_HEIGHT, total_d + WALL_THICK), _mat_wall)
	_add_solid_box(shell, "WallEast", Vector3(HALF_W, WALL_HEIGHT * 0.5, 0.0), Vector3(WALL_THICK, WALL_HEIGHT, total_d + WALL_THICK), _mat_wall)
	_add_solid_box(shell, "WallNorth", Vector3(0.0, WALL_HEIGHT * 0.5, -HALF_D), Vector3(total_w + WALL_THICK, WALL_HEIGHT, WALL_THICK), _mat_wall)
	_build_wall_with_door_x(shell, "WallSouth", HALF_D, -HALF_W, HALF_W, 0.0, EXIT_DOOR_W, EXIT_DOOR_H)

	# Baseboards along exterior perimeter
	_add_visual_box(shell, "BaseWest", Vector3(-HALF_W + 0.14, 0.12, 0.0), Vector3(0.06, 0.24, total_d), _mat_trim)
	_add_visual_box(shell, "BaseEast", Vector3(HALF_W - 0.14, 0.12, 0.0), Vector3(0.06, 0.24, total_d), _mat_trim)
	_add_visual_box(shell, "BaseNorth", Vector3(0.0, 0.12, -HALF_D + 0.14), Vector3(total_w, 0.24, 0.06), _mat_trim)


func _build_interior_walls() -> void:
	var walls := Node3D.new()
	walls.name = "InteriorWalls"
	_root.add_child(walls)

	# West spine (separates Foyer/Courtyard from Parlor/Study)
	_build_wall_with_door_z(walls, "WallWestNorth", -4.0, -HALF_D, 0.0, -7.0, DOOR_W, DOOR_H)
	_build_wall_with_door_z(walls, "WallWestSouth", -4.0, 0.0, HALF_D, 4.0, DOOR_W, DOOR_H)

	# East spine (separates Foyer/Courtyard from Dining/Kitchen)
	_build_wall_with_door_z(walls, "WallEastNorth", 4.0, -HALF_D, 0.0, -7.0, DOOR_W, DOOR_H)
	_build_wall_with_door_z(walls, "WallEastSouth", 4.0, 0.0, HALF_D, 4.0, DOOR_W, DOOR_H)

	# Horizontal room dividers
	_build_wall_with_door_x(walls, "WallFoyerCourtyard", -4.0, -4.0, 4.0, 0.0, DOOR_W, DOOR_H)
	_build_wall_with_door_x(walls, "WallParlorStudy", 0.0, -HALF_W, -4.0, -8.0, DOOR_W, DOOR_H)
	_build_wall_with_door_x(walls, "WallDiningKitchen", 0.0, 4.0, HALF_W, 8.0, DOOR_W, DOOR_H)


func _build_doors() -> void:
	# Main exit door on South wall
	_create_door("MainExitDoor", Vector3(0.0, 0.0, HALF_D), EXIT_DOOR_W, EXIT_DOOR_H, false, true, -PI * 0.55)

	# Interior hinged doors
	_create_door("DoorParlorFoyer", Vector3(-4.0, 0.0, 4.0), DOOR_W, DOOR_H, true, false, PI * 0.52)
	_create_door("DoorDiningFoyer", Vector3(4.0, 0.0, 4.0), DOOR_W, DOOR_H, true, false, -PI * 0.52)
	_create_door("DoorFoyerCourtyard", Vector3(0.0, 0.0, -4.0), DOOR_W, DOOR_H, false, false, PI * 0.52)
	_create_door("DoorStudyCourtyard", Vector3(-4.0, 0.0, -7.0), DOOR_W, DOOR_H, true, false, PI * 0.5)
	_create_door("DoorKitchenCourtyard", Vector3(4.0, 0.0, -7.0), DOOR_W, DOOR_H, true, false, -PI * 0.5)
	_create_door("DoorParlorStudy", Vector3(-8.0, 0.0, 0.0), DOOR_W, DOOR_H, false, false, -PI * 0.5)
	_create_door("DoorDiningKitchen", Vector3(8.0, 0.0, 0.0), DOOR_W, DOOR_H, false, false, -PI * 0.5)


func _build_foyer() -> void:
	var foyer := Node3D.new()
	foyer.name = "GrandFoyer"
	_root.add_child(foyer)

	# Long carpet runner from exit door toward courtyard arch
	_add_visual_box(foyer, "RunnerCarpet", Vector3(0.0, 0.01, 2.8), Vector3(2.2, 0.02, 12.2), _mat_carpet)

	# Four carved wooden pillars framing the hall
	_add_pillar(foyer, "PillarNW", Vector3(-2.6, 0.0, -1.5))
	_add_pillar(foyer, "PillarNE", Vector3(2.6, 0.0, -1.5))
	_add_pillar(foyer, "PillarSW", Vector3(-2.6, 0.0, 6.2))
	_add_pillar(foyer, "PillarSE", Vector3(2.6, 0.0, 6.2))

	# Side console tables with flickering candles
	_add_table(foyer, "ConsoleWest", Vector3(-3.3, 0.0, 0.6), 0.75, 1.5, 0.85)
	_add_candle(foyer, "FoyerCandleW", Vector3(-3.3, 0.85, 0.6), true, 1.35)

	_add_table(foyer, "ConsoleEast", Vector3(3.3, 0.0, 0.6), 0.75, 1.5, 0.85)
	_add_candle(foyer, "FoyerCandleE", Vector3(3.3, 0.85, 0.6), true, 1.35)

	# Ancestral portraits flanking the foyer walls
	_build_framed_painting(foyer, "FoyerPortraitW", Vector3(-3.84, 2.05, 0.6), PI * 0.5, 1.2, 1.6, false)
	_build_framed_painting(foyer, "FoyerPortraitE", Vector3(3.84, 2.05, 0.6), -PI * 0.5, 1.2, 1.6, true)

	# Welcome candle near spawn
	_add_table(foyer, "SpawnStand", Vector3(2.6, 0.0, 8.8), 0.65, 0.65, 0.8)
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
	_add_pillar(courtyard, "AltarPillarW", Vector3(-2.6, 0.0, -8.8))
	_add_pillar(courtyard, "AltarPillarE", Vector3(2.6, 0.0, -8.8))

	# Central altar table holding the Main Exit Key
	_add_table(courtyard, "AltarTable", Vector3(0.0, 0.0, -8.2), 2.2, 1.0, 0.86)
	_add_candle(courtyard, "AltarCandleL", Vector3(-0.78, 0.86, -8.2), true, 1.45)
	_add_candle(courtyard, "AltarCandleR", Vector3(0.78, 0.86, -8.2), true, 1.45)

	_build_framed_painting(courtyard, "AncestralPortrait", Vector3(0.0, 2.3, -9.83), 0.0, 1.8, 2.2, true)


func _build_objectives_and_hiding() -> void:
	# Three electrical fuses scattered across the west & east wings
	_create_fuse_item("FuseParlor", Vector3(-9.5, 0.82, 2.2), "fuse_1")
	_create_fuse_item("FuseStudy", Vector3(-7.65, 0.82, -6.5), "fuse_2")
	_create_fuse_item("FuseDining", Vector3(10.85, 0.88, 2.6), "fuse_3")

	# Main Exit Key on the courtyard altar
	_create_key_item("MainExitKey", Vector3(0.0, 0.86, -8.2), "exit_key")

	# Electrical fuse box mounted on the east wall of the Kitchen/Storage room
	_create_fuse_box("MainFuseBox", Vector3(11.78, 1.5, -5.0), -PI * 0.5, 3)

	# Carved wooden almirah hiding spots across the haveli
	_create_hide_spot("AlmirahParlor", Vector3(-11.0, 0.0, 7.6), PI * 0.5)
	_create_hide_spot("AlmirahStudy", Vector3(-5.1, 0.0, -8.9), 0.0)
	_create_hide_spot("AlmirahKitchen", Vector3(11.0, 0.0, -8.5), -PI * 0.5)
	_create_hide_spot("AlmirahCourtyard", Vector3(-3.1, 0.0, -5.1), PI * 0.5)


func _add_pillar(parent: Node3D, p_name: String, pos: Vector3) -> void:
	var pillar := Node3D.new()
	pillar.name = p_name
	pillar.position = pos
	parent.add_child(pillar)

	_add_solid_box(pillar, "Base", Vector3(0.0, 0.2, 0.0), Vector3(0.62, 0.4, 0.62), _mat_stone)
	_add_solid_box(pillar, "Shaft", Vector3(0.0, WALL_HEIGHT * 0.5, 0.0), Vector3(0.42, WALL_HEIGHT - 0.6, 0.42), _mat_trim)
	_add_visual_box(pillar, "Capital", Vector3(0.0, WALL_HEIGHT - 0.22, 0.0), Vector3(0.64, 0.28, 0.64), _mat_stone)


func _add_bookshelf(parent: Node3D, s_name: String, pos: Vector3, rot_y: float) -> void:
	var shelf := Node3D.new()
	shelf.name = s_name
	shelf.position = pos
	shelf.rotation = Vector3(0.0, rot_y, 0.0)
	parent.add_child(shelf)

	_add_solid_box(shelf, "Body", Vector3(0.0, 1.35, 0.0), Vector3(2.2, 2.7, 0.55), _mat_trim)
	for i in range(4):
		var sy: float = 0.55 + float(i) * 0.52
		_add_visual_box(shelf, "Row_%d" % i, Vector3(0.0, sy, 0.2), Vector3(1.9, 0.34, 0.18), _mat_wood)


func _add_chair(parent: Node3D, c_name: String, pos: Vector3, rot_y: float) -> void:
	var chair := Node3D.new()
	chair.name = c_name
	chair.position = pos
	chair.rotation = Vector3(0.0, rot_y, 0.0)
	parent.add_child(chair)

	_add_solid_box(chair, "Seat", Vector3(0.0, 0.46, 0.0), Vector3(0.5, 0.06, 0.5), _mat_wood)
	_add_solid_box(chair, "Backrest", Vector3(0.0, 0.88, -0.22), Vector3(0.5, 0.82, 0.06), _mat_trim)
	_add_visual_box(chair, "LegFL", Vector3(-0.2, 0.22, 0.2), Vector3(0.06, 0.44, 0.06), _mat_trim)
	_add_visual_box(chair, "LegFR", Vector3(0.2, 0.22, 0.2), Vector3(0.06, 0.44, 0.06), _mat_trim)
	_add_visual_box(chair, "LegBL", Vector3(-0.2, 0.22, -0.2), Vector3(0.06, 0.44, 0.06), _mat_trim)
	_add_visual_box(chair, "LegBR", Vector3(0.2, 0.22, -0.2), Vector3(0.06, 0.44, 0.06), _mat_trim)


func _add_crate(parent: Node3D, c_name: String, pos: Vector3, size: Vector3) -> void:
	_add_solid_box(parent, c_name, pos + Vector3(0.0, size.y * 0.5, 0.0), size, _mat_wood)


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


func _build_wall_with_door_z(parent: Node3D, w_name: String, x_pos: float, z_min: float, z_max: float, door_