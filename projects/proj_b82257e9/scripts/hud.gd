extends CanvasLayer

signal chosen(index: int)

var info: Label
var sub: Label
var title: Label
var panel: VBoxContainer
var buttons: Array = []
var sub_id := 0

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	info = _label(self, 34, 0.03)
	sub = _label(self, 32, 0.9)
	panel = VBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.add_theme_constant_override("separation", 30)
	add_child(panel)
	title = _label(panel, 56, 0.0)
	for i in 2:
		var b := Button.new()
		b.custom_minimum_size = Vector2(500, 120)
		b.add_theme_font_size_override("font_size", 38)
		b.pressed.connect(func():
			panel.hide()
			chosen.emit(i))
		panel.add_child(b)
		buttons.append(b)

func _label(parent: Node, font: int, top: float) -> Label:
	var l := Label.new()
	l.anchor_right = 1.0
	l.anchor_top = top
	l.anchor_bottom = top
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	parent.add_child(l)
	return l

func menu(text: String, a: String, b: String) -> void:
	title.text = text
	buttons[0].text = a
	buttons[1].text = b
	buttons[1].visible = b != ""
	panel.show()

func say(text: String) -> void:
	sub.text = text
	sub_id += 1
	var id := sub_id
	await get_tree().create_timer(2.8).timeout
	if id == sub_id:
		sub.text = ""