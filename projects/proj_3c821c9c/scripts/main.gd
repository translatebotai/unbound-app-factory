extends Node3D

## Haveli Escape 3D — First-Person Stealth Horror Escape Game
## Built cleanly for Godot 4.3 (GL Compatibility, Android & Desktop)

enum GameState { TITLE, PLAYING, RESPAWNING, GAME_OVER, VICTORY }

const FLOOR_Y: float = 0.0
const WALL_H: float = 3.8
const WALL_T: float = 0.36
const MAX_DAYS: int = 5
const PLAYER_EYE_STAND: float = 1.62
const PLAYER_EYE_CROUCH: float = 1.02
const WALK_SPEED: float = 4.2
const SPRINT_SPEED: float = 6.2
const CROUCH_SPEED: float = 2.35
const GRAVITY: float = 18.0
const INTERACT_RANGE: float = 3.05

# Scene references
@onready var world_root: Node3D = $WorldRoot
@onready var audio_tts: AudioStreamPlayer = $AudioTTS
@onready var audio_sfx: AudioStreamPlayer = $AudioSFX

# Game state
var state: int = GameState.TITLE
var current_day: int = 1
var has_fuse: bool = false
var has_key: bool = false
var fuse_installed: bool = false
var is_crouching: bool = false
var is_hiding: bool = false
var active_wardrobe: Dictionary = {}
var elapsed_time: float = 0.0
var respawn_timer: float = 0.0
var title_orbit_angle: float = 0.0
var muted: bool = false

# Player
var player: CharacterBody3D = null
var camera: Camera3D = null
var lantern_light: OmniLight3D = null
var player_yaw: float = -PI * 0.5
var player_pitch: float = 0.0
var head_bob_t: float = 0.0
var pre_hide_pos: Vector3 = Vector3.ZERO
var pre_hide_yaw: float = 0.0

# Enemy (Bhoot)
var enemy: Node3D = null
var enemy_eye_left: OmniLight3D = null
var enemy_aura: OmniLight3D = null
var enemy_pos: Vector3 = Vector3(10.5, 0.0, 0.0)
var enemy_yaw: float = 0.0
var enemy_state: String = "patrol" # "patrol", "chase", "search"
var enemy_wp_curr: int = 8
var enemy_wp_target: int = 9
var enemy_search_timer: float = 0.0
var enemy_last_seen_pos: Vector3 = Vector3.ZERO
var enemy_alert_cooldown: float = 0.0
var enemy_bob_t: float = 0.0

var waypoints: Array[Vector3] = []
var wp_neighbors: Array = []

# Interactables & dynamic world objects
var doors: Array[Dictionary] = []
var wardrobes: Array[Dictionary] = []
var exit_door_left: Node3D = null
var exit_door_right: Node3D = null
var exit_door_open: bool = false
var exit_collider: StaticBody3D = null
var exit_zone_pos: Vector3 = Vector3(2.0, 1.3, -5.85)
var fuse_pickup_node: Node3D = null
var fuse_pickup_pos: Vector3 = Vector3(-10.8, 0.92, -9.8)
var key_pickup_node: Node3D = null
var key_pickup_pos: Vector3 = Vector3(12.8, 1.05, -6.0)
var fuse_box_pos: Vector3 = Vector3(-1.0, 1.35, -5.65)
var fuse_box_lamp_mat: StandardMaterial3D = null
var fuse_box_installed_mesh: Node3D = null
var current_target: Dictionary = {}

# Flickering lights
var flickers: Array[Dictionary] = []

# Materials cache
var mat_wall: StandardMaterial3D
var mat_wall_dark: StandardMaterial3D
var mat_floor: StandardMaterial3D
var mat_ceiling: StandardMaterial3D
var mat_wood_dark: StandardMaterial3D
var mat_wood_warm: StandardMaterial3D
var mat_stone: StandardMaterial3D
var mat_iron: StandardMaterial3D
var mat_brass: StandardMaterial3D
var mat_gold: StandardMaterial3D
var mat_crimson: StandardMaterial3D
var mat_lantern_glow: StandardMaterial3D

# Audio / Subtitles
var tts_manifest: Dictionary = {}
var tts_cooldowns: Dictionary = {}
var subtitle_timer: float = 0.0

# Touch input state
var touch_enabled: bool = false
var move_touch_id: int = -1
var look_touch_id: int = -1
var move_touch_origin: Vector2 = Vector2.ZERO
var move_touch_vec: Vector2 = Vector2.ZERO

# UI References
var ui_layer: CanvasLayer = null
var hud_root: Control = null
var title_overlay: Control = null
var end_overlay: Control = null
var end_title_lbl: Label = null
var end_desc_lbl: Label = null
var danger_vignette: ColorRect = null
var respawn_flash: ColorRect = null
var day_lbl: Label = null
var fuse_chip_lbl: Label = null
var key_chip_lbl: Label = null
var power_chip_lbl: Label = null
var stance_lbl: Label = null
var reticle_dot: ColorRect = null
var prompt_panel: PanelContainer = null
var prompt_lbl: Label = null
var subtitle_panel: PanelContainer = null
var subtitle_lbl: Label = null
var mute_btn: Button = null
var touch_controls_root: Control = null
var joy_base: PanelContainer = null
var joy_knob: PanelContainer = null
var touch_act_btn: Button = null
var touch_crouch_btn: Button = null

func _ready() -> void:
	randomize()
	_load_tts_manifest()
	_init_materials()
	_init_waypoints()
	_build_haveli()
	_build_player()
	_build_enemy()
	_build_ui()
	_set_state(GameState.TITLE)

func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"

func _load_tts_manifest() -> void:
	var path := "res://audio/tts_manifest.json"
	if not FileAccess.file_exists(path):
		return
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if json.parse(text) != OK:
		return
	var parsed = json.data
	if parsed is Array:
		for item in parsed:
			if item is Dictionary:
				var line_id: String = str(item.get("id", ""))
				if not line_id.is_empty():
					tts_manifest[line_id] = item

func _play_tts(line_id: String, cooldown_sec: float = 0.0, force: bool = false) -> void:
	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	if not force and cooldown_sec > 0.0:
		var last_t: float = float(tts_cooldowns.get(line_id, -999.0))
		if now_sec - last_t < cooldown_sec:
			return
	tts_cooldowns[line_id] = now_sec
	var entry: Dictionary = {}
	if tts_manifest.has(line_id):
		entry = tts_manifest[line_id]
	var speaker: String = str(entry.get("speaker", ""))
	var text: String = str(entry.get("text", ""))
	var duration: float = float(entry.get("duration", 3.5))
	var filename: String = str(entry.get("file", ""))
	if not text.is_empty():
		var display := text if speaker.is_empty() else "%s: %s" % [speaker, text]
		subtitle_lbl.text = display
		subtitle_panel.visible = true
		subtitle_timer = maxf(duration, 2.2)
	if muted or filename.is_empty() or audio_tts == null:
		return
	var audio_path := "res://audio/" + filename
	var stream := AssetLoader.load_audio_safe(audio_path)
	if stream != null:
		audio_tts.stop()
		audio_tts.stream = stream
		audio_tts.play()

func _init_materials() -> void:
	mat_wall = AssetLoader.make_mat(Color(0.36, 0.28, 0.21), 0.94, 0.0)
	mat_wall_dark = AssetLoader.make_mat(Color(0.24, 0.19, 0.15), 0.95, 0.0)
	mat_floor = AssetLoader.make_mat(Color(0.22, 0.18, 0.14), 0.88, 0.05)
	mat_ceiling = AssetLoader.make_mat(Color(0.14, 0.11, 0.09), 0.96, 0.0)
	mat_wood_dark = AssetLoader.make_mat(Color(0.18, 0.10, 0.06), 0.82, 0.05)
	mat_wood_warm = AssetLoader.make_mat(Color(0.31, 0.18, 0.10), 0.78, 0.04)
	mat_stone = AssetLoader.make_mat(Color(0.32, 0.29, 0.24), 0.92, 0.02)
	mat_iron = AssetLoader.make_mat(Color(0.14, 0.14, 0.16), 0.45, 0.85)
	mat_brass = AssetLoader.make_mat(Color(0.68, 0.50, 0.18), 0.35, 0.85)
	mat_gold = AssetLoader.make_mat(Color(0.95, 0.76, 0.20), 0.22, 0.92, Color(0.95, 0.72, 0.15), 1.4)
	mat_crimson = AssetLoader.make_mat(Color(0.42, 0.08, 0.08), 0.88, 0.0)
	mat_lantern_glow = AssetLoader.make_mat(Color(1.0, 0.78, 0.38), 0.3, 0.0, Color(1.0, 0.70, 0.28), 3.0)

func _init_waypoints() -> void:
	waypoints = [
		Vector3(2.0, 0.0, 10.0),   # 0: Hall South
		Vector3(2.0, 0.0, 4.5),    # 1: Hall Center
		Vector3(2.0, 0.0, -2.0),   # 2: Hall North
		Vector3(-2.2, 0.0, 10.0),  # 3: Outside Bedroom Door
		Vector3(-2.2, 0.0, -2.0),  # 4: Outside Store Door
		Vector3(-6.5, 0.0, -2.0),  # 5: Store Entry
		Vector3(-9.2, 0.0, -8.0),  # 6: Store Deep
		Vector3(6.2, 0.0, 0.0),    # 7: East Arch North West
		Vector3(10.6, 0.0, 0.0),   # 8: East Wing Mid North
		Vector3(11.4, 0.0, -4.5),  # 9: East Wing Altar
		Vector3(10.6, 0.0, 8.0),   # 10: East Wing Mid South
		Vector3(6.2, 0.0, 8.0),    # 11: East Arch South West
	]
	wp_neighbors = [
		[1, 3, 11],     # 0
		[0, 2],         # 1
		[1, 4, 7],      # 2
		[0, 4],         # 3
		[2, 3, 5],      # 4
		[4, 6],         # 5
		[5],            # 6
		[2, 8, 11],     # 7
		[7, 9, 10],     # 8
		[8],            # 9
		[8, 11],        # 10
		[0, 7, 10],     # 11
	]

func _add_wall_seg(x1: float, z1: float, x2: float, z2: float, h: float = WALL_H, y_base: float = 0.0, mat: Material = null, node_name: String = "Wall") -> StaticBody3D:
	var dx: float = x2 - x1
	var dz: float = z2 - z1
	var length: float = sqrt(dx * dx + dz * dz)
	var size := Vector3(length, h, WALL_T)
	if absf(dz) > absf(dx):
		size = Vector3(WALL_T, h, length)
	var pos := Vector3((x1 + x2) * 0.5, y_base + h * 0.5, (z1 + z2) * 0.5)
	var use_mat: Material = mat if mat != null else mat_wall
	return AssetLoader.build_static_box(world_root, size, pos, use_mat, node_name)

func _build_haveli() -> void:
	# Floor & Ceiling covering whole footprint X[-14..15], Z[-14..14]
	AssetLoader.build_static_box(world_root, Vector3(30.0, 0.3, 29.0), Vector3(0.5, -0.15, 0.0), mat_floor, "HaveliFloor")
	AssetLoader.build_static_box(world_root, Vector3(30.0, 0.3, 29.0), Vector3(0.5, WALL_H + 0.15, 0.0), mat_ceiling, "HaveliCeiling")

	# Escape courtyard floor outside Exit Gate (moonlit outdoor stone)
	var mat_courtyard := AssetLoader.make_mat(Color(0.16, 0.20, 0.24), 0.9, 0.0)
	AssetLoader.build_static_box(world_root, Vector3(12.2, 0.05, 8.0), Vector3(2.0, 0.01, -10.0), mat_courtyard, "CourtyardFloor")

	# Outer Perimeter Walls
	_add_wall_seg(-14.0, -14.0, 15.0, -14.0, WALL_H, 0.0, mat_wall_dark, "OuterNorth")
	_add_wall_seg(-14.0, 14.0, 15.0, 14.0, WALL_H, 0.0, mat_wall_dark, "OuterSouth")
	_add_wall_seg(-14.0, -14.0, -14.0, 14.0, WALL_H, 0.0, mat_wall_dark, "OuterWest")
	_add_wall_seg(15.0, -14.0, 15.0, 14.0, WALL_H, 0.0, mat_wall_dark, "OuterEast")

	# Partition X = -4 (Store Room & Bedroom separated from Central Hall)
	_add_wall_seg(-4.0, -14.0, -4.0, -3.2, WALL_H, 0.0, mat_wall, "WestPartN")
	_add_wall_seg(-4.0, -3.2, -4.0, -0.8, 1.2, 2.6, mat_wall_dark, "StoreDoorLintel")
	_add_wall_seg(-4.0, -0.8, -4.0, 8.8, WALL_H, 0.0, mat_wall, "WestPartM")
	_add_wall_seg(-4.0, 8.8, -4.0, 11.2, 1.2, 2.6, mat_wall_dark, "BedDoorLintel")
	_add_wall_seg(-4.0, 11.2, -4.0, 14.0, WALL_H, 0.0, mat_wall, "WestPartS")

	# Divider Z = 4 between Store Room and Bedroom
	_add_wall_seg(-14.0, 4.0, -4.0, 4.0, WALL_H, 0.0, mat_wall, "StoreBedDivider")

	# North Exit Wall Z = -6 (Central Hall to Escape Courtyard)
	_add_wall_seg(-4.0, -6.0, 0.7, -6.0, WALL_H, 0.0, mat_wall, "ExitWallL")
	_add_wall_seg(0.7, -6.0, 3.3, -6.0, 1.1, 2.7, mat_stone, "ExitLintel")
	_add_wall_seg(3.3, -6.0, 8.0, -6.0, WALL_H, 0.0, mat_wall, "ExitWallR")

	# Partition X = 8 (Central Hall to East Wing / Pooja Room)
	_add_wall_seg(8.0, -14.0, 8.0, -1.5, WALL_H, 0.0, mat_wall, "EastPartN")
	_add_wall_seg(8.0, -1.5, 8.0, 1.5, 1.0, 2.8, mat_stone, "EastArchNLintel")
	_add_wall_seg(8.0, 1.5, 8.0, 6.5, WALL_H, 0.0, mat_wall, "EastPartM")
	_add_wall_seg(8.0, 6.5, 8.0, 9.5, 1.0, 2.8, mat_stone, "EastArchSLintel")
	_add_wall_seg(8.0, 9.5, 8.0, 14.0, WALL_H, 0.0, mat_wall, "EastPartS")

	# Central Hall sandstone pillars & crimson carpet
	var pillar_coords := [Vector3(-1.0, 0.0, 2.0), Vector3(5.0, 0.0, 2.0), Vector3(-1.0, 0.0, 7.0), Vector3(5.0, 0.0, 7.0)]
	for p in pillar_coords:
		AssetLoader.build_static_cylinder(world_root, 0.36, WALL_H, p + Vector3(0.0, WALL_H * 0.5, 0.0), mat_stone, "HaveliPillar")
		AssetLoader.build_static_box(world_root, Vector3(0.95, 0.25, 0.95), p + Vector3(0.0, 0.125, 0.0), mat_stone, "PillarBase")
		AssetLoader.build_static_box(world_root, Vector3(0.95, 0.22, 0.95), p + Vector3(0.0, WALL_H - 0.11, 0.0), mat_stone, "PillarCap")

	# Decorative red runner rug leading toward Main Exit
	var rug := MeshInstance3D.new()
	var rug_mesh := BoxMesh.new()
	rug_mesh.size = Vector3(2.4, 0.025, 16.0)
	rug.mesh = rug_mesh
	rug.material_override = mat_crimson
	rug.position = Vector3(2.0, 0.013, 3.0)
	world_root.add_child(rug)

	# Bedroom furniture (West South)
	_build_bed(Vector3(-11.4, 0.0, 12.2))
	AssetLoader.build_static_box(world_root, Vector3(0.85, 0.72, 0.65), Vector3(-12.7, 0.36, 9.2), mat_wood_warm, "Nightstand")
	_build_hanging_lantern(Vector3(-9.0, 2.9, 10.0), Color(1.0, 0.72, 0.34), 1.4, 10.5)
	_build_wardrobe(Vector3(-10.0, 0.0, 4.7), 0.0, "Bedroom Almirah")

	# Hinged doors (Bedroom & Store Room)
	_build_hinged_door(Vector3(-4.0, 0.0, 11.2), 2.4, 2.55, "Bedroom Door", true)
	_build_hinged_door(Vector3(-4.0, 0.0, -0.8), 2.4, 2.55, "Store Room Door", false)

	# Central Hall lights & hiding wardrobe
	_build_hanging_lantern(Vector3(2.0, 3.1, 10.0), Color(1.0, 0.70, 0.32), 1.8, 12.5)
	_build_hanging_lantern(Vector3(2.0, 3.1, 3.0), Color(1.0, 0.68, 0.30), 2.0, 13.0)
	_build_hanging_lantern(Vector3(2.0, 3.1, -3.5), Color(1.0, 0.74, 0.36), 1.9, 12.0)
	_build_wardrobe(Vector3(7.1, 0.0, 4.0), -PI * 0.5, "Hall Almirah")

	# Main Exit Gate & Fuse Box
	_build_exit_gate()
	_build_fuse_box()

	# Store Room furniture & Fuse pickup
	AssetLoader.build_static_box(world_root, Vector3(1.1, 0.85, 1.1), Vector3(-10.8, 0.425, -9.8), mat_wood_warm, "FuseCrate")
	AssetLoader.build_static_box(world_root, Vector3(1.1, 1.1, 1.1), Vector3(-12.2, 0.55, -11.5), mat_wood_dark, "CrateA")
	AssetLoader.build_static_box(world_root, Vector3(1.0, 0.8, 1.0), Vector3(-12.2, 1.5, -11.5), mat_wood_warm, "CrateB")
	AssetLoader.build_static_box(world_root, Vector3(0.9, 2.4, 4.2), Vector3(-13.2, 1.2, -5.0), mat_wood_dark, "StoreShelf")
	AssetLoader.build_static_box(world_root, Vector3(4.0, 1.0, 0.9), Vector3(-8.5, 0.5, -12.8), mat_wood_dark, "StoreBench")
	_build_hanging_lantern(Vector3(-9.0, 3.0, -5.5), Color(0.92, 0.74, 0.42), 1.55, 11.5)
	_build_hanging_lantern(Vector3(-10.8, 2.8, -9.8), Color(0.55, 0.82, 1.0), 1.2, 8.0)
	_build_wardrobe(Vector3(-12.9, 0.0, 1.6), PI * 0.5, "Store Almirah")
	_build_fuse_pickup()

	# East Wing / Pooja Room & Golden Master Key
	AssetLoader.build_static_box(world_root, Vector3(1.6, 0.95, 2.4), Vector3(12.8, 0.475, -6.0), mat_stone, "Altar")
	AssetLoader.build_static_box(world_root, Vector3(1.7, 0.08, 2.5), Vector3(12.8, 0.96, -6.0), mat_crimson, "AltarCloth")
	AssetLoader.build_static_cylinder(world_root, 0.35, 1.2, Vector3(12.8, 0.6, -9.5), mat_stone, "AltarPillarL")
	AssetLoader.build_static_cylinder(world_root, 0.35, 1.2, Vector3(12.8, 0.6, -2.5), mat_stone, "AltarPillarR")
	_build_hanging_lantern(Vector3(11.4, 3.0, -6.0), Color(1.0, 0.78, 0.32), 1.9, 12.0)
	_build_hanging_lantern(Vector3(11.4, 3.0, 4.0), Color(1.0, 0.68, 0.32), 1.5, 11.0)
	_build_wardrobe(Vector3(13.8, 0.0, 11.6), -PI * 0.5, "Pooja Almirah")
	_build_key_pickup()

	# Courtyard moonlight glow beyond Exit Door
	var moon_dir := DirectionalLight3D.new()
	moon_dir.light_color = Color(0.55, 0.66, 0.92)
	moon_dir.light_energy = 0.28
	moon_dir.rotation_degrees = Vector3(-52.0, -25.0, 0.0)
	moon_dir.shadow_enabled = false
	world_root.add_child(moon_dir)

	var exit_moon := OmniLight3D.new()
	exit_moon.light_color = Color(0.52, 0.75, 1.0)
	exit_moon.light_energy = 3.2
	exit_moon.omni_range = 14.0
	exit_moon.position = Vector3(2.0, 2.8, -10.0)
	world_root.add_child(exit_moon)

func _build_bed(pos: Vector3) -> void:
	AssetLoader.build_static_box(world_root, Vector3(2.3, 0.42, 1.5), pos + Vector3(0.0, 0.21, 0.0), mat_wood_dark, "BedFrame")
	AssetLoader.build_static_box(world_root, Vector3(2.15, 0.22, 1.38), pos + Vector3(0.0, 0.50, 0.0), mat_crimson, "BedMattress")
	AssetLoader.build_static_box(world_root, Vector3(0.22, 1.05, 1.52), pos + Vector3(-1.05, 0.525, 0.0), mat_wood_dark, "BedHeadboard")
	var pillow_mat := AssetLoader.make_mat(Color(0.76, 0.72, 0.65), 0.92, 0.0)
	AssetLoader.build_static_box(world_root, Vector3(0.45, 0.14, 0.85), pos + Vector3(-0.62, 0.67, 0.0), pillow_mat, "Pillow")

func _build_hanging_lantern(pos: Vector3, light_color: Color, energy: float, range_m: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	world_root.add_child(holder)

	var chain := MeshInstance3D.new()
	var chain_m := CylinderMesh.new()
	chain_m.top_radius = 0.025
	chain_m.bottom_radius = 0.025
	chain_m.height = 0.85
	chain.mesh = chain_m
	chain.material_override = mat_iron
	chain.position = Vector3(0.0, 0.45, 0.0)
	holder.add_child(chain)

	var cap := MeshInstance3D.new()
	var cap_m := CylinderMesh.new()
	cap_m.top_radius = 0.08
	cap_m.bottom_radius = 0.22
	cap_m.height = 0.12
	cap.mesh = cap_m
	cap.material_override = mat_brass
	cap.position = Vector3(0.0, 0.06, 0.0)
	holder.add_child(cap)

	var globe := MeshInstance3D.new()
	var globe_m := SphereMesh.new()
	globe_m.radius = 0.12
	globe_m.height = 0.24
	globe.mesh = globe_m
	globe.material_override = mat_lantern_glow
	globe.position = Vector3(0.0, -0.06, 0.0)
	holder.add_child(globe)

	var light := OmniLight3D.new()
	light.light_color = light_color
	light.light_energy = energy
	light.omni_range = range_m
	light.omni_attenuation = 1.25
	light.shadow_enabled = false
	light.position = Vector3(0.0, -0.18, 0.0)
	holder.add_child(light)

	flickers.append({
		"light": light,
		"base": energy,
		"phase": randf() * TAU,
		"speed": randf_range(3.2, 6.0),
	})

func _build_hinged_door(hinge_pos: Vector3, width: float, height: float, label: String, is_bedroom_door: bool) -> void:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = hinge_pos
	world_root.add_child(pivot)

	var panel_body := StaticBody3D.new()
	panel_body.collision_layer = 1
	panel_body.collision_mask = 0
	panel_body.position = Vector3(0.0, height * 0.5, -width * 0.5)
	pivot.add_child(panel_body)

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.14, height, width)
	mesh_inst.mesh = box
	mesh_inst.material_override = mat_wood_warm
	panel_body.add_child(mesh_inst)

	var handle := MeshInstance3D.new()
	var h_m := SphereMesh.new()
	h_m.radius = 0.07
	handle.mesh = h_m
	handle.material_override = mat_brass
	handle.position = Vector3(0.11, -0.15, -width * 0.36)
	panel_body.add_child(handle)

	var handle2 := MeshInstance3D.new()
	handle2.mesh = h_m
	handle2.material_override = mat_brass
	handle2.position = Vector3(-0.11, -0.15, -width * 0.36)
	panel_body.add_child(handle2)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.16, height, width)
	col.shape = shape
	panel_body.add_child(col)

	doors.append({
		"pivot": pivot,
		"open": false,
		"angle": 0.0,
		"open_angle": -PI * 0.52,
		"center_closed": hinge_pos + Vector3(0.0, 1.2, -width * 0.5),
		"label": label,
		"is_bedroom": is_bedroom_door,
	})

func _build_wardrobe(pos: Vector3, yaw: float, label: String) -> void:
	var root := Node3D.new()
	root.name = label
	root.position = pos
	root.rotation.y = yaw
	world_root.add_child(root)

	# Back, sides, top
	var back := AssetLoader.build_static_box(root, Vector3(1.4, 2.3, 0.14), Vector3(0.0, 1.15, -0.42), mat_wood_dark, "WBack")
	back.name = "WBack"
	AssetLoader.build_static_box(root, Vector3(0.14, 2.3, 0.96), Vector3(-0.64, 1.15, 0.0), mat_wood_dark, "WLeft")
	AssetLoader.build_static_box(root, Vector3(0.14, 2.3, 0.96), Vector3(0.64, 1.15, 0.0), mat_wood_dark, "WRight")
	AssetLoader.build_static_box(root, Vector3(1.44, 0.14, 1.0), Vector3(0.0, 2.28, 0.0), mat_wood_dark, "WTop")
	AssetLoader.build_static_box(root, Vector3(1.4, 0.12, 0.96), Vector3(0.0, 0.06, 0.0), mat_wood_dark, "WBottom")

	# Interior hanging rail
	var rail := MeshInstance3D.new()
	rail.name = "WRail"
	var rail_mesh := CylinderMesh.new()
	rail_mesh.top_radius = 0.025
	rail_mesh.bottom_radius = 0.025
	rail_mesh.height = 1.14
	rail.mesh = rail_mesh
	rail.material_override = mat_brass
	rail.position = Vector3(0.0, 1.85, -0.05)
	rail.rotation.z = PI * 0.5
	root.add_child(rail)

	# Slightly ajar decorative door panels (no blocking collision so player can step inside)
	var knob_mesh := SphereMesh.new()
	knob_mesh.radius = 0.045

	var left_hinge := Node3D.new()
	left_hinge.name = "WLeftDoorPivot"
	left_hinge.position = Vector3(-0.58, 1.14, 0.44)
	left_hinge.rotation.y = -0.22
	root.add_child(left_hinge)

	var left_door := MeshInstance3D.new()
	left_door.name = "WLeftDoor"
	var door_box := BoxMesh.new()
	door_box.size = Vector3(0.56, 2.08, 0.08)
	left_door.mesh = door_box
	left_door.material_override = mat_wood_warm
	left_door.position = Vector3(0.28, 0.0, 0.0)
	left_hinge.add_child(left_door)

	var left_knob := MeshInstance3D.new()
	left_knob.name = "WLeftKnob"
	left_knob.mesh = knob_mesh
	left_knob.material_override = mat_brass
	left_knob.position = Vector3(0.49, -0.05, 0.07)
	left_hinge.add_child(left_knob)

	var right_hinge := Node3D.new()
	right_hinge.name = "WRightDoorPivot"
	right_hinge.position = Vector3(0.58, 1.14, 0.44)
	right_hinge.rotation.y = 0.22
	root.add_child(right_hinge)

	var right_door := MeshInstance3D.new()
	right_door.name = "WRightDoor"
	right_door.mesh = door_box
	right_door.material_override = mat_wood_warm
	right_door.position = Vector3(-0.28, 0.0, 0.0)
	right_hinge.add_child(right_door)

	var right_knob := MeshInstance3D.new()
	right_knob.name = "WRightKnob"
	right_knob.mesh = knob_mesh
	right_knob.material_override = mat_brass
	right_knob.position = Vector3(-0.49, -0.05, 0.07)
	right_hinge.add_child(right_knob)