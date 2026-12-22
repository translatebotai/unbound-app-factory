extends Node3D

const MOVE_SPEED: float = 4.2
const SPRINT_SPEED: float = 6.6
const CROUCH_SPEED: float = 2.2
const GRAVITY: float = 18.0
const HEAD_HEIGHT_STAND: float = 1.62
const HEAD_HEIGHT_CROUCH: float = 0.98
const INTERACT_RANGE: float = 3.2
const MOUSE_SENSITIVITY: float = 0.0026
const TOUCH_LOOK_SENSITIVITY: float = 0.0052
const MIN_PITCH: float = -1.25
const MAX_PITCH: float = 1.25
const AMBIENT_VOICE_MIN: float = 16.0
const AMBIENT_VOICE_MAX: float = 30.0

const HAVELI_BUILDER_PATH: String = "res://scripts/haveli_builder.gd"
const TTS_MANIFEST_PATH: String = "res://audio/tts_manifest.json"

var _world_root: Node3D
var _haveli_builder: Node
var _player: CharacterBody3D
var _player_collider: CollisionShape3D
var _head: Node3D
var _camera: Camera3D
var _lantern: OmniLight3D
var _lantern_fill: OmniLight3D
var _voice_player: AudioStreamPlayer

var _hud_layer: CanvasLayer
var _objective_label: Label
var _prompt_label: Label
var _toast_label: Label
var _crosshair: ColorRect
var _hide_overlay: Control
var _start_overlay: Control
var _end_overlay: Control
var _end_title_label: Label
var _end_body_label: Label
var _touch_controls: Control

var _game_started: bool = false
var _game_over: bool = false
var _is_hiding: bool = false
var _is_crouching: bool = false
var _lantern_on: bool = true
var _gate_unlocked: bool = false
var _use_touch: bool = false

var _yaw: float = 0.0
var _pitch: float = 0.0
var _head_bob_t: float = 0.0
var _flicker_t: float = 0.0
var _toast_timer: float = 0.0
var _voice_timer: float = 8.0
var _ambient_voice_index: int = 0

var _held_dirs: Dictionary = {}
var _look_touch_id: int = -1
var _current_target: Node3D
var _pre_hide_transform: Transform3D = Transform3D.IDENTITY
var _spawn_position: Vector3 = Vector3(0.0, 0.2, 8.0)
var _spawn_yaw: float = 0.0

var _collected_items: Dictionary = {}
var _read_clues: Dictionary = {}
var _keys_found: int = 0
var _keys_in_world: int = 0
var _relics_found: int = 0
var _relics_required: int = 0
var _clues_found: int = 0
var _clues_in_world: int = 0

var _voice_lines: Array[Dictionary] = []

func _ready() -> void:
	randomize()
	_use_touch = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	_build_world()
	_build_player()
	_build_audio()
	_build_ui()
	_reset_run_state(false)
	_update_objective_text()
	_capture_mouse(false)

func _build_world() -> void:
	_world_root = Node3D.new()
	_world_root.name = "WorldRoot"
	add_child(_world_root)

	if ResourceLoader.exists(HAVELI_BUILDER_PATH):
		var builder_script: Resource = load(HAVELI_BUILDER_PATH)
		if builder_script is GDScript:
			var instance: Object = (builder_script as GDScript).new()
			if instance is Node:
				_haveli_builder = instance as Node
				_haveli_builder.name = "HaveliBuilder"
				_world_root.add_child(_haveli_builder)
				_invoke_haveli_builder(_haveli_builder)
			elif instance != null:
				_invoke_haveli_builder(instance)

	_ensure_world_environment()
	_ensure_fallback_floor_if_empty()
	_detect_spawn_transform()

func _invoke_haveli_builder(builder: Object) -> void:
	var candidate_methods: Array[String] = ["build_haveli", "build", "generate", "build_world"]
	for method_name in candidate_methods:
		var arg_count: int = _get_method_arg_count(builder, method_name)
		if arg_count == 0:
			var result: Variant = builder.call(method_name)
			_apply_builder_result(result)
			return
		elif arg_count == 1:
			var result: Variant = builder.call(method_name, _world_root)
			_apply_builder_result(result)
			return
		elif arg_count == 2:
			var result: Variant = builder.call(method_name, _world_root, self)
			_apply_builder_result(result)
			return

func _apply_builder_result(result: Variant) -> void:
	if typeof(result) == TYPE_DICTIONARY:
		var dict: Dictionary = result as Dictionary
		if dict.has("spawn_position") and dict["spawn_position"] is Vector3:
			_spawn_position = dict["spawn_position"] as Vector3
		elif dict.has("player_spawn") and dict["player_spawn"] is Vector3:
			_spawn_position = dict["player_spawn"] as Vector3
		if dict.has("spawn_yaw") and (dict["spawn_yaw"] is float or dict["spawn_yaw"] is int):
			_spawn_yaw = float(dict["spawn_yaw"])

func _ensure_world_environment() -> void:
	var has_env: bool = false
	var has_sun: bool = false
	for node in _world_root.find_children("*", "", true, false):
		if node is WorldEnvironment:
			has_env = true
		elif node is DirectionalLight3D:
			has_sun = true

	if not has_env:
		var world_env: WorldEnvironment = WorldEnvironment.new()
		world_env.name = "WorldEnvironment"
		var env: Environment = Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.03, 0.035, 0.055)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.14, 0.16, 0.24)
		env.ambient_light_energy = 0.45
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.fog_enabled = true
		env.fog_light_color = Color(0.06, 0.065, 0.09)
		env.fog_density = 0.028
		world_env.environment = env
		_world_root.add_child(world_env)

	if not has_sun:
		var moon: DirectionalLight3D = DirectionalLight3D.new()
		moon.name = "MoonLight"
		moon.light_color = Color(0.62, 0.72, 0.95)
		moon.light_energy = 0.32
		moon.shadow_enabled = true
		moon.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
		_world_root.add_child(moon)

func _ensure_fallback_floor_if_empty() -> void:
	var has_collider: bool = false
	for node in _world_root.find_children("*", "CollisionShape3D", true, false):
		has_collider = true
		break

	if has_collider:
		return

	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.name = "FallbackFloor"
	var floor_col: CollisionShape3D = CollisionShape3D.new()
	var box_shape: BoxShape3D = BoxShape3D.new()
	box_shape.size = Vector3(40.0, 0.4, 40.0)
	floor_col.shape = box_shape
	floor_col.position = Vector3(0.0, -0.2, 0.0)
	floor_body.add_child(floor_col)

	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = Vector3(40.0, 0.4, 40.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.14, 0.12)
	mat.roughness = 0.92
	box_mesh.material = mat
	floor_mesh.mesh = box_mesh
	floor_mesh.position = Vector3(0.0, -0.2, 0.0)
	floor_body.add_child(floor_mesh)
	_world_root.add_child(floor_body)

func _detect_spawn_transform() -> void:
	var spawn_nodes: Array[Node] = get_tree().get_nodes_in_group("player_spawn")
	if not spawn_nodes.is_empty() and spawn_nodes[0] is Node3D:
		var sn: Node3D = spawn_nodes[0] as Node3D
		_spawn_position = sn.global_position
		_spawn_yaw = sn.global_rotation.y
		return

	var named_spawn: Node = _world_root.find_child("PlayerSpawn", true, false)
	if named_spawn is Node3D:
		var nsn: Node3D = named_spawn as Node3D
		_spawn_position = nsn.global_position
		_spawn_yaw = nsn.global_rotation.y
		return

	if _haveli_builder != null:
		if "spawn_position" in _haveli_builder:
			var sp: Variant = _haveli_builder.get("spawn_position")
			if sp is Vector3:
				_spawn_position = sp as Vector3
		elif "player_spawn" in _haveli_builder:
			var ps: Variant = _haveli_builder.get("player_spawn")
			if ps is Vector3:
				_spawn_position = ps as Vector3
		if "spawn_yaw" in _haveli_builder:
			var sy: Variant = _haveli_builder.get("spawn_yaw")
			if sy is float or sy is int:
				_spawn_yaw = float(sy)

func _build_player() -> void:
	_player = CharacterBody3D.new()
	_player.name = "Player"
	_player.floor_snap_length = 0.25
	add_child(_player)

	_player_collider = CollisionShape3D.new()
	_player_collider.name = "Collider"
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.65
	_player_collider.shape = cap
	_player_collider.position = Vector3(0.0, 0.85, 0.0)
	_player.add_child(_player_collider)

	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, HEAD_HEIGHT_STAND, 0.0)
	_player.add_child(_head)

	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.current = true
	_camera.fov = 72.0
	_camera.near = 0.05
	_camera.far = 120.0
	_head.add_child(_camera)

	_lantern = OmniLight3D.new()
	_lantern.name = "Lantern"
	_lantern.light_color = Color(1.0, 0.78, 0.48)
	_lantern.light_energy = 3.2
	_lantern.omni_range = 11.5
	_lantern.omni_attenuation = 1.35
	_lantern.shadow_enabled = true
	_lantern.position = Vector3(0.24, -0.18, -0.32)
	_head.add_child(_lantern)

	_lantern_fill = OmniLight3D.new()
	_lantern_fill.name = "LanternFill"
	_lantern_fill.light_color = Color(1.0, 0.84, 0.62)
	_lantern_fill.light_energy = 0.85
	_lantern_fill.omni_range = 5.0
	_lantern_fill.omni_attenuation = 1.8
	_lantern_fill.shadow_enabled = false
	_lantern_fill.position = Vector3(-0.08, -0.05, -0.12)
	_head.add_child(_lantern_fill)

func _build_audio() -> void:
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoicePlayer"
	_voice_player.volume_db = -2.0
	add_child(_voice_player)
	_load_voice_manifest()

func _load_voice_manifest() -> void:
	_voice_lines.clear()
	if not FileAccess.file_exists(TTS_MANIFEST_PATH):
		return
	var raw: String = FileAccess.get_file_as_string(TTS_MANIFEST_PATH)
	if raw.strip_edges() == "":
		return

	var json: JSON = JSON.new()
	var err: Error = json.parse(raw)
	if err != OK:
		return

	var data: Variant = json.data
	if data is Array:
		for item in data as Array:
			if item is Dictionary:
				_register_voice_dict(item as Dictionary, "")
	elif data is Dictionary:
		var root_dict: Dictionary = data as Dictionary
		var container_keys: Array[String] = ["lines", "clips", "entries", "voices", "items"]
		var handled_container: bool = false
		for ck in container_keys:
			if root_dict.has(ck) and root_dict[ck] is Array:
				for item in root_dict[ck] as Array:
					if item is Dictionary:
						_register_voice_dict(item as Dictionary, "")
				handled_container = true
				break
			elif root_dict.has(ck) and root_dict[ck] is Dictionary:
				var sub_dict: Dictionary = root_dict[ck] as Dictionary
				for k in sub_dict.keys():
					if sub_dict[k] is Dictionary:
						_register_voice_dict(sub_dict[k] as Dictionary, str(k))
				handled_container = true
				break
		if not handled_container:
			for k in root_dict.keys():
				var val: Variant = root_dict[k]
				if val is Dictionary:
					_register_voice_dict(val as Dictionary, str(k))
				elif val is String:
					_voice_lines.append({
						"id": str(k).to_lower(),
						"path": _resolve_audio_path(str(val)),
						"text": "",
						"ambient": str(k).to_lower().find("ambient") >= 0
					})

func _register_voice_dict(entry: Dictionary, fallback_id: String) -> void:
	var id_val: String = str(entry.get("id", entry.get("key", entry.get("name", fallback_id)))).to_lower()
	var category_val: String = str(entry.get("category", entry.get("tag", entry.get("trigger", "")))).to_lower()
	var text_val: String = str(entry.get("text", entry.get("line", entry.get("subtitle", ""))))
	var path_raw: String = str(entry.get("file", entry.get("path", entry.get("audio", entry.get("wav", entry.get("ogg", entry.get("mp3", "")))))))
	var is_ambient: bool = bool(entry.get("ambient", false))
	if not is_ambient:
		is_ambient = (id_val.find("ambient") >= 0 or id_val.find("whisper") >= 0 or category_val.find("ambient") >= 0)

	_voice_lines.append({
		"id": id_val,
		"category": category_val,
		"path": _resolve_audio_path(path_raw),
		"text": text_val,
		"ambient": is_ambient
	})

func _resolve_audio_path(raw_path: String) -> String:
	var cleaned: String = raw_path.strip_edges()
	if cleaned == "":
		return ""
	if cleaned.begins_with("res://"):
		return cleaned
	if ResourceLoader.exists("res://audio/" + cleaned):
		return "res://audio/" + cleaned
	if ResourceLoader.exists("res://" + cleaned):
		return "res://" + cleaned
	return "res://audio/" + cleaned

func _build_ui() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "HUD"
	add_child(_hud_layer)

	_hide_overlay = ColorRect.new()
	_hide_overlay.name = "HideOverlay"
	_hide_overlay.color = Color(0.01, 0.01, 0.015, 0.68)
	_hide_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hide_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hide_overlay.visible = false
	_hud_layer.add_child(_hide_overlay)

	_crosshair = ColorRect.new()
	_crosshair.name = "Crosshair"
	_crosshair.color = Color(1.0, 0.94, 0.82, 0.72)
	_crosshair.size = Vector2(4.0, 4.0)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.position = Vector2(-2.0, -2.0)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_crosshair)

	_objective_label = Label.new()
	_objective_label.name = "ObjectiveLabel"
	_objective_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_objective_label.position = Vector2(22.0, 18.0)
	_objective_label.size = Vector2(540.0, 72.0)
	_objective_label.add_theme_font_size_override("font_size", 18)
	_objective_label.add_theme_color_override("font_color", Color(0.95, 0.89, 0.74))
	_objective_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_objective_label.add_theme_constant_override("shadow_offset_x", 1)
	_objective_label.add_theme_constant_override("shadow_offset_y", 2)
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hud_layer.add_child(_objective_label)

	_prompt_label = Label.new()
	_prompt_label.name = "PromptLabel"
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER)
	_prompt_label.position = Vector2(-260.0, 34.0)
	_prompt_label.size = Vector2(520.0, 40.0)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 20)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.70))
	_prompt_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_prompt_label.add_theme_constant_override("shadow_offset_x", 1)
	_prompt_label.add_theme_constant_override("shadow_offset_y", 2)
	_hud_layer.add_child(_prompt_label)

	_toast_label = Label.new()
	_toast_label.name = "ToastLabel"
	_toast_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_toast_label.offset_left = 80.0
	_toast_label.offset_right = -80.0
	_toast_label.offset_top = -126.0
	_toast_label.offset_bottom = -34.0
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.add_theme_font_size_override("font_size", 19)
	_toast_label.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86))
	_toast_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	_toast_label.add_theme_constant_override("shadow_offset_x", 1)
	_toast_label.add_theme_constant_override("shadow_offset_y", 2)
	_hud_layer.add_child(_toast_label)

	_build_touch_controls()
	_build_start_overlay()
	_build_end_overlay()

func _build_touch_controls() -> void:
	_touch_controls = Control.new()
	_touch_controls.name = "TouchControls"
	_touch_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_controls.visible = false
	_hud_layer.add_child(_touch_controls)

	var dpad: Control = Control.new()
	dpad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	dpad.position = Vector2(24.0, -210.0)
	dpad.size = Vector2(180.0, 180.0)
	dpad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_controls.add_child(dpad)

	_make_dir_button(dpad, "▲", "W", Vector2(60.0, 0.0))
	_make_dir_button(dpad, "▼", "S", Vector2(60.0, 120.0))
	_make_dir_button(dpad, "◄", "A", Vector2(0.0, 60.0))
	_make_dir_button(dpad, "►", "D", Vector2(120.0, 60.0))

	var actions: Control = Control.new()
	actions.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.position = Vector2(-210.0, -200.0)
	actions.size = Vector2(186.0, 176.0)
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_controls.add_child(actions)

	var interact_btn: Button = _make_action_button(actions, "Use", Vector2(96.0, 96.0), Vector2(84.0, 64.0))
	interact_btn.pressed.connect(_interact_with_target)

	var crouch_btn: Button = _make_action_button(actions, "Crouch", Vector2(0.0, 96.0), Vector2(84.0, 64.0))
	crouch_btn.pressed.connect(_toggle_crouch)

	var lantern_btn: Button = _make_action_button(actions, "Light", Vector2(96.0, 16.0), Vector2(84.0, 64.0))
	lantern_btn.pressed.connect(_toggle_lantern)

func _make_dir_button(parent: Control, caption: String, dir_key: String, pos: Vector2) -> Button:
	var btn: Button = _make_action_button(parent, caption, pos, Vector2(58.0, 58.0))
	btn.button_down.connect(func() -> void: _set_touch_dir(dir_key, true))
	btn.button_up.connect(func() -> void: _set_touch_dir(dir_key, false))
	btn.mouse_exited.connect(func() -> void: _set_touch_dir(dir_key, false))
	return btn

func _make_action_button(parent: Control, caption: String, pos: Vector2, btn_size: Vector2) -> Button:
	var btn: Button = Button.new()
	btn.text = caption
	btn.position = pos
	btn.size = btn_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.modulate = Color(1.0, 1.0, 1.0, 0.72)
	parent.add_child(btn)
	return btn

func _set_touch_dir(dir_key: String, pressed: bool) -> void:
	_held_dirs[dir_key] = pressed

func _build_start_overlay() -> void:
	_start_overlay = ColorRect.new()
	_start_overlay.name = "StartOverlay"
	_start_overlay.color = Color(0.02, 0.02, 0.03, 0.78)
	_start_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_layer.add_child(_start_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_start_overlay.add_child(center)

	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(560.0, 0.0)
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	var title: Label = Label.new()
	title.text = "WHISPERS OF THE HAVELI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(0.96, 0.86, 0.62))
	box.add_child(title)

	var desc: Label = Label.new()
	desc.text = "Search the dark courtyard and chambers for clues, sacred relics, and the brass key.\nHide when the house stirs, then unbolt the main gate.\n\nWASD Move   •   Shift Sprint   •   C Crouch   •   F Lantern   •   E Interact"
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 18)
	desc.add_theme_color_override("font_color", Color(0.88, 0.86, 0.80))
	box.add_child(desc)

	var start_btn: Button = Button.new()
	start_btn.text = "ENTER THE HAVELI"
	start_btn.custom_minimum_size = Vector2(240.0, 52.0)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.add_theme_font_size_override("font_size", 20)
	start_btn.pressed.connect(_start_game)
	box.add_child(start_btn)

func _build_end_overlay() -> void:
	_end_overlay = ColorRect.new()
	_end_overlay.name = "EndOverlay"
	_end_overlay.color = Color(0.02, 0.02, 0.03, 0.84)
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	_hud_layer.add_child(_end_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(center)

	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(540.0, 0.0)
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	_end_title_label = Label.new()
	_end_title_label.text = "ESCAPED"
	_end_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title_label.add_theme_font_size_override("font_size", 38)
	_end_title_label.add_theme_color_override("font_color", Color(0.96, 0.86, 0.62))
	box.add_child(_end_title_label)

	_end_body_label = Label.new()
	_end_body_label.text = ""
	_end_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_body_label.add_theme_font_size_override("font_size", 18)
	_end_body_label.add_theme_color_override("font_color", Color(0.88, 0.86, 0.80))
	box.add_child(_end_body_label)

	var retry_btn: Button = Button.new()
	retry_btn.text = "PLAY AGAIN"
	retry_btn.custom_minimum_size = Vector2(220.0, 50.0)
	retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry_btn.add_theme_font_size_override("font_size", 20)
	retry_btn.pressed.connect(_restart_game)
	box.add_child(retry_btn)

func _scan_interactables() -> void:
	_keys_in_world = 0
	_relics_required = 0
	_clues_in_world = 0
	for node in _get_interactable_nodes():
		node.visible = true
		var kind: String = _get_interact_kind(node)
		match kind:
			"key":
				_keys_in_world += 1
			"relic":
				_relics_required += 1
			"clue":
				_clues_in_world += 1

func _reset_run_state(start_immediately: bool) -> void:
	_game_started = start_immediately
	_game_over = false
	_is_hiding = false
	_is_crouching = false
	_lantern_on = true
	_gate_unlocked = false
	_held_dirs.clear()
	_look_touch_id = -1
	_current_target = null
	_collected_items.clear()
	_read_clues.clear()
	_keys_found = 0
	_relics_found = 0
	_clues_found = 0
	_head_bob_t = 0.0
	_toast_timer = 0.0
	_voice_timer = randf_range(6.0, 12.0)

	_scan_interactables()

	if _player != null:
		_player.global_position = _spawn_position
		_player.velocity = Vector3.ZERO
	_yaw = _spawn_yaw
	_pitch = 0.0
	_apply_look_rotation()

	if _player_collider != null and _player_collider.shape is CapsuleShape3D:
		var cap: CapsuleShape3D = _player_collider.shape as CapsuleShape3D
		cap.height = 1.65
		_player_collider.position.y = 0.85

	if _hide_overlay != null:
		_hide_overlay.visible = false
	if _start_overlay != null:
		_start_overlay.visible = not start_immediately
	if _end_overlay != null:
		_end_overlay.visible = false
	if _touch_controls != null:
		_touch_controls.visible = start_immediately and _use_touch
	if _prompt_label != null:
		_prompt_label.text = ""
	if _toast_label != null:
		_toast_label.text = ""

	_update_objective_text()

func _start_game() -> void:
	_reset_run_state(true)
	if not _use_touch:
		_capture_mouse(true)
	_show_toast("The courtyard grows quiet behind you. Find a way out.", 4.2)
	_play_voice_line_by_id("intro")

func _restart_game() -> void:
	_start_game()

func _capture_mouse(capture: bool) -> void:
	if _use_touch:
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _game_started and not _game_over and not _use_touch:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			var motion: InputEventMouseMotion = event as InputEventMouseMotion
			_yaw -= motion.relative.x * MOUSE_SENSITIVITY
			_pitch = clampf(_pitch - motion.relative.y * MOUSE_SENSITIVITY, MIN_PITCH, MAX_PITCH)
			_apply_look_rotation()
		return

	if event is InputEventMouseButton and _game_started and not _game_over and not _use_touch:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			_capture_mouse(true)
		return

	if event is InputEventScreenTouch and _game_started and not _game_over:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed and _look_touch_id == -1:
			var vp_size: Vector2 = get_viewport().get_visible_rect().size
			if touch.position.x > vp_size.x * 0.35 and touch.position.y < vp_size.y * 0.78:
				_look_touch_id = touch.index
		elif not touch.pressed and touch.index == _look_touch_id:
			_look_touch_id = -1
		return

	if event is InputEventScreenDrag and _game_started and not _game_over:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == _look_touch_id:
			_yaw -= drag.relative.x * TOUCH_LOOK_SENSITIVITY
			_pitch = clampf(_pitch - drag.relative.y * TOUCH_LOOK_SENSITIVITY, MIN_PITCH, MAX_PITCH)
			_apply_look_rotation()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var ke: InputEventKey = event as InputEventKey
		match ke.keycode:
			KEY_ENTER, KEY_SPACE:
				if not _game_started:
					_start_game()
			KEY_R:
				if _game_over:
					_restart_game()
			KEY_E:
				_interact_with_target()
			KEY_C:
				_toggle_crouch()
			KEY_F:
				_toggle_lantern()
			KEY_ESCAPE:
				if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
					_capture_mouse(false)
				else:
					_capture_mouse(true)

func _process(delta: float) -> void:
	_update_lantern(delta)

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.text = ""

	if not _game_started or _game_over:
		return

	_update_target_interaction()

	if not _voice_lines.is_empty():
		_voice_timer -= delta
		if _voice_timer <= 0.0:
			_play_next_ambient_voice()
			_voice_timer = randf_range(AMBIENT_VOICE_MIN, AMBIENT_VOICE_MAX)

func _physics_process(delta: float) -> void:
	if _player == null or _head == null:
		return

	var target_h: float = HEAD_HEIGHT_CROUCH if (_is_crouching or _is_hiding) else HEAD_HEIGHT_STAND
	_head.position.y = lerpf(_head.position.y, target_h, clampf(delta * 10.0, 0.0, 1.0))

	if not _game_started or _game_over or _is_hiding:
		_player.velocity = Vector3.ZERO
		return

	var move_input: Vector2 = _get_move_input()
	var basis_y: Basis = Basis(Vector3.UP, _yaw)
	var forward: Vector3 = -basis_y.z
	var right: Vector3 = basis_y.x
	var wish_dir: Vector3 = (right * move_input.x + forward * move_input.y)
	if wish_dir.length_squared() > 1.0:
		wish_dir = wish_dir.normalized()

	var sprinting: bool = Input.is_key_pressed(KEY_SHIFT) and not _is_crouching and move_input.y > 0.1
	var speed: float = CROUCH_SPEED if _is_crouching else (SPRINT_SPEED if sprinting else MOVE_SPEED)

	_player.velocity.x = wish_dir.x * speed
	_player.velocity.z = wish_dir.z * speed
	if _player.is_on_floor():
		_player.velocity.y = 0.0
	else:
		_player.velocity.y -= GRAVITY * delta

	_player.move_and_slide()

	if wish_dir.length_squared() > 0.05 and _player.is_on_floor():
		_head_bob_t += delta * (11.0 if sprinting else (6.0 if _is_crouching else 8.2))
		_head.position.y += sin(_head_bob_t) * 0.025
	else:
		_head_bob_t = 0.0

func _get_move_input() -> Vector2:
	var x: float = 0.0
	var y: float = 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or bool(_held_dirs.get("W", false)):
		y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or bool(_held_dirs.get("S", false)):
		y -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or bool(_held_dirs.get("D", false)):
		x += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or bool(_held_dirs.get("A", false)):
		x -= 1.0
	return Vector2(x, y)

func _apply_look_rotation() -> void:
	if _player != null:
		_player.rotation.y = _yaw
	if _head != null:
		_head.rotation.x = _pitch

func _update_lantern(delta: float) -> void:
	if _lantern == null or _lantern_fill == null:
		return
	_lantern.visible = _lantern_on
	_lantern_fill.visible = _lantern_on
	if _lantern_on:
		_flicker_t += delta * 7.2
		var flicker: float = 1.0 + sin(_flicker_t) * 0.04 + sin(_flicker_t * 2.7) * 0.025
		_lantern.light_energy = 3.2 * flicker
		_lantern_fill.light_energy = 0.85 * flicker

func _toggle_lantern() -> void:
	_lantern_on = not _lantern_on
	_show_toast("Lantern on" if _lantern_on else "Lantern dimmed", 1.5)

func _toggle_crouch() -> void:
	if _is_hiding:
		return
	_is_crouching = not _is_crouching
	if _player_collider != null and _player_collider.shape is CapsuleShape3D:
		var cap: CapsuleShape3D = _player_collider.shape as CapsuleShape3D
		cap.height = 1.05 if _is_crouching else 1.65
		_player_collider.position.y = 0.55 if _is_crouching else 0.85

func _update_target_interaction() -> void:
	if _is_hiding:
		_current_target = null
		if _prompt_label != null:
			_prompt_label.text = "[E] Step out of hiding"
		return

	if _camera == null:
		return

	var cam_pos: Vector3 = _camera.global_position
	var cam_fwd: Vector3 = -_camera.global_transform.basis.z
	var best_node: Node3D = null
	var best_score: float = -1.0

	for node in _get_interactable_nodes():
		if not node.visible:
			continue
		var node_id: String = str(node.get_path())
		if _collected_items.has(node_id):
			continue
		var to_node: Vector3 = node.global_position - cam_pos
		var dist: float = to_node.length()
		if dist > INTERACT_RANGE or dist < 0.001:
			continue
		var dot_val: float = cam_fwd.dot(to_node / dist)
		if dot_val < 0.55 and dist > 1.3:
			continue
		var score: float = dot_val - (dist / (INTERACT_RANGE * 2.0))
		if score > best_score:
			best_score = score
			best_node = node

	_current_target = best_node
	if _prompt_label != null:
		if _current_target != null:
			var label: String = _get_interact_label(_current_target)
			var kind: String = _get_interact_kind(_current_target)
			var verb: String = "Inspect"
			match kind:
				"key", "relic":
					verb = "Take"
				"hide":
					verb = "Hide in"
				"exit":
					verb = "Unlock" if not _gate_unlocked else "Escape through"
				"clue":
					verb = "Read"
			_prompt_label.text = "[E] %s %s" % [verb, label]
		else:
			_prompt_label.text = ""

func _get_interactable_nodes() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group("interactable"):
		if is_instance_valid(n) and n is Node3D:
			result.append(n as Node3D)
	return result

func _get_interact_kind(node: Node3D) -> String:
	if node == null:
		return "clue"
	if "kind" in node:
		var kv: Variant = node.get("kind")
		if kv != null and str(kv) != "":
			return str(kv).to_lower()
	if node.has_meta("kind"):
		return str(node.get_meta("kind")).to_lower()
	if node.is_in_group("hiding_spot"):
		return "hide"
	if node.is_in_group("exit"):
		return "exit"
	return "clue"

func _get_interact_label(node: Node3D) -> String:
	if node == null:
		return "Object"
	if "display_label" in node:
		var lv: Variant = node.get("display_label")
		if lv != null and str(lv) != "":
			return str(lv)
	if node.has_meta("display_label"):
		return str(node.get_meta("display_label"))
	return node.name

func _interact_with_target() -> void:
	if not _game_started or _game_over:
		return
	if _is_hiding:
		_exit_hide_spot()
		return
	if _current_target == null or not is_instance_valid(_current_target):
		return

	var node: Node3D = _current_target
	var kind: String = _get_interact_kind(node)
	var label: String = _get_interact_label(node)
	var node_id: String = str(node.get_path())

	match kind:
		"key":
			_collected_items[node_id] = true
			_keys_found += 1
			node.visible = false
			_show_toast("Picked up %s." % label, 3.2)
			_play_voice_line_by_id("key")
		"relic":
			_collected_items[node_id] = true
			_relics_found += 1
			node.visible = false
			_show_toast("Claimed %s (%d/%d)." % [label, _relics_found, _relics_required], 3.4)
			_play_voice_line_by_id("relic")
		"clue":
			if not _read_clues.has(node_id):
				_read_clues[node_id] = true
				_clues_found += 1
			var clue_text: String = "An old note: gather the relics and brass key to open the main gate."
			if "message" in node and str(node.get("message")) != "":
				clue_text = str(node.get("message"))
			elif node.has_meta("message"):
				clue_text = str(node.get_meta("message"))
			_show_toast(clue_text, 5.2)
			_play_voice_line_by_id("clue")
		"hide":
			_enter_hide_spot(node)
		"exit":
			_try_unlock_exit(node)
		_:
			_show_toast("Examined %s." % label, 2.5)

	_update_objective_text()

func _enter_hide_spot(node: Node3D) -> void:
	if _player == null:
		return
	_pre_hide_transform = _player.global_transform
	_is_hiding = true
	if _hide_overlay != null:
		_hide_overlay.visible = true
	if "hide_point" in node:
		var hp: Variant = _resolve_world_position(node, node.get("hide_point"))
		if hp is Vector3:
			_player.global_position = hp as Vector3
	if "hide_look_yaw" in node:
		var hy: Variant = node.get("hide_look_yaw")
		if hy is float or hy is int:
			_yaw = float(hy)
			_pitch = 0.0
			_apply_look_rotation()
	_show_toast("Hidden. Stay quiet.", 2.4)

func _exit_hide_spot() -> void:
	if _player == null:
		return
	_is_hiding = false
	if _hide_overlay != null:
		_hide_overlay.visible = false
	_player.global_transform = _pre_hide_transform
	_show_toast("Stepped out of hiding.", 1.8)

func _resolve_world_position(origin: Node3D, value: Variant) -> Variant:
	if value is Vector3:
		return value
	if value is Node3D:
		return (value as Node3D).global_position
	if value is NodePath:
		var n: Node = origin.get_node_or_null(value as NodePath)
		if n is Node3D:
			return (n as Node3D).global_position
	return null

func _try_unlock_exit(_node: Node3D) -> void:
	if _gate_unlocked:
		_trigger_victory()
		return
	var relics_ready: bool = _relics_found >= _relics_required
	var key_ready: bool = (_keys_in_world == 0) or (_keys_found > 0)
	if relics_ready and key_ready:
		_gate_unlocked = true
		_show_toast("The heavy bolt slides open!", 2.5)
		_trigger_victory()
	else:
		var missing: Array[String] = []
		if not relics_ready:
			missing.append("%d relic(s)" % (_relics_required - _relics_found))
		if not key_ready:
			missing.append("a key")
		_show_toast("Locked. You still need %s." % " and ".join(missing), 3.6)

func _trigger_victory() -> void:
	_game_over = true
	_capture_mouse(false)
	if _touch_controls != null:
		_touch_controls.visible = false
	if _hide_overlay != null:
		_hide_overlay.visible = false
	if _prompt_label != null:
		_prompt_label.text = ""
	if _end_title_label != null:
		_end_title_label.text = "YOU ESCAPED THE HAVELI"
	if _end_body_label != null:
		_end_body_label.text = "Relics claimed: %d/%d   •   Keys found: %d/%d   •   Clues read: %d/%d" % [
			_relics_found,
			_relics_required,
			_keys_found,
			_keys_in_world,
			_clues_found,
			_clues_in_world
		]
	if _end_overlay != null:
		_end_overlay.