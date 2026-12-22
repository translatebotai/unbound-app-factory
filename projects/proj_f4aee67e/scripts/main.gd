extends Node3D

## AUREUS RUNNER 3D - Master Game Controller
## Initializes the rich golden-hour cyber-temple environment, infinite 3-lane
## obsidian-and-gold bridge pool, ornate fire brazier pillars, floating ruins,
## obstacle/drone/coin spawner, VFX burst pool, dynamic chase camera with shake,
## and local ConfigFile high-score persistence.

const SAVE_PATH := "user://aureus_runner_save.cfg"
const SEGMENT_LENGTH := 16.0
const SEGMENT_COUNT := 11
const LANE_WIDTH := 2.6
const BASE_SPEED := 20.0
const MAX_SPEED := 44.0
const POWERUP_DURATION := 7.5
const SURGE_COINS_NEEDED := 12

var _world_env: WorldEnvironment
var _sun_light: DirectionalLight3D
var _camera: Camera3D
var _player: SolarGuardianPlayer
var _hud: AureusHUD
var _audio: AureusAudioSynth
var _track_root: Node3D
var _entities_root: Node3D
var _vfx_root: Node3D

var _segments: Array[Node3D] = []
var _flames: Array[Node3D] = []
var _floating_ruins: Array[Node3D] = []
var _entities: Array[AureusEnemyUnit] = []
var _burst_pool: Array[GPUParticles3D] = []

var _state: String = "title" # title, playing, gameover
var _time_sec: float = 0.0
var _speed: float = BASE_SPEED
var _distance: float = 0.0
var _score: float = 0.0
var _coins: int = 0
var _high_score: int = 0
var _total_coins: int = 0
var _coin_combo: int = 0
var _combo_timer: float = 0.0

var _shield_timer: float = 0.0
var _magnet_timer: float = 0.0
var _surge_charge: float = 1.0

var _spawn_dist_accum: float = 0.0
var _next_spawn_gap: float = 20.0
var _speed_tier_1_shown: bool = false
var _speed_tier_2_shown: bool = false

var _shake_trauma: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_load_save()
	_setup_environment_and_lights()
	_setup_camera()
	_setup_track_pool()
	_setup_floating_ruins()
	_setup_vfx_pool()
	_setup_player()
	_setup_audio()
	_setup_hud()
	_hud.set_mode_title(_high_score)
	_hud.update_stats(0, 0, _high_score, BASE_SPEED)


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		_high_score = int(cfg.get_value("stats", "high_score", 0))
		_total_coins = int(cfg.get_value("stats", "total_coins", 0))


func _save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "high_score", _high_score)
	cfg.set_value("stats", "total_coins", _total_coins)
	cfg.save(SAVE_PATH)


func _setup_environment_and_lights() -> void:
	_world_env = get_node_or_null("WorldEnvironment") as WorldEnvironment
	if _world_env == null:
		_world_env = WorldEnvironment.new()
		_world_env.name = "WorldEnvironment"
		add_child(_world_env)

	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.08, 0.09, 0.28)
	sky_mat.sky_horizon_color = Color(0.95, 0.48, 0.18)
	sky_mat.sky_curve = 0.16
	sky_mat.ground_horizon_color = Color(0.55, 0.24, 0.22)
	sky_mat.ground_bottom_color = Color(0.06, 0.04, 0.10)
	sky_mat.sun_angle_max = 36.0
	sky_mat.sun_curve = 0.12
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.28
	env.glow_hdr_threshold = 0.92
	env.fog_enabled = true
	env.fog_light_color = Color(0.52, 0.28, 0.26)
	env.fog_light_energy = 0.9
	env.fog_density = 0.0085
	env.fog_aerial_perspective = 0.35
	_world_env.environment = env

	_sun_light = get_node_or_null("SunLight") as DirectionalLight3D
	if _sun_light == null:
		_sun_light = DirectionalLight3D.new()
		_sun_light.name = "SunLight"
		add_child(_sun_light)
	_sun_light.light_color = Color(1.0, 0.78, 0.48)
	_sun_light.light_energy = 2.05
	_sun_light.shadow_enabled = true
	_sun_light.transform = Transform3D(Transform3D().basis.rotated(Vector3.UP, 0.6).rotated(Vector3.RIGHT, -0.65), Vector3(0, 12, 0))


func _setup_camera() -> void:
	_camera = get_node_or_null("ChaseCamera") as Camera3D
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "ChaseCamera"
		_camera.current = true
		_camera.fov = 62.0
		_camera.far = 260.0
		add_child(_camera)


func _setup_track_pool() -> void:
	_track_root = Node3D.new()
	_track_root.name = "TrackRoot"
	add_child(_track_root)

	for i in range(SEGMENT_COUNT):
		var seg := _create_track_segment()
		seg.position = Vector3(0.0, 0.0, -float(i) * SEGMENT_LENGTH)
		_track_root.add_child(seg)
		_segments.append(seg)


func _create_track_segment() -> Node3D:
	var seg := Node3D.new()
	var bridge := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(9.2, 0.6, SEGMENT_LENGTH)
	bridge.mesh = box
	bridge.material_override = AureusMaterials.get_mat("obsidian_stone")
	bridge.position = Vector3(0.0, -0.3, -SEGMENT_LENGTH * 0.5)
	bridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	seg.add_child(bridge)

	var bridge_col := StaticBody3D.new()
	var col_shape := CollisionShape3D.new()
	var col_box := BoxShape3D.new()
	col_box.size = Vector3(9.2, 0.6, SEGMENT_LENGTH)
	col_shape.shape = col_box
	bridge_col.add_child(col_shape)
	bridge_col.position = bridge.position
	seg.add_child(bridge_col)

	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.22, 0.35, SEGMENT_LENGTH)
	for rx in [-4.6, 4.6]:
		var rail := MeshInstance3D.new()
		rail.mesh = rail_mesh
		rail.material_override = AureusMaterials.get_mat("gold_metal")
		rail.position = Vector3(rx, 0.05, -SEGMENT_LENGTH * 0.5)
		seg.add_child(rail)

	for pz in [-6.0, 0.0, 6.0]:
		var pillar := MeshInstance3D.new()
		var pmesh := BoxMesh.new()
		pmesh.size = Vector3(0.65, 2.8, 0.65)
		pillar.mesh = pmesh
		pillar.material_override = AureusMaterials.get_mat("obsidian_pillar")
		for px in [-4.9, 4.9]:
			var pil_inst := pillar.duplicate() as MeshInstance3D
			pil_inst.position = Vector3(px, 1.1, pz)
			seg.add_child(pil_inst)

			var fire := MeshInstance3D.new()
			var fmesh := SphereMesh.new()
			fmesh.radius = 0.22
			fmesh.height = 0.44
			fire.mesh = fmesh
			fire.material_override = AureusMaterials.get_mat("fire_core")
			fire.position = Vector3(px, 2.6, pz)
			seg.add_child(fire)
			_flames.append(fire)

	return seg


func _setup_floating_ruins() -> void:
	var ruins_root := Node3D.new()
	ruins_root.name = "FloatingRuins"
	add_child(ruins_root)

	var rmesh := BoxMesh.new()
	rmesh.size = Vector3(6.0, 4.0, 8.0)
	for i in range(8):
		var mi := MeshInstance3D.new()
		mi.mesh = rmesh
		mi.material_override = AureusMaterials.get_mat("obsidian_stone")
		var side := 1.0 if i % 2 == 0 else -1.0
		mi.position = Vector3(side * _rng.randf_range(16.0, 28.0), _rng.randf_range(4.0, 14.0), -float(i) * 32.0 - _rng.randf_range(0.0, 15.0))
		mi.rotation_degrees = Vector3(_rng.randf_range(-15.0, 15.0), _rng.randf_range(-30.0, 30.0), _rng.randf_range(-10.0, 10.0))
		ruins_root.add_child(mi)
		_floating_ruins.append(mi)


func _setup_vfx_pool() -> void:
	_vfx_root = Node3D.new()
	_vfx_root.name = "VFXRoot"
	add_child(_vfx_root)

	var pmat := ParticleProcessMaterial.new()
	pmat.direction = Vector3(0, 1, 0)
	pmat.spread = 75.0
	pmat.initial_velocity_min = 4.0
	pmat.initial_velocity_max = 9.0
	pmat.gravity = Vector3(0, -14.0, 0)
	pmat.scale_min = 0.12
	pmat.scale_max = 0.28
	pmat.color = Color(1.0, 0.85, 0.35)

	var mesh := SphereMesh.new()
	mesh.radius = 0.08
	mesh.height = 0.16

	for i in range(6):
		var gp := GPUParticles3D.new()
		gp.process_material = pmat
		gp.draw_pass_1 = mesh
		gp.emitting = false
		gp.one_shot = true
		gp.explosiveness = 0.95
		gp.amount = 24
		gp.lifetime = 0.65
		_vfx_root.add_child(gp)
		_burst_pool.append(gp)


func _spawn_burst(pos: Vector3, gold: bool = true) -> void:
	for gp in _burst_pool:
		if not gp.emitting:
			gp.position = pos
			if not gold and gp.process_material is ParticleProcessMaterial:
				(gp.process_material as ParticleProcessMaterial).color = Color(0.2, 0.9, 1.0)
			gp.restart()
			gp.emitting = true
			return


func _setup_player() -> void:
	_entities_root = Node3D.new()
	_entities_root.name = "EntitiesRoot"
	add_child(_entities_root)

	_player = SolarGuardianPlayer.new()
	_player.name = "SolarGuardian"
	add_child(_player)
	_player.lane_changed.connect(_on_player_lane_changed)
	_player.jumped.connect(_on_player_jumped)
	_player.landed.connect(_on_player_landed)
	_player.powerup_requested.connect(_on_player_powerup_requested)


func _setup_audio() -> void:
	_audio = AureusAudioSynth.new()
	_audio.name = "AudioSynth"
	add_child(_audio)


func _setup_hud() -> void:
	_hud = AureusHUD.new()
	_hud.name = "AureusHUD"
	add_child(_hud)
	_hud.start_pressed.connect(_on_start_game)
	_hud.restart_pressed.connect(_on_restart_game)
	_hud.left_pressed.connect(func(): if _state == "playing": _player.shift_lane(-1))
	_hud.right_pressed.connect(func(): if _state == "playing": _player.shift_lane(1))
	_hud.jump_pressed.connect(func(): if _state == "playing": _player.try_jump())
	_hud.surge_pressed.connect(_on_surge_triggered)
	_hud.mute_toggled.connect(func(m): _audio.muted = m)


func _on_start_game() -> void:
	if _state != "title":
		return
	_audio.play_button()
	_state = "playing"
	_distance = 0.0
	_score = 0.0
	_coins = 0
	_speed = BASE_SPEED
	_coin_combo = 0
	_combo_timer = 0.0
	_shield_timer = 0.0
	_magnet_timer = 0.0
	_surge_charge = 1.0
	_spawn_dist_accum = 0.0
	_next_spawn_gap = 18.0
	_speed_tier_1_shown = false
	_speed_tier_2_shown = false

	for e in _entities:
		e.queue_free()
	_entities.clear()

	_player.is_demo_mode = false
	_player.is_dead = false
	_player.position = Vector3(0.0, 0.05, 0.0)
	_hud.show_playing_hud()
	_hud.show_subtitle("intro_start")


func _on_restart_game() -> void:
	_audio.play_button()
	_on_start_game()


func _on_player_lane_changed(new_lane: int) -> void:
	_audio.play_lane_shift()


func _on_player_jumped() -> void:
	_audio.play_jump()


func _on_player_landed() -> void:
	_audio.play_land()


func _on_player_powerup_requested() -> void:
	if _surge_charge >= 1.0:
		_on_surge_triggered()


func _on_surge_triggered() -> void:
	if _surge_charge < 1.0 or _state != "playing":
		return
	_surge_charge = 0.0
	_shield_timer = POWERUP_DURATION * 1.5
	_magnet_timer = POWERUP_DURATION * 1.5
	_player.set_shield(true)
	_player.set_magnet(true)
	_audio.play_powerup()
	_audio.play_shield_break() # placeholder surge punch
	_hud.show_subtitle("surge_combo")
	_hud.flash_screen(Color(1.0, 0.75, 0.2, 0.45))
	_shake_trauma = 0.65


func _process(delta: float) -> void:
	_time_sec += delta

	# Subtle ambient flame flicker
	var flicker := 1.0 + sin(_time_sec * 14.0) * 0.25
	for f in _flames:
		f.scale = Vector3.ONE * flicker

	if _state != "playing":
		# Rotate camera gently around scene in title screen
		if _state == "title" and _camera:
			var ang := _time_sec * 0.35
			_camera.position = Vector3(cos(ang) * 9.0, 4.8, sin(ang) * 9.0 + 3.0)
			_camera.look_at(Vector3(0, 1.2, -4.0))
		return

	# Progressive speed ramp
	if _speed < MAX_SPEED:
		_speed = minf(MAX_SPEED, BASE_SPEED + (_distance * 0.012))

	var moved := _speed * delta
	_distance += moved
	_score += moved * (1.0 + (_speed - BASE_SPEED) * 0.08)

	# Speed tier announcements & audio cues
	if _speed >= 32.0 and not _speed_tier_1_shown:
		_speed_tier_1_shown = true
		_hud.show_subtitle("speed_tier_1")
	if _speed >= 40.0 and not _speed_tier_2_shown:
		_speed_tier_2_shown = true
		_hud.show_subtitle("speed_tier_2")

	# Power-up timers
	if _shield_timer > 0.0:
		_shield_timer -= delta
		if _shield_timer <= 0.0:
			_player.set_shield(false)
	if _magnet_timer > 0.0:
		_magnet_timer -= delta
		if _magnet_timer <= 0.0:
			_player.set_magnet(false)

	# Combo decay
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_coin_combo = 0

	# Move infinite track segments
	for seg in _segments:
		seg.position.z += moved
		if seg.position.z > SEGMENT_LENGTH:
			seg.position.z -= SEGMENT_LENGTH * float(SEGMENT_COUNT)

	# Move floating ruins
	for mi in _floating_ruins:
		mi.position.z += moved * 0.75
		if mi.position.z > 20.0:
			mi.position.z -= 256.0

	# Spawn obstacles & collectibles
	_spawn_dist_accum += moved
	if _spawn_dist_accum >= _next_spawn_gap:
		_spawn_dist_accum = 0.0
		_spawn_wave()
		_next_spawn_gap = _rng.randf_range(16.0, 26.0)

	# Update entities & check collisions
	var p_pos := _player.global_position
	var p_rect_min := Vector3(p_pos.x - 0.42, p_pos.y, p_pos.z - 0.35)
	var p_rect_max := Vector3(p_pos.x + 0.42, p_pos.y + 1.85, p_pos.z + 0.35)

	var e_idx := _entities.size() - 1
	while e_idx >= 0:
		var ent := _entities[e_idx]
		ent.position.z += moved

		# Magnet effect
		if _magnet_timer > 0.0 and ent.entity_type == "coin" and not ent.consumed:
			var to_player := _player.global_position - ent.global_position
			if to_player.length() < 7.5:
				ent.position = ent.position.move_toward(_player.global_position, moved * 2.8)

		# Check collision
		if not ent.consumed:
			var ent_pos := ent.global_position
			var hit_r := ent.hit_radius_x
			var hit_h := ent.hit_height
			var in_x := absf(p_pos.x - ent_pos.x) < (hit_r + 0.35)
			var in_z := absf(p_pos.z - ent_pos.z) < (ent.hit_depth + 0.35)
			var in_y := (p_pos.y + 1.7) >= ent_pos.y and p_pos.y <= (ent_pos.y + hit_h)

			if in_x and in_z and in_y:
				if ent.entity_type == "coin":
					ent.consumed = true
					ent.queue_free()
					_entities.remove_at(e_idx)
					_coins += 1
					_total_coins += 1
					_coin_combo += 1
					_combo_timer = 2.5
					_score += 150.0 * float(clampi(_coin_combo, 1, 5))
					_spawn_burst(ent_pos, true)
					_audio.play_coin(1.0 + float(_coin_combo) * 0.05)
					if _surge_charge < 1.0:
						_surge_charge = minf(1.0, _surge_charge + (1.0 / SURGE_COINS_NEEDED))

				elif ent.entity_type == "shield_orb":
					ent.consumed = true
					ent.queue_free()
					_entities.remove_at(e_idx)
					_shield_timer = POWERUP_DURATION
					_player.set_shield(true)
					_audio.play_powerup()
					_hud.show_subtitle("shield_active")
					_spawn_burst(ent_pos, false)

				elif ent.entity_type == "magnet_orb":
					ent.consumed = true
					ent.queue_free()
					_entities.remove_at(e_idx)
					_magnet_timer = POWERUP_DURATION
					_player.set_magnet(true)
					_audio.play_powerup()
					_hud.show_subtitle("magnet_active")
					_spawn_burst(ent_pos, false)

				else:
					# Obstacle hit!
					if _shield_timer > 0.0:
						_shield_timer = 0.0
						_player.set_shield(false)
						ent.consumed = true
						ent.queue_free()
						_entities.remove_at(e_idx)
						_audio.play_shield_break()
						_hud.show_subtitle("shield_break")
						_hud.flash_screen(Color(0.2, 0.9, 1.0, 0.4))
						_shake_trauma = 0.5
					elif ent.is_jumpable and _player.velocity.y > 0.1 and p_pos.y > (ent_pos.y + 0.6):
						# Cleared jumpable obstacle!
						pass
					else:
						# Fatal crash
						_trigger_game_over()
						break

		if ent.position.z > 12.0:
			ent.queue_free()
			_entities.remove_at(e_idx)
		e_idx -= 1

	# Update camera chase & screen shake
	if _camera and _player:
		var target_cam_pos := Vector3(_player.position.x * 0.4, 4.4, _player.position.z + 7.6)
		_camera.position = _camera.position.lerp(target_cam_pos, 10.0 * delta)
		if _shake_trauma > 0.0:
			_shake_trauma = maxf(0.0, _shake_trauma - delta * 1.8)
			var sh := _shake_trauma * _shake_trauma
			_camera.h_offset = (_rng.randf() * 2.0 - 1.0) * sh * 0.35
			_camera.v_offset = (_rng.randf() * 2.0 - 1.0) * sh * 0.35
		else:
			_camera.h_offset = 0.0
			_camera.v_offset = 0.0

	_hud.update_stats(int(_score), _coins, _high_score, _speed, _shield_timer, _magnet_timer, _surge_charge)


func _spawn_wave() -> void:
	var lane_choices := [-1, 0, 1]
	lane_choices.shuffle()
	var main_lane := lane_choices[0]
	var obs_type := "fire_barrier"
	var r := _rng.randf()
	if r < 0.32:
		obs_type = "rune_wall"
	elif r < 0.62:
		obs_type = "sentinel_drone"

	var z_spawn := -130.0
	var ent := AureusEnemyUnit.new()
	_entities_root.add_child(ent)
	ent.setup(obs_type, main_lane, Vector3(float(main_lane) * LANE_WIDTH, 0, z_spawn))
	_entities.append(ent)

	# Spawn supporting coins in adjacent lane
	if _rng.randf() < 0.8:
		var coin_lane := -main_lane if main_lane != 0 else (1 if _rng.randf() > 0.5 else -1)
		for i in range(4):
			var cent := AureusEnemyUnit.new()
			_entities_root.add_child(cent)
			cent.setup("coin", coin_lane, Vector3(float(coin_lane) * LANE_WIDTH, 0.4, z_spawn - float(i) * 2.2))
			_entities.append(cent)

	# Chance to spawn powerup orb
	if _rng.randf() < 0.22:
		var pow_type := "shield_orb" if _rng.randf() > 0.5 else "magnet_orb"
		var pow_lane := 0 if main_lane != 0 else (1 if _rng.randf() > 0.5 else -1)
		var pent := AureusEnemyUnit.new()
		_entities_root.add_child(pent)
		pent.setup(pow_type, pow_lane, Vector3(float(pow_lane) * LANE_WIDTH, 0.5, z_spawn - 8.0))
		_entities.append(pent)


func _trigger_game_over() -> void:
	_state = "gameover"
	_player.is_dead = true
	_audio.play_crash()
	_hud.show_subtitle("game_over")
	_hud.flash_screen(Color(1.0, 0.2, 0.15, 0.6))
	_shake_trauma = 0.9

	var final_score := int(_score)
	var is_new := false
	if final_score > _high_score:
		_high_score = final_score
		is_new = true
	_save_data()

	_hud.show_gameover_popup(final_score, _coins, int(_distance), _high_score, is_new)