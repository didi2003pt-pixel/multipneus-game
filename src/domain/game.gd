extends RefCounted

const Economy = preload("res://src/domain/economy.gd")
const Inventory = preload("res://src/domain/inventory.gd")
const Result = preload("res://src/domain/result.gd")
const SaveSystem = preload("res://src/domain/save_system.gd")
const Services = preload("res://src/domain/services.gd")
const WorkOrder = preload("res://src/domain/work_order.gd")
const Step = WorkOrder.Step
const OPENING_BALANCE = 250000
const OPENING_TIME = 9 * 60 + 35
const DELIVERY_TIME = 12 * 60
const WORK_MINUTES = [3, 4, 5, 3, 4]
const FEEDBACK = [
	"Roda retirada.", "Pneu desmontado.", "Pneu montado.",
	"Equilibragem concluída.", "Roda reinstalada.",
]

var stage: String = "reception"
var client_index: int = 0
var client_states: Array = ["WAITING", "ARRIVING", "ARRIVING"]
var wheels: Array = [Step.INSTALLED, Step.INSTALLED]
var reputation: int = 50
var minutes: int = OPENING_TIME
var tutorial: int = 1
var extra: Dictionary = {}
var order: Dictionary = {}
var receipt: Dictionary = {}
var history: Array = []
var inventory: Inventory
var ledger := Economy.new()
var extended := false
var service_step: int:
	get:
		return order.get("service_step", 0)

var _catalog: Dictionary
var _storage: SaveSystem
var _declined: bool = false


func _init(save_prefix: String = "user://save") -> void:
	_storage = SaveSystem.new(save_prefix)
	var json: String = FileAccess.get_file_as_string("res://data/catalog.json")
	_catalog = SaveSystem.normalize(JSON.parse_string(json))
	inventory = Inventory.new(_catalog.products)
	ledger.post(Economy.ADJUSTMENT, OPENING_BALANCE, "", "opening", minutes)


func balance() -> int:
	return ledger.balance()


func clock() -> String:
	@warning_ignore("integer_division")
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func money(cents: int) -> String:
	return Economy.format_eur(cents)


func start_shift() -> Dictionary:
	if extended or stage != "reception" or client_index != 0:
		return Result.failure("IN_PROGRESS", "Já tens um turno em curso.")
	extended = true
	stage = "board"
	minutes = Services.OPENING_TIME
	ledger = Economy.new()
	ledger.post(Economy.ADJUSTMENT, OPENING_BALANCE, "", "opening", minutes)
	client_states.resize(_catalog.appointments.size())
	client_states.fill("ARRIVING")
	return Result.success()


func vehicle_preview(index: int) -> Dictionary:
	return _catalog.appointments[index].duplicate(true)


func jobs() -> Array:
	var board := []
	if extended:
		for index: int in _catalog.appointments.size():
			board.append(_appointment(index))
	return board


func choose(index: int) -> Dictionary:
	if not extended or stage != "board":
		return Result.failure("BUSY", "Termina o serviço em curso.")
	if index < 0 or index >= client_states.size():
		return Result.failure("INVALID_JOB", "Escolhe uma marcação válida.")
	if client_states[index] != "ARRIVING":
		return Result.failure("ALREADY_DONE", "Esta marcação já foi atendida.")
	client_index = index
	client_states[index] = "WAITING"
	stage = "reception"
	return Result.success("O cliente está na receção.")


func _appointment(index: int) -> Dictionary:
	var details: Dictionary = _catalog.appointments[index].duplicate(true)
	var id := "%04d" % (index + 1)
	var offer: Dictionary = _offers(index)[0]
	# Show the approved price even when a more expensive tyre was selected.
	if order.get("id") == id:
		offer = order
	else:
		for completed: Dictionary in history:
			if completed.order.id == id:
				offer = completed.order
				break
	for field: String in ["sku", "product", "qty", "unit_price", "mounting", "discount", "cost", "total"]:
		details[field] = offer[field]
	details.available = inventory.available(details.sku)
	details.state = client_states[index]
	details.done = details.state == "LEAVING"
	return details


func client() -> Dictionary:
	if extended:
		return _appointment(client_index)
	var details: Dictionary = _catalog.clients[client_index].duplicate(true)
	details.vehicle = _catalog.vehicle
	details.state = client_states[client_index]
	return details


func quotes() -> Array:
	return _offers(client_index)


func _offers(index: int) -> Array:
	var options: Array = []
	var mounting: int = _catalog.mounting_per_tyre * 2
	if _declined:
		mounting -= 500
	var customer: Dictionary = _catalog.appointments[index] if extended else _catalog.clients[index]
	if extended and customer.job != "tyres":
		var sku: String = customer.sku
		var product: Dictionary = _catalog.products.get(sku, {})
		return [Services.quote(customer, sku, product, mounting, inventory.available(sku))]
	for sku: String in customer.options:
		var product: Dictionary = _catalog.products[sku]
		if product.size == customer.size:
			if extended:
				options.append(Services.quote(customer, sku, product, mounting, inventory.available(sku)))
			else:
				options.append(WorkOrder.quote(sku, product, mounting, inventory.available(sku)))
	return options


func mark_tutorial(step: int) -> void:
	if client_index == 0:
		tutorial = clampi(step, tutorial, 13)


func talk() -> Dictionary:
	if stage != "reception":
		return Result.failure("ALREADY_TALKED", objective())
	minutes += 2
	client_states[client_index] = "TALKING"
	mark_tutorial(3)
	if not extended and client_index == 2:
		stage = "computer"
		return Result.success("Sem stock. Consulta as opções no computador.")
	stage = "quote"
	if extended and _catalog.appointments[client_index].job != "tyres":
		return Result.success("Apresenta o orçamento ao cliente.")
	return Result.success("Escolhe dois pneus para o eixo traseiro.")


func propose(sku: String) -> Dictionary:
	if stage != "quote":
		return Result.failure("NOT_QUOTING", objective())
	for offer: Dictionary in quotes():
		if offer.has("service_step"):
			if sku != "service":
				return Result.failure("WRONG_SERVICE", "Confirma o serviço pedido.")
		elif offer.sku != sku:
			continue
		if offer.total > client().budget:
			if not _declined:
				reputation -= 2
				_declined = true
				minutes += 2
			return Result.failure("OVER_BUDGET", "Ultrapassa o meu limite. Qual é a opção económica?")
		return _accept(offer)
	return Result.failure("INVALID_TYRE", "Este pneu não é compatível com o pedido.")


func decide(choice: String) -> Dictionary:
	if stage != "computer":
		return Result.failure("NOT_DECIDING", objective())
	match choice:
		"buy":
			return _accept(quotes()[0], true)
		"alternative":
			return _accept(quotes()[1])
		"refuse":
			client_states[client_index] = "LEAVING"
			minutes += 2
			reputation -= 4
			stage = "day_end"
			return Result.success("Serviço recusado. Reputação −4.")
		_:
			return Result.failure("INVALID_CHOICE", "Escolhe como resolver a falta de stock.")


func _accept(offer: Dictionary, buy: bool = false) -> Dictionary:
	var id: String = "%04d" % (client_index + 1)
	var sku: String = offer.sku
	var previous: Dictionary = inventory.to_dict()
	if buy:
		if balance() < offer.cost:
			return Result.failure("FUNDS", "Saldo insuficiente para a encomenda.")
		var delivery: Dictionary = inventory.receive(sku, offer.qty, _catalog.products[sku].unit_cost_cents)
		if not delivery.ok:
			return delivery
	if offer.qty > 0:
		var reservation: Dictionary = inventory.reserve(id, sku, offer.qty)
		if not reservation.ok:
			inventory.from_dict(previous)
			return reservation
	if buy:
		var charge: Dictionary = ledger.post(Economy.PURCHASE, -offer.cost, id, "purchase:" + id, minutes)
		if not charge.ok:
			inventory.from_dict(previous)
			return charge
		minutes = maxi(DELIVERY_TIME, minutes + 15)
		reputation -= 2
	else:
		minutes += 2
	order = WorkOrder.open(id, offer, client().plate)
	wheels = order.wheels
	stage = "work"
	client_states[client_index] = "WORK_IN_PROGRESS"
	mark_tutorial(6)
	if buy:
		return Result.success("Pneus entregues às %s. Reputação −2." % clock())
	if order.has("service_step"):
		return Result.success("Orçamento aceite · " + order.name)
	return Result.success("Orçamento aceite · 2 pneus reservados.")


func active_wheel() -> int:
	for index: int in wheels.size():
		if wheels[index] > Step.INSTALLED and wheels[index] < Step.REFITTED:
			return index
	return -1


func advance(wheel: int, expected_step: int) -> Dictionary:
	if stage != "work" or wheel not in [0, 1] or order.has("service_step"):
		return Result.failure("NO_WORK", objective())
	if wheels[wheel] == Step.REFITTED:
		return Result.failure("ALREADY_DONE", "Esta roda já está pronta.")
	if wheels[wheel] != expected_step:
		return Result.failure("WRONG_STEP", objective())
	if active_wheel() not in [-1, wheel]:
		return Result.failure("OCCUPIED", "Termina primeiro a outra roda.")
	if expected_step == Step.STRIPPED:
		var result: Dictionary = _mount(wheel)
		if not result.ok:
			return result
	if expected_step == Step.NEW_TYRE:
		order.balanced[wheel] = true
	wheels[wheel] += 1
	if wheels.count(Step.REFITTED) == 2:
		if not _passes_inspection():
			wheels[wheel] -= 1
			return Result.failure("QUALITY", "Confirma os pneus, a equilibragem e a montagem.")
		_ready_for_payment()
	else:
		mark_tutorial(mini(11, 8 + expected_step))
	minutes += WORK_MINUTES[expected_step]
	return Result.success(FEEDBACK[expected_step])


func _mount(wheel: int) -> Dictionary:
	var result := _consume(Economy.TYRE, "tyre:%s:%d" % [order.id, wheel])
	if result.ok:
		order.tyres[wheel] = order.sku
	return result


func _consume(kind: String, key: String) -> Dictionary:
	var previous: Dictionary = inventory.to_dict()
	var fitting: Dictionary = inventory.consume(order.id, order.sku, 1)
	if not fitting.ok:
		return fitting
	# Existing stock is on consignment. A special delivery was paid on order.
	if not ledger.contains("purchase:" + order.id):
		var cost: int = inventory.items[order.sku].unit_cost_cents
		var charge: Dictionary = ledger.post(kind, -cost, order.id, key, minutes)
		if not charge.ok:
			inventory.from_dict(previous)
			return charge
	return fitting


func service_steps() -> Array:
	var steps := []
	if extended:
		var job: String = _catalog.appointments[client_index].job
		for task: Dictionary in Services.TASKS.get(job, []):
			steps.append(task.goal)
	return steps


func perform(expected_step: int) -> Dictionary:
	if stage != "work" or not order.has("service_step") or service_step != expected_step:
		return Result.failure("WRONG_STEP", objective())
	var tasks: Array = Services.TASKS[order.job]
	var task: Dictionary = tasks[service_step]
	if task.get("consume", false):
		var kind: String = Economy.MATERIAL if order.job == "puncture" else Economy.TYRE
		var result := _consume(kind, "material:%s:%s" % [order.id, order.sku])
		if not result.ok:
			return result
	order.service_step += 1
	if service_step == tasks.size():
		if not _passes_inspection():
			order.service_step -= 1
			return Result.failure("QUALITY", "Confirma o material e o serviço executado.")
		_ready_for_payment()
	minutes += task.minutes
	return Result.success(task.result)


func _ready_for_payment() -> void:
	stage = "ready"
	order.status = "READY"
	client_states[client_index] = "PAYING"
	mark_tutorial(12)


func _passes_inspection() -> bool:
	if order.has("service_step"):
		var booking: Dictionary = _catalog.appointments[client_index]
		return (order.job == booking.job and service_step == Services.TASKS[order.job].size()
			and order.sku == booking.sku and inventory.consumed(order.id, order.sku) == order.qty)
	return WorkOrder.passes_inspection(order, inventory.consumed(order.id, order.sku))


func pay() -> Dictionary:
	if stage == "receipt":
		return Result.failure("ALREADY_PAID", "O serviço já está pago.")
	if stage != "ready" or not _passes_inspection():
		return Result.failure("NOT_READY", "Conclui a ordem de trabalho antes de cobrar.")
	var payment: Dictionary = ledger.pay(order.id, order.total, minutes)
	if not payment.ok:
		return payment
	var gain: int = 5 if client_index == 1 and not _declined else 3
	reputation += gain
	minutes += 2
	order.status = "PAID"
	receipt = {
		"revenue": order.total, "cost": order.cost, "profit": order.total - order.cost,
		"reputation": gain, "balance": balance(),
		"satisfied": not _declined and not ledger.contains("purchase:" + order.id),
	}
	client_states[client_index] = "LEAVING"
	stage = "receipt"
	mark_tutorial(13)
	return Result.success("Pagamento recebido +%s" % money(order.total))


func next_client() -> Dictionary:
	if stage != "receipt":
		return Result.failure("UNPAID", objective())
	if not extended and client_index == _catalog.clients.size() - 1:
		stage = "day_end"
		return Result.success("Dia concluído.")
	history.append({"order": order, "receipt": receipt})
	order = {}
	receipt = {}
	wheels = [Step.INSTALLED, Step.INSTALLED]
	_declined = false
	if extended and history.size() == client_states.size():
		stage = "day_end"
		return Result.success("Dia concluído.")
	minutes += 3
	if extended:
		stage = "board"
		return Result.success("Escolhe a próxima marcação.")
	client_index += 1
	client_states[client_index] = "WAITING"
	stage = "reception"
	return Result.success("Chegou um novo cliente.")


func summary() -> Dictionary:
	var services: int = 0
	var satisfied: int = int(receipt.get("satisfied", false))
	for completed: Dictionary in history:
		if completed.receipt.get("satisfied", false):
			satisfied += 1
	var revenue: int = 0
	var cost: int = 0
	for entry: Dictionary in ledger.to_dict().entries:
		if entry.tipo == Economy.PAYMENT:
			services += 1
			revenue += entry.valor_cents
		elif entry.tipo in [Economy.PURCHASE, Economy.TYRE, Economy.MATERIAL]:
			cost -= entry.valor_cents
	return {
		"services": services, "satisfied": satisfied,
		"revenue": revenue, "cost": cost, "profit": revenue - cost,
		"reputation": reputation, "balance": balance(),
	}


func objective() -> String:
	match stage:
		"board":
			return "Escolhe uma marcação."
		"reception":
			return "Fala com o cliente ao balcão."
		"quote":
			return "Apresenta um orçamento ao cliente."
		"computer":
			return "Consulta o stock no computador."
		"work":
			if order.has("service_step"):
				return Services.TASKS[order.job][service_step].goal
			var wheel: int = active_wheel()
			if wheel == -1:
				if wheels.has(Step.REFITTED):
					return "Retira a outra roda traseira."
				return "Retira uma roda traseira do carro."
			match wheels[wheel]:
				Step.REMOVED:
					return "Leva a roda à desmontadora."
				Step.STRIPPED:
					return "Monta o pneu novo na desmontadora."
				Step.NEW_TYRE:
					return "Leva a roda à equilibradora."
				Step.BALANCED:
					return "Reinstala a roda traseira %s." % ["esquerda", "direita"][wheel]
		"ready":
			return "Recebe o pagamento ao balcão."
		"receipt":
			return "Confirma o recibo do serviço."
	return "Dia concluído."


func to_dict() -> Dictionary:
	return {
		"day": 1, "minutes": minutes, "stage": stage, "tutorial": tutorial, "extended": extended,
		"client_index": client_index, "client_states": client_states.duplicate(),
		"reputation": reputation, "declined": _declined, "history": history.duplicate(true),
		"order": order.duplicate(true), "receipt": receipt.duplicate(true),
		"inventory": inventory.to_dict(), "ledger": ledger.to_dict(), "extra": extra.duplicate(true),
	}


func from_dict(data: Dictionary) -> void:
	extended = data.get("extended", false)
	minutes = data.minutes
	stage = data.stage
	tutorial = data.tutorial
	client_index = data.client_index
	client_states = data.client_states.duplicate()
	reputation = data.reputation
	_declined = data.declined
	history = data.history.duplicate(true)
	order = data.order.duplicate(true)
	wheels = order.get("wheels", [Step.INSTALLED, Step.INSTALLED])
	receipt = data.receipt.duplicate(true)
	inventory.from_dict(data.inventory)
	ledger.from_dict(data.ledger)
	extra = data.extra.duplicate(true)


func has_save() -> bool:
	return _storage.exists()


func save() -> Dictionary:
	return _storage.save(to_dict())


func load_save() -> Dictionary:
	var result: Dictionary = _storage.load_game()
	if result.ok:
		from_dict(result.data)
		result.erase("data")
	return result
