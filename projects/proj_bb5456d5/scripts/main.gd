extends Node3D

@onready var hud: CanvasLayer = $HUD
@onready var player: CharacterBody3D = $Player
@onready var coins_root: Node3D = $Coins
@onready var enemies_root: Node3D = $Enemies
@onready var nav_region: NavigationRegion3D = $NavigationRegion3D

var score: int = 0
var total_coins: int = 10
var max_lives: int = 3
var lives: int = 3
var game_over: bool = false
var voice_cues: Dictionary = {}

func _ready() -> void:
	_load_voice_manifest()
	total_coins = coins_root.get_child_count()
	_setup_coins()
	_setup_enemies()

	if player.has_signal("damaged"):
		player.damaged.connect(_on_player_damaged)

	if hud.has_signal("joystick_changed"):
		hud.joystick_changed.connect(player.set_touch_move)
	if hud.has_signal("jump_pressed"):
		hud.jump_pressed.connect(player.request_jump)
	if hud.has_signal("restart_requested"):
		hud.restart_requested.connect(_restart_game)

	hud.update_score(score, total_coins)
	hud.update_lives(lives, max_lives)
	hud.hide_end_panel()
	_show_cue("intro")

	# Defer navigation mesh baking so physics shapes are fully registered on frame 1.
	call_deferred("_bake_navmesh_safely")

func _bake_navmesh_safely() -> void:
	if nav_region != null and nav_region.navigation_mesh != null:
		nav_region.bake_navigation_mesh(false)

func _load_voice_manifest() -> void:
	var path := "res://audio/voice_manifest.json"
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("cues"):
		voice_cues = parsed["cues"]

func _show_cue(key: String) -> void:
	if not voice_cues.has(key):
		return
	var cue: Dictionary = voice_cues[key]
	var speaker: String = str(cue.get("speaker", ""))
	var text: String = str(cue.get("text", ""))
	var duration: float = float(cue.get("duration", 3.0))
	hud.show_subtitle(speaker, text, duration)

func _setup_coins() -> void:
	for coin in coins_root.get_children():
		if coin.has_signal("collected"):
			coin.collected.connect(_on_coin_collected)

func _setup_enemies() -> void:
	var patrol_sets: Array = [
		[
			Vector3(-9.5, 0.02, -8.5),
			Vector3(9.5, 0.02, -8.5),
			Vector3(9.5, 0.02, -1.5),
			Vector3(-9.5, 0.02, -1.5)
		],
		[
			Vector3(9.5, 0.02, 5.5),
			Vector3(-9.5, 0.02, 5.5),
			Vector3(-5.0, 0.02, -3.5),
			Vector3(5.0, 0.02, -3.5)
		]
	]
	var idx := 0
	for enemy in enemies_root.get_children():
		if enemy.has_method("setup"):
			var route: Array = patrol_sets[idx % patrol_sets.size()]
			enemy.setup(player, route)
		idx += 1

func _on_coin_collected(_coin_node: Node3D) -> void:
	if game_over:
		return
	score += 1
	hud.update_score(score, total_coins)
	if score == int(ceil(float(total_coins) * 0.5)) and score < total_coins:
		_show_cue("halfway")
	elif score >= total_coins:
		_trigger_victory()

func _on_player_damaged(knockback_dir: Vector3) -> void:
	if game_over:
		return
	lives = max(0, lives - 1)
	hud.update_lives(lives, max_lives)
	hud.flash_damage()
	Input.vibrate_handheld(90)
	if player.has_method("apply_hit_knockback"):
		player.apply_hit_knockback(knockback_dir)
	if lives <= 0:
		_trigger_game_over()
	else:
		_show_cue("hit")

func _trigger_victory() -> void:
	game_over = true
	player.set_input_enabled(false)
	_set_enemies_active(false)
	hud.show_end_panel(true, score, total_coins)
	_show_cue("victory")

func _trigger_game_over() -> void:
	game_over = true
	player.set_input_enabled(false)
	_set_enemies_active(false)
	hud.show_end_panel(false, score, total_coins)
	_show_cue("gameover")

func _set_enemies_active(active: bool) -> void:
	for enemy in enemies_root.get_children():
		if enemy.has_method("set_active"):
			enemy.set_active(active)

func _restart_game() -> void:
	get_tree().reload_current_scene()