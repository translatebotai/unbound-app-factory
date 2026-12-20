extends Area3D

@export var prompt_text: String = "DARWAZA KHOLO (OPEN)"
var player_in_range: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body.name == "Player" or body.has_method("toggle_torch"):
		player_in_range = true
		get_tree().call_group("game_controller", "show_interact_prompt", prompt_text, self)


func _on_body_exited(body: Node3D) -> void:
	if body.name == "Player" or body.has_method("toggle_torch"):
		player_in_range = false
		get_tree().call_group("game_controller", "hide_interact_prompt")


func interact() -> void:
	get_tree().call_group("game_controller", "try_open_door")
