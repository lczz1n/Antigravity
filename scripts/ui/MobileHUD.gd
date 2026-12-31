extends CanvasLayer
class_name MobileHUD
## Touchscreen HUD with virtual joystick, camera drag pad, contextual action buttons,
## hold-to-interact progress bar, carry badge, and 3D object inspection overlay.

@onready var virtual_joystick: VirtualJoystick = $Root/VirtualJoystick
@onready var camera_touch_pad: CameraTouchPad = $Root/CameraTouchPad
@onready var interact_button: Button = $Root/ActionPanel/InteractButton
@onready var secondary_button: Button = $Root/ActionPanel/SecondaryButton
@onready var hold_progress_bar: ProgressBar = $Root/ActionPanel/HoldProgressBar
@onready var prompt_label: Label = $Root/PromptLabel
@onready var carry_label: Label = $Root/CarryLabel

@onready var inspect_overlay: Control = $Root/InspectOverlay
@onready var inspect_drag_pad: CameraTouchPad = $Root/InspectOverlay/InspectDragPad
@onready var inspect_title: Label = $Root/InspectOverlay/InfoPanel/VBox/InspectTitle
@onready var inspect_desc: Label = $Root/InspectOverlay/InfoPanel/VBox/InspectDesc
@onready var inspect_close_button: Button = $Root/InspectOverlay/InfoPanel/VBox/CloseInspectButton
@onready var computer_assembly_ui: ComputerAssemblyUI = $Root/ComputerAssemblyUI
@onready var shop_ui: ShopUI = $Root/ShopUI
@onready var shop_button: Button = $Root/TopBar/HBox/ShopButton
@onready var balance_hud_label: Label = $Root/TopBar/HBox/BalanceLabel
@onready var income_hud_label: Label = $Root/TopBar/HBox/IncomeLabel
@onready var energy_hud_label: Label = $Root/TopBar/HBox/EnergyLabel
@onready var level_hud_label: Label = $Root/TopBar/HBox/LevelLabel

var _player: PlayerController = null
var _primary_action_id: String = ""
var _secondary_action_id: String = ""


func _ready() -> void:
	GameEvents.player_spawned.connect(_on_player_spawned)
	GameEvents.interact_target_changed.connect(_on_interact_target_changed)
	GameEvents.interaction_actions_changed.connect(_on_interaction_actions_changed)
	GameEvents.hold_progress_changed.connect(_on_hold_progress_changed)
	GameEvents.carry_state_changed.connect(_on_carry_state_changed)
	GameEvents.inspect_state_changed.connect(_on_inspect_state_changed)
	GameEvents.computer_ui_requested.connect(_on_computer_ui_requested)
	GameEvents.shop_ui_requested.connect(_on_shop_ui_requested)
	GameEvents.balance_changed.connect(_on_balance_changed)
	GameEvents.income_updated.connect(_on_income_updated)
	GameEvents.energy_grid_changed.connect(_on_energy_grid_changed)
	GameEvents.progression_level_up.connect(_on_progression_level_up)

	if shop_button:
		shop_button.pressed.connect(_on_shop_ui_requested)
	_refresh_economy_hud()

	var existing_player := get_tree().get_first_node_in_group("player")
	if existing_player is PlayerController:
		_player = existing_player as PlayerController

	if virtual_joystick:
		virtual_joystick.joystick_moved.connect(_on_joystick_moved)
	if camera_touch_pad:
		camera_touch_pad.look_delta.connect(_on_look_delta)

	if interact_button:
		interact_button.button_down.connect(_on_primary_down)
		interact_button.button_up.connect(_on_primary_up)
		interact_button.visible = false
	if secondary_button:
		secondary_button.button_down.connect(_on_secondary_down)
		secondary_button.button_up.connect(_on_secondary_up)
		secondary_button.visible = false
	if hold_progress_bar:
		hold_progress_bar.visible = false
		hold_progress_bar.value = 0.0

	if inspect_overlay:
		inspect_overlay.visible = false
	if inspect_drag_pad:
		inspect_drag_pad.look_delta.connect(_on_inspect_drag)
	if inspect_close_button:
		inspect_close_button.pressed.connect(_on_close_inspect_pressed)


func bind_player(player: PlayerController) -> void:
	_player = player


func _on_player_spawned(player: Node3D) -> void:
	if player is PlayerController:
		_player = player as PlayerController


func _on_joystick_moved(vec: Vector2) -> void:
	if _player:
		_player.set_move_input(vec)


func _on_look_delta(delta: Vector2) -> void:
	if _player:
		_player.apply_look_delta(delta)


func _on_primary_down() -> void:
	if _player and _player.interaction_system and not _primary_action_id.is_empty():
		_player.interaction_system.begin_action(_primary_action_id)
	else:
		GameEvents.interact_pressed.emit()


func _on_primary_up() -> void:
	if _player and _player.interaction_system and not _primary_action_id.is_empty():
		_player.interaction_system.end_action(_primary_action_id)


func _on_secondary_down() -> void:
	if _player and _player.interaction_system and not _secondary_action_id.is_empty():
		_player.interaction_system.begin_action(_secondary_action_id)


func _on_secondary_up() -> void:
	if _player and _player.interaction_system and not _secondary_action_id.is_empty():
		_player.interaction_system.end_action(_secondary_action_id)


func _on_interact_target_changed(target_name: String, prompt_text: String) -> void:
	if prompt_label:
		if target_name.is_empty():
			prompt_label.text = ""
			prompt_label.visible = false
		else:
			prompt_label.text = "%s\n%s" % [target_name, prompt_text] if not prompt_text.is_empty() else target_name
			prompt_label.visible = true


func _on_interaction_actions_changed(target_name: String, state_text: String, actions: Array) -> void:
	if prompt_label:
		if target_name.is_empty():
			prompt_label.text = ""
			prompt_label.visible = false
		else:
			prompt_label.text = "%s\n[%s]" % [target_name, state_text] if not state_text.is_empty() else target_name
			prompt_label.visible = true

	_primary_action_id = ""
	_secondary_action_id = ""

	if actions.size() >= 1 and actions[0] is InteractionAction:
		var act0: InteractionAction = actions[0]
		_primary_action_id = act0.id
		if interact_button:
			interact_button.text = act0.label
			interact_button.visible = true
	elif interact_button:
		interact_button.visible = false

	if actions.size() >= 2 and actions[1] is InteractionAction:
		var act1: InteractionAction = actions[1]
		_secondary_action_id = act1.id
		if secondary_button:
			secondary_button.text = act1.label
			secondary_button.visible = true
	elif secondary_button:
		secondary_button.visible = false


func _on_hold_progress_changed(_action_id: String, progress: float, active: bool) -> void:
	if hold_progress_bar:
		hold_progress_bar.visible = active
		hold_progress_bar.value = progress * 100.0


func _on_carry_state_changed(is_carrying: bool, item_name: String) -> void:
	if carry_label:
		carry_label.visible = is_carrying
		carry_label.text = "Carregando: %s" % item_name if is_carrying else ""


func _on_inspect_state_changed(is_inspecting: bool, item_name: String, item_description: String) -> void:
	if inspect_overlay:
		inspect_overlay.visible = is_inspecting
	if inspect_title:
		inspect_title.text = item_name
	if inspect_desc:
		inspect_desc.text = item_description
	if virtual_joystick:
		virtual_joystick.visible = not is_inspecting
	if camera_touch_pad:
		camera_touch_pad.visible = not is_inspecting


func _on_inspect_drag(delta: Vector2) -> void:
	if _player and _player.interaction_system:
		_player.interaction_system.rotate_inspected_item(delta)


func _on_close_inspect_pressed() -> void:
	if _player and _player.interaction_system:
		_player.interaction_system.stop_inspection()


func _on_computer_ui_requested(computer: Node3D) -> void:
	if computer_assembly_ui and computer is ModularComputer:
		var inter: InteractionSystem = _player.interaction_system if _player else null
		computer_assembly_ui.open_for_computer(computer as ModularComputer, inter)


func _on_shop_ui_requested() -> void:
	if shop_ui:
		var inter: InteractionSystem = _player.interaction_system if _player else null
		shop_ui.open_shop(inter)


func _refresh_economy_hud() -> void:
	_on_balance_changed(EconomySystem.balance, 0.0)
	_on_income_updated(EconomySystem.get_net_income_per_sec(), ComputerSystem.get_total_active_tf())
	_on_energy_grid_changed(GenerationSystem.get_used_watts(), GenerationSystem.max_grid_watts, GenerationSystem.is_overloaded())
	_on_progression_level_up(ProgressionSystem.current_level, ProgressionSystem.current_title)


func _on_balance_changed(new_balance: float, _delta: float) -> void:
	if balance_hud_label:
		balance_hud_label.text = "Saldo: $%.2f" % new_balance


func _on_income_updated(net_income: float, active_tf: float) -> void:
	if income_hud_label:
		var sign_str := "+" if net_income >= 0.0 else ""
		income_hud_label.text = "Renda: %s$%.2f/s | %.1f TF" % [sign_str, net_income, active_tf]


func _on_energy_grid_changed(used_watts: float, max_watts: float, overloaded: bool) -> void:
	if energy_hud_label:
		var prefix := "ALERTA " if overloaded else ""
		energy_hud_label.text = "%sEnergia: %d/%dW" % [prefix, int(used_watts), int(max_watts)]


func _on_progression_level_up(new_level: int, _title: String) -> void:
	if level_hud_label:
		level_hud_label.text = "Nv.%d" % new_level
