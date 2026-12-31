extends Node
## Manages player progression levels, milestones, and shop tier unlocks.

const LEVEL_THRESHOLDS: Array[Dictionary] = [
	{"level": 1, "min_earned": 0.0, "min_tf": 0.0, "title": "Garagem Inicial"},
	{"level": 2, "min_earned": 150.0, "min_tf": 15.0, "title": "Estação Otimizada"},
	{"level": 3, "min_earned": 600.0, "min_tf": 35.0, "title": "Cluster do Galpão"},
	{"level": 4, "min_earned": 1800.0, "min_tf": 75.0, "title": "Data Center Neural"},
]

var current_level: int = 1
var current_title: String = "Garagem Inicial"
var total_earned: float = 0.0
var peak_active_tf: float = 0.0


func record_progress(earned_delta: float, active_tf: float) -> void:
	if earned_delta > 0.0:
		total_earned += earned_delta
	if active_tf > peak_active_tf:
		peak_active_tf = active_tf
	_evaluate_level()


func _evaluate_level() -> void:
	var best_level := 1
	var best_title := "Garagem Inicial"
	for entry in LEVEL_THRESHOLDS:
		if total_earned >= entry["min_earned"] and peak_active_tf >= entry["min_tf"]:
			best_level = entry["level"]
			best_title = entry["title"]

	if best_level > current_level:
		current_level = best_level
		current_title = best_title
		GameEvents.progression_level_up.emit(current_level, current_title)
