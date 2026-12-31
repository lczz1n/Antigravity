extends Node
## Central event bus for decoupled communication between game systems.
## Keeps Phase 1 controls and future systems (Interaction, Computer, Economy, Multiplayer) modular.

signal interact_pressed
signal interact_target_changed(target_name: String, prompt_text: String)
signal player_spawned(player: Node3D)
signal ui_modal_state_changed(is_open: bool)

# Future multiplayer & economy hooks (prepared for Phases 2-8)
signal network_object_state_changed(object_id: String, state_data: Dictionary)
