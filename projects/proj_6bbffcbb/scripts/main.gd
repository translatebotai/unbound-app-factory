extends Node3D

const WORLD_SCRIPT := preload("res://scripts/world_builder.gd")
const BUS_SCRIPT := preload("res://scripts/bus_controller.gd")
const TRAFFIC_SCRIPT := preload("res://scripts/traffic_manager.gd")
const HUD_SCRIPT := preload("res://scripts/hud_controller.gd")

const BUS_START_Z: float = 22.0
const BUS_START_LANE_X: float = 7.6

var _world: Node3D
var _bus: VehicleBody3D
var _traffic: Node3D
var _hud: CanvasLayer

func _ready() -> void:
	GameState.reset_trip()

	_world = WORLD_SCRIPT.new()
	_world.name = "World"
	add_child(_world)

	_bus = BUS_SCRIPT.new()
	_bus.name = "PlayerBus"
	_bus.position = RoadMath.road_to_world(BUS_START_Z, BUS_START_LANE_X, 0.35)
	_bus.rotation.y = RoadMath.get_road_yaw(BUS_START_Z)
	add_child(_bus)

	_traffic = TRAFFIC_SCRIPT.new()
	_traffic.name = "TrafficManager"
	add_child(_traffic)
	_traffic.setup(_bus, _world)

	_hud = HUD_SCRIPT.new()
	_hud.name = "HUD"
	add_child(_hud)
	_hud.setup(_bus, _world)
	_hud.restart_requested.connect(_on_restart_requested)

	SoundManager.start_engine()
	GameState.show_toast("Kasba Bus Stand aage hai! Sawari bharo aur Bhopal ISBT chalo.")

func _on_restart_requested() -> void:
	GameState.reset_trip()
	get_tree().reload_current_scene()
