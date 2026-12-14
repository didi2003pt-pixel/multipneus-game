extends SubViewportContainer
## Close-up in metres. The wheel's axle points towards +X throughout.
## The changer uses +X as its vertical so the tyre can move off the rim.

const Wheels := preload("res://src/vehicles/wheel_factory.gd")
const Parts := preload("res://src/workshop/geometry.gd")
const ALLOY := Color("#b7c4cc")
const CHROME := Color("#dce9ef")
const BLACK := Color("#141a20")
const GRIP := Color("#303841")
const PAINT := Color("#ff681c")
const GUIDE := Color("#e8b533")
const AXLE := Vector3(0, 0, PI / 2)

var wheel: Node3D
var tire: Node3D
var _camera := Camera3D.new()
var _framing := 0.785
var _scene := Node3D.new()
var _bolts: Array[Node3D] = []
var _gun: Parts
var _socket: Node3D
var _head: Node3D
var _carriage: Node3D
var _jaws: Array[Node3D] = []
var _turntable: Node3D


func build(step: int, paint: Color) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.handle_input_locally = false
	viewport.gui_disable_input = true
	viewport.msaa_3d = Viewport.MSAA_2X
	add_child(viewport)
	viewport.add_child(_scene)
	_scene.add_child(_camera)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.position = Vector3(2.0, 0.19, -0.31)
	_camera.look_at(Vector3.ZERO)
	_setup_light()
	wheel = Wheels.make_wheel(false)
	Wheels.set_worn(wheel, step in [0, 1])
	_scene.add_child(wheel)
	tire = wheel.get_node("Tire")
	match step:
		0, 4:
			_build_axle(paint)
			_build_impact_gun()
			for i in 5:
				_build_bolt(i)
				_bolts[i].visible = step == 0
		1, 2:
			_build_changer()
		3:
			_build_balancer()
	resized.connect(_frame_wheel)
	_frame_wheel()


func _frame_wheel() -> void:
	# Leave room for the entire gauge on tablets and foldables.
	_camera.size = _framing * maxf(1.0, size.y / maxf(1.0, size.x))


func _setup_light() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d1dcf0")
	environment.ambient_light_energy = 0.32
	_camera.environment = environment
	for position_hint: Vector3 in [Vector3(1.0, 1.7, 0.6), Vector3(0.7, -0.4, -1.5)]:
		var light := DirectionalLight3D.new()
		_scene.add_child(light)
		light.look_at(-position_hint)
		light.light_energy = 1.20 if position_hint.y > 0 else 0.39
		light.light_color = Color("#fff3e3") if position_hint.y > 0 else Color("#c6dfff")


func _parts(parent: Node3D) -> Parts:
	var mesh := Parts.new()
	parent.add_child(mesh)
	mesh.begin(false)
	return mesh


func _background(parts: Parts) -> void:
	parts.box(Vector3(-0.74, 0, 0), Vector3(0.02, 4, 5), Color("#27333e"))
	for i in range(-10, 11):
		parts.box(Vector3(-0.725, 0, 0.22 * i), Vector3(0.01, 4, 0.004), BLACK)
	parts.box(Vector3(-0.72, 0.14, 0), Vector3(0.01, 0.045, 4), PAINT)
	parts.box(Vector3(-0.72, 0.105, 0), Vector3(0.01, 0.006, 4), Color.WHITE)


func _build_axle(paint: Color) -> void:
	var parts := _parts(_scene)
	_background(parts)
	# Body and the folded lip of the arch, with a shadowed inner wheel well.
	parts.box(Vector3(-0.29, 0.12, 0), Vector3(0.02, 0.6, 2.8), BLACK)
	parts.rod(Vector3(-0.23, -0.02, -0.4), Vector3(-0.22, -0.045, 0.4), 0.029, GRIP)
	for i in 6:
		parts.drum(Vector3(-0.232, 0.139 + i * 0.028, 0.041 + i * 0.005), 0.064, 0.015, GRIP, Vector3(0.21, 0, 0))
	parts.drum(Vector3(-0.23, 0.118, 0.04), 0.073, 0.012, BLACK)
	for sign_z in [-1, 1]:
		parts.box(Vector3(-0.07, 0.18, sign_z * 0.85), Vector3(0.24, 0.7, 0.95), paint)
		parts.box(Vector3(-0.07, -0.176, sign_z * 0.85), Vector3(0.258, 0.037, 0.95), GRIP)
		parts.box(Vector3(-0.16, -0.214, sign_z * 0.85), Vector3(0.07, 0.04, 0.98), PAINT)
	for i in range(-20, 21):
		var angle := PI * i / 36.0
		var axis := Vector3(0, cos(angle), sin(angle))
		var roll := Vector3(angle, 0, 0)
		parts.box(Vector3(-0.013, 0, 0) + axis * 0.452, Vector3(0.15, 0.16, 0.049), paint, Parts.Finish.PAINT, roll)
		parts.box(Vector3(0.046, 0, 0) + axis * 0.375, Vector3(0.06, 0.026, 0.035), GRIP, Parts.Finish.RUBBER, roll)
		parts.box(Vector3(0.056, 0, 0) + axis * 0.394, Vector3(0.034, 0.014, 0.037), paint, Parts.Finish.STEEL, roll)
	parts.rod(Vector3(-0.24, -0.06, 0), Vector3(-0.23, 0.31, 0.08), 0.027, ALLOY)
	parts.drum(Vector3(-0.125, 0, 0), 0.046, 0.24, BLACK, AXLE)
	_scene.add_child(Wheels.make_brake())
	parts.bake()


func _bolt_center(index: int) -> Vector3:
	var angle := TAU * index / 5
	return Vector3(0.087, 0.054 * cos(angle), 0.054 * sin(angle))


func _build_bolt(index: int) -> void:
	var bolt := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.radial_segments = 6
	shape.rings = 0
	shape.top_radius = 0.012
	shape.bottom_radius = 0.012
	shape.height = 0.022
	var finish := StandardMaterial3D.new()
	finish.albedo_color = CHROME
	finish.metallic = 0.65
	finish.roughness = 0.22
	bolt.mesh = shape
	bolt.material_override = finish
	bolt.position = _bolt_center(index)
	bolt.rotation = AXLE
	wheel.add_child(bolt)
	_bolts.append(bolt)


func _build_impact_gun() -> void:
	_gun = _parts(_scene)
	var body := _gun
	body.drum(Vector3(0.085, 0, 0), 0.03, 0.055, GRIP, AXLE)
	body.drum(Vector3(0.088, 0, 0), 0.032, 0.006, ALLOY, AXLE)
	body.drum(Vector3(0.153, 0, 0), 0.048, 0.105, PAINT, AXLE, Parts.Finish.PAINT)
	body.drum(Vector3(0.204, 0, 0), 0.049, 0.018, BLACK, AXLE)
	body.drum(Vector3(0.215, 0, 0), 0.037, 0.01, GRIP, AXLE)
	body.drum(Vector3(0.222, 0, 0), 0.018, 0.009, ALLOY, AXLE)
	for i in 6:
		var angle := TAU * i / 6
		body.drum(Vector3(0.221, cos(angle) * 0.028, sin(angle) * 0.028), 0.004, 0.005, BLACK, AXLE)
	body.rod(Vector3(0.153, -0.032, 0), Vector3(0.173, -0.159, 0), 0.023, BLACK)
	body.box(Vector3(0.126, -0.068, 0), Vector3(0.038, 0.024, 0.033), ALLOY)
	for i in 5:
		body.drum(Vector3(0.161 + i * 0.002, -0.087 - 0.012 * i, 0), 0.024, 0.006, GRIP)
	body.drum(Vector3(0.173, -0.161, 0), 0.027, 0.018, PAINT)
	body.drum(Vector3(0.173, -0.182, 0), 0.012, 0.023, ALLOY)
	body.rod(Vector3(0.173, -0.19, 0), Vector3(0.188, -0.78, 0.03), 0.009, BLACK)
	body.bake()
	var socket := _parts(_gun)
	socket.drum(Vector3(0.021, 0, 0), 0.016, 0.045, CHROME, AXLE)
	socket.drum(Vector3(0.047, 0, 0), 0.011, 0.029, ALLOY, AXLE)
	socket.box(Vector3(0.023, 0.016, 0), Vector3(0.022, 0.002, 0.004), GRIP)
	socket.bake()
	_socket = socket
	_gun.visible = false


func bolt_position(index: int) -> Vector2:
	return _camera.unproject_position(_bolts[index].global_position)


func drive_bolt(index: int, fraction: float, tightening: bool) -> void:
	_gun.visible = fraction > 0.0 and fraction < 1.0
	var extension := 1.0 - fraction if tightening else fraction
	var offset := 0.032 * extension
	var angle := extension * TAU * 4
	var bolt := _bolts[index]
	bolt.visible = (tightening and fraction > 0.0) or (not tightening and fraction < 1.0)
	bolt.position.x = 0.087 + offset
	bolt.basis = Basis(Vector3.RIGHT, angle) * Basis(Vector3.BACK, PI / 2)
	_gun.position = bolt.position
	_gun.position.x += 0.005 + 0.0017 * sin(fraction * 97.0)
	_gun.rotation.x = 0.43 + 0.024 * sin(fraction * 60.0)
	_socket.rotation.x = angle


func move_wheel(fraction_off: float) -> void:
	var away := smoothstep(0.0, 0.45, fraction_off)
	var down := smoothstep(0.35, 1.0, fraction_off)
	wheel.position = Vector3(0.25 * away, -0.79 * down, -0.21 * down)
	wheel.rotation.y = -0.23 * away
	wheel.rotation.x = -0.32 * down


func _build_changer() -> void:
	_framing = 0.891
	_camera.position = Vector3(2.2, -1.63, -0.78)
	_camera.look_at(Vector3(0.056, 0, 0), Vector3.RIGHT)
	var bench := _parts(_scene)
	_background(bench)
	bench.box(Vector3(-0.399, 0, 0), Vector3(0.27, 0.64, 0.72), PAINT)
	bench.box(Vector3(-0.272, 0, 0), Vector3(0.05, 0.65, 0.73), BLACK)
	bench.drum(Vector3(-0.222, 0, 0), 0.122, 0.06, GRIP, AXLE)
	bench.box(Vector3(-0.091, 0.32, 0.295), Vector3(0.8, 0.075, 0.1), PAINT)
	bench.box(Vector3(0.296, 0.244, 0.266), Vector3(0.065, 0.227, 0.073), GRIP)
	var carriage := _parts(_scene)
	carriage.drum(Vector3(0.296, 0.146, 0.266), 0.047, 0.078, PAINT, AXLE)
	carriage.drum(Vector3(0.335, 0.146, 0.266), 0.039, 0.012, BLACK, AXLE)
	carriage.bake()
	_carriage = carriage
	for z in [-0.32, 0.32]:
		for y in [-0.28, 0.28]:
			bench.drum(Vector3(-0.24, y, z), 0.012, 0.014, ALLOY, AXLE)
	for i in 17:
		bench.box(Vector3(-0.277, -0.325, -0.31 + i * 0.039), Vector3(0.042, 0.005, 0.017), GUIDE, Parts.Finish.PAINT, Vector3(0, -0.36, 0))
	bench.bake()
	var head := _parts(_scene)
	head.drum(Vector3(0.339, 0.146, 0.266), 0.023, 0.41, CHROME, AXLE)
	head.rod(Vector3(0.139, 0.146, 0.266), Vector3(0.119, 0.127, 0.167), 0.021, GRIP)
	head.drum(Vector3(0.117, 0.134, 0.21), 0.035, 0.057, GUIDE, Vector3(PI / 2, 0, 0))
	head.drum(Vector3(0.117, 0.134, 0.21), 0.009, 0.07, CHROME, Vector3(PI / 2, 0, 0))
	head.bake()
	_head = head
	var table := _parts(_scene)
	table.drum(Vector3(-0.164, 0, 0), 0.267, 0.058, ALLOY, AXLE)
	for i in 4:
		var angle := TAU * i / 4
		table.box(Vector3(-0.131, 0, 0), Vector3(0.009, 0.54, 0.039), GRIP, Parts.Finish.STEEL, Vector3(angle,0,0))
		var jaw := _parts(table)
		jaw.box(Vector3(-0.114, 0, 0), Vector3(0.049, 0.075, 0.047), CHROME)
		jaw.box(Vector3(-0.085, -0.027, 0), Vector3(0.031, 0.024, 0.046), GUIDE)
		jaw.rotation.x = angle
		jaw.bake()
		_jaws.append(jaw)
	table.bake()
	_turntable = table


func operate_changer(phase: int, fraction: float, fitting: bool) -> void:
	var progress := float(phase) + fraction
	var clamp_amount := smoothstep(0.0, 0.8, progress)
	var spin := smoothstep(1.0, 2.0, progress)
	var release := smoothstep(2.0, 3.0, progress)
	var detached := 1.0 - spin if fitting else spin
	wheel.rotation.x = TAU * 2 * spin
	_turntable.rotation.x = wheel.rotation.x
	var lift := 0.0 if fitting else 1.0 - clamp_amount
	wheel.position.x = 0.135 * lift
	for jaw in _jaws:
		jaw.position = jaw.basis.y * (0.193 + 0.05 * lift)
	_head.position.x = 0.191 * detached + 0.125 * (1.0 - clamp_amount + release)
	_head.position.y = 0.109 * (1.0 - clamp_amount + release)
	_carriage.position.y = _head.position.y
	tire.position.x = 0.205 * detached
	tire.position.z = (-0.57 * (1.0 - clamp_amount)) if fitting else -1.3 * release
	tire.rotation.z = 0.27 * sin(PI * spin) + 0.13 * detached
	if fitting:
		tire.scale.x = 0.83 + 0.17 * release


func _build_balancer() -> void:
	_camera.position = Vector3(2, 0, 0)
	_camera.look_at(Vector3.ZERO)
	_framing = 0.845
	var frame := _parts(_scene)
	_background(frame)
	frame.box(Vector3(-0.35, -0.04, 0.01), Vector3(0.32, 0.83, 0.71), BLACK)
	for side in [-1, 1]:
		var z: float = side * 0.427
		frame.box(Vector3(-0.35, -0.06, z), Vector3(0.33, 0.7, 0.15), GRIP)
		frame.box(Vector3(-0.18, 0.282, z), Vector3(0.04, 0.068, 0.15), PAINT)
		frame.box(Vector3(-0.18, -0.385, z), Vector3(0.04, 0.058, 0.15), BLACK)
		for y in [0.282, -0.38, 0.116, -0.22]:
			frame.drum(Vector3(-0.15, y, z), 0.01, 0.02, ALLOY, AXLE)
		for j in 10:
			frame.box(Vector3(-0.18, 0.064 - j * 0.026, z), Vector3(0.035, 0.014, 0.088), BLACK, Parts.Finish.STEEL, Vector3(0, 0, 0.37))
	frame.drum(Vector3(-0.14, 0, 0), 0.093, 0.173, GRIP, AXLE)
	frame.bake()
	var spindle := _parts(wheel)
	spindle.drum(Vector3(0.101, 0, 0), 0.058, 0.065, GRIP, AXLE)
	spindle.drum(Vector3(0.155, 0, 0), 0.031, 0.065, ALLOY, AXLE)
	spindle.drum(Vector3(0.193, 0, 0), 0.023, 0.018, BLACK, AXLE)
	spindle.rod(Vector3(0.155, 0.077, 0), Vector3(0.155, -0.077, 0), 0.013, PAINT)
	spindle.bake()


func place_weight(inner: bool) -> void:
	var weight := _parts(wheel)
	weight.box(Vector3(-0.091 if inner else 0.087, 0.186, 0), Vector3(0.018, 0.02, 0.044 if inner else 0.028), CHROME)
	weight.bake()
