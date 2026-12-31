extends Resource
class_name ComponentSpec
## Reusable resource defining hardware specifications for modular computers.

enum SlotType {
	MOTHERBOARD,
	CPU,
	RAM,
	STORAGE,
	GPU,
	PSU
}

@export var component_id: String = ""
@export var component_name: String = "Componente"
@export var slot_type: SlotType = SlotType.GPU
@export var socket_type: String = "N-AM5"
@export var ram_type: String = "DDR5"
@export var compute_tf: float = 0.0
@export var power_watts: float = 0.0
@export var psu_capacity_watts: float = 0.0
@export var tier: int = 1
