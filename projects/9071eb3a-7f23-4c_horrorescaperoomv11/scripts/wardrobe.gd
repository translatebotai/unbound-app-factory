extends Area3D

@export var prompt_text: String = "CHHUP JAO (HIDE)"
var player_inside: Node3D = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("set_hidden_state"):
		player_inside = body
		get_tree().call_group("game_controller", "show_interact_prompt", prompt_text, self)


func _on_body_exited(body: Node3D) -> void:
	if body == player_inside:
		player_inside = null
		get_tree().call_group("game_controller", "hide_interact_prompt")


func interact() -> void:
	if player_inside:
		var current_state = player_inside.is_hidden
		player_inside.set_hidden_state(not current_state)
		AudioManager.play_sfx("wardrobe", 0.1)
		var new_prompt = "BAHAR AAO (UNHIDE)" if not current_state else "CHHUP JAO (HIDE)"
		get_tree().call_group("game_controller", "show_interact_prompt", new_prompt, self)
