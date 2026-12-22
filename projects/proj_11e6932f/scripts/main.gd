extends Node3D

const HAVELI_BUILDER_PATH: String = "res://scripts/haveli_builder.gd"
const TTS_MANIFEST_PATH: String = "res://audio/tts_manifest.json"

const MOUSE_SENSITIVITY: float = 0.0026
const TOUCH_LOOK_SENSITIVITY: float = 0.0042
const MIN_PITCH: float = -1.25
const MAX_PITCH: float = 1.2

const MOVE_SPEED: float = 3.9
const SPRINT_SPEED: float = 6.2
const CROUCH_SPEED: float = 2.1
const GRAVITY: float = 18.0
const HEAD_HEIGHT_STAND: float = 1.62
const HEAD_HEIGHT_CROUCH: float = 0.96
const INTERACT_RANGE: float = 3.4

const SPIRIT_BASE_SPEED: float = 2.35
const SPIRIT_CHASE_MULTIPLIER: float = 1.22
const SPIRIT_CATCH_DISTANCE: float = 1.38
const SPIRIT_DETECT_RANGE_LANTERN: float = 11.5
const SPIRIT_DETECT_RANGE_DARK: float = 6.0
const SPIRIT_DETECT_RANGE_CROUCH: float = 4.2
const SPIRIT_LOSE_RANGE: float = 15.0

var _haveli_root: Node3D = null
var _player: CharacterBody3D = null
var _head: Node3D = null
var _camera: Camera3D = null
var _lantern: OmniLight3D = null
var _lantern_fill: OmniLight3D = null

var _spirit: Node3D = null
var _spirit_light: OmniLight3D = null
var _spirit_waypoints: Array[Vector3] = []
var _spirit_wp_idx: int = 0
var _spirit_state: String = "patrol"
var _spirit_bob_t: float = 0.0
var _spirit_speed: float = SPIRIT_BASE_SPEED
var _spirit_spawn_pos: Vector3 = Vector3(10.0, 0.2, -10.0)

var _spawn_pos: Vector3 = Vector3(0.0, 0.2, 6.0)
var _yaw: float = 0.0
var _pitch: float = 0.0
var _head_bob_t: float = 0.0
var _flicker_t: float = 0.0

var _game_started: bool = false
var _game_over: bool = false
var _is_crouching: bool = false
var _is_hiding: bool = false
var _lantern_on: bool = true
var _lantern_before_hide: bool = true
var _hiding_spot: Node3D = null
var _pre_hide_pos: Vector3 = Vector3.ZERO

var _keys_in_world: int = 0
var _keys_found: int = 0
var _relics_required: int = 0
var _relics_found: int = 0
var _clues_in_world: int = 0
var _clues_found: int = 0
var _collected_items: Dictionary = {}
var _current_target: Node3D = null

var _use_touch: bool = false
var _look_touch_id: int = -1
var _held_dirs: Dictionary = {}

var _toast_timer: float = 0.0
var _ambient_voice_timer: float = 12.0
var _last_voice_time: float = -99.0

var _tts_entries: Array = []
var _voice_player: AudioStreamPlayer = null
var _ambient_player: AudioStreamPlayer = null

var _ui_layer: CanvasLayer = null
var _danger_rect: ColorRect = null
var _crosshair: ColorRect = null
var _objective_label: Label = null
var _status_label: Label = null
var _prompt_label: Label = null
var _toast_label: Label = null
var _touch_root: Control = null
var _start_overlay: Control = null
var _end_overlay: Control = null
var _end_title_label: Label = null
var _end_body_label: Label = null

func _ready() -> void:
	randomize()
	_use_touch = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	_setup_audio()
	_setup_environment()
	_build_haveli()
	_build_player()
	_collect_spirit_waypoints()
	_build_spirit()
	_load_tts_manifest()
	_build_ui()
	_scan_and_reset_interactables()
	_update_objective_text()
	_capture_mouse(false)

func _setup_audio() -> void:
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoicePlayer"
	_voice_player.volume_db = 0.0
	add_child(_voice_player)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "AmbientPlayer"
	_ambient_player.volume_db = -8.0
	add_child(_ambient_player)

func _setup_environment() -> void:
	var existing_env: Node = find_child("WorldEnvironment", true, false)
	if existing_env == null:
		var we: WorldEnvironment = WorldEnvironment.new()
		we.name = "WorldEnvironment"
		var env: Environment = Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.02, 0.025, 0.045, 1.0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.11, 0.13, 0.2, 1.0)
		env.ambient_light_energy = 0.35
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.fog_enabled = true
		env.fog_light_color = Color(0.04, 0.045, 0.075, 1.0)
		env.fog_density = 0.045
		env.fog_sky_affect = 0.8
		we.environment = env
		add_child(we)

	var existing_moon: Node = find_child("MoonLight", true, false)
	if existing_moon == null:
		var moon: DirectionalLight3D = DirectionalLight3D.new()
		moon.name = "MoonLight"
		moon.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
		moon.light_color = Color(0.55, 0.65, 0.92, 1.0)
		moon.light_energy = 0.42
		moon.shadow_enabled = true
		add_child(moon)

func _build_haveli() -> void:
	_haveli_root = Node3D.new()
	_haveli_root.name = "HaveliRoot"
	add_child(_haveli_root)

	var built: bool = false
	if ResourceLoader.exists(HAVELI_BUILDER_PATH):
		var res: Resource = load(HAVELI_BUILDER_PATH)
		if res is GDScript:
			var builder_script: GDScript = res as GDScript
			var instance: Variant = builder_script.new()
			if instance is Node:
				var builder_node: Node = instance as Node
				_haveli_root.add_child(builder_node)
				built = _invoke_builder_method(builder_node, ["build_haveli", "build", "generate"])
				if not built and builder_node.get_child_count() > 0:
					built = true
			elif instance is RefCounted:
				var builder_ref: RefCounted = instance as RefCounted
				built = _invoke_builder_method_with_parent(builder_ref, ["build_haveli", "build", "generate"], _haveli_root)

	if not built and _haveli_root.get_child_count() == 0:
		_build_fallback_courtyard()

	var spawn_marker: Node = _haveli_root.find_child("PlayerSpawn", true, false)
	if spawn_marker == null:
		spawn_marker = _haveli_root.find_child("SpawnPoint", true, false)
	if spawn_marker is Node3D:
		_spawn_pos = (spawn_marker as Node3D).global_position + Vector3(0.0, 0.15, 0.0)

func _invoke_builder_method(obj: Object, method_names: Array[String]) -> bool:
	for method_name in method_names:
		if not obj.has_method(method_name):
			continue
		var arg_count: int = _get_method_arg_count(obj, method_name)
		if arg_count == 0:
			obj.call(method_name)
			return true
		elif arg_count == 1:
			obj.call(method_name, _haveli_root)
			return true
	return false

func _invoke_builder_method_with_parent(obj: Object, method_names: Array[String], parent_node: Node3D) -> bool:
	for method_name in method_names:
		if not obj.has_method(method_name):
			continue
		var arg_count: int = _get_method_arg_count(obj, method_name)
		if arg_count == 1:
			obj.call(method_name, parent_node)
			return true
		elif arg_count == 0:
			var result: Variant = obj.call(method_name)
			if result is Node:
				parent_node.add_child(result as Node)
			return true
	return false

func _get_method_arg_count(obj: Object, method_name: String) -> int:
	for info in obj.get_method_list():
		if info.get("name", "") == method_name:
			var args: Variant = info.get("args", [])
			if args is Array:
				return (args as Array).size()
	return 0

func _build_fallback_courtyard() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.name = "FallbackFloor"
	var floor_col: CollisionShape3D = CollisionShape3D.new()
	var floor_box: BoxShape3D = BoxShape3D.new()
	floor_box.size = Vector3(32.0, 0.5, 32.0)
	floor_col.shape = floor_box
	floor_body.position = Vector3(0.0, -0.25, 0.0)
	floor_body.add_child(floor_col)

	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(32.0, 0.5, 32.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.14, 0.13, 1.0)
	mat.roughness = 0.92
	mesh.material = mat
	floor_mesh.mesh = mesh
	floor_body.add_child(floor_mesh)
	_haveli_root.add_child(floor_body)

	var wall_mat: StandardMaterial3D = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.22, 0.17, 0.14, 1.0)
	wall_mat.roughness = 0.95
	var wall_defs: Array[Dictionary] = [
		{"pos": Vector3(0.0, 2.5, -16.0), "size": Vector3(32.0, 5.0, 0.8)},
		{"pos": Vector3(0.0, 2.5, 16.0), "size": Vector3(32.0, 5.0, 0.8)},
		{"pos": Vector3(-16.0, 2.5, 0.0), "size": Vector3(0.8, 5.0, 32.0)},
		{"pos": Vector3(16.0, 2.5, 0.0), "size": Vector3(0.8, 5.0, 32.0)}
	]
	for i in range(wall_defs.size()):
		var def: Dictionary = wall_defs[i]
		var w_body: StaticBody3D = StaticBody3D.new()
		w_body.name = "FallbackWall_%d" % i
		w_body.position = def["pos"]
		var w_col: CollisionShape3D = CollisionShape3D.new()
		var w_shape: BoxShape3D = BoxShape3D.new()
		w_shape.size = def["size"]
		w_col.shape = w_shape
		w_body.add_child(w_col)
		var w_mesh_inst: MeshInstance3D = MeshInstance3D.new()
		var w_mesh: BoxMesh = BoxMesh.new()
		w_mesh.size = def["size"]
		w_mesh.material = wall_mat
		w_mesh_inst.mesh = w_mesh
		w_body.add_child(w_mesh_inst)
		_haveli_root.add_child(w_body)

func _build_player() -> void:
	_player = CharacterBody3D.new()
	_player.name = "Player"
	_player.position = _spawn_pos
	_player.collision_layer = 2
	_player.collision_mask = 1

	var col: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.65
	col.shape = capsule
	col.position = Vector3(0.0, 0.85, 0.0)
	_player.add_child(col)

	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, HEAD_HEIGHT_STAND, 0.0)
	_player.add_child(_head)

	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.fov = 72.0
	_camera.near = 0.08
	_camera.far = 110.0
	_camera.current = true
	_head.add_child(_camera)

	_lantern = OmniLight3D.new()
	_lantern.name = "Lantern"
	_lantern.position = Vector3(0.28, -0.22, -0.45)
	_lantern.light_color = Color(1.0, 0.72, 0.36, 1.0)
	_lantern.light_energy = 3.2
	_lantern.omni_range = 14.0
	_lantern.omni_attenuation = 1.45
	_lantern.shadow_enabled = true
	_head.add_child(_lantern)

	_lantern_fill = OmniLight3D.new()
	_lantern_fill.name = "LanternFill"
	_lantern_fill.position = Vector3(0.0, 0.05, 0.1)
	_lantern_fill.light_color = Color(1.0, 0.68, 0.38, 1.0)
	_lantern_fill.light_energy = 0.85
	_lantern_fill.omni_range = 6.5
	_lantern_fill.omni_attenuation = 1.8
	_head.add_child(_lantern_fill)

	add_child(_player)

func _collect_spirit_waypoints() -> void:
	_spirit_waypoints.clear()
	for node in _haveli_root.find_children("*", "", true, false):
		if not (node is Node3D):
			continue
		var lower_name: String = node.name.to_lower()
		if lower_name.find("patrol") >= 0 or lower_name.find("waypoint") >= 0 or lower_name.find("spiritspawn") >= 0 or lower_name.find("spirit_spawn") >= 0:
			var pt: Vector3 = (node as Node3D).global_position
			pt.y = maxf(pt.y, 0.25)
			_spirit_waypoints.append(pt)
			if lower_name.find("spawn") >= 0:
				_spirit_spawn_pos = pt

	if _spirit_waypoints.is_empty():
		_spirit_waypoints = [
			Vector3(9.5, 0.25, -9.5),
			Vector3(-9.5, 0.25, -9.5),
			Vector3(-9.5, 0.25, 3.5),
			Vector3(9.5, 0.25, 3.5),
			Vector3(0.0, 0.25, -4.0)
		]
		_spirit_spawn_pos = _spirit_waypoints[0]

func _build_spirit() -> void:
	_spirit = Node3D.new()
	_spirit.name = "HaveliSpirit"
	_spirit.position = _spirit_spawn_pos

	var robe_mat: StandardMaterial3D = StandardMaterial3D.new()
	robe_mat.albedo_color = Color(0.72, 0.84, 0.96, 0.42)
	robe_mat.emission_enabled = true
	robe_mat.emission = Color(0.32, 0.62, 0.88, 1.0)
	robe_mat.emission_energy_multiplier = 1.4
	robe_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	robe_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var body_mesh: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.34
	cap.height = 1.45
	cap.material = robe_mat
	body_mesh.mesh = cap
	body_mesh.position = Vector3(0.0, 1.05, 0.0)
	_spirit.add_child(body_mesh)

	var head_mesh: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.24
	sph.height = 0.48
	sph.material = robe_mat
	head_mesh.mesh = sph
	head_mesh.position = Vector3(0.0, 1.98, 0.0)
	_spirit.add_child(head_mesh)

	var eye_mat: StandardMaterial3D = StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1.0, 0.25, 0.22, 1.0)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.2, 0.16, 1.0)
	eye_mat.emission_energy_multiplier = 3.2
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for side in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var eye_sph: SphereMesh = SphereMesh.new()
		eye_sph.radius = 0.04
		eye_sph.height = 0.08
		eye_sph.material = eye_mat
		eye.mesh = eye_sph
		eye.position = Vector3(0.085 * side, 2.0, -0.2)
		_spirit.add_child(eye)

	_spirit_light = OmniLight3D.new()
	_spirit_light.light_color = Color(0.45, 0.72, 1.0, 1.0)
	_spirit_light.light_energy = 1.8
	_spirit_light.omni_range = 7.5
	_spirit_light.position = Vector3(0.0, 1.6, 0.0)
	_spirit.add_child(_spirit_light)

	add_child(_spirit)

func _load_tts_manifest() -> void:
	_tts_entries.clear()
	if not FileAccess.file_exists(TTS_MANIFEST_PATH):
		return
	var file: FileAccess = FileAccess.open(TTS_MANIFEST_PATH, FileAccess.READ)
	if file == null:
		return
	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if parsed is Array:
		_tts_entries = parsed as Array
	elif parsed is Dictionary:
		var dict: Dictionary = parsed as Dictionary
		var found_list: bool = false
		for key in ["entries", "lines", "clips", "items", "voices", "audio"]:
			if dict.has(key) and dict[key] is Array:
				_tts_entries = dict[key] as Array
				found_list = true
				break
		if not found_list:
			for k in dict.keys():
				var val: Variant = dict[k]
				if val is Dictionary:
					var entry_copy: Dictionary = (val as Dictionary).duplicate()
					if not entry_copy.has("id"):
						entry_copy["id"] = str(k)
					_tts_entries.append(entry_copy)
				elif val is String:
					_tts_entries.append({"id": str(k), "file": str(val)})

func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "GameUI"
	add_child(_ui_layer)

	_danger_rect = ColorRect.new()
	_danger_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_danger_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_danger_rect.color = Color(0.55, 0.04, 0.05, 0.0)
	_ui_layer.add_child(_danger_rect)

	_crosshair = ColorRect.new()
	_crosshair.size = Vector2(5, 5)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.position = Vector2(-2.5, -2.5)
	_crosshair.color = Color(1.0, 0.92, 0.78, 0.75)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_crosshair)

	_objective_label = Label.new()
	_objective_label.position = Vector2(22, 18)
	_objective_label.size = Vector2(560, 64)
	_objective_label.add_theme_font_size_override("font_size", 20)
	_objective_label.add_theme_color_override("font_color", Color(0.96, 0.89, 0.76, 1.0))
	_objective_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_objective_label.add_theme_constant_override("shadow_offset_x", 2)
	_objective_label.add_theme_constant_override("shadow_offset_y", 2)
	_ui_layer.add_child(_objective_label)

	_status_label = Label.new()
	_status_label.position = Vector2(22, 74)
	_status_label.size = Vector2(520, 32)
	_status_label.add_theme_font_size_override("font_size", 15)
	_status_label.add_theme_color_override("font_color", Color(0.76, 0.82, 0.9, 0.9))
	_status_label.text = "WASD Move | Shift Sprint | C Crouch | F Lantern | E Interact"
	_ui_layer.add_child(_status_label)

	_prompt_label = Label.new()
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.offset_left = -260
	_prompt_label.offset_right = 260
	_prompt_label.offset_top = -132
	_prompt_label.offset_bottom = -94
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 22)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.65, 1.0))
	_prompt_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_prompt_label.add_theme_constant_override("shadow_offset_x", 2)
	_prompt_label.add_theme_constant_override("shadow_offset_y", 2)
	_ui_layer.add_child(_prompt_label)

	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_label.offset_left = -360
	_toast_label.offset_right = 360
	_toast_label.offset_top = -84
	_toast_label.offset_bottom = -28
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.add_theme_font_size_override("font_size", 18)
	_toast_label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.82, 0.96))
	_toast_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_toast_label.add_theme_constant_override("shadow_offset_x", 1)
	_toast_label.add_theme_constant_override("shadow_offset_y", 1)
	_ui_layer.add_child(_toast_label)

	_build_touch_controls()
	_build_start_overlay()
	_build_end_overlay()

func _build_touch_controls() -> void:
	_touch_root = Control.new()
	_touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_root.visible = _use_touch
	_ui_layer.add_child(_touch_root)

	if not _use_touch:
		return

	var fwd_btn: Button = _make_touch_button("W", Vector2(96, -210), Vector2(68, 60))
	fwd_btn.button_down.connect(_on_dir_button_down.bind("forward"))
	fwd_btn.button_up.connect(_on_dir_button_up.bind("forward"))
	_touch_root.add_child(fwd_btn)

	var back_btn: Button = _make_touch_button("S", Vector2(96, -82), Vector2(68, 60))
	back_btn.button_down.connect(_on_dir_button_down.bind("back"))
	back_btn.button_up.connect(_on_dir_button_up.bind("back"))
	_touch_root.add_child(back_btn)

	var left_btn: Button = _make_touch_button("A", Vector2(22, -146), Vector2(68, 60))
	left_btn.button_down.connect(_on_dir_button_down.bind("left"))
	left_btn.button_up.connect(_on_dir_button_up.bind("left"))
	_touch_root.add_child(left_btn)

	var right_btn: Button = _make_touch_button("D", Vector2(170, -146), Vector2(68, 60))
	right_btn.button_down.connect(_on_dir_button_down.bind("right"))
	right_btn.button_up.connect(_on_dir_button_up.bind("right"))
	_touch_root.add_child(right_btn)

	var use_btn: Button = _make_touch_button("USE", Vector2(-120, -168), Vector2(96, 62), true)
	use_btn.pressed.connect(_trigger_interact)
	_touch_root.add_child(use_btn)

	var light_btn: Button = _make_touch_button("LAMP", Vector2(-120, -94), Vector2(96, 56), true)
	light_btn.pressed.connect(_toggle_lantern)
	_touch_root.add_child(light_btn)

	var crouch_btn: Button = _make_touch_button("DUCK", Vector2(-228, -94), Vector2(96, 56), true)
	crouch_btn.pressed.connect(_toggle_crouch)
	_touch_root.add_child(crouch_btn)

func _make_touch_button(label_text: String, offset: Vector2, btn_size: Vector2, right_anchored: bool = false) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.size = btn_size
	if right_anchored:
		btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	else:
		btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	btn.position = offset
	btn.modulate = Color(1.0, 0.92, 0.78, 0.78)
	return btn

func _on_dir_button_down(dir: String) -> void:
	_held_dirs[dir] = true

func _on_dir_button_up(dir: String) -> void:
	_held_dirs.erase(dir)

func _build_start_overlay() -> void:
	_start_overlay = Control.new()
	_start_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(_start_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.84)
	_start_overlay.add_child(dim)

	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -280
	box.offset_right = 280
	box.offset_top = -135
	box.offset_bottom = 135
	box.add_theme_constant_override("separation", 18)
	_start_overlay.add_child(box)

	var title: Label = Label.new()
	title.text = "WHISPERS OF THE HAVELI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.98, 0.82, 0.56, 1.0))
	box.add_child(title)

	var desc: Label = Label.new()
	desc.text = "Gather the keys and cursed relics before dawn.\nHide inside almirahs when the spirit hunts."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 18)
	desc.add_theme_color_override("font_color", Color(0.86, 0.84, 0.8, 0.92))
	box.add_child(desc)

	var start_btn: Button = Button.new()
	start_btn.text = "ENTER THE HAVELI"
	start_btn.custom_minimum_size = Vector2(240, 52)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.pressed.connect(_on_start_pressed)
	box.add_child(start_btn)

func _build_end_overlay() -> void:
	_end_overlay = Control.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	_ui_layer.add_child(_end_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.015, 0.02, 0.88)
	_end_overlay.add_child(dim)

	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -280
	box.offset_right = 280
	box.offset_top = -130
	box.offset_bottom = 130
	box.add_theme_constant_override("separation", 18)
	_end_overlay.add_child(box)

	_end_title_label = Label.new()
	_end_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title_label.add_theme_font_size_override("font_size", 36)
	_end_title_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.56, 1.0))
	box.add_child(_end_title_label)

	_end_body_label = Label.new()
	_end_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_body_label.add_theme_font_size_override("font_size", 18)
	_end_body_label.add_theme_color_override("font_color", Color(0.9, 0.87, 0.84, 0.94))
	box.add_child(_end_body_label)

	var restart_btn: Button = Button.new()
	restart_btn.text = "PLAY AGAIN"
	restart_btn.custom_minimum_size = Vector2(220, 50)
	restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart_btn.pressed.connect(_on_restart_pressed)
	box.add_child(restart_btn)

func _on_start_pressed() -> void:
	_game_started = true
	_game_over = false
	if _start_overlay != null:
		_start_overlay.visible = false
	if _end_overlay != null:
		_end_overlay.visible = false
	_capture_mouse(not _use_touch)
	_show_toast("Find the keys and relics to unlock the main gate.", 4.2)
	_play_voice_by_hint("intro")

func _on_restart_pressed() -> void:
	_reset_game_state()
	_game_started = true
	_game_over = false
	if _end_overlay != null:
		_end_overlay.visible = false
	_capture_mouse(not _use_touch)
	_show_toast("The night begins anew...", 3.5)
	_play_voice_by_hint("intro")

func _reset_game_state() -> void:
	_is_crouching = false
	_is_hiding = false
	_hiding_spot = null
	_lantern_on = true
	_lantern_before_hide = true
	_yaw = 0.0
	_pitch = 0.0
	_held_dirs.clear()
	_current_target = null
	_spirit_state = "patrol"
	_spirit_wp_idx = 0
	_ambient_voice_timer = 14.0

	if _player != null:
		_player.global_position = _spawn_pos
		_player.velocity = Vector3.ZERO
		_player.rotation = Vector3.ZERO
	if _head != null:
		_head.position.y = HEAD_HEIGHT_STAND
		_head.rotation = Vector3.ZERO
	if _lantern != null:
		_lantern.visible = true
	if _lantern_fill != null:
		_lantern_fill.visible = true
	if _spirit != null:
		_spirit.global_position = _spirit_spawn_pos
	if _danger_rect != null:
		_danger_rect.color.a = 0.0

	_scan_and_reset_interactables()
	_update_objective_text()

func _end_game(escaped: bool, reason: String) -> void:
	_game_over = true
	_game_started = false
	_capture_mouse(false)
	if _prompt_label != null:
		_prompt_label.text = ""
	if _end_title_label != null:
		_end_title_label.text = "ESCAPED" if escaped else "CLAIMED BY THE DARK"
		_end_title_label.add_theme_color_override("font_color", Color(0.65, 0.96, 0.68, 1.0) if escaped else Color(1.0, 0.36, 0.32, 1.0))
	if _end_body_label != null:
		_end_body_label.text = reason
	if _end_overlay != null:
		_end_overlay.visible = true

func _scan_and_reset_interactables() -> void:
	_collected_items.clear()
	_keys_in_world = 0
	_keys_found = 0
	_relics_required = 0
	_relics_found = 0
	_clues_in_world = 0
	_clues_found = 0

	var root_to_scan: Node = _haveli_root if _haveli_root != null else self
	for node in root_to_scan.find_children("*", "", true, false):
		if not (node is Node3D):
			continue
		var n3: Node3D = node as Node3D
		if not _is_interactable_node(n3):
			continue
		n3.visible = true
		var col_shape: Node = n3.find_child("*", true, false)
		if col_shape is CollisionShape3D:
			(col_shape as CollisionShape3D).disabled = false
		var kind: String = _get_interactable_kind(n3)
		if kind.find("key") >= 0:
			_keys_in_world += 1
		elif kind.find("relic") >= 0 or kind.find("idol") >= 0 or kind.find("talisman") >= 0:
			_relics_required += 1
		elif kind.find("clue") >= 0 or kind.find("note") >= 0 or kind.find("diary") >= 0 or kind.find("scroll") >= 0:
			_clues_in_world += 1

func _capture_mouse(captured: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if not _game_started or _game_over:
		if event is InputEventKey:
			var ke: InputEventKey = event as InputEventKey
			if ke.pressed and not ke.echo and (ke.keycode == KEY_ENTER or ke.keycode == KEY_SPACE):
				if _start_overlay != null and _start_overlay.visible:
					_on_start_pressed()
				elif _end_overlay != null and _end_overlay.visible:
					_on_restart_pressed()
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_apply_look_delta(mm.relative, MOUSE_SENSITIVITY)
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if not _use_touch and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				_capture_mouse(true)
			else:
				_trigger_interact()
		return

	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and _look_touch_id == -1 and st.position.x > get_viewport().get_visible_rect().size.x * 0.35:
			_look_touch_id = st.index
		elif not st.pressed and st.index == _look_touch_id:
			_look_touch_id = -1
		return

	if event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _look_touch_id:
			_apply_look_delta(sd.relative, TOUCH_LOOK_SENSITIVITY)
		return

	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if not key_ev.pressed or key_ev.echo:
			return
		match key_ev.keycode:
			KEY_E, KEY_SPACE:
				_trigger_interact()
			KEY_F:
				_toggle_lantern()
			KEY_C, KEY_CTRL:
				_toggle_crouch()
			KEY_ESCAPE:
				if _is_hiding:
					_exit_hiding()
				elif not _use_touch:
					if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
						_capture_mouse(false)
					else:
						_capture_mouse(true)

func _apply_look_delta(rel: Vector2, sensitivity: float) -> void:
	_yaw -= rel.x * sensitivity
	_pitch = clampf(_pitch - rel.y * sensitivity, MIN_PITCH, MAX_PITCH)
	if _player != null:
		_player.rotation.y = _yaw
	if _head != null:
		_head.rotation.x = _pitch

func _toggle_crouch() -> void:
	if _is_hiding:
		return
	_is_crouching = not _is_crouching

func _toggle_lantern() -> void:
	_lantern_on = not _lantern_on
	if _lantern != null:
		_lantern.visible = _lantern_on
	if _lantern_fill != null:
		_lantern_fill.visible = _lantern_on
	_show_toast("Lantern lit." if _lantern_on else "Lantern extinguished.")

func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	_update_lantern_flicker(delta)
	_update_toast(delta)

	if not _game_started or _game_over or _player == null:
		return

	_update_player_movement(delta)
	_update_interaction_target()
	_update_spirit(delta)
	_update_ambient_voice(delta)

func _update_lantern_flicker(delta: float) -> void:
	if not _lantern_on or _lantern == null:
		return
	_flicker_t += delta
	var wave: float = sin(_flicker_t * 6.7) * 0.14 + sin(_flicker_t * 17.3) * 0.08
	_lantern.light_energy = 3.2 + wave
	if _lantern_fill != null:
		_lantern_fill.light_energy = 0.85 + wave * 0.28

func _update_toast(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.text = ""

func _show_toast(message: String, duration: float = 3.2) -> void:
	if _toast_label