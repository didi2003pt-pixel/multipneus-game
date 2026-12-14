extends RefCounted

const Result = preload("res://src/domain/result.gd")

var items: Dictionary = {}
# Retain the original quantity even after consumption. Replaying a reservation
# after fitting a tyre must never replenish the order's remaining allowance.
var _reservations: Dictionary = {}


func _init(products: Dictionary) -> void:
	for sku: String in products:
		var product: Dictionary = products[sku]
		items[sku] = {
			"on_hand": product.on_hand,
			"reserved": 0,
			"consumed_total": 0,
			"unit_cost_cents": product.unit_cost_cents,
			"max_capacity": product.get("max_capacity", 12),
		}


func available(sku: String) -> int:
	if not items.has(sku):
		return 0
	return items[sku].on_hand - items[sku].reserved


func consumed(order_id: String, sku: String) -> int:
	var line: Dictionary = _reservations.get(order_id, {}).get(sku, {})
	return line.get("qty", 0) - line.get("remaining", 0)


func reserve(order_id: String, sku: String, qty: int) -> Dictionary:
	if order_id.is_empty() or qty <= 0 or not items.has(sku):
		return Result.failure("INVALID_RESERVATION", "Verifica a ordem, o pneu e a quantidade.")
	var lines: Dictionary = _reservations.get(order_id, {})
	if lines.has(sku):
		if lines[sku].qty == qty:
			return Result.success("Pneus já reservados.")
		return Result.failure("QUANTITY_CONFLICT", "Já existe uma reserva com outra quantidade.")
	if available(sku) < qty:
		return Result.failure("NO_STOCK", "Stock insuficiente para esta ordem.")
	lines[sku] = {"qty": qty, "remaining": qty}
	_reservations[order_id] = lines
	items[sku].reserved += qty
	return Result.success("Pneus reservados.")


func release(order_id: String) -> Dictionary:
	var lines: Dictionary = _reservations.get(order_id, {})
	for sku: String in lines:
		items[sku].reserved -= lines[sku].remaining
	_reservations.erase(order_id)
	return Result.success("Reservas libertadas.")


func consume(order_id: String, sku: String, qty: int) -> Dictionary:
	var line: Dictionary = _reservations.get(order_id, {}).get(sku, {})
	if qty <= 0 or line.get("remaining", 0) < qty:
		return Result.failure("NO_RESERVATION", "Faltam pneus reservados para esta ordem.")
	line.remaining -= qty
	var item: Dictionary = items[sku]
	item.on_hand -= qty
	item.reserved -= qty
	item.consumed_total += qty
	return Result.success("Pneu montado.")


func receive(sku: String, qty: int, unit_cost_cents: int) -> Dictionary:
	if not items.has(sku) or qty <= 0 or unit_cost_cents < 0:
		return Result.failure("INVALID_DELIVERY", "Verifica os dados da entrega.")
	var item: Dictionary = items[sku]
	if qty > item.max_capacity - item.on_hand:
		return Result.failure("NO_SPACE", "Falta espaço na estante para esta entrega.")
	item.on_hand += qty
	item.unit_cost_cents = unit_cost_cents
	return Result.success("Stock recebido.")


func to_dict() -> Dictionary:
	return {"items": items.duplicate(true), "reservations": _reservations.duplicate(true)}


func from_dict(data: Dictionary) -> void:
	items = data.items.duplicate(true)
	_reservations = data.reservations.duplicate(true)
