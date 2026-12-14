extends RefCounted

const Result = preload("res://src/domain/result.gd")
const PAYMENT = "RECEITA_SERVICO"
const TYRE = "CUSTO_PNEU"
const MATERIAL = "CUSTO_MATERIAL"
const PURCHASE = "COMPRA_STOCK"
const ADJUSTMENT = "AJUSTE"

var _entries: Array = []


func balance() -> int:
	var total: int = 0
	for entry: Dictionary in _entries:
		total += entry.valor_cents
	return total


func contains(key: String) -> bool:
	for entry: Dictionary in _entries:
		if entry.idempotency_key == key:
			return true
	return false


func pay(order_id: String, cents: int, minutes: int) -> Dictionary:
	return post(PAYMENT, cents, order_id, "payment:" + order_id, minutes)


func post(kind: String, cents: int, order_id: String, key: String, minutes: int) -> Dictionary:
	if contains(key):
		return Result.failure("DUPLICATE", "Este movimento já foi registado.")
	if kind == PAYMENT and (order_id.is_empty() or cents <= 0 or key != "payment:" + order_id):
		return Result.failure("INVALID_PAYMENT", "Verifica o valor e a ordem de trabalho.")
	if kind in [TYRE, MATERIAL, PURCHASE] and cents >= 0:
		return Result.failure("INVALID_COST", "O custo tem de ser uma despesa.")
	if kind not in [PAYMENT, TYRE, MATERIAL, PURCHASE, ADJUSTMENT] or key.is_empty():
		return Result.failure("INVALID_ENTRY", "Movimento inválido.")
	_entries.append({
		"id": _entries.size() + 1,
		"timestamp_jogo": minutes,
		"tipo": kind,
		"valor_cents": cents,
		"order_id": order_id,
		"idempotency_key": key,
	})
	return Result.success()


static func format_eur(cents: int) -> String:
	# Use decimal digits directly so large euro amounts never pass through a float.
	var digits: String = str(cents).trim_prefix("-").pad_zeros(3)
	var euros: String = digits.left(-2)
	var group_start: int = euros.length() - 3
	while group_start > 0:
		euros = euros.insert(group_start, " ")
		group_start -= 3
	return ("-" if cents < 0 else "") + euros + "," + digits.right(2) + " €"


func to_dict() -> Dictionary:
	return {"entries": _entries.duplicate(true)}


func from_dict(data: Dictionary) -> void:
	_entries = data.entries.duplicate(true)
