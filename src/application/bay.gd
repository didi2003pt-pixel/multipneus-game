extends Node

const Car := preload("res://src/vehicles/car.gd")
const Fleet := preload("res://src/vehicles/fleet.gd")
const Customer := preload("res://src/characters/customer.gd")
const Station := preload("res://src/interaction/interactable.gd")
const Game := preload("res://src/domain/game.gd")
const Trolley := preload("res://src/workshop/trolley.gd")
const Parts := preload("res://src/workshop/geometry.gd")
const PAINT := [Color("158b8d"),Color("3265a5"),Color("c78430"),Color("c73e29"),Color("397849"),Color("9fb5c8")]
const REAR := ["left","right"]
const COUNTER := Vector3(-4.65,0,3.55)
const EMPLOYEE := Vector3(-4.4,0,1.2)
const HEAVY := ["truck","tractor"]
const HEAVY_CENTER := Vector3(11,0,0)
const BOUNDS := {
	"compact":Vector3(1.95,1.5,4.14), "suv":Vector3(2.07,1.79,4.6),
	"jeep":Vector3(2.08,2.1,4.6), "truck":Vector3(2.62,3.5,7.5),
	"tractor":Vector3(2.48,3.1,4.7)
}
const NAMES := {
	"desk":"ao balcão", "computer":"ao computador",
	"left":"à roda esquerda", "right":"à roda direita",
	"changer":"à desmontadora", "balancer":"à equilibradora",
	"alignment":"ao alinhador", "headlights":"ao regloscópio", "repair":"à bancada",
	"trolley":"ao carro elevatório", "heavy_wheel":"à roda do pesado", "hydraulic":"à máquina de pesados"
}
const HEAVY_ROUTE := ["trolley","heavy_wheel","hydraulic","hydraulic","heavy_wheel"]
const REPAIR_ROUTE := ["left","repair","balancer","left"]

var car: Node3D
var person := Customer.new()
var stations: Dictionary = {}
var on_changer := Car.make_wheel(false)
var carried := Car.make_wheel(false)
var walking: Tween
var _transfer: Tween
var _vehicles: Node3D
var _workshop: Node3D
var _player: CharacterBody3D
var _models := {}
var _identities := {}
var _trolley := Trolley.new()
var _jack := Parts.new()
var _large_wheel: Node3D
var _vehicle_kind := ""

func build(root: Node) -> void:
	_vehicles = root.get_node("Vehicles")
	_workshop = root.get_node("Workshop")
	_player = root.get_node("Player")
	root.get_node("NPCs").add_child(person)
	person.position = COUNTER
	person.rotation.y = PI
	_workshop.add_child(on_changer)
	on_changer.position = Vector3(5.64,1.04,-0.85)
	on_changer.rotation.z = PI / 2
	_workshop.add_child(_trolley)
	_workshop.add_child(_jack)
	_jack.begin(false)
	_jack.box(Vector3(0,0.07,0),Vector3(0.7,0.14,0.42),Parts.IRON)
	_jack.drum(Vector3(0,0.17,0),0.14,0.23,Parts.ORANGE)
	_jack.drum(Vector3(0,0.32,0),0.086,0.19,Parts.STEEL,Vector3.ZERO,Parts.Finish.STEEL)
	_jack.box(Vector3(0,0.43,0),Vector3(0.4,0.09,0.25),Parts.BLACK)
	_jack.bake()
	_player.camera.add_child(carried)
	carried.position = Vector3(0.06,-0.56,-0.58)
	carried.rotation.y = -1.02
	for mesh: MeshInstance3D in carried.get_children():
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var locations := [
		Station.new("desk",Vector3(-4.65,1.48,3.55),EMPLOYEE,"Falar com cliente"),
		Station.new("computer",Vector3(-5.95,1.35,2.4),Vector3(-5.6,0,1.2),"Consultar stock"),
		Station.new("left",Vector3(-0.88,0.58,1.275),Vector3(-2.4,0,1.6),"Retirar roda"),
		Station.new("right",Vector3(0.88,0.58,1.275),Vector3(2.4,0,1.6),"Retirar roda"),
		Station.new("changer",on_changer.position,Vector3(4,0,-0.8),"Desmontar pneu"),
		Station.new("balancer",Vector3(5.13,0.91,1.45),Vector3(3.6,0,1.6),"Equilibrar roda"),
		Station.new("alignment",Vector3(-3.76,1.52,-1.7),Vector3(-2.4,0,-1.6),"Alinhar direção"),
		Station.new("headlights",Vector3(-1.6,1,-3.15),Vector3(0,0,-3.2),"Focar faróis"),
		Station.new("repair",Vector3(1,1.27,-4.94),Vector3(1.2,0,-3.6),"Reparar furo"),
		Station.new("trolley",Vector3(15.8,0.85,2.3),Vector3(14,0,2.4),"Recolher carro elevatório"),
		Station.new("heavy_wheel",Vector3(12,1,1.22),Vector3(14,0,1.2),"Retirar roda"),
		Station.new("hydraulic",Vector3(15.8,1.02,-1.4),Vector3(14,0,-1.6),"Desmontar pneu")
	]
	for station: Station in locations:
		stations[station.id] = station
		root.get_node("InteractionSystem").add_child(station)

func _vehicle(kind: String, paint: Color, plate: String) -> Node3D:
	var slot := "heavy" if kind in HEAVY else "light"
	var identity := [kind,paint,plate]
	if _identities.get(slot) == identity:
		return _models[slot]
	if _models.has(slot):
		var old: Node3D = _models[slot]
		_vehicles.remove_child(old)
		old.queue_free()
	var model := Fleet.create(kind,paint,plate)
	model.position = HEAVY_CENTER if slot == "heavy" else Vector3.UP*0.25
	_vehicles.add_child(model)
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = BOUNDS[kind]
	collision.shape = box
	collision.position.y = box.size.y/2
	body.add_child(collision)
	model.add_child(body)
	_models[slot] = model
	_identities[slot] = identity
	_player.route.clear()
	return model

func _reset_equipment() -> void:
	if _transfer:
		_transfer.kill()
	on_changer.hide()
	carried.hide()
	_trolley.hide()
	_jack.hide()
	_workshop.set_trolley_taken(false)
	_workshop.set_alignment(false)
	if is_instance_valid(_large_wheel):
		_large_wheel.hide()
	for vehicle: Node3D in _models.values():
		for side in 4:
			vehicle.wheel(side).show()

func preview(kind: String, paint: Color, plate: String) -> void:
	_reset_equipment()
	person.hide()
	_vehicle(kind,paint,plate)

func sync(game: Game) -> void:
	var client := game.client()
	var kind: String = client.get("kind","compact")
	var job: String = client.get("job","tyres")
	_reset_equipment()
	car = _vehicle(kind, PAINT[game.client_index],client.plate)
	if not _models.has("heavy"):
		_vehicle("tractor",PAINT[4],"AG-65-CR")
	if not _models.has("light"):
		_vehicle("compact",PAINT[0],"MP-01-RB")
	person.set_client(game.client_index)
	settle(game)
	_workshop.set_alignment(job == "alignment")
	if kind in HEAVY:
		_heavy_service(kind,game.service_step if game.stage == "work" else 0)
	else:
		_light_service(game,kind,job)
	stations.desk.prompt = {"ready":"Finalizar serviço","quote":"Criar orçamento"}.get(game.stage,"Falar com cliente")
	for station: Station in stations.values():
		station.reason = game.objective()
		if game.stage in ["reception","quote"] and station.id != "desk":
			station.reason = "Primeiro, confirma o orçamento ao balcão."
		if station.id in REAR and game.wheels[REAR.find(station.id)] == 5:
			station.reason = "Esta roda já está pronta."

func _light_service(game: Game,kind: String,job: String) -> void:
	var hubs := Fleet.hubs(kind)
	for i in 2:
		var wheel: Node3D = car.wheel(i)
		var station: Station = stations[REAR[i]]
		station.position = car.position + hubs[i]
		station.focus = station.position
		station.prompt = "Retirar roda"
		if job == "tyres":
			wheel.visible = game.wheels[i] in [0,5]
			Car.set_worn(wheel,game.wheels[i] == 0)
			if game.wheels[i] == 4:
				station.prompt = "Reinstalar roda"
		else:
			Car.set_worn(wheel,false)
	if job == "puncture":
		car.wheel(0).visible = game.service_step in [0,4]
		carried.visible = not car.wheel(0).visible
		Car.set_worn(carried,false)
		if game.service_step == 3:
			stations.left.prompt = "Reinstalar roda"
	elif job == "tyres":
		on_changer.visible = game.wheels.has(2)
		on_changer.get_node("Tire").visible = false
		carried.visible = game.wheels.has(1) or game.wheels.has(3) or game.wheels.has(4)
		Car.set_worn(carried,game.wheels.has(1))
		stations.changer.prompt = "Montar pneu" if game.wheels.has(2) else "Desmontar pneu"

func _heavy_service(kind: String,step: int) -> void:
	var is_truck := kind == "truck"
	var index := 3 if is_truck else 1
	var hub: Vector3 = HEAVY_CENTER + Fleet.hubs(kind)[index]
	var station: Station = stations.heavy_wheel
	station.position = hub
	station.focus = hub
	station.approach = Vector3(14,0,hub.z)
	station.prompt = "Reinstalar roda" if step == 4 else "Retirar roda"
	stations.hydraulic.prompt = "Montar pneu" if step == 3 else "Desmontar pneu"
	if step == 0:
		return
	_workshop.set_trolley_taken(true)
	_player.route.clear()
	_jack.show()
	_jack.position = Vector3(11.62,0,hub.z)
	_jack.scale.y = hub.y / 0.48
	_trolley.show()
	_trolley.position = _trolley_stop(step)
	car.wheel(index).visible = step == 1
	if step == 1:
		return
	if _vehicle_kind != kind:
		if is_instance_valid(_large_wheel):
			_large_wheel.queue_free()
		_vehicle_kind = kind
		_large_wheel = Fleet.make_heavy_wheel(kind,false)
		_workshop.add_child(_large_wheel)
	_large_wheel.show()
	_large_wheel.get_node("Tire").visible = step != 3
	if step == 3:
		_large_wheel.position = stations.hydraulic.position
		_large_wheel.rotation.y = PI
	else:
		_large_wheel.rotation.y = 0
		var radius := 0.515 if is_truck else 0.85
		var center_height := 0.238 + sqrt(pow(radius + 0.068,2) - pow(0.346,2))
		_large_wheel.position = _trolley.position + Vector3.UP * center_height

func _trolley_stop(step: int) -> Vector3:
	# Leave the handle on the operator's side of the service lane.
	if step in [2,3]:
		return Vector3(13.02,0,stations.hydraulic.position.z)
	return Vector3(12.76,0,stations.heavy_wheel.position.z)

func transfer_wheel(step: int) -> void:
	# sync() always restores the destination, including on a mid-service load.
	# Only animate an actual transfer between the axle and the machine.
	if step not in [2,4] or not _trolley.visible:
		return
	var offset := _trolley_stop(step-1) - _trolley.position
	_transfer = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for part: Node3D in [_trolley,_large_wheel]:
		_transfer.tween_property(part,"position",part.position,1.35).from(part.position + offset)

func goals(game: Game) -> Array:
	if game.stage == "computer":
		return ["computer"]
	if game.stage != "work":
		return ["desk"]
	match game.client().get("job","tyres"):
		"alignment": return ["alignment"]
		"headlights": return ["headlights"]
		"puncture": return [REPAIR_ROUTE[game.service_step]]
		"truck","tractor": return [HEAVY_ROUTE[game.service_step]]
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
	var points := [Vector3(-2.8,0,6.45),Vector3(-2.8,0,3.55),COUNTER]
	if not entering:
		points.reverse()
	person.position = points[0]
	person.rotation.y = PI if entering else PI / 2
	person.visible = true
	walking = create_tween()
	walking.tween_property(person,"position",points[1],1.45 if entering else 0.95)
	walking.tween_property(person,"rotation:y",PI * 1.5 if entering else 0.0,0.2)
	walking.tween_property(person,"position",points[2],0.95 if entering else 1.45)
	if entering:
		walking.tween_property(person,"rotation:y",PI,0.15)
	else:
		walking.tween_callback(person.hide)

func settle(game: Game) -> void:
	if walking:
		walking.kill()
	person.visible = game.stage not in ["receipt","day_end","board"]
	person.position = COUNTER
	person.rotation.y = PI
