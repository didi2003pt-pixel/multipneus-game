extends Node3D
## Only the four serviceable wheels move independently. Brakes and the
## inside tyres of the truck's double rear wheels stay with the chassis.

const Car := preload("res://src/vehicles/car.gd")
const Heavy := preload("res://src/vehicles/heavy_wheels.gd")
const BODIES := {
	"suv": preload("res://src/vehicles/suv.gd"),
	"jeep": preload("res://src/vehicles/offroad.gd"),
	"truck": preload("res://src/vehicles/rigid_truck.gd"),
	"tractor": preload("res://src/vehicles/tractor.gd"),
}
const WHEEL_NAMES := ["RearLeft", "RearRight", "FrontLeft", "FrontRight"]

var _wheels: Array[Node3D] = []


func _init(kind: String, paint: Color, plate: String, hubs: Array) -> void:
	name = kind
	var body = BODIES[kind].new()
	body.build(paint,plate)
	add_child(body)
	for i in 4:
		var assembly := Heavy.make(kind) if kind in ["tractor","truck"] else Car.make_wheel()
		assembly.position = hubs[i]
		var side := signf(assembly.position.x)
		if side < 0:
			assembly.rotation.y = PI
		if kind == "tractor":
			assembly.scale = Vector3.ONE * (assembly.position.y/.85)
		elif kind != "truck":
			assembly.scale = Vector3.ONE * (assembly.position.y/.329)
			var brake := Car.Wheels.make_brake()
			brake.transform = assembly.transform
			add_child(brake)
		if kind == "truck" and i < 2:
			var inner := Heavy.make(kind)
			inner.transform = assembly.transform
			inner.position.x -= side*.34
			add_child(inner)
		assembly.name = WHEEL_NAMES[i]
		add_child(assembly)
		_wheels.append(assembly)


func wheel(index: int) -> Node3D:
	return _wheels[index]
