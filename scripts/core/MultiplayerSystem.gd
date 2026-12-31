extends Node
## Architectural boundary for future cooperative multiplayer:
## - Cooperative sessions & shed visits
## - Shared wallet synchronization
## - Replicated object states
## Server/network transport is intentionally not implemented yet.

enum SessionMode {
	SOLO,
	HOST,
	CLIENT,
	VISITING
}

var current_mode: SessionMode = SessionMode.SOLO
var local_peer_id: int = 1
var current_shed_owner_id: int = 1
var shared_wallet_enabled: bool = true


func is_multiplayer_active() -> bool:
	return current_mode != SessionMode.SOLO


func is_shared_wallet_enabled() -> bool:
	return is_multiplayer_active() and shared_wallet_enabled


func is_local_authority(owner_peer_id: int = 1) -> bool:
	if current_mode == SessionMode.SOLO:
		return true
	return owner_peer_id == local_peer_id


func can_modify_shed() -> bool:
	return current_mode != SessionMode.VISITING


func request_object_sync(object_id: String, payload: Dictionary) -> void:
	# Hook for future RPC/replication layer
	if is_multiplayer_active():
		GameEvents.network_object_state_changed.emit(object_id, payload)
