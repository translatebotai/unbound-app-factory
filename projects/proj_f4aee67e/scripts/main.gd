extends Node3D

## AUREUS RUNNER 3D - Master Game Controller
## Builds the rich golden-hour cyber-temple environment, infinite 3-lane
## obsidian-and-gold bridge pool, ornate fire brazier pillars, floating ruins,
## NavigationRegion3D deck, obstacle/drone/coin spawner, VFX burst pool,
## dynamic chase camera with shake, and local ConfigFile high-score saving.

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
var _nav_region: NavigationRegion3D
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
var _surge_charge: float = 1.0 # Start with 1 full Solar Surge ready!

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
	_setup_bridge_physics_and_nav()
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
	# Golden-hour dusk cyber-temple atmosphere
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

	# Warm low golden directional sunlight casting dynamic real-time shadows
	_sun_light = get_node_or_null("SunLight") as DirectionalLight3D
	if _sun_light == null:
		_sun_light = DirectionalLight3D.new()
		_sun_light.name = "SunLight"
		add_child(_sun_light)
	_sun_light.light_color = Color(1.0, 0.78, 0.48)
	_sun_light.light_energy = 2.05
	_sun_light.shadow_enabled = true
	_sun_light.shadow_bias = 0.04
	_sun_light.directional_shadow_max_distance = 75.0
	_sun_light.rotation_degrees = Vector3(-28.0, -38.0, 0.0)

	# Cool cyan rim fill light from opposite side for dramatic cyber contrast
	var fill := DirectionalLight3D.new()
	fill.name = "RimFillLight"
	fill.light_color = Color(0.28, 0.72, 1.0)
	fill.light_energy = 0.65
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-22.0, 145.0, 0.0)
	add_child(fill)

	# Giant radiant dusk sun orb hanging cleanly on the far temple horizon
	var sun_disc := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 22.0
	sm.height = 44.0
	sun_disc.mesh = sm
	var sun_mat := StandardMaterial3D.new()
	sun_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sun_mat.albedo_color = Color(1.0, 0.66, 0.24)
	sun_disc.material_override = sun_mat
	sun_disc.position = Vector3(0.0, 24.0, -165.0)
	sun_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sun_disc)


func _setup_camera() -> void:
	_camera = get_node_or_null("ChaseCamera") as Camera3D
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "ChaseCamera"
		add_child(_camera)
	_camera.current = true
	_camera.fov = 62.0
	_camera.far = 260.0
	_camera.position = Vector3(2.8, 3.8, 6.2)
	_camera.look_at(Vector3(0.0, 1.6, -12.0), Vector3.UP)


func _setup_bridge_physics_and_nav() -> void:
	# Continuous solid CollisionShape3D floor + side walls so player never sinks or clips
	var bridge_col := StaticBody3D.new()
	bridge_col.name = "BridgeCollider"
	add_child(bridge_col)

	var floor_cs := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(11.0, 1.0, 40.0)
	floor_cs.shape = floor_box
	floor_cs.position = Vector3(0.0, -0.5, 0.0)
	bridge_col.add_child(floor_cs)

	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(0.8, 6.0, 40.0)
	for s in [-1.0, 1.0]:
		var wcs := CollisionShape3D.new()
		wcs.shape = wall_box
		wcs.position = Vector3(4.9 * s, 2.5, 0.0)
		bridge_col.add_child(wcs)

	# NavigationRegion3D deck used by Sentinel Drones' NavigationAgent3D
	_nav_region = NavigationRegion3D.new()
	_nav_region.name = "BridgeNavRegion"
	var nav_mesh := NavigationMesh.new()
	nav_mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	nav_mesh.vertices = PackedVector3Array([
		Vector3(-4.2, 0.0, 20.0),
		Vector3(4.2, 0.0, 20.0),
		Vector3(4.2, 0.0, -140.0),
		Vector3(-4.2, 0.0, -140.0),
	])
	_nav_region.navigation_mesh = nav_mesh
	add_child(_nav_region)

	_track_root = Node3D.new()
	_track_root.name = "TrackRoot"
	add_child(_track_root)

	_entities_root = Node3D.new()
	_entities_root.name = "EntitiesRoot"
	add_child(_entities_root)

	_vfx_root = Node3D.new()
	_vfx_root.name = "VFXRoot"
	add_child(_vfx_root)


func _setup_track_pool() -> void:
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(9.0, 0.72, SEGMENT_LENGTH + 0.04)

	var under_mesh := BoxMesh.new()
	under_mesh.size = Vector3(6.6, 1.35, SEGMENT_LENGTH + 0.04)

	var curb_mesh := BoxMesh.new()
	curb_mesh.size = Vector3(0.68, 0.52, SEGMENT_LENGTH + 0.04)

	var gold_rail := BoxMesh.new()
	gold_rail.size = Vector3(0.18, 0.22, SEGMENT_LENGTH + 0.04)

	var lane_strip := BoxMesh.new()
	lane_strip.size = Vector3(0.10, 0.04, SEGMENT_LENGTH)

	var energy_bar := BoxMesh.new()
	energy_bar.size = Vector3(0.08, 0.08, SEGMENT_LENGTH - 1.2)

	var pillar_base := BoxMesh.new()
	pillar_base.size = Vector3(1.18, 0.65, 1.18)
	var pillar_shaft := BoxMesh.new()
	pillar_shaft.size = Vector3(0.84, 3.8, 0.84)
	var pillar_cap := BoxMesh.new()
	pillar_cap.size = Vector3(1.26, 0.42, 1.26)
	var bowl_mesh := CylinderMesh.new()
	bowl_mesh.top_radius = 0.58
	bowl_mesh.bottom_radius = 0.26
	bowl_mesh.height = 0.42
	bowl_mesh.radial_segments = 8
	var flame_mesh := CylinderMesh.new()
	flame_mesh.top_radius = 0.02
	flame_mesh.bottom_radius = 0.30
	flame_mesh.height = 0.92
	flame_mesh.radial_segments = 8

	for i in range(SEGMENT_COUNT):
		var seg := Node3D.new()
		seg.position = Vector3(0.0, 0.0, 14.0 - float(i) * SEGMENT_LENGTH)
		_track_root.add_child(seg)

		# Carved obsidian temple deck
		_add_static_mesh(seg, deck_mesh, "obsidian_deck", Vector3(0.0, -0.36, 0.0))
		_add_static_mesh(seg, under_mesh, "bronze_dark", Vector3(0.0, -1.25, 0.0))

		# Glowing lane divider cyber-circuit strips
		for lx in [-1.3, 1.3]:
			_add_static_mesh(seg, lane_strip, "cyan_rail", Vector3(lx, 0.015, 0.0), false)

		# Raised side curbs + metallic gold trim rails + cyan energy guard rail
		for s in [-1.0, 1.0]:
			_add_static_mesh(seg, curb_mesh, "obsidian_pillar", Vector3(4.36 * s, 0.20, 0.0))
			_add_static_mesh(seg, gold_rail, "gold_metal", Vector3(4.06 * s, 0.48, 0.0))
			_add_static_mesh(seg, energy_bar, "cyan_rail", Vector3(4.36 * s, 1.18, 0.0), false)

			# Ornate temple side pillar with golden fire brazier
			var pz := -SEGMENT_LENGTH * 0.25
			_add_static_mesh(seg, pillar_base, "bronze_dark", Vector3(4.95 * s, 0.32, pz))
			_add_static_mesh(seg, pillar_shaft, "obsidian_pillar", Vector3(4.95 * s, 2.50, pz))
			_add_static_mesh(seg, pillar_cap, "gold_metal", Vector3(4.95 * s, 4.48, pz))
			_add_static_mesh(seg, bowl_mesh, "gold_metal", Vector3(4.95 * s, 4.86, pz))

			var flame := Node3D.new()
			flame.position = Vector3(4.95 * s, 5.42, pz)
			seg.add_child(flame)
			_add_static_mesh(flame, flame_mesh, "fire_core", Vector3.ZERO, false)
			_add_static_mesh(flame, flame_mesh, "fire_tip", Vector3(0, -0.14, 0), false).scale = Vector3(0.55, 0.65, 0.55)
			_flames.append(flame)

		# Warm point light on alternating segments (mobile-friendly light budget)
		if i % 3 == 0:
			var pl := OmniLight3D.new()
			pl.light_color = Color(1.0, 0.62, 0.22)
			pl.light_energy = 2.6
			pl.omni_range = 14.0
			pl.shadow_enabled = false
			pl.position = Vector3(0.0, 5.6, -SEGMENT_LENGTH * 0.25)
			seg.add_child(pl)

		_segments.append(seg)


func _setup_floating_ruins() -> void:
	var obelisk_mesh := BoxMesh.new()
	obelisk_mesh.size = Vector3(3.2, 16.0, 3.2)
	var cap_mesh := PrismMesh.new()
	cap_mesh.size = Vector3(4.0, 4.2, 4.0)
	var rune_ring := TorusMesh.new()
	rune_ring.inner_radius = 2.6
	rune_ring.outer_radius = 3.1

	for i in range(18):
		var r := Node3D.new()
		var side := -1.0 if i % 2 == 0 else 1.0
		var dist_x := _rng.randf_range(12.5, 32.0) * side
		var height_y := _rng.randf_range(-10.0, 12.0)
		var pos_z := -float(i) * 10.5 - 12.0
		r.position = Vector3(dist_x, height_y, pos_z)
		r.rotation_degrees = Vector3(_rng.randf_range(-8, 8), _rng.randf_range(0, 360), _rng.randf_range(-10, 10))
		r.set_meta("base_y", height_y)
		r.set_meta("phase", _rng.randf_range(0.0, TAU))
		add_child(r)

		var scl := _rng.randf_range(0.65, 1.55)
		r.scale = Vector3.ONE * scl
		_add_static_mesh(r, obelisk_mesh, "ruin_stone", Vector3.ZERO, false)
		_add_static_mesh(r, cap_mesh, "obsidian_pillar", Vector3(0, 10.0, 0), false)
		if i % 2 == 0:
			_add_static_mesh(r, rune_ring, "gold_metal", Vector3(0, 3.0, 0), false)
			_add_static_mesh(r, rune_ring, "cyan_rail", Vector3(0, -1.5, 0), false).scale = Vector3(0.85, 0.85, 0.85)
		_floating_ruins.append(r)


func _setup_vfx_pool() -> void:
	for _i in range(8):
		var gp := GPUParticles3D.new()
		gp.one_shot = true
		gp.emitting = false
		gp.amount = 20
		gp.lifetime = 0.45
		gp.explosiveness = 0.96

		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 180.0
		pm.initial_velocity_min = 4.0
		pm.initial_velocity_max = 10.5
		pm.gravity = Vector3(0.0, -12.0, 0.0)
		pm.scale_min = 0.08
		pm.scale_max = 0.22
		gp.process_material = pm

		var sm := BoxMesh.new()
		sm.size = Vector3(0.16, 0.16, 0.16)
		sm.material = AureusMaterials.get_mat("spark_gold")
		gp.draw_pass_1 = sm
		_vfx_root.add_child(gp)
		_burst_pool.append(gp)


func _play_burst(pos: Vector3, mat_key: String) -> void:
	for gp in _burst_pool:
		if not gp.emitting:
			gp.global_position = pos
			(gp.draw_pass_1 as BoxMesh).material = AureusMaterials.get_mat(mat_key)
			gp.restart()
			gp.emitting = true
			return


func _add_static_mesh(parent: Node3D, mesh: Mesh, mat_key: String, pos: Vector3, cast_sh: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = AureusMaterials.get_mat(mat_key)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _setup_player() -> void:
	_player = SolarGuardianPlayer.new()
	_player.name = "SolarGuardian"
	add_child(_player)
	_player.lane_changed.connect(func(_lane): _audio.play_lane_shift())
	_player.jumped.connect(func(): _audio.play_jump())
	_player.landed.connect(func(): _audio.play_land())
	_player.powerup_requested.connect(_activate_solar_surge)


func _setup_audio() -> void:
	_audio = AureusAudioSynth.new()
	_audio.name = "AudioSynth"
	add_child(_audio)


func _setup_hud() -> void:
	_hud = AureusHUD.new()
	_hud.name = "HUD"
	add_child(_hud)
	_hud.start_pressed.connect(_start_game)
	_hud.restart_pressed.connect(_start_game)
	_hud.left_pressed.connect(func(): _player.move_left())
	_hud.right_pressed.connect(func(): _player.move_right())
	_hud.jump_pressed.connect(func(): _player.trigger_jump())
	_hud.surge_pressed.connect(_activate_solar_surge)
	_hud.mute_toggled.connect(func(m): _audio.muted = m)


func _start_game() -> void:
	_audio.play_button()
	_clear_entities()

	_state = "playing"
	_speed = BASE_SPEED
	_distance = 0.0
	_score = 0.0
	_coins = 0
	_coin_combo = 0
	_combo_timer = 0.0
	_shield_timer = 0.0
	_magnet_timer = 0.0
	_surge_charge = 1.0 # Ready immediately for instant action!
	_spawn_dist_accum = 0.0
	_next_spawn_gap = 18.0
	_speed_tier_1_shown = false
	_speed_tier_2_shown = false
	_shake_trauma = 0.0

	_player.is_demo_mode = false
	_player.reset_runner()
	_hud.set_mode_playing()
	_hud.update_stats(0, 0, _high_score, _speed)
	_hud.update_powerups(0.0, 0.0, _surge_charge)
	_hud.show_cue("intro_start")

	# Seed welcoming initial coin trail so the player gets immediate reward
	_spawn_coin_line(0, -24.0, 5)
	_spawn_wave(-48.0)
	_spawn_wave(-74.0)


func _activate_solar_surge() -> void:
	if _state != "playing":
		return
	if _surge_charge < 1.0:
		return
	_surge_charge = 0.0
	_shield_timer = POWERUP_DURATION
	_magnet_timer = POWERUP_DURATION
	_player.set_shield_visual(true)
	_player.set_magnet_visual(true)
	_audio.play_powerup()
	_play_burst(_player.global_position + Vector3(0, 1.1, 0), "spark_cyan")
	_hud.show_flash(Color(0.25, 0.92, 1.0), 0.32)
	_hud.show_cue("surge_combo")


func _clear_entities() -> void:
	for e in _entities:
		if is_instance_valid(e):
			e.queue_free()
	_entities.clear()


func _spawn_entity(e_type: String, lane: int, z_pos: float) -> void:
	var unit := AureusEnemyUnit.new()
	unit.setup(e_type, lane, Vector3(float(lane) * LANE_WIDTH, 0.0, z_pos))
	_entities_root.add_child(unit)
	_entities.append(unit)


func _spawn_coin_line(lane: int, start_z: float, count: int) -> void:
	for i in range(count):
		_spawn_entity("coin", lane, start_z - float(i) * 2.55)


func _spawn_wave(z_pos: float) -> void:
	var lanes := [-1, 0, 1]
	lanes.shuffle()
	var open_lane: int = lanes[0]
	var obs_lane_1: int = lanes[1]
	var obs_lane_2: int = lanes[2]

	# Primary obstacle (always solvable!)
	var roll := _rng.randf()
	if roll < 0.36:
		_spawn_entity("fire_barrier", obs_lane_1, z_pos)
		_spawn_entity("coin", obs_lane_1, z_pos) # Rewarding jump arc coin
	elif roll < 0.70:
		_spawn_entity("rune_wall", obs_lane_1, z_pos)
	else:
		_spawn_entity("sentinel_drone", obs_lane_1, z_pos)

	# Secondary obstacle at slightly higher intensity (never blocks all 3 lanes!)
	var second_chance := clampf((_speed - 19.0) / 36.0 + 0.32, 0.32, 0.76)
	if _rng.randf() < second_chance:
		var r2 := _rng.randf()
		if r2 < 0.45:
			_spawn_entity("fire_barrier", obs_lane_2, z_pos)
		elif r2 < 0.78:
			_spawn_entity("rune_wall", obs_lane_2, z_pos)
		else:
			_spawn_entity("sentinel_drone", obs_lane_2, z_pos - 4.0)

	# Gold coins trail along the safe open lane
	if _rng.randf() < 0.85:
		_spawn_coin_line(open_lane, z_pos + 3.0, _rng.randi_range(3, 5))

	# Periodic collectible power-up orbs
	if _rng.randf() < 0.24:
		var p_type := "shield_orb" if _rng.randf() < 0.5 else "magnet_orb"
		_spawn_entity(p_type, open_lane, z_pos - 10.5)


func _process(delta: float) -> void:
	_time_sec += delta
	var move_speed := _speed if _state != "gameover" else lerpf(6.0, 0.0, 1.0)
	if _state == "title":
		move_speed = 16.0

	_player.current_speed = move_speed
	_animate_track(delta, move_speed)
	_animate_ruins(delta, move_speed * 0.55)
	_update_camera(delta)

	if _state != "playing":
		return

	# Progressive speed ramp
	_distance += move_speed * delta
	_speed = minf(MAX_SPEED, BASE_SPEED + _distance * 0.0155)
	_score += move_speed * delta * 1.4

	if not _speed_tier_1_shown and _speed >= 28.0:
		_speed_tier_1_shown = true
		_hud.show_cue("speed_tier_1")
	elif not _speed_tier_2_shown and _speed >= 37.0:
		_speed_tier_2_shown = true
		_hud.show_cue("speed_tier_2")

	# Timers
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_coin_combo = 0

	if _shield_timer > 0.0:
		_shield_timer = maxf(0.0, _shield_timer - delta)
		if _shield_timer <= 0.0:
			_player.set_shield_visual(false)

	if _magnet_timer > 0.0:
		_magnet_timer = maxf(0.0, _magnet_timer - delta)
		if _magnet_timer <= 0.0:
			_player.set_magnet_visual(false)

	# Wave spawning
	_spawn_dist_accum += move_speed * delta
	if _spawn_dist_accum >= _next_spawn_gap:
		_spawn_dist_accum = 0.0
		_next_spawn_gap = clampf(_rng.randf_range(19.0, 26.0) + (_speed - BASE_SPEED) * 0.34, 19.0, 32.0)
		_spawn_wave(-116.0)

	# Update entities & check collisions
	_update_entities(delta, move_speed)

	var int_score := int(_score)
	_hud.update_stats(int_score, _coins, maxi(_high_score, int_score), _speed)
	_hud.update_powerups(_shield_timer / POWERUP_DURATION, _magnet_timer / POWERUP_DURATION, _surge_charge)


func _animate_track(delta: float, move_speed: float) -> void:
	var total_len := float(SEGMENT_COUNT) * SEGMENT_LENGTH
	for seg in _segments:
		seg.position.z += move_speed * delta
		if seg.position.z > 24.0:
			seg.position.z -= total_len

	# Subtle animated fire brazier flicker
	for i in range(_flames.size()):
		var f := _flames[i]
		var s := 0.88 + sin(_time_sec * 16.0 + float(i) * 1.9) * 0.16
		f.scale = Vector3(1.0, s, 1.0)
		f.rotation.y += delta * 2.5


func _animate_ruins(delta: float, drift_speed: float) -> void:
	for r in _floating_ruins:
		r.position.z += drift_speed * delta
		var base_y: float = float(r.get_meta("base_y"))
		var ph: float = float(r.get_meta("phase"))
		r.position.y = base_y + sin(_time_sec * 0.9 + ph) * 1.2
		r.rotation.y += delta * 0.08
		if r.position.z > 30.0:
			r.position.z -= 195.0


func _update_entities(delta: float, move_speed: float) -> void:
	var p_pos := _player.global_position
	var i := _entities.size() - 1
	while i >= 0:
		var e := _entities[i]
		if not is_instance_valid(e):
			_entities.remove_at(i)
			i -= 1
			continue

		e.update_entity(delta, move_speed, _time_sec)

		# Magnet attraction pull on nearby gold coins
		if _magnet_timer > 0.0 and e.entity_type == "coin" and e.position.z > -18.0 and e.position.z < 2.0:
			var target := Vector3(p_pos.x, p_pos.y + 0.9, p_pos.z)
			e.position = e.position.lerp(target, minf(1.0, delta * 14.0))

		if e.overlaps_player(p_pos):
			_handle_entity_hit(e)

		if e.consumed or e.position.z > 14.0:
			e.queue_free()
			_entities.remove_at(i)
		i -= 1


func _handle_entity_hit(e: AureusEnemyUnit) -> void:
	e.consumed = true
	match e.entity_type:
		"coin":
			_coins += 1
			_total_coins += 1
			_score += 25.0
			_coin_combo = mini(_coin_combo + 1, 10)
			_combo_timer = 1.6
			_surge_charge = minf(1.0, _surge_charge + (1.0 / float(SURGE_COINS_NEEDED)))
			_audio.play_coin(0.95 + float(_coin_combo) * 0.06)
			_play_burst(e.global_position + Vector3(0, 0.9, 0), "spark_gold")
		"shield_orb":
			_shield_timer = POWERUP_DURATION
			_player.set_shield_visual(true)
			_audio.play_powerup()
			_play_burst(e.global_position + Vector3(0, 1.1, 0), "spark_cyan")
			_hud.show_flash(Color(0.18, 0.92, 1.0), 0.25)
			_hud.show_cue("shield_active")
		"magnet_orb":
			_magnet_timer = POWERUP_DURATION
			_player.set_magnet_visual(true)
			_audio.play_powerup()
			_play_burst(e.global_position + Vector3(0, 1.1, 0), "spark_gold")
			_hud.show_flash(Color(1.0, 0.80, 0.22), 0.22)
			_hud.show_cue("magnet_active")
		"fire_barrier", "rune_wall", "sentinel_drone":
			if _shield_timer > 0.0:
				# Smash right through obstacle with Aegis Shield!
				_shield_timer = 0.0
				_player.set_shield_visual(false)
				_shake_trauma = 0.55
				_score += 100.0
				_audio.play_shield_break()
				_play_burst(e.global_position + Vector3(0, 1.2, 0), "spark_cyan")
				_hud.show_flash(Color(0.20, 0.92, 1.0), 0.42)
				_hud.show_cue("shield_break")
			else:
				_trigger_gameover(e.global_position)


func _trigger_gameover(hit_pos: Vector3) -> void:
	_state = "gameover"
	_shake_trauma = 1.0
	_player.die()
	_audio.play_crash()
	_play_burst(hit_pos + Vector3(0, 1.1, 0), "spark_fire")
	_hud.show_flash(Color(1.0, 0.28, 0.14), 0.62)
	_hud.show_cue("game_over")

	var final_score := int(_score)
	var is_new_best := final_score > _high_score
	if is_new_best:
		_high_score = final_score
	_save_data()
	_hud.set_mode_gameover(final_score, _coins, int(_distance), _high_score, is_new_best)


func _update_camera(delta: float) -> void:
	var target_pos: Vector3
	var look_target: Vector3
	var target_fov := 62.0

	if _state == "title":
		# Heroic slightly orbiting 3/4 portrait showcase angle
		var sway := sin(_time_sec * 0.55) * 1.9
		target_pos = Vector3(sway + 1.8, 3.2, 5.4)
		look_target = Vector3(0.0, 1.5, -6.0)
		target_fov = 58.0
	elif _state == "gameover":
		target_pos = Vector3(_player.position.x * 0.4 + 2.4, 5.2, 8.2)
		look_target = Vector3(_player.position.x * 0.5, 0.9, -2.0)
		target_fov = 56.0
	else:
		# Responsive portrait chase framing: runner in lower-center, runway high above
		target_pos = Vector3(
			_player.position.x * 0.52,
			4.65 + maxf(0.0, _player.position.y * 0.35),
			7.8
		)
		look_target = Vector3(_player.position.x * 0.35, 1.65, -14.0)
		target_fov = 60.0 + ((_speed - BASE_SPEED) / (MAX_SPEED - BASE_SPEED)) * 11.0

	_camera.position = _camera.position.lerp(target_pos, minf(1.0, delta * 7.5))
	_camera.fov = lerpf(_camera.fov, target_fov, minf(1.0, delta * 4.0))

	# Subtle screen-shake decay
	var shake_offset := Vector3.ZERO
	if _shake_trauma > 0.0:
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.1)
		var mag := _shake_trauma * _shake_trauma * 0.58
		shake_offset = Vector3(
			_rng.randf_range(-mag, mag),
			_rng.randf_range(-mag, mag),
			0.0
		)
	_camera.position += shake_offset
	_camera.look_at(look_target, Vector3.UP)