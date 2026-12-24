extends Node3D
class_name HaveliWorld

var materials := {}
var player: HaveliPlayer
var enemy: Node3D
var objective_label: Label
var inventory := {"study_key": false, "master_key": false, "crowbar": false}
var exit_open := false

func build(p: HaveliPlayer) -> void:
    player = p
    _make_materials()
    _environment()
    _floor(Vector3(0, -0.2, 0), Vector3(24, 0.4, 26), "stone")
    _walls()
    _rooms()
    _stairs()
    _lanterns()
    _props()
    _items()
    _exit_gate()
    _spawn_enemy()

func _make_materials() -> void:
    materials["stone"] = _material(Color(0.19,0.17,0.15), 0.95)
    materials["wood"] = _material(Color(0.20,0.095,0.035), 0.85)
    materials["dark"] = _material(Color(0.035,0.027,0.025), 0.9)
    materials["metal"] = _material(Color(0.25,0.19,0.09), 0.45, 0.8)
    materials["cloth"] = _material(Color(0.25,0.025,0.025), 0.95)
    materials["mattress"] = _material(Color(0.34,0.29,0.23), 0.95)
    materials["gold"] = _material(Color(0.75,0.48,0.12), 0.35, 0.75)

func _material(color: Color, rough: float, metallic: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    m.metallic = metallic
    m.uv1_triplanar = true
    m.uv1_world_triplanar = true
    var albedo_noise := NoiseTexture2D.new()
    var albedo_source := FastNoiseLite.new()
    albedo_source.noise_type = FastNoiseLite.TYPE_SIMPLEX
    albedo_source.frequency = 0.055
    albedo_noise.noise = albedo_source
    albedo_noise.width = 256
    albedo_noise.height = 256
    m.albedo_texture = albedo_noise
    var normal_noise := NoiseTexture2D.new()
    var normal_source := FastNoiseLite.new()
    normal_source.noise_type = FastNoiseLite.TYPE_SIMPLEX
    normal_source.frequency = 0.12
    normal_noise.noise = normal_source
    normal_noise.as_normal_map = true
    normal_noise.bump_strength = 0.12
    normal_noise.width = 256
    normal_noise.height = 256
    m.normal_enabled = true
    m.normal_texture = normal_noise
    return m

func _environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.13,0.12,0.12)
    env.ambient_light_energy = 0.22
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.09,0.075,0.07)
    env.fog_density = 0.018
    world.environment = env
    add_child(world)

func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, collision := true) -> MeshInstance3D:
    var mesh := MeshInstance3D.new()
    var shape := BoxMesh.new()
    shape.size = size
    mesh.mesh = shape
    mesh.material_override = mat
    mesh.position = pos
    parent.add_child(mesh)
    if collision:
        var body := StaticBody3D.new()
        body.position = pos
        var cs := CollisionShape3D.new()
        var bs := BoxShape3D.new()
        bs.size = size
        cs.shape = bs
        body.add_child(cs)
        add_child(body)
        mesh.set_meta("body", body)
    return mesh

func _floor(pos: Vector3, size: Vector3, mat: String) -> void:
    _box(self, pos, size, materials[mat])

func _walls() -> void:
    # Exterior shell with open doorways between connected rooms.
    _box(self, Vector3(0,2.0,-13), Vector3(24,4,0.45), materials["stone"])
    _box(self, Vector3(-12,2,0), Vector3(0.45,4,26), materials["stone"])
    _box(self, Vector3(12,2,0), Vector3(0.45,4,26), materials["stone"])
    _box(self, Vector3(0,2,13), Vector3(24,4,0.45), materials["stone"])
    # Internal partitions, leaving wide passages.
    _box(self, Vector3(-4.2,2,-5), Vector3(0.4,4,8), materials["stone"])
    _box(self, Vector3(4.2,2,-5), Vector3(0.4,4,8), materials["stone"])
    _box(self, Vector3(-4.2,2,5), Vector3(0.4,4,8), materials["stone"])
    _box(self, Vector3(4.2,2,5), Vector3(0.4,4,8), materials["stone"])
    # Ceiling slabs are split around the stairwell.
    _box(self, Vector3(-6,4.1,0), Vector3(12,0.35,26), materials["dark"])
    _box(self, Vector3(6,4.1,0), Vector3(12,0.35,26), materials["dark"])
    _box(self, Vector3(0,4.1,-8), Vector3(12,0.35,10), materials["dark"])
    _box(self, Vector3(0,4.1,8), Vector3(12,0.35,10), materials["dark"])

func _rooms() -> void:
    _box(self, Vector3(-8,0.08,-8), Vector3(7.5,0.16,9), materials["wood"], false)
    _box(self, Vector3(8,0.08,-8), Vector3(7.5,0.16,9), materials["wood"], false)
    _box(self, Vector3(-8,0.08,8), Vector3(7.5,0.16,9), materials["wood"], false)
    _box(self, Vector3(8,0.08,8), Vector3(7.5,0.16,9), materials["wood"], false)
    _box(self, Vector3(0,4.35,0), Vector3(23.5,0.3,25.5), materials["dark"], false)

func _stairs() -> void:
    # Ascending steps plus a continuous invisible ramp collision for reliable mobile movement.
    for i in range(12):
        var step := _box(self, Vector3(1.0, 0.18 + i*0.31, 5.0 - i*0.72), Vector3(3.0,0.36,0.82), materials["wood"])
        step.rotation.z = 0.0
    var ramp := StaticBody3D.new()
    ramp.position = Vector3(1.0, 2.0, 0.8)
    ramp.rotation.x = deg_to_rad(-22.5)
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(3.0,0.25,9.2)
    cs.shape = shape
    ramp.add_child(cs)
    add_child(ramp)
    _box(self, Vector3(1,4.1,-3.4), Vector3(3.5,0.25,0.4), materials["wood"])
    # Upper study floor, ceiling and parapet/railings.
    _box(self, Vector3(1,3.85,-4.4), Vector3(8,0.35,8), materials["wood"])
    _box(self, Vector3(1,7.5,-4.4), Vector3(8,0.3,8), materials["dark"])
    _box(self, Vector3(-3,4.7,-4.4), Vector3(0.18,1.5,8), materials["wood"])
    _box(self, Vector3(5,4.7,-4.4), Vector3(0.18,1.5,8), materials["wood"])
    _box(self, Vector3(1,4.7,-8.3), Vector3(8,1.5,0.18), materials["wood"])

func _lanterns() -> void:
    for pos in [Vector3(-10,2.7,-9),Vector3(10,2.7,-9),Vector3(-10,2.7,8),Vector3(10,2.7,8),Vector3(0,2.8,0),Vector3(2,6.5,-5)]:
        var body := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 0.16
        sphere.height = 0.32
        body.mesh = sphere
        body.material_override = materials["gold"]
        body.position = pos
        add_child(body)
        var light := OmniLight3D.new()
        light.position = pos
        light.light_color = Color(1.0,0.48,0.18)
        light.light_energy = 1.15
        light.omni_range = 8.5
        light.shadow_enabled = true
        add_child(light)
        var timer := Timer.new()
        timer.wait_time = randf_range(0.08,0.22)
        timer.autostart = true
        timer.timeout.connect(func(): light.light_energy = randf_range(0.65,1.25))
        add_child(timer)

func _props() -> void:
    # Bed assembly: posts, rails, mattress, blanket, and two pillows.
    var bed := Node3D.new()
    bed.position = Vector3(-8,0,-8)
    add_child(bed)
    _box(bed, Vector3(0,0.55,0), Vector3(3.4,0.25,4.4), materials["wood"])
    _box(bed, Vector3(0,0.83,0), Vector3(3.15,0.35,4.1), materials["mattress"])
    _box(bed, Vector3(0,1.05,0.8), Vector3(3.05,0.12,2.3), materials["cloth"], false)
    for x in [-1.55,1.55]:
        for z in [-2.0,2.0]:
            _box(bed, Vector3(x,1.15,z), Vector3(0.16,2.3,0.16), materials["wood"])
    for x in [-0.72,0.72]:
        var pillow := _box(bed, Vector3(x,1.1,-1.45), Vector3(1.0,0.22,0.72), materials["mattress"], false)
        pillow.rotation.y = 0.08
    # Table and chair multi-part.
    var table := Node3D.new()
    table.position = Vector3(8,0,7)
    add_child(table)
    _box(table, Vector3(0,1.1,0), Vector3(2.4,0.18,1.5), materials["wood"])
    for x in [-1.0,1.0]:
        for z in [-0.55,0.55]:
            _box(table, Vector3(x,0.55,z), Vector3(0.16,1.1,0.16), materials["wood"])
    var chair := Node3D.new()
    chair.position = Vector3(6.1,0,7)
    add_child(chair)
    _box(chair, Vector3(0,0.65,0), Vector3(0.9,0.16,0.9), materials["wood"])
    _box(chair, Vector3(0,1.25,0.38), Vector3(0.9,1.2,0.16), materials["wood"])
    for x in [-0.34,0.34]:
        for z in [-0.34,0.34]:
            _box(chair, Vector3(x,0.32,z), Vector3(0.12,0.65,0.12), materials["wood"])
    # Wardrobe with doors, used as hiding interaction.
    var wardrobe := Node3D.new()
    wardrobe.position = Vector3(-9,0,7)
    wardrobe.set_meta("hide_spot", true)
    add_child(wardrobe)
    _box(wardrobe, Vector3(0,1.4,0), Vector3(2.0,2.8,0.9), materials["wood"])
    _box(wardrobe, Vector3(-0.48,1.4,-0.48), Vector3(0.92,2.55,0.08), materials["dark"])
    _box(wardrobe, Vector3(0.48,1.4,-0.48), Vector3(0.92,2.55,0.08), materials["dark"])
    _box(wardrobe, Vector3(-0.48,1.4,-0.55), Vector3(0.9,2.5,0.07), materials["wood"])
    _box(wardrobe, Vector3(0.48,1.4,-0.55), Vector3(0.9,2.5,0.07), materials["wood"])
    _box(wardrobe, Vector3(-0.1,1.4,-0.62), Vector3(0.06,0.18,0.06), materials["gold"], false)
    _box(wardrobe, Vector3(0.1,1.4,-0.62), Vector3(0.06,0.18,0.06), materials["gold"], false)
    # Hinged doors in the hall, connected to a pivot so they swing.
    _door(Vector3(-4.1,0,-1.0), 1.7, 2.9)
    _door(Vector3(4.1,0,2.0), 1.7, 2.9)

func _door(pos: Vector3, width: float, height: float) -> void:
    var pivot := Node3D.new()
    pivot.position = pos
    add_child(pivot)
    _box(pivot, Vector3(width*0.5,height*0.5,0), Vector3(width,height,0.16), materials["wood"])
    _box(pivot, Vector3(width*0.5,height*0.5,-0.1), Vector3(width-0.28,height-0.3,0.08), materials["dark"], false)
    _box(pivot, Vector3(width-0.2,height*0.5,-0.2), Vector3(0.07,0.2,0.08), materials["gold"], false)
    var area := Area3D.new()
    area.position = Vector3(width*0.5,height*0.5,0)
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = Vector3(width,height,0.5)
    cs.shape = bs
    area.add_child(cs)
    pivot.add_child(area)
    area.set_meta("door_pivot", pivot)
    area.set_meta("opened", false)
    area.add_to_group("interactables")
    area.set_script(load("res://scripts/door.gd"))

func _items() -> void:
    _pickup("Study Key", Vector3(8,0.65,-8), "study_key")
    _pickup("Master Key", Vector3(1,4.55,-5.8), "master_key")
    _pickup("Crowbar", Vector3(2.5,4.55,-3.3), "crowbar")

func _pickup(label: String, pos: Vector3, item_id: String) -> void:
    var item := Area3D.new()
    item.position = pos
    item.set_script(load("res://scripts/pickup.gd"))
    item.set_meta("item_name", label)
    item.set_meta("item_id", item_id)
    var mesh := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.18
    mesh.mesh = sphere
    mesh.material_override = materials["gold"]
    item.add_child(mesh)
    var cs := CollisionShape3D.new()
    var shape := SphereShape3D.new()
    shape.radius = 0.8
    cs.shape = shape
    item.add_child(cs)
    add_child(item)

func _exit_gate() -> void:
    var gate := StaticBody3D.new()
    gate.position = Vector3(0,1.5,12.55)
    gate.set_script(load("res://scripts/exit_gate.gd"))
    var frame_mat: Material = materials["metal"]
    for x in [-1.3,1.3]:
        _box(gate, Vector3(x,0,0), Vector3(0.22,3.2,0.3), frame_mat, false)
    _box(gate, Vector3(0,1.5,0), Vector3(2.8,0.18,0.3), frame_mat, false)
    for x in [-1.0,-0.5,0,0.5,1.0]:
        _box(gate, Vector3(x,0,0), Vector3(0.08,3.0,0.12), frame_mat, false)
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = Vector3(2.8,3.0,0.3)
    cs.shape = bs
    gate.add_child(cs)
    add_child(gate)

func _spawn_enemy() -> void:
    enemy = Node3D.new()
    enemy.position = Vector3(0,0,0)
    enemy.set_script(load("res://scripts/enemy.gd"))
    enemy.set("target", player)
    add_child(enemy)
