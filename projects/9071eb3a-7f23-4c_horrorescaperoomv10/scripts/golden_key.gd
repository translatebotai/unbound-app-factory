class_name GoldenKey
extends Node3D

## Glowing 3D golden key placed on the wooden table.
## Rotates and floats softly, radiates a warm golden pulse, and supports pickup.

signal picked_up

var is_collected: bool = false
var _base_y: float = 0.0
var _time: float = 0.0
var _pivot: Node3D
var _glow_light: OmniLight3D
var _particles: CPUParticles3D


func _ready() -> void:
	_base_y = position.y
	_build_visuals()


func reset_key() -> void:
	is_collected = false
	visible = true
	position.y = _base_y
	if _glow_light:
		_glow_light.visible = true
	if _particles:
		_particles.emitting = true


func collect() -> void:
	if is_collected:
		return
	is_collected = true
	AudioManager.play_sfx("key_pickup")
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "scale", Vector3.ONE * 1.35, 0.16)
	tw.tween_property(self, "position:y", _base_y + 0.45, 0.22)
	tw.chain().tween_callback(func() -> void:
		visible = false
		scale = Vector3.ONE
		if _particles:
			_particles.emitting = false
		picked_up.emit()
	)


func _process(delta: float) -> void:
	if is_collected:
		return
	_time += delta
	if _pivot:
		_pivot.rotation.y += delta * 1.65
		_pivot.position.y = sin(_time * 2.8) * 0.045
	if _glow_light:
		_glow_light.light_energy = 1.7 + sin(_time * 4.2) * 0.42


func _build_visuals() -> void:
	var gold_mat := TextureFactory.get_material("gold_key")

	_pivot = Node3D.new()
	_pivot.rotation.x = deg_to_rad(-16.0)
	add_child(_pivot)

	# Key bow (ornate ring)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.055
	torus.outer_radius = 0.105
	torus.rings = 18
	torus.ring_segments = 10
	ring.mesh = torus
	ring.material_override = gold_mat
	ring.position = Vector3(-0.16, 0.0, 0.0)
	ring.rotation.x = PI * 0.5
	_pivot.add_child(ring)

	# Inner diamond cross inside bow
	var cross := MeshInstance3D.new()
	var cross_mesh := BoxMesh.new()
	cross_mesh.size = Vector3(0.032, 0.025, 0.115)
	cross.mesh = cross_mesh
	cross.material_override = gold_mat
	cross.position = Vector3(-0.16, 0.0, 0.0)
	_pivot.add_child(cross)

	# Key shaft
	var shaft := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.022
	cyl.bottom_radius = 0.022
	cyl.height = 0.34
	cyl.radial_segments = 10
	shaft.mesh = cyl
	shaft.material_override = gold_mat
	shaft.rotation.z = PI * 0.5
	shaft.position = Vector3(0.07, 0.0, 0.0)
	_pivot.add_child(shaft)

	# Decorative collar ring
	var collar := MeshInstance3D.new()
	var collar_mesh := CylinderMesh.new()
	collar_mesh.top_radius = 0.036
	collar_mesh.bottom_radius = 0.036
	collar_mesh.height = 0.035
	collar_mesh.radial_segments = 10
	collar.mesh = collar_mesh
	collar.material_override = gold_mat
	collar.rotation.z = PI * 0.5
	collar.position = Vector3(-0.04, 0.0, 0.0)
	_pivot.add_child(collar)

	# Key teeth bits
	var tooth_a := MeshInstance3D.new()
	var ta_mesh := BoxMesh.new()
	ta_mesh.size = Vector3(0.042, 0.03, 0.095)
	tooth_a.mesh = ta_mesh
	tooth_a.material_override = gold_mat
	tooth_a.position = Vector3(0.145, 0.0, 0.048)
	_pivot.add_child(tooth_a)

	var tooth_b := MeshInstance3D.new()
	var tb_mesh := BoxMesh.new()
	tb_mesh.size = Vector3(0.042, 0.03, 0.125)
	tooth_b.mesh = tb_mesh
	tooth_b.material_override = gold_mat
	tooth_b.position = Vector3(0.215, 0.0, 0.062)
	_pivot.add_child(tooth_b)

	# Golden beacon OmniLight3D so the key pops immediately in the dark room
	_glow_light = OmniLight3D.new()
	_glow_light.light_color = Color(1.0, 0.80, 0.28)
	_glow_light.light_energy = 1.85
	_glow_light.omni_range = 4.2
	_glow_light.omni_attenuation = 1.35
	_glow_light.shadow_enabled = false
	_glow_light.position = Vector3(0, 0.18, 0)
	add_child(_glow_light)

	# Subtle rising golden sparkle particles (lightweight CPUParticles3D)
	_particles = CPUParticles3D.new()
	_particles.amount = 14
	_particles.lifetime = 1.6
	_particles.preprocess = 0.8
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_particles.emission_sphere_radius = 0.22
	_particles.direction = Vector3(0, 1, 0)
	_particles.spread = 22.0
	_particles.gravity = Vector3(0, 0.08, 0)
	_particles.initial_velocity_min = 0.12
	_particles.initial_velocity_max = 0.28
	_particles.scale_amount_min = 0.018
	_particles.scale_amount_max = 0.034

	var p_mesh := BoxMesh.new()
	p_mesh.size = Vector3(1, 1, 1)
	var p_mat := StandardMaterial3D.new()
	p_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p_mat.albedo_color = Color(1.0, 0.88, 0.42, 0.9)
	p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p_mesh.material = p_mat
	_particles.mesh = p_mesh
	add_child(_particles)
