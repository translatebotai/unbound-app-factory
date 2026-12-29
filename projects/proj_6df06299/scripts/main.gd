extends Node3D

const WORLD_SCRIPT := preload("res://scripts/lane_world.gd")
const SQUAD_SCRIPT := preload("res://scripts/squad_controller.gd")
const ENEMY_SCRIPT := preload("res://scripts/enemy_manager.gd")
const GATE_SCRIPT := preload("res://scripts/gate_manager.gd")
const HUD_SCRIPT := preload("res://scripts/hud_controller.gd")

var _world: Node3D
var _squad: Node3D
var _enemy_mgr: Node3D
var _gate_mgr: Node3D
var _hud: CanvasLayer

var _stage_elapsed: float = 0.0
var _stage_duration: float = 28.0
var _wave_timer: float = 0.0
var _gate_timer: float = 0.0
var _wave_index: int = 0
var _gate_index: int = 0
var _boss_spawned: bool = false
var _boss_delay: float = 0.0

func _ready() -> void:
	_world = WORLD_SCRIPT.new()
	_world.name = "LaneWorld"
	add_child(_world)

	_squad = SQUAD_SCRIPT.new()
	_squad.name = "SquadController"
	add_child(_squad)

	_enemy_mgr = ENEMY_SCRIPT.new()
	_enemy_mgr.name = "EnemyManager"
	add_child(_enemy_mgr)

	_gate_mgr = GATE_SCRIPT.new()
	_gate_mgr.name = "GateManager"
	add_child(_gate_mgr)

	_hud = HUD_SCRIPT.new()
	_hud.name = "HudController"
	add_child(_hud)

	# Wire cross-references
	_squad.setup(_enemy_mgr, _world)
	_enemy_mgr.setup(_squad, _world)
	_gate_mgr.setup(_squad, _world)

	# Connect UI & State signals
	_hud.start_requested.connect(_on_start_requested)
	_hud.next_stage_requested.connect(_on_next_stage_requested)
	_hud.retry_requested.connect(_on_retry_requested)
	GameState.stage_cleared.connect(_on_stage_ended)
	GameState.game_over_triggered.connect(_on_game_over)

	# Idle preview highway scroll while on start screen
	_world.set_scroll_speed(6.0)

func _begin_stage(stage_num: int) -> void:
	_enemy_mgr.reset_for_stage()
	_gate_mgr.reset_for_stage()

	GameState.start_stage(stage_num)
	_squad.reset_for_stage()

	_stage_elapsed = 0.0
	_stage_duration = 26.0 + minf(12.0, float(stage_num - 1) * 2.5)
	_wave_index = 0
	_gate_index = 0
	_boss_spawned = false
	_boss_delay = 1.4

	# Quick first gate + wave so action starts immediately
	_gate_timer = 1.2
	_wave_timer = 2.6

	_world.set_scroll_speed(14.5 + minf(4.0, float(stage_num - 1) * 0.45))
	_hud.hide_overlay_for_play(stage_num == 1)
	GameState.banner_message.emit("STAGE %d - FIGHT!" % stage_num, Color(0.28, 0.90, 1.0))

func _process(delta: float) -> void:
	if not GameState.is_playing:
		return

	if not _boss_spawned:
		_stage_elapsed += delta
		GameState.stage_progress = clampf(_stage_elapsed / maxf(1.0, _stage_duration), 0.0, 1.0)

		if _stage_elapsed < _stage_duration:
			_gate_timer -= delta
			if _gate_timer <= 0.0:
				_gate_mgr.spawn_gate_pair(GameState.stage, _gate_index)
				_gate_index += 1
				_gate_timer = 5.4

			_wave_timer -= delta
			if _wave_timer <= 0.0:
				_enemy_mgr.spawn_wave(GameState.stage, _wave_index)
				_wave_index += 1
				_wave_timer = maxf(3.3, 4.7 - float(GameState.stage) * 0.14)
		else:
			# Stage run complete -> brief breather then Boss showdown!
			_boss_delay -= delta
			if _boss_delay <= 0.0:
				_boss_spawned = true
				_world.set_scroll_speed(5.0)
				_enemy_mgr.spawn_boss(GameState.stage)

func _on_start_requested() -> void:
	_begin_stage(GameState.stage)

func _on_next_stage_requested() -> void:
	_begin_stage(GameState.stage + 1)

func _on_retry_requested() -> void:
	_begin_stage(GameState.stage)

func _on_stage_ended(_stage_num: int, _reward: int) -> void:
	_world.set_scroll_speed(2.0)

func _on_game_over(_stage_num: int) -> void:
	_world.set_scroll_speed(0.0)
