extends RefCounted

const WorkOrder := preload("res://src/domain/work_order.gd")
const OPENING_TIME := 8 * 60 + 30

const TROLLEY := {"goal":"Recolhe o carro elevatório.", "result":"Carro elevatório preparado.", "minutes":3}
const REMOVE := {"goal":"Desmonta o pneu na máquina de pesados.", "result":"Pneu removido da jante.", "minutes":10}
const FIT := {"goal":"Monta o pneu na máquina de pesados.", "result":"Pneu montado e cheio.", "minutes":12, "consume":true}
const REINSTALL := {"goal":"Reinstala a roda com o carro elevatório.", "result":"Roda reinstalada.", "minutes":8}
const TASKS := {
	"alignment": [
		{"goal":"Alinha a direção na consola.", "result":"Direção alinhada.", "minutes":35},
	],
	"puncture": [
		{"goal":"Retira a roda traseira esquerda.", "result":"Roda retirada.", "minutes":3},
		{"goal":"Repara o furo na bancada.", "result":"Furo reparado e testado.", "minutes":15, "consume":true},
		{"goal":"Equilibra a roda reparada.", "result":"Roda equilibrada.", "minutes":3},
		{"goal":"Reinstala a roda traseira esquerda.", "result":"Roda reinstalada.", "minutes":4},
	],
	"truck": [
		TROLLEY,
		{"goal":"Retira a roda dianteira direita.", "result":"Roda no carro elevatório.", "minutes":8},
		REMOVE, FIT, REINSTALL,
	],
	"tractor": [
		TROLLEY,
		{"goal":"Retira a roda traseira direita.", "result":"Roda no carro elevatório.", "minutes":12},
		REMOVE, FIT, REINSTALL,
	],
	"headlights": [
		{"goal":"Ajusta os médios no focador de faróis.", "result":"Faróis focados.", "minutes":15},
	],
}


static func quote(job: Dictionary, sku: String, product: Dictionary, mounting: int, available: int) -> Dictionary:
	var offer: Dictionary
	if job.job == "tyres":
		offer = WorkOrder.quote(sku, product, mounting, available)
	else:
		var qty := int(not sku.is_empty())
		var price: int = product.get("unit_price", 0)
		offer = {
			"sku": sku, "name": job.title, "size": job.size,
			"qty": qty, "unit_price": price, "mounting": job.labour,
			"total": qty * price + job.labour, "cost": product.get("unit_cost_cents", 0),
			"available": available, "service_step": 0,
		}
	offer.job = job.job
	offer.product = product.get("name", "")
	offer.cai = job.cai
	var list_price: int = offer.total
	# CAI discount on each line. Keep cents integral and round half up.
	if job.cai:
		@warning_ignore("integer_division")
		offer.unit_price = (offer.unit_price * 70 + 50) / 100
		@warning_ignore("integer_division")
		offer.mounting = (offer.mounting * 75 + 50) / 100
		offer.total = offer.qty * offer.unit_price + offer.mounting
	offer.discount = list_price - offer.total
	return offer
