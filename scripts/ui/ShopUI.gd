extends PanelContainer
class_name ShopUI
## Touchscreen shop modal for buying hardware/grid upgrades and selling carried components.

var _interactor: InteractionSystem = null

@onready var balance_label: Label = $Margin/VBox/Header/BalanceLabel
@onready var feedback_label: Label = $Margin/VBox/FeedbackLabel
@onready var catalog_container: VBoxContainer = $Margin/VBox/Scroll/CatalogContainer
@onready var sell_button: Button = $Margin/VBox/Footer/SellCarriedButton
@onready var close_button: Button = $Margin/VBox/Footer/CloseButton


func _ready() -> void:
	visible = false
	if sell_button:
		sell_button.pressed.connect(_on_sell_carried_pressed)
	if close_button:
		close_button.pressed.connect(close_shop)
	GameEvents.balance_changed.connect(_on_balance_changed)


func open_shop(interactor: InteractionSystem) -> void:
	_interactor = interactor
	visible = true
	GameEvents.ui_modal_state_changed.emit(true)
	if feedback_label:
		feedback_label.text = ""
	refresh()


func close_shop() -> void:
	visible = false
	GameEvents.ui_modal_state_changed.emit(false)


func refresh() -> void:
	if balance_label:
		balance_label.text = "Saldo: $%.2f | Nível %d (%s)" % [
			EconomySystem.balance,
			ProgressionSystem.current_level,
			ProgressionSystem.current_title
		]

	if sell_button:
		if _interactor and _interactor.is_carrying() and _interactor.get_carried_item() is HardwareComponent:
			var hw := _interactor.get_carried_item() as HardwareComponent
			var val := ShopCatalog.get_resale_value(hw)
			sell_button.text = "VENDER %s (+$%.0f)" % [hw.display_name, val]
			sell_button.disabled = false
		else:
			sell_button.text = "VENDER ITEM NA MÃO"
			sell_button.disabled = true

	if catalog_container:
		for child in catalog_container.get_children():
			child.queue_free()

		for entry in ShopCatalog.ITEMS:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)

			var info_lbl := Label.new()
			info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var min_lvl: int = entry.get("min_level", 1)
			info_lbl.text = "%s — $%.0f (Nv.%d)\n%s" % [entry["name"], entry["price"], min_lvl, entry["description"]]
			info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.add_child(info_lbl)

			var buy_btn := Button.new()
			buy_btn.text = "COMPRAR"
			buy_btn.custom_minimum_size = Vector2(130, 48)
			buy_btn.disabled = (ProgressionSystem.current_level < min_lvl) or (not EconomySystem.can_afford(entry["price"]))
			buy_btn.pressed.connect(_on_buy_pressed.bind(entry["id"]))
			row.add_child(buy_btn)

			catalog_container.add_child(row)


func _on_buy_pressed(item_id: String) -> void:
	var res := ShopSystem.buy_item(item_id)
	if feedback_label:
		feedback_label.text = res.get("reason", "")
	refresh()


func _on_sell_carried_pressed() -> void:
	var res := ShopSystem.sell_carried_item(_interactor)
	if feedback_label:
		feedback_label.text = res.get("reason", "")
	refresh()


func _on_balance_changed(_new_bal: float, _delta: float) -> void:
	if visible:
		refresh()
