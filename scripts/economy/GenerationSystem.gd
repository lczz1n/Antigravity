extends Node
## Manages the shed's electrical grid capacity, active wattage load, and overload protection.

var max_grid_watts: float = 1200.0
var _last_used_watts: float = -1.0
var _last_max_watts: float = -1.0


func _ready() -> void:
	GameEvents.computer_state_changed.connect(_on_grid_relevant_change)
	refresh_grid()


func get_used_watts() -> float:
	return ComputerSystem.get_total_active_watts()


func get_available_watts() -> float:
	return maxf(0.0, max_grid_watts - get_used_watts())


func is_overloaded() -> bool:
	return get_used_watts() > max_grid_watts


func can_draw_power(additional_watts: float) -> bool:
	return (get_used_watts() + additional_watts) <= max_grid_watts


func upgrade_grid_capacity(extra_watts: float) -> void:
	max_grid_watts += extra_watts
	refresh_grid()


func refresh_grid() -> void:
	var used := get_used_watts()
	if not is_equal_approx(used, _last_used_watts) or not is_equal_approx(max_grid_watts, _last_max_watts):
		_last_used_watts = used
		_last_max_watts = max_grid_watts
		GameEvents.energy_grid_changed.emit(used, max_grid_watts, is_overloaded())


func _on_grid_relevant_change(_comp: Node3D, _state: int) -> void:
	refresh_grid()
