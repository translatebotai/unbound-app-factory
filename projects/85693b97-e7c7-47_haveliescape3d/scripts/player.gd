extends CharacterBody3D

@export var move_speed: float = 4.0
@export var mouse_sensitivity: float = 0.003
@export var gamepad_sensitivity: float = 2.5

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var torch: SpotLight3D = $Head/Camera3D/TorchLight
@onready var raycast: RayCast3D = $Head/Camera3D/RayCast3D
@onready var interact_label: Label = $CanvasLayer/HUD/InteractPrompt
@onready var subtitle_label: Label = $CanvasLayer/HUD/SubtitleLabel
@onready var voice_player: AudioStreamPlayer = $VoicePlayer

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var touch_look_delta: Vector2 = Vector2.ZERO
var move_dir: Vector2 = Vector2.ZERO
var torch_on: bool = true

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	torch.visible = true
	play_intro_sequence()

func play_intro_sequence() -> void:
	subtitle_label.text = "Yeh darwaza band hai... mujhe chupchap haveli ki sunehri chabi dhoondhni hogi!"
	if ResourceLoader.exists("res://audio/intro_dialogue.mp3"):
		voice_player.stream = load("res://audio/intro_dialogue.mp3")
		voice_player.play()
	elif ResourceLoader.exists("res://audio/intro_dialogue.wav"):
		voice_player.stream = load("res://audio/intro_dialogue.wav")
		voice_player.play()
	
	await get_tree().create_timer(6.0).timeout
	if subtitle_label.text.begins_with("Yeh darwaza"):
		subtitle_label.text = ""

func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_game_over: return
	
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

func _physics_process(delta: float) -> void:
	if GameManager.is_game_over || GameManager.is_hiding: return

	if not is_on_floor():
		velocity.y -= gravity * delta

	# Process Virtual Joystick / Keyboard
	var input_dir := Vector3.ZERO
	if move_dir != Vector2.ZERO:
		input_dir = Vector3(move_dir.x, 0, move_dir.y).normalized()
	else:
		var raw_input = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		input_dir = Vector3(raw_input.x, 0, raw_input.y).normalized()

	var direction := (transform.basis * input_dir).normalized()
	if direction:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)

	# Touch drag look
	if touch_look_delta != Vector2.ZERO:
		rotate_y(-touch_look_delta.x * mouse_sensitivity * 1.5)
		head.rotate_x(-touch_look_delta.y * mouse_sensitivity * 1.5)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
		touch_look_delta = Vector2.ZERO

	move_and_slide()
	check_interactions()

func check_interactions() -> void:
	if raycast.is_colliding():
		var collider = raycast.get_collider()
		if collider and collider.has_method("interact"):
			interact_label.text = "[E / Tap] " + collider.get_prompt()
			interact_label.visible = true
			return
	interact_label.visible = false

func _on_torch_button_pressed() -> void:
	torch_on = !torch_on
	torch.visible = torch_on

func _on_interact_button_pressed() -> void:
	if raycast.is_colliding():
		var collider = raycast.get_collider()
		if collider and collider.has_method("interact"):
			collider.interact()

func _on_hide_button_pressed() -> void:
	GameManager.is_hiding = !GameManager.is_hiding
	if GameManager.is_hiding:
		subtitle_label.text = "Aap Almirah ke andar chup gaye hain..."
		# Hide inside almirah position offset
		position += Vector3(0, 0, -1.0)
	else:
		subtitle_label.text = "Aap chhupne ki jagah se bahar aa gaye."
		await get_tree().create_timer(2.0).timeout
		subtitle_label.text = ""
