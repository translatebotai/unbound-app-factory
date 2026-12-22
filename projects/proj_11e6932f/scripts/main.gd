extends Node3D

const MOVE_SPEED: float = 4.2
const SPRINT_SPEED: float = 6.5
const CROUCH_SPEED: float = 2.1
const GRAVITY: float = 20.0
const HEAD_HEIGHT_STAND: float = 1.62
const HEAD_HEIGHT_CROUCH: float = 0.96
const COLLISION_HEIGHT_STAND: float = 1.78
const COLLISION_HEIGHT_CROUCH: float = 1.08
const MOUSE_SENSITIVITY: float = 0.0024
const TOUCH_LOOK_SENS: float = 0.0045
const INTERACT_RANGE: float = 3.2
const AMBIENT_VOICE_MIN: float = 18.0
const AMBIENT_VOICE_MAX: float = 34.0
const DEFAULT_SPAWN: Vector3 = Vector3(0.0, 0.2, 4.0)

var _haveli_root: Node3D = null
var _player: CharacterBody3D = null
var _player_collision: CollisionShape3D = null
var _head: Node3D = null
var _camera: Camera3D = null
var _lantern: OmniLight3D = null
var _voice_player: AudioStreamPlayer = null
var _sfx_player: AudioStreamPlayer = null

var _spawn_pos: Vector3 = DEFAULT_SPAWN
var _yaw: float = 0.0
var _pitch: float = 0.0
var _head_bob_t: float = 0.0
var _game_started: bool = false
var _game_over: bool = false
var _is_crouching: bool = false
var _is_hiding: bool = false
var _hide_return_pos: Vector3 = Vector3.ZERO
var _lantern_on: bool = true
var _look_touch_id: int = -1
var _held_dirs: Dictionary = {
	"forward": false,
	"back": false,
	"left": false,
	"right": false
}

var _active_target: Node3D = null
var _active_target_label: String = ""
var _collected_items: Dictionary = {}
var _inventory: Array[String] = []
var _keys_found: int = 0
var _required_keys: int = 1
var _relics_found: int = 0
var _clues_found: int = 0
var _exit_unlocked: bool = false

var _voice_lines: Array[String] = []
var _voice_captions: Array[String] = []
var _voice_index: int = 0
var _voice_timer: float = 8.0
var _toast_timer: float = 0.0

var _ui_layer: CanvasLayer = null
var _title_overlay: Control = null
var _end_overlay: Control = null
var _end_title: Label = null
var _end_body: Label = null
var _objective_label: Label = null
var _inventory_label: Label = null
var _prompt_label: Label = null
var _toast_label: Label = null
var _lantern_label: Label = null
var _crosshair: ColorRect = null
var _touch_controls: Control = null

func _ready() -> void:
	randomize()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_setup_environment()
	_build_world()
	_detect_required_keys()
	_setup_player()
	_setup_audio()
	_setup_ui()
	_update_objective_text()

func _setup_environment() -> void:
	if find_child("WorldEnvironment", true, false) != null:
		return

	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.06, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.14, 0.16, 1.0)
	env.ambient_light_energy = 0.45
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.05, 0.08, 1.0)
	env.fog_density = 0.022
	env.glow_enabled = true
	env.glow_intensity = 0.35

	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

	if find_child("MoonLight", true, false) == null:
		var moon: DirectionalLight3D = DirectionalLight3D.new()
		moon.name = "MoonLight"
		moon.light_color = Color(0.62, 0.72, 0.96, 1.0)
		moon.light_energy = 0.42
		moon.rotation_degrees = Vector3(-48.0, 28.0, 0.0)
		moon.shadow_enabled = true
		add_child(moon)

func _build_world() -> void:
	var existing_haveli: Node = find_child("Haveli", true, false)
	if existing_haveli is Node3D:
		_haveli_root = existing_haveli as Node3D

	if _haveli_root == null and ResourceLoader.exists("res://scripts/haveli_builder.gd"):
		var builder_res: Resource = load("res://scripts/haveli_builder.gd")
		if builder_res is GDScript:
			var builder_script: GDScript = builder_res as GDScript
			var instance: Variant = builder_script.new()
			if instance is Node3D:
				_haveli_root = instance as Node3D
				_haveli_root.name = "Haveli"
				add_child(_haveli_root)
				if _haveli_root.get_child_count() == 0:
					_invoke_builder_method(_haveli_root)
			elif instance is Object:
				_haveli_root = Node3D.new()
				_haveli_root.name = "Haveli"
				add_child(_haveli_root)
				_invoke_builder_method(instance as Object)

	if _haveli_root == null:
		_haveli_root = Node3D.new()
		_haveli_root.name = "Haveli"
		add_child(_haveli_root)

	if _haveli_root.get_child_count() == 0 and get_tree().get_nodes_in_group("interactable").is_empty() and get_tree().get_nodes_in_group("interactables").is_empty():
		_build_fallback_courtyard()

	var spawn_node: Node = find_child("SpawnPoint", true, false)
	if spawn_node == null:
		var spawns: Array[Node] = get_tree().get_nodes_in_group("spawn")
		if not spawns.is_empty():
			spawn_node = spawns[0]
	if spawn_node is Node3D:
		_spawn_pos = (spawn_node as Node3D).global_position
	elif _haveli_root != null:
		var prop_spawn: Variant = _haveli_root.get("spawn_position")
		if prop_spawn is Vector3:
			_spawn_pos = prop_spawn as Vector3

func _invoke_builder_method(builder: Object) -> void:
	if builder == null:
		return
	var method_candidates: Array[String] = ["build_haveli", "build_world", "build", "generate"]
	for m_name in method_candidates:
		var argc: int = _get_method_arg_count(builder, m_name)
		if argc == 0:
			builder.call(m_name)
			return
		elif argc == 1:
			builder.call(m_name, _haveli_root)
			return

func _build_fallback_courtyard() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.name = "FallbackFloor"
	_haveli_root.add_child(floor_body)

	var floor_col: CollisionShape3D = CollisionShape3D.new()
	var floor_box: BoxShape3D = BoxShape3D.new()
	floor_box.size = Vector3(28.0, 0.5, 28.0)
	floor_col.shape = floor_box
	floor_col.position = Vector3(0.0, -0.25, 0.0)
	floor_body.add_child(floor_col)

	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var plane: BoxMesh = BoxMesh.new()
	plane.size = Vector3(28.0, 0.5, 28.0)
	var floor_mat: StandardMaterial3D = StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.24, 0.18, 0.14, 1.0)
	floor_mat.roughness = 0.88
	plane.material = floor_mat
	floor_mesh.mesh = plane
	floor_mesh.position = Vector3(0.0, -0.25, 0.0)
	floor_body.add_child(floor_mesh)

	var wall_mat: StandardMaterial3D = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.32, 0.19, 0.14, 1.0)
	wall_mat.roughness = 0.9

	var wall_defs: Array[Dictionary] = [
		{"pos": Vector3(0.0, 2.5, -14.0), "size": Vector3(28.0, 5.0, 0.8)},
		{"pos": Vector3(0.0, 2.5, 14.0), "size": Vector3(28.0, 5.0, 0.8)},
		{"pos": Vector3(-14.0, 2.5, 0.0), "size": Vector3(0.8, 5.0, 28.0)},
		{"pos": Vector3(14.0, 2.5, 0.0), "size": Vector3(0.8, 5.0, 28.0)}
	]
	for i in range(wall_defs.size()):
		var def: Dictionary = wall_defs[i]
		var w_body: StaticBody3D = StaticBody3D.new()
		w_body.name = "FallbackWall_%d" % i
		w_body.position = def["pos"] as Vector3
		_haveli_root.add_child(w_body)

		var w_col: CollisionShape3D = CollisionShape3D.new()
		var w_shape: BoxShape3D = BoxShape3D.new()
		w_shape.size = def["size"] as Vector3
		w_col.shape = w_shape
		w_body.add_child(w_col)

		var w_mesh: MeshInstance3D = MeshInstance3D.new()
		var w_box: BoxMesh = BoxMesh.new()
		w_box.size = def["size"] as Vector3
		w_box.material = wall_mat
		w_mesh.mesh = w_box
		w_body.add_child(w_mesh)

	var key_node: Node3D = Node3D.new()
	key_node.name = "BrassKey"
	key_node.position = Vector3(-4.0, 0.0, -3.5)
	key_node.set_meta("interact_type", "key")
	key_node.set_meta("interact_label", "Take Brass Haveli Key")
	key_node.add_to_group("interactable")
	var key_mesh: MeshInstance3D = MeshInstance3D.new()
	var key_box: BoxMesh = BoxMesh.new()
	key_box.size = Vector3(0.28, 0.14, 0.48)
	var key_mat: StandardMaterial3D = StandardMaterial3D.new()
	key_mat.albedo_color = Color(0.92, 0.72, 0.22, 1.0)
	key_mat.metallic = 0.85
	key_mat.emission_enabled = true
	key_mat.emission = Color(0.45, 0.30, 0.06, 1.0)
	key_box.material = key_mat
	key_mesh.mesh = key_box
	key_mesh.position = Vector3(0.0, 0.85, 0.0)
	key_node.add_child(key_mesh)
	_haveli_root.add_child(key_node)

	var gate_node: Node3D = Node3D.new()
	gate_node.name = "MainGate"
	gate_node.position = Vector3(0.0, 0.0, -13.2)
	gate_node.set_meta("interact_type", "exit")
	gate_node.set_meta("interact_label", "Unlock Main Haveli Gate")
	gate_node.add_to_group("interactable")
	var gate_mesh: MeshInstance3D = MeshInstance3D.new()
	var gate_box: BoxMesh = BoxMesh.new()
	gate_box.size = Vector3(2.8, 3.4, 0.35)
	var gate_mat: StandardMaterial3D = StandardMaterial3D.new()
	gate_mat.albedo_color = Color(0.42, 0.18, 0.10, 1.0)
	gate_box.material = gate_mat
	gate_mesh.mesh = gate_box
	gate_mesh.position = Vector3(0.0, 1.7, 0.0)
	gate_node.add_child(gate_mesh)
	_haveli_root.add_child(gate_node)

	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(0.0, 3.6, -2.0)
	lamp.light_color = Color(1.0, 0.72, 0.34, 1.0)
	lamp.light_energy = 1.6
	lamp.omni_range = 14.0
	_haveli_root.add_child(lamp)

func _detect_required_keys() -> void:
	var count: int = 0
	for node in _get_interactable_nodes():
		var kind: String = _get_interact_kind(node)
		if kind == "key":
			count += 1
	_required_keys = maxi(1, count)

func _setup_player() -> void:
	var existing_player: Node = find_child("Player", true, false)
	if existing_player is CharacterBody3D:
		_player = existing_player as CharacterBody3D
		_spawn_pos = _player.global_position
	else:
		_player = CharacterBody3D.new()
		_player.name = "Player"
		_player.position = _spawn_pos
		add_child(_player)

		_player_collision = CollisionShape3D.new()
		var capsule: CapsuleShape3D = CapsuleShape3D.new()
		capsule.radius = 0.36
		capsule.height = COLLISION_HEIGHT_STAND
		_player_collision.shape = capsule
		_player_collision.position = Vector3(0.0, COLLISION_HEIGHT_STAND * 0.5, 0.0)
		_player.add_child(_player_collision)

	var existing_head: Node = _player.get_node_or_null("Head")
	if existing_head is Node3D:
		_head = existing_head as Node3D
	else:
		_head = Node3D.new()
		_head.name = "Head"
		_head.position = Vector3(0.0, HEAD_HEIGHT_STAND, 0.0)
		_player.add_child(_head)

	var existing_cam: Node = _head.find_child("Camera3D", true, false)
	if existing_cam is Camera3D:
		_camera = existing_cam as Camera3D
	else:
		_camera = Camera3D.new()
		_camera.name = "Camera3D"
		_camera.fov = 72.0
		_camera.near = 0.08
		_camera.far = 180.0
		_head.add_child(_camera)
	_camera.current = true

	var existing_lantern: Node = _head.find_child("Lantern", true, false)
	if existing_lantern is OmniLight3D:
		_lantern = existing_lantern as OmniLight3D
	else:
		_lantern = OmniLight3D.new()
		_lantern.name = "Lantern"
		_lantern.position = Vector3(0.26, -0.22, -0.35)
		_lantern.light_color = Color(1.0, 0.78, 0.42, 1.0)
		_lantern.light_energy = 1.9
		_lantern.omni_range = 13.0
		_lantern.omni_attenuation = 1.35
		_lantern.shadow_enabled = true
		_head.add_child(_lantern)
	_lantern.visible = _lantern_on

	_yaw = _player.rotation.y
	_pitch = _head.rotation.x

func _setup_audio() -> void:
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoicePlayer"
	_voice_player.volume_db = -2.0
	add_child(_voice_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "SfxPlayer"
	_sfx_player.volume_db = -4.0
	add_child(_sfx_player)

	_load_voice_manifest()

func _load_voice_manifest() -> void:
	_voice_lines.clear()
	_voice_captions.clear()
	var manifest_path: String = "res://audio/tts_manifest.json"
	if not FileAccess.file_exists(manifest_path):
		return

	var file: FileAccess = FileAccess.open(manifest_path, FileAccess.READ)
	if file == null:
		return
	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	var entries: Array = []
	if parsed is Array:
		entries = parsed as Array
	elif parsed is Dictionary:
		var dict: Dictionary = parsed as Dictionary
		for key in ["lines", "clips", "entries", "files", "items", "voices"]:
			if dict.has(key) and dict[key] is Array:
				entries = dict[key] as Array
				break

	for item in entries:
		if item is String:
			var p: String = item as String
			if not p.begins_with("res://"):
				p = "res://" + p.trim_prefix("/")
			_voice_lines.append(p)
			_voice_captions.append("")
		elif item is Dictionary:
			var entry: Dictionary = item as Dictionary
			var path_val: String = ""
			for pk in ["path", "file", "res_path", "audio", "src"]:
				if entry.has(pk) and entry[pk] is String:
					path_val = str(entry[pk])
					break
			var caption_val: String = ""
			for ck in ["text", "caption", "subtitle", "line"]:
				if entry.has(ck) and entry[ck] is String:
					caption_val = str(entry[ck])
					break
			if not path_val.is_empty():
				if not path_val.begins_with("res://"):
					path_val = "res://" + path_val.trim_prefix("/")
				_voice_lines.append(path_val)
				_voice_captions.append(caption_val)

func _make_panel_style(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	return style

func _setup_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "UILayer"
	add_child(_ui_layer)

	_setup_hud()
	if OS.has_feature("android") or OS.has_feature("mobile"):
		_setup_touch_controls()
	_setup_title_overlay()
	_setup_end_overlay()

func _setup_hud() -> void:
	var top_panel: PanelContainer = PanelContainer.new()
	top_panel.position = Vector2(18.0, 18.0)
	top_panel.custom_minimum_size = Vector2(300.0, 68.0)
	top_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.04, 0.04, 0.72), Color(0.76, 0.58, 0.22, 0.80)))
	_ui_layer.add_child(top_panel)

	var top_vbox: VBoxContainer = VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 4)
	top_panel.add_child(top_vbox)

	_objective_label = Label.new()
	_objective_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.48, 1.0))
	_objective_label.add_theme_font_size_override("font_size", 16)
	top_vbox.add_child(_objective_label)

	_inventory_label = Label.new()
	_inventory_label.add_theme_color_override("font_color", Color(0.90, 0.84, 0.74, 1.0))
	_inventory_label.add_theme_font_size_override("font_size", 13)
	top_vbox.add_child(_inventory_label)

	_lantern_label = Label.new()
	_lantern_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_lantern_label.offset_left = -210.0
	_lantern_label.offset_right = -18.0
	_lantern_label.offset_top = 18.0
	_lantern_label.offset_bottom = 48.0
	_lantern_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lantern_label.text = "[F] Lantern: ON"
	_lantern_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42, 0.95))
	_lantern_label.add_theme_font_size_override("font_size", 15)
	_ui_layer.add_child(_lantern_label)

	_crosshair = ColorRect.new()
	_crosshair.color = Color(1.0, 0.90, 0.65, 0.82)
	_crosshair.custom_minimum_size = Vector2(5.0, 5.0)
	_crosshair.size = Vector2(5.0, 5.0)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -2.5
	_crosshair.offset_right = 2.5
	_crosshair.offset_top = -2.5
	_crosshair.offset_bottom = 2.5
	_ui_layer.add_child(_crosshair)

	_prompt_label = Label.new()
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER)
	_prompt_label.offset_left = -240.0
	_prompt_label.offset_right = 240.0
	_prompt_label.offset_top = 42.0
	_prompt_label.offset_bottom = 78.0
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.66, 1.0))
	_prompt_label.add_theme_font_size_override("font_size", 19)
	_ui_layer.add_child(_prompt_label)

	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_toast_label.offset_left = 80.0
	_toast_label.offset_right = -80.0
	_toast_label.offset_top = -92.0
	_toast_label.offset_bottom = -28.0
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.add_theme_color_override("font_color", Color(0.96, 0.88, 0.72, 1.0))
	_toast_label.add_theme_font_size_override("font_size", 18)
	_ui_layer.add_child(_toast_label)

func _setup_touch_controls() -> void:
	_touch_controls = Control.new()
	_touch_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_touch_controls)

	_touch_controls.add_child(_make_touch_dir_button("▲", "forward", Vector2(96.0, -210.0), Vector2(64.0, 64.0)))
	_touch_controls.add_child(_make_touch_dir_button("▼", "back", Vector2(96.0, -82.0), Vector2(64.0, 64.0)))
	_touch_controls.add_child(_make_touch_dir_button("◀", "left", Vector2(28.0, -146.0), Vector2(64.0, 64.0)))
	_touch_controls.add_child(_make_touch_dir_button("▶", "right", Vector2(164.0, -146.0), Vector2(64.0, 64.0)))

	_touch_controls.add_child(_make_touch_action_button("USE", Vector2(-120.0, -180.0), Vector2(88.0, 56.0), _try_interact))
	_touch_controls.add_child(_make_touch_action_button("LAMP", Vector2(-120.0, -112.0), Vector2(88.0, 48.0), _toggle_lantern))
	_touch_controls.add_child(_make_touch_action_button("DUCK", Vector2(-220.0, -112.0), Vector2(88.0, 48.0), _toggle_crouch))

func _make_touch_dir_button(label_text: String, dir_key: String, offset_pos: Vector2, btn_size: Vector2) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = btn_size
	btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	btn.offset_left = offset_pos.x
	btn.offset_top = offset_pos.y
	btn.offset_right = offset_pos.x + btn_size.x
	btn.offset_bottom = offset_pos.y + btn_size.y
	btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.08, 0.06, 0.58), Color(0.84, 0.65, 0.24, 0.70)))
	btn.button_down.connect(func() -> void: _held_dirs[dir_key] = true)
	btn.button_up.connect(func() -> void: _held_dirs[dir_key] = false)
	return btn

func _make_touch_action_button(label_text: String, offset_pos: Vector2, btn_size: Vector2, callback: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = btn_size
	btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn.offset_left = offset_pos.x
	btn.offset_top = offset_pos.y
	btn.offset_right = offset_pos.x + btn_size.x
	btn.offset_bottom = offset_pos.y + btn_size.y
	btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.28, 0.09, 0.07, 0.68), Color(0.88, 0.68, 0.26, 0.80)))
	btn.pressed.connect(callback)
	return btn

func _setup_title_overlay() -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(_title_overlay)

	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.03, 0.015, 0.02, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(460.0, 260.0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.04, 0.04, 0.94), Color(0.82, 0.63, 0.22, 0.92)))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	card.add_child(vbox)

	var title: Label = Label.new()
	title.text = "HAVELI ESCAPE 3D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.95, 0.78, 0.36, 1.0))
	title.add_theme_font_size_override("font_size", 32)
	vbox.add_child(title)

	var sub: Label = Label.new()
	sub.text = "WASD: Move  |  Mouse: Look  |  E: Interact\nF: Lantern  |  C: Crouch  |  Shift: Run"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color(0.88, 0.80, 0.66, 1.0))
	sub.add_theme_font_size_override("font_size", 16)
	vbox.add_child(sub)

	var play_btn: Button = Button.new()
	play_btn.text = "ENTER THE HAVELI"
	play_btn.custom_minimum_size = Vector2(240.0, 52.0)
	play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.42, 0.09, 0.08, 1.0), Color(0.92, 0.72, 0.28, 1.0)))
	play_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72, 1.0))
	play_btn.add_theme_font_size_override("font_size", 19)
	play_btn.pressed.connect(_on_start_pressed)
	vbox.add_child(play_btn)

func _setup_end_overlay() -> void:
	_end_overlay = Control.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	_ui_layer.add_child(_end_overlay)

	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.02, 0.015, 0.02, 0.78)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(440.0, 230.0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.06, 0.04, 0.95), Color(0.86, 0.68, 0.26, 0.95)))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	card.add_child(vbox)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42, 1.0))
	_end_title.add_theme_font_size_override("font_size", 30)
	vbox.add_child(_end_title)

	_end_body = Label.new()
	_end_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_body.add_theme_color_override("font_color", Color(0.90, 0.84, 0.72, 1.0))
	_end_body.add_theme_font_size_override("font_size", 18)
	vbox.add_child(_end_body)

	var restart_btn: Button = Button.new()
	restart_btn.text = "PLAY AGAIN"
	restart_btn.custom_minimum_size = Vector2(210.0, 48.0)
	restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.38, 0.09, 0.08, 1.0), Color(0.86, 0.68, 0.26, 1.0)))
	restart_btn.pressed.connect(_on_restart_pressed)
	vbox.add_child(restart_btn)

func _on_start_pressed() -> void:
	_game_started = true
	if _title_overlay != null:
		_title_overlay.visible = false
	if not (OS.has_feature("android") or OS.has_feature("mobile")):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_show_toast("Explore the haveli and find a way out...")
	_play_next_voice()

func _on_restart_pressed() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene()

func _unhandled_input(event: InputEvent) -> void:
	if _game_over:
		return

	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if not _game_started and (ke.keycode == KEY_ENTER or ke.keycode == KEY_SPACE):
				_on_start_pressed()
				return
			match ke.keycode:
				KEY_ESCAPE:
					if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
						Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
					elif _game_started:
						Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				KEY_E:
					if _game_started:
						_try_interact()
				KEY_F:
					if _game_started:
						_toggle_lantern()
				KEY_C:
					if _game_started:
						_toggle_crouch()

	elif event is InputEventMouseMotion and _game_started:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			_apply_look_delta(mm.relative * MOUSE_SENSITIVITY)

	elif event is InputEventScreenTouch and _game_started:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		var vp_size: Vector2 = get_viewport().get_visible_rect().size
		if st.pressed and st.position.x > vp_size.x * 0.35 and _look_touch_id == -1:
			_look_touch_id = st.index
		elif not st.pressed and st.index == _look_touch_id:
			_look_touch_id = -1

	elif event is InputEventScreenDrag and _game_started:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _look_touch_id:
			_apply_look_delta(sd.relative * TOUCH_LOOK_SENS)

func _apply_look_delta(delta: Vector2) -> void:
	_yaw -= delta.x
	_pitch = clampf(_pitch - delta.y, deg_to_rad(-72.0), deg_to_rad(72.0))
	if is_instance_valid(_player) and not _is_hiding:
		_player.rotation.y = _yaw
	if is_instance_valid(_head):
		_head.rotation.x = _pitch
		if _is_hiding:
			_player.rotation.y = _yaw

func _physics_process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.text = ""

	if not _game_started or _game_over or not is_instance_valid(_player):
		return

	_voice_timer -= delta
	if _voice_timer <= 0.0:
		_play_next_voice()
		_voice_timer = randf_range(AMBIENT_VOICE_MIN, AMBIENT_VOICE_MAX)

	if not _is_hiding:
		_process_movement(delta)
	_update_interaction_target()

func _process_movement(delta: float) -> void:
	var input_dir: Vector2 = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP) or bool(_held_dirs["forward"]):
		input_dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN) or bool(_held_dirs["back"]):
		input_dir.y += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT) or bool(_held_dirs["left"]):
		input_dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT) or bool(_held_dirs["right"]):
		input_dir.x += 1.0

	if input_dir.length_squared() > 1.0:
		input_dir = input_dir.normalized()

	var speed: float = MOVE_SPEED
	if _is_crouching:
		speed = CROUCH_SPEED
	elif Input.is_physical_key_pressed(KEY_SHIFT):
		speed = SPRINT_SPEED

	var forward: Vector3 = _player.global_transform.basis.z
	var right: Vector3 = _player.global_transform.basis.x
	var wish_dir: Vector3 = (right * input_dir.x + forward * input_dir.y)
	wish_dir.y = 0.0
	if wish_dir.length_squared() > 0.0001:
		wish_dir = wish_dir.normalized()

	_player.velocity.x = wish_dir.x * speed
	_player.velocity.z = wish_dir.z * speed

	if _player.is_on_floor():
		_player.velocity.y = 0.0
	else:
		_player.velocity.y = maxf(-18.0, _player.velocity.y - GRAVITY * delta)

	_player.move_and_slide()

	if _player.global_position.y < -6.0:
		_player.global_position = _spawn_pos
		_player.velocity = Vector3.ZERO

	var target_h: float = HEAD_HEIGHT_CROUCH if _is_crouching else HEAD_HEIGHT_STAND
	var moving: bool = input_dir.length_squared() > 0.01 and _player.is_on_floor()
	if moving:
		_head_bob_t += delta * (8.5 if speed > MOVE_SPEED else 6.0)
		target_h += sin(_head_bob_t) * 0.032
	if is_instance_valid(_head):
		_head.position.y = lerpf(_head.position.y, target_h, clampf(delta * 10.0, 0.0, 1.0))

func _update_interaction_target() -> void:
	_active_target = null
	_active_target_label = ""

	if _is_hiding:
		if _prompt_label != null:
			_prompt_label.text = "[E] Leave Hiding Spot"
		return

	if not is_instance_valid(_camera):
		return

	var cam_pos: Vector3 = _camera.global_position
	var cam_fwd: Vector3 = -_camera.global_transform.basis.z
	var best_score: float = -1.0

	for node in _get_interactable_nodes():
		if not is_instance_valid(node) or not node.visible:
			continue
		if _collected_items.has(node.get_instance_id()):
			continue
		var target_pos: Vector3 = node.global_position + Vector3(0.0, 0.9, 0.0)
		var to_obj: Vector3 = target_pos - cam_pos
		var dist: float = to_obj.length()
		if dist > INTERACT_RANGE:
			continue
		var dir: Vector3 = to_obj.normalized() if dist > 0.01 else cam_fwd
		var dot: float = cam_fwd.dot(dir)
		if dot < 0.58 and dist > 1.35:
			continue
		var score: float = dot - dist * 0.08
		if score > best_score:
			best_score = score
			_active_target = node
			_active_target_label = _get_node_prompt(node)

	if _prompt_label != null:
		if _active_target != null:
			_prompt_label.text = "[E] %s" % _active_target_label
		else:
			_prompt_label.text = ""

func _get_interactable_nodes() -> Array[Node3D]:
	var result: Array[Node3D] = []
	var seen: Dictionary = {}

	for group_name in ["interactable", "interactables"]:
		for n in get_tree().get_nodes_in_group(group_name):
			if n is Node3D and not seen.has(n.get_instance_id()):
				seen[n.get_instance_id()] = true
				result.append(n as Node3D)

	_collect_interactables_recursive(self, seen, result)
	return result

func _collect_interactables_recursive(parent: Node, seen: Dictionary, result: Array[Node3D]) -> void:
	for child in parent.get_children():
		if child is Node3D:
			var n3d: Node3D = child as Node3D
			var id: int = n3d.get_instance_id()
			if not seen.has(id) and _is_node_interactable(n3d):
				seen[id] = true
				