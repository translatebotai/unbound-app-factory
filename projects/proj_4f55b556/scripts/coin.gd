extends Area3D
## Spinning golden temple coin with floating bob, shimmer glow, and burst FX.

signal collected(coin_node: Area3D)

@export var spin_speed: float = 2.8
@export var bob_amplitude: float = 0.22
@export var bob_speed: float = 3.0

var _base_y: float = 0.0
var _time: float = 0.0
var _collected: bool = false

@onready var _mesh: MeshInstance3D = $CoinMesh


func _ready() -> void:
	_base_y = global_position.y
	_time = randf_range(0.0, TAU)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _collected:
		return
	_time += delta
	if _mesh:
		_mesh.rotation.y += spin_speed * delta
	global_position.y = _base_y + sin(_time * bob_speed) * bob_amplitude


func _on_body_entered(body: Node3D) -> void:
	if _collected:
		return
	if not body.is_in_group("player"):
		return
	_collected = true
	set_deferred("monitoring", false)
	_spawn_burst()
	collected.emit(self)

	if _mesh:
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(_mesh, "scale", Vector3.ONE * 1.55, 0.14)
		tween.tween_property(_mesh, "position:y", 0.9, 0.18)
		tween.tween_property(_mesh, "scale", Vector3.ZERO, 0.12).set_delay(0.10)
		tween.finished.connect(queue_free)
	else:
		queue_free()


func _spawn_burst() -> void:
	var particles := CPUParticles3D.new()
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.amount = 14
	particles.lifetime = 0.55
	particles.speed_scale = 1.2
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.2
	particles.direction = Vector3.UP
	particles.spread = 70.0
	particles.initial_velocity_min = 2.6
	particles.initial_velocity_max = 5.4
	particles.gravity = Vector3(0.0, -9.8, 0.0)
	particles.scale_amount_min = 0.08
	particles.scale_amount_max = 0.16

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.86, 0.25, 1.0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	mesh.material = mat
	particles.mesh = mesh

	get_parent().add_child(particles)
	particles.global_position = global_position
	particles.emitting = true

	var cleanup := get_tree().create_timer(0.8)
	cleanup.timeout.connect(particles.queue_free)