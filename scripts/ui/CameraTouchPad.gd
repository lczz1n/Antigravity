extends Control
class_name CameraTouchPad
## Right-side touch drag area for smooth first-person camera rotation.

signal look_delta(delta: Vector2)

var _touch_index: int = -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1:
			_touch_index = touch.index
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			_touch_index = -1
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			look_delta.emit(drag.relative)
			accept_event()
