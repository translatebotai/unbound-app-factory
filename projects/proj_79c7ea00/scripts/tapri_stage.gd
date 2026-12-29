extends Node3D

const ACTOR_SCRIPT := preload("res://scripts/comedy_actor.gd")

var actors: Dictionary = {}
var cameras: Dictionary = {}

func _ready() -> void:
	_setup_light()
	_build_tapri_set()
	_spawn_actors()
	_setup_cameras()

func _setup_light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.18, 0.16, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.85, 0.72)
	env.ambient_light_energy = 0.65
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, -28, 0)
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)

	var bulb := OmniLight3D.new()
	bulb.position = Vector3(0, 3.0, 0.6)
	bulb.light_color = Color(1.0, 0.78, 0.42)
	bulb.light_energy = 2.4
	bulb.omni_range = 7.5
	add_child(bulb)

func _build_tapri_set() -> void:
	var floor_m := _mat(Color(0.28, 0.25, 0.22), 0.9)
	var wall_m := _mat(Color(0.56, 0.30, 0.22), 0.92)
	var tin_m := _mat(Color(0.45, 0.28, 0.20), 0.6, 0.35)
	var wood_m := _mat(Color(0.42, 0.24, 0.12), 0.82)

	add_child(_box(Vector3(9.0, 0.2, 8.0), Vector3(0, -0.1, 0), floor_m))
	add_child(_box(Vector3(9.0, 3.6, 0.25), Vector3(0, 1.8, -3.5), wall_m))
	add_child(_box(Vector3(0.25, 3.6, 8.0), Vector3(-4.2, 1.8, 0), wall_m))
	add_child(_box(Vector3(9.4, 0.2, 8.4), Vector3(0, 3.6, 0), tin_m))

	# Chai counter + ketli + bench
	add_child(_box(Vector3(3.4, 1.05, 0.85), Vector3(0, 0.52, -0.7), wood_m))
	add_child(_box(Vector3(2.2, 0.48, 0.55), Vector3(0, 0.24, 1.45), wood_m))

	var sign_lbl := Label3D.new()
	sign_lbl.text = "SHARMA JI KI CHAI TAPRI"
	sign_lbl.font_size = 42
	sign_lbl.modulate = Color(1.0, 0.88, 0.28)
	sign_lbl.position = Vector3(0, 2.95, -3.32)
	add_child(sign_lbl)

func _spawn_actors() -> void:
	var babu := ACTOR_SCRIPT.new()
	babu.setup("Babuji", 0)
	babu.position = Vector3(-1.1, 0.0, 0.2)
	babu.rotation_degrees.y = 22.0
	add_child(babu)
	actors["babu"] = babu

	var tapri_wala := ACTOR_SCRIPT.new()
	tapri_wala.setup("Tapri Wala", 1)
	tapri_wala.position = Vector3(0.8, 0.0, -1.35)
	tapri_wala.rotation_degrees.y = 180.0
	add_child(tapri_wala)
	actors["wala"] = tapri_wala

	var ladka := ACTOR_SCRIPT.new()
	ladka.setup("Raju", 2)
	ladka.position = Vector3(1.55, 0.0, 0.55)
	ladka.rotation_degrees.y = -35.0
	add_child(ladka)
	actors["raju"] = ladka

func _setup_cameras() -> void:
	cameras["wide"] = _make_cam(Vector3(0.0, 2.05, 5.4), Vector3(0.0, 1.35, -0.5), 54.0)
	cameras["babu"] = _make_cam(Vector3(-0.6, 1.65, 2.5), Vector3(-1.1, 1.48, 0.2), 42.0)
	cameras["wala"] = _make_cam(Vector3(0.4, 1.62, 0.6), Vector3(0.8, 1.45, -1.35), 42.0)
	cameras["raju"] = _make_cam(Vector3(0.8, 1.62, 2.7), Vector3(1.55, 1.48, 0.55), 42.0)
	(cameras["wide"] as Camera3D).current = true

func set_camera(cam_key: String) -> void:
	if not cameras.has(cam_key):
		return
	for k in cameras.keys():
		(cameras[k] as Camera3D).current = (k == cam_key)

func _make_cam(pos: Vector3, target: Vector3, fov: float) -> Camera3D:
	var c := Camera3D.new()
	c.position = pos
	c.fov = fov
	add_child(c)
	c.look_at(target, Vector3.UP)
	return c

func _mat(col: Color, rough: float, met: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = met
	return m

func _box(sz: Vector3, pos: Vector3, m: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	return mi
