extends CanvasLayer

signal joystick_changed(direction: Vector2)
signal jump_pressed
signal restart_requested

@onready var score_label: Label = $TopBar/ScorePanel/HBox/ScoreLabel
@onready var lives_label: Label = $TopBar/LivesPanel/LivesLabel
@onready var restart_button: Button = $TopBar/RestartButton
@onready var joystick_base: Control = $BottomControls/JoystickBase
@onready var joystick_knob: Control = $BottomControls/JoystickBase/Knob
@onready var jump_button: Button = $BottomControls/JumpButton
@onready var damage_flash: ColorRect = $DamageFlash
@onready var subtitle_panel: PanelContainer = $SubtitlePanel
@onready var subtitle_label: Label = $SubtitlePanel/SubtitleLabel
@onready var end_overlay: ColorRect = $EndOverlay
@onready var end_title: Label = $EndOverlay/Center/Card/VBox/TitleLabel
@onready var end_summary: Label = $EndOverlay/Center/Card/VBox/SummaryLabel
@onready var play_again_button: Button = $EndOverlay/Center/Card/VBox/PlayAgainButton

var joystick_touch_id: int = -1
var joystick_max_radius: float = 62.0
var jump_touch_id: int = -1
var subtitle_timer: float = 0.0
var flash_alpha: float = 0.0

func _ready() -> void:
	restart_button.pressed.connect(_on_restart_pressed)
	play_again_button.pressed.connect(_on_restart_pressed)
	jump_button.button_down.connect(_on_jump_button_down)
	subtitle_panel.visible = false
	end_overlay.visible = false
	damage_flash.modulate.a = 0.0
	call_deferred("_center_joystick_knob")

func _process(delta: float) -> void:
	if subtitle_timer > 0.0:
		subtitle_timer -= delta
		if subtitle_timer <= 0.0:
			subtitle_panel.visible = false

	if flash_alpha > 0.0:
		flash_alpha = max(0.0, flash_alpha - delta * 2.8)
		damage_flash.modulate.a = flash_alpha

func _input(event: InputEvent) -> void:
	if end_overlay.visible:
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var local_pos := joystick_base.get_global_transform().affine_inverse() * touch.position
		var base_rect := Rect2(Vector2.ZERO, joystick_base.size)
		if touch.pressed:
			if joystick_touch_id == -1 and base_rect.grow(34.0).has_point(local_pos):
				joystick_touch_id = touch.index
				_update_joystick(touch.position)
				get_viewport().set_input_as_handled()
		else:
			if touch.index == joystick_touch_id:
				joystick_touch_id = -1
				_reset_joystick()
				get_viewport().set_input_as_handled()

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == joystick_touch_id:
			_update_joystick(drag.position)
			get_viewport().set_input_as_handled()

func _update_joystick(global_touch_pos: Vector2) -> void:
	var center := joystick_base.global_position + joystick_base.size * 0.5
	var offset := global_touch_pos - center
	if offset.length() > joystick_max_radius:
		offset = offset.normalized() * joystick_max_radius
	var knob_center := joystick_base.size * 0.5 + offset
	joystick_knob.position = knob_center - joystick_knob.size * 0.5
	var normalized_dir := offset / joystick_max_radius
	joystick_changed.emit(normalized_dir)

func _reset_joystick() -> void:
	_center_joystick_knob()
	joystick_changed.emit(Vector2.ZERO)

func _center_joystick_knob() -> void:
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5

func _on_jump_button_down() -> void:
	if not end_overlay.visible:
		jump_pressed.emit()

func _on_restart_pressed() -> void:
	restart_requested.emit()

func update_score(score: int, total: int) -> void:
	score_label.text = "Coins: %d / %d" % [score, total]

func update_lives(lives: int, max_lives: int) -> void:
	var hearts := ""
	for i in range(max_lives):
		hearts += "♥ " if i < lives else "♡ "
	lives_label.text = hearts.strip_edges()

func show_subtitle(speaker: String, text: String, duration: float) -> void:
	if text.is_empty():
		return
	subtitle_label.text = "%s: %s" % [speaker, text] if not speaker.is_empty() else text
	subtitle_panel.visible = true
	subtitle_timer = duration

func flash_damage() -> void:
	flash_alpha = 0.42
	damage_flash.modulate.a = flash_alpha

func show_end_panel(won: bool, score: int, total: int) -> void:
	_reset_joystick()
	end_overlay.visible = true
	if won:
		end_title.text = "TEMPLE CLEARED!"
		end_title.modulate = Color(1.0, 0.85, 0.25)
		end_summary.text = "Awesome run! You collected all %d / %d golden coins." % [score, total]
	else:
		end_title.text = "GAME OVER"
		end_title.modulate = Color(1.0, 0.38, 0.32)
		end_summary.text = "You collected %d / %d golden coins. Dodge the red cubes!" % [score, total]

func hide_end_panel() -> void:
	end_overlay.visible = false