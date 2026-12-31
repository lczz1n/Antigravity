extends Control
class_name VirtualJoystick
## Multi-touch virtual joystick for mobile movement.

signal joystick_moved(output: Vector2)

@export var max_radius: float = 75.0
@export var deadzone: float = 0.12

var _touch_index: int = -1
var _center: Vector2 = Vector2.ZERO
var _knob_offset: Vector2 = Vector2.ZERO
var _output: Vector2 = Vector2.ZERO


func _ready() -> void:
	_center = size * 0.5
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_center = size * 0.5
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1:
			_touch_index = touch.index
			_update_knob(touch.position)
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			_reset_joystick()
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_update_knob(drag.position)
			accept_event()


func _update_knob(local_pos: Vector2) -> void:
	var delta := local_pos - _center
	var dist := delta.length()
	if dist > max_radius and dist > 0.0:
		delta = delta * (max_radius / dist)
	_knob_offset = delta

	var raw_vec := delta / max_radius
	if raw_vec.length() < deadzone:
		_output = Vector2.ZERO
	else:
		_output = raw_vec.limit_length(1.0)

	joystick_moved.emit(_output)
	queue_redraw()


func _reset_joystick() -> void:
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	_output = Vector2.ZERO
	joystick_moved.emit(_output)
	queue_redraw()


func get_output() -> Vector2:
	return _output


func _draw() -> void:
	var base_color := Color(1.0, 1.0, 1.0, 0.16)
	var border_color := Color(0.0, 0.9, 1.0, 0.45)
	var knob_color := Color(0.0, 0.9, 1.0, 0.75)

	draw_circle(_center, max_radius, base_color)
	draw_arc(_center, max_radius, 0.0, TAU, 40, border_color, 2.5, true)
	draw_circle(_center + _knob_offset, max_radius * 0.38, knob_color)
