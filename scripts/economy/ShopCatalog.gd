extends RefCounted
class_name ShopCatalog
## Defines purchasable hardware components and electrical grid upgrades.

const ITEMS: Array[Dictionary] = [
	{
		"id": "mb_am5",
		"name": "Placa-mãe N-B650",
		"category": "hardware",
		"price": 120.0,
		"min_level": 1,
		"slot_type": ComponentSpec.SlotType.MOTHERBOARD,
		"socket_type": "N-AM5",
		"ram_type": "DDR5",
		"compute_tf": 0.0,
		"power_watts": 45.0,
		"psu_capacity_watts": 0.0,
		"description": "Base modular socket N-AM5 com suporte DDR5 (45W)."
	},
	{
		"id": "cpu_n5",
		"name": "CPU Neural N5",
		"category": "hardware",
		"price": 140.0,
		"min_level": 1,
		"slot_type": ComponentSpec.SlotType.CPU,
		"socket_type": "N-AM5",
		"ram_type": "",
		"compute_tf": 4.0,
		"power_watts": 65.0,
		"psu_capacity_watts": 0.0,
		"description": "Processador N-AM5 (4.0 TF, 65W)."
	},
	{
		"id": "ram_ddr5",
		"name": "Memória DDR5 16GB",
		"category": "hardware",
		"price": 75.0,
		"min_level": 1,
		"slot_type": ComponentSpec.SlotType.RAM,
		"socket_type": "",
		"ram_type": "DDR5",
		"compute_tf": 1.5,
		"power_watts": 15.0,
		"psu_capacity_watts": 0.0,
		"description": "Módulo DDR5 de alta largura de banda (1.5 TF, 15W)."
	},
	{
		"id": "ssd_1tb",
		"name": "SSD NVMe 1TB",
		"category": "hardware",
		"price": 65.0,
		"min_level": 1,
		"slot_type": ComponentSpec.SlotType.STORAGE,
		"socket_type": "",
		"ram_type": "",
		"compute_tf": 0.5,
		"power_watts": 10.0,
		"psu_capacity_watts": 0.0,
		"description": "Armazenamento rápido para datasets (0.5 TF, 10W)."
	},
	{
		"id": "gpu_n400",
		"name": "Placa de Vídeo N-400",
		"category": "hardware",
		"price": 220.0,
		"min_level": 1,
		"slot_type": ComponentSpec.SlotType.GPU,
		"socket_type": "",
		"ram_type": "",
		"compute_tf": 12.5,
		"power_watts": 150.0,
		"psu_capacity_watts": 0.0,
		"description": "Acelerador neural de entrada (12.5 TF, 150W)."
	},
	{
		"id": "psu_650",
		"name": "Fonte Modular 650W",
		"category": "hardware",
		"price": 95.0,
		"min_level": 1,
		"slot_type": ComponentSpec.SlotType.PSU,
		"socket_type": "",
		"ram_type": "",
		"compute_tf": 0.0,
		"power_watts": 0.0,
		"psu_capacity_watts": 650.0,
		"description": "Unidade de energia estabilizada de 650W."
	},
	{
		"id": "gpu_n800_pro",
		"name": "Placa de Vídeo N-800 Pro",
		"category": "hardware",
		"price": 460.0,
		"min_level": 2,
		"slot_type": ComponentSpec.SlotType.GPU,
		"socket_type": "",
		"ram_type": "",
		"compute_tf": 28.0,
		"power_watts": 260.0,
		"psu_capacity_watts": 0.0,
		"description": "Acelerador neural avançado (28.0 TF, 260W)."
	},
	{
		"id": "grid_breaker_600",
		"name": "Disjuntor Industrial +600W",
		"category": "grid_upgrade",
		"price": 180.0,
		"min_level": 1,
		"extra_watts": 600.0,
		"description": "Expande a capacidade elétrica do galpão em +600W."
	}
]


static func get_item(item_id: String) -> Dictionary:
	for entry in ITEMS:
		if entry["id"] == item_id:
			return entry
	return {}


static func get_resale_value(item: HardwareComponent) -> float:
	if item == null or item.spec == null:
		return 0.0
	for entry in ITEMS:
		if entry["category"] == "hardware" and entry["name"] == item.display_name:
			return roundf(entry["price"] * 0.6)
	return maxf(25.0, roundf((item.spec.compute_tf * 10.0) + (item.spec.psu_capacity_watts * 0.1)))
