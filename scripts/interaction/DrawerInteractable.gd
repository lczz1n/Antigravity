extends AnimatableBody3D
class_name DrawerInteractable
## Animated sliding drawer that can be opened and closed via touchscreen interaction.

@export var display_name: String = "Gaveta de Ferramentas"
@export var open_offset: Vector3 = Vector3(0.0, 0.0, 0.42)
@export var slide_duration: float = 0.25

var is_open: bool = false
var _closed_position: Vector3 = Vector3.ZERO
var _tween: Tween = null


func _ready() -> void:
	_closed_position = position


func get_display_name() -> String:
	return display_name


func get_state_label() -> String:
	return "Aberta" if is_open else "Fechada"


func get_interaction_actions(context: Dictionary) -> Array[InteractionAction]:
	var actions: Array[InteractionAction] = []
	if not context.get("can_modify", true):
		return actions
	var label := "FECHAR" if is_open else "ABRIR"
	actions.append(InteractionAction.new("toggle_drawer", label, 0.0, true))
	return actions


func execute_interaction(action_id: String, _context: Dictionary) -> bool:
	if action_id != "toggle_drawer":
		return false
	toggle()
	return true


func toggle() -> void:
	is_open = not is_open
	var target_pos := _closed_position + (open_offset if is_open else Vector3.ZERO)
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "position", target_pos, slide_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	MultiplayerSystem.request_object_sync(str(get_path()), {"is_open": is_open})
