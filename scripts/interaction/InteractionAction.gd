extends RefCounted
class_name InteractionAction
## Describes a contextual action exposed by an interactable object.

var id: String = ""
var label: String = ""
var hold_duration: float = 0.0
var is_primary: bool = true


func _init(p_id: String = "", p_label: String = "", p_hold_duration: float = 0.0, p_is_primary: bool = true) -> void:
	id = p_id
	label = p_label
	hold_duration = p_hold_duration
	is_primary = p_is_primary
