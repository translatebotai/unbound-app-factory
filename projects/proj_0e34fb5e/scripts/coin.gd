extends Area3D

signal coin_collected(coin_node)

func _ready():
	body_entered.connect(_on_body_entered)

func _process(delta: float):
	rotate_y(deg_to_rad(120) * delta)

func _on_body_entered(body: Node3D):
	if body.is_in_group("player"):
		emit_signal("coin_collected", self)
		queue_free()