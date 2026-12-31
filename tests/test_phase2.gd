extends Node
## Automated headless test suite for Phase 1 + Phase 2 of Galpão Neural.

var _failures: Array[String] = []


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
		printerr("FAIL: ", message)
	else:
		print("PASS: ", message)


func _aim_player_at(player: PlayerController, target_pos: Vector3) -> void:
	var eye_pos := player.head.global_position
	var flat_dir := Vector3(target_pos.x - eye_pos.x, 0.0, target_pos.z - eye_pos.z)
	if flat_dir.length_squared() > 0.0001:
		player.rotation.y = atan2(-flat_dir.x, -flat_dir.z)
	player.head.rotation.x = 0.0
	var local_target := player.head.to_local(target_pos)
	var horiz_dist := Vector2(local_target.x, local_target.z).length()
	player.head.rotation.x = atan2(local_target.y, horiz_dist)


func _ready() -> void:
	print("=== Galpão Neural - Phase 1 & 2 Automated Tests ===")

	# --- Phase 1 Core Checks ---
	var renderer: String = ProjectSettings.get_setting("rendering/renderer/rendering_method", "")
	_assert(renderer == "mobile", "Renderer is set to mobile")

	var main_packed: PackedScene = load("res://scenes/main/Main.tscn")
	_assert(main_packed != null, "Main.tscn loads cleanly")
	var main_scene := main_packed.instantiate()
	add_child(main_scene)
	await get_tree().process_frame

	var garage := main_scene.get_node_or_null("Garage")
	var player := main_scene.get_node_or_null("Player") as PlayerController
	var hud := main_scene.get_node_or_null("MobileHUD") as MobileHUD
	var inter := player.interaction_system

	_assert(garage != null and player != null and hud != null, "Main scenes instantiated")
	_assert(inter != null, "InteractionSystem attached to PlayerController")

	# --- Phase 2: Object Detection & Distance Validation ---
	var gpu := garage.get_node("Items/GPU_Module") as CarryableItem
	var psu := garage.get_node("Items/PSU_Unit") as CarryableItem
	var drawer := garage.get_node("Props/WorkbenchMain/ToolDrawer") as DrawerInteractable
	var bench_top := garage.get_node("Props/WorkbenchMain/TopSurface") as PlacementSurface
	var rack := garage.get_node("Props/RackShed1") as RackInteractable

	# Too far (> 3.0m)
	player.global_position = Vector3(2.5, 0.15, 2.5)
	_aim_player_at(player, gpu.global_position)
	inter._physics_process(0.016)
	_assert(inter.get_current_target() == null, "Out-of-range object is NOT detected (> 3.0m)")
	_assert(not hud.interact_button.visible, "Interact button hidden when no target")

	# Within range (< 3.0m)
	player.global_position = Vector3(-1.8, 0.15, -0.45)
	_aim_player_at(player, gpu.global_position)
	inter._physics_process(0.016)
	_assert(inter.get_current_target() == gpu, "InteractionRay detects GPU_Module within range")
	_assert(hud.prompt_label.visible and "Placa de Vídeo" in hud.prompt_label.text, "HUD shows observed object name")
	_assert(hud.interact_button.visible and hud.interact_button.text == "PEGAR", "HUD shows PEGAR button")
	_assert(hud.secondary_button.visible and hud.secondary_button.text == "INSPECIONAR", "HUD shows INSPECIONAR button")

	# --- Phase 2: Pickup, Carry, Prevent Simultaneous Pickup, Collision State ---
	_assert(inter.begin_action("pickup"), "Pickup GPU_Module succeeds")
	_assert(inter.is_carrying() and inter.get_carried_item() == gpu, "InteractionSystem is carrying GPU_Module")
	_assert(gpu.freeze == true and gpu.collision_layer == 0, "Carried item disables physics collision with player")
	_assert(hud.carry_label.visible and "Placa de Vídeo" in hud.carry_label.text, "HUD CarryLabel updates")

	# Attempt simultaneous pickup of PSU while already carrying GPU
	player.global_position = Vector3(2.1, 0.15, 0.2)
	_aim_player_at(player, psu.global_position)
	inter._physics_process(0.016)
	_assert(not inter.begin_action("pickup"), "Cannot pick up second item while already carrying one")

	# --- Phase 2: Place on Workbench Surface ---
	player.global_position = Vector3(-1.8, 0.15, 0.2)
	_aim_player_at(player, bench_top.global_position + Vector3(0.0, 0.06, 0.2))
	inter._physics_process(0.016)
	_assert(inter.get_current_target() == bench_top, "Detects Bancada Principal PlacementSurface")
	_assert(hud.interact_button.text == "COLOCAR", "HUD contextual button switches to COLOCAR when carrying over surface")
	_assert(inter.begin_action("place"), "Place GPU_Module on Bancada Principal succeeds")
	_assert(not inter.is_carrying(), "No longer carrying after placement")
	_assert(gpu.freeze == false and gpu.collision_layer == 4, "Placed item restores physics and collision layer")
	_assert(gpu.global_position.y > bench_top.global_position.y, "Placed item sits coherently above workbench top")

	# --- Phase 2: Drop Safety ---
	await get_tree().physics_frame
	_aim_player_at(player, gpu.global_position)
	inter._physics_process(0.016)
	inter.begin_action("pickup")
	_assert(inter.drop_carried_item(), "Drop carried item succeeds")
	_assert(not inter.is_carrying(), "Carry state cleared after drop")

	# --- Phase 2: Drawer Interaction ---
	player.global_position = Vector3(-1.8, 0.15, 0.75)
	_aim_player_at(player, drawer.global_position + Vector3(0.36, 0.0, 0.0))
	inter._physics_process(0.016)
	_assert(inter.get_current_target() == drawer, "Detects Gaveta Coral")
	_assert(hud.interact_button.text == "ABRIR", "HUD shows ABRIR for closed drawer")
	_assert(inter.begin_action("toggle_drawer"), "Open drawer succeeds")
	_assert(drawer.is_open == true, "Drawer state is open")
	inter._physics_process(0.016)
	_assert(hud.interact_button.text == "FECHAR", "HUD updates to FECHAR for open drawer")

	# --- Phase 2: Rack Door & Hold-to-Interact ---
	player.global_position = Vector3(-4.5, 0.15, -10.8)
	_aim_player_at(player, rack.global_position + Vector3(0.0, 0.2, 0.42))
	inter._physics_process(0.016)
	_assert(inter.get_current_target() == rack, "Detects Rack Neural 01")
	_assert(inter.begin_action("toggle_door"), "Rack door toggle succeeds")
	_assert(rack.is_door_open == true, "Rack door state is open")

	# Hold-to-power: cancel early, then complete full hold
	_assert(inter.begin_action("toggle_power"), "Begin hold-to-power action")
	inter._physics_process(0.3)
	_assert(rack.is_powered == false, "Rack not powered before hold duration completes")
	inter.end_action("toggle_power")
	_assert(rack.is_powered == false, "Releasing early cancels hold action")

	_assert(inter.begin_action("toggle_power"), "Restart hold-to-power action")
	inter._physics_process(0.85)
	_assert(rack.is_powered == true, "Rack powered ON (lime-green state) after holding full duration")

	# --- Phase 2: Inspection System ---
	player.global_position = Vector3(2.1, 0.15, 0.2)
	_aim_player_at(player, psu.global_position)
	inter._physics_process(0.016)
	_assert(inter.begin_action("inspect"), "Start inspection of PSU_Unit")
	_assert(inter.is_inspecting(), "InteractionSystem is in inspection mode")
	_assert(hud.inspect_overlay.visible, "InspectOverlay is visible in HUD")
	_assert(not player._controls_enabled, "Player movement disabled during inspection")

	var rot_before := psu.rotation.y
	inter.rotate_inspected_item(Vector2(40.0, 10.0))
	_assert(not is_equal_approx(psu.rotation.y, rot_before), "Touch drag rotates inspected 3D object")
	_assert(not inter.begin_action("pickup"), "Simultaneous interaction blocked during inspection")

	inter.stop_inspection()
	_assert(not inter.is_inspecting(), "Inspection stopped cleanly")
	_assert(not hud.inspect_overlay.visible, "InspectOverlay hidden after closing")
	_assert(player._controls_enabled, "Player movement re-enabled after closing inspection")

	# --- Phase 2: Wall Occlusion & Visiting Restriction ---
	var mp := get_node("/root/MultiplayerSystem")
	mp.current_mode = mp.SessionMode.VISITING
	inter._physics_process(0.016)
	_assert(inter.get_current_actions().is_empty(), "Visiting mode blocks shed modification actions")
	mp.current_mode = mp.SessionMode.SOLO

	print("=== Summary: %d failures ===" % _failures.size())
	get_tree().quit(1 if _failures.size() > 0 else 0)
