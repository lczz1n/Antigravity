extends PanelContainer
class_name ComputerAssemblyUI
## Touchscreen modal for inspecting computer slots, removing components,
## viewing TF & wattage, and powering the computer on/off.

var _computer: ModularComputer = null
var _interactor: InteractionSystem = null

@onready var title_label: Label = $Margin/VBox/Header/TitleLabel
@onready var stats_label: Label = $Margin/VBox/Header/StatsLabel
@onready var feedback_label: Label = $Margin/VBox/FeedbackLabel
@onready var slots_container: VBoxContainer = $Margin/VBox/SlotsContainer
@onready var power_button: Button = $Margin/VBox/Footer/PowerButton
@onready var close_button: Button = $Margin/VBox/Footer/CloseButton


func _ready() -> void:
	visible = false
	if power_button:
		power_button.pressed.connect(_on_power_pressed)
	if close_button:
		close_button.pressed.connect(close_panel)


func open_for_computer(computer: ModularComputer, interactor: InteractionSystem) -> void:
	_computer = computer
	_interactor = interactor
	visible = true
	GameEvents.ui_modal_state_changed.emit(true)
	if feedback_label:
		feedback_label.text = ""
	refresh()


func close_panel() -> void:
	visible = false
	_computer = null
	GameEvents.ui_modal_state_changed.emit(false)


func refresh() -> void:
	if _computer == null or not is_instance_valid(_computer):
		return

	if title_label:
		title_label.text = "%s — %s" % [_computer.get_display_name(), _computer.get_state_name()]
	if stats_label:
		stats_label.text = "Potencial: %.1f TF | Ativo: %.1f TF | Energia: %d / %d W" % [
			_computer.get_potential_tf(),
			_computer.get_active_tf(),
			int(_computer.get_total_power_watts()),
			int(_computer.get_psu_capacity_watts())
		]

	if power_button:
		if _computer.state == ModularComputer.ComputerState.RUNNING:
			power_button.text = "DESLIGAR"
			power_button.disabled = false
		else:
			power_button.text = "LIGAR"
			power_button.disabled = not _computer.is_fully_assembled()

	if slots_container:
		for child in slots_container.get_children():
			child.queue_free()

		for slot_t in ComponentSystem.SLOT_ORDER:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)

			var slot_name := ComponentSystem.get_slot_display_name(slot_t)
			var comp := _computer.get_installed_component(slot_t)

			var info_lbl := Label.new()
			info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if comp != null and comp.spec != null:
				var metric := "%dW" % int(comp.spec.psu_capacity_watts) if slot_t == ComponentSpec.SlotType.PSU else "%.1f TF • %dW" % [comp.spec.compute_tf, int(comp.spec.power_watts)]
				info_lbl.text = "%s: %s (%s)" % [slot_name, comp.display_name, metric]
			else:
				info_lbl.text = "%s: [Vazio]" % slot_name
			row.add_child(info_lbl)

			var remove_btn := Button.new()
			remove_btn.text = "REMOVER"
			remove_btn.custom_minimum_size = Vector2(120, 40)
			remove_btn.disabled = (comp == null) or (_computer.state == ModularComputer.ComputerState.RUNNING)
			remove_btn.pressed.connect(_on_remove_slot_pressed.bind(slot_t))
			row.add_child(remove_btn)

			slots_container.add_child(row)


func _on_remove_slot_pressed(slot_type: ComponentSpec.SlotType) -> void:
	if _computer == null:
		return
	var res := _computer.remove_component(slot_type, _interactor)
	if not res.get("ok", false) and feedback_label:
		feedback_label.text = res.get("reason", "Não foi possível remover.")
	elif feedback_label:
		feedback_label.text = ""
	refresh()


func _on_power_pressed() -> void:
	if _computer == null:
		return
	if _computer.state == ModularComputer.ComputerState.RUNNING:
		_computer.power_off()
		if feedback_label:
			feedback_label.text = ""
	else:
		var ok := _computer.power_on()
		if not ok and feedback_label:
			feedback_label.text = "Energia insuficiente ou PC incompleto."
		elif feedback_label:
			feedback_label.text = ""
	refresh()
