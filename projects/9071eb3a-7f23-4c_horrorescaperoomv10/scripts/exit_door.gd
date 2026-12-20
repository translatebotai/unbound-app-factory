extends Area3D

signal door_interacted

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body.name == "Player":
		door_interacted.emit()

func _on_body_exited(body: Node3D) -> void:
	if body.name == "Player":
		pass
