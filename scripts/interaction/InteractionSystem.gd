extends Node
class_name InteractionSystem
## Manages first-person raycast detection, contextual actions, hold-to-interact,
## physical carrying/placement, object inspection, and invalid/simultaneous action prevention.

@export var max_interaction_distance: float = 3.0
@export var drop_distance: float = 1.35
@export var inspect_rotation_speed: float = 0.01

var _player: PlayerController = null
var _ray: RayCast3D = null
var _carry_anchor: Node3D = null
var _inspect_anchor: Node3D = null

var _current_target: Node = null
var _current_hit_point: Vector3 = Vector3.ZERO
var _current_hit_normal: Vector3 = Vector3.UP
var _current_actions: Array[InteractionAction] = []

var _carried_item: CarryableItem = null
var _inspected_item: CarryableItem = null
var _inspect_was_carried: bool = false
var _inspect_saved_transform: Transform3D = Transform3D.IDENTITY
var _inspect_saved_parent: Node = null

var _active_hold_action: InteractionAction = null
var _active_hold_target: Node = null
var _hold_elapsed: float = 0.0


func setup(player: PlayerController, ray: RayCast3D, carry_anchor: Node3D, inspect_anchor: Node3D) -> void:
	_player = player
	_ray = ray
	_carry_anchor = carry_anchor
	_inspect_anchor = inspect_anchor
	if _ray:
		_ray.target_position = Vector3(0.0, 0.0, -max_interaction_distance)
		_ray.enabled = true


func _ready() -> void:
	GameEvents.interact_pressed.connect(_on_legacy_interact_pressed)


func _physics_process(delta: float) -> void:
	if not _player or not _ray:
		return
	if not MultiplayerSystem.is_local_authority(_player.owner_peer_id):
		return

	if _inspected_item != null:
		return

	_update_raycast_target()
	_process_hold_action(delta)


func _update_raycast_target() -> void:
	_ray.force_raycast_update()
	var next_target: Node = null
	var hit_point := Vector3.ZERO
	var hit_normal := Vector3.UP

	if _ray.is_colliding():
		var collider := _ray.get_collider()
		hit_point = _ray.get_collision_point()
		hit_normal = _ray.get_collision_normal()
		var dist := _ray.global_position.distance_to(hit_point)
		if dist <= max_interaction_distance and collider is Node:
			if _is_interactable(collider):
				next_target = collider

	_current_hit_point = hit_point
	_current_hit_normal = hit_normal

	var target_changed := (next_target != _current_target)
	_current_target = next_target

	if target_changed and _active_hold_action != null:
		cancel_hold_action()

	_refresh_contextual_actions()


func _is_interactable(node: Node) -> bool:
	return node.has_method("get_display_name") and node.has_method("get_interaction_actions")


func _build_context() -> Dictionary:
	return {
		"interactor": self,
		"player": _player,
		"is_carrying": is_carrying(),
		"carried_item": _carried_item,
		"is_inspecting": is_inspecting(),
		"hit_point": _current_hit_point,
		"hit_normal": _current_hit_normal,
		"can_modify": MultiplayerSystem.can_modify_shed(),
	}


func _refresh_contextual_actions() -> void:
	_current_actions.clear()
	var target_name := ""
	var state_text := ""

	if _current_target != null and is_instance_valid(_current_target):
		target_name = _current_target.get_display_name()
		if _current_target.has_method("get_state_label"):
			state_text = _current_target.get_state_label()
		var raw_actions: Array = _current_target.get_interaction_actions(_build_context())
		for act in raw_actions:
			if act is InteractionAction:
				_current_actions.append(act)

	if is_carrying() and not _has_action_id("drop") and not _has_action_id("place"):
		_current_actions.append(InteractionAction.new("drop", "SOLTAR", 0.0, false))

	var prompt_summary := ""
	if not _current_actions.is_empty():
		prompt_summary = _current_actions[0].label

	GameEvents.interact_target_changed.emit(target_name, prompt_summary)
	GameEvents.interaction_actions_changed.emit(target_name, state_text, _current_actions)


func _has_action_id(action_id: String) -> bool:
	for act in _current_actions:
		if act.id == action_id:
			return true
	return false


func begin_action(action_id: String) -> bool:
	if is_inspecting():
		return false
	if _active_hold_action != null:
		return false
	if not MultiplayerSystem.can_modify_shed():
		return false

	if action_id == "drop" and is_carrying() and not _has_action_id("place"):
		return drop_carried_item()

	if _current_target == null or not is_instance_valid(_current_target):
		return false

	var chosen: InteractionAction = null
	for act in _current_actions:
		if act.id == action_id:
			chosen = act
			break

	if chosen == null:
		return false

	if chosen.hold_duration > 0.0:
		_active_hold_action = chosen
		_active_hold_target = _current_target
		_hold_elapsed = 0.0
		GameEvents.hold_progress_changed.emit(chosen.id, 0.0, true)
		return true

	return _execute_target_action(_current_target, chosen.id)


func end_action(action_id: String) -> void:
	if _active_hold_action != null and _active_hold_action.id == action_id:
		cancel_hold_action()


func cancel_hold_action() -> void:
	if _active_hold_action != null:
		var old_id := _active_hold_action.id
		_active_hold_action = null
		_active_hold_target = null
		_hold_elapsed = 0.0
		GameEvents.hold_progress_changed.emit(old_id, 0.0, false)


func _process_hold_action(delta: float) -> void:
	if _active_hold_action == null:
		return
	if _active_hold_target == null or not is_instance_valid(_active_hold_target) or _current_target != _active_hold_target:
		cancel_hold_action()
		return

	_hold_elapsed += delta
	var progress := clampf(_hold_elapsed / _active_hold_action.hold_duration, 0.0, 1.0)
	GameEvents.hold_progress_changed.emit(_active_hold_action.id, progress, true)

	if _hold_elapsed >= _active_hold_action.hold_duration:
		var completed_action := _active_hold_action.id
		var completed_target := _active_hold_target
		_active_hold_action = null
		_active_hold_target = null
		_hold_elapsed = 0.0
		GameEvents.hold_progress_changed.emit(completed_action, 1.0, false)
		_execute_target_action(completed_target, completed_action)


func _execute_target_action(target: Node, action_id: String) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if not target.has_method("execute_interaction"):
		return false
	var result: bool = target.execute_interaction(action_id, _build_context())
	_refresh_contextual_actions()
	return result


func _on_legacy_interact_pressed() -> void:
	if not _current_actions.is_empty():
		begin_action(_current_actions[0].id)


# --- Carry & Place API ---

func is_carrying() -> bool:
	return _carried_item != null and is_instance_valid(_carried_item)


func get_carried_item() -> CarryableItem:
	return _carried_item


func release_carried_item_for_install() -> CarryableItem:
	if not is_carrying():
		return null
	var item := _carried_item
	_carried_item = null
	GameEvents.carry_state_changed.emit(false, "")
	return item


func pickup_item(item: CarryableItem) -> bool:
	if item == null or is_carrying() or is_inspecting():
		return false
	if not _carry_anchor:
		return false

	_carried_item = item
	_carried_item.set_carried_state(true, _carry_anchor)
	GameEvents.carry_state_changed.emit(true, _carried_item.get_display_name())
	_refresh_contextual_actions()
	return true


func drop_carried_item() -> bool:
	if not is_carrying() or is_inspecting() or not _player or not _player.camera:
		return false

	var cam := _player.camera
	var forward := -cam.global_transform.basis.z.normalized()
	var origin := cam.global_position
	var desired_pos := origin + forward * drop_distance

	# Prevent dropping inside walls/furniture using a world raycast
	var space_state := _player.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(origin, desired_pos, 1)
	query.exclude = [_player.get_rid(), _carried_item.get_rid()]
	var hit := space_state.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector3 = hit["position"]
		var hit_norm: Vector3 = hit["normal"]
		desired_pos = hit_pos + hit_norm * (_carried_item.get_half_extents().length() * 0.65)

	var item := _carried_item
	_carried_item = null
	item.set_carried_state(false, _player.get_parent())
	item.global_position = desired_pos
	item.linear_velocity = Vector3.ZERO
	item.angular_velocity = Vector3.ZERO

	GameEvents.carry_state_changed.emit(false, "")
	_refresh_contextual_actions()
	return true


func place_carried_item_at(world_pos: Vector3, surface_normal: Vector3 = Vector3.UP) -> bool:
	if not is_carrying() or is_inspecting() or not _player:
		return false

	var item := _carried_item
	_carried_item = null
	item.set_carried_state(false, _player.get_parent())

	var up_offset := surface_normal.normalized() * (item.get_half_extents().y + 0.01)
	item.global_position = world_pos + up_offset
	item.global_rotation = Vector3(0.0, _player.global_rotation.y, 0.0)
	item.linear_velocity = Vector3.ZERO
	item.angular_velocity = Vector3.ZERO

	GameEvents.carry_state_changed.emit(false, "")
	_refresh_contextual_actions()
	return true


# --- Inspection API ---

func is_inspecting() -> bool:
	return _inspected_item != null and is_instance_valid(_inspected_item)


func start_inspection(item: CarryableItem) -> bool:
	if item == null or is_inspecting() or not _inspect_anchor:
		return false
	if is_carrying() and item != _carried_item:
		return false

	cancel_hold_action()
	_inspected_item = item
	_inspect_was_carried = (item == _carried_item)
	if not _inspect_was_carried:
		_inspect_saved_parent = item.get_parent()
		_inspect_saved_transform = item.global_transform

	item.set_inspect_state(true, _inspect_anchor)
	GameEvents.ui_modal_state_changed.emit(true)
	GameEvents.inspect_state_changed.emit(true, item.get_display_name(), item.description)
	return true


func rotate_inspected_item(delta: Vector2) -> void:
	if not is_inspecting():
		return
	_inspected_item.rotate_y(delta.x * inspect_rotation_speed)
	_inspected_item.rotate_x(delta.y * inspect_rotation_speed)


func stop_inspection() -> void:
	if not is_inspecting():
		return

	var item := _inspected_item
	_inspected_item = null

	if _inspect_was_carried and _carry_anchor:
		item.set_inspect_state(false, _carry_anchor)
		item.set_carried_state(true, _carry_anchor)
	else:
		var target_parent := _inspect_saved_parent if is_instance_valid(_inspect_saved_parent) else _player.get_parent()
		item.set_inspect_state(false, target_parent)
		item.global_transform = _inspect_saved_transform
		item.linear_velocity = Vector3.ZERO
		item.angular_velocity = Vector3.ZERO

	_inspect_was_carried = false
	_inspect_saved_parent = null
	GameEvents.ui_modal_state_changed.emit(false)
	GameEvents.inspect_state_changed.emit(false, "", "")
	_refresh_contextual_actions()


# --- Public accessors for HUD & tests ---

func get_current_target() -> Node:
	return _current_target


func get_current_actions() -> Array[InteractionAction]:
	return _current_actions
