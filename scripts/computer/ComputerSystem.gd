extends Node
## Registry and aggregation layer for all ModularComputer instances in the world.
## Provides total TF and power consumption metrics for Economy/Energy phases.

var _computers: Array[ModularComputer] = []


func register_computer(computer: ModularComputer) -> void:
	if computer and not _computers.has(computer):
		_computers.append(computer)


func unregister_computer(computer: ModularComputer) -> void:
	_computers.erase(computer)


func get_all_computers() -> Array[ModularComputer]:
	return _computers


func get_total_active_tf() -> float:
	var total := 0.0
	for comp in _computers:
		if is_instance_valid(comp):
			total += comp.get_active_tf()
	return total


func get_total_active_watts() -> float:
	var total := 0.0
	for comp in _computers:
		if is_instance_valid(comp) and comp.state == ModularComputer.ComputerState.RUNNING:
			total += comp.get_total_power_watts()
	return total
