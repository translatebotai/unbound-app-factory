extends Node3D

const MOUSE_SENSITIVITY: float = 0.0024
const TOUCH_LOOK_SENS: float = 0.0042
const MOVE_SPEED: float = 4.2
const CROUCH_SPEED: float = 2.2
const SPRINT_SPEED: float = 6.2
const GRAVITY: float = 18.0
const HEAD_HEIGHT_STAND: float = 1.66
const HEAD_HEIGHT_CROUCH: float = 1.02
const INTERACT_RANGE: float = 3.2
const AMBIENT_VOICE_MIN: float = 16.0
const AMBIENT_VOICE_MAX: float = 32.0

var _world_root: Node3D = null
var _player: CharacterBody3D = null
var _player_collider: CollisionShape3D = null
var _head: Node3D = null
var _camera: Camera3D = null
var _lantern: SpotLight3D = null
var _lantern_fill: OmniLight3D = null

var _hud_layer: CanvasLayer = null
var _objective_label: Label = null
var _inventory_label: Label = null
var _prompt_label: Label = null
var _toast_label: Label = null
var _hide_overlay: ColorRect = null
var _crosshair: ColorRect = null
var _touch_controls: Control = null
var _title_overlay: Control = null
var _end_overlay: Control = null
var _end_title: Label = null
var _end_body: Label = null

var _voice_player: AudioStreamPlayer = null
var _voice_lines: Array[Dictionary] = []
var _voice_index: int = 0
var _voice_timer: float = 8.0

var _game_started: bool = false
var _game_over: bool = false
var _lantern_on: bool = true
var _is_crouching: bool = false
var _is_hiding: bool = false
var _pre_hide_transform: Transform3D = Transform3D.IDENTITY

var _yaw: float = 0.0
var _pitch: float = 0.0
var _look_touch_id: int = -1
var _held_dirs: Dictionary = {}

var _head_bob_t: float = 0.0
var _flicker_t: float = 0.0
var _toast_timer: float = 0.0

var _current_target: Node3D = null
var _collected_items: Dictionary = {}
var _read_clues: Dictionary = {}
var _relics_found: int = 0
var _relics_required: int = 3
var _keys_found: int = 0
var _keys_in_world: int = 0
var _clues_found: int = 0
var _gate_unlocked: bool = false

func _ready() -> void:
	randomize()
	_build_environment()
	_build_world()
	_build_player()
	_apply_spawn_marker()
	_scan_world_objectives()
	_build_audio()
	_build_hud()
	_build_touch_controls()
	_build_title_overlay()
	_build_end_overlay()
	_update_objective_text()
	_capture_mouse(false)

func _build_environment() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.02, 0.03, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.11, 0.09, 0.14, 1.0)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.04, 0.032, 0.045, 1.0)
	env.fog_density = 0.038

	var we: WorldEnvironment = WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)

	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.name = "MoonLight"
	moon.light_color = Color(0.55, 0.62, 0.85, 1.0)
	moon.light_energy = 0.35
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-48.0, 28.0, 0.0)
	add_child(moon)

func _build_world() -> void:
	_world_root = Node3D.new()
	_world_root.name = "HaveliWorld"
	add_child(_world_root)

	var built_with_script: bool = false
	var builder_path: String = "res://scripts/haveli_builder.gd"
	if ResourceLoader.exists(builder_path):
		var script_res: Variant = load(builder_path)
		if script_res is Script:
			var inst: Variant = (script_res as Script).new()
			if inst is Node:
				var builder_node: Node = inst as Node
				builder_node.name = "HaveliBuilder"
				_world_root.add_child(builder_node)
				if builder_node.get_child_count() == 0:
					for m in ["build", "build_haveli", "generate"]:
						if builder_node.has_method(m):
							var argc: int = _get_method_arg_count(builder_node, m)
							if argc == 0:
								builder_node.call(m)
							elif argc >= 1:
								builder_node.call(m, _world_root)
							built_with_script = true
							break
				else:
					built_with_script = true
				if not built_with_script and (_world_root.get_child_count() > 1 or builder_node.get_child_count() > 0):
					built_with_script = true
			elif inst is Object:
				var builder_obj: Object = inst as Object
				for m in ["build", "build_haveli", "generate"]:
					if builder_obj.has_method(m):
						var argc: int = _get_method_arg_count(builder_obj, m)
						if argc == 0:
							builder_obj.call(m)
						elif argc >= 1:
							builder_obj.call(m, _world_root)
						built_with_script = true
						break

	if not built_with_script or (_world_root.get_child_count() == 0):
		_build_fallback_courtyard()

func _build_fallback_courtyard() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.name = "CourtyardFloor"
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(24.0, 0.4, 24.0)
	floor_mesh.mesh = box
	var floor_mat: StandardMaterial3D = StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.18, 0.14, 0.12, 1.0)
	floor_mat.roughness = 0.9
	floor_mesh.material_override = floor_mat
	floor_body.add_child(floor_mesh)
	var floor_col: CollisionShape3D = CollisionShape3D.new()
	var floor_shape: BoxShape3D = BoxShape3D.new()
	floor_shape.size = box.size
	floor_col.shape = floor_shape
	floor_body.add_child(floor_col)
	floor_body.position = Vector3(0.0, -0.2, 0.0)
	_world_root.add_child(floor_body)

	var wall_mat: StandardMaterial3D = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.28, 0.21, 0.16, 1.0)
	wall_mat.roughness = 0.85

	var wall_specs: Array[Dictionary] = [
		{"pos": Vector3(0.0, 2.5, -12.0), "size": Vector3(24.0, 5.0, 0.6)},
		{"pos": Vector3(0.0, 2.5, 12.0), "size": Vector3(24.0, 5.0, 0.6)},
		{"pos": Vector3(-12.0, 2.5, 0.0), "size": Vector3(0.6, 5.0, 24.0)},
		{"pos": Vector3(12.0, 2.5, 0.0), "size": Vector3(0.6, 5.0, 24.0)}
	]
	for i in wall_specs.size():
		var spec: Dictionary = wall_specs[i]
		var w_body: StaticBody3D = StaticBody3D.new()
		w_body.name = "CourtyardWall_%d" % i
		w_body.position = spec["pos"]
		var w_mesh: MeshInstance3D = MeshInstance3D.new()
		var w_box: BoxMesh = BoxMesh.new()
		w_box.size = spec["size"]
		w_mesh.mesh = w_box
		w_mesh.material_override = wall_mat
		w_body.add_child(w_mesh)
		var w_col: CollisionShape3D = CollisionShape3D.new()
		var w_shape: BoxShape3D = BoxShape3D.new()
		w_shape.size = w_box.size
		w_col.shape = w_shape
		w_body.add_child(w_col)
		_world_root.add_child(w_body)

	_add_fallback_item("BrassKey", "key", Vector3(-6.0, 0.9, -4.0), Color(0.95, 0.78, 0.25, 1.0))
	_add_fallback_item("SacredRelic", "relic", Vector3(6.0, 0.9, -5.0), Color(0.9, 0.38, 0.22, 1.0))
	_add_fallback_item("OldDiaryClue", "clue", Vector3(0.0, 0.9, -2.0), Color(0.85, 0.8, 0.62, 1.0))
	_add_fallback_item("WoodenAlmirah", "hide", Vector3(-9.0, 1.1, 3.0), Color(0.32, 0.2, 0.12, 1.0))
	_add_fallback_item("MainGate", "exit", Vector3(0.0, 1.5, -11.3), Color(0.45, 0.28, 0.14, 1.0))

func _add_fallback_item(item_name: String, kind: String, pos: Vector3, col: Color) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = item_name
	node.position = pos
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(1.8, 2.8, 0.4) if kind == "exit" else (Vector3(1.2, 2.2, 0.9) if kind == "hide" else Vector3(0.42, 0.42, 0.42))
	node.mesh = bm
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	if kind == "key" or kind == "relic":
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.6
	node.material_override = mat
	node.add_to_group("interactable")
	node.set_meta("kind", kind)
	if kind == "hide":
		node.add_to_group("hiding_spot")
	elif kind == "exit":
		node.add_to_group("exit")
	elif kind == "relic" or kind == "key":
		node.add_to_group("pickup")
	_world_root.add_child(node)

func _build_player() -> void:
	_player = CharacterBody3D.new()
	_player.name = "Player"
	_player.position = Vector3(0.0, 0.2, 6.0)
	add_child(_player)

	_player_collider = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.65
	_player_collider.shape = cap
	_player_collider.position = Vector3(0.0, 0.85, 0.0)
	_player.add_child(_player_collider)

	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, HEAD_HEIGHT_STAND, 0.0)
	_player.add_child(_head)

	_camera = Camera3D.new()
	_camera.name = "PlayerCamera"
	_camera.fov = 72.0
	_camera.near = 0.05
	_camera.far = 140.0
	_camera.current = true
	_head.add_child(_camera)

	_lantern = SpotLight3D.new()
	_lantern.name = "LanternSpot"
	_lantern.light_color = Color(1.0, 0.8, 0.48, 1.0)
	_lantern.light_energy = 3.2
	_lantern.spot_range = 18.0
	_lantern.spot_angle = 42.0
	_lantern.spot_attenuation = 1.3
	_lantern.shadow_enabled = true
	_lantern.position = Vector3(0.18, -0.14, -0.12)
	_head.add_child(_lantern)

	_lantern_fill = OmniLight3D.new()
	_lantern_fill.name = "LanternFill"
	_lantern_fill.light_color = Color(1.0, 0.72, 0.38, 1.0)
	_lantern_fill.light_energy = 0.85
	_lantern_fill.omni_range = 7.5
	_lantern_fill.omni_attenuation = 1.6
	_lantern_fill.position = Vector3(0.0, -0.1, -0.2)
	_head.add_child(_lantern_fill)

func _apply_spawn_marker() -> void:
	if _player == null or _world_root == null:
		return
	var spawn_nodes: Array[Node] = get_tree().get_nodes_in_group("player_spawn")
	var spawn_node: Node3D = null
	if not spawn_nodes.is_empty() and spawn_nodes[0] is Node3D:
		spawn_node = spawn_nodes[0] as Node3D
	else:
		for candidate_name in ["PlayerSpawn", "SpawnPoint", "Spawn"]:
			var found: Node = _world_root.find_child(candidate_name, true, false)
			if found is Node3D:
				spawn_node = found as Node3D
				break
	if spawn_node != null:
		_player.global_position = spawn_node.global_position + Vector3(0.0, 0.1, 0.0)
		_yaw = spawn_node.global_rotation.y
		_pitch = 0.0
		_apply_look_rotation()

func _scan_world_objectives() -> void:
	var relic_count: int = 0
	var key_count: int = 0
	for node in _get_interactable_nodes():
		var kind: String = _get_interact_kind(node)
		if kind == "relic":
			relic_count += 1
		elif kind == "key":
			key_count += 1
	_keys_in_world = key_count
	if relic_count > 0:
		_relics_required = relic_count
	else:
		_relics_required = 0

func _build_audio() -> void:
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoicePlayer"
	_voice_player.volume_db = -3.0
	add_child(_voice_player)
	_load_voice_manifest()

func _load_voice_manifest() -> void:
	_voice_lines.clear()
	var path: String = "res://audio/tts_manifest.json"
	if not FileAccess.file_exists(path):
		return
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Array:
		for item in parsed:
			if item is Dictionary:
				_voice_lines.append(item)
	elif parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		for key in ["lines", "entries", "clips", "voices", "items"]:
			var val: Variant = d.get(key, null)
			if val is Array:
				for item in val:
					if item is Dictionary:
						_voice_lines.append(item)
				break
		if _voice_lines.is_empty():
			for k in d.keys():
				var entry: Variant = d[k]
				if entry is Dictionary:
					var copy_d: Dictionary = (entry as Dictionary).duplicate()
					if not copy_d.has("id"):
						copy_d["id"] = str(k)
					_voice_lines.append(copy_d)

func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "HUD"
	add_child(_hud_layer)

	_hide_overlay = ColorRect.new()
	_hide_overlay.color = Color(0.01, 0.01, 0.015, 0.72)
	_hide_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hide_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hide_overlay.visible = false
	_hud_layer.add_child(_hide_overlay)

	_crosshair = ColorRect.new()
	_crosshair.color = Color(1.0, 0.9, 0.72, 0.75)
	_crosshair.size = Vector2(4.0, 4.0)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.position = Vector2(-2.0, -2.0)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_crosshair)

	var top_panel: PanelContainer = PanelContainer.new()
	top_panel.position = Vector2(18.0, 16.0)
	top_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.04, 0.03, 0.72), Color(0.68, 0.5, 0.22, 0.7)))
	_hud_layer.add_child(top_panel)

	var top_vbox: VBoxContainer = VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 4)
	top_panel.add_child(top_vbox)

	_objective_label = Label.new()
	_objective_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.58, 1.0))
	_objective_label.add_theme_font_size_override("font_size", 15)
	top_vbox.add_child(_objective_label)

	_inventory_label = Label.new()
	_inventory_label.add_theme_color_override("font_color", Color(0.86, 0.8, 0.68, 0.9))
	_inventory_label.add_theme_font_size_override("font_size", 13)
	top_vbox.add_child(_inventory_label)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.offset_left = -260.0
	_prompt_label.offset_right = 260.0
	_prompt_label.offset_top = -126.0
	_prompt_label.offset_bottom = -92.0
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68, 1.0))
	_prompt_label.add_theme_font_size_override("font_size", 18)
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_prompt_label)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_label.offset_left = -320.0
	_toast_label.offset_right = 320.0
	_toast_label.offset_top = -78.0
	_toast_label.offset_bottom = -24.0
	_toast_label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.74, 0.96))
	_toast_label.add_theme_font_size_override("font_size", 16)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_toast_label)

func _build_touch_controls() -> void:
	_touch_controls = Control.new()
	_touch_controls.name = "TouchControls"
	_touch_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_controls.visible = false
	_hud_layer.add_child(_touch_controls)

	var dpad: Control = Control.new()
	dpad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	dpad.offset_left = 20.0
	dpad.offset_top = -180.0
	dpad.offset_right = 190.0
	dpad.offset_bottom = -20.0
	dpad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_controls.add_child(dpad)

	_add_dir_button(dpad, "▲", "forward", Vector2(56.0, 0.0))
	_add_dir_button(dpad, "▼", "back", Vector2(56.0, 102.0))
	_add_dir_button(dpad, "◀", "left", Vector2(0.0, 51.0))
	_add_dir_button(dpad, "▶", "right", Vector2(112.0, 51.0))

	var actions: Control = Control.new()
	actions.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.offset_left = -210.0
	actions.offset_top = -170.0
	actions.offset_right = -20.0
	actions.offset_bottom = -20.0
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_controls.add_child(actions)

	_add_action_button(actions, "USE [E]", Vector2(90.0, 0.0), _try_interact)
	_add_action_button(actions, "LIGHT [F]", Vector2(0.0, 62.0), _toggle_lantern)
	_add_action_button(actions, "CROUCH [C]", Vector2(90.0, 62.0), _toggle_crouch)

func _add_dir_button(parent: Control, text_val: String, dir_key: String, pos: Vector2) -> void:
	var btn: Button = Button.new()
	btn.text = text_val
	btn.position = pos
	btn.size = Vector2(50.0, 48.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.modulate = Color(1.0, 1.0, 1.0, 0.52)
	btn.button_down.connect(func() -> void: _held_dirs[dir_key] = true)
	btn.button_up.connect(func() -> void: _held_dirs[dir_key] = false)
	parent.add_child(btn)

func _add_action_button(parent: Control, text_val: String, pos: Vector2, callback: Callable) -> void:
	var btn: Button = Button.new()
	btn.text = text_val
	btn.position = pos
	btn.size = Vector2(92.0, 48.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.modulate = Color(1.0, 1.0, 1.0, 0.62)
	btn.pressed.connect(callback)
	parent.add_child(btn)

func _build_title_overlay() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.02, 0.014, 0.02, 0.86)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay = bg
	_hud_layer.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(460.0, 0.0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.05, 0.035, 0.96), Color(0.84, 0.62, 0.24, 0.95)))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "HAVELI"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42, 1.0))
	title_lbl.add_theme_font_size_override("font_size", 42)
	vbox.add_child(title_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = "Explore the abandoned mansion, gather the relics and key, hide inside almirahs, and unlatch the main gate.\n\nWASD: Move | Mouse: Look | E: Interact | F: Lantern | C: Crouch"
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74, 0.95))
	desc_lbl.add_theme_font_size_override("font_size", 15)
	vbox.add_child(desc_lbl)

	var start_btn: Button = Button.new()
	start_btn.text = "ENTER HAVELI"
	start_btn.custom_minimum_size = Vector2(210.0, 48.0)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.28, 0.14, 0.06, 1.0), Color(0.94, 0.72, 0.28, 1.0)))
	start_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68, 1.0))
	start_btn.pressed.connect(_start_game)
	vbox.add_child(start_btn)

func _build_end_overlay() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.02, 0.014, 0.02, 0.86)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.visible = false
	_end_overlay = bg
	_hud_layer.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(440.0, 0.0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.05, 0.035, 0.96), Color(0.84, 0.62, 0.24, 0.95)))
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42, 1.0))
	_end_title.add_theme_font_size_override("font_size", 32)
	vbox.add_child(_end_title)

	_end_body = Label.new()
	_end_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_body.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74, 0.95))
	_end_body.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_end_body)

	var restart_btn: Button = Button.new()
	restart_btn.text = "PLAY AGAIN"
	restart_btn.custom_minimum_size = Vector2(200.0, 46.0)
	restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.26, 0.14, 0.06, 1.0), Color(0.92, 0.72, 0.28, 1.0)))
	restart_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68, 1.0))
	restart_btn.pressed.connect(_restart_game)
	vbox.add_child(restart_btn)

func _make_panel_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	return sb

func _start_game() -> void:
	_game_started = true
	_game_over = false
	if _title_overlay != null:
		_title_overlay.visible = false
	if _end_overlay != null:
		_end_overlay.visible = false
	if _touch_controls != null:
		_touch_controls.visible = true
	_capture_mouse(true)
	_show_toast("Find the clues and relics to unlatch the main gate.")
	_voice_timer = 3.5

func _end_game(victory: bool, heading: String, body: String) -> void:
	_game_over = true
	_capture_mouse(false)
	if _touch_controls != null:
		_touch_controls.visible = false
	if _end_title != null:
		_end_title.text = heading
		_end_title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42, 1.0) if victory else Color(0.96, 0.42, 0.36, 1.0))
	if _end_body != null:
		_end_body.text = body
	if _end_overlay != null:
		_end_overlay.visible = true

func _restart_game() -> void:
	_capture_mouse(false)
	get_tree().reload_current_scene()

func _capture_mouse(capture: bool) -> void:
	if OS.has_feature("android") or OS.has_feature("mobile"):
		return
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if not _game_started:
		if event is InputEventKey:
			var k: InputEventKey = event as InputEventKey
			if k.pressed and not k.echo and (k.keycode == KEY_ENTER or k.keycode == KEY_SPACE):
				_start_game()
		return

	if _game_over:
		if event is InputEventKey:
			var k: InputEventKey = event as InputEventKey
			if k.pressed and not k.echo and k.keycode == KEY_R:
				_restart_game()
		return

	if event is InputEventMouseMotion:
		if DisplayServer.get_name() != "headless" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			_yaw -= mm.relative.x * MOUSE_SENSITIVITY
			_pitch = clamp(_pitch - mm.relative.y * MOUSE_SENSITIVITY, -1.25, 1.25)
			_apply_look_rotation()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				_capture_mouse(true)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and _look_touch_id == -1:
			_look_touch_id = st.index
		elif not st.pressed and st.index == _look_touch_id:
			_look_touch_id = -1
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _look_touch_id:
			_yaw -= sd.relative.x * TOUCH_LOOK_SENS
			_pitch = clamp(_pitch - sd.relative.y * TOUCH_LOOK_SENS, -1.25, 1.25)
			_apply_look_rotation()
	elif event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE:
				if DisplayServer.get_name() != "headless":
					var is_cap: bool = (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
					_capture_mouse(not is_cap)
			elif ke.keycode == KEY_E:
				_try_interact()
			elif ke.keycode == KEY_F:
				_toggle_lantern()
			elif ke.keycode == KEY_C or ke.keycode == KEY_CTRL:
				_toggle_crouch()

func _apply_look_rotation() -> void:
	if _player != null:
		_player.rotation.y = _yaw
	if _head != null:
		_head.rotation.x = _pitch

func _toggle_lantern() -> void:
	_lantern_on = not _lantern_on
	if _lantern != null:
		_lantern.visible = _lantern_on
	if _lantern_fill != null:
		_lantern_fill.visible = _lantern_on
	_show_toast("Lantern lit." if _lantern_on else "Lantern doused.")

func _toggle_crouch() -> void:
	if _is_hiding:
		_exit_hide()
		return
	_is_crouching = not _is_crouching

func _physics_process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.text = ""

	if not _game_started or _game_over or _player == null:
		return

	_flicker_t += delta
	if _lantern_on and _lantern != null and _lantern_fill != null:
		var pulse: float = sin(_flicker_t * 7.3) * 0.12 + sin(_flicker_t * 17.1) * 0.05
		_lantern.light_energy = 3.2 + pulse
		_lantern_fill.light_energy = 0.85 + pulse * 0.3

	_voice_timer -= delta
	if _voice_timer <= 0.0:
		_play_next_voice_line()
		_voice_timer = randf_range(AMBIENT_VOICE_MIN, AMBIENT_VOICE_MAX)

	if not _is_hiding:
		_process_movement(delta)
	else:
		_player.velocity = Vector3.ZERO

	_update_interaction_target()

func _process_movement(delta: float) -> void:
	var input_x: float = 0.0
	var input_z: float = 0.0

	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or bool(_held_dirs.get("left", false)):
		input_x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or bool(_held_dirs.get("right", false)):
		input_x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or bool(_held_dirs.get("forward", false)):
		input_z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or bool(_held_dirs.get("back", false)):
		input_z += 1.0

	var basis: Basis = _player.global_transform.basis
	var wish_dir: Vector3 = (basis.x * input_x + basis.z * input_z)
	wish_dir.y = 0.0
	if wish_dir.length_squared() > 0.001:
		wish_dir = wish_dir.normalized()

	var speed: float = MOVE_SPEED
	if _is_crouching:
		speed = CROUCH_SPEED
	elif Input.is_key_pressed(KEY_SHIFT):
		speed = SPRINT_SPEED

	_player.velocity.x = wish_dir.x * speed
	_player.velocity.z = wish_dir.z * speed

	if _player.is_on_floor():
		_player.velocity.y = 0.0
	else:
		_player.velocity.y -= GRAVITY * delta

	_player.move_and_slide()

	var target_h: float = HEAD_HEIGHT_CROUCH if _is_crouching else HEAD_HEIGHT_STAND
	if _head != null:
		var speed_horiz: float = Vector2(_player.velocity.x, _player.velocity.z).length()
		var bob_offset: float = 0.0
		if _player.is_on_floor() and speed_horiz > 0.35:
			_head_bob_t += delta * (speed_horiz * 2.1)
			bob_offset = sin(_head_bob_t) * 0.038
		_head.position.y = lerpf(_head.position.y, target_h + bob_offset, clampf(delta * 10.0, 0.0, 1.0))

func _get_interactable_nodes() -> Array[Node3D]:
	var result: Array[Node3D] = []
	var seen: Dictionary = {}
	for group_name in ["interactable", "interactables", "pickup", "hiding_spot", "door", "exit"]:
		for n in get_tree().get_nodes_in_group(group_name):
			if n is Node3D and is_instance_valid(n) and (n as Node3D).visible:
				var id: int = n.get_instance_id()
				if not seen.has(id) and not _collected_items.has(str(id)):
					seen[id] = true
					result.append(n as Node3D)
	return result

func _get_interact_kind(node: Node3D) -> String:
	var raw_kind: Variant = _get_node_prop_or_meta(node, "kind", "")
	var k: String = String(raw_kind).strip_edges().to_lower()
	if not k.is_empty():
		return k
	if node.is_in_group("hiding_spot"):
		return "hide"
	if node.is_in_group("exit"):
		return "exit"
	if node.is_in_group("door"):
		return "door"
	if node.is_in_group("pickup"):
		return "relic"
	var lower_name: String = node.name.to_lower()
	if lower_name.contains("key"):
		return "key"
	if lower_name.