extends Node
## Automated headless test suite for Phase 4 (Economy, Energy Grid, Shop, Progression) of Galpão Neural.

var _failures: Array[String] = []


func _assert(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
		printerr("FAIL: ", message)
	else:
		print("PASS: ", message)


func _ready() -> void:
	print("=== Galpão Neural - Phase 4 Automated Tests ===")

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

	# 1. Initial Economy & Energy state
	_assert(is_equal_approx(EconomySystem.balance, 500.0), "Starting balance is $500.00")
	_assert(is_equal_approx(GenerationSystem.max_grid_watts, 1200.0), "Starting grid capacity is 1200W")
	_assert(ProgressionSystem.current_level == 1, "Starting progression level is 1")
	_assert("500.00" in hud.balance_hud_label.text, "HUD displays initial balance")

	# 2. Assemble & Power ON PC -> Passive TF Income & Power Cost
	for item_name in ["Motherboard_AM5", "CPU_Neural", "RAM_Stick", "SSD_NVMe", "GPU_Module", "PSU_Unit"]:
		pc.install_component_direct(garage.get_node("Items/" + item_name))
	_assert(pc.power_on(), "Assembled PC powers ON within 1200W grid")
	_assert(is_equal_approx(GenerationSystem.get_used_watts(), 285.0), "Grid reports 285W active load")
	_assert("285/1200W" in hud.energy_hud_label.text, "HUD energy label updates to 285/1200W")

	var expected_net := (18.5 * EconomySystem.income_per_tf_per_sec) - (285.0 * EconomySystem.cost_per_watt_per_sec)
	_assert(is_equal_approx(EconomySystem.get_net_income_per_sec(), expected_net), "Net income/sec matches TF income minus wattage cost")

	var bal_before := EconomySystem.balance
	EconomySystem.tick_economy(2.0)
	_assert(is_equal_approx(EconomySystem.balance, bal_before + expected_net * 2.0), "Balance increases accurately after 2s passive compute tick")
	_assert("18.5 TF" in hud.income_hud_label.text, "HUD income label displays active 18.5 TF")

	# Turning PC off stops passive income
	pc.power_off()
	_assert(is_zero_approx(EconomySystem.get_net_income_per_sec()), "Net income returns to 0.0 when PC is OFF")

	# 3. Electrical Grid Overload Protection
	GenerationSystem.max_grid_watts = 200.0
	_assert(not pc.power_on(), "Cannot power ON PC when 285W exceeds 200W grid capacity")
	GenerationSystem.max_grid_watts = 1200.0

	# 4. Shop Buy (Hardware + Grid Upgrade) & Insufficient Funds/Level
	var res_locked := ShopSystem.buy_item("gpu_n800_pro")
	_assert(not res_locked["ok"] and "Nível 2" in res_locked["reason"], "Level 2 GPU blocked at Level 1")

	var bal_pre_buy := EconomySystem.balance
	var res_buy := ShopSystem.buy_item("ram_ddr5")
	_assert(res_buy["ok"], "Buy DDR5 RAM ($75) succeeds")
	_assert(is_equal_approx(EconomySystem.balance, bal_pre_buy - 75.0), "Balance deducted by $75")
	var bought_node := res_buy.get("node", null) as HardwareComponent
	_assert(bought_node != null and bought_node.is_inside_tree(), "Purchased component spawned physically in Garage")

	var res_grid := ShopSystem.buy_item("grid_breaker_600")
	_assert(res_grid["ok"], "Buy +600W Grid Breaker ($180) succeeds")
	_assert(is_equal_approx(GenerationSystem.max_grid_watts, 1800.0), "Grid capacity upgraded to 1800W")

	# Insufficient funds check
	EconomySystem.balance = 10.0
	var res_poor := ShopSystem.buy_item("gpu_n400")
	_assert(not res_poor["ok"] and "Saldo insuficiente" in res_poor["reason"], "Purchase blocked on insufficient funds")

	# 5. Shop Sell Carried Item
	inter.pickup_item(bought_node)
	_assert(inter.is_carrying(), "Player picks up purchased DDR5 RAM")
	var res_sell := ShopSystem.sell_carried_item(inter)
	_assert(res_sell["ok"], "Sell carried DDR5 RAM succeeds")
	_assert(not inter.is_carrying(), "Player hands cleared after selling")
	_assert(is_equal_approx(EconomySystem.balance, 10.0 + 45.0), "Resale credits 60% ($45) to balance")

	# 6. Progression Level-Up
	pc.power_on()
	EconomySystem.tick_economy(15.0)
	_assert(ProgressionSystem.current_level >= 2, "Progression levels up to Level 2 after earning >= $150 with >= 15 TF")
	_assert("Nv.2" in hud.level_hud_label.text, "HUD level indicator updates to Nv.2")

	# 7. ShopUI Modal Open/Close
	hud.shop_button.pressed.emit()
	_assert(hud.shop_ui.visible, "ShopUI opens from HUD ShopButton")
	_assert(not player._controls_enabled, "Player controls paused while ShopUI is open")
	hud.shop_ui.close_shop()
	_assert(not hud.shop_ui.visible, "ShopUI closes cleanly")
	_assert(player._controls_enabled, "Player controls re-enabled after closing ShopUI")

	print("=== Summary: %d failures ===" % _failures.size())
	get_tree().quit(1 if _failures.size() > 0 else 0)
