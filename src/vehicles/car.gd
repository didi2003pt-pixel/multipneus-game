extends Node3D
## Ribatejo Compact. Origin between axles at road level, nose along -Z.

const Wheels := preload("res://src/vehicles/wheel_factory.gd")
const Coachwork := preload("res://src/vehicles/coachwork.gd")
const Finish := preload("res://src/vehicles/finish.gdshader")
const HUBS := [
	Vector3(-.797, .329, 1.275), Vector3(.797, .329, 1.275),
	Vector3(-.797, .329, -1.275), Vector3(.797, .329, -1.275),
]

static var _body_meshes: Dictionary = {}
var _wheels: Array[Node3D] = []
var _plates: Array[Label3D] = []
var _paint := ShaderMaterial.new()
var _color := Color("158b8d")
var _registration := "MP-24-RB"


static func make_wheel(bolts: bool = true) -> Node3D:
	return Wheels.make_wheel(bolts)


static func set_worn(target: Node3D, worn: bool) -> void:
	Wheels.set_worn(target, worn)


func wheel(index: int) -> Node3D:
	return _wheels[index]


func set_appearance(paint: Color, plate: String) -> void:
	_color = paint
	_registration = plate
	_paint.set_shader_parameter("tint", paint)
	for label in _plates:
		label.text = plate


func _ready() -> void:
	if _body_meshes.is_empty():
		_body_meshes = Coachwork.new().build()
	_paint.shader = Finish
	for part: String in _body_meshes:
		var surface := MeshInstance3D.new()
		surface.mesh = _body_meshes[part]
		surface.name = part
		add_child(surface)
		if part == "Paint":
			surface.material_override = _paint
		elif part == "Glass":
			var glass := ShaderMaterial.new()
			glass.shader = Finish
			glass.set_shader_parameter("tint", Color("17222e"))
			glass.set_shader_parameter("glass", true)
			surface.material_override = glass
	for i in HUBS.size():
		var wheel_root := make_wheel()
		wheel_root.name = ["RearLeft", "RearRight", "FrontLeft", "FrontRight"][i]
		wheel_root.position = HUBS[i]
		if HUBS[i].x < 0:
			wheel_root.rotation.y = PI
		add_child(wheel_root)
		_wheels.append(wheel_root)
		var brake := Wheels.make_brake()
		brake.transform = wheel_root.transform
		add_child(brake)
	for end in [-1, 1]:
		var label := Label3D.new()
		label.font_size = 82
		label.pixel_size = .001
		label.outline_size = 0
		label.modulate = Color("101620")
		label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		label.position = Vector3(end * .016, .447, end * 2.092)
		label.rotation.y = 0.0 if end == 1 else PI
		add_child(label)
		_plates.append(label)
	set_appearance(_color, _registration)
