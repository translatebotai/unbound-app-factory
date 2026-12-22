class_name Interactable
extends Node3D

enum Kind {
	DOOR,
	EXIT_DOOR,
	FUSE_BOX,
	HIDE_SPOT,
	ITEM_FUSE,
	ITEM_KEY
}

@export var kind: Kind = Kind.DOOR
@export var display_label: String = "Kholo"
@export var hide_point: Vector3 = Vector3.ZERO
@export var hide_look_yaw: float = 0.0
@export var exit_point: Vector3 = Vector3.ZERO
@export var is_open: bool = false
@export var door_swing_angle: float = 1.65 # ~95 degrees in radians

var pivot_node: Node3D = null
var collision_shape: CollisionShape3D = null
var visual_node: Node3D = null
var padlock_node: Node3D = null
var status_light: OmniLight3D = null
var status_bulb_mat: StandardMaterial3D = null
var collected: bool = false
var _door_tween: Tween = null
var _base_yaw: float = 0.0
var _bob_time: float = 0.0
var _item_start_y: float = 0.0

signal door_interacted(door: Interactable, by_enemy: bool)
signal item_picked(item_kind: Kind, item: Interactable)
signal hide_requested(spot: Interactable)
signal exit_attempted(door: Interactable)
signal fuse_box_attempted(box: Interactable)

func _ready() -> void:
	_base_yaw = pivot_node.rotation.y if pivot_node != null else rotation.y
	if visual_node != null and (kind == Kind.ITEM_FUSE or kind == Kind.ITEM_KEY):
		_item_start_y = visual_node.position.y

func _process(delta: float) -> void:
	if (kind == Kind.ITEM_FUSE or kind == Kind.ITEM_KEY) and not collected and visual_node != null:
		_bob_time += delta
		visual_node.position.y = _item_start_y + sin(_bob_time * 2.4) * 0.045
		visual_node.rotation.y += delta * 1.15

func get_prompt(has_fuse: bool, has_key: bool, fuse_installed: bool) -> String:
	match kind:
		Kind.DOOR:
			return "Band Karo" if is_open else "Darwaza Kholo"
		Kind.HIDE_SPOT:
			return display_label
		Kind.ITEM_FUSE:
			return "Fuse Uthao"
		Kind.ITEM_KEY:
			return "Sunehri Chabi Uthao"
		Kind.FUSE_BOX:
			if fuse_installed:
				return "Fuse Chalu Hai"
			elif has_fuse:
				return "Fuse Lagao"
			else:
				return "Fuse Chahiye (Store Room)"
		Kind.EXIT_DOOR:
			if is_open:
				return "Bahar Bhaago!"
			elif fuse_installed and has_key:
				return "Sunehri Chabi Se Kholo"
			elif has_fuse and not fuse_installed:
				return "Fuse + Chabi Lagao"
			elif fuse_installed and not has_key:
				return "Sunehri Chabi Chahiye"
			elif has_key and not fuse_installed:
				return "Pehle Fuse Lagao"
			else:
				return "Band (Fuse + Chabi Chahiye)"
	return display_label

func interact(player_node: Node) -> void:
	if collected:
		return
	match kind:
		Kind.DOOR:
			toggle_door(false)
		Kind.HIDE_SPOT:
			emit_signal("hide_requested", self)
		Kind.ITEM_FUSE, Kind.ITEM_KEY:
			collected = true
			visible = false
			if collision_shape != null:
				collision_shape.set_deferred("disabled", true)
			emit_signal("item_picked", kind, self)
		Kind.FUSE_BOX:
			emit_signal("fuse_box_attempted", self)
		Kind.EXIT_DOOR:
			emit_signal("exit_attempted", self)

func toggle_door(by_enemy: bool = false) -> void:
	set_door_open(not is_open, by_enemy)

func set_door_open(open_state: bool, by_enemy: bool = false) -> void:
	if kind != Kind.DOOR and kind != Kind.EXIT_DOOR:
		return
	if is_open == open_state:
		return
	is_open = open_state
	var target_node: Node3D = pivot_node if pivot_node != null else self
	var target_yaw: float = _base_yaw + (door_swing_angle if is_open else 0.0)
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	_door_tween = create_tween()
	_door_tween.set_trans(Tween.TRANS_SINE)
	_door_tween.set_ease(Tween.EASE_OUT)
	_door_tween.tween_property(target_node, "rotation:y", target_yaw, 0.42 if not by_enemy else 0.3)
	if collision_shape != null:
		collision_shape.set_deferred("disabled", is_open)
	if not by_enemy:
		emit_signal("door_interacted", self, false)
	else:
		emit_signal("door_interacted", self, true)

func force_open_by_enemy() -> void:
	if kind == Kind.DOOR and not is_open:
		set_door_open(true, true)

func mark_fuse_installed() -> void:
	if status_light != null:
		status_light.light_color = Color(0.25, 1.0, 0.45, 1.0)
		status_light.light_energy = 1.6
	if status_bulb_mat != null:
		status_bulb_mat.albedo_color = Color(0.25, 1.0, 0.45, 1.0)
		status_bulb_mat.emission = Color(0.2, 1.0, 0.4, 1.0)
		status_bulb_mat.emission_energy_multiplier = 2.6

func unlock_exit_padlock() -> void:
	if padlock_node != null:
		padlock_node.visible = false
	set_door_open(true, false)

func reset_for_new_run() -> void:
	if kind == Kind.DOOR or kind == Kind.EXIT_DOOR:
		is_open = false
		if _door_tween != null and _door_tween.is_valid():
			_door_tween.kill()
		var target_node: Node3D = pivot_node if pivot_node != null else self
		target_node.rotation.y = _base_yaw
		if collision_shape != null:
			collision_shape.disabled = false
		if kind == Kind.EXIT_DOOR and padlock_node != null:
			padlock_node.visible = true
	elif kind == Kind.ITEM_FUSE or kind == Kind.ITEM_KEY:
		collected = false
		visible = true
		if collision_shape != null:
			collision_shape.disabled = false
	elif kind == Kind.FUSE_BOX:
		if status_light != null:
			status_light.light_color = Color(1.0, 0.2, 0.15, 1.0)
			status_light.light_energy = 1.2
		if status_bulb_mat != null:
			status_bulb_mat.albedo_color = Color(1.0, 0.22, 0.18, 1.0)
			status_bulb_mat.emission = Color(1.0, 0.18, 0.12, 1.0)
			status_bulb_mat.emission_energy_multiplier = 2.0