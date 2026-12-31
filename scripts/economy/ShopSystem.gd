extends Node
## Handles buying hardware/upgrades and selling carried physical components.

const RESALE_RATIO := 0.6

var _delivery_parent: Node = null
var _delivery_position: Vector3 = Vector3(1.5, 0.45, 2.2)


func register_delivery_zone(parent_node: Node, world_pos: Vector3) -> void:
	_delivery_parent = parent_node
	_delivery_position = world_pos


func buy_item(item_id: String) -> Dictionary:
	var entry := ShopCatalog.get_item(item_id)
	if entry.is_empty():
		return {"ok": false, "reason": "Item não encontrado."}

	var min_level: int = entry.get("min_level", 1)
	if ProgressionSystem.current_level < min_level:
		return {"ok": false, "reason": "Requer Nível %d." % min_level}

	var price: float = entry.get("price", 0.0)
	if not EconomySystem.can_afford(price):
		return {"ok": false, "reason": "Saldo insuficiente ($%.0f)." % price}

	if not EconomySystem.spend_funds(price, "shop_buy:" + item_id):
		return {"ok": false, "reason": "Falha ao debitar saldo."}

	var spawned_node: Node = null
	if entry["category"] == "grid_upgrade":
		GenerationSystem.upgrade_grid_capacity(entry.get("extra_watts", 600.0))
	elif entry["category"] == "hardware":
		spawned_node = _spawn_hardware_component(entry)

	GameEvents.item_purchased.emit(item_id, price)
	return {"ok": true, "reason": "Compra realizada!", "node": spawned_node}


func sell_carried_item(interactor: InteractionSystem) -> Dictionary:
	if interactor == null or not interactor.is_carrying():
		return {"ok": false, "reason": "Carregue um componente na mão para vender."}

	var carried := interactor.get_carried_item()
	if not (carried is HardwareComponent):
		return {"ok": false, "reason": "Este item não pode ser vendido."}

	var hw := carried as HardwareComponent
	var refund := ShopCatalog.get_resale_value(hw)
	var item_name := hw.display_name

	interactor.release_carried_item_for_install()
	hw.queue_free()

	EconomySystem.add_funds(refund, "shop_sell:" + item_name)
	GameEvents.item_sold.emit(item_name, refund)
	return {"ok": true, "reason": "Vendido por $%.0f!" % refund, "refund": refund}


func _spawn_hardware_component(entry: Dictionary) -> HardwareComponent:
	var hw := HardwareComponent.new()
	hw.name = "%s_%d" % [entry["id"], Time.get_ticks_msec()]
	hw.display_name = entry["name"]
	hw.description = entry["description"]
	hw.slot_type = entry["slot_type"]
	hw.socket_type = entry.get("socket_type", "")
	hw.ram_type = entry.get("ram_type", "")
	hw.compute_tf = entry.get("compute_tf", 0.0)
	hw.power_watts = entry.get("power_watts", 0.0)
	hw.psu_capacity_watts = entry.get("psu_capacity_watts", 0.0)
	hw.collision_layer = 4
	hw.collision_mask = 5

	var size_vec := _get_mesh_size_for_slot(hw.slot_type)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _get_color_for_slot(hw.slot_type)
	mat.roughness = 0.55

	var mesh := BoxMesh.new()
	mesh.size = size_vec
	mesh.material = mat
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.mesh = mesh
	hw.add_child(mesh_inst)

	var shape := BoxShape3D.new()
	shape.size = size_vec
	var col := CollisionShape3D.new()
	col.shape = shape
	hw.add_child(col)

	var parent_target := _delivery_parent if is_instance_valid(_delivery_parent) else get_tree().current_scene
	parent_target.add_child(hw)
	hw.global_position = _delivery_position + Vector3(randf_range(-0.2, 0.2), 0.1, randf_range(-0.2, 0.2))
	return hw


func _get_mesh_size_for_slot(slot_t: ComponentSpec.SlotType) -> Vector3:
	match slot_t:
		ComponentSpec.SlotType.MOTHERBOARD:
			return Vector3(0.04, 0.28, 0.26)
		ComponentSpec.SlotType.CPU:
			return Vector3(0.09, 0.09, 0.04)
		ComponentSpec.SlotType.RAM:
			return Vector3(0.18, 0.05, 0.04)
		ComponentSpec.SlotType.STORAGE:
			return Vector3(0.12, 0.04, 0.06)
		ComponentSpec.SlotType.GPU:
			return Vector3(0.32, 0.08, 0.16)
		ComponentSpec.SlotType.PSU:
			return Vector3(0.22, 0.14, 0.2)
	return Vector3(0.2, 0.1, 0.2)


func _get_color_for_slot(slot_t: ComponentSpec.SlotType) -> Color:
	match slot_t:
		ComponentSpec.SlotType.MOTHERBOARD:
			return Color(0.07, 0.35, 0.42, 1.0)
		ComponentSpec.SlotType.CPU:
			return Color(0.78, 0.68, 0.54, 1.0)
		ComponentSpec.SlotType.RAM:
			return Color(0.58, 0.92, 0.2, 1.0)
		ComponentSpec.SlotType.STORAGE:
			return Color(0.95, 0.39, 0.34, 1.0)
		ComponentSpec.SlotType.GPU:
			return Color(0.07, 0.35, 0.42, 1.0)
		ComponentSpec.SlotType.PSU:
			return Color(0.95, 0.39, 0.34, 1.0)
	return Color(0.8, 0.8, 0.8, 1.0)
