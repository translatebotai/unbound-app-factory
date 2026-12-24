extends CharacterBody3D
class_name HaveliPlayer

signal noise_made(position: Vector3)
var look_sensitivity := 0.0025
var pitch := 0.0
var yaw := 0.0
var speed := 4.0
var crouching := false
var flashlight_on := true
var touch_look_id := -1
var move_vector := Vector2.ZERO
var step_clock := 0.0
var interact_target: Node3D
var camera: Camera3D
var flashlight: SpotLight3D
var hud: CanvasLayer
var joystick_origin := Vector2.ZERO
var joystick_active := false
var look_active := false

func _ready() -> void:
    name = "Player"
    floor_snap_length = 0.35
    var col := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.32
    capsule.height = 1.7
    col.shape = capsule
    col.position.y = 0.85
    add_child(col)
    camera = Camera3D.new()
    camera.position = Vector3(0, 1.52, 0)
    camera.current = true
    camera.near = 0.05
    camera.far = 150.0
    add_child(camera)
    flashlight = SpotLight3D.new()
    flashlight.light_color = Color(0.83, 0.88, 1.0)
    flashlight.light_energy = 3.2
    flashlight.spot_range = 19.0
    flashlight.spot_angle = 43.0
    flashlight.shadow_enabled = true
    camera.add_child(flashlight)
    flashlight.position = Vector3(0.12, -0.08, -0.18)
    _build_hud()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative)
    elif event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < get_viewport().get_visible_rect().size.x * 0.35:
                joystick_active = true
                joystick_origin = event.position
            else:
                look_active = true
                touch_look_id = event.index
        else:
            if event.position.x < get_viewport().get_visible_rect().size.x * 0.35:
                joystick_active = false
                move_vector = Vector2.ZERO
            if event.index == touch_look_id:
                look_active = false
                touch_look_id = -1
    elif event is InputEventScreenDrag:
        if event.position.x < get_viewport().get_visible_rect().size.x * 0.35 and joystick_active:
            move_vector = (event.position - joystick_origin) / 70.0
            move_vector = move_vector.limit_length(1.0)
        elif look_active and event.index == touch_look_id:
            _look(event.relative)
    elif event.is_action_pressed("flashlight"):
        toggle_flashlight()
    elif event.is_action_pressed("crouch"):
        toggle_crouch()
    elif event.is_action_pressed("interact"):
        interact()
    elif event.is_action_pressed("pause"):
        get_tree().paused = not get_tree().paused
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if get_tree().paused else Input.MOUSE_MODE_CAPTURED

func _look(delta: Vector2) -> void:
    yaw -= delta.x * look_sensitivity
    pitch = clampf(pitch - delta.y * look_sensitivity, -1.35, 1.35)
    rotation.y = yaw
    camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
    if get_tree().paused:
        return
    var input_vec := Vector2(
        Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
        Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    )
    if move_vector.length() > 0.08:
        input_vec = move_vector
    input_vec = input_vec.limit_length(1.0)
    speed = 2.0 if crouching else 4.1
    var dir := (transform.basis * Vector3(input_vec.x, 0, input_vec.y)).normalized()
    velocity.x = dir.x * speed
    velocity.z = dir.z * speed
    if not is_on_floor():
        velocity.y -= 19.0 * delta
    else:
        velocity.y = -0.5
    move_and_slide()
    if dir.length() > 0.1:
        step_clock += delta
        if step_clock > (0.72 if crouching else 0.48):
            step_clock = 0.0
            SoundManager.play("footstep")
            noise_made.emit(global_position)
    _update_interaction()

func _update_interaction() -> void:
    var space := get_world_3d().direct_space_state
    var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_transform.basis.z * 2.7)
    query.exclude = [self]
    query.collide_with_areas = true
    var hit := space.intersect_ray(query)
    interact_target = hit.get("collider") as Node3D if hit else null

func interact() -> void:
    if interact_target and interact_target.has_method("interact"):
        interact_target.interact(self)

func toggle_flashlight() -> void:
    flashlight_on = not flashlight_on
    flashlight.visible = flashlight_on

func toggle_crouch() -> void:
    crouching = not crouching

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(root)
    var pause := Button.new()
    pause.text = "Ⅱ  Pause"
    pause.position = Vector2(24, 20)
    pause.size = Vector2(112, 44)
    pause.mouse_filter = Control.MOUSE_FILTER_STOP
    pause.pressed.connect(func(): get_tree().paused = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE)
    root.add_child(pause)
    var info := Label.new()
    info.text = "INVENTORY: " + "—" + "     •     Find the Study Key"
    info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info.position = Vector2(300, 22)
    info.size = Vector2(650, 42)
    info.add_theme_color_override("font_color", Color(0.88, 0.78, 0.55))
    info.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(info)
    var day := Label.new()
    day.text = "DAY 1/5"
    day.position = Vector2(1100, 24)
    day.size = Vector2(130, 40)
    day.add_theme_color_override("font_color", Color(0.9, 0.78, 0.55))
    day.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(day)
    var interact_btn := Button.new()
    interact_btn.text = "✋ Interact"
    interact_btn.position = Vector2(1080, 590)
    interact_btn.size = Vector2(160, 62)
    interact_btn.pressed.connect(interact)
    root.add_child(interact_btn)
    var crouch_btn := Button.new()
    crouch_btn.text = "🧎 Crouch"
    crouch_btn.position = Vector2(900, 620)
    crouch_btn.size = Vector2(145, 48)
    crouch_btn.pressed.connect(toggle_crouch)
    root.add_child(crouch_btn)
    var light_btn := Button.new()
    light_btn.text = "🔦 Light"
    light_btn.position = Vector2(1080, 510)
    light_btn.size = Vector2(145, 54)
    light_btn.pressed.connect(toggle_flashlight)
    root.add_child(light_btn)
    var cross := Label.new()
    cross.text = "+"
    cross.position = Vector2(635, 340)
    cross.add_theme_font_size_override("font_size", 24)
    cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(cross)


func respawn() -> void:
    global_position = Vector3(0,0.1,10)
    velocity = Vector3.ZERO
