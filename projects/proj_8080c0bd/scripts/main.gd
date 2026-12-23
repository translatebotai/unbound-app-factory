extends Node3D
const PlayerScript = preload("res://scripts/player.gd")
var player: CharacterBody3D
var ghost: Node3D
var ghost_dir: int = 1
var ghost_chase: bool = false
var has_fuse: bool = false
var has_key: bool = false
var day: int = 1
var hiders: Array = []
var doors: Array = []
var items: Array = []
var tts: Array = []
var voice: AudioStreamPlayer
var sub_lbl: Label
var hud_lbl: Label
var joy_knob: Control
var joy_tid: int = -1
var joy_ctr: Vector2 = Vector2.ZERO
func _ready() -> void:
	Engine.max_fps = 60
	get_tree().paused = false
	_setup_env()
	_build_haveli()
	player = CharacterBody3D.new()
	player.set_script(PlayerScript)
	player.position = Vector3(0, 0.05, 1.6)
	add_child(player)
	ghost = _glb("res://assets/models/enemy_monster.glb", Vector3(0.95, 0.95, 0.95), Color(0.55, 0.1, 0.1), Vector3(0.7, 1.9, 0.7))
	ghost.position = Vector3(-3.8, 0.0, -5.0)
	add_child(ghost)
	voice = AudioStreamPlayer.new()
	add_child(voice)
	_build_hud()
	_load_tts()
	say_id("intro")
func _setup_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.14, 0.12, 0.18)
	env.fog_enabled = true
	env.fog_light_color = Color(0.04, 0.04, 0.07)
	env.fog_density = 0.055
	env.volumetric_fog_enabled = false
	we.environment = env
	add_child(we)
func _glb(path: String, sc: Vector3, fb_col: Color, fb_sz: Vector3) -> Node3D:
	if ResourceLoader.exists(path):
		var r = load(path)
		if r is PackedScene:
			var inst = r.instantiate()
			inst.scale = sc
			return inst
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = fb_sz
	var mat := StandardMaterial3D.new()
	mat.albedo_color = fb_col; mat.roughness = 0.85
	b.material = mat; m.mesh = b; m.position.y = fb_sz.y * 0.5
	return m
func _box(pos: Vector3, sz: Vector3, col: Color) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = sz
	cs.shape = bs; sb.add_child(cs)
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	var mat := StandardMaterial3D.new(); mat.albedo_color = col; mat.roughness = 0.9
	bm.material = mat; m.mesh = bm; sb.add_child(m)
	add_child(sb)
	return sb
func _door(pos: Vector3, rot_y: float, is_exit: bool) -> void:
	var piv := Node3D.new(); piv.position = pos; piv.rotation.y = rot_y; add_child(piv)
	var vis := _glb("res://assets/models/door_wood.glb", Vector3(1, 1, 1), Color(0.32, 0.16, 0.08) if not is_exit else Color(0.55, 0.42, 0.1), Vector3(1.75, 2.25, 0.14))
	vis.position = Vector3(0.875, 0, 0); piv.add_child(vis)
	var sb := StaticBody3D.new(); sb.position = Vector3(0.875, 1.12, 0)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.75, 2.25, 0.16); cs.shape = bs
	sb.add_child(cs); sb.set_meta("act", "door"); sb.set_meta("piv", piv); sb.set_meta("open", false); sb.set_meta("exit", is_exit)
	piv.add_child(sb); doors.append(sb)
func _build_haveli() -> void:
	var wc := Color(0.24, 0.19, 0.16)
	var walls := [
		[Vector3(0,-0.15,-5),Vector3(13,0.3,17),Color(0.14,0.11,0.09)],
		[Vector3(0,3.35,-5),Vector3(13,0.3,17),Color(0.09,0.08,0.08)],
		[Vector3(0,1.6,3),Vector3(6.3,3.2,0.3),wc],[Vector3(-3,1.6,0),Vector3(0.3,3.2,6.3),wc],[Vector3(3,1.6,0),Vector3(0.3,3.2,6.3),wc],
		[Vector3(-3.45,1.6,-3),Vector3(5.1,3.2,0.3),wc],[Vector3(3.45,1.6,-3),Vector3(5.1,3.2,0.3),wc],[Vector3(0,2.75,-3),Vector3(1.8,0.9,0.3),wc],
		[Vector3(-6,1.6,-5),Vector3(0.3,3.2,4.3),wc],[Vector3(6,1.6,-5),Vector3(0.3,3.2,4.3),wc],
		[Vector3(-5.45,1.6,-7),Vector3(1.1,3.2,0.3),wc],[Vector3(0,1.6,-7),Vector3(6.2,3.2,0.3),wc],[Vector3(5.45,1.6,-7),Vector3(1.1,3.2,0.3),wc],
		[Vector3(-4,2.75,-7),Vector3(1.8,0.9,0.3),wc],[Vector3(4,2.75,-7),Vector3(1.8,0.9,0.3),wc],
		[Vector3(-6,1.6,-10),Vector3(0.3,3.2,6.3),wc],[Vector3(-2,1.6,-10),Vector3(0.3,3.2,6.3),wc],[Vector3(-4,1.6,-13),Vector3(4.3,3.2,0.3),wc],
		[Vector3(2,1.6,-10),Vector3(0.3,3.2,6.3),wc],[Vector3(6,1.6,-10),Vector3(0.3,3.2,6.3),wc],[Vector3(4,1.6,-13),Vector3(4.3,3.2,0.3),wc]]
	for w in walls: _box(w[0], w[1], w[2])
	for lp in [Vector3(0,2.8,0.2), Vector3(0,2.8,-5), Vector3(-4,2.8,-10), Vector3(4,2.8,-10)]:
		var ol := OmniLight3D.new(); ol.position = lp; ol.shadow_enabled = false; ol.omni_range = 8.0; ol.light_energy = 0.7; ol.light_color = Color(1.0, 0.72, 0.45); add_child(ol)
	_door(Vector3(-0.88, 0, -3), 0, false); _door(Vector3(-4.88, 0, -7), 0, false); _door(Vector3(3.12, 0, -7), 0, false); _door(Vector3(3.12, 0, -12.6), 0, true)
	var bed := _glb("res://assets/models/bed_hide.glb", Vector3(1,1,1), Color(0.28,0.12,0.12), Vector3(1.3,0.6,2.1)); bed.position = Vector3(-2.0, 0, 1.1); add_child(bed)
	for hp in [Vector3(2.3, 0, 0.1), Vector3(5.3, 0, -5.8)]:
		var al := _glb("res://assets/models/wardrobe_hide.glb", Vector3(1,1,1), Color(0.26,0.14,0.07), Vector3(1.1,2.2,0.8)); al.position = hp; al.rotation.y = -PI*0.5; add_child(al); hiders.append(hp)
	_box(Vector3(-4.0, 0.42, -11.4), Vector3(1.8, 0.84, 0.9), Color(0.28, 0.16, 0.08))
	for it in [["fuse", Vector3(-4.45, 0.96, -11.4), Color(0.2, 0.85, 1.0)], ["key", Vector3(-3.55, 0.96, -11.4), Color(1.0, 0.82, 0.15)]]:
		var n := _glb("res://assets/models/key_gold.glb" if it[0] == "key" else "res://assets/models/coin_gold.glb", Vector3(0.8,0.8,0.8), it[2], Vector3(0.26,0.18,0.26))
		n.position = it[1]; n.set_meta("item", it[0]); add_child(n); items.append(n)
func _physics_process(delta: float) -> void:
	if not is_instance_valid(ghost) or not is_instance_valid(player): return
	var dist := ghost.global_position.distance_to(player.global_position)
	if not player.is_hidden and dist < 6.4:
		if not ghost_chase: say_id("ghost")
		ghost_chase = true
	elif player.is_hidden or dist > 8.6:
		ghost_chase = false
	var tgt := player.global_position if ghost_chase else Vector3(4.3 * ghost_dir, 0, -5.0)
	var spd := 2.45 if ghost_chase else 1.45
	var mv := tgt - ghost.global_position; mv.y = 0
	if mv.length() > 0.25:
		ghost.global_position += mv.normalized() * spd * delta
		ghost.look_at(ghost.global_position + mv.normalized(), Vector3.UP)
	elif not ghost_chase: ghost_dir *= -1
	if not player.is_hidden and dist < 1.1:
		day = 1 if day >= 5 else day + 1
		player.global_position = Vector3(0, 0.05, 1.6); ghost.global_position = Vector3(-4.0, 0, -5.0)
		ghost_chase = false; _upd_hud(); say_id("intro")
func _build_hud() -> void:
	var cl := CanvasLayer.new(); cl.layer = 10; cl.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(cl)
	var look := Control.new(); look.anchor_left = 0.45; look.anchor_right = 1; look.anchor_bottom = 1; look.mouse_filter = Control.MOUSE_FILTER_PASS
	look.gui_input.connect(func(e):
		if e is InputEventScreenDrag: player.look_delta(e.relative * 0.0045)
		elif e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not DisplayServer.is_touchscreen_available(): player.look_delta(e.relative * 0.004))
	cl.add_child(look)
	var jp := Panel.new(); jp.position = Vector2(36, 480); jp.size = Vector2(180, 180); jp.mouse_filter = Control.MOUSE_FILTER_PASS
	joy_knob = ColorRect.new(); joy_knob.size = Vector2(56, 56); joy_knob.color = Color(1,1,1,0.55); joy_knob.position = Vector2(62, 62); joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE; jp.add_child(joy_knob)
	joy_ctr = Vector2(90, 90)
	jp.gui_input.connect(func(e):
		if e is InputEventScreenTouch:
			if e.pressed and joy_tid == -1: joy_tid = e.index
			elif not e.pressed and e.index == joy_tid: joy_tid = -1; player.joy_vec = Vector2.ZERO; joy_knob.position = joy_ctr - Vector2(28, 28)
		elif e is InputEventScreenDrag and e.index == joy_tid:
			var d: Vector2 = (e.position - joy_ctr).limit_length(62.0); player.joy_vec = d / 62.0; joy_knob.position = joy_ctr + d - Vector2(28, 28)
		elif e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not DisplayServer.is_touchscreen_available():
			var d: Vector2 = (e.position - joy_ctr).limit_length(62.0); player.joy_vec = d / 62.0; joy_knob.position = joy_ctr + d - Vector2(28, 28))
	cl.add_child(jp)
	for bi in [["TORCH", Vector2(1080, 440), func(): player.toggle_torch()], ["INTERACT", Vector2(1080, 520), _interact], ["HIDE", Vector2(1080, 600), _toggle_hide]]:
		var b := Button.new(); b.text = bi[0]; b.position = bi[1]; b.size = Vector2(160, 62); b.pressed.connect(bi[2]); cl.add_child(b)
	hud_lbl = Label.new(); hud_lbl.position = Vector2(24, 18); hud_lbl.add_theme_font_size_override("font_size", 24); cl.add_child(hud_lbl); _upd_hud()
	sub_lbl = Label.new(); sub_lbl.anchor_left = 0.2; sub_lbl.anchor_right = 0.8; sub_lbl.anchor_top = 0.85; sub_lbl.anchor_bottom = 0.96
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; sub_lbl.add_theme_font_size_override("font_size", 24); cl.add_child(sub_lbl)
func _interact() -> void:
	for i in range(items.size() - 1, -1, -1):
		var it: Node3D = items[i]
		if it.global_position.distance_to(player.global_position) < 2.6:
			if it.get_meta("item") == "fuse": has_fuse = true
			else: has_key = true
			items.remove_at(i); it.queue_free(); _upd_hud(); return
	for d in doors:
		if d.global_position.distance_to(player.global_position) < 2.6:
			if d.get_meta("exit"):
				if has_fuse and has_key: say_id("win"); _toggle_door(d)
				else: sub_lbl.text = "Main darwaze ke liye Fuse aur Golden Key dono chahiye!"
			else: _toggle_door(d)
			return
func _toggle_door(d: StaticBody3D) -> void:
	var op: bool = not d.get_meta("open"); d.set_meta("open", op)
	var tw := create_tween(); tw.tween_property(d.get_meta("piv"), "rotation:y", PI * 0.52 if op else 0.0, 0.45)
func _toggle_hide() -> void:
	if player.is_hidden: player.set_hide(false, Vector3.ZERO); return
	for hp in hiders:
		if hp.distance_to(player.global_position) < 3.0:
			player.set_hide(true, hp + Vector3(-0.15, 0.05, 0)); ghost_chase = false; say_id("hide"); return
func _upd_hud() -> void:
	if hud_lbl: hud_lbl.text = "DAY %d | FUSE: %d/1 | GOLDEN KEY: %d/1" % [day, 1 if has_fuse else 0, 1 if has_key else 0]
func _load_tts() -> void:
	if FileAccess.file_exists("res://audio/tts_manifest.json"):
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://audio/tts_manifest.json"))
		if data is Array: tts = data
func say_id(id: String) -> void:
	for t in tts:
		if t.get("id", "") == id:
			sub_lbl.text = t.get("text", "")
			var p := "res://" + str(t.get("file", ""))
			if ResourceLoader.exists(p):
				var s = load(p)
				if s is AudioStream: voice.stream = s; voice.play()
			return