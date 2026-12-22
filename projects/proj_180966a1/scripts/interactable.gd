extends Area3D
## Reusable interactable object for doors, hiding spots, items, barricades, fuse box, and main gate.

@export var kind: String = "item" # "item", "door", "hide_bed", "hide_wardrobe", "plank_barricade", "fuse_box", "main_gate"
@export var item_id: String = "" # "hammer", "fuse", "master_key", "coin"
@export var prompt_label: String = "INTERACT"
@export var required_item: String = ""

var is_open: bool = false
var is_unlocked: bool = false
var is_used: bool = false
var pivot_node: Node3D = null
var hide_cam_point: Vector3 = Vector3.ZERO
var hide_exit_point: Vector3 = Vector3.ZERO
var closed_yaw: float = 0.0
var open_yaw: float = 1.55
var target_yaw: float = 0.0

signal interacted(obj)

func _ready() -> void:
	collision_layer = 8 # Layer 4: Interactable
	collision_mask = 0
	monitoring = false
	monitorable = true


func _process(delta: float) -> void:
	if (kind == "door" or kind == "main_gate") and pivot_node != null:
		pivot_node.rotation.y = lerp_angle(pivot_node.rotation.y, target_yaw, minf(delta * 4.5, 1.0))


func toggle_door() -> void:
	is_open = not is_open
	target_yaw = open_yaw if is_open else closed_yaw


func open_permanently(angle: float = 1.7) -> void:
	is_open = true
	is_unlocked = true
	target_yaw = closed_yaw + angle


func can_interact() -> bool:
	if is_used and kind in ["item", "plank_barricade", "fuse_box"]:
		return false
	return true


func get_display_prompt(player_has_item: Callable) -> String:
	match kind:
		"door":
			return "BAND KARO" if is_open else "KHOLO"
		"hide_bed":
			return "CHHUPO (BED)"
		"hide_wardrobe":
			return "CHHUPO (ALMARI)"
		"item":
			if item_id == "hammer":
				return "HATHODA LO"
			elif item_id == "fuse":
				return "FUSE LO"
			elif item_id == "master_key":
				return "MASTER KEY LO"
			else:
				return "UTHAO"
		"plank_barricade":
			if player_has_item.call("hammer"):
				return "TAKHTA TODO"
			return "HATHODA CHAHIYE"
		"fuse_box":
			if player_has_item.call("fuse"):
				return "FUSE LAGAO"
			return "FUSE CHAHIYE"
		"main_gate":
			return "GATE KHOLO"
	return prompt_label