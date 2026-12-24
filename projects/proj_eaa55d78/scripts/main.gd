extends Node3D

var player: HaveliPlayer
var world: HaveliWorld
var message_label: Label
var message_timer := 0.0
var won := false

func _ready() -> void:
    randomize()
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
