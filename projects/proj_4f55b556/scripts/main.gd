extends Node3D
## Main Temple Arena controller: bakes runtime navmesh, applies procedural sandstone tile texture, connects HUD, coins, player, enemies & voice manifest.

const BEST_TIME_PATH: String = "user://temple_best.cfg"

var _score: int = 0
var _total_coins: int = 10
var _game_ended: bool = false
var _voice_cues: Dictionary = {}

@onready var _nav_region: NavigationRegion3D = $NavigationRegion3D
@onready var _floor_mesh: MeshInstance3D = $NavigationRegion3D/ArenaFloor/FloorMesh
@onready var _player: CharacterBody3D = $Player
@onready var _hud: CanvasLayer = $HUD
@onready var _sfx: Node = $SFX
@onready var _coins_root: Node3D = $Coins
@onready var _enemies_root: Node3D = $Enemies


func _ready() -> void:
	_load_voice_manifest()
	_apply_procedural_temple_floor_texture()

	# Bake NavigationMesh cleanly so NavigationAgent3D works reliably on Android APK
	if _nav_region and _nav_region.navigation_mesh:
		_nav_region.bake_navigation_mesh(false)

	# Wire up all spinning golden coins
	var coin_nodes: Array = _coins_root.get_children()
	_total_coins = coin_nodes.size()
	for child in coin_nodes:
		if child.has_signal("collected"):
			child.collected.connect(_on_coin_collected)

	# Wire up player & HUD
	if _hud:
		_hud.set_score(_score, _total_coins)
		_hud.set_health(_player.max_hp, _player.max_hp)
		_hud.joystick_changed.connect(_player.set_virtual_joystick)
		_hud.jump_pressed.connect(_player.trigger_jump)
		_hud.dash_pressed.connect(_player.trigger_dash)
		_hud.camera_dragged.connect(_player.add_camera_yaw)
		_hud.restart_pressed.connect(_restart_game)

	if _player:
		_player.health_changed.connect(_on_player_health_changed)
		_player.died.connect(_on_player_died)
		_player.jumped.connect(func(): _sfx.play_sound("jump"))
		_player.bounced.connect(func(): _sfx.play_sound("bounce"))
		_player.dashed.connect(func(): _sfx.play_sound("dash"))
		_player.damaged.connect(_on_player_damaged)

	_show_cue("intro_start")


func _process(_delta: float) -> void:
	if _hud and _player and not _game_ended:
		_hud.set_dash_cooldown_ratio(_player.get_dash_cooldown_ratio())


func _on_coin_collected(_coin_node: Area3D) -> void:
	if _game_ended:
		return
	_score += 1
	_sfx.play_sound("coin", 0.05)
	_hud.set_score(_score, _total_coins)

	if _score == int(ceil(_total_coins * 0.5)):
		_show_cue("coin_halfway")

	if _score >= _total_coins:
		_trigger_end(true)


func _on_player_health_changed(current_hp: int, max_hp: int) -> void:
	if _hud:
		_hud.set_health(current_hp, max_hp)


func _on_player_damaged() -> void:
	_sfx.play_sound("hurt")
	_show_cue("enemy_hit")


func _on_player_died() -> void:
	if not _game_ended:
		_trigger_end(false)


func _trigger_end(victory: bool) -> void:
	_game_ended = true
	_player.set_active(false)
	for enemy in _enemies_root.get_children():
		if enemy.has_method("set_active"):
			enemy.set_active(false)

	var best_time: float = _load_best_time()
	if victory:
		var elapsed: float = _hud.get_elapsed_time()
		if best_time <= 0.0 or elapsed < best_time:
			best_time = elapsed
			_save_best_time(best_time)
		_sfx.play_sound("victory", 0.0)
		_show_cue("victory")
	else:
		_sfx.play_sound("gameover", 0.0)
		_show_cue("game_over")

	_hud.show_end_screen(victory, _score, _total_coins, best_time)


func _restart_game() -> void:
	get_tree().reload_current_scene()


func _load_voice_manifest() -> void:
	var path: String = "res://audio/voice_manifest.json"
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and parsed.has("cues"):
		for cue in parsed["cues"]:
			if cue is Dictionary and cue.has("id"):
				_voice_cues[cue["id"]] = cue


func _show_cue(cue_id: String) -> void:
	if not _hud or not _voice_cues.has(cue_id):
		return
	var cue: Dictionary = _voice_cues[cue_id]
	var text: String = str(cue.get("subtitle", ""))
	var dur: float = float(cue.get("duration_sec", 2.8))
	if not text.is_empty():
		_hud.show_subtitle(text, dur)


func _load_best_time() -> float:
	var cfg := ConfigFile.new()
	if cfg.load(BEST_TIME_PATH) == OK:
		return float(cfg.get_value("stats", "best_time", 0.0))
	return 0.0


func _save_best_time(val: float) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "best_time", val)
	cfg.save(BEST_TIME_PATH)


func _apply_procedural_temple_floor_texture() -> void:
	if not _floor_mesh:
		return
	var tex_size: int = 256
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	var base_a := Color(0.76, 0.62, 0.44)
	var base_b := Color(0.70, 0.56, 0.39)
	var grout := Color(0.36, 0.27, 0.19)
	var trim := Color(0.84, 0.68, 0.36)

	for y in range(tex_size):
		for x in range(tex_size):
			var tx: int = x % 64
			var ty: int = y % 64
			var tile_idx: int = ((x / 64) + (y / 64)) % 2
			var col: Color = base_a if tile_idx == 0 else base_b
			if tx < 3 or ty < 3 or tx > 61 or ty > 61:
				col = grout
			elif tx == 6 or ty == 6 or tx == 58 or ty == 58:
				col = col.lerp(trim, 0.38)
			else:
				var grain: float = sin(float(x) * 0.29 + float(y) * 0.17) * 0.025
				col = Color(clampf(col.r + grain, 0.0, 1.0), clampf(col.g + grain, 0.0, 1.0), clampf(col.b + grain, 0.0, 1.0))
			img.set_pixel(x, y, col)

	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(6.0, 6.0, 6.0)
	mat.roughness = 0.88
	mat.metallic = 0.05
	_floor_mesh.material_override = mat