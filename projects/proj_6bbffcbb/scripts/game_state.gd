extends Node

signal state_changed
signal toast_message(text: String)
signal subtitle_changed(speaker: String, text: String, duration: float)
signal zone_changed(zone_name: String)
signal bus_type_changed(bus_index: int)
signal trip_finished(earnings: int)

const ROUTE_LENGTH_M: float = RoadMath.ROUTE_LENGTH
const BUS_NAMES: Array[String] = [
	"MP Roadways Express",
	"Deluxe AC Volvo Coach",
	"Bhopal City Mini-Bus",
	"Highway Sleeper Bus"
]

var money: int = 500
var fuel: float = 100.0
var health: float = 100.0
var passengers: int = 0
var max_passengers: int = 20
var speed_kmh: float = 0.0
var bus_pos_z: float = 18.0
var distance_remaining: float = ROUTE_LENGTH_M
var route_progress: float = 0.0

var bus_type_index: int = 0
var door_open: bool = false
var headlights_on: bool = true
var cabin_light_on: bool = false
var wipers_on: bool = true
var indicator_state: int = 0 # -1 = Left, 0 = Off, 1 = Right
var use_steering_wheel: bool = true

var trip_completed: bool = false
var is_refueling: bool = false
var is_boarding: bool = false
var dhaba_break_active: bool = false

var current_zone: String = ""
var current_zone_label: String = ""

var _fuel_cost_accum: float = 0.0

func reset_trip() -> void:
	fuel = 100.0
	health = 100.0
	passengers = 0
	speed_kmh = 0.0
	bus_pos_z = 18.0
	distance_remaining = ROUTE_LENGTH_M
	route_progress = 0.0
	door_open = false
	headlights_on = true
	cabin_light_on = false
	wipers_on = true
	indicator_state = 0
	trip_completed = false
	is_refueling = false
	is_boarding = false
	dhaba_break_active = false
	current_zone = ""
	current_zone_label = ""
	_fuel_cost_accum = 0.0
	state_changed.emit()

func show_toast(msg: String) -> void:
	toast_message.emit(msg)

func show_subtitle(speaker: String, text: String, duration: float = 3.0) -> void:
	subtitle_changed.emit(speaker, text, duration)

func set_zone(zone_id: String, label: String = "") -> void:
	if current_zone == zone_id:
		return
	current_zone = zone_id
	current_zone_label = label
	if zone_id != "petrol_pump":
		is_refueling = false
	zone_changed.emit(zone_id)
	state_changed.emit()

func cycle_bus_type() -> void:
	bus_type_index = (bus_type_index + 1) % BUS_NAMES.size()
	show_toast("Bus Changed: %s" % BUS_NAMES[bus_type_index])
	bus_type_changed.emit(bus_type_index)
	state_changed.emit()

func get_bus_name() -> String:
	return BUS_NAMES[clampi(bus_type_index, 0, BUS_NAMES.size() - 1)]

func update_route_distance(bus_z: float) -> void:
	bus_pos_z = bus_z
	distance_remaining = clampf(ROUTE_LENGTH_M - bus_z, 0.0, ROUTE_LENGTH_M)
	route_progress = clampf(bus_z / ROUTE_LENGTH_M, 0.0, 1.0)

func consume_fuel(amount: float) -> void:
	if fuel <= 0.0:
		return
	var prev_fuel: float = fuel
	fuel = clampf(fuel - amount, 0.0, 100.0)
	if fuel <= 20.0 and prev_fuel > 20.0:
		show_toast("Low Diesel! Aage HP Petrol Pump par bharwa lena.")
	elif fuel <= 0.0:
		show_toast("Diesel khatam! Reset dabao ya Petrol Pump dekho.")
	state_changed.emit()

func refuel_step(delta: float) -> bool:
	if fuel >= 99.8:
		fuel = 100.0
		is_refueling = false
		show_toast("Diesel Tank Full! (100%)")
		state_changed.emit()
		return false

	var add_amt: float = minf(28.0 * delta, 100.0 - fuel)
	var cost_f: float = add_amt * 1.4
	_fuel_cost_accum += cost_f
	var deduct: int = int(_fuel_cost_accum)

	if deduct > money:
		is_refueling = false
		show_toast("Paise kam pad gaye! Itna hi diesel bhara.")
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
	var bonus: int = 450 + (passengers * 45)
	money += bonus
	show_toast("Bhopal ISBT pahunch gaye! Trip Bonus +₹%d" % bonus)
	trip_finished.emit(bonus)
	state_changed.emit()
