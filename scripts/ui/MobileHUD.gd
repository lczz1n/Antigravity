extends CanvasLayer
class_name MobileHUD
## Touchscreen HUD containing left virtual joystick, right camera drag pad,
## center crosshair, and interaction button.

@onready var virtual_joystick: VirtualJoystick = $Root/VirtualJoystick
@onready var camera_touch_pad: CameraTouchPad = $Root/CameraTouchPad
@onready var interact_button: Button = $Root/InteractButton
@onready var prompt_label: Label = $Root/PromptLabel

var _player: PlayerController = null


func _ready() -> void:
	GameEvents.player_spawned.connect(_on_player_spawned)
	GameEvents.interact_target_changed.connect(_on_interact_target_changed)

	var existing_player := get_tree().get_first_node_in_group("player")
	if existing_player is PlayerController:
		_player = existing_player as PlayerController

	if virtual_joystick:
		virtual_joystick.joystick_moved.connect(_on_joystick_moved)
	if camera_touch_pad:
		camera_touch_pad.look_delta.connect(_on_look_delta)
	if interact_button:
		interact_button.pressed.connect(_on_interact_button_pressed)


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


func _on_interact_button_pressed() -> void:
	GameEvents.interact_pressed.emit()


func _on_interact_target_changed(target_name: String, prompt_text: String) -> void:
	if prompt_label:
		if target_name.is_empty():
			prompt_label.text = ""
			prompt_label.visible = false
		else:
			prompt_label.text = "%s\n%s" % [target_name, prompt_text]
			prompt_label.visible = true
