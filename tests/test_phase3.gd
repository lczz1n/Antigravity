extends Node
## Automated headless test suite for Phase 3 (plus core Phase 1-2 integration) of Galpão Neural.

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
	print("=== Galpão Neural - Phase 3 Automated Tests ===")

	var main_packed: PackedScene = load("res://scenes/main/Main.tscn")
	_assert(main_packed != null, "Main.tscn loads cleanly")
	var main_scene := main_packed.instantiate()
	add_child(main_scene)
	await get_tree().process_frame

	var garage := main_scene.get_node("Garage")
	var player := main_scene.get_node("Player") as PlayerController
	var hud := main_scene.get_node("MobileHUD") as MobileHUD
	var inter := player.interaction_system

	var pc := garage.get_node("Props/WorkbenchMain/EstacaoNeural01") as ModularComputer
	var mb := garage.get_node("Items/Motherboard_AM5") as HardwareComponent
	var cpu := garage.get_node("Items/CPU_Neural") as HardwareComponent
	var cpu_bad := garage.get_node("Items/CPU_Incompatible") as HardwareComponent
	var ram := garage.get_node("Items/RAM_Stick") as HardwareComponent
	var ssd := garage.get_node("Items/SSD_NVMe") as HardwareComponent
	var gpu := garage.get_node("Items/GPU_Module") as HardwareComponent
	var psu := garage.get_node("Items/PSU_Unit") as HardwareComponent

	_assert(pc != null, "EstacaoNeural01 ModularComputer instantiated")
	_assert(pc.state == ModularComputer.ComputerState.INCOMPLETE, "Initial PC state is INCOMPLETE")
	_assert(is_zero_approx(pc.get_active_tf()), "Initial active TF is 0.0")

	# 1. Assembly order validation: cannot install CPU/GPU before Motherboard
	var res_early_cpu := pc.install_component_direct(cpu)
	_assert(not res_early_cpu["ok"], "Cannot install CPU before Motherboard")
	var res_early_gpu := pc.install_component_direct(gpu)
	_assert(not res_early_gpu["ok"], "Cannot install GPU before Motherboard")

	# 2. Physical install via InteractionSystem (carry Motherboard -> aim at PC -> INSTALAR)
	inter.pickup_item(mb)
	player.global_position = Vector3(-1.8, 0.15, -0.45)
	_aim_player_at(player, pc.global_position)
	inter._physics_process(0.016)
	_assert(inter.get_current_target() == pc, "InteractionRay detects EstacaoNeural01")
	_assert(hud.interact_button.visible and "INSTALAR" in hud.interact_button.text, "HUD shows contextual INSTALAR button")
	_assert(inter.begin_action("install_component"), "Install Motherboard via InteractionSystem succeeds")
	_assert(not inter.is_carrying(), "Player hands free after installing Motherboard")

	# 3. Compatibility validation: reject incompatible CPU socket
	var res_bad_cpu := pc.install_component_direct(cpu_bad)
	_assert(not res_bad_cpu["ok"] and "incompatível" in res_bad_cpu["reason"], "Rejects incompatible CPU socket (N-LGA != N-AM5)")

	# 4. Install compatible CPU, RAM, SSD, GPU, PSU
	_assert(pc.install_component_direct(cpu)["ok"], "Install compatible CPU succeeds")
	_assert(not pc.install_component_direct(cpu)["ok"], "Cannot double-occupy CPU slot")
	_assert(pc.install_component_direct(ram)["ok"], "Install DDR5 RAM succeeds")
	_assert(pc.install_component_direct(ssd)["ok"], "Install SSD NVMe succeeds")
	_assert(pc.install_component_direct(gpu)["ok"], "Install GPU succeeds")
	_assert(pc.state == ModularComputer.ComputerState.INCOMPLETE, "Still INCOMPLETE without PSU")
	_assert(pc.install_component_direct(psu)["ok"], "Install PSU 650W succeeds")

	# 5. State transition -> ASSEMBLED, TF & Wattage check
	_assert(pc.state == ModularComputer.ComputerState.ASSEMBLED, "State transitions to ASSEMBLED when all 6 slots filled")
	_assert(is_equal_approx(pc.get_total_power_watts(), 285.0), "Total power consumption is 285W (45+65+15+10+150)")
	_assert(is_equal_approx(pc.get_psu_capacity_watts(), 650.0), "PSU capacity is 650W")
	_assert(is_equal_approx(pc.get_potential_tf(), 18.5), "Potential compute is 18.5 TF (4.0+1.5+0.5+12.5)")
	_assert(is_zero_approx(pc.get_active_tf()), "Active TF is 0.0 while ASSEMBLED (not running)")

	# 6. Power ON -> RUNNING -> ComputerSystem aggregation
	_assert(pc.power_on(), "Power ON succeeds with 650W PSU >= 285W")
	_assert(pc.state == ModularComputer.ComputerState.RUNNING, "State transitions to RUNNING")
	_assert(is_equal_approx(pc.get_active_tf(), 18.5), "Active TF is 18.5 TF while RUNNING")
	_assert(is_equal_approx(ComputerSystem.get_total_active_tf(), 18.5), "ComputerSystem reports 18.5 total active TF")
	_assert(is_equal_approx(ComputerSystem.get_total_active_watts(), 285.0), "ComputerSystem reports 285W active load")

	# Cannot remove component while RUNNING
	_assert(not pc.remove_component(ComponentSpec.SlotType.GPU)["ok"], "Cannot remove GPU while PC is RUNNING")

	# 7. Power OFF -> OFF
	_assert(pc.power_off(), "Power OFF succeeds")
	_assert(pc.state == ModularComputer.ComputerState.OFF, "State transitions to OFF")
	_assert(is_zero_approx(pc.get_active_tf()), "Active TF returns to 0.0 when OFF")

	# 8. Removal order & ComputerAssemblyUI
	_assert(not pc.remove_component(ComponentSpec.SlotType.MOTHERBOARD)["ok"], "Cannot remove Motherboard while CPU/RAM/SSD/GPU are installed")
	inter._physics_process(0.016)
	_assert(inter.begin_action("open_assembly"), "Open ComputerAssemblyUI via InteractionSystem succeeds")
	_assert(hud.computer_assembly_ui.visible, "ComputerAssemblyUI is visible")
	_assert(not player._controls_enabled, "Player controls paused while ComputerAssemblyUI is open")

	# Remove PSU and test insufficient PSU blocking power_on
	var rem_psu := pc.remove_component(ComponentSpec.SlotType.PSU, inter)
	_assert(rem_psu["ok"], "Remove PSU succeeds")
	_assert(pc.state == ModularComputer.ComputerState.INCOMPLETE, "State reverts to INCOMPLETE after removing PSU")
	_assert(inter.get_carried_item() == psu, "Removed PSU is placed into player hands")
	_assert(not pc.power_on(), "Cannot power ON when PSU is missing")

	# Test weak PSU rejection
	var weak_psu := HardwareComponent.new()
	weak_psu.display_name = "Fonte Fraca 200W"
	weak_psu.slot_type = ComponentSpec.SlotType.PSU
	weak_psu.psu_capacity_watts = 200.0
	add_child(weak_psu)
	_assert(pc.install_component_direct(weak_psu)["ok"], "Install weak 200W PSU")
	_assert(not pc.power_on(), "Cannot power ON when 285W > 200W PSU capacity")

	hud.computer_assembly_ui.close_panel()
	_assert(not hud.computer_assembly_ui.visible, "ComputerAssemblyUI closes cleanly")
	_assert(player._controls_enabled, "Player controls re-enabled after closing UI")

	print("=== Summary: %d failures ===" % _failures.size())
	get_tree().quit(1 if _failures.size() > 0 else 0)
