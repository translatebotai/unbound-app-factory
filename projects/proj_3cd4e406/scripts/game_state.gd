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

var current_zone: String = ""
var current_zone_label: String = ""

func reset_trip() -> void:
	fuel = 100.0
	health = 100.0
	passengers = 0
	speed_kmh = 0.0
	distance_remaining = 2400.0
	door_open = false
	indicator_state = 0
	trip_completed = false
	current_zone = ""
	current_zone_label = ""
	state_changed.emit()

func show_toast(msg: String) -> void:
	toast_message.emit(msg)

func set_zone(zone_id: String, label: String = "") -> void:
	if current_zone == zone_id:
		return
	current_zone = zone_id
	current_zone_label = label
	zone_changed.emit(zone_id)
	state_changed.emit()

func consume_fuel(amount: float) -> void:
	if fuel <= 0.0:
		return
	fuel = clampf(fuel - amount, 0.0, 100.0)
	if fuel <= 15.0 and fuel + amount > 15.0:
		show_toast("Low Fuel! Aage HP Petrol Pump par diesel bharwao.")
	elif fuel <= 0.0:
		show_toast("Diesel khatam ho gaya! Restart ya Petrol Pump dekho.")
	state_changed.emit()

func refill_fuel() -> bool:
	if fuel >= 99.0:
		show_toast("Tank pehle se full hai!")
		return false
	var needed: float = 100.0 - fuel
	var cost: int = maxi(20, int(needed * 1.5))
	if money < cost:
		show_toast("Paise kam hain! ₹%d chahiye." % cost)
		return false
	money -= cost
	fuel = 100.0
	show_toast("Diesel Full! (-₹%d)" % cost)
	state_changed.emit()
	return true

func apply_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	health = clampf(health - amount, 0.0, 100.0)
	if health <= 30.0 and health + amount > 30.0:
		show_toast("Bus ko heavy damage! Repair Shop par theek karwao.")
	state_changed.emit()

func repair_bus() -> bool:
	if health >= 99.0:
		show_toast("Bus bilkul theek hai, repair ki zaroorat nahi!")
		return false
	var missing: float = 100.0 - health
	var cost: int = maxi(30, int(missing * 2.0))
	if money < cost:
		show_toast("Paise kam hain! Repair ke liye ₹%d chahiye." % cost)
		return false
	money -= cost
	health = 100.0
	show_toast("Bus Repair Complete! (-₹%d)" % cost)
	state_changed.emit()
	return true

func board_passengers(count: int, fare_per_pax: int = 40) -> int:
	var space: int = max_passengers - passengers
	var added: int = mini(count, space)
	if added <= 0:
		show_toast("Bus full hai! Koi seat khali nahi.")
		return 0
	passengers += added
	var earned: int = added * fare_per_pax
	money += earned
	show_toast("%d Passengers chadh gaye! (+₹%d)" % [added, earned])
	state_changed.emit()
	return added

func complete_trip() -> void:
	if trip_completed:
		return
	trip_completed = true
	var bonus: int = 250 + (passengers * 35)
	money += bonus
	passengers = 0
	show_toast("City B pahunch gaye! Trip Bonus +₹%d" % bonus)
	trip_finished.emit(bonus)
	state_changed.emit()
