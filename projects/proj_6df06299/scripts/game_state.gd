extends Node

signal state_changed
signal squad_changed(new_count: int, delta_val: int)
signal boss_updated(active: bool, boss_name: String, hp: float, max_hp: float)
signal banner_message(text: String, color: Color)
signal stage_cleared(stage_num: int, reward_coins: int)
signal game_over_triggered(stage_num: int)

const MAX_VISUAL_SQUAD: int = 45
const MAX_LOGICAL_SQUAD: int = 120

var stage: int = 1
var coins: int = 0
var squad_count: int = 3
var fire_rate: float = 4.2
var bullet_damage: float = 14.0
var stage_progress: float = 0.0

var is_playing: bool = false
var is_game_over: bool = false
var is_stage_clear: bool = false

var boss_active: bool = false
var boss_name: String = ""
var boss_hp: float = 0.0
var boss_max_hp: float = 100.0
var kills_in_stage: int = 0

# Persistent upgrades (bought with coins between stages)
var upgrade_squad_lvl: int = 0
var upgrade_damage_lvl: int = 0
var upgrade_rate_lvl: int = 0

func start_stage(stage_num: int) -> void:
	stage = maxi(1, stage_num)
	squad_count = 3 + upgrade_squad_lvl
	fire_rate = 4.2 + float(upgrade_rate_lvl) * 0.45
	bullet_damage = 14.0 + float(upgrade_damage_lvl) * 3.5
	stage_progress = 0.0
	kills_in_stage = 0

	is_playing = true
	is_game_over = false
	is_stage_clear = false

	boss_active = false
	boss_name = ""
	boss_hp = 0.0
	boss_max_hp = 100.0

	boss_updated.emit(false, "", 0.0, 100.0)
	squad_changed.emit(squad_count, 0)
	state_changed.emit()

func get_boss_type_for_stage(s: int) -> String:
	var idx: int = (s - 1) % 3
	match idx:
		0:
			return "juggernaut"
		1:
			return "mech"
		_:
			return "overlord"

func get_boss_display_name(b_type: String) -> String:
	match b_type:
		"juggernaut":
			return "JUGGERNAUT BUTCHER"
		"mech":
			return "CYBER BIO-MECH"
		_:
			return "OVERLORD TITAN"

func apply_gate(op: String, val: float) -> void:
	if not is_playing:
		return
	var old_count: int = squad_count
	var is_positive: bool = true
	var msg: String = ""

	match op:
		"add":
			squad_count = clampi(squad_count + int(val), 1, MAX_LOGICAL_SQUAD)
			msg = "+%d SOLDIERS!" % int(val)
		"mul":
			squad_count = clampi(int(roundf(float(squad_count) * val)), 1, MAX_LOGICAL_SQUAD)
			msg = "x%d SQUAD BOOST!" % int(val)
		"sub":
			is_positive = false
			squad_count = maxi(0, squad_count - int(val))
			msg = "-%d SOLDIERS!" % int(val)
		"div":
			is_positive = false
			squad_count = maxi(1, int(floorf(float(squad_count) / maxf(1.0, val))))
			msg = "SQUAD /%d!" % int(val)
		"rate":
			fire_rate = clampf(fire_rate + val, 2.5, 11.0)
			msg = "FIRE RATE UP!"
		"dmg":
			bullet_damage = clampf(bullet_damage + val, 8.0, 120.0)
			msg = "DAMAGE +%d!" % int(val)

	if is_positive:
		SoundManager.play_gate_good()
		banner_message.emit(msg, Color(0.24, 0.96, 0.52))
	else:
		SoundManager.play_gate_bad()
		banner_message.emit(msg, Color(1.0, 0.30, 0.28))

	if squad_count <= 0:
		squad_changed.emit(0, -old_count)
		trigger_game_over()
		return

	if squad_count != old_count:
		squad_changed.emit(squad_count, squad_count - old_count)
	state_changed.emit()

func damage_squad(loss: int) -> void:
	if not is_playing or loss <= 0:
		return
	var old_count: int = squad_count
	squad_count = maxi(0, squad_count - loss)
	SoundManager.play_squad_hurt()
	squad_changed.emit(squad_count, squad_count - old_count)
	state_changed.emit()
	if squad_count <= 0:
		trigger_game_over()

func add_coins(amount: int) -> void:
	coins += maxi(0, amount)
	state_changed.emit()

func set_boss_state(active: bool, b_name: String, hp: float, max_hp: float) -> void:
	boss_active = active
	boss_name = b_name
	boss_hp = maxf(0.0, hp)
	boss_max_hp = maxf(1.0, max_hp)
	boss_updated.emit(boss_active, boss_name, boss_hp, boss_max_hp)

func trigger_stage_clear() -> void:
	if not is_playing or is_stage_clear:
		return
	is_playing = false
	is_stage_clear = true
	boss_active = false
	var reward: int = 80 + stage * 45 + squad_count * 4
	coins += reward
	SoundManager.play_stage_win()
	boss_updated.emit(false, "", 0.0, 100.0)
	stage_cleared.emit(stage, reward)
	state_changed.emit()

func trigger_game_over() -> void:
	if is_game_over:
		return
	is_playing = false
	is_game_over = true
	SoundManager.play_game_over()
	game_over_triggered.emit(stage)
	state_changed.emit()

func get_upgrade_cost(kind: String) -> int:
	match kind:
		"squad":
			return 60 + upgrade_squad_lvl * 55
		"damage":
			return 50 + upgrade_damage_lvl * 45
		_:
			return 55 + upgrade_rate_lvl * 50

func buy_upgrade(kind: String) -> bool:
	var cost: int = get_upgrade_cost(kind)
	if coins < cost:
		return false
	coins -= cost
	match kind:
		"squad":
			upgrade_squad_lvl += 1
		"damage":
			upgrade_damage_lvl += 1
		_:
			upgrade_rate_lvl += 1
	SoundManager.play_gate_good()
	state_changed.emit()
	return true
