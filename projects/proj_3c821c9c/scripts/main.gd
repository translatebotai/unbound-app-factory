extends Node3D

const AL := preload("res://scripts/asset_loader.gd")

enum GameState {
	TITLE,
	PLAYING,
	CAUGHT_RESPAWN,
	WIN,
	LOSE,
}

enum EnemyState {
	PATROL,
	CHASE,
	SEARCH,
}

const LAYER_WORLD: int = 1
const LAYER_PLAYER: int = 2
const LAYER_ENEMY: int = 4
const LAYER_INTERACTABLE: int = 8

const MAX_DAYS: int = 5
const WALL_H: float = 3.6
const WALL_T: float = 0.35
const FLOOR_T: float = 0.25
const DOOR_H: float = 2.5
const DOOR_W: float = 2.2

const PLAYER_STAND_SPEED: float = 4.1
const PLAYER_CROUCH_SPEED: float = 2.2
const PLAYER_STAND_EYE_Y: float = 1.62
const PLAYER_CROUCH_EYE_Y: float = 0.96
const GRAVITY: float = 16.0
const MOUSE_SENS: float = 0.0024
const TOUCH_LOOK_SENS: float = 0.0055

const ENEMY_PATROL_SPEED: float = 2.15
const ENEMY_CHASE_SPEED: float = 3.35
const ENEMY_SEARCH_SPEED: float = 2.45
const ENEMY_SIGHT_DIST: float = 11.5
const ENEMY_CATCH_DIST: float = 1.28

const PLAYER_SPAWN: Vector3 = Vector3(-7.2, 0.05, 6.8)
const ENEMY_SPAWN: Vector3 = Vector3(0.0, 0.05, -5.5)

# Scene nodes
@onready var world_root: Node3D = get_node_or_null("WorldRoot")
@onready var audio_tts: AudioStreamPlayer = get_node_or_null("AudioTTS")
@onready var audio_sfx: AudioStreamPlayer = get_node_or_null("AudioSFX")

# Game state
var state: GameState = GameState.TITLE
var current_day: int = 1
var has_fuse: bool = false
var has_key: bool = false
var power_on: bool = false
var is_crouching: bool = false
var is_hiding: bool = false
var hide_return_pos: Vector3 = PLAYER_SPAWN
var hide_view_pos: Vector3 = Vector3.ZERO
var hide_view_yaw: float = 0.0
var is_muted: bool = false
var respawn_timer: float = 0.0
var subtitle_timer: float = 0.0
var door_intro_spoken: bool = false
var danger_level: float = 0.0
var head_bob_time: float = 0.0

# Audio manifest & cooldowns
var tts_manifest: Dictionary = {}
var tts_cooldowns: Dictionary = {}

# Materials
var mat_wall: StandardMaterial3D
var mat_wall_trim: StandardMaterial3D
var mat_floor: StandardMaterial3D
var mat_ceiling: StandardMaterial3D
var mat_wood_dark: StandardMaterial3D
var mat_wood_warm: StandardMaterial3D
var mat_brass: StandardMaterial3D
var mat_iron: StandardMaterial3D
var mat_fabric: StandardMaterial3D
var mat_lantern_glow: StandardMaterial3D
var mat_fuse_glow: StandardMaterial3D
var mat_key_glow: StandardMaterial3D
var mat_indicator_red: StandardMaterial3D
var mat_indicator_green: StandardMaterial3D
var mat_ghost_robe: StandardMaterial3D
var mat_ghost_skin: StandardMaterial3D
var mat_ghost_eye: StandardMaterial3D

# World & interactive objects
var interactables: Array[Dictionary] = []
var doors: Array[Dictionary] = []
var flickering_lights: Array[Dictionary] = []
var fuse_pickup_node: Node3D = null
var key_pickup_node: Node3D = null
var fuse_box_lamp_mesh: MeshInstance3D = null
var exit_gate_lamp_mesh: MeshInstance3D = null
var exit_gate_pivot: Node3D = null
var active_interactable: Dictionary = {}
var world_time: float = 0.0

# Player
var player_body: CharacterBody3D = null
var head_pivot: Node3D = null
var player_cam: Camera3D = null
var flashlight: SpotLight3D = null
var player_yaw: float = -0.35
var player_pitch: float = 0.0

# Enemy
var enemy_body: CharacterBody3D = null
var enemy_visual: Node3D = null
var enemy_state: EnemyState = EnemyState.PATROL
var patrol_waypoints: Array[Vector3] = []
var waypoint_idx: int = 0
var search_target: Vector3 = ENEMY_SPAWN
var search_timer: float = 0.0
var enemy_stuck_timer: float = 0.0
var enemy_last_pos: Vector3 = ENEMY_SPAWN
var enemy_anim_time: float = 0.0
var enemy_saw_player_prev: bool = false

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
	if world_root == null:
		world_root = Node3D.new()
		world_root.name = "WorldRoot"
		add_child(world_root)
	touch_enabled = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.has_feature("android")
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
	var path: String = "res://audio/tts_manifest.json"
	if not FileAccess.file_exists(path):
		return
	var text: String = FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if json.parse(text) != OK:
		return
	var parsed: Variant = json.data
	if parsed is Array:
		var arr: Array = parsed
		for item in arr:
			if item is Dictionary:
				var d: Dictionary = item
				var line_id: String = str(d.get("id", ""))
				if not line_id.is_empty():
					tts_manifest[line_id] = d

func _play_tts(line_id: String, cooldown_sec: float = 0.0, force: bool = false) -> void:
	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	if not force and cooldown_sec > 0.0:
		var last_t: float = float(tts_cooldowns.get(line_id, -999.0))
		if now_sec - last_t < cooldown_sec:
			return
	tts_cooldowns[line_id] = now_sec
	var entry: Dictionary = {}
	if tts_manifest.has(line_id):
		entry = tts_manifest[line_id] as Dictionary
	var speaker: String = str(entry.get("speaker", ""))
	var text: String = str(entry.get("text", ""))
	var duration: float = float(entry.get("duration", 3.5))
	var filename: String = str(entry.get("file", ""))
	if not text.is_empty() and subtitle_lbl != null and subtitle_panel != null:
		var display: String = text if speaker.is_empty() else "%s: %s" % [speaker, text]
		subtitle_lbl.text = display
		subtitle_panel.visible = true
		subtitle_timer = maxf(duration, 2.2)
	if is_muted or _is_headless() or audio_tts == null or filename.is_empty():
		return
	var audio_path: String = "res://audio/" + filename
	var stream: AudioStream = AL.load_audio_safe(audio_path)
	if stream != null:
		audio_tts.stop()
		audio_tts.stream = stream
		audio_tts.play()

func _init_materials() -> void:
	mat_wall = AL.make_mat(Color(0.32, 0.27, 0.23), 0.94, 0.0)
	mat_wall_trim = AL.make_mat(Color(0.18, 0.14, 0.11), 0.88, 0.05)
	mat_floor = AL.make_mat(Color(0.19, 0.16, 0.14), 0.86, 0.04)
	mat_ceiling = AL.make_mat(Color(0.11, 0.095, 0.088), 0.96, 0.0)
	mat_wood_dark = AL.make_mat(Color(0.21, 0.12, 0.07), 0.78, 0.05)
	mat_wood_warm = AL.make_mat(Color(0.38, 0.22, 0.11), 0.72, 0.04)
	mat_brass = AL.make_mat(Color(0.84, 0.66, 0.24), 0.34, 0.88)
	mat_iron = AL.make_mat(Color(0.17, 0.18, 0.2), 0.52, 0.78)
	mat_fabric = AL.make_mat(Color(0.34, 0.11, 0.13), 0.96, 0.0)
	mat_lantern_glow = AL.make_mat(Color(1.0, 0.72, 0.34), 0.3, 0.0, Color(1.0, 0.62, 0.22), 2.8)
	mat_fuse_glow = AL.make_mat(Color(0.35, 0.92, 1.0), 0.25, 0.2, Color(0.2, 0.82, 1.0), 2.6)
	mat_key_glow = AL.make_mat(Color(1.0, 0.86, 0.28), 0.22, 0.9, Color(1.0, 0.78, 0.16), 2.8)
	mat_indicator_red = AL.make_mat(Color(0.95, 0.18, 0.16), 0.3, 0.0, Color(1.0, 0.15, 0.12), 2.5)
	mat_indicator_green = AL.make_mat(Color(0.18, 0.95, 0.38), 0.3, 0.0, Color(0.16, 1.0, 0.35), 2.8)
	mat_ghost_robe = AL.make_mat(Color(0.08, 0.06, 0.09), 0.95, 0.0)
	mat_ghost_skin = AL.make_mat(Color(0.58, 0.56, 0.55), 0.85, 0.0)
	mat_ghost_eye = AL.make_mat(Color(1.0, 0.12, 0.12), 0.15, 0.0, Color(1.0, 0.1, 0.08), 5.0)

func _init_waypoints() -> void:
	patrol_waypoints = [
		Vector3(0.0, 0.0, -5.5),
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.0, 6.0),
		Vector3(0.0, 0.0, 0.0),
		Vector3(-5.5, 0.0, 0.0),
		Vector3(-8.2, 0.0, 0.0),
		Vector3(-5.5, 0.0, 0.0),
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.2, 0.0, -4.0),
		Vector3(0.0, 0.0, -5.5),
		Vector3(6.0, 0.0, 6.0),
		Vector3(2.2, 0.0, 6.0),
		Vector3(0.0, 0.0, 5.5),
	]

func _build_haveli() -> void:
	# Floor and ceiling slab covering X: [-10, 10], Z: [-10, 10]
	AL.build_static_box(world_root, Vector3(20.6, FLOOR_T, 20.6), Vector3(0.0, -FLOOR_T * 0.5, 0.0), mat_floor, "HaveliFloor")
	AL.build_static_box(world_root, Vector3(20.6, FLOOR_T, 20.6), Vector3(0.0, WALL_H + FLOOR_T * 0.5, 0.0), mat_ceiling, "HaveliCeiling")

	# Exterior walls
	_add_wall_x(-10.0, 10.0, -10.0, "WallNorth")
	_add_wall_x(-10.0, 10.0, 10.0, "WallSouth")
	_add_wall_z(-10.0, 10.0, -10.0, "WallWest")
	_add_wall_z(-10.0, 10.0, 10.0, "WallEast")

	# Bedroom (SW: x=-10..-2, z=2..10) - Doorway on North wall at x=-5.5
	_add_wall_x_with_door(-10.0, -2.0, 2.0, -5.5, "BedroomNorthWall")
	_add_wall_z(2.0, 10.0, -2.0, "BedroomEastWall")
	_build_door(Vector3(-5.5 - DOOR_W * 0.5, 0.0, 2.0), 0.0, "Bedroom Door", true)

	# Store Room (NW: x=-10..-2, z=-10..-2) - Doorway on East wall at z=-6.0
	_add_wall_x(-10.0, -2.0, -2.0, "StoreSouthWall")
	_add_wall_z_with_door(-10.0, -2.0, -2.0, -6.0, "StoreEastWall")
	_build_door(Vector3(-2.0, 0.0, -6.0 - DOOR_W * 0.5), -PI * 0.5, "Store Room Door", false)

	# Archive / Shrine Room (NE: x=2..10, z=-10..2) - Doorway on West wall at z=-4.0, South wall at x=6.0
	_add_wall_z_with_door(-10.0, 2.0, 2.0, -4.0, "ArchiveWestWall")
	_add_wall_x_with_door(2.0, 10.0, 2.0, 6.0, "ArchiveSouthWall")
	_build_door(Vector3(2.0, 0.0, -4.0 - DOOR_W * 0.5), -PI * 0.5, "Shrine Room Door", false)

	# Dining / Sitting Room (SE: x=2..10, z=2..10) - Doorway on West wall at z=6.0
	_add_wall_z_with_door(2.0, 10.0, 2.0, 6.0, "DiningWestWall")

	# Decorative Haveli pillars flanking the main exit hall
	var pillar_coords: Array[Vector3] = [
		Vector3(-1.6, WALL_H * 0.5, -2.0),
		Vector3(1.6, WALL_H * 0.5, -2.0),
		Vector3(-1.6, WALL_H * 0.5, 2.0),
		Vector3(1.6, WALL_H * 0.5, 2.0),
	]
	for p in pillar_coords:
		AL.build_static_cylinder(world_root, 0.22, WALL_H, p, mat_wall_trim, "Pillar")
		AL.build_static_box(world_root, Vector3(0.56, 0.24, 0.56), Vector3(p.x, 0.12, p.z), mat_wall_trim, "PillarBase")

	# Bedroom furniture (bed, side table, hiding almirah)
	AL.build_static_box(world_root, Vector3(1.3, 0.42, 2.1), Vector3(-8.6, 0.21, 8.2), mat_wood_dark, "BedFrame")
	AL.build_static_box(world_root, Vector3(1.18, 0.18, 1.98), Vector3(-8.6, 0.48, 8.2), mat_fabric, "BedMattress")
	AL.build_static_box(world_root, Vector3(0.65, 0.56, 0.65), Vector3(-7.4, 0.28, 9.0), mat_wood_warm, "SideTable")
	_build_wardrobe(Vector3(-3.0, 0.0, 8.8), PI, "Bedroom Almirah")

	# Store room crate + fuse pickup
	AL.build_static_box(world_root, Vector3(1.2, 0.78, 1.0), Vector3(-7.2, 0.39, -7.2), mat_wood_warm, "StoreCrate")
	AL.build_static_box(world_root, Vector3(0.95, 1.2, 0.95), Vector3(-8.8, 0.6, -4.2), mat_wood_dark, "StoreBox2")
	_build_fuse_pickup(Vector3(-7.2, 0.96, -7.2))

	# Archive / Shrine room pedestal + key pickup + hiding almirah
	AL.build_static_cylinder(world_root, 0.48, 0.92, Vector3(7.4, 0.46, -6.5), mat_wall_trim, "ShrinePedestal")
	AL.build_static_box(world_root, Vector3(1.1, 0.14, 1.1), Vector3(7.4, 0.98, -6.5), mat_brass, "ShrineTop")
	_build_key_pickup(Vector3(7.4, 1.24, -6.5))
	_build_wardrobe(Vector3(8.8, 0.0, -1.2), -PI * 0.5, "Shrine Almirah")

	# Dining room table + hiding almirah
	AL.build_static_box(world_root, Vector3(2.4, 0.12, 1.2), Vector3(6.2, 0.78, 6.2), mat_wood_warm, "DiningTableTop")
	AL.build_static_box(world_root, Vector3(0.18, 0.74, 0.9), Vector3(5.2, 0.37, 6.2), mat_wood_dark, "DiningLegL")
	AL.build_static_box(world_root, Vector3(0.18, 0.74, 0.9), Vector3(7.2, 0.37, 6.2), mat_wood_dark, "DiningLegR")
	_build_wardrobe(Vector3(8.8, 0.0, 8.6), -PI * 0.5, "Dining Almirah")

	# Main Exit Gate & Fuse Box
	_build_exit_gate(Vector3(0.0, 0.0, -9.65))
	_build_fuse_box(Vector3(1.52, 1.38, -9.68))

	# Warm moody lanterns (kept low count for GL Compatibility mobile performance)
	_build_lantern(Vector3(-6.0, 2.75, 6.0), Color(1.0, 0.68, 0.32), 2.1, 9.5)
	_build_lantern(Vector3(0.0, 2.85, -7.2), Color(1.0, 0.62, 0.28), 2.4, 11.0)
	_build_lantern(Vector3(-6.4, 2.75, -6.4), Color(0.95, 0.72, 0.42), 2.0, 9.0)
	_build_lantern(Vector3(6.8, 2.75, -5.8), Color(1.0, 0.78, 0.34), 2.3, 10.0)
	_build_lantern(Vector3(6.0, 2.75, 6.0), Color(0.96, 0.64, 0.32), 1.9, 9.5)

func _add_wall_x(x_start: float, x_end: float, z: float, node_name: String) -> void:
	var length: float = x_end - x_start
	var cx: float = (x_start + x_end) * 0.5
	AL.build_static_box(world_root, Vector3(length, WALL_H, WALL_T), Vector3(cx, WALL_H * 0.5, z), mat_wall, node_name)
	AL.build_static_box(world_root, Vector3(length, 0.28, WALL_T + 0.06), Vector3(cx, 0.14, z), mat_wall_trim, node_name + "_Base")

func _add_wall_z(z_start: float, z_end: float, x: float, node_name: String) -> void:
	var length: float = z_end - z_start
	var cz: float = (z_start + z_end) * 0.5
	AL.build_static_box(world_root, Vector3(WALL_T, WALL_H, length), Vector3(x, WALL_H * 0.5, cz), mat_wall, node_name)
	AL.build_static_box(world_root, Vector3(WALL_T + 0.06, 0.28, length), Vector3(x, 0.14, cz), mat_wall_trim, node_name + "_Base")

func _add_wall_x_with_door(x_start: float, x_end: float, z: float, door_cx: float, node_name: String) -> void:
	var left_end: float = door_cx - DOOR_W * 0.5
	var right_start: float = door_cx + DOOR_W * 0.5
	if left_end > x_start + 0.05:
		_add_wall_x(x_start, left_end, z, node_name + "_L")
	if x_end > right_start + 0.05:
		_add_wall_x(right_start, x_end, z, node_name + "_R")
	var lintel_h: float = WALL_H - DOOR_H
	if lintel_h > 0.05:
		AL.build_static_box(world_root, Vector3(DOOR_W + 0.05, lintel_h, WALL_T), Vector3(door_cx, DOOR_H + lintel_h * 0.5, z), mat_wall_trim, node_name + "_Lintel")

func _add_wall_z_with_door(z_start: float, z_end: float, x: float, door_cz: float, node_name: String) -> void:
	var top_end: float = door_cz - DOOR_W * 0.5
	var bot_start: float = door_cz + DOOR_W * 0.5
	if top_end > z_start + 0.05:
		_add_wall_z(z_start, top_end, x, node_name + "_N")
	if z_end > bot_start + 0.05:
		_add_wall_z(bot_start, z_end, x, node_name + "_S")
	var lintel_h: float = WALL_H - DOOR_H
	if lintel_h > 0.05:
		AL.build_static_box(world_root, Vector3(WALL_T, lintel_h, DOOR_W + 0.05), Vector3(x, DOOR_H + lintel_h * 0.5, door_cz), mat_wall_trim, node_name + "_Lintel")

func _build_door(hinge_pos: Vector3, base_yaw: float, label: String, is_intro_door: bool) -> void:
	var pivot := Node3D.new()
	pivot.name = label.replace(" ", "_")
	pivot.position = hinge_pos
	pivot.rotation.y = base_yaw
	world_root.add_child(pivot)

	var slab_w: float = DOOR_W - 0.12
	var slab := AL.build_static_box(pivot, Vector3(slab_w, DOOR_H - 0.08, 0.11), Vector3(slab_w * 0.5 + 0.04, (DOOR_H - 0.08) * 0.5, 0.0), mat_wood_dark, "DoorSlab")
	var knob_mi := MeshInstance3D.new()
	var knob_sphere := SphereMesh.new()
	knob_sphere.radius = 0.06
	knob_sphere.height = 0.12
	knob_mi.mesh = knob_sphere
	knob_mi.material_override = mat_brass
	knob_mi.position = Vector3(slab_w * 0.5 - 0.2, 0.0, 0.1)
	slab.add_child(knob_mi)

	var door_data: Dictionary = {
		"pivot": pivot,
		"base_yaw": base_yaw,
		"target_yaw": base_yaw,
		"open": false,
		"label": label,
		"is_intro": is_intro_door,
	}
	doors.append(door_data)

	interactables.append({
		"node": slab,
		"kind": "door",
		"label": label,
		"radius": 2.45,
		"data": door_data,
	})

func _build_wardrobe(pos: Vector3, yaw: float, label: String) -> void:
	var root := Node3D.new()
	root.name = label.replace(" ", "_")
	root.position = pos
	root.rotation.y = yaw
	world_root.add_child(root)

	AL.build_static_box(root, Vector3(1.45, 2.25, 0.72), Vector3(0.0, 1.125, 0.0), mat_wood_dark, "AlmirahBody")
	AL.build_static_box(root, Vector3(1.56, 0.14, 0.8), Vector3(0.0, 2.28, 0.0), mat_wood_warm, "AlmirahCrown")
	var handle_l := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.04, 0.18, 0.04)
	handle_l.mesh = hm
	handle_l.material_override = mat_brass
	handle_l.position = Vector3(-0.08, 1.18, 0.39)
	root.add_child(handle_l)
	var handle_r := handle_l.duplicate() as MeshInstance3D
	handle_r.position = Vector3(0.08, 1.18, 0.39)
	root.add_child(handle_r)

	var forward_dir: Vector3 = Vector3(sin(yaw), 0.0, cos(yaw))
	var hide_pos: Vector3 = pos + forward_dir * 0.1 + Vector3(0.0, 1.38, 0.0)
	var exit_pos: Vector3 = pos + forward_dir * 1.15

	interactables.append({
		"node": root,
		"kind": "hide",
		"label": label,
		"radius": 2.35,
		"data": {
			"hide_pos": hide_pos,
			"exit_pos": exit_pos,
			"view_yaw": yaw,
		},
	})

func _build_exit_gate(pos: Vector3) -> void:
	var frame := Node3D.new()
	frame.name = "ExitGateFrame"
	frame.position = pos
	world_root.add_child(frame)

	# Side frame pillars + header
	AL.build_static_box(frame, Vector3(0.24, 2.75, 0.32), Vector3(-1.12, 1.375, 0.0), mat_iron, "GatePillarL")
	AL.build_static_box(frame, Vector3(0.24, 2.75, 0.32), Vector3(1.12, 1.375, 0.0), mat_iron, "GatePillarR")
	AL.build_static_box(frame, Vector3(2.48, 0.28, 0.36), Vector3(0.0, 2.74, 0.0), mat_iron, "GateHeader")

	# Indicator lamp above gate
	exit_gate_lamp_mesh = MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.13
	lm.height = 0.26
	exit_gate_lamp_mesh.mesh = lm
	exit_gate_lamp_mesh.material_override = mat_indicator_red
	exit_gate_lamp_mesh.position = Vector3(0.0, 2.98, 0.18)
	frame.add_child(exit_gate_lamp_mesh)

	# Double-bar heavy exit door
	exit_gate_pivot = Node3D.new()
	exit_gate_pivot.position = Vector3(-0.98, 0.0, 0.0)
	frame.add_child(exit_gate_pivot)

	AL.build_static_box(exit_gate_pivot, Vector3(1.96, 2.55, 0.14), Vector3(0.98, 1.275, 0.0), mat_wood_dark, "ExitGatePanel")
	for i in range(3):
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.9, 0.1, 0.18)
		bar.mesh = bm
		bar.material_override = mat_iron
		bar.position = Vector3(0.98, 0.55 + float(i) * 0.72, 0.04)
		exit_gate_pivot.add_child(bar)

	var lock_plate := MeshInstance3D.new()
	var lpm := BoxMesh.new()
	lpm.size = Vector3(0.28, 0.34, 0.2)
	lock_plate.mesh = lpm
	lock_plate.material_override = mat_brass
	lock_plate.position = Vector3(1.62, 1.22, 0.08)
	exit_gate_pivot.add_child(lock_plate)

	interactables.append({
		"node": frame,
		"kind": "exit",
		"label": "Main Exit Gate",
		"radius": 2.65,
		"data": {},
	})

func _build_fuse_box(pos: Vector3) -> void:
	var box_root := Node3D.new()
	box_root.name = "FuseBox"
	box_root.position = pos
	world_root.add_child(box_root)

	AL.build_static_box(box_root, Vector3(0.56, 0.72, 0.24), Vector3.ZERO, mat_iron, "FuseBoxBody")
	fuse_box_lamp_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.075
	sm.height = 0.15
	fuse_box_lamp_mesh.mesh = sm
	fuse_box_lamp_mesh.material_override = mat_indicator_red
	fuse_box_lamp_mesh.position = Vector3(0.0, 0.22, 0.14)
	box_root.add_child(fuse_box_lamp_mesh)

	interactables.append({
		"node": box_root,
		"kind": "fuse_box",
		"label": "Fuse Box",
		"radius": 2.4,
		"data": {},
	})

func _build_fuse_pickup(pos: Vector3) -> void:
	fuse_pickup_node = Node3D.new()
	fuse_pickup_node.name = "FusePickup"
	fuse_pickup_node.position = pos
	world_root.add_child(fuse_pickup_node)

	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.08
	cyl.bottom_radius = 0.08
	cyl.height = 0.34
	body.mesh = cyl
	body.rotation.z = PI * 0.5
	body.material_override = mat_fuse_glow
	fuse_pickup_node.add_child(body)

	var cap_l := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.095
	cm.bottom_radius = 0.095
	cm.height = 0.07
	cap_l.mesh = cm
	cap_l.rotation.z = PI * 0.5
	cap_l.position = Vector3(-0.18, 0.0, 0.0)
	cap_l.material_override = mat_brass
	fuse_pickup_node.add_child(cap_l)

	var cap_r := cap_l.duplicate() as MeshInstance3D
	cap_r.position = Vector3(0.18, 0.0, 0.0)
	fuse_pickup_node.add_child(cap_r)

	interactables.append({
		"node": fuse