extends Node
## Central event bus for decoupled communication between game systems.
## Keeps controls, interaction, computers, economy, and multiplayer modular.

signal interact_pressed
signal interact_target_changed(target_name: String, prompt_text: String)
signal interaction_actions_changed(target_name: String, state_text: String, actions: Array)
signal hold_progress_changed(action_id: String, progress: float, active: bool)
signal carry_state_changed(is_carrying: bool, item_name: String)
signal inspect_state_changed(is_inspecting: bool, item_name: String, item_description: String)
signal player_spawned(player: Node3D)
signal ui_modal_state_changed(is_open: bool)

# Phase 3: Computer & Component assembly signals
signal computer_ui_requested(computer: Node3D)
signal computer_state_changed(computer: Node3D, new_state: int)
signal component_installed(computer: Node3D, slot_name: String, component_name: String)
signal component_removed(computer: Node3D, slot_name: String, component_name: String)

# Phase 4: Economy, Energy & Progression signals
signal balance_changed(new_balance: float, delta: float)
signal income_updated(net_income_per_sec: float, active_tf: float)
signal energy_grid_changed(used_watts: float, max_watts: float, overloaded: bool)
signal progression_level_up(new_level: int, level_title: String)
signal item_purchased(item_id: String, price: float)
signal item_sold(item_name: String, refund: float)
signal shop_ui_requested

# Future multiplayer & economy hooks (prepared for Phases 5-8)
signal network_object_state_changed(object_id: String, state_data: Dictionary)
