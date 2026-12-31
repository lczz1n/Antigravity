extends Node3D
class_name GarageWorld
## Manages the 3D garage and basic shed environment, spawn points, and lighting.

@onready var spawn_point: Marker3D = $SpawnPoint


func get_spawn_transform() -> Transform3D:
	if spawn_point:
		return spawn_point.global_transform
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 2.5))
