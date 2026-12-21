extends Area3D

signal collected(coin_node: Node3D)

@export var spin_speed: float = 2.6
@export var bob_height: float = 0.22
@export var bob_speed: float = 3.1

var base_y: float = 0.0
var phase: float = 0.0
var picked: bool = false

func _ready() -> void:
	base_y = position.y
	phase = position.x * 0.45 + position.z * 0.35
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if picked:
		return
	rotation.y += spin_speed * delta
	position.y = base_y + sin(Time.get_ticks_msec() * 0.001 * bob_speed + phase) * bob_height

func _on_body_entered(body: Node3D) -> void:
	if picked:
		return
	if not body.is_in_group("player"):
		return
	picked = true
	set_deferred("monitoring", false)
	collected.emit(self)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector3(1.55, 1.55, 1.55), 0.14)
	tween.tween_property(self, "position:y", position.y + 0.85, 0.16)
	tween.chain().tween_callback(queue_free)