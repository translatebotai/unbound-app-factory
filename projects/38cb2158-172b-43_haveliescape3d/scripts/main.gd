extends Node3D

const WorldBuilder = preload("res://scripts/world_builder.gd")
const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const HUDScript = preload("res://scripts/hud.gd")
const AudioManagerScript = preload("res://scripts/audio_manager.gd")

var player: CharacterBody3D
var enemy: CharacterBody3D
var hud: CanvasLayer
var audio_manager: Node
var elapsed := 0.0
var game_state := "playing"
var objective := "Bedroom se Fuse uthao."
var has_fuse := false
var has_key := false
var power_on := false
var hidden := false
var interact_target: Node3D
var world: Node3D

func _ready() -> void:
	Engine.max_fps = 60
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	world = WorldBuilder.new()
	world.name = "ProceduralHaveli"
	add_child(world)
	world.build(self)
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerScript)
	add_child(player)
	player.global_position = Vector3(0, 0.15, 3.0)
	enemy = CharacterBody3D.new()
	enemy.name = "HaveliGuard"
	enemy.set_script(EnemyScript)
	add_child(enemy)
	enemy.global_position = Vector3(0, 0.1, -12)
	hud = CanvasLayer.new()
	hud.name = "HUD"
	hud.layer = 10
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.set_script(HUDScript)
	add_child(hud)
	audio_manager = AudioManagerScript.new()
	audio_manager.name = "AudioManager"
	add_child(audio_manager)
	hud.setup(self)
	audio_manager.play_event("intro")
	_update_objective()

func _process(delta: float) -> void:
	if game_state != "playing":
		return
	elapsed += delta
	if hud:
		hud.set_timer(elapsed)

func _update_objective() -> void:
	if not has_fuse:
		objective = "Bedroom se Fuse uthao."
	elif not power_on:
		objective = "Main hall ke power box mein Fuse lagao."
	elif not has_key:
		objective = "Storeroom se Golden Key dhundho."
	else:
		objective = "Main Exit Gate unlock karke escape karo."
	if hud:
		hud.refresh_status()

func on_interact(target: Node3D) -> void:
	if game_state != "playing" or target == null:
		return
	var kind := str(target.get_meta("kind", ""))
	match kind:
		"fuse":
			if not has_fuse:
				has_fuse = true
				target.queue_free()
				audio_manager.play_event("fuse_pickup")
				_update_objective()
		"power":
			if has_fuse and not power_on:
				power_on = true
				target.get_node("Lamp").light_energy = 2.0
				objective = "Storeroom se Golden Key lo."
				_update_objective()
			elif not has_fuse:
				audio_manager.play_event("door_locked")
		"key":
			if not has_key:
				has_key = true
				target.queue_free()
				audio_manager.play_event("key_pickup")
				_update_objective()
		"gate":
			if has_fuse and has_key and power_on:
				win_game()
			else:
				audio_manager.play_event("door_locked")
		"hide":
			if not hidden:
				hidden = true
				player.enter_hide(target.global_position)
				enemy.set_player_hidden(true)
				audio_manager.play_event("hide_almirah")
				hud.set_hidden(true)
		"exit_hide":
			if hidden:
				hidden = false
				player.exit_hide()
				enemy.set_player_hidden(false)
				hud.set_hidden(false)

func get_nearest_interaction() -> Node3D:
	if player == null:
		return null
	var best: Node3D
	var best_distance := 2.8
	for node in get_tree().get_nodes_in_group("interactables"):
		if not is_instance_valid(node):
			continue
		var kind := str(node.get_meta("kind", ""))
		if hidden and kind != "exit_hide":
			continue
		if not hidden and kind == "exit_hide":
			continue
		var d := player.global_position.distance_to(node.global_position)
		if d < best_distance:
			best_distance = d
			best = node
	return best

func game_over() -> void:
	if game_state != "playing":
		return
	game_state = "over"
	hud.show_end_screen("Pakde Gaye! (Game Over)", false)

func win_game() -> void:
	if game_state != "playing":
		return
	game_state = "won"
	audio_manager.play_event("escaped")
	hud.show_end_screen("Bach Gaye! Haveli se Escape!", true)

func restart_game() -> void:
	get_tree().reload_current_scene()
