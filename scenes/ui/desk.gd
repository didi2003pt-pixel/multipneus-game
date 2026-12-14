extends Control

const Kit := preload("res://scenes/ui/components/kit.gd")
const Brand := preload("res://src/config/brand.gd")
const Game := preload("res://src/domain/game.gd")
const STEPS := ["Retirar a roda","Desmontar o pneu","Montar o pneu novo","Equilibrar","Reinstalar a roda"]
const SIDES := ["Esquerda", "Direita"]

signal requested(action: String, value: String)
var game: Game
var selected := ""
var options: Dictionary = {}
var submit: Button

func _init(session: Game) -> void:
	game = session

func _ready() -> void:
	Kit.full(self)

func send(id: String, value: String = "") -> Callable:
	return requested.emit.bind(id,value)

func _client_line(parent: Node) -> void:
	var strip := Kit.row(parent)
	var client := game.client()
	Kit.symbol(strip,"person",Kit.ACCENT)
	Kit.label(strip,client.name,26,Kit.LIGHT,Brand.BOLD)
	Kit.space(strip)
	Kit.label(strip,client.vehicle,23,Kit.MUTED)
	Kit.label(strip,client.plate,23,Kit.LIGHT,Brand.BOLD)

func reception() -> void:
	game.mark_tutorial(2)
	var panel := Kit.dialog(self,"RECEÇÃO",825)
	_client_line(panel)
	var client := game.client()
	var message := Kit.label(Kit.card(panel),"“%s”" % client.request,26)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if client.get("job","tyres") == "headlights":
		Kit.stat(panel,"Serviço",client.title)
	else:
		Kit.stat(panel,"Pneus atuais",client.current)
		Kit.stat(panel,"Medida",client.size)
	Kit.stat(panel,"Orçamento disponível",game.money(client.budget),Kit.SUCCESS)
	var actions := Kit.row(panel)
	Kit.button(actions,"Voltar",send("close"),false,"back",175)
	Kit.grow(Kit.button(actions,"Criar orçamento",send("talk"),true,"notes"))

func quotes(error: String = "") -> void:
	if game.client().get("job","tyres") != "tyres":
		_service_quote()
		return
	game.mark_tutorial(4)
	var panel := Kit.dialog(self,"ORÇAMENTO",1120)
	var info := Kit.row(panel)
	Kit.label(info,game.client().name + "   /   Eixo traseiro",24)
	Kit.space(info)
	Kit.label(info,"Limite  " + game.money(game.client().budget),24,Kit.SUCCESS,Brand.BOLD)
	if game.client().get("cai",false):
		Kit.label(panel,"Cartão CAI    ·    Preços com 30% de desconto nos pneus e 25% na montagem",20,Kit.SUCCESS)
	var products := Kit.row(panel)
	for item: Dictionary in game.quotes():
		var sku: String = item.sku
		var frame := Kit.card(products,Kit.SURFACE,20)
		Kit.grow(frame)
		frame.size_flags_stretch_ratio = 1
		var list := Kit.column(frame,8)
		var tier_color: Color = {"ECONÓMICO":Kit.SUCCESS,"INTERMÉDIO":Color("85c2ff"),"PREMIUM":Color("ffd083")}[item.segment]
		Kit.label(list,item.segment,19,tier_color,Brand.BOLD)
		Kit.heading(list,item.name.to_upper(),36)
		Kit.label(list,"%s    ·    %d em stock" % [item.size,item.available],20,Kit.MUTED)
		Kit.line(list)
		Kit.label(list,"%d × %s" % [item.qty,game.money(item.unit_price)],23)
		Kit.label(list,"Montagem   " + game.money(item.mounting),21,Kit.MUTED)
		Kit.label(list,game.money(item.total),31,Kit.LIGHT,Brand.BOLD)
		var pick := Kit.button(list,"Escolher",_select.bind(sku),false,"",0,56)
		options[sku] = [frame,pick]
	if not error.is_empty():
		Kit.label(panel,error,22,Color("ffb375"))
	var actions := Kit.row(panel)
	Kit.button(actions,"Voltar",send("close"),false,"back",180)
	submit = Kit.button(actions,"Apresentar orçamento",func() -> void: requested.emit("propose",selected),true,"arrow")
	Kit.grow(submit)
	submit.disabled = true

func _service_quote() -> void:
	var client := game.client()
	var panel := Kit.dialog(self,"ORÇAMENTO",875)
	_client_line(panel)
	var ticket := Kit.column(Kit.card(panel))
	Kit.heading(ticket,client.title.to_upper(),35)
	if client.qty > 0:
		var price := game.money(client.unit_price) if client.unit_price else "Incluído"
		Kit.stat(ticket,client.product,price)
		Kit.stat(ticket,"Disponível em armazém","%d un." % client.available)
	Kit.stat(ticket,"Mão de obra",game.money(client.mounting))
	if client.cai:
		Kit.label(ticket,"Cartão CAI   ·   Desconto de 25% já aplicado",21,Kit.SUCCESS)
		Kit.stat(ticket,"Poupança",game.money(client.discount),Kit.SUCCESS)
	Kit.stat(panel,"Orçamento disponível",game.money(client.budget))
	Kit.stat(panel,"Total a cobrar",game.money(client.total),Kit.ACCENT)
	var actions := Kit.row(panel)
	Kit.button(actions,"Voltar",send("close"),false,"back",175)
	Kit.grow(Kit.button(actions,"Apresentar orçamento",send("propose","service"),true,"arrow"))

func _select(sku: String) -> void:
	game.mark_tutorial(5)
	selected = sku
	for id: String in options:
		var frame: PanelContainer = options[id][0]
		var button: Button = options[id][1]
		button.text = "Selecionado" if id == selected else "Escolher"
		var style := Kit.box(Color("35271f") if id == selected else Kit.SURFACE,9,Kit.ACCENT if id == selected else Color("ffffff18"),20,20)
		style.set_border_width_all(3 if id == selected else 1)
		frame.add_theme_stylebox_override("panel",style)
	submit.disabled = false

func computer() -> void:
	var panel := Kit.dialog(self,"STOCK INSUFICIENTE",970)
	_client_line(panel)
	var pair := game.quotes()
	var wanted: Dictionary = pair[0]
	var other: Dictionary = pair[1]
	Kit.label(panel,"%s  ·  %s  ·  %d disponíveis" % [wanted.name,wanted.size,wanted.available],24,Color("ffa268"))
	var buy := Kit.column(Kit.card(panel),7)
	Kit.label(buy,"Compra de 2 pneus por %s    ·    Cliente paga %s" % [game.money(wanted.cost),game.money(wanted.total)],23)
	Kit.label(buy,"Entrega ao meio-dia. A espera custa 2 pontos de reputação.",21,Kit.MUTED)
	Kit.button(buy,"Encomendar " + wanted.name,send("decide","buy"),true,"arrow")
	var alternative := Kit.column(Kit.card(panel),7)
	Kit.label(alternative,"%s   ·   %d em stock   ·   Cliente paga %s" % [other.size,other.available,game.money(other.total)],23)
	Kit.button(alternative,"Propor " + other.name,send("decide","alternative"),false,"wheel")
	var buttons := Kit.row(panel)
	Kit.button(buttons,"Voltar",send("close"),false,"back",180)
	Kit.grow(Kit.button(buttons,"Recusar serviço  (−4 reputação)",send("decide","refuse")))

func work_order(collect: bool = false) -> void:
	var panel := Kit.dialog(self,"ORDEM DE TRABALHO  #" + game.order.id,890)
	_client_line(panel)
	if game.order.has("service_step"):
		Kit.label(panel,"%s   ·   %s" % [game.order.name,game.money(game.order.total)],25,Kit.MUTED)
		var list := Kit.column(Kit.card(panel),12)
		var steps := game.service_steps()
		for index in steps.size():
			_task(list,steps[index],index < game.service_step,index == game.service_step)
		if game.stage == "ready":
			Kit.label(panel,"Controlo de qualidade concluído.",22,Kit.SUCCESS)
	else:
		_tyre_tasks(panel)
	if collect:
		var buttons := Kit.row(panel)
		Kit.button(buttons,"Voltar",send("close"),false,"back",175)
		Kit.grow(Kit.button(buttons,"Finalizar serviço   ·   " + game.money(game.order.total),send("pay"),true,"check"))
	else:
		Kit.button(panel,"Voltar à oficina",send("close"),true,"back")

func _task(parent: Control, description: String, done: bool, active: bool) -> void:
	var color := Kit.SUCCESS if done else (Kit.ACCENT if active else Kit.MUTED)
	var strip := Kit.row(parent)
	Kit.symbol(strip,"check" if done else ("arrow" if active else "wheel"),color,21)
	Kit.label(strip,description,22,color)

func _tyre_tasks(panel: Control) -> void:
	Kit.label(panel,"2 × %s    ·    %s    ·    %s" % [game.order.name,game.order.size,game.money(game.order.total)],24,Kit.MUTED)
	var columns := Kit.row(panel)
	for i in 2:
		var frame := Kit.card(columns)
		Kit.grow(frame)
		var list := Kit.column(frame,8)
		Kit.label(list,"Traseira " + SIDES[i].to_lower(),24,Kit.LIGHT,Brand.BOLD)
		for index in STEPS.size():
			var done: bool = game.wheels[i] > index
			var active: bool = game.wheels[i] == index and game.active_wheel() in [-1,i]
			_task(list,STEPS[index],done,active)
	if game.stage == "ready":
		Kit.label(panel,"Controlo de qualidade concluído. Duas rodas equilibradas.",22,Kit.SUCCESS)

func results(final: bool) -> void:
	var result := game.summary() if final else game.receipt
	var panel := Kit.dialog(self,"DIA CONCLUÍDO" if final else "PAGAMENTO RECEBIDO",760)
	if final:
		Kit.stat(panel,"Serviços realizados",str(result.services))
		Kit.stat(panel,"Clientes satisfeitos","%d / %d" % [result.satisfied,game.client_states.size()])
	else:
		Kit.label(panel,"#%s    ·    %s    ·    %s" % [game.order.id,game.client().name,game.client().plate],22,Kit.MUTED)
	Kit.stat(panel,"Receita",game.money(result.revenue))
	Kit.stat(panel,"Custo de materiais",game.money(result.cost))
	if not final and game.order.get("discount",0) > 0:
		Kit.stat(panel,"Desconto CAI aplicado",game.money(game.order.discount),Kit.SUCCESS)
	Kit.stat(panel,"Lucro" if final else "Margem",game.money(result.profit),Kit.SUCCESS)
	Kit.stat(panel,"Reputação",str(result.reputation) if final else "+%d" % result.reputation,Kit.ACCENT)
	Kit.line(panel)
	Kit.stat(panel,"Saldo atual",game.money(result.balance))
	var last: bool = game.summary().services == game.client_states.size() if game.extended else game.client_index == 2
	var next := "Agenda da oficina" if game.extended else "Próximo cliente"
	if last:
		next = "Fechar o dia"
	Kit.button(panel,"Continuar" if final else next,send("finish" if final else "next"),true,"arrow")
