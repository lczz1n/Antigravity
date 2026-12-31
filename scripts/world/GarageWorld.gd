extends Node3D
class_name GarageWorld
## Manages the 3D garage and basic shed environment, spawn points, delivery zone, and lighting.

@onready var spawn_point: Marker3D = $SpawnPoint
@onready var delivery_zone: Marker3D = $DeliveryZone
@onready var items_container: Node3D = $Items


func _ready() -> void:
	if delivery_zone and items_container:
		ShopSystem.register_delivery_zone(items_container, delivery_zone.global_position)


func get_spawn_transform() -> Transform3D:
	if spawn_point:
		return spawn_point.global_transform
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 2.5))
