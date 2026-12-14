extends Node

const Car := preload("res://src/vehicles/car.gd")
const Customer := preload("res://src/characters/customer.gd")
const Station := preload("res://src/interaction/interactable.gd")
const Game := preload("res://src/domain/game.gd")
const PAINT := [Color("158b8d"),Color("c54532"),Color("3661ae")]
const REAR := ["left","right"]
const COUNTER := Vector3(-4.65,0,1.35)
const NAMES := {
	"desk":"ao balcão", "computer":"ao computador",
	"left":"à roda esquerda", "right":"à roda direita",
	"changer":"à desmontadora", "balancer":"à equilibradora"
}

var car := Car.new()
var person := Customer.new()
var stations: Dictionary = {}
var on_changer := Car.make_wheel(false)
var carried := Car.make_wheel(false)
var previous_client := -1
var walking: Tween

func build(root: Node) -> void:
	root.get_node("Vehicles").add_child(car)
	car.position.y = 0.25
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.95,1.5,4.14)
	collision.shape = box
	collision.position.y = 0.78
	body.add_child(collision)
	car.add_child(body)
	root.get_node("NPCs").add_child(person)
	person.position = COUNTER
	root.get_node("Workshop").add_child(on_changer)
	on_changer.position = Vector3(5.64,1.04,-0.85)
	on_changer.rotation.z = PI / 2
	root.get_node("Player").camera.add_child(carried)
	carried.position = Vector3(0.06,-0.56,-0.58)
	carried.rotation.y = -1.02
	for mesh: MeshInstance3D in carried.get_children():
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var locations := [
		Station.new("desk",Vector3(-4.65,1.44,1.35),Vector3(-4.4,0,3.6),"Falar com cliente"),
		Station.new("computer",Vector3(-5.95,1.35,2.4),Vector3(-5.6,0,3.6),"Consultar stock"),
		Station.new("left",Vector3(-0.88,0.58,1.275),Vector3(-2.4,0,1.6),"Retirar roda"),
		Station.new("right",Vector3(0.88,0.58,1.275),Vector3(2.4,0,1.6),"Retirar roda"),
		Station.new("changer",on_changer.position,Vector3(4,0,-0.8),"Desmontar pneu"),
		Station.new("balancer",Vector3(5.13,0.91,1.45),Vector3(3.6,0,1.6),"Equilibrar roda")
	]
	for station: Station in locations:
		stations[station.id] = station
		root.get_node("InteractionSystem").add_child(station)

func sync(game: Game) -> void:
	if previous_client != game.client_index:
		previous_client = game.client_index
		car.set_appearance(PAINT[previous_client],game.client().plate)
		person.set_client(previous_client)
		person.position = COUNTER
		person.rotation.y = 0
	for i in 2:
		car.wheel(i).visible = game.wheels[i] in [0,5]
		Car.set_worn(car.wheel(i),game.wheels[i] == 0)
		stations[REAR[i]].prompt = "Reinstalar roda" if game.wheels[i] == 4 else "Retirar roda"
	on_changer.visible = game.wheels.has(2)
	on_changer.get_node("Tire").visible = false
	carried.visible = game.wheels.has(1) or game.wheels.has(3) or game.wheels.has(4)
	Car.set_worn(carried,game.wheels.has(1))
	stations.changer.prompt = "Montar pneu" if game.wheels.has(2) else "Desmontar pneu"
	stations.desk.prompt = {"ready":"Finalizar serviço","quote":"Criar orçamento"}.get(game.stage,"Falar com cliente")
	for station: Station in stations.values():
		station.reason = game.objective()
		if game.stage in ["reception","quote"] and station.id != "desk":
			station.reason = "Primeiro, confirma o orçamento ao balcão."
		if station.id in REAR and game.wheels[REAR.find(station.id)] == 5:
			station.reason = "Esta roda já está pronta."

func goals(game: Game) -> Array:
	if game.stage == "computer":
		return ["computer"]
	if game.stage != "work":
		return ["desk"]
	var active := game.active_wheel()
	if active == -1:
		var available := []
		for i in 2:
			if game.wheels[i] == 0:
				available.append(REAR[i])
		return available
	match game.wheels[active]:
		1,2: return ["changer"]
		3: return ["balancer"]
	return [REAR[active]]

func client_walk(entering: bool) -> void:
	if walking:
		walking.kill()
	var points := [Vector3(-2.85,0,4.8),Vector3(-2.85,0,1.35),COUNTER]
	if not entering:
		points.reverse()
	person.position = points[0]
	person.visible = true
	walking = create_tween()
	walking.tween_property(person,"rotation:y",PI if entering else PI / 2,0.15)
	walking.tween_property(person,"position",points[1],1.6 if entering else 0.95)
	walking.tween_property(person,"rotation:y",PI * 1.5 if entering else 0.0,0.2)
	walking.tween_property(person,"position",points[2],0.95 if entering else 1.6)
	if entering:
		walking.tween_property(person,"rotation:y",TAU,0.15)
	else:
		walking.tween_callback(person.hide)

func settle(game: Game) -> void:
	if walking:
		walking.kill()
	person.visible = game.stage not in ["receipt","day_end"]
	person.position = COUNTER
	person.rotation.y = 0

