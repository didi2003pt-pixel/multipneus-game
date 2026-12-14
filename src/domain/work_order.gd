extends RefCounted

enum Step { INSTALLED, REMOVED, STRIPPED, NEW_TYRE, BALANCED, REFITTED }


static func quote(sku: String, product: Dictionary, mounting: int, available: int) -> Dictionary:
	const PAIR = 2
	return {
		"sku": sku,
		"name": product.name,
		"segment": product.segment,
		"size": product.size,
		"unit_price": product.unit_price,
		"qty": PAIR,
		"mounting": mounting,
		"total": PAIR * product.unit_price + mounting,
		"cost": PAIR * product.unit_cost_cents,
		"available": available,
	}


static func open(id: String, accepted: Dictionary, plate: String) -> Dictionary:
	var order: Dictionary = accepted.duplicate()
	order.merge({
		"id": id,
		"plate": plate,
		"status": "WORK_IN_PROGRESS",
		"tyres": ["", ""],
		"balanced": [false, false],
		"wheels": [Step.INSTALLED, Step.INSTALLED],
	})
	return order


static func passes_inspection(order: Dictionary, consumed: int) -> bool:
	return (
		order.wheels == [Step.REFITTED, Step.REFITTED]
		and order.tyres == [order.sku, order.sku]
		and order.balanced == [true, true]
		and consumed == order.qty
	)
