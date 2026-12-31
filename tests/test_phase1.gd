extends Node
## Automated headless test runner for Phase 1 of Galpão Neural.

var _failures: Array[String] = []
var _interact_count: int = 0


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
		printerr("FAIL: ", message)
	else:
		print("PASS: ", message)


func _ready() -> void:
	print("=== Galpão Neural - Phase 1 Automated Tests ===")

	# 1. Verify project settings
	var renderer: String = ProjectSettings.get_setting("rendering/renderer/rendering_method", "")
	_assert(renderer == "mobile", "Renderer is set to mobile (got: %s)" % renderer)

	var orientation: int = ProjectSettings.get_setting("display/window/handheld/orientation", -1)
	_assert(orientation == 0, "Handheld orientation is landscape (0)")

	var emulate_touch: bool = ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse", false)
	_assert(emulate_touch == true, "Touch emulation from mouse is enabled")

	# 2. Verify Autoloads
	var game_events := get_node_or_null("/root/GameEvents")
	var mp_system := get_node_or_null("/root/MultiplayerSystem")
	_assert(game_events != null, "GameEvents autoload is active")
	_assert(mp_system != null, "MultiplayerSystem autoload is active")
	_assert(mp_system.is_local_authority() == true, "MultiplayerSystem solo defaults to local authority")
	_assert(mp_system.can_modify_shed() == true, "MultiplayerSystem solo allows shed modification")

	# 3. Load and instantiate Main.tscn
	var main_packed: PackedScene = load("res://scenes/main/Main.tscn")
	_assert(main_packed != null, "Main.tscn loads cleanly")
	var main_scene := main_packed.instantiate()
	add_child(main_scene)

	await get_tree().process_frame

	var garage := main_scene.get_node_or_null("Garage")
	var player := main_scene.get_node_or_null("Player") as PlayerController
	var hud := main_scene.get_node_or_null("MobileHUD") as MobileHUD

	_assert(garage != null, "Garage scene instantiated")
	_assert(player != null, "PlayerController instantiated")
	_assert(hud != null, "MobileHUD instantiated")
	_assert(player.camera != null and player.camera.current, "Player Camera3D is active")

	# 4. Test Player movement & pitch clamping
	var start_pos := player.global_position
	player.set_move_input(Vector2(0.0, -1.0))
	for i in range(10):
		player._physics_process(0.05)
	_assert(player.global_position.z < start_pos.z, "Player moves forward (-Z) on joystick up")

	player.apply_look_delta(Vector2(0.0, -100000.0))
	var max_rad := deg_to_rad(player.max_pitch_degrees)
	_assert(is_equal_approx(player.head.rotation.x, max_rad), "Camera pitch is clamped to +max_pitch_degrees")

	player.apply_look_delta(Vector2(0.0, 200000.0))
	_assert(is_equal_approx(player.head.rotation.x, -max_rad), "Camera pitch is clamped to -max_pitch_degrees")

	# 5. Test VirtualJoystick touch events
	var joy := hud.virtual_joystick
	_assert(joy != null, "VirtualJoystick node exists")
	var joy_center := joy.size * 0.5

	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 0
	touch_down.pressed = true
	touch_down.position = joy_center + Vector2(40.0, 0.0)
	joy._gui_input(touch_down)
	_assert(joy.get_output().x > 0.3, "VirtualJoystick outputs positive X on right touch")

	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.pressed = false
	touch_up.position = joy_center
	joy._gui_input(touch_up)
	_assert(joy.get_output() == Vector2.ZERO, "VirtualJoystick resets to ZERO on touch release")

	# 6. Test CameraTouchPad drag event
	var cam_pad := hud.camera_touch_pad
	_assert(cam_pad != null, "CameraTouchPad node exists")
	var yaw_before := player.rotation.y
	var cam_down := InputEventScreenTouch.new()
	cam_down.index = 1
	cam_down.pressed = true
	cam_down.position = Vector2(100.0, 100.0)
	cam_pad._gui_input(cam_down)

	var cam_drag := InputEventScreenDrag.new()
	cam_drag.index = 1
	cam_drag.relative = Vector2(50.0, 0.0)
	cam_pad._gui_input(cam_drag)
	_assert(player.rotation.y < yaw_before, "CameraTouchPad drag rotates player yaw")

	# 7. Test InteractButton signal
	game_events.interact_pressed.connect(func(): _interact_count += 1)
	hud.interact_button.button_down.emit()
	_assert(_interact_count == 1, "InteractButton emits GameEvents.interact_pressed")

	print("=== Summary: %d failures ===" % _failures.size())
	get_tree().quit(1 if _failures.size() > 0 else 0)
