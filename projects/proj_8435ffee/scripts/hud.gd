extends CanvasLayer
class_name HaveliHUD
signal action_pressed
signal crouch_pressed
signal drop_pressed
signal torch_pressed
signal pause_pressed
signal throw_pressed
var hint_label: Label
var target_button: Button
var held_label: Label
var menu_panel: Control
var joystick_label: Label

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var cross := Label.new()
	cross.text = "·"
	cross.add_theme_font_size_override("font_size", 34)
	cross.add_theme_color_override("font_color", Color(0.88, 0.68, 0.25))
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.position = Vector2(-10, -22)
	root.add_child(cross)
	hint_label = Label.new()
	hint_label.position = Vector2(0, 24)
	hint_label.size = Vector2(1280, 42)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 22)
	hint_label.add_theme_color_override("font_color", Color(0.92, 0.76, 0.42))
	root.add_child(hint_label)
	held_label = Label.new()
	held_label.position = Vector2(18, 18)
	held_label.add_theme_font_size_override("font_size", 18)
	held_label.add_theme_color_override("font_color", Color(0.9, 0.78, 0.52))
	root.add_child(held_label)
	joystick_label = Label.new()
	joystick_label.text = "MOVE"
	joystick_label.position = Vector2(52, 625)
	joystick_label.add_theme_font_size_override("font_size", 15)
	joystick_label.add_theme_color_override("font_color", Color(0.75, 0.62, 0.38, 0.7))
	root.add_child(joystick_label)
	_add_button(root, "INTERACT", Vector2(1070, 565), Vector2(160, 72), action_pressed.emit)
	_add_button(root, "CROUCH", Vector2(900, 640), Vector2(130, 58), crouch_pressed.emit)
	_add_button(root, "DROP", Vector2(1070, 650), Vector2(130, 58), drop_pressed.emit)
	_add_button(root, "TORCH", Vector2(1100, 30), Vector2(130, 52), torch_pressed.emit)
	_add_button(root, "PAUSE", Vector2(18, 30), Vector2(120, 52), pause_pressed.emit)

func _add_button(parent: Control, caption: String, pos: Vector2, size_v: Vector2, callback: Callable) -> void:
	var b := Button.new()
	b.text = caption
	b.position = pos
	b.size = size_v
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color(0.92, 0.78, 0.48))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.027, 0.02, 0.82)
	sb.border_color = Color(0.58, 0.40, 0.16, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.pressed.connect(callback)
	parent.add_child(b)

func set_hint(text_value: String) -> void:
	hint_label.text = text_value
	hint_label.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(2.6)
	tween.tween_property(hint_label, "modulate:a", 0.0, 0.6)

func set_held(item: String) -> void:
	held_label.text = "HOLDING: " + (item if item != "" else "EMPTY")
