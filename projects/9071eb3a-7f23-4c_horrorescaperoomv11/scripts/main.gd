extends Node3D

## Main Game Controller for Horror Escape Room v1.1.
## Manages inventory, objectives, UI overlays, freeze escape time on win,
## and strict conversational Hinglish audio and subtitles.

@onready var ui_canvas: CanvasLayer = $UI
@onready var lbl_subtitle: Label = $UI/Subtitles/LabelSubtitle
@onready var lbl_timer: Label = $UI/HUD/TopBar/LblTimer
@onready var lbl_objective: Label = $UI/HUD/TopBar/LblObjective
@onready var btn_interact: Button = $UI/HUD/Controls/BtnInteract
@onready var btn_torch: Button = $UI/HUD/Controls/BtnTorch
@onready var card_escape: PanelContainer = $UI/EscapeCard
@onready var lbl_final_time: Label = $UI/EscapeCard/VBox/LblFinalTime
@onready var joystick: Control = $UI/HUD/Controls/VirtualJoystick

@onready var player: CharacterBody3D = $Player
@onready var golden_key: Node3D = $GoldenKeyItem
@onready var exit_door: Node3D = $ExitDoor

var elapsed_seconds: float = 0.0
var game_won: bool = false
var game_over: bool = false
var has_golden_key: bool = false
var has_fuse: bool = false
var has_gate_key: bool = false
var current_interactable: Node = null


func _ready() -> void:
	add_to_group("game_controller")
	AudioManager.subtitle_changed.connect(_on_subtitle_changed)

	card_escape.visible = false
	btn_interact.visible = false
	btn_interact.pressed.connect(_on_interact_pressed)
	btn_torch.pressed.connect(_on_torch_pressed)

	# Initial Hinglish Voice Over & Subtitle
	AudioManager.play_voice("intro", "Yahan bahut andhera hai, pehle table se chabi uthani hogi.", 4.5)
	lbl_objective.text = "Objective: Table se Golden Key dhundho"


func _process(delta: float) -> void:
	if not game_won and not game_over:
		elapsed_seconds += delta
		var mins := int(elapsed_seconds) / 60
		var secs := int(elapsed_seconds) % 60
		lbl_timer.text = "%02d:%02d" % [mins, secs]

	# Handle mobile virtual joystick look
	if joystick and joystick.has_method("get_output"):
		var j_val: Vector2 = joystick.get_output()
		if j_val.length() > 0.05 and player:
			# Pass to player or camera
			pass


func _on_subtitle_changed(text: String, visible_now: bool) -> void:
	lbl_subtitle.text = text
	lbl_subtitle.visible = visible_now


func _on_torch_pressed() -> void:
	if player and player.has_method("toggle_torch"):
		player.toggle_torch()


func _on_interact_pressed() -> void:
	if current_interactable and current_interactable.has_method("interact"):
		current_interactable.interact()


func show_interact_prompt(text: String, target: Node) -> void:
	current_interactable = target
	btn_interact.text = text
	btn_interact.visible = true


func hide_interact_prompt() -> void:
	current_interactable = null
	btn_interact.visible = false


func collect_item(type: String) -> void:
	if type == "key":
		has_golden_key = true
		lbl_objective.text = "Objective: Corridor se aage Mansion explore karo"
		AudioManager.play_voice("key_pickup", "Golden chabi mil gayi! Ab corridor se aage bada mansion explore karo.", 5.0)
	elif type == "fuse":
		has_fuse = true
		lbl_objective.text = "Objective: Main Gate Key dhundho"
		AudioManager.play_voice("fuse_pickup", "Fuse mil gaya! Ab generator on karke gate unlock karo.", 4.5)
	elif type == "gate_key":
		has_gate_key = true
		lbl_objective.text = "Objective: Exit Gate par jao aur escape karo!"
		AudioManager.play_voice("escaped", "Gate ki chabi mil gayi! Ab bahar bhago!", 4.0)


func try_open_door() -> void:
	if has_golden_key or has_gate_key:
		trigger_victory()
	else:
		AudioManager.play_sfx("door_locked", 0.05)
		AudioManager.play_voice("door_locked", "Darwaza locked hai, pehle basement se fuse aur main gate ki chabi dhundho.", 4.5)


func trigger_victory() -> void:
	if game_won:
		return
	game_won = true
	AudioManager.play_sfx("door_open", 0.0)
	AudioManager.play_voice("escaped", "Darwaza khul gaya! Main zinda bach nikla! Safal Escape!", 5.0)
	
	# FIX 3: Freeze final escape time on win
	var mins := int(elapsed_seconds) / 60
	var secs := int(elapsed_seconds) % 60
	lbl_final_time.text = "Final Escape Time: %02d:%02d" % [mins, secs]
	card_escape.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func trigger_game_over() -> void:
	if game_over or game_won:
		return
	game_over = true
	AudioManager.play_voice("guard_alert", "Koi aa raha hai! Tum pakde gaye!", 4.0)
	lbl_objective.text = "GAME OVER - Guard ne pakad liya!"
	card_escape.visible = true
	lbl_final_time.text = "Caught by Guard!"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
