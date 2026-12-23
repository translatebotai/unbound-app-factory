extends Node

signal item_collected(item_name: String)
signal game_won
signal game_over

var has_fuse: bool = false
var has_golden_key: bool = false
var is_hiding: bool = false
var is_game_over: bool = false

func _ready() -> void:
	print("Haveli Escape 3D GameManager Initialized.")

func collect_item(item_name: String) -> void:
	if item_name == "fuse":
		has_fuse = true
		emit_signal("item_collected", "Electrical Fuse")
		print("Picked up Fuse!")
	elif item_name == "golden_key":
		has_golden_key = true
		emit_signal("item_collected", "Golden Master Key")
		print("Picked up Golden Master Key!")

func trigger_win() -> void:
	if is_game_over: return
	is_game_over = true
	emit_signal("game_won")

func trigger_game_over() -> void:
	if is_game_over || is_hiding: return
	is_game_over = true
	emit_signal("game_over")
