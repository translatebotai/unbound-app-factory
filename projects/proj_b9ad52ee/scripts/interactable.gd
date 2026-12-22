extends Area3D
class_name Interactable

@export_enum("door", "hide_spot", "pickup_fuse", "pickup_key", "exit_door") var kind: String = "door"
@export var prompt_text: String = "Khulne wala Darwaza"
@export var door_hinge: Node3D
@export var hide_camera_marker: Marker3D
@export var hide_exit_marker: Marker3D

var is_open: bool = false
var _door_tween: Tween = null
var _base_rot_y: float = 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	if kind == "hide_spot":
		add_to_group("hide_spots")
	if door_hinge != null:
		_base_rot_y = door_hinge.rotation.y

func get_prompt(player: Node) -> String:
	match kind:
		"door":
			return "DARWAZA BAND KARO" if is_open else "DARWAZA KHOLO"
		"hide_spot":
			if player != null and player.get("is_hidden") == true:
				return "BAHAR NIKLO"
			return "ALMIRAH MEIN CHHUPO"
		"pickup_fuse":
			return "FUSE UTHAO"
		"pickup_key":
			return "SUNEHRI CHABI UTHAO"
		"exit_door":
			if player != null and player.get("has_fuse") and player.get("has_key"):
				return "MAIN GATE KHOLO (ESCAPE!)"
			return "MAIN GATE (LOCKED)"
	return prompt_text

func interact(player: Node) -> void:
	match kind:
		"door":
			_toggle_door(player)
		"hide_spot":
			if player != null and player.has_method("toggle_hide"):
				player.toggle_hide(self)
		"pickup_fuse":
			if player != null and player.has_method("collect_fuse"):
				player.collect_fuse()
			queue_free()
		"pickup_key":
			if player != null and player.has_method("collect_key"):
				player.collect_key()
			queue_free()
		"exit_door":
			if player != null and player.has_method("try_escape"):
				player.try_escape(self)

func _toggle_door(player: Node) -> void:
	if door_hinge == null:
		return
	is_open = not is_open
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	_door_tween = create_tween()
	var target_angle := _base_rot_y + (deg_to_rad(92.0) if is_open else 0.0)
	_door_tween.tween_property(door_hinge, "rotation:y", target_angle, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Notify monster of creaking door sound
	var monsters := get_tree().get_nodes_in_group("monster")
	for m in monsters:
		if m != null and m.has_method("hear_sound"):
			m.hear_sound(global_position, 9.0)