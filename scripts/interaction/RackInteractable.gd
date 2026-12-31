extends StaticBody3D
class_name RackInteractable
## Server/compute rack supporting door toggle, hold-to-power action, and lime-green powered LED state.

@export var display_name: String = "Rack Neural"
@export var door_node_path: NodePath = NodePath("DoorPivot")
@export var status_led_path: NodePath = NodePath("StatusLED")
@export var power_hold_duration: float = 0.75

var is_door_open: bool = false
var is_powered: bool = false
var _tween: Tween = null
var _led_mat_off: StandardMaterial3D = null
var _led_mat_on: StandardMaterial3D = null


func _ready() -> void:
	_led_mat_off = StandardMaterial3D.new()
	_led_mat_off.albedo_color = Color(0.95, 0.39, 0.34, 1.0) # Coral (offline)
	_led_mat_off.emission_enabled = true
	_led_mat_off.emission = Color(0.95, 0.39, 0.34, 1.0)
	_led_mat_off.emission_energy_multiplier = 0.8

	_led_mat_on = StandardMaterial3D.new()
	_led_mat_on.albedo_color = Color(0.58, 0.92, 0.2, 1.0) # Verde-lima (ligado)
	_led_mat_on.emission_enabled = true
	_led_mat_on.emission = Color(0.58, 0.92, 0.2, 1.0)
	_led_mat_on.emission_energy_multiplier = 1.8

	_update_led_visual()


func get_display_name() -> String:
	return display_name


func get_state_label() -> String:
	var door_txt := "Porta Aberta" if is_door_open else "Porta Fechada"
	var pwr_txt := "Ligado" if is_powered else "Desligado"
	return "%s • %s" % [pwr_txt, door_txt]


func get_interaction_actions(context: Dictionary) -> Array[InteractionAction]:
	var actions: Array[InteractionAction] = []
	if not context.get("can_modify", true):
		return actions

	var door_label := "FECHAR PORTA" if is_door_open else "ABRIR PORTA"
	actions.append(InteractionAction.new("toggle_door", door_label, 0.0, true))

	var pwr_label := "DESLIGAR (SEGURAR)" if is_powered else "LIGAR (SEGURAR)"
	actions.append(InteractionAction.new("toggle_power", pwr_label, power_hold_duration, false))
	return actions


func execute_interaction(action_id: String, _context: Dictionary) -> bool:
	match action_id:
		"toggle_door":
			toggle_door()
			return true
		"toggle_power":
			toggle_power()
			return true
	return false


func toggle_door() -> void:
	is_door_open = not is_door_open
	var door := get_node_or_null(door_node_path) as Node3D
	if door:
		var target_yaw := deg_to_rad(-105.0) if is_door_open else 0.0
		if _tween and _tween.is_valid():
			_tween.kill()
		_tween = create_tween()
		_tween.tween_property(door, "rotation:y", target_yaw, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	MultiplayerSystem.request_object_sync(str(get_path()), {"is_door_open": is_door_open})


func toggle_power() -> void:
	is_powered = not is_powered
	_update_led_visual()
	MultiplayerSystem.request_object_sync(str(get_path()), {"is_powered": is_powered})


func _update_led_visual() -> void:
	var led := get_node_or_null(status_led_path) as MeshInstance3D
	if led:
		led.material_override = _led_mat_on if is_powered else _led_mat_off
