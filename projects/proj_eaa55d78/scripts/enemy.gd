extends Node3D

var target: Node3D
var speed := 1.55
var alert := 0.0
var patrol_points := [Vector3(-8,0,-8),Vector3(8,0,-8),Vector3(8,0,8),Vector3(-8,0,8),Vector3(1,4,-5)]
var patrol_index := 0
var limbs: Array[Node3D] = []
var phase := 0.0
var last_noise := Vector3.ZERO

func _ready() -> void:
    _build_body()
    if target and target.has_signal("noise_made"):
        target.noise_made.connect(_on_noise)

func _build_body() -> void:
    var robe := MeshInstance3D.new()
    var cone := CylinderMesh.new()
    cone.top_radius = 0.18
    cone.bottom_radius = 0.68
    cone.height = 1.7
    robe.mesh = cone
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.035,0.012,0.018)
    mat.roughness = 0.95
    mat.uv1_triplanar = true
    mat.uv1_world_triplanar = true
    robe.material_override = mat
    robe.position.y = 1.0
    add_child(robe)
    var head := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.27
    head.mesh = sphere
    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color(0.12,0.10,0.09)
    head.material_override = skin
    head.position.y = 2.0
    add_child(head)
    for side in [-1.0,1.0]:
        var limb := Node3D.new()
        limb.position = Vector3(side*0.48,1.55,0)
        add_child(limb)
        var arm := MeshInstance3D.new()
        var cyl := CylinderMesh.new()
        cyl.top_radius = 0.09
        cyl.bottom_radius = 0.12
        cyl.height = 1.1
        arm.mesh = cyl
        arm.position.y = -0.4
        arm.rotation.z = side * -0.18
        arm.material_override = mat
        limb.add_child(arm)
        limbs.append(limb)
    for side in [-0.2,0.2]:
        var leg := Node3D.new()
        leg.position = Vector3(side,0.45,0)
        add_child(leg)
        var mesh := MeshInstance3D.new()
        var cyl2 := CylinderMesh.new()
        cyl2.top_radius = 0.13
        cyl2.bottom_radius = 0.16
        cyl2.height = 0.9
        mesh.mesh = cyl2
        mesh.position.y = -0.2
        mesh.material_override = mat
        leg.add_child(mesh)
        limbs.append(leg)

func _on_noise(pos: Vector3) -> void:
    last_noise = pos
    alert = maxf(alert, 5.0)

func _process(delta: float) -> void:
    if not target or get_tree().paused:
        return
    phase += delta * 7.0
    for i in range(limbs.size()):
        limbs[i].rotation.x = sin(phase + i * PI) * 0.22
    var to_player := target.global_position - global_position
    var distance := to_player.length()
    var sees := distance < 13.0 and _has_line_of_sight()
    if sees:
        alert = 5.0
    if alert > 0.0:
        alert -= delta
        _move_toward(target.global_position, speed * 1.65, delta)
    else:
        var point: Vector3 = patrol_points[patrol_index]
        if global_position.distance_to(point) < 1.2:
            patrol_index = (patrol_index + 1) % patrol_points.size()
        _move_toward(point, speed, delta)
    SoundManager.set_heartbeat(distance < 8.0)
    if distance < 1.15:
        SoundManager.play("sting")
        if target.has_method("respawn"):
            target.respawn()

func _move_toward(point: Vector3, move_speed: float, delta: float) -> void:
    var flat := point - global_position
    flat.y = 0
    if flat.length() > 0.2:
        global_position += flat.normalized() * move_speed * delta
        look_at(global_position + flat.normalized(), Vector3.UP)

func _has_line_of_sight() -> bool:
    var space := get_world_3d().direct_space_state
    var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP*1.6, target.global_position + Vector3.UP*1.3)
    query.exclude = [self]
    var hit := space.intersect_ray(query)
    return hit.is_empty() or hit.get("collider") == target
