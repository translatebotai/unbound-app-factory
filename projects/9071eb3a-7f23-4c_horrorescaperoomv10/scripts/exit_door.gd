class_name ExitDoor
extends Node3D

## Locked corridor exit door.
## Displays a glowing status beacon (Red = Locked, Green = Ready to Unlock),
## shakes with a metallic rattle when locked, and swings open smoothly into
## bright warm daylight when unlocked with the golden key.

signal door_opened

var is_open: bool = false
var is_unlocked_visual: bool = false

var _hinge: Node3D
var _beacon_mat: StandardMaterial3D
var _beacon_light: OmniLight3D
var _escape_glow_light: OmniLight3D
var _pulse_time: float = 0.0
var _shake_tween: Tween
var _door_body: StaticBody3D


func _ready() -> void:
	_build_visuals()
	set_has_key(false)


func reset_door() -> void:
	is_open = false
	is_unlocked_visual = false
	if _hinge:
		_hinge.rotation = Vector3.ZERO
	if _door_body:
		_door_body.set_collision_layer_value(1, true)
		_door_body.set_collision_mask_value(1, true)
	if _escape_glow_light:
		_escape_glow_light.visible = false
	set_has_key(false)


func set_has_key(has_key: bool) -> void:
	is_unlocked_visual = has_key
	if _beacon_mat and _beacon_light:
		if has_key:
			_beacon_mat.albedo_color = Color(0.24, 0.95, 0.54)
			_beacon_mat.emission = Color(0.18, 1.0, 0.48)
			_beacon_light.light_color = Color(0.25, 1.0, 0.55)
		else:
			_beacon_mat.albedo_color = Color(0.95, 0.22, 0.18)
			_beacon_mat.emission = Color(1.0, 0.18, 0.14)
			_beacon_light.light_color = Color(1.0, 0.22, 0.18)


func try_open(has_key: bool) -> bool:
	if is_open:
		return false
	if not has_key:
		AudioManager.play_sfx("door_locked", 0.05)
		_play_locked_shake()
		return false

	is_open = true
	AudioManager.play_sfx("door_open")
	if _door_body:
		_door_body.set_collision_layer_value(1, false)
		_door_body.set_collision_mask_value(1, false)
	if _escape_glow_light:
		_escape_glow_light.visible = true
		_escape_glow_light.light_energy = 0.2
		var lt := create_tween()
		lt.tween_property(_escape_glow_light, "light_energy", 5.5, 1.1)

	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(_hinge, "rotation:y", deg_to_rad(-102.0), 1.35)
	tw.finished.connect(func() -> void:
		door_opened.emit()
	)
	return true


func _play_locked_shake() -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_tween = create_tween()
	_shake_tween.tween_property(_hinge, "rotation:y", deg_to_rad(2.2), 0.05)
	_shake_tween.tween_property(_hinge, "rotation:y", deg_to_rad(-2.2), 0.06)
	_shake_tween.tween_property(_hinge, "rotation:y", deg_to_rad(1.4), 0.05)
	_shake_tween.tween_property(_hinge, "rotation:y", 0.0, 0.08)


func _process(delta: float) -> void:
	_pulse_time += delta
	if _beacon_light:
		var speed := 3.6 if is_unlocked_visual else 2.2
		_beacon_light.light_energy = 1.45 + sin(_pulse_time * speed) * 0.55


func _build_visuals() -> void:
	var iron_mat := TextureFactory.get_material("iron_metal", Vector3(1, 1, 1))
	var door_mat := TextureFactory.get_material("door_wood", Vector3(0.6, 0.6, 0.6))
	var brass_mat := TextureFactory.get_material("brass")

	# Heavy steel doorframe around doorway (inner opening 1.6m wide x 2.5m high)
	_add_static_box(self, Vector3(-0.92, 1.25, 0.0), Vector3(0.24, 2.55, 0.34), iron_mat)
	_add_static_box(self, Vector3(0.92, 1.25, 0.0), Vector3(0.24, 2.55, 0.34), iron_mat)
	_add_static_box(self, Vector3(0.0, 2.58, 0.0), Vector3(2.08, 0.22, 0.34), iron_mat)

	# Glowing lock status beacon bar above door
	var beacon := MeshInstance3D.new()
	var b_mesh := BoxMesh.new()
	b_mesh.size = Vector3(0.76, 0.14, 0.10)
	beacon.mesh = b_mesh
	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.emission_enabled = true
	_beacon_mat.emission_energy_multiplier = 3.2
	_beacon_mat.roughness = 0.2
	beacon.material_override = _beacon_mat
	beacon.position = Vector3(0.0, 2.86, 0.12)
	add_child(beacon)

	_beacon_light = OmniLight3D.new()
	_beacon_light.omni_range = 4.6
	_beacon_light.light_energy = 1.5
	_beacon_light.shadow_enabled = false
	_beacon_light.position = Vector3(0.0, 2.80, 0.38)
	add_child(_beacon_light)

	# Bright warm escape portal plane right behind the door
	var portal := MeshInstance3D.new()
	var p_mesh := PlaneMesh.new()
	p_mesh.size = Vector2(1.72, 2.48)
	portal.mesh = p_mesh
	var portal_mat := StandardMaterial3D.new()
	portal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	portal_mat.albedo_color = Color(1.0, 0.96, 0.84)
	portal.material_override = portal_mat
	portal.position = Vector3(0.0, 1.24, -0.18)
	portal.rotation.x = PI * 0.5
	add_child(portal)

	_escape_glow_light = OmniLight3D.new()
	_escape_glow_light.light_color = Color(1.0, 0.92, 0.72)
	_escape_glow_light.omni_range = 9.0
	_escape_glow_light.light_energy = 0.2
	_escape_glow_light.visible = false
	_escape_glow_light.position = Vector3(0.0, 1.5, 0.45)
	add_child(_escape_glow_light)

	# Hinged door leaf pivoted at left frame edge (-0.80, 0, 0)
	_hinge = Node3D.new()
	_hinge.position = Vector3(-0.80, 0.0, 0.0)
	add_child(_hinge)

	_door_body = StaticBody3D.new()
	_door_body.position = Vector3(0.80, 1.23, 0.0)
	_hinge.add_child(_door_body)

	var door_mesh := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(1.58, 2.44, 0.10)
	door_mesh.mesh = dm
	door_mesh.material_override = door_mat
	_door_body.add_child(door_mesh)

	var door_col := CollisionShape3D.new()
	var ds := BoxShape3D.new()
	ds.size = Vector3(1.58, 2.44, 0.14)
	door_col.shape = ds
	_door_body.add_child(door_col)

	# Horizontal iron crossbars for scary fortress look
	for y_bar in [0.68, -0.58]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.52, 0.10, 0.14)
		bar.mesh = bm
		bar.material_override = iron_mat
		bar.position = Vector3(0.0, y_bar, 0.0)
		_door_body.add_child(bar)

	# Recessed brass lock plate + handle
	var lock_plate := MeshInstance3D.new()
	var lp := BoxMesh.new()
	lp.size = Vector3(0.14, 0.30, 0.13)
	lock_plate.mesh = lp
	lock_plate.material_override = brass_mat
	lock_plate.position = Vector3(0.58, -0.10, 0.0)
	_door_body.add_child(lock_plate)

	var knob := MeshInstance3D.new()
	var km := SphereMesh.new()
	km.radius = 0.052
	km.height = 0.104
	knob.mesh = km
	knob.material_override = brass_mat
	knob.position = Vector3(0.58, -0.10, 0.095)
	_door_body.add_child(knob)


func _add_static_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	parent.add_child(body)

	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = mat
	body.add_child(mesh)

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	body.add_child(col)
