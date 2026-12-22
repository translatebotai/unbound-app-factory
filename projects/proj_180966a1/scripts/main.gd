extends Node3D
## Main Game Controller & 4-Room Haunted Haveli Builder for SHAAPIT HAVELI 3D.

const AssetHelper = preload("res://scripts/asset_helper.gd")
const HorrorAudioScript = preload("res://scripts/horror_audio.gd")
const PlayerScript = preload("res://scripts/player.gd")
const EnemyAIScript = preload("res://scripts/enemy_ai.gd")
const HUDScript = preload("res://scripts/hud.gd")
const InteractableScript = preload("res://scripts/interactable.gd")

const WALL_H := 3.6
const WALL_T := 0.35
const MAX_DAYS := 5

var world_env: WorldEnvironment
var haveli_root: Node3D
var nav_region: NavigationRegion3D
var player: CharacterBody3D
var enemy: CharacterBody3D
var hud: CanvasLayer
var audio: Node

var flicker_lights: Array[Dictionary] = []
var day: int = 1
var is_cutscene: bool = false
var is_game_over: bool = false
var is_victory: bool = false
var cutscene_time: float = 0.0
var elapsed_time: float = 0.0

# Puzzle state
var gate_planks_broken: bool = false
var fuse_installed: bool = false
var store_planks_node: Node3D = null
var gate_planks_node: Node3D = null
var fuse_indicator_mat: StandardMaterial3D = null
var fuse_indicator_light: OmniLight3D = null
var main_gate_interact: Area3D = null
var bedroom_door_creaked_once: bool = false

# Shared procedural materials
var mat_wall: StandardMaterial3D
var mat_wall_corridor: StandardMaterial3D
var mat_floor_wood: StandardMaterial3D
var mat_floor_tile: StandardMaterial3D
var mat_ceiling: StandardMaterial3D
var mat_trim_dark: StandardMaterial3D

var waypoints: Array[Vector3] = []
var adjacency: Dictionary = {}

func _ready() -> void:
	_init_materials()
	_setup_environment()

	audio = HorrorAudioScript.new()
	add_child(audio)

	nav_region = NavigationRegion3D.new()
	add_child(nav_region)

	haveli_root = Node3D.new()
	nav_region.add_child(haveli_root)

	_build_haveli_rooms()
	_build_waypoints()

	player = PlayerScript.new()
	add_child(player)
	player.global_position = Vector3(-3.8, 0.0, 2.0)
	player.set_look_angles(-1.05, 0.05)

	enemy = EnemyAIScript.new()
	add_child(enemy)
	enemy.setup_waypoints(waypoints, adjacency, 5, player)

	hud = HUDScript.new()
	add_child(hud)
	hud.bind_player(player)

	# Wire signals
	audio.subtitle_requested.connect(hud.show_subtitle)
	hud.game_start_requested.connect(_on_game_start)
	hud.retry_requested.connect(_on_retry)
	hud.play_again_requested.connect(_on_play_again)
	hud.slot_selected.connect(player.select_slot)

	player.interactable_changed.connect(_on_interactable_changed)
	player.interact_pressed.connect(_on_interact_pressed)
	player.inventory_changed.connect(hud.update_inventory)
	player.flashlight_changed.connect(func(is_on: bool):
		hud.update_flashlight(is_on)
		audio.play_click()
	)
	player.hidden_changed.connect(func(hidden: bool):
		hud.update_hidden(hidden)
		audio.play_click()
	)
	player.step_made.connect(audio.play_player_step)
	player.noise_made.connect(enemy.alert_sound)

	enemy.player_caught.connect(_on_player_caught)
	enemy.player_spotted.connect(func():
		audio.play_voice_cue("ghost_spot")
		player.add_shake(0.65)
	)
	enemy.player_lost.connect(func():
		audio.play_voice_cue("ghost_lost")
	)
	enemy.ghost_step.connect(audio.play_ghost_step)
	enemy.distance_updated.connect(_on_enemy_distance_updated)

	hud.set_fade(0.0)
	_update_objective_text()


func _init_materials() -> void:
	mat_wall = AssetHelper.make_procedural_plaster_material(Color(0.28, 0.25, 0.22), Color(0.11, 0.09, 0.08), 11)
	mat_wall_corridor = AssetHelper.make_procedural_plaster_material(Color(0.22, 0.19, 0.18), Color(0.09, 0.06, 0.06), 27)
	mat_floor_wood = AssetHelper.make_procedural_wood_material(Color(0.26, 0.17, 0.10), Color(0.10, 0.06, 0.04))
	mat_floor_tile = AssetHelper.make_procedural_tile_material(Color(0.18, 0.18, 0.20), Color(0.32, 0.30, 0.26))
	mat_ceiling = AssetHelper.make_procedural_plaster_material(Color(0.14, 0.13, 0.12), Color(0.06, 0.05, 0.05), 39)
	mat_trim_dark = AssetHelper.make_material(Color(0.12, 0.07, 0.04), 0.85)


func _setup_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.012, 0.025)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.12, 0.14, 0.20)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.18

	# Exponential dark horror fog (fast & universal on Mobile) + volumetric fog config
	env.fog_enabled = true
	env.fog_light_color = Color(0.04, 0.045, 0.065)
	env.fog_density = 0.052
	env.fog_sky_affect = 0.2
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.032
	env.volumetric_fog_albedo = Color(0.12, 0.13, 0.16)

	world_env.environment = env
	add_child(world_env)

	# Very subtle moonlight outside main gate
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.42, 0.55, 0.82)
	moon.light_energy = 0.28
	moon.rotation_degrees = Vector3(-45.0, 28.0, 0.0)
	add_child(moon)


func _add_box(pos: Vector3, size: Vector3, mat: Material, add_collision: bool = true) -> CSGBox3D:
	var box := CSGBox3D.new()
	box.size = size
	box.position = pos
	box.material = mat
	box.use_collision = add_collision
	box.collision_layer = 1 if add_collision else 0
	box.collision_mask = 0
	haveli_root.add_child(box)
	return box


func _add_wall_x(x_start: float, x_end: float, z: float, mat: Material) -> void:
	var len_x := x_end - x_start
	if len_x <= 0.01:
		return
	_add_box(Vector3((x_start + x_end) * 0.5, WALL_H * 0.5, z), Vector3(len_x, WALL_H, WALL_T), mat)


func _add_wall_z(z_start: float, z_end: float, x: float, mat: Material) -> void:
	var len_z := z_end - z_start
	if len_z <= 0.01:
		return
	_add_box(Vector3(x, WALL_H * 0.5, (z_start + z_end) * 0.5), Vector3(WALL_T, WALL_H, len_z), mat)


func _add_doorway_header_z(x: float, z_start: float, z_end: float, door_h: float, mat: Material) -> void:
	var h := WALL_H - door_h
	_add_box(Vector3(x, door_h + h * 0.5, (z_start + z_end) * 0.5), Vector3(WALL_T + 0.04, h, z_end - z_start), mat)


func _add_doorway_header_x(z: float, x_start: float, x_end: float, door_h: float, mat: Material) -> void:
	var h := WALL_H - door_h
	_add_box(Vector3((x_start + x_end) * 0.5, door_h + h * 0.5, z), Vector3(x_end - x_start, h, WALL_T + 0.04), mat)


func _build_haveli_rooms() -> void:
	# =========================================================================
	# ROOM 1: LOCKED BEDROOM (X: -6..0, Z: 0..6)
	# =========================================================================
	_add_box(Vector3(-3.0, -0.1, 3.0), Vector3(6.4, 0.2, 6.4), mat_floor_wood)
	_add_box(Vector3(-3.0, WALL_H + 0.1, 3.0), Vector3(6.4, 0.2, 6.4), mat_ceiling, false)
	_add_wall_x(-6.0, 0.0, 0.0, mat_wall)    # North wall
	_add_wall_x(-6.0, 0.0, 6.0, mat_wall)    # South wall
	_add_wall_z(0.0, 6.0, -6.0, mat_wall)    # West wall
	# East wall (X=0) with doorway to corridor at Z: 2.3..3.7
	_add_wall_z(0.0, 2.3, 0.0, mat_wall)
	_add_wall_z(3.7, 6.0, 0.0, mat_wall)
	_add_doorway_header_z(0.0, 2.3, 3.7, 2.4, mat_wall)

	_add_hanging_bulb(Vector3(-3.0, 3.1, 3.0), Color(1.0, 0.78, 0.45), 2.3, true)
	_place_bed_hide(Vector3(-4.8, 0.0, 1.35), 90.0, Vector3(-4.8, 0.0, 2.45))
	_place_wardrobe_hide(Vector3(-1.2, 0.0, 0.65), 0.0, Vector3(-1.2, 0.0, 1.75))

	# Wooden crate with Hammer
	_place_crate(Vector3(-4.95, 0.0, 4.95), 0.85)
	_place_pickup_item("hammer", Vector3(-4.95, 1.0, 4.95))

	# Bedroom wooden door (hinged at X=0, Z=2.3)
	_place_hinged_door(Vector3(0.0, 0.0, 2.35), 0.0, 1.48, "door_bedroom")

	# =========================================================================
	# ROOM 2: LONG CORRIDOR (X: 0..12, Z: 1.2..4.8)
	# =========================================================================
	_add_box(Vector3(6.0, -0.1, 3.0), Vector3(12.2, 0.2, 3.9), mat_floor_wood)
	_add_box(Vector3(6.0, WALL_H + 0.1, 3.0), Vector3(12.2, 0.2, 3.9), mat_ceiling, false)
	# North wall (Z=1.2) with doorway to Store Room at X: 5.8..7.2
	_add_wall_x(0.0, 5.8, 1.2, mat_wall_corridor)
	_add_wall_x(7.2, 12.0, 1.2, mat_wall_corridor)
	_add_doorway_header_x(1.2, 5.8, 7.2, 2.4, mat_wall_corridor)
	# South wall (Z=4.8) with doorway to Main Exit Hall at X: 7.8..9.2
	_add_wall_x(0.0, 7.8, 4.8, mat_wall_corridor)
	_add_wall_x(9.2, 12.0, 4.8, mat_wall_corridor)
	_add_doorway_header_x(4.8, 7.8, 9.2, 2.4, mat_wall_corridor)
	# East dead-end wall
	_add_wall_z(1.2, 4.8, 12.0, mat_wall_corridor)

	_add_hanging_bulb(Vector3(3.0, 3.1, 3.0), Color(0.95, 0.65, 0.35), 1.9, true)
	_add_hanging_bulb(Vector3(9.6, 3.1, 3.0), Color(0.95, 0.38, 0.28), 1.85, true)
	_place_crate(Vector3(11.1, 0.0, 2.1), 0.9)
	_place_pickup_item("coin", Vector3(11.1, 1.05, 2.1))
	# Red carpet runner down corridor for visual depth
	_add_box(Vector3(6.0, 0.01, 3.0), Vector3(11.2, 0.02, 1.25), AssetHelper.make_material(Color(0.32, 0.05, 0.06), 0.95), false)

	# Framed spooky paintings on corridor walls
	_add_painting(Vector3(3.0, 1.9, 1.42), 0.0)
	_add_painting(Vector3(4.2, 1.9, 4.58), 180.0)

	# Doors into Store Room and Main Exit Hall
	_place_hinged_door(Vector3(5.85, 0.0, 1.2), -90.0, 1.55, "door_store")
	_place_hinged_door(Vector3(7.85, 0.0, 4.8), -90.0, -1.55, "door_hall")

	# =========================================================================
	# ROOM 3: STORE ROOM (X: 3.5..9.5, Z: -5.0..1.2)
	# =========================================================================
	_add_box(Vector3(6.5, -0.1, -1.9), Vector3(6.4, 0.2, 6.4), mat_floor_tile)
	_add_box(Vector3(6.5, WALL_H + 0.1, -1.9), Vector3(6.4, 0.2, 6.4), mat_ceiling, false)
	_add_wall_x(3.5, 9.5, -5.0, mat_wall)    # North wall
	_add_wall_z(-5.0, 1.2, 3.5, mat_wall)    # West wall
	_add_wall_z(-5.0, 1.2, 9.5, mat_wall)    # East wall
	# Inner alcove wall separating Master Gold Key stash behind breakable planks
	_add_wall_z(-5.0, -2.5, 6.0, mat_wall)
	_add_doorway_header_x(-2.5, 3.5, 6.0, 2.2, mat_wall)

	_add_hanging_bulb(Vector3(7.6, 3.1, -1.8), Color(0.75, 0.85, 0.92), 2.1, true)
	_place_wardrobe_hide(Vector3(8.8, 0.0, -1.6), -90.0, Vector3(7.7, 0.0, -1.6))

	# Fuse on top of wooden crates on East side
	_place_crate(Vector3(8.5, 0.0, -3.9), 0.92)
	_place_crate(Vector3(7.4, 0.0, -4.1), 0.72)
	_place_pickup_item("fuse", Vector3(8.5, 1.08, -3.9))

	# Breakable wooden planks blocking the Master Key alcove (X: 3.5..6.0, Z: -2.5)
	store_planks_node = _place_plank_barricade(Vector3(4.75, 1.15, -2.5), 2.35, 0.0, "store_planks")
	_place_crate(Vector3(4.6, 0.0, -4.0), 0.85)
	_place_pickup_item("master_key", Vector3(4.6, 1.08, -4.0))
	_place_pickup_item("coin", Vector3(4.1, 0.35, -3.2))

	# =========================================================================
	# ROOM 4: MAIN EXIT HALL (X: 4.0..12.0, Z: 4.8..11.8)
	# =========================================================================
	_add_box(Vector3(8.0, -0.1, 8.3), Vector3(8.4, 0.2, 7.4), mat_floor_tile)
	_add_box(Vector3(8.0, WALL_H + 0.1, 8.3), Vector3(8.4, 0.2, 7.4), mat_ceiling, false)
	_add_wall_z(4.8, 11.8, 4.0, mat_wall_corridor)   # West wall
	_add_wall_z(4.8, 11.8, 12.0, mat_wall_corridor)  # East wall
	# South wall (Z=11.8) with Main Exit Gate opening at X: 7.2..8.8
	_add_wall_x(4.0, 7.2, 11.8, mat_wall_corridor)
	_add_wall_x(8.8, 12.0, 11.8, mat_wall_corridor)
	_add_doorway_header_x(11.8, 7.2, 8.8, 2.5, mat_wall_corridor)

	_add_hanging_bulb(Vector3(8.0, 3.15, 8.2), Color(1.0, 0.85, 0.58), 2.6, false)
	_place_wardrobe_hide(Vector3(4.7, 0.0, 7.4), 90.0, Vector3(5.8, 0.0, 7.4))
	_place_crate(Vector3(10.8, 0.0, 9.6), 0.9)
	_place_pickup_item("coin", Vector3(10.8, 1.05, 9.6))

	# Escape exterior moonlight backdrop behind the Main Exit Gate
	var outside_floor := _add_box(Vector3(8.0, -0.1, 14.8), Vector3(10.0, 0.2, 6.0), AssetHelper.make_material(Color(0.06, 0.09, 0.14), 0.9), true)
	outside_floor.name = "OutsideFreedom"
	var freedom_light := OmniLight3D.new()
	freedom_light.light_color = Color(0.55, 0.82, 1.0)
	freedom_light.light_energy = 4.2
	freedom_light.omni_range = 10.0
	freedom_light.position = Vector3(8.0, 2.6, 13.8)
	haveli_root.add_child(freedom_light)

	# Fuse Box beside Main Exit Gate
	_place_fuse_box(Vector3(6.2, 1.45, 11.5))

	# Main Exit Gate & Planks Barricade
	main_gate_interact = _place_main_gate(Vector3(7.25, 0.0, 11.75))
	gate_planks_node = _place_plank_barricade(Vector3(8.0, 1.25, 11.42), 1.75, 0.0, "gate_planks")


func _add_hanging_bulb(pos: Vector3, col: Color, energy: float, flicker: bool) -> void:
	var cord := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.015
	cm.bottom_radius = 0.015
	cm.height = 0.55
	cord.mesh = cm
	cord.position = pos + Vector3(0.0, 0.3, 0.0)
	cord.material_override = mat_trim_dark
	haveli_root.add_child(cord)

	var bulb := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.085
	bulb.mesh = bm
	bulb.position = pos
	var bmat := AssetHelper.make_material(col, 0.2, 0.0, col, 3.2)
	bulb.material_override = bmat
	haveli_root.add_child(bulb)

	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = energy
	light.omni_range = 9.5
	light.shadow_enabled = false
	light.position = pos - Vector3(0.0, 0.15, 0.0)
	haveli_root.add_child(light)

	if flicker:
		flicker_lights.append({
			"light": light,
			"mat": bmat,
			"base_energy": energy,
			"phase": randf_range(0.0, 100.0)
		})


func _add_painting(pos: Vector3, yaw_deg: float) -> void:
	var frame := Node3D.new()
	frame.position = pos
	frame.rotation_degrees.y = yaw_deg
	var border := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(1.15, 1.4, 0.08)
	border.mesh = bmesh
	border.material_override = mat_trim_dark
	frame.add_child(border)
	var canvas := MeshInstance3D.new()
	var cmesh := BoxMesh.new()
	cmesh.size = Vector3(0.95, 1.18, 0.09)
	canvas.mesh = cmesh
	canvas.material_override = AssetHelper.make_material(Color(0.24, 0.09, 0.09), 0.9)
	frame.add_child(canvas)
	haveli_root.add_child(frame)


func _place_crate(pos: Vector3, size_h: float) -> void:
	var crate := AssetHelper.load_glb_or_fallback("res://assets/models/crate_wood.glb", func():
		var n := Node3D.new()
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.85, 0.85, 0.85)
		m.mesh = bm
		m.position.y = 0.425
		m.material_override = mat_floor_wood
		n.add_child(m)
		return n
	)
	AssetHelper.fit_to_height(crate, size_h, true)
	crate.position += pos
	haveli_root.add_child(crate)

	var sb := StaticBody3D.new()
	sb.position = pos + Vector3(0.0, size_h * 0.5, 0.0)
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(size_h, size_h, size_h)
	cs.shape = sh
	sb.add_child(cs)
	haveli_root.add_child(sb)


func _place_bed_hide(pos: Vector3, yaw_deg: float, exit_pt: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw_deg
	var bed := AssetHelper.load_glb_or_fallback("res://assets/models/bed_hide.glb", func():
		var n := Node3D.new()
		var mattress := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.2, 0.25, 2.05)
		mattress.mesh = bm
		mattress.position.y = 0.55
		mattress.material_override = AssetHelper.make_material(Color(0.38, 0.14, 0.14), 0.92)
		n.add_child(mattress)
		var frame := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(1.26, 0.55, 2.12)
		frame.mesh = fm
		frame.position.y = 0.28
		frame.material_override = mat_trim_dark
		n.add_child(frame)
		return n
	)
	AssetHelper.fit_to_box(bed, Vector3(1.25, 0.95, 2.1), true)
	holder.add_child(bed)
	haveli_root.add_child(holder)

	var inter := InteractableScript.new()
	inter.kind = "hide_bed"
	inter.position = pos + Vector3(0.0, 0.55, 0.0)
	inter.hide_cam_point = pos
	inter.hide_exit_point = exit_pt
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.2, 1.0, 1.45)
	cs.shape = sh
	inter.add_child(cs)
	haveli_root.add_child(inter)


func _place_wardrobe_hide(pos: Vector3, yaw_deg: float, exit_pt: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw_deg
	var w := AssetHelper.load_glb_or_fallback("res://assets/models/wardrobe_hide.glb", func():
		var n := Node3D.new()
		var body := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.15, 2.15, 0.72)
		body.mesh = bm
		body.position.y = 1.075
		body.material_override = mat_trim_dark
		n.add_child(body)
		return n
	)
	AssetHelper.fit_to_box(w, Vector3(1.15, 2.15, 0.75), true)
	holder.add_child(w)
	haveli_root.add_child(holder)

	var inter := InteractableScript.new()
	inter.kind = "hide_wardrobe"
	inter.position = pos + Vector3(0.0, 1.1, 0.0)
	inter.hide_cam_point = pos
	inter.hide_exit_point = exit_pt
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.28, 2.2, 0.92)
	cs.shape = sh
	inter.add_child(cs)
	haveli_root.add_child(inter)


func _place_hinged_door(hinge_pos: Vector3, closed_deg: float, open_delta_rad: float, id_name: String) -> void:
	var pivot := Node3D.new()
	pivot.name = id_name
	pivot.position = hinge_pos
	pivot.rotation_degrees.y = closed_deg
	haveli_root.add_child(pivot)

	var door := AssetHelper.load_glb_or_fallback("res://assets/models/door_wood.glb", func():
		var n := Node3D.new()
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 2.35, 1.32)
		m.mesh = bm
		m.position = Vector3(0.0, 1.175, 0.66)
		m.material_override = AssetHelper.make_material(Color(0.28, 0.16, 0.08), 0.8)
		n.add_child(m)
		return n
	)
	AssetHelper.fit_to_box(door, Vector3(0.14, 2.35, 1.34), true)
	# Ensure door leaf extends from hinge towards +Z
	var b := AssetHelper.compute_aabb(door)
	door.position.z -= b.position.z
	pivot.add_child(door)

	# Door physical collider attached to pivot
	var sb := StaticBody3D.new()
	sb.position = Vector3(0.0, 1.18, 0.67)
	sb.collision_layer = 1
	var bcs := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = Vector3(0.14, 2.35, 1.3)
	bcs.shape = bsh
	sb.add_child(bcs)
	pivot.add_child(sb)

	# Interactable area
	var inter := InteractableScript.new()
	inter.kind = "door"
	inter.name = id_name + "_inter"
	inter.pivot_node = pivot
	inter.closed_yaw = deg_to_rad(closed_deg)
	inter.target_yaw = inter.closed_yaw
	inter.open_yaw = inter.closed_yaw + open_delta_rad
	inter.position = Vector3(0.0, 1.2, 0.67)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.65, 2.2, 1.38)
	cs.shape = sh
	inter.add_child(cs)
	pivot.add_child(inter)


func _place_main_gate(hinge_pos: Vector3) -> Area3D:
	var pivot := Node3D.new()
	pivot.name = "MainExitGate"
	pivot.position = hinge_pos
	haveli_root.add_child(pivot)

	var gate := AssetHelper.load_glb_or_fallback("res://assets/models/door_wood.glb", func():
		var n := Node3D.new()
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.52, 2.45, 0.16)
		m.mesh = bm
		m.position = Vector3(0.76, 1.225, 0.0)
		m.material_override = AssetHelper.make_material(Color(0.22, 0.12, 0.06), 0.78)
		n.add_child(m)
		return n
	)
	AssetHelper.fit_to_box(gate, Vector3(1.52, 2.45, 0.18), true)
	var b := AssetHelper.compute_aabb(gate)
	gate.position.x -= b.position.x
	pivot.add_child(gate)

	# Gold padlock indicator on gate
	var lock_m := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(0.22, 0.28, 0.14)
	lock_m.mesh = lb
	lock_m.position = Vector3(1.22, 1.15, -0.14)
	lock_m.material_override = AssetHelper.make_material(Color(0.92, 0.72, 0.18), 0.3, 0.9, Color(0.85, 0.62, 0.1), 0.75)
	pivot.add_child(lock_m)

	var sb := StaticBody3D.new()
	sb.position = Vector3(0.76, 1.22, 0.0)
	sb.collision_layer = 1
	var bcs := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = Vector3(1.55, 2.45, 0.22)
	bcs.shape = bsh
	sb.add_child(bcs)
	pivot.add_child(sb)

	var inter := InteractableScript.new()
	inter.kind = "main_gate"
	inter.pivot_node = pivot
	inter.closed_yaw = 0.0
	inter.target_yaw = 0.0
	inter.open_yaw = -1.75
	inter.position = Vector3(0.76, 1.25, -0.12)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.65, 2.45, 0.72)
	cs.shape = sh
	inter.add_child(cs)
	pivot.add_child(inter)
	return inter


func _place_plank_barricade(pos: Vector3, width: float, yaw_deg: float, id_name: String) -> Node3D:
	var root := Node3D.new()
	root.name = id_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	haveli_root.add_child(root)

	var plank_mat := AssetHelper.make_material(Color(0.45, 0.28, 0.12), 0.88)
	for i in range(3):
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width, 0.18, 0.09)
		m.mesh = bm
		m.position = Vector3(0.0, -0.45 + i * 0.48, 0.0)
		m.rotation_degrees.z = -6.0 if i == 1 else 4.0
		m.material_override = plank_mat
		root.add_child(m)

	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var bcs := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size = Vector3(width, 2.2, 0.18)
	bcs.shape = bsh
	sb.add_child(bcs)
	root.add_child(sb)

	var inter := InteractableScript.new()
	inter.kind = "plank_barricade"
	inter.name = id_name + "_inter"
	inter.item_id = id_name
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(width, 1.8, 0.65)
	cs.shape = sh
	inter.add_child(cs)
	root.add_child(inter)
	return root


func _place_fuse_box(pos: Vector3) -> void:
	var box := Node3D.new()
	box.position = pos
	haveli_root.add_child(box)

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.46, 0.62, 0.22)
	body.mesh = bm
	body.material_override = AssetHelper.make_material(Color(0.22, 0.24, 0.28), 0.45, 0.7)
	box.add_child(body)

	fuse_indicator_mat = AssetHelper.make_material(Color(0.95, 0.12, 0.12), 0.1, 0.0, Color(0.95, 0.1, 0.1), 4.0)
	var led := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.055
	led.mesh = sm
	led.position = Vector3(0.0, 0.18, -0.12)
	led.material_override = fuse_indicator_mat
	box.add_child(led)

	fuse_indicator_light = OmniLight3D.new()
	fuse_indicator_light.light_color = Color(1.0, 0.15, 0.15)
	fuse_indicator_light.light_energy = 1.1
	fuse_indicator_light.omni_range = 3.2
	fuse_indicator_light.position = Vector3(0.0, 0.18, -0.25)
	box.add_child(fuse_indicator_light)

	var inter := InteractableScript.new()
	inter.kind = "fuse_box"
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.65, 0.85, 0.65)
	cs.shape = sh
	inter.add_child(cs)
	box.add_child(inter)


func _place_pickup_item(item_id: String, pos: Vector3) -> void:
	var visual: Node3D
	match item_id:
		"master_key":
			visual = AssetHelper.load_glb_or_fallback("res://assets/models/key_gold.glb", _build_key_mesh)
			AssetHelper.fit_to_height(visual, 0.28, false)
			visual.rotation_degrees = Vector3(0.0, 25.0, 45.0)
		"coin":
			visual = AssetHelper.load_glb_or_fallback("res://assets/models/coin_gold.glb", _build_coin_mesh)
			AssetHelper.fit_to_height(visual, 0.24, false)
		"hammer":
			visual = _build_hammer_mesh()
		"fuse":
			visual = _build_fuse_mesh()
		_:
			visual = _build_coin_mesh()

	visual.position = pos
	haveli_root.add_child(visual)

	# Subtle gleam light so key/hammer/fuse are readable in dark horror atmosphere
	var gleam := OmniLight3D.new()
	if item_id == "master_key":
		gleam.light_color = Color(1.0, 0.82, 0.25)
	elif item_id == "fuse":
		gleam.light_color = Color(0.28, 0.88, 1.0)
	elif item_id == "hammer":
		gleam.light_color = Color(1.0, 0.65, 0.42)
	else:
		gleam.light_color = Color(1.0, 0.9, 0.45)
	gleam.light_energy = 0.85
	gleam.omni_range = 2.4
	visual.add_child(gleam)

	var inter := InteractableScript.new()
	inter.kind = "item"
	inter.item_id = item_id
	inter.position = pos
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.48
	cs.shape = sh
	inter.add_child(cs)
	# Store visual reference as child metadata so we can hide/free on pickup
	inter.set_meta("visual", visual)
	haveli_root.add_child(inter)


func _build_hammer_mesh() -> Node3D:
	var n := Node3D.new()
	var handle := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.025
	hm.bottom_radius = 0.028
	hm.height = 0.44
	handle.mesh = hm
	handle.rotation_degrees.z = 55.0
	handle.material_override = AssetHelper.make_material(Color(0.45, 0.26, 0.12), 0.82)
	n.add_child(handle)
	var head := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.22, 0.09)
	head.mesh = bm
	head.position = Vector3(-0.14, 0.12, 0.0)
	head.rotation_degrees.z = 55.0
	head.material_override = AssetHelper.make_material(Color(0.45, 0.45, 0.48), 0.35, 0.85)
	n.add_child(head)
	return n


func _build_fuse_mesh() -> Node3D:
	var n := Node3D.new()
	var tube := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.06
	cm.bottom_radius = 0.06
	cm.height = 0.28
	tube.mesh = cm
	tube.rotation_degrees.z = 90.0
	tube.material_override = AssetHelper.make_material(Color(0.18, 0.72, 0.95), 0.2, 0.2, Color(0.15, 0.75, 1.0), 2.5)
	n.add_child(tube)
	return n


func _build_key_mesh() -> Node3D:
	var n := Node3D.new()
	var gold := AssetHelper.make_material(Color(0.95, 0.76, 0.18), 0.22, 0.95, Color(0.9, 0.68, 0.12), 1.4)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.05
	tm.outer_radius = 0.095
	ring.mesh = tm
	ring.position.y = 0.12
	ring.material_override = gold
	n.add_child(ring)
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.018
	cm.bottom_radius = 0.018
	cm.height = 0.22
	shaft.mesh = cm
	shaft.position.y = -0.04
	shaft.material_override = gold
	n.add_child(shaft)
	return n


func _build_coin_mesh() -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.11
	cm.bottom_radius = 0.11
	cm.height = 0.03
	m.mesh = cm
	m.rotation_degrees.x = 90.0
	m.material_override = AssetHelper.make_material(Color(1.0, 0.82, 0.2), 0.22, 0.95, Color(0.9, 0.65, 0.1), 1.2)
	n.add_child(m)
	return n


func _build_waypoints() -> void:
	# Careful graph matching exact doorway centers so bhootni NEVER clips walls
	waypoints = [
		Vector3(-3.0, 0.0, 3.0),   # 0: Bedroom center
		Vector3(0.0, 0.0, 3.0),    # 1: Bedroom doorway
		Vector3(1.8, 0.0, 3.0),    # 2: Corridor West
		Vector3(6.5, 0.0, 3.0),    # 3: Corridor Mid (Store door junction)
		Vector3(8.5, 0.0, 3.0),    # 4: Corridor East (Hall door junction)
		Vector3(10.6, 0.0, 3.0),   # 5: Corridor Far East (Bhootni start!)
		Vector3(6.5, 0.0, 1.2),    # 6: Store doorway
		Vector3(6.8, 0.0, -1.6),   # 7: Store Room center
		Vector3(8.2, 0.0, -3.4),   # 8: Store Room North-East
		Vector3(8.5, 0.0, 4.8),    # 9: Exit Hall doorway
		Vector3(8.5, 0.0, 7.8),    # 10: Exit Hall center
		Vector3(5.8, 0.0, 8.2),    # 11: Exit Hall West
		Vector3(10.4, 0.0, 8.2),   # 12: Exit Hall East
		Vector3(8.0, 0.0, 10.2),   # 13: Near Main Gate
	]
	adjacency = {
		0: [1],
		1: [0, 2],
		2: [1, 3],
		3: [2, 4, 6],
		4: [3, 5, 9],
		5: [4],
		6: [3, 7],
		7: [6, 8],
		8: [7],
		9: [4, 10],
		10: [9, 11, 12, 13],
		11: [10],
		12: [10],
		13: [10],
	}


func _process(delta: float) -> void:
	elapsed_time += delta
	# Flicker bulbs organically
	for fl in flicker_lights:
		var light: OmniLight3D = fl["light"]
		var mat: StandardMaterial3D = fl["mat"]
		var base_e: float = fl["base_energy"]
		var phase: float = fl["phase"]
		var n := sin(elapsed_time * 17.0 + phase) * sin(elapsed_time * 5.3 + phase * 0.4)
		var mult := 0.25 if n > 0.72 else (0.85 + n * 0.2)
		light.light_energy = base_e * mult
		mat.emission_energy_multiplier = 3.2 * mult

	if is_cutscene:
		_process_intro_cutscene(delta)


func _on_game_start() -> void:
	day = 1
	hud.update_day(day, MAX_DAYS)
	_start_intro_cutscene()


func _start_intro_cutscene() -> void:
	is_cutscene = true
	is_game_over = false
	is_victory = false
	cutscene_time = 0.0
	player.controls_enabled = false
	player.exit_hide()
	player.global_position = Vector3(-4.0, 0.0, 1.85)
	player.set_look_angles(-0.95, 0.48)
	player.head.position.y = 0.92
	hud.set_gameplay_visible(false)
	hud.set_fade(1.0)
	audio.play_voice_cue("intro_player")


func _process_intro_cutscene(delta: float) -> void:
	cutscene_time += delta
	# 5.5 second wakeup cutscene: eyelids open, tilt up, ghost whispers outside
	if cutscene_time < 1.2:
		hud.set_fade(1.0 - cutscene_time / 1.2)
	elif cutscene_time < 2.2:
		var blink := abs(sin((cutscene_time - 1.2) * PI))
		hud.set_fade(blink * 0.65)
	else:
		hud.set_fade(0.0)

	var t := clampf(cutscene_time / 4.8, 0.0, 1.0)
	var ease_t := t * t * (3.0 - 2.0 * t)
	player.head.position.y = lerpf(0.92, 1.56, ease_t)
	player.set_look_angles(lerpf(-0.95, -1.42, ease_t), lerpf(0.42, -0.04, ease_t))

	if cutscene_time >= 2.65 and cutscene_time - delta < 2.65:
		audio.play_voice_cue("intro_ghost")
		player.add_shake(0.35)

	if cutscene_time >= 5.5:
		is_cutscene = false
		hud.set_fade(0.0)
		hud.set_gameplay_visible(true)
		hud.update_flashlight(player.flashlight_on)
		hud.update_inventory(player.inventory, player.selected_slot)
		player.controls_enabled = true
		enemy.activate()


func _on_enemy_distance_updated(dist: float, is_chasing: bool) -> void:
	var intensity := clampf(1.0 - (dist / 13.5), 0.0, 1.0)
	if is_chasing:
		intensity = maxf(intensity, 0.72)
	audio.set_heartbeat_intensity(intensity)
	hud.set_threat_level(intensity)


func _on_interactable_changed(obj) -> void:
	if obj == null:
		hud.update_interact_prompt(false, "")
		return
	var prompt: String = obj.get_display_prompt(player.has_item)
	hud.update_interact_prompt(true, prompt)


func _on_interact_pressed(obj) -> void:
	match obj.kind:
		"door":
			obj.toggle_door()
			audio.play_door_creak()
			enemy.alert_sound(obj.global_position, 10.5)
			if obj.name == "door_bedroom_inter" and not bedroom_door_creaked_once:
				bedroom_door_creaked_once = true
				audio.play_voice_cue("door_creak_warn")
			hud.update_interact_prompt(true, obj.get_display_prompt(player.has_item))

		"hide_bed", "hide_wardrobe":
			player.enter_hide(obj)

		"item":
			var item_id: String = obj.item_id
			obj.is_used = true
			if obj.has_meta("visual"):
				var vis: Node = obj.get_meta("visual")
				if is_instance_valid(vis):
					vis.queue_free()
			obj.queue_free()
			player.add_item(item_id)
			audio.play_pickup()
			if item_id == "hammer":
				audio.play_voice_cue("got_hammer")
			elif item_id == "fuse":
				audio.play_voice_cue("got_fuse")
			elif item_id == "master_key":
				audio.play_voice_cue("got_key")
			_update_objective_text()

		"plank_barricade":
			if player.has_item("hammer"):
				obj.is_used = true
				audio.play_wood_break()
				player.add_shake(0.55)
				enemy.alert_sound(obj.global_position, 16.0)
				if obj.item_id == "gate_planks":
					gate_planks_broken = true
					if gate_planks_node != null:
						gate_planks_node.queue_free()
						gate_planks_node = null
				elif obj.item_id == "store_planks":
					if store_planks_node != null:
						store_planks_node.queue_free()
						store_planks_node = null
				_update_objective_text()
			else:
				audio.play_locked()
				audio.subtitle_requested.emit("YOU", "Takhte todne ke liye Hathoda (Hammer) chahiye!", "तख़्ते तोड़ने के लिए हथौड़ा चाहिए!", 2.2, false)

		"fuse_box":
			if player.has_item("fuse"):
				obj.is_used = true
				fuse_installed = true
				player.remove_item("fuse")
				audio.play_pickup()
				if fuse_indicator_mat != null:
					fuse_indicator_mat.albedo_color = Color(0.15, 0.98, 0.35)
					fuse_indicator_mat.emission = Color(0.12, 1.0, 0.3)
				if fuse_indicator_light != null:
					fuse_indicator_light.light_color = Color(0.18, 1.0, 0.38)
					fuse_indicator_light.light_energy = 2.0
				audio.subtitle_requested.emit("YOU", "Bijli chalu ho gayi! Ab Main Gate ka lock kholna hai.", "बिजली चालू हो गई! अब मेन गेट खोलना है।", 2.6, false)
				_update_objective_text()
			else:
				audio.play_locked()
				audio.subtitle_requested.emit("YOU", "Store Room se Fuse laakar yahan lagao!", "स्टोर रूम से फ्यूज़ लाकर यहाँ लगाओ!", 2.2, false)

		"main_gate":
			if not gate_planks_broken:
				audio.play_locked()
				audio.subtitle_requested.emit("YOU", "Pehle Hathode se gate ke takhte todo!", "पहले हथौड़े से गेट के तख़्ते तोड़ो!", 2.3, false)
			elif not fuse_installed:
				audio.play_locked()
				audio.subtitle_requested.emit("YOU", "Gate mein bijli nahi hai — Fuse Box mein Fuse lagao!", "फ्यूज़ बॉक्स में फ्यूज़ लगाओ!", 2.4, false)
			elif not player.has_item("master_key"):
				audio.play_locked()
				audio.subtitle_requested.emit("YOU", "Main Gate locked hai — Master Gold Key dhoondo!", "मास्टर गोल्ड की ढूंढो!", 2.4, false)
			else:
				_trigger_escape_victory(obj)


func _update_objective_text() -> void:
	if not player.has_item("hammer") and not gate_planks_broken:
		hud.update_objective("1. Bedroom se HATHODA (Hammer) lo")
	elif not fuse_installed and not player.has_item("fuse"):
		hud.update_objective("2. Store Room se FUSE dhoondo")
	elif not player.has_item("master_key"):
		hud.update_objective("3. Store Room alcove todkar MASTER KEY lo")
	elif not gate_planks_broken:
		hud.update_objective("4. Main Exit Gate ke takhte HATHODE se todo")
	elif not fuse_installed:
		hud.update_objective("5. Gate ke bagal Fuse Box mein FUSE lagao")
	else:
		hud.update_objective("6. MASTER KEY se Main Exit Gate kholo!")


func _on_player_caught() -> void:
	if is_game_over or is_victory:
		return
	is_game_over = true
	player.controls_enabled = false
	player.add_shake(1.2)
	audio.set_heartbeat_intensity(0.0)
	audio.play_jumpscare()
	# Snap camera to face the monster for terrifying close-up jumpscare
	var look_dir: Vector3 = enemy.global_position + Vector3(0.0, 1.55, 0.0) - player.camera.global_position
	var j_yaw := atan2(-look_dir.x, -look_dir.z)
	player.set_look_angles(j_yaw, 0.08)

	await get_tree().create_timer(0.95).timeout
	hud.show_jumpscare(day, MAX_DAYS)


func _on_retry() -> void:
	if day >= MAX_DAYS:
		get_tree().reload_current_scene()
		return
	day += 1
	hud.update_day(day, MAX_DAYS)
	enemy.reset_to_spawn(5)
	_start_intro_cutscene()


func _trigger_escape_victory(gate_obj) -> void:
	is_victory = true
	player.controls_enabled = false
	audio.set_heartbeat_intensity(0.0)
	enemy.reset_to_spawn(5)
	gate_obj.open_permanently(-1.78)
	audio.play_door_creak()
	audio.play_victory()
	audio.play_voice_cue("escape_victory")

	var tween := create_tween()
	tween.tween_property(player, "global_position", Vector3(8.0, 0.0, 14.2), 2.8)
	await get_tree().create_timer(2.9).timeout
	hud.show_victory(day, player.coins_collected)


func _on_play_again() -> void:
	get_tree().reload_current_scene()