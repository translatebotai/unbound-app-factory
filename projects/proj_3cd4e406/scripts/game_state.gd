extends Node

signal state_changed
signal toast_message(text: String)
signal zone_changed(zone_name: String)
signal trip_finished(earnings: int)

var money: int = 500
var fuel: float = 100.0
var health: float = 100.0
var passengers: int = 0
var max_passengers: int = 32
var speed_kmh: float = 0.0
var distance_remaining: float = 2400.0

var door_open: bool = false
var headlights_on: bool = false
var indicator_state: int = 0 # -1 = Left, 0 = Off, 1 = Right
var use_steering_wheel: bool = true
var trip_completed: bool = false
var is_refueling: bool = false
var is_boarding: bool = false

var current_zone: String = ""
var current_zone_label: String = ""

var _fuel_cost_accum: float = 0.0

func reset_trip() -> void:
	fuel = 100.0
	health = 100.0
	passengers = 0
	speed_kmh = 0.0
	distance_remaining = 2400.0
	door_open = false
	indicator_state = 0
	trip_completed = false
	is_refueling = false
	is_boarding = false
	current_zone = ""
	current_zone_label = ""
	_fuel_cost_accum = 0.0
	state_changed.emit()

func show_toast(msg: String) -> void:
	toast_message.emit(msg)

func set_zone(zone_id: String, label: String = "") -> void:
	if current_zone == zone_id:
		return
	current_zone = zone_id
	current_zone_label = label
	if zone_id != "petrol_pump":
		is_refueling = false
	zone_changed.emit(zone_id)
	state_changed.emit()

func consume_fuel(amount: float) -> void:
	if fuel <= 0.0:
		return
	var prev_fuel: float = fuel
	fuel = clampf(fuel - amount, 0.0, 100.0)
	if fuel <= 18.0 and prev_fuel > 18.0:
		show_toast("Low Diesel! Aage HP Petrol Pump par bharwa lena.")
	elif fuel <= 0.0:
		show_toast("Diesel khatam! Reset dabao ya Petrol Pump dekho.")
	state_changed.emit()

func refuel_step(delta: float) -> bool:
	if fuel >= 99.8:
		fuel = 100.0
		is_refueling = false
		show_toast("Diesel Tank Full!")
		state_changed.emit()
		return false

	var add_amt: float = minf(28.0 * delta, 100.0 - fuel)
	var cost_f: float = add_amt * 1.4
	_fuel_cost_accum += cost_f
	var deduct: int = int(_fuel_cost_accum)

	if deduct > money:
		is_refueling = false
		show_toast("Paise khatam ho gaye! Itna hi diesel bhara.")
		state_changed.emit()
		return false

	if deduct > 0:
		money -= deduct
		_fuel_cost_accum -= float(deduct)

	fuel = clampf(fuel + add_amt, 0.0, 100.0)
	state_changed.emit()
	return true

func apply_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	var prev_hp: float = health
	health = clampf(health - amount, 0.0, 100.0)
	if health <= 35.0 and prev_hp > 35.0:
		show_toast("Bus ko damage hua hai! Highway Repair Shop par theek karwao.")
	state_changed.emit()

func repair_bus() -> bool:
	if health >= 99.0:
		show_toast("Bus bilkul theek hai, repair ki zaroorat nahi!")
		return false
	var missing: float = 100.0 - health
	var cost: int = maxi(30, int(missing * 1.8))
	if money < cost:
		show_toast("Paise kam hain! Repair ke liye ₹%d chahiye." % cost)
		return false
	money -= cost
	health = 100.0
	show_toast("Bus Repair Complete! (-₹%d)" % cost)
	state_changed.emit()
	return true

func board_one_passenger(fare: int = 45) -> bool:
	if passengers >= max_passengers:
		return false
	passengers += 1
	money += fare
	state_changed.emit()
	return true

func complete_trip() -> void:
	if trip_completed:
		return
	trip_completed = true
	var bonus: int = 300 + (passengers * 40)
	money += bonus
	passengers = 0
	show_toast("City B pahunch gaye! Trip Bonus +₹%d" % bonus)
	trip_finished.emit(bonus)
	state_changed.emit()
