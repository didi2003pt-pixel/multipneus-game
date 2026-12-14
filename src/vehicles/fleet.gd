extends RefCounted

const Car := preload("res://src/vehicles/car.gd")
const Heavy := preload("res://src/vehicles/heavy_wheels.gd")
const Model := preload("res://src/vehicles/fleet_model.gd")

# Coordinates of the right-hand hubs. The left pair mirrors them across X.
const AXLES := {
	"suv": [Vector3(.855,.37,1.405), Vector3(.855,.37,-1.405)],
	"jeep": [Vector3(.875,.405,1.35), Vector3(.875,.405,-1.35)],
	"truck": [Vector3(1.075,.515,2.1), Vector3(1.025,.515,-2.36)],
	"tractor": [Vector3(.94,.85,1.22), Vector3(.9,.57,-1.34)]
}


static func hubs(kind: String) -> Array:
	if not AXLES.has(kind):
		return Car.HUBS.duplicate()
	var locations := []
	for axle: Vector3 in AXLES[kind]:
		locations.append(Vector3(-axle.x,axle.y,axle.z))
		locations.append(axle)
	return locations


static func make_heavy_wheel(kind: String, bolts: bool = true) -> Node3D:
	return Heavy.make(kind,bolts)


static func create(kind: String, paint: Color, plate: String) -> Node3D:
	if not AXLES.has(kind):
		var compact := Car.new()
		compact.set_appearance(paint,plate)
		return compact
	return Model.new(kind,paint,plate,hubs(kind))
