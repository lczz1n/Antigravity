extends CarryableItem
class_name HardwareComponent
## Physical 3D hardware component that can be carried, inspected, and installed into a ModularComputer.

@export var spec: ComponentSpec = null
@export var slot_type: ComponentSpec.SlotType = ComponentSpec.SlotType.GPU
@export var socket_type: String = "N-AM5"
@export var ram_type: String = "DDR5"
@export var compute_tf: float = 0.0
@export var power_watts: float = 0.0
@export var psu_capacity_watts: float = 0.0

var _is_installed: bool = false


func _ready() -> void:
	super._ready()
	if spec == null:
		spec = ComponentSpec.new()
		spec.component_id = name
		spec.component_name = display_name
		spec.slot_type = slot_type
		spec.socket_type = socket_type
		spec.ram_type = ram_type
		spec.compute_tf = compute_tf
		spec.power_watts = power_watts
		spec.psu_capacity_watts = psu_capacity_watts


func get_state_label() -> String:
	if _is_installed:
		return "Instalado"
	return super.get_state_label()


func get_interaction_actions(context: Dictionary) -> Array[InteractionAction]:
	if _is_installed:
		return []
	return super.get_interaction_actions(context)


func set_installed_state(installed: bool, slot_anchor: Node3D) -> void:
	_is_installed = installed
	_is_carried = false
	_is_inspected = false
	if slot_anchor and get_parent() != slot_anchor:
		reparent(slot_anchor, false)

	if installed:
		freeze = true
		collision_layer = 0
		collision_mask = 0
		position = Vector3.ZERO
		rotation = Vector3.ZERO
	else:
		freeze = false
		collision_layer = _original_layer
		collision_mask = _original_mask
