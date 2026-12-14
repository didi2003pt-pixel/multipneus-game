extends SceneTree

const Game = preload("res://src/domain/game.gd")
const Inventory = preload("res://src/domain/inventory.gd")
const Economy = preload("res://src/domain/economy.gd")

var checked: int = 0
var failures: int = 0
var prefix: String


func _initialize() -> void:
	# The test runner must never overwrite a player's save.
	prefix = "user://test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var tests: Array[Callable] = [
		_reservations, _delivery, _stock_properties, _ledger, _money, _catalog,
		_first_order, _inspection, _tight_budget, _special_delivery, _direct_alternative,
		_turn_away, _round_trip, _bad_save, _backup, _repeat_save,
	]
	for test: Callable in tests:
		var before: int = failures
		if test.call() != true:
			_check(false, "%s did not complete" % test.get_method())
		print("PASS " if failures == before else "FAIL ", test.get_method())
	_cleanup()
	print("%d checks, %d failures across %d tests" % [checked, failures, tests.size()])
	quit(1 if failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	checked += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", label)


func _cleanup() -> void:
	for suffix: String in [".json", ".bak", ".tmp"]:
		if FileAccess.file_exists(prefix + suffix):
			DirAccess.remove_absolute(prefix + suffix)


func _write(text: String) -> void:
	var file := FileAccess.open(prefix + ".json", FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _inventory() -> Inventory:
	return Inventory.new({"A": {"on_hand": 2, "unit_cost_cents": 1300, "max_capacity": 6}})


func _reservations() -> bool:
	var stock := _inventory()
	_check(not stock.reserve("X", "A", 3).ok, "reserve too much")
	_check(stock.available("A") == 2, "failed reservation is atomic")
	_check(stock.reserve("X", "A", 2).ok, "reserve all")
	_check(stock.reserve("X", "A", 2).ok and stock.available("A") == 0, "reserve retry")
	_check(not stock.reserve("X", "A", 1).ok, "conflicting retry")
	_check(not stock.reserve("Y", "A", 2).ok, "double booking")
	_check(not stock.consume("Y", "A", 1).ok, "consume another order's stock")
	_check(stock.consume("X", "A", 1).ok, "consume reserved tyre")
	_check(stock.reserve("X", "A", 2).ok and stock.items.A.reserved == 1, "retry after mounting")
	_check(not stock.consume("X", "A", 2).ok, "consume more than reserved")
	_check(stock.release("X").ok and stock.available("A") == 1, "release remaining")
	_check(stock.reserve("Y", "A", 1).ok, "reserve after release")
	return true


func _delivery() -> bool:
	var stock := _inventory()
	_check(stock.receive("A", 4, 1400).ok, "receive up to capacity")
	_check(stock.items.A.unit_cost_cents == 1400, "updated price")
	var expected: Dictionary = stock.to_dict()
	_check(not stock.receive("A", 1, 2000).ok and expected == stock.to_dict(), "capacity")
	_check(not stock.receive("A", -1, 500).ok, "negative delivery")
	_check(not stock.receive("B", 1, 500).ok, "unknown SKU")
	_check(not stock.reserve("", "A", 1).ok, "unknown order")
	return true


func _stock_properties() -> bool:
	var stock := _inventory()
	var rng := RandomNumberGenerator.new()
	rng.seed = 27042026
	var received: int = 2
	for index: int in 500:
		var id: String = str(rng.randi_range(1, 4))
		var qty: int = rng.randi_range(1, 3)
		match rng.randi_range(0, 3):
			0:
				stock.reserve(id, "A", qty)
			1:
				stock.release(id)
			2:
				stock.consume(id, "A", qty)
			3:
				if stock.receive("A", qty, 1400).ok:
					received += qty
		var item: Dictionary = stock.items.A
		var reserved: int = 0
		for lines: Dictionary in stock.to_dict().reservations.values():
			reserved += lines.A.remaining
		_check(item.reserved == reserved and reserved >= 0 and item.on_hand >= reserved
			and item.on_hand <= item.max_capacity and stock.available("A") == item.on_hand - reserved
			and item.on_hand + item.consumed_total == received, "stock invariant at %d" % index)
	return true


func _ledger() -> bool:
	var ledger := Economy.new()
	_check(ledger.pay("X", 15800, 540).ok, "payment")
	_check(ledger.post(Economy.TYRE, -9000, "X", "cost:X", 541).ok, "expense")
	_check(not ledger.pay("X", 15800, 542).ok, "duplicate payment")
	_check(not ledger.post(Economy.PAYMENT, 15800, "X", "other", 543).ok, "fake payment key")
	var copy: Dictionary = ledger.to_dict()
	copy.entries[0].valor_cents = 0
	_check(ledger.balance() == 6800, "ledger read is isolated")
	return true


func _money() -> bool:
	_check(Economy.format_eur(0) == "0,00 €", "zero")
	_check(Economy.format_eur(1) == "0,01 €", "one cent")
	_check(Economy.format_eur(250000) == "2 500,00 €", "thousands")
	_check(Economy.format_eur(-1) == "-0,01 €", "negative cent")
	_check(Economy.format_eur(-125012390) == "-1 250 123,90 €", "negative millions")
	return true


func _catalog() -> bool:
	var game := Game.new()
	_check(game.client().vehicle == "Ribatejo Compact" and game.quotes().size() == 3, "catalogue")
	for quote: Dictionary in game.quotes():
		_check(quote.unit_price is int and quote.total == 2 * quote.unit_price + quote.mounting,
			"quote in cents")
		_check(quote.total <= game.client().budget and quote.size == game.client().size, "first customer")
	_check(game.clock() == "09:35" and game.balance() == 250000, "start of the day")
	return true


func _first_order() -> bool:
	var game := Game.new()
	_check(not game.advance(0, 0).ok and not game.pay().ok, "service without order")
	_check(game.talk().ok and game.stage == "quote", "reception")
	_check(not game.propose("LT16").ok, "incompatible tyre")
	_check(game.propose("LT15").ok and game.order.id == "0001", "first order")
	var item: Dictionary = game.inventory.items.LT15
	_check(item.on_hand == 4 and item.reserved == 2, "reservation at approval")
	_check(not game.propose("SE15").ok, "second acceptance")
	_check(game.advance(1, 0).ok and game.active_wheel() == 1, "right wheel first")
	_check(not game.advance(1, 0).ok and not game.advance(0, 0).ok, "repeated or occupied")
	_check(not game.advance(1, 3).ok and not game.advance(2, 0).ok, "wrong machine and wheel")
	_check(game.advance(1, 1).ok and item.on_hand == 4, "stock intact before fitting")
	_check(game.advance(1, 2).ok and item.on_hand == 3 and item.reserved == 1, "one fitted")
	_check(game.advance(1, 3).ok and game.advance(1, 4).ok, "balanced and installed")
	_check(not game.pay().ok, "one wheel insufficient")
	for step: int in 5:
		_check(game.advance(0, step).ok, "second wheel")
	_check(game.stage == "ready" and item.reserved == 0 and item.on_hand == 2, "quality check")
	_check(game.pay().ok and game.receipt.profit == 6800, "receipt")
	_check(not game.pay().ok and game.balance() == 256800, "payment only once")
	_check(game.tutorial == 13 and game.next_client().ok and not game.next_client().ok, "tutorial")
	return true


func _work_on_pair(game: Game) -> bool:
	for wheel: int in [0, 1]:
		for step: int in 5:
			if not game.advance(wheel, step).ok:
				return false
	return game.stage == "ready"


func _inspection() -> bool:
	var game := Game.new()
	_check(game.talk().ok and game.propose("MG15").ok and _work_on_pair(game), "order ready")
	game.order.balanced[0] = false
	_check(not game.pay().ok, "unbalanced wheel")
	game.order.balanced[0] = true
	game.order.tyres[1] = "SE15"
	_check(not game.pay().ok, "wrong tyre")
	game.order.tyres[1] = "MG15"
	game.inventory.release(game.order.id)
	_check(not game.pay().ok, "consumption mismatch")
	return true


func _serve_first(game: Game) -> bool:
	return game.talk().ok and game.propose("SE15").ok and _work_on_pair(game) and game.pay().ok and game.next_client().ok


func _tight_budget() -> bool:
	var game := Game.new()
	_check(_serve_first(game) and game.talk().ok, "second customer")
	var before: int = game.reputation
	_check(game.propose("MG15").error_code == "OVER_BUDGET", "premium refusal")
	_check(not game.propose("LT15").ok and game.reputation == before - 2, "single penalty")
	_check(game.stage == "quote" and game.propose("SE15").ok, "retry")
	_check(game.order.mounting == 1500 and game.order.total == 11900, "revised offer")
	_check(_work_on_pair(game) and game.pay().ok and game.inventory.available("SE15") == 0, "paid")
	_check(game.summary().satisfied == 1, "over-budget proposal costs satisfaction")
	return true


func _at_computer(game: Game) -> bool:
	return (_serve_first(game) and game.talk().ok and game.propose("SE15").ok
		and _work_on_pair(game) and game.pay().ok and game.next_client().ok
		and game.talk().ok and game.stage == "computer")


func _special_delivery() -> bool:
	var game := Game.new()
	_check(_at_computer(game) and game.quotes()[0].available == 0, "out of stock")
	var before: int = game.balance()
	var cost: int = game.quotes()[0].cost
	var rep: int = game.reputation
	_check(game.decide("buy").ok and not game.decide("buy").ok, "one delivery")
	_check(game.reputation == rep - 2 and game.clock() == "12:00", "wait for supplier")
	_check(game.balance() == before - cost and game.inventory.items.MG16.reserved == 2, "charge")
	_check(_work_on_pair(game) and game.balance() == before - cost, "no double charge")
	_check(game.pay().ok and game.next_client().ok and game.stage == "day_end", "end day")
	var totals: Dictionary = game.summary()
	_check(totals.services == 3 and totals.satisfied == 2 and totals.profit == game.balance() - 250000, "wait costs satisfaction")
	return true


func _direct_alternative() -> bool:
	var game := Game.new()
	_check(_at_computer(game) and game.decide("alternative").ok, "alternative")
	_check(game.order.sku == "LT16" and game.order.size == game.client().size, "compatible")
	_check(_work_on_pair(game) and game.pay().ok and game.next_client().ok, "complete alternative")
	_check(game.summary().services == 3 and game.inventory.items.LT16.consumed_total == 2, "three services")
	_check(game.summary().satisfied == 3, "all customers satisfied")
	return true


func _turn_away() -> bool:
	var game := Game.new()
	_check(_at_computer(game), "third customer")
	var before: int = game.reputation
	_check(game.decide("refuse").ok and game.stage == "day_end" and game.reputation == before - 4, "refuse")
	_check(not game.pay().ok and game.summary().services == 2, "no phantom payment")
	return true


func _round_trip() -> bool:
	_cleanup()
	var game := Game.new(prefix)
	_check(not game.has_save() and game.load_save().error_code == "MISSING", "missing save")
	_check(_at_computer(game) and game.decide("buy").ok, "save setup")
	for step: int in 3:
		_check(game.advance(0, step).ok, "mount")
	game.extra = {"position": [1.341242233, 2, -3.412389324], "rotation": 1.57}
	_check(game.save().ok, "save")
	var restored := Game.new(prefix)
	_check(restored.load_save().ok and restored.to_dict() == game.to_dict(), "round trip")
	_check(restored.order.total is int and restored.ledger.to_dict().entries[0].valor_cents is int, "integers")
	_check(restored.advance(0, 3).ok and restored.advance(0, 4).ok, "resume first wheel")
	for step: int in 5:
		_check(restored.advance(1, step).ok, "resume second wheel")
	_check(restored.pay().ok and restored.save().ok, "payment after restore")
	_check(game.load_save().ok and not game.pay().ok and game.next_client().ok, "resumed receipt")
	_check(game.save().ok and restored.load_save().ok and restored.stage == "day_end", "resumed end")
	return true


func _bad_save() -> bool:
	_cleanup()
	var game := Game.new(prefix)
	_check(game.save().ok, "save for corruption")
	var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(prefix + ".json"))
	document.schema_version = 999
	_write(JSON.stringify(document))
	_check(game.load_save().error_code == "CORRUPT", "unknown version")
	document.schema_version = 1
	document.data.stage = "day_end"
	_write(JSON.stringify(document))
	_check(game.load_save().error_code == "CORRUPT" and game.stage == "reception", "tampered payload")
	for text: String in ["{", "null", "[]", "123", "{}", '{"schema_version":"1","data":false}']:
		_write(text)
		_check(game.load_save().error_code == "CORRUPT", "malformed save")
	return true


func _backup() -> bool:
	_cleanup()
	var game := Game.new(prefix)
	_check(game.save().ok and game.talk().ok and game.save().ok, "create backup")
	_write("truncated")
	_check(game.load_save().ok and game.stage == "reception", "backup recovery")
	_check(game.talk().ok and game.save().ok, "save after recovery")
	_write("truncated again")
	_check(game.load_save().ok and game.stage == "reception", "preserve valid backup")
	return true


func _repeat_save() -> bool:
	_cleanup()
	var game := Game.new(prefix)
	game.extra = {"position": [-7.062901338753198, -2.880217074323345, 9.812280434042293]}
	_check(game.save().ok and game.talk().ok and game.save().ok, "initial saves")
	_check(game.propose("SE15").ok and game.save().ok, "replace backup")
	_write("broken")
	_check(game.load_save().ok and game.stage == "quote", "recover most recent backup")
	_check(is_equal_approx(game.extra.position[2], 9.812280434042293), "decimal coordinates")
	return true
