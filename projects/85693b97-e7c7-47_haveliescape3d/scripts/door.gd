extends StaticBody3D

@export var door_id: String = "bedroom_door"
@export var requires_key: bool = false
@export var requires_fuse: bool = false

var is_open: bool = false
@onready var animation_player: AnimationPlayer = $AnimationPlayer

func get_prompt() -> String:
	if is_open: return "Darwaza band karo"
	if requires_key and not GameManager.has_golden_key: return "Sunehri Chabi (Golden Master Key) chahiye!"
	if requires_fuse and not GameManager.has_fuse: return "Main Exit kholne ke liye Electrical Fuse chahiye!"
	return "Darwaza Kholo"

func interact() -> void:
	if requires_key and not GameManager.has_golden_key:
		print("Door locked! Need golden key.")
		return
	if requires_fuse and not GameManager.has_fuse:
		print("Main exit locked! Need fuse.")
		return

	is_open = !is_open
	if is_open:
		rotation_degrees.y += 90
		if requires_fuse:
			GameManager.trigger_win()
	else:
		rotation_degrees.y -= 90
