extends Area3D

@export var item_type: String = "key" # key, fuse, gate_key
@export var prompt_text: String = "UTHAO (PICKUP)"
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
	AudioManager.play_sfx("key_pickup", 0.05)
	get_tree().call_group("game_controller", "collect_item", item_type)
	get_tree().call_group("game_controller", "hide_interact_prompt")
	queue_free()
