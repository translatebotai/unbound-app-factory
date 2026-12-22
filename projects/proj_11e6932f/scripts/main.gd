extends Node3D

const MOUSE_SENSITIVITY: float = 0.0024
const TOUCH_LOOK_SENS: float = 0.0052
const MOVE_SPEED: float = 3.8
const SPRINT_SPEED: float = 6.0
const CROUCH_SPEED: float = 2.0
const GRAVITY: float = 18.0
const HEAD_HEIGHT_STAND: float = 1.62
const HEAD_HEIGHT_CROUCH: float = 0.96
const INTERACT_RANGE: float = 2.9
const AMBIENT_VOICE_MIN: float = 18.0
const AMBIENT_VOICE_MAX: float = 34.0

var _haveli_root: Node3D = null
var _player: CharacterBody3D = null
var _head: Node3D = null
var _camera: Camera3D = null
var _lantern: SpotLight3D = null
var _lantern_fill: OmniLight3D = null

var _ui_layer: CanvasLayer = null
var _title_overlay: Control = null
var _end_overlay: Control = null
var _end_title: Label = null
var _end_body: Label = null
var _objective_label: Label = null
var _inventory_label: Label = null
var _prompt_label: Label = null
var _toast_label: Label = null
var _touch_controls: Control = null

var _voice_player: AudioStreamPlayer = null
var _voice_queue: Array[String] = []
var _voice_index: int = 0
var _voice_timer: float = 14.0

var _game_started: bool = false
var _game_over: bool = false
var _lantern_on: bool = true
var _is_crouching: bool = false
var _is_hiding: bool = false
var _hiding_spot: Node3D = null
var _pre_hide_pos: Vector3 = Vector3.ZERO

var _spawn_pos: Vector3 = Vector3(0.0, 0.2, 4.5)
var _yaw: float = 0.0
var _pitch: float = 0.0
var _head_bob_t: float = 0.0
var _look_touch_id: int = -1
var _held_dirs: Dictionary = {
	"forward": false,
	"back": false,
	"left": false,
	"right": false
}

var _toast_timer: float = 0.0
var _active_target: Node3D = null
var _active_target_label: String = ""

var _collected_items: Dictionary = {}
var _collected_keys: Array[String] = []
var _items_found: int = 0
var _required_items: int = 3

func _ready() -> void:
	randomize()
	_haveli_root = Node3D.new()
	_haveli_root.name = "HaveliRoot"
	add_child(_haveli_root)

	_build_haveli()
	_setup_environment()
	_find_spawn_point()
	_setup_player()
	_setup_audio()
	_load_tts_manifest()
	_count_world_interactables()
	_setup_ui()
	_update_objective_text()

func _setup_environment() -> void:
	var has_env: bool = false
	for child in get_children():
		if child is WorldEnvironment:
			has_env = true
			break
	if not has_env:
		for child in _haveli_root.get_children():
			if child is WorldEnvironment:
				has_env = true
				break

	if not has_env:
		var world_env: WorldEnvironment = WorldEnvironment.new()
		world_env.name = "WorldEnvironment"
		var env: Environment = Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.035, 0.028, 0.045, 1.0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.24, 0.19, 0.16, 1.0)
		env.ambient_light_energy = 0.55
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.fog_enabled = true
		env.fog_light_color = Color(0.09, 0.06, 0.05, 1.0)
		env.fog_density = 0.032
		world_env.environment = env
		add_child(world_env)

	var has_dir_light: bool = false
	for child in get_children():
		if child is DirectionalLight3D:
			has_dir_light = true
			break
	if not has_dir_light:
		for child in _haveli_root.get_children():
			if child is DirectionalLight3D:
				has_dir_light = true
				break

	if not has_dir_light:
		var moon: DirectionalLight3D = DirectionalLight3D.new()
		moon.name = "MoonLight"
		moon.light_color = Color(0.62, 0.68, 0.88, 1.0)
		moon.light_energy = 0.42
		moon.shadow_enabled = true
		moon.rotation_degrees = Vector3(-52.0, -34.0, 0.0)
		add_child(moon)

func _build_haveli() -> void:
	var builder_path: String = "res://scripts/haveli_builder.gd"
	if ResourceLoader.exists(builder_path):
		var script_res: Resource = load(builder_path)
		if script_res is GDScript:
			var builder_obj: Variant = (script_res as GDScript).new()
			if builder_obj is Node:
				_haveli_root.add_child(builder_obj as Node)

			var method_candidates: Array[StringName] = [&"build_haveli", &"build", &"generate"]
			var invoked: bool = false
			for m_name in method_candidates:
				var arg_count: int = _get_method_arg_count(builder_obj, m_name)
				if arg_count >= 0:
					var res: Variant = null
					if arg_count == 0:
						res = builder_obj.call(m_name)
					else:
						res = builder_obj.call(m_name, _haveli_root)
					if res is Node3D and (res as Node3D).get_parent() == null:
						_haveli_root.add_child(res as Node3D)
					elif res is Dictionary:
						var info: Dictionary = res as Dictionary
						if info.has("spawn_pos") and info["spawn_pos"] is Vector3:
							_spawn_pos = info["spawn_pos"] as Vector3
						elif info.has("spawn") and info["spawn"] is Vector3:
							_spawn_pos = info["spawn"] as Vector3
					invoked = true
					break

			if not invoked and builder_obj is Object and not (builder_obj is Node):
				if builder_obj is RefCounted:
					pass

	if _haveli_root.get_child_count() == 0:
		_build_fallback_room()

func _build_fallback_room() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.name = "FallbackFloor"
	var floor_col: CollisionShape3D = CollisionShape3D.new()
	var floor_box: BoxShape3D = BoxShape3D.new()
	floor_box.size = Vector3(16.0, 0.4, 16.0)
	floor_col.shape = floor_box
	floor_col.position = Vector3(0.0, -0.2, 0.0)
	floor_body.add_child(floor_col)

	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var fm: BoxMesh = BoxMesh.new()
	fm.size = Vector3(16.0, 0.4, 16.0)
	floor_mesh.mesh = fm
	floor_mesh.position = Vector3(0.0, -0.2, 0.0)
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	fmat.albedo_color = Color(0.28, 0.20, 0.14, 1.0)
	floor_mesh.material_override = fmat
	floor_body.add_child(floor_mesh)
	_haveli_root.add_child(floor_body)

	var wall_configs: Array[Dictionary] = [
		{"pos": Vector3(0.0, 2.2, -8.0), "size": Vector3(16.4, 4.4, 0.4)},
		{"pos": Vector3(0.0, 2.2, 8.0), "size": Vector3(16.4, 4.4, 0.4)},
		{"pos": Vector3(-8.0, 2.2, 0.0), "size": Vector3(0.4, 4.4, 16.0)},
		{"pos": Vector3(8.0, 2.2, 0.0), "size": Vector3(0.4, 4.4, 16.0)}
	]
	var wmat: StandardMaterial3D = StandardMaterial3D.new()
	wmat.albedo_color = Color(0.42, 0.30, 0.20, 1.0)
	for i in range(wall_configs.size()):
		var cfg: Dictionary = wall_configs[i]
		var wbody: StaticBody3D = StaticBody3D.new()
		wbody.position = cfg["pos"] as Vector3
		var wcol: CollisionShape3D = CollisionShape3D.new()
		var wshape: BoxShape3D = BoxShape3D.new()
		wshape.size = cfg["size"] as Vector3
		wcol.shape = wshape
		wbody.add_child(wcol)
		var wmesh: MeshInstance3D = MeshInstance3D.new()
		var wm: BoxMesh = BoxMesh.new()
		wm.size = cfg["size"] as Vector3
		wmesh.mesh = wm
		wmesh.material_override = wmat
		wbody.add_child(wmesh)
		_haveli_root.add_child(wbody)

	var diya: OmniLight3D = OmniLight3D.new()
	diya.position = Vector3(0.0, 2.8, 0.0)
	diya.light_color = Color(1.0, 0.72, 0.36, 1.0)
	diya.light_energy = 2.6
	diya.omni_range = 14.0
	_haveli_root.add_child(diya)

func _find_spawn_point() -> void:
	for group_name in ["spawn", "player_spawn"]:
		var nodes: Array[Node] = get_tree().get_nodes_in_group(group_name)
		if nodes.size() > 0 and nodes[0] is Node3D:
			_spawn_pos = (nodes[0] as Node3D).global_position + Vector3(0.0, 0.2, 0.0)
			return

	var found: Node = _haveli_root.find_child("PlayerSpawn", true, false)
	if found == null:
		found = _haveli_root.find_child("SpawnPoint", true, false)
	if found is Node3D:
		_spawn_pos = (found as Node3D).global_position + Vector3(0.0, 0.2, 0.0)

func _setup_player() -> void:
	_player = CharacterBody3D.new()
	_player.name = "Player"
	_player.position = _spawn_pos
	_player.floor_snap_length = 0.25
	add_child(_player)

	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.72
	col.shape = cap
	col.position = Vector3(0.0, 0.86, 0.0)
	_player.add_child(col)

	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, HEAD_HEIGHT_STAND, 0.0)
	_player.add_child(_head)

	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.fov = 72.0
	_camera.near = 0.08
	_camera.far = 140.0
	_camera.current = true
	_head.add_child(_camera)

	_lantern = SpotLight3D.new()
	_lantern.name = "LanternSpot"
	_lantern.light_color = Color(1.0, 0.82, 0.52, 1.0)
	_lantern.light_energy = 3.2
	_lantern.spot_range = 18.0
	_lantern.spot_angle = 44.0
	_lantern.spot_attenuation = 1.25
	_lantern.shadow_enabled = true
	_lantern.position = Vector3(0.18, -0.14, -0.18)
	_camera.add_child(_lantern)

	_lantern_fill = OmniLight3D.new()
	_lantern_fill.name = "LanternGlow"
	_lantern_fill.light_color = Color(1.0, 0.74, 0.38, 1.0)
	_lantern_fill.light_energy = 0.85
	_lantern_fill.omni_range = 6.0
	_lantern_fill.position = Vector3(0.0, -0.1, -0.25)
	_camera.add_child(_lantern_fill)

func _setup_audio() -> void:
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoicePlayer"
	_voice_player.volume_db = -2.0
	add_child(_voice_player)

func _load_tts_manifest() -> void:
	var manifest_path: String = "res://audio/tts_manifest.json"
	if not FileAccess.file_exists(manifest_path):
		return
	var raw: String = FileAccess.get_file_as_string(manifest_path)
	if raw.strip_edges().is_empty():
		return
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Array:
		_extract_voice_paths(parsed as Array)
	elif parsed is Dictionary:
		var dict: Dictionary = parsed as Dictionary
		for key in ["lines", "entries", "clips", "files", "audio"]:
			if dict.has(key) and dict[key] is Array:
				_extract_voice_paths(dict[key] as Array)
				return
		for v in dict.values():
			if v is String:
				var p: String = String(v)
				if ResourceLoader.exists(p):
					_voice_queue.append(p)
			elif v is Dictionary:
				var entry: Dictionary = v as Dictionary
				for pk in ["path", "file", "res_path", "audio"]:
					if entry.has(pk) and entry[pk] is String:
						var ep: String = String(entry[pk])
						if ResourceLoader.exists(ep):
							_voice_queue.append(ep)
						break

func _extract_voice_paths(items: Array) -> void:
	for item in items:
		if item is String:
			var p: String = String(item)
			if ResourceLoader.exists(p):
				_voice_queue.append(p)
		elif item is Dictionary:
			var entry: Dictionary = item as Dictionary
			for pk in ["path", "file", "res_path", "audio"]:
				if entry.has(pk) and entry[pk] is String:
					var ep: String = String(entry[pk])
					if ResourceLoader.exists(ep):
						_voice_queue.append(ep)
					break

func _count_world_interactables() -> void:
	var count: int = 0
	for node in _get_interactable_nodes():
		var kind: String = _get_interact_kind(node)
		if kind == "key" or kind == "relic" or kind == "item":
			count += 1
	if count > 0:
		_required_items = count
	else:
		_required_items = 0

func _setup_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "UILayer"
	add_child(_ui_layer)

	var crosshair: ColorRect = ColorRect.new()
	crosshair.color = Color(1.0, 0.90, 0.68, 0.72)
	crosshair.custom_minimum_size = Vector2(5.0, 5.0)
	crosshair.size = Vector2(5.0, 5.0)
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.position -= Vector2(2.5, 2.5)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(crosshair)

	var hud_panel: PanelContainer = PanelContainer.new()
	hud_panel.position = Vector2(18.0, 18.0)
	hud_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.05, 0.04, 0.74), Color(0.84, 0.64, 0.24, 0.75)))
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(hud_panel)

	var hud_vbox: VBoxContainer = VBoxContainer.new()
	hud_vbox.add_theme_constant_override("separation", 4)
	hud_panel.add_child(hud_vbox)

	_objective_label = Label.new()
	_objective_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.56, 1.0))
	_objective_label.add_theme_font_size_override("font_size", 16)
	hud_vbox.add_child(_objective_label)

	_inventory_label = Label.new()
	_inventory_label.add_theme_color_override("font_color", Color(0.88, 0.80, 0.68, 0.92))
	_inventory_label.add_theme_font_size_override("font_size", 13)
	hud_vbox.add_child(_inventory_label)

	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.position = Vector2(-280.0, 62.0)
	_toast_label.custom_minimum_size = Vector2(560.0, 36.0)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.68, 1.0))
	_toast_label.add_theme_font_size_override("font_size", 17)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_toast_label)

	_prompt_label = Label.new()
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.position = Vector2(-240.0, -96.0)
	_prompt_label.custom_minimum_size = Vector2(480.0, 36.0)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.48, 1.0))
	_prompt_label.add_theme_font_size_override("font_size", 19)
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_prompt_label)

	if OS.has_feature("android") or OS.has_feature("mobile"):
		_setup_touch_controls()

	_setup_title_overlay()
	_setup_end_overlay()

func _setup_touch_controls() -> void:
	_touch_controls = Control.new()
	_touch_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_touch_controls)

	var dpad_base: Vector2 = Vector2(28.0, 0.0)
	var btn_up: Button = _make_touch_button("W", dpad_base + Vector2(68.0, -196.0), Vector2(64.0, 56.0))
	var btn_down: Button = _make_touch_button("S", dpad_base + Vector2(68.0, -76.0), Vector2(64.0, 56.0))
	var btn_left: Button = _make_touch_button("A", dpad_base + Vector2(0.0, -136.0), Vector2(64.0, 56.0))
	var btn_right: Button = _make_touch_button("D", dpad_base + Vector2(136.0, -136.0), Vector2(64.0, 56.0))

	btn_up.button_down.connect(_set_dir_held.bind("forward", true))
	btn_up.button_up.connect(_set_dir_held.bind("forward", false))
	btn_down.button_down.connect(_set_dir_held.bind("back", true))
	btn_down.button_up.connect(_set_dir_held.bind("back", false))
	btn_left.button_down.connect(_set_dir_held.bind("left", true))
	btn_left.button_up.connect(_set_dir_held.bind("left", false))
	btn_right.button_down.connect(_set_dir_held.bind("right", true))
	btn_right.button_up.connect(_set_dir_held.bind("right", false))

	for b in [btn_up, btn_down, btn_left, btn_right]:
		b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		_touch_controls.add_child(b)

	var btn_use: Button = _make_touch_button("USE", Vector2(-128.0, -162.0), Vector2(96.0, 62.0))
	btn_use.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_use.pressed.connect(_try_interact)
	_touch_controls.add_child(btn_use)

	var btn_light: Button = _make_touch_button("LAMP", Vector2(-236.0, -86.0), Vector2(96.0, 54.0))
	btn_light.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_light.pressed.connect(_toggle_lantern)
	_touch_controls.add_child(btn_light)

	var btn_crouch: Button = _make_touch_button("LOW", Vector2(-128.0, -86.0), Vector2(96.0, 54.0))
	btn_crouch.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_crouch.pressed.connect(_toggle_crouch)
	_touch_controls.add_child(btn_crouch)

func _set_dir_held(dir_key: String, pressed: bool) -> void:
	_held_dirs[dir_key] = pressed

func _make_touch_button(label_text: String, pos: Vector2, btn_size: Vector2) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.position = pos
	btn.custom_minimum_size = btn_size
	btn.size = btn_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.08, 0.05, 0.72), Color(0.86, 0.68, 0.26, 0.85)))
	btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.68, 1.0))
	return btn

func _make_panel_style(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb

func _setup_title_overlay() -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(_title_overlay)

	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.025, 0.76)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(460.0, 260.0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.06, 0.04, 0.95), Color(0.88, 0.68, 0.26, 0.95)))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	card.add_child(vbox)

	var title: Label = Label.new()
	title.text = "WHISPERS OF THE HAVELI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42, 1.0))
	title.add_theme_font_size_override("font_size", 32)
	vbox.add_child(title)

	var sub: Label = Label.new()
	sub.text = "WASD Move  |  E Interact  |  F Lantern  |  C Crouch"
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
				result.append(n3d)
		if child.get_child_count() > 0:
			_collect_interactables_recursive(child, seen, result)

func _is_node_interactable(node: Node3D) -> bool:
	if node == null or not is_instance_valid(node) or node == _player or node == _head or node == _camera:
		return false
	if not node.visible:
		return false
	if _collected_items.has(node.get_instance_id()):
		return false
	if _get_node_bool_prop(node, ["collected", "is_collected", "used", "disabled"]):
		return false

	if node.is_in_group("interactable") or node.is_in_group("interactables"):
		return true
	if node.has_meta("interactable") and bool(node.get_meta("interactable")):
		return true
	if node.has_meta("interact_kind") or node.has_meta("kind") or node.has_meta("prompt"):
		return true
	if node.has_method("interact"):
		return true

	var s: Variant = node.get_script()
	if s is Resource:
		var rp: String = (s as Resource).resource_path
		if rp.ends_with("interactable.gd"):
			return true

	return false

func _get_node_prompt(node: Node3D) -> String:
	if node == null or not is_instance_valid(node):
		return "Interact"

	for method_name in [&"get_prompt", &"get_interact_prompt"]:
		var arg_count: int = _get_method_arg_count(node, method_name)
		if arg_count == 0:
			var p: Variant = node.call(method_name)
			if p is String and not String(p).strip_edges().is_empty():
				return String(p)

	var prop_text: String = _get_node_string_prop(node, ["prompt", "interact_prompt", "label", "interact_label", "title", "display_name"])
	if not prop_text.is_empty():
		return prop_text

	for meta_key in ["prompt", "interact_prompt", "label", "title"]:
		if node.has_meta(meta_key):
			var mv: String = String(node.get_meta(meta_key)).strip_edges()
			if not mv.is_empty():
				return mv

	var kind: String = _get_interact_kind(node)
	match kind:
		"hide":
			return "Hide Inside"
		"key":
			return "Take Key"
		"relic":
			return "Collect Relic"
		"item":
			return "Pick Up Item"
		"note":
			return "Read Note"
		"exit":
			return "Unlock Exit Gate"
		"door":
			return "Open / Close Door"
		_:
			return "Interact"

func _get_interact_kind(node: Node3D) -> String:
	if node == null or not is_instance_valid(node):
		return "generic"

	for method_name in [&"get_interact_kind", &"get_kind"]:
		if _get_method_arg_count(node, method_name) == 0:
			var r: Variant = node.call(method_name)
			if r is String and not String(r).strip_edges().is_empty():
				return String(r).strip_edges().to_lower()

	var prop_kind: String = _