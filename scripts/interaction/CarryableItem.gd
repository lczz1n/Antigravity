extends RigidBody3D
class_name CarryableItem
## Physical object that can be picked up, carried, placed on surfaces, and inspected.

@export var display_name: String = "Componente"
@export_multiline var description: String = "Módulo de hardware compatível com estações do Galpão Neural."
@export var item_type: String = "hardware"
@export var can_inspect: bool = true

var _is_carried: bool = false
var _is_inspected: bool = false
var _original_layer: int = 4
var _original_mask: int = 5
var _collision_shape: CollisionShape3D = null


func _ready() -> void:
	_original_layer = collision_layer
	_original_mask = collision_mask
	for child in get_children():
		if child is CollisionShape3D:
			_collision_shape = child
			break


func get_display_name() -> String:
	return display_name


func get_state_label() -> String:
	if _is_carried:
		return "Carregando"
	return "Disponível"


func get_interaction_actions(context: Dictionary) -> Array[InteractionAction]:
	var actions: Array[InteractionAction] = []
	if not context.get("can_modify", true):
		return actions
	if _is_carried or _is_inspected:
		return actions

	if not context.get("is_carrying", false):
		actions.append(InteractionAction.new("pickup", "PEGAR", 0.0, true))
	if can_inspect:
		actions.append(InteractionAction.new("inspect", "INSPECIONAR", 0.0, false))
	return actions


func execute_interaction(action_id: String, context: Dictionary) -> bool:
	var interactor: InteractionSystem = context.get("interactor", null)
	if interactor == null:
		return false

	match action_id:
		"pickup":
			return interactor.pickup_item(self)
		"inspect":
			return interactor.start_inspection(self)
	return false


func set_carried_state(carried: bool, new_parent: Node) -> void:
	_is_carried = carried
	if new_parent and get_parent() != new_parent:
		reparent(new_parent, false)

	if carried:
		freeze = true
		collision_layer = 0
		collision_mask = 0
		position = Vector3.ZERO
		rotation = Vector3.ZERO
	else:
		freeze = false
		collision_layer = _original_layer
		collision_mask = _original_mask


func set_inspect_state(inspecting: bool, new_parent: Node) -> void:
	_is_inspected = inspecting
	if new_parent and get_parent() != new_parent:
		reparent(new_parent, false)

	if inspecting:
		freeze = true
		collision_layer = 0
		collision_mask = 0
		position = Vector3.ZERO
		rotation = Vector3(0.2, 0.4, 0.0)
	else:
		if not _is_carried:
			freeze = false
			collision_layer = _original_layer
			collision_mask = _original_mask


func get_half_extents() -> Vector3:
	if _collision_shape and _collision_shape.shape is BoxShape3D:
		return (_collision_shape.shape as BoxShape3D).size * 0.5
	return Vector3(0.2, 0.15, 0.2)
