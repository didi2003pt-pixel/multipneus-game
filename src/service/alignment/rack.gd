extends SubViewportContainer
## Overhead view of an optical alignment rack, in metres. The front axle faces -Z.
const Geometry := preload("res://src/workshop/geometry.gd")
const Fleet := preload("res://src/vehicles/fleet.gd")
const DECK := Color("394550")
const EDGE := Color("1f2c39")
const LIGHT := Color("67edff")
const HEAD := Vector3(1.72, 0.9, -2.96)
const OFFSET := 0.615

var _viewport := SubViewport.new()
var _camera := Camera3D.new()
var _vehicle: Node3D
var _targets: Array[Node3D] = []
var _hubs: Array

func build(kind: String, paint: Color, plate: String) -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.own_world_3d = true
	_viewport.handle_input_locally = false
	_viewport.gui_disable_input = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	add_child(_viewport)
	_viewport.add_child(_camera)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.position = Vector3(0, 9, 0)
	_camera.rotation.x = -PI / 2
	resized.connect(_frame)
	_frame()
	_light()
	_platform()
	_hubs = Fleet.hubs(kind)
	_vehicle = Fleet.create(kind, paint, plate)
	_viewport.add_child(_vehicle)
	for i in 4:
		var sensor := _sensor()
		_vehicle.add_child(sensor)
		sensor.position = _hubs[i]
		_targets.append(sensor)

func _frame() -> void:
	_camera.size = 6.7 * maxf(1, size.y / maxf(1, size.x))
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c4d2e5")
	env.ambient_light_energy = 0.48
	_camera.environment = env
	for index in 2:
		var light := DirectionalLight3D.new()
		_viewport.add_child(light)
		light.rotation_degrees = Vector3(-62, 33 + 180 * index, 0)
		light.light_energy = 1.3 if index == 0 else 0.55
		light.light_color = Color("fff7ec") if index == 0 else Color("acd8ff")
		light.shadow_enabled = index == 0
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		light.directional_shadow_max_distance = 11
		light.shadow_bias = 0.04

func _platform() -> void:
	var rig := Geometry.new()
	_viewport.add_child(rig)
	rig.begin(false)
	rig.box(Vector3(0, -0.36, 0), Vector3(25, 0.1, 16), Color("32404b"), Geometry.Finish.CONCRETE)
	for i in range(-8,9):
		rig.box(Vector3(i * 1.2, -0.308, 0),Vector3(0.012,0.004,10),EDGE)
	for i in range(-3,4):
		rig.box(Vector3(0,-0.308,i * 1.2),Vector3(25,0.004,0.012),EDGE)
	for side: int in [-1,1]:
		var x := 0.85 * side
		# A runway, front turn plate and rear slip plate on each side.
		rig.shadow(x, 0, 1.85, 10.0, 0.85, -0.30)
		rig.box(Vector3(x,-0.15,0),Vector3(0.89,0.27,8),EDGE)
		rig.box(Vector3(x,-0.06,0),Vector3(0.81,0.10,8),DECK,Geometry.Finish.STEEL)
		rig.box(Vector3(x + side*0.428,-0.01,0),Vector3(0.032,0.03,8),Geometry.ORANGE)
		for index in range(-8,9):
			var z := index * 0.41
			rig.box(Vector3(x,-0.008,z),Vector3(0.81,0.006,0.012),Geometry.BLACK)
			for edge in [-1,1]:
				rig.drum(Vector3(x + edge*0.37,-0.005,z+0.12),0.018,0.01,Geometry.STEEL)
		rig.drum(Vector3(x,-0.007,-1.4),0.39,0.01,Geometry.STEEL)
		rig.drum(Vector3(x,-0.003,-1.4),0.35,0.006,Geometry.IRON)
		rig.box(Vector3(x,-0.006,1.4),Vector3(0.68,0.012,1.03),Geometry.IRON)
		rig.box(Vector3(side * 1.77,-0.307,0),Vector3(0.035,0.01,8),Color("8b9fab"))
		for i in range(6):
			rig.box(Vector3(x,-0.004,2.7 + 0.14*i),Vector3(0.8,0.01,0.055),Geometry.IRON)
		var head := Vector3(side*HEAD.x,HEAD.y,HEAD.z)
		rig.box(head,Vector3(0.56,0.20,0.28),Geometry.BLACK)
		rig.box(head+Vector3.UP*0.11,Vector3(0.52,0.04,0.24),Geometry.IRON)
		rig.box(head+Vector3.BACK*0.15,Vector3(0.38,0.14,0.045),LIGHT,Geometry.Finish.LIGHT)
		for edge in [-1,1]:
			rig.box(head+Vector3.RIGHT*edge*0.25,Vector3(0.035,0.3,0.3),Geometry.ORANGE)
	rig.box(Vector3(0,HEAD.y,HEAD.z),Vector3(3.2,0.125,0.18),EDGE)
	rig.box(Vector3(0,HEAD.y+0.07,HEAD.z),Vector3(3.2,0.02,0.032),Geometry.STEEL)
	rig.shadow(0,0,3.8,6.6,0.94,0.003)
	rig.bake()

func _sensor() -> Geometry:
	var jig := Geometry.new()
	jig.begin(false)
	jig.rod(Vector3(0.09,0,0),Vector3(OFFSET,0,0),0.038,Geometry.STEEL)
	for s in [-1,1]:
		jig.rod(Vector3(0.18,0,0),Vector3(0.18,0,0.24*s),0.022,Geometry.STEEL)
		jig.box(Vector3(0.15,0,0.24*s),Vector3(0.13,0.07,0.08),Geometry.ORANGE)
	jig.box(Vector3(OFFSET,0,0),Vector3(0.31,0.14,0.28),Geometry.BLACK)
	jig.box(Vector3(OFFSET,0.07,0),Vector3(0.285,0.018,0.255),Geometry.ORANGE)
	for row in 4:
		for col in 4:
			var center := Vector3(OFFSET + (col - 1.5)*0.054,0.09,(row - 1.5)*0.054)
			var color := Geometry.BLACK if (row + col) % 2 == 0 else Geometry.WHITE
			jig.box(center,Vector3(0.054,0.012,0.054),color)
	jig.bake()
	return jig

func measure(mounted: Array[int], steering: int, toe: Array[int], roll: float) -> void:
	var displacement := sin(roll * PI) * 0.34
	_vehicle.position.z = displacement
	for i in 4:
		var hub: Vector3 = _hubs[i]
		var mirror := signf(hub.x)
		var angle := PI if mirror < 0 else 0.0
		if i >= 2:
			angle += deg_to_rad(-steering + mirror * toe[i-2] * 0.01)
		var wheel: Node3D = _vehicle.wheel(i)
		wheel.rotation.y = angle
		wheel.rotation.x = mirror * displacement / hub.y
		_targets[i].rotation.y = angle
		_targets[i].visible = i in mounted
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func target(index: int) -> Vector2:
	var endpoint := _targets[index].global_transform * Vector3(OFFSET,0,0)
	return _screen_point(endpoint)

func camera_head(index: int) -> Vector2:
	return _screen_point(Vector3(HEAD.x * (-1 if index % 2 == 0 else 1), HEAD.y, HEAD.z + 0.15))

func _screen_point(point: Vector3) -> Vector2:
	return size * 0.5 + Vector2(point.x,point.z) * size.y / _camera.size
