extends CharacterBody3D
class_name PlayerController
## First-person character controller designed for touchscreen controls (and keyboard fallback).
## Structured with authority checks for future cooperative multiplayer.

@export var move_speed: float = 4.5
@export var look_sensitivity: float = 0.0045
@export var max_pitch_degrees: float = 80.0
@export var owner_peer_id: int = 1

var _touch_move_input: Vector2 = Vector2.ZERO
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _controls_enabled: bool = true

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interaction_ray: RayCast3D = $Head/Camera3D/InteractionRay
@onready var carry_anchor: Node3D = $Head/Camera3D/CarryAnchor
@onready var inspect_anchor: Node3D = $Head/Camera3D/InspectAnchor
@onready var interaction_system: InteractionSystem = $InteractionSystem


func _ready() -> void:
	var is_local := MultiplayerSystem.is_local_authority(owner_peer_id)
	if camera:
		camera.current = is_local
	if is_local:
		add_to_group("player")
		if interaction_system:
			interaction_system.setup(self, interaction_ray, carry_anchor, inspect_anchor)
		GameEvents.ui_modal_state_changed.connect(_on_ui_modal_state_changed)
		GameEvents.player_spawned.emit(self)


func set_move_input(joystick_vec: Vector2) -> void:
	_touch_move_input = joystick_vec.limit_length(1.0)


func apply_look_delta(delta: Vector2) -> void:
	if not _controls_enabled or not MultiplayerSystem.is_local_authority(owner_peer_id):
		return
	rotate_y(-delta.x * look_sensitivity)
	if head:
		var max_pitch_rad := deg_to_rad(max_pitch_degrees)
		head.rotation.x = clampf(head.rotation.x - delta.y * look_sensitivity, -max_pitch_rad, max_pitch_rad)


func _physics_process(delta: float) -> void:
	if not MultiplayerSystem.is_local_authority(owner_peer_id):
		return

	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0

	var input_dir := Vector2.ZERO
	if _controls_enabled:
		if _touch_move_input.length_squared() > 0.001:
			input_dir = _touch_move_input
		else:
			input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")

	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y))
	if direction.length_squared() > 1.0:
		direction = direction.normalized()

	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed

	move_and_slide()


func _on_ui_modal_state_changed(is_open: bool) -> void:
	_controls_enabled = not is_open
	if is_open:
		_touch_move_input = Vector2.ZERO
