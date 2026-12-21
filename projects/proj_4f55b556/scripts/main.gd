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