extends Node
## Manages player balance, passive compute income (TF), and active wattage operating costs.
## Prepared for shared wallet synchronization via MultiplayerSystem.

@export var starting_balance: float = 500.0
@export var income_per_tf_per_sec: float = 0.85
@export var cost_per_watt_per_sec: float = 0.015

var balance: float = 500.0
var _last_net_income: float = -999.0
var _last_active_tf: float = -999.0


func _ready() -> void:
	balance = starting_balance
	GameEvents.balance_changed.emit(balance, 0.0)


func _process(delta: float) -> void:
	tick_economy(delta)


func tick_economy(delta: float) -> void:
	if delta <= 0.0:
		return

	var active_tf := ComputerSystem.get_total_active_tf()
	var active_watts := ComputerSystem.get_total_active_watts()

	var gross_per_sec := active_tf * income_per_tf_per_sec
	var cost_per_sec := active_watts * cost_per_watt_per_sec
	var net_per_sec := gross_per_sec - cost_per_sec

	if not is_equal_approx(net_per_sec, _last_net_income) or not is_equal_approx(active_tf, _last_active_tf):
		_last_net_income = net_per_sec
		_last_active_tf = active_tf
		GameEvents.income_updated.emit(net_per_sec, active_tf)

	if not is_zero_approx(net_per_sec):
		var earned := net_per_sec * delta
		balance = maxf(0.0, balance + earned)
		GameEvents.balance_changed.emit(balance, earned)
		if earned > 0.0:
			ProgressionSystem.record_progress(earned, active_tf)


func get_net_income_per_sec() -> float:
	var active_tf := ComputerSystem.get_total_active_tf()
	var active_watts := ComputerSystem.get_total_active_watts()
	return (active_tf * income_per_tf_per_sec) - (active_watts * cost_per_watt_per_sec)


func can_afford(amount: float) -> bool:
	return balance >= amount


func spend_funds(amount: float, _reason: String = "") -> bool:
	if amount < 0.0 or not can_afford(amount):
		return false
	balance -= amount
	GameEvents.balance_changed.emit(balance, -amount)
	if MultiplayerSystem.is_shared_wallet_enabled():
		MultiplayerSystem.request_object_sync("economy_wallet", {"balance": balance})
	return true


func add_funds(amount: float, _reason: String = "") -> void:
	if amount <= 0.0:
		return
	balance += amount
	GameEvents.balance_changed.emit(balance, amount)
	if MultiplayerSystem.is_shared_wallet_enabled():
		MultiplayerSystem.request_object_sync("economy_wallet", {"balance": balance})
