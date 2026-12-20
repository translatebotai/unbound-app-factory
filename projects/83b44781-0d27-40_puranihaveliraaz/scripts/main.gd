extends Node3D

## Root orchestrator for Purani Haveli: Raaz.
## Starts IMMEDIATELY inside the playable 3D Haveli room (zero blocking intro overlay!).

var _sfx: AudioSFX
var _story: StoryManager
var _world: WorldBuilder
var _player: PlayerController
var _enemy: EnemyPret
var _hud: GameHUD


func _ready() -> void:
	Engine.max_fps = 60
	get_tree().paused = false
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)

	_sfx = AudioSFX.new()
	add_child(_sfx)

	_story = StoryManager.new()
	add_child(_story)

	_world = WorldBuilder.new()
	add_child(_world)
	_world.build_haveli()

	_player = PlayerController.new()
	add_child(_player)
	_player.setup(_world, _sfx)
	_player.set_spawn(Vector3(0.0, 0.08, 3.6), 0.0)

	_enemy = EnemyPret.new()
	add_child(_enemy)
	_enemy.setup(_player, _sfx)
	_enemy.reset_enemy(Vector3(8.0, 0.05, 0.2))

	_hud = GameHUD.new()
	add_child(_hud)

	_connect_signals()
	_story.start_story()


func _connect_signals() -> void:
	_hud.joystick.output_changed.connect(_player.set_move_input)
	_hud.look_swiped.connect(_player.apply_look_delta)
	_hud.torch_pressed.connect(_player.toggle_torch)
	_hud.action_pressed.connect(_on_action_pressed)
	_hud.play_again_pressed.connect(_on_play_again)

	_player.interact_target_changed.connect(_hud.set_action_target)
	_player.torch_toggled.connect(_hud.set_torch_state)
	_player.hidden_state_changed.connect(_hud.set_hidden_overlay)

	_enemy.player_spotted.connect(_story.on_enemy_spotted_player)
	_enemy.player_caught.connect(_story.on_player_caught)
	_enemy.danger_level_changed.connect(_hud.set_danger_vignette)

	_story.objective_changed.connect(_hud.set_objective)
	_story.subtitle_changed.connect(_hud.set_subtitle)
	_story.inventory_changed.connect(_hud.set_inventory)
	_story.power_restored.connect(_world.restore_power_lights)
	_story.game_won.connect(_on_game_won)
	_story.game_over.connect(_on_game_over)


func _process(_delta: float) -> void:
	_hud.set_timer(_story.elapsed_time)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E or event.keycode == KEY_SPACE:
			_on_action_pressed()
		elif event.keycode == KEY_F:
			_player.toggle_torch()


func _on_action_pressed() -> void:
	if not _story.is_running:
		return

	if _player.is_hidden:
		_player.exit_almirah()
		return

	var target := _player.get_current_target()
	if target.is_empty():
		return

	var id := String(target.get("id", ""))
	match id:
		"basement_key":
			_sfx.play_pickup()
			_world.hide_pickup("basement_key")
			_story.on_basement_key_picked()

		"power_fuse":
			_sfx.play_pickup()
			_world.hide_pickup("power_fuse")
			_story.on_fuse_picked()

		"crowbar":
			_sfx.play_pickup()
			_world.hide_pickup("crowbar")
			_story.on_crowbar_picked()

		"main_key":
			_sfx.play_pickup()
			_world.hide_pickup("main_key")
			_story.on_main_key_picked()

		"basement_door":
			if _story.has_basement_key:
				_sfx.play_door()
				_world.open_basement_door()
				_enemy.on_basement_unlocked()
				_story.on_basement_unlocked()
			else:
				_sfx.play_locked()
				_story.show_transient_subtitle("Basement ka darwaza band hai! Pehle upar Bedroom se chabi dhundho.", 3.2)

		"fuse_box":
			if _story.has_power_fuse:
				_sfx.play_fuse_on()
				_story.on_fuse_installed()
			else:
				_sfx.play_locked()
				_story.show_transient_subtitle("Fuse box khali hai! Basement se Main Power Fuse lekar aao.", 3.2)

		"safe":
			if not _story.fuse_installed:
				_sfx.play_locked()
				_story.show_transient_subtitle("Pehle neeche Hall ke Fuse Box mein bijli chalu karo!", 3.2)
			elif _story.has_crowbar:
				_sfx.play_safe_break()
				_world.open_safe()
				_story.on_safe_opened()
			else:
				_sfx.play_locked()
				_story.show_transient_subtitle("Tijori lock hai! Kitchen se Crowbar lekar aao.", 3.2)

		"main_gate":
			if _story.has_main_key:
				_sfx.play_door()
				_world.open_main_gate()
				_story.on_player_escaped()
			else:
				_sfx.play_locked()
				_story.show_transient_subtitle("Main Gate lock hai! Study Room ki tijori se Golden Chabi nikalo.", 3.2)

		"almirah_hall", "almirah_kitchen", "almirah_basement":
			var spot := _world.get_almirah_spot(id)
			if not spot.is_empty():
				_player.enter_almirah(id, spot["hide_pos"], spot["exit_pos"], float(spot["look_yaw"]))


func _on_game_won(final_time: float) -> void:
	_player.input_enabled = false
	_enemy.ai_active = false
	_sfx.play_escaped()
	_hud.show_escaped(final_time)


func _on_game_over(final_time: float) -> void:
	_player.input_enabled = false
	_enemy.ai_active = false
	_sfx.play_caught()
	_hud.show_game_over(final_time)


func _on_play_again() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
