extends StaticBody3D
class_name PlacementSurface
## Static surface (workbench, shelf, rack tray) that accepts carried items cleanly.

@export var display_name: String = "Bancada"
@export var surface_description: String = "Superfície de trabalho"
@export var require_upward_normal: bool = true


func get_display_name() -> String:
	return display_name


func get_state_label() -> String:
	return surface_description


func get_interaction_actions(context: Dictionary) -> Array[InteractionAction]:
	var actions: Array[InteractionAction] = []
	if not context.get("can_modify", true):
		return actions

	if context.get("is_carrying", false):
		var hit_normal: Vector3 = context.get("hit_normal", Vector3.UP)
		if not require_upward_normal or hit_normal.y >= 0.65:
			actions.append(InteractionAction.new("place", "COLOCAR", 0.0, true))
	return actions


func execute_interaction(action_id: String, context: Dictionary) -> bool:
	if action_id != "place":
		return false
	var interactor: InteractionSystem = context.get("interactor", null)
	if interactor == null:
		return false
	var hit_point: Vector3 = context.get("hit_point", global_position)
	var hit_normal: Vector3 = context.get("hit_normal", Vector3.UP)
	if require_upward_normal and hit_normal.y < 0.65:
		return false
	return interactor.place_carried_item_at(hit_point, hit_normal)
