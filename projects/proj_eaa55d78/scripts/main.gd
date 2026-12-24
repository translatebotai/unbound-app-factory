extends Node3D

var player: HaveliPlayer
var world: HaveliWorld
var message_label: Label
var message_timer := 0.0
var won := false

var boot_menu: CanvasLayer

func _ready() -> void:
    randomize()
    _create_boot_menu()
    player = HaveliPlayer.new()
    player.position = Vector3(0,0.1,10)
    add_child(player)
    world = HaveliWorld.new()
    world.add_to_group("world_controller")
    add_child(world)
    world.build(player)
    _make_message()

func _make_message() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    message_label = Label.new()
    message_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    message_label.position = Vector2(-260,-105)
    message_label.size = Vector2(520,55)
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.add_theme_font_size_override("font_size", 22)
    message_label.add_theme_color_override("font_color", Color(0.95,0.78,0.48))
    message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(message_label)
    show_message("Find the Study Key. Escape the haunted haveli.")

func _process(delta: float) -> void:
    if message_timer > 0.0:
        message_timer -= delta
        if message_timer <= 0.0 and not won:
            message_label.text = ""

func collect_item(item_id: String) -> void:
    world.inventory[item_id] = true
    match item_id:
        "study_key":
            show_message("Study Key acquired. The upper study is unlocked.")
        "master_key":
            show_message("Master Haveli Key acquired!")
        "crowbar":
            show_message("Crowbar acquired. Return to the main exit gate.")
    if world.inventory.get("study_key", false) and not world.inventory.get("master_key", false):
        # Study items are deliberately located in the upper room.
        pass

func show_message(text: String) -> void:
    if message_label:
        message_label.text = text
        message_timer = 3.5

func win_game() -> void:
    won = true
    message_label.text = "YOU ESCAPED THE HAVELI"
    message_label.add_theme_font_size_override("font_size", 34)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func respawn_player() -> void:
    player.global_position = Vector3(0,0.1,10)
    show_message("The spirit caught you. You awaken at the entrance.")


func _create_boot_menu() -> void:
    boot_menu = CanvasLayer.new()
    boot_menu.layer = 20
    add_child(boot_menu)
    var backdrop := ColorRect.new()
    backdrop.color = Color(0.012, 0.018, 0.028, 0.94)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
    boot_menu.add_child(backdrop)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(440, 250)
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-220, -125)
    panel.mouse_filter = Control.MOUSE_FILTER_STOP
    boot_menu.add_child(panel)
    var column := VBoxContainer.new()
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 18)
    panel.add_child(column)
    var title := Label.new()
    title.text = "HAVELI ESCAPE"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 34)
    title.add_theme_color_override("font_color", Color(0.84, 0.68, 0.38))
    column.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "A haunted house. Five days. One way out."
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_color_override("font_color", Color(0.76, 0.79, 0.85))
    column.add_child(subtitle)
    var start := Button.new()
    start.text = "START GAME"
    start.custom_minimum_size = Vector2(220, 58)
    start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    start.pressed.connect(func():
        boot_menu.queue_free()
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
        show_message("Find the Study Key. Escape the haunted haveli.")
    )
    column.add_child(start)
