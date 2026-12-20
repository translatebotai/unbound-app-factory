extends Node3D

## Main game controller for Horror Escape Room v1.0.
## Manages game states (Title / Playing / Escaped), independent multi-touch
## camera look on the right side of screen, joystick movement on the left,
## contextual pickup/unlock button, subtitles, timer, and replay flow.

enum GameState { TITLE, PLAYING, ESCAPED }

const INTERACT_RANGE_KEY: float = 2.75
const INTERACT_RANGE_DOOR: float = 2.90

var state: GameState = GameState.TITLE
var has_key: bool = false
var elapsed_time: float = 0.0
var _near_key: bool = false
var _near_door: bool = false
var _look_touch_id: int = -1
var _look_mouse_active: bool = false
var _locked_msg_cooldown: float = 0.0

# 3D world nodes
@onready var level: LevelBuilder = $Level
@onready var player: PlayerController = $Player
@onready var golden_key: GoldenKey = $GoldenKey
@onready var exit_door: ExitDoor = $ExitDoor

# UI panels
@onready var title_overlay: Control = $UI/TitleOverlay
@onready var play_btn: Button = $UI/TitleOverlay/CenterCard/VBox/PlayButton
@onready var game_hud: Control = $UI/GameHUD
@onready var escaped_overlay: Control = $UI/EscapedOverlay
@onready var play_again_btn: Button = $UI/EscapedOverlay/Card/VBox/PlayAgainButton

# HUD widgets
@onready var look_touch_area: Control = $UI/GameHUD/LookTouchArea
@onready var joystick: VirtualJoystick = $UI/GameHUD/VirtualJoystick
@onready var objective_label: Label = $UI/GameHUD/TopBar/ObjectivePill/ObjectiveLabel
@onready var timer_label: Label = $UI/GameHUD/TopBar/TimerPill/TimerLabel
@onready var key_badge: PanelContainer = $UI/GameHUD/TopBar/RightGroup/KeyBadge
@onready var key_label: Label = $UI/GameHUD/TopBar/RightGroup/KeyBadge/KeyLabel
@onready var mute_btn: Button = $UI/GameHUD/TopBar/RightGroup/MuteButton
@onready var crosshair: Panel = $UI/GameHUD/Crosshair
@onready var action_btn: Button = $UI/GameHUD/ActionButton
@onready var torch_btn: Button = $UI/GameHUD/TorchButton
@onready var subtitle_box: PanelContainer = $UI/GameHUD/SubtitleBox
@onready var subtitle_label: Label = $UI/GameHUD/SubtitleBox/SubtitleLabel
@onready var escape_time_label: Label = $UI/EscapedOverlay/Card/VBox/StatsRow/TimeCard/Value
@onready var toast_label: Label = $UI/GameHUD/InteractHint


func _ready() -> void:
	# Place dynamic world objects cleanly matching level coordinates
	golden_key.position = level.get_key_world_position()
	exit_door.position = level.get_exit_door_position()
	player.reset_to(level.get_player_spawn_position(), deg_to_rad(18.0), deg_to_rad(-6.0))

	# Signals
	play_btn.pressed.connect(_start_game)
	play_again_btn.pressed.connect(_restart_game)
	joystick.direction_changed.connect(player.set_move_input)
	action_btn.pressed.connect(_on_action_pressed)
	torch_btn.pressed.connect(_on_torch_pressed)
	mute_btn.pressed.connect(_on_mute_pressed)
	look_touch_area.gui_input.connect(_on_look_area_input)
	golden_key.picked_up.connect(_on_key_picked_up)
	exit_door.door_opened.connect(_on_door_opened)
	AudioManager.subtitle_changed.connect(_on_subtitle_changed)

	# Initial UI visibility
	title_overlay.visible = true
	game_hud.visible = false
	escaped_overlay.visible = false
	action_btn.visible = false
	subtitle_box.visible = false
	toast_label.visible = false
	_update_key_badge()
	_update_torch_button()
	_update_mute_button()


func _process(delta: float) -> void:
	if state == GameState.TITLE:
		# Subtle atmospheric idle camera sway on the title screen
		var t := Time.get_ticks_msec() * 0.0005
		player.rotation.y = deg_to_rad(22.0) + sin(t) * 0.14
		return

	if state != GameState.PLAYING:
		return

	elapsed_time += delta
	_locked_msg_cooldown = maxf(0.0, _locked_msg_cooldown - delta)
	timer_label.text = _format_time(elapsed_time)
	_update_interactions()


func _start_game() -> void:
	AudioManager.play_sfx("torch_click")
	state = GameState.PLAYING
	has_key = false
	elapsed_time = 0.0
	_look_touch_id = -1
	_look_mouse_active = false
	joystick.reset()
	golden_key.reset_key()
	exit_door.reset_door()
	player.reset_to(level.get_player_spawn_position(), deg_to_rad(14.0), deg_to_rad(-5.0))
	player.can_control = true

	title_overlay.visible = false
	escaped_overlay.visible = false
	game_hud.visible = true
	objective_label.text = "FIND THE GOLDEN KEY"
	timer_label.text = "00:00"
	_update_key_badge()
	_update_torch_button()

	AudioManager.play_voice(
		"intro",
		"\"It's pitch dark in here. Find the golden key on the wooden table and reach the exit door.\"",
		5.0
	)


func _restart_game() -> void:
	_start_game()


func _update_interactions() -> void:
	var player_pos := player.global_position
	var key_dist := Vector2(
		player_pos.x - golden_key.global_position.x,
		player_pos.z - golden_key.global_position.z
	).length()
	var door_dist := Vector2(
		player_pos.x - exit_door.global_position.x,
		player_pos.z - exit_door.global_position.z
	).length()

	_near_key = (not has_key) and (not golden_key.is_collected) and (key_dist <= INTERACT_RANGE_KEY)
	_near_door = (not exit_door.is_open) and (door_dist <= INTERACT_RANGE_DOOR)

	if _near_key:
		action_btn.visible = true
		action_btn.text = "PICK UP KEY"
		action_btn.modulate = Color(1.0, 0.90, 0.48)
		toast_label.visible = true
		toast_label.text = "Golden Key nearby"
		crosshair.modulate = Color(1.0, 0.84, 0.30)
		crosshair.scale = Vector2(1.45, 1.45)
	elif _near_door:
		action_btn.visible = true
		if has_key:
			action_btn.text = "OPEN DOOR"
			action_btn.modulate = Color(0.45, 1.0, 0.68)
			toast_label.visible = true
			toast_label.text = "Use Golden Key to escape"
			crosshair.modulate = Color(0.35, 1.0, 0.60)
		else:
			action_btn.text = "UNLOCK"
			action_btn.modulate = Color(1.0, 0.56, 0.48)
			toast_label.visible = true
			toast_label.text = "Exit Door (Locked)"
			crosshair.modulate = Color(1.0, 0.42, 0.36)
		crosshair.scale = Vector2(1.35, 1.35)
	else:
		action_btn.visible = false
		toast_label.visible = false
		crosshair.modulate = Color(1.0, 1.0, 1.0, 0.72)
		crosshair.scale = Vector2.ONE


func _on_action_pressed() -> void:
	if state != GameState.PLAYING:
		return
	if _near_key:
		golden_key.collect()
		action_btn.visible = false
	elif _near_door:
		var opened := exit_door.try_open(has_key)
		if opened:
			action_btn.visible = false
			player.can_control = false
			joystick.reset()
		elif _locked_msg_cooldown <= 0.0:
			_locked_msg_cooldown = 3.2
			AudioManager.play_voice(
				"door_locked",
				"\"It's locked tight. I need to find the golden key first.\"",
				3.4
			)


func _on_key_picked_up() -> void:
	has_key = true
	exit_door.set_has_key(true)
	objective_label.text = "ESCAPE THROUGH CORRIDOR DOOR"
	_update_key_badge()
	AudioManager.play_voice(
		"key_pickup",
		"\"Got the golden key! Now head down the corridor and unlock the exit door.\"",
		4.4
	)


func _on_door_opened() -> void:
	state = GameState.ESCAPED
	player.can_control = false
	joystick.reset()
	game_hud.visible = false
	escaped_overlay.visible = true
	escape_time_label.text = _format_time(elapsed_time)
	AudioManager.play_voice(
		"escaped",
		"\"The door is open! I finally made it out alive.\"",
		4.0
	)


func _on_torch_pressed() -> void:
	if state != GameState.PLAYING:
		return
	player.toggle_torch()
	_update_torch_button()


func _on_mute_pressed() -> void:
	AudioManager.toggle_mute()
	_update_mute_button()


func _update_key_badge() -> void:
	if has_key:
		key_label.text = "KEY 1/1"
		key_badge.modulate = Color(1.0, 0.88, 0.42)
	else:
		key_label.text = "KEY 0/1"
		key_badge.modulate = Color(0.82, 0.84, 0.88, 0.78)


func _update_torch_button() -> void:
	if player.torch_on:
		torch_btn.text = "TORCH ON"
		torch_btn.modulate = Color(1.0, 0.88, 0.46)
	else:
		torch_btn.text = "TORCH OFF"
		torch_btn.modulate = Color(0.68, 0.72, 0.78)


func _update_mute_button() -> void:
	mute_btn.text = "MUTED" if AudioManager.muted else "SFX ON"


func _on_subtitle_changed(text: String, visible_now: bool) -> void:
	subtitle_label.text = text
	subtitle_box.visible = visible_now


func _on_look_area_input(event: InputEvent) -> void:
	if state != GameState.PLAYING:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _look_touch_id == -1:
			_look_touch_id = touch.index
		elif not touch.pressed and touch.index == _look_touch_id:
			_look_touch_id = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _look_touch_id:
			player.apply_look_delta(drag.relative)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_look_mouse_active = mb.pressed
	elif event is InputEventMouseMotion and _look_mouse_active:
		player.apply_look_delta((event as InputEventMouseMotion).relative)


func _format_time(seconds: float) -> String:
	var total := int(seconds)
	var mins := total / 60
	var secs := total % 60
	return "%02d:%02d" % [mins, secs]
