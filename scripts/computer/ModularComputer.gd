extends StaticBody3D
class_name ModularComputer
## Modular 3D computer with 6 hardware slots, compatibility/order validation,
## TF & wattage calculation, and 4 operational states.

enum ComputerState {
	INCOMPLETE,
	ASSEMBLED,
	OFF,
	RUNNING
}

@export var display_name: String = "Estação Neural 01"
@export var power_hold_duration: float = 0.6

var state: ComputerState = ComputerState.INCOMPLETE
var _slots: Dictionary = {
	ComponentSpec.SlotType.MOTHERBOARD: null,
	ComponentSpec.SlotType.CPU: null,
	ComponentSpec.SlotType.RAM: null,
	ComponentSpec.SlotType.STORAGE: null,
	ComponentSpec.SlotType.GPU: null,
	ComponentSpec.SlotType.PSU: null,
}
var _last_feedback: String = ""

var _led_mat_off: StandardMaterial3D = null
var _led_mat_ready: StandardMaterial3D = null
var _led_mat_on: StandardMaterial3D = null

@onready var status_led: MeshInstance3D = $StatusLED
@onready var slot_anchors: Dictionary = {
	ComponentSpec.SlotType.MOTHERBOARD: $SlotAnchors/MotherboardAnchor,
	ComponentSpec.SlotType.CPU: $SlotAnchors/CPUAnchor,
	ComponentSpec.SlotType.RAM: $SlotAnchors/RAMAnchor,
	ComponentSpec.SlotType.STORAGE: $SlotAnchors/StorageAnchor,
	ComponentSpec.SlotType.GPU: $SlotAnchors/GPUAnchor,
	ComponentSpec.SlotType.PSU: $SlotAnchors/PSUAnchor,
}


func _ready() -> void:
	_led_mat_off = StandardMaterial3D.new()
	_led_mat_off.albedo_color = Color(0.95, 0.39, 0.34, 1.0) # Coral
	_led_mat_off.emission_enabled = true
	_led_mat_off.emission = Color(0.95, 0.39, 0.34, 1.0)
	_led_mat_off.emission_energy_multiplier = 0.8

	_led_mat_ready = StandardMaterial3D.new()
	_led_mat_ready.albedo_color = Color(0.95, 0.82, 0.35, 1.0) # Amber/Cream
	_led_mat_ready.emission_enabled = true
	_led_mat_ready.emission = Color(0.95, 0.82, 0.35, 1.0)
	_led_mat_ready.emission_energy_multiplier = 1.0

	_led_mat_on = StandardMaterial3D.new()
	_led_mat_on.albedo_color = Color(0.58, 0.92, 0.2, 1.0) # Verde-lima
	_led_mat_on.emission_enabled = true
	_led_mat_on.emission = Color(0.58, 0.92, 0.2, 1.0)
	_led_mat_on.emission_energy_multiplier = 1.8

	_recalculate_state()
	ComputerSystem.register_computer(self)


func get_display_name() -> String:
	return display_name


func get_state_name() -> String:
	match state:
		ComputerState.INCOMPLETE:
			return "Incompleto"
		ComputerState.ASSEMBLED:
			return "Montado"
		ComputerState.OFF:
			return "Desligado"
		ComputerState.RUNNING:
			return "Funcionando"
	return "Desconhecido"


func get_state_label() -> String:
	var base := "%s • %.1f TF • %d/%dW" % [
		get_state_name(),
		get_active_tf(),
		int(get_total_power_watts()),
		int(get_psu_capacity_watts())
	]
	if not _last_feedback.is_empty():
		return "%s\n%s" % [base, _last_feedback]
	return base


func get_interaction_actions(context: Dictionary) -> Array[InteractionAction]:
	var actions: Array[InteractionAction] = []
	if not context.get("can_modify", true):
		return actions

	var carried: Variant = context.get("carried_item", null)
	if carried is HardwareComponent:
		var hw := carried as HardwareComponent
		var check := ComponentSystem.validate_install(hw.spec, _slots)
		if check["ok"]:
			_last_feedback = ""
			actions.append(InteractionAction.new("install_component", "INSTALAR %s" % hw.display_name.to_upper(), 0.0, true))
		else:
			_last_feedback = check["reason"]
	else:
		_last_feedback = ""
		actions.append(InteractionAction.new("open_assembly", "MONTAR / SLOTS", 0.0, true))
		if state == ComputerState.ASSEMBLED or state == ComputerState.OFF:
			actions.append(InteractionAction.new("power_on", "LIGAR (SEGURAR)", power_hold_duration, false))
		elif state == ComputerState.RUNNING:
			actions.append(InteractionAction.new("power_off", "DESLIGAR (SEGURAR)", power_hold_duration, false))

	return actions


func execute_interaction(action_id: String, context: Dictionary) -> bool:
	var interactor: InteractionSystem = context.get("interactor", null)
	match action_id:
		"install_component":
			if interactor == null:
				return false
			var carried := interactor.get_carried_item()
			if carried is HardwareComponent:
				return install_component_from_interactor(carried as HardwareComponent, interactor)
			return false
		"open_assembly":
			GameEvents.computer_ui_requested.emit(self)
			return true
		"power_on":
			return power_on()
		"power_off":
			return power_off()
	return false


func install_component_from_interactor(component: HardwareComponent, interactor: InteractionSystem) -> bool:
	var check := can_install(component)
	if not check["ok"]:
		_last_feedback = check["reason"]
		return false

	if interactor and interactor.get_carried_item() == component:
		interactor.release_carried_item_for_install()

	return _mount_component(component)


func install_component_direct(component: HardwareComponent) -> Dictionary:
	var check := can_install(component)
	if not check["ok"]:
		return check
	_mount_component(component)
	return {"ok": true, "reason": "Instalado"}


func can_install(component: HardwareComponent) -> Dictionary:
	if component == null or component.spec == null:
		return {"ok": false, "reason": "Componente inválido."}
	if state == ComputerState.RUNNING:
		return {"ok": false, "reason": "Desligue o PC antes de instalar."}
	return ComponentSystem.validate_install(component.spec, _slots)


func _mount_component(component: HardwareComponent) -> bool:
	var slot_t := component.spec.slot_type
	var anchor := slot_anchors.get(slot_t, null) as Node3D
	_slots[slot_t] = component
	component.set_installed_state(true, anchor)
	_last_feedback = ""
	_recalculate_state()
	GameEvents.component_installed.emit(self, ComponentSystem.get_slot_display_name(slot_t), component.display_name)
	MultiplayerSystem.request_object_sync(str(get_path()), {"slot": slot_t, "installed": component.spec.component_id})
	return true


func remove_component(slot_type: ComponentSpec.SlotType, interactor: InteractionSystem = null) -> Dictionary:
	if state == ComputerState.RUNNING:
		return {"ok": false, "reason": "Desligue o PC antes de remover."}

	var check := ComponentSystem.validate_removal(slot_type, _slots)
	if not check["ok"]:
		return check

	var component: HardwareComponent = _slots[slot_type]
	_slots[slot_type] = null

	var world_parent := get_parent().get_parent() if get_parent() else get_tree().current_scene
	component.set_installed_state(false, world_parent)
	component.global_position = global_position + Vector3(0.45, 0.25, 0.0)

	if interactor and not interactor.is_carrying():
		interactor.pickup_item(component)

	_recalculate_state()
	GameEvents.component_removed.emit(self, ComponentSystem.get_slot_display_name(slot_type), component.display_name)
	MultiplayerSystem.request_object_sync(str(get_path()), {"slot": slot_type, "removed": component.spec.component_id})
	return {"ok": true, "reason": "Removido", "component": component}


func is_fully_assembled() -> bool:
	for slot_t in ComponentSystem.SLOT_ORDER:
		if _slots.get(slot_t, null) == null:
			return false
	return true


func get_total_power_watts() -> float:
	var watts := 0.0
	for slot_t in _slots.keys():
		var comp: HardwareComponent = _slots[slot_t]
		if comp != null and comp.spec != null and slot_t != ComponentSpec.SlotType.PSU:
			watts += comp.spec.power_watts
	return watts


func get_psu_capacity_watts() -> float:
	var psu: HardwareComponent = _slots.get(ComponentSpec.SlotType.PSU, null)
	if psu != null and psu.spec != null:
		return psu.spec.psu_capacity_watts
	return 0.0


func get_potential_tf() -> float:
	var tf := 0.0
	for slot_t in _slots.keys():
		var comp: HardwareComponent = _slots[slot_t]
		if comp != null and comp.spec != null:
			tf += comp.spec.compute_tf
	return tf


func get_active_tf() -> float:
	if state == ComputerState.RUNNING:
		return get_potential_tf()
	return 0.0


func has_sufficient_power() -> bool:
	return get_psu_capacity_watts() >= get_total_power_watts() and get_psu_capacity_watts() > 0.0


func power_on() -> bool:
	if not is_fully_assembled():
		_last_feedback = "PC incompleto."
		return false
	if not has_sufficient_power():
		_last_feedback = "Fonte insuficiente (%dW > %dW)." % [int(get_total_power_watts()), int(get_psu_capacity_watts())]
		return false
	if not GenerationSystem.can_draw_power(get_total_power_watts()):
		_last_feedback = "Rede sobrecarregada! Faça upgrade do disjuntor."
		return false
	_set_state(ComputerState.RUNNING)
	_last_feedback = ""
	return true


func power_off() -> bool:
	if state != ComputerState.RUNNING:
		return false
	_set_state(ComputerState.OFF)
	return true


func get_installed_component(slot_type: ComponentSpec.SlotType) -> HardwareComponent:
	return _slots.get(slot_type, null)


func _recalculate_state() -> void:
	if not is_fully_assembled():
		_set_state(ComputerState.INCOMPLETE)
	elif state == ComputerState.INCOMPLETE:
		_set_state(ComputerState.ASSEMBLED)
	else:
		_update_led_visual()


func _set_state(new_state: ComputerState) -> void:
	state = new_state
	_update_led_visual()
	GameEvents.computer_state_changed.emit(self, state)


func _update_led_visual() -> void:
	if not status_led:
		return
	match state:
		ComputerState.RUNNING:
			status_led.material_override = _led_mat_on
		ComputerState.ASSEMBLED:
			status_led.material_override = _led_mat_ready
		_:
			status_led.material_override = _led_mat_off
