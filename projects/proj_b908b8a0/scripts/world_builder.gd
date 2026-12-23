extends Node3D

var mats := {}

func build(_game: Node) -> void:
	mats["stone"] = _mat(Color(0.16, 0.15, 0.14), 0.92)
	mats["wood"] = _mat(Color(0.12, 0.055, 0.025), 0.8)
	mats["darkwood"] = _mat(Color(0.055, 0.025, 0.015), 0.8)
	mats["gold"] = _mat(Color(0.95, 0.58, 0.08), 0.35, true)
	mats["metal"] = _mat(Color(0.25, 0.27, 0.29), 0.45)
	mats["wall"] = _mat(Color(0.095, 0.085, 0.075), 0.95)
	_build_room()
	_build_furniture()
	_build_lights()

func _mat(color: Color, rough: float, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if glow:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 1.4
	return m

func _static_box(parent: Node3D, name: String, pos: Vector3, size: Vector3, material: Material, collides := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = name
	body.position = pos
	parent.add_child(body)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	body.add_child(mesh)
	if collides:
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
	return body

func _room_box(name: String, pos: Vector3, size: Vector3, material: Material) -> void:
	_static_box(self, name, pos, size, material, true)

func _build_room() -> void:
	# Connected interior: bedroom at south, hall center, storeroom at east.
	_room_box("MainFloor", Vector3(0, -0.25, -7), Vector3(20, 0.5, 38), mats.stone)
	_room_box("Ceiling", Vector3(0, 4.6, -7), Vector3(20, 0.35, 38), mats.darkwood)
	for x in [-10.0, 10.0]:
		_room_box("OuterWall", Vector3(x, 2.15, -7), Vector3(0.5, 4.6, 38), mats.wall)
	for z in [-26.0, 12.0]:
		_room_box("OuterWall", Vector3(0, 2.15, z), Vector3(20, 4.6, 0.5), mats.wall)
	# Bedroom divider with doorway.
	_room_box("BedroomLeftDivider", Vector3(-4.8, 2, 6), Vector3(0.4, 4, 12), mats.wall)
	_room_box("BedroomRightDivider", Vector3(4.8, 2, 6), Vector3(0.4, 4, 12), mats.wall)
	# Storeroom enclosure and entrance.
	_room_box("StoreBack", Vector3(7.2, 2, -18), Vector3(5.6, 4, 0.4), mats.wall)
	_room_box("StoreSide", Vector3(9.8, 2, -14), Vector3(0.4, 4, 8), mats.wall)
	_room_box("StoreSide", Vector3(4.6, 2, -22), Vector3(0.4, 4, 8), mats.wall)
	_room_box("StoreFrontA", Vector3(5.1, 2, -14), Vector3(1.4, 4, 0.4), mats.wall)
	_room_box("StoreFrontB", Vector3(9.2, 2, -14), Vector3(1.2, 4, 0.4), mats.wall)
	# Gate is a collidable heavy door.
	var gate := _static_box(self, "MainExitGate", Vector3(0, 2, -25.55), Vector3(4.2, 4, 0.45), mats.darkwood, true)
	_add_interactable(gate, "gate")
	# Hall pillars, each with collision.
	for z in [-5.0, -11.0, -17.0]:
		for x in [-6.0, 6.0]:
			_static_box(self, "StonePillar", Vector3(x, 2, z), Vector3(0.8, 4, 0.8), mats.stone)
	# Small stair-like raised steps with matching collision.
	for i in range(4):
		var h := 0.25 * float(i + 1)
		_static_box(self, "HallStep", Vector3(0, h * 0.5, -19.0 - float(i) * 1.0), Vector3(4, h, 1), mats.stone)

func _build_furniture() -> void:
	_static_box(self, "BedBase", Vector3(-2.2, 0.45, 7.2), Vector3(3.1, 0.8, 4.2), mats.wood)
	_static_box(self, "BedMattress", Vector3(-2.2, 0.95, 7.2), Vector3(3.0, 0.25, 4.0), mats.wall)
	_static_box(self, "BedHeadboard", Vector3(-2.2, 1.25, 9.25), Vector3(3.2, 1.3, 0.22), mats.darkwood)
	_static_box(self, "BedroomTable", Vector3(2.2, 0.75, 7.2), Vector3(2.0, 1.5, 1.3), mats.wood)
	var fuse := _pickup("Fuse", Vector3(2.2, 1.62, 7.15), "fuse", mats.gold)
	fuse.name = "GlowingFuse"
	# Two wardrobes with hide and exit interaction points.
	for x in [-7.8, 7.8]:
		var wardrobe := _static_box(self, "WoodenAlmirah", Vector3(x, 1.6, -4.0), Vector3(1.6, 3.2, 1.0), mats.darkwood)
		wardrobe.add_to_group("furniture")
		var hide_point := Node3D.new()
		hide_point.name = "HideZone"
		hide_point.position = Vector3(x, 0, 0.9)
		wardrobe.add_child(hide_point)
		_add_interactable(hide_point, "hide")
		var exit_point := Node3D.new()
		exit_point.name = "ExitZone"
		exit_point.position = Vector3(x, 0, -0.9)
		wardrobe.add_child(exit_point)
		_add_interactable(exit_point, "exit_hide")
	# Power switch box in hall.
	var power := _static_box(self, "PowerSwitch", Vector3(-3.4, 1.5, -10.5), Vector3(0.8, 1.1, 0.35), mats.metal, true)
	_add_interactable(power, "power")
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.position = Vector3(0, 0.4, 0.25)
	lamp.light_color = Color(1.0, 0.65, 0.25)
	lamp.light_energy = 0.0
	lamp.omni_range = 8.0
	lamp.shadow_enabled = false
	power.add_child(lamp)
	# Golden key in storeroom.
	var key := _pickup("GoldenMainGateKey", Vector3(7.2, 0.65, -19.0), "key", mats.gold)
	key.name = "GoldenMainGateKey"

func _pickup(label: String, pos: Vector3, kind: String, material: Material) -> Node3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	add_child(body)
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	mesh.mesh = sphere
	mesh.material_override = material
	body.add_child(mesh)
	var shape_node := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.45
	shape_node.shape = shape
	body.add_child(shape_node)
	_add_interactable(body, kind)
	return body

func _add_interactable(node: Node3D, kind: String) -> void:
	node.add_to_group("interactables")
	node.set_meta("kind", kind)

func _build_lights() -> void:
	var ambient := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.11, 0.10, 0.13)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambient.environment = env
	add_child(ambient)
	for pos in [Vector3(0, 3.9, 7), Vector3(0, 3.9, -5), Vector3(0, 3.9, -14), Vector3(7, 3.9, -20)]:
		var lantern := OmniLight3D.new()
		lantern.position = pos
		lantern.light_color = Color(1.0, 0.55, 0.25)
		lantern.light_energy = 0.55
		lantern.omni_range = 7.0
		lantern.shadow_enabled = false
		add_child(lantern)
