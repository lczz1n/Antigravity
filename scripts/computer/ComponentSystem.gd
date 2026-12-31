extends Node
class_name ComponentSystem
## Utility and validation rules for hardware slot types, compatibility, and assembly order.

const SLOT_ORDER: Array[int] = [
	ComponentSpec.SlotType.MOTHERBOARD,
	ComponentSpec.SlotType.CPU,
	ComponentSpec.SlotType.RAM,
	ComponentSpec.SlotType.STORAGE,
	ComponentSpec.SlotType.GPU,
	ComponentSpec.SlotType.PSU,
]


static func get_slot_display_name(slot_type: ComponentSpec.SlotType) -> String:
	match slot_type:
		ComponentSpec.SlotType.MOTHERBOARD:
			return "Placa-mãe"
		ComponentSpec.SlotType.CPU:
			return "CPU"
		ComponentSpec.SlotType.RAM:
			return "Memória RAM"
		ComponentSpec.SlotType.STORAGE:
			return "Armazenamento"
		ComponentSpec.SlotType.GPU:
			return "Placa de Vídeo"
		ComponentSpec.SlotType.PSU:
			return "Fonte"
	return "Slot"


static func validate_install(spec: ComponentSpec, installed_slots: Dictionary) -> Dictionary:
	if spec == null:
		return {"ok": false, "reason": "Componente inválido."}

	if installed_slots.has(spec.slot_type) and installed_slots[spec.slot_type] != null:
		return {"ok": false, "reason": "Slot %s já ocupado." % get_slot_display_name(spec.slot_type)}

	# Assembly order: Motherboard must be installed before CPU, RAM, Storage, or GPU
	if spec.slot_type in [
		ComponentSpec.SlotType.CPU,
		ComponentSpec.SlotType.RAM,
		ComponentSpec.SlotType.STORAGE,
		ComponentSpec.SlotType.GPU
	]:
		var mb_item: Variant = installed_slots.get(ComponentSpec.SlotType.MOTHERBOARD, null)
		if mb_item == null:
			return {"ok": false, "reason": "Instale a Placa-mãe primeiro."}
		var mb_spec: ComponentSpec = mb_item.spec
		if spec.slot_type == ComponentSpec.SlotType.CPU and spec.socket_type != mb_spec.socket_type:
			return {"ok": false, "reason": "Socket incompatível (%s ≠ %s)." % [spec.socket_type, mb_spec.socket_type]}
		if spec.slot_type == ComponentSpec.SlotType.RAM and spec.ram_type != mb_spec.ram_type:
			return {"ok": false, "reason": "Memória incompatível (%s ≠ %s)." % [spec.ram_type, mb_spec.ram_type]}

	return {"ok": true, "reason": "Compatível"}


static func validate_removal(slot_type: ComponentSpec.SlotType, installed_slots: Dictionary) -> Dictionary:
	if not installed_slots.has(slot_type) or installed_slots[slot_type] == null:
		return {"ok": false, "reason": "Slot vazio."}

	if slot_type == ComponentSpec.SlotType.MOTHERBOARD:
		for dep_slot in [
			ComponentSpec.SlotType.CPU,
			ComponentSpec.SlotType.RAM,
			ComponentSpec.SlotType.STORAGE,
			ComponentSpec.SlotType.GPU
		]:
			if installed_slots.get(dep_slot, null) != null:
				return {"ok": false, "reason": "Remova %s antes da Placa-mãe." % get_slot_display_name(dep_slot)}

	return {"ok": true, "reason": "Pode remover"}
