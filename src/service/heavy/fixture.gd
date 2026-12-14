extends "res://src/service/fixture.gd"
## Tractor and truck wheels use their real proportions in a rig scaled to
## one wheel radius. The live camera zooms in for the nut contact points.

const WheelsHD := preload("res://src/vehicles/heavy_wheels.gd")
const Cycle := preload("res://src/service/heavy/cycle.gd")
const Task := Cycle.Task
const HYDRAULIC := Color("#da471f")
const MOTOR := Color("#1a7997")
const SHAFT := Color("#72828f")
const STEEL := Parts.Finish.STEEL
const RUBBER := Parts.Finish.RUBBER

var count := 0
var _radius: float
var _pcd: float
var _face: float
var _cart: Parts
var _rollers: Parts
var _spindle: Parts
var _nozzle: Parts
var _disc: Parts
var _tractor := false
var _hub_direction := Vector3(5, 1.15, -2.6)
var _machine_direction := Vector3(4.5, 1.75, -3.8)


func assemble(kind: String, step: int, paint: Color) -> void:
	_tractor = kind == "tractor"
	count = 8 if _tractor else 10
	_radius = 0.85 if _tractor else 0.515
	_pcd = (0.16 if _tractor else 0.1675) / _radius
	_face = (0.15 if _tractor else 0.124) / _radius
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
	_setup_light()
	wheel = WheelsHD.make(kind, false)
	wheel.scale = Vector3.ONE / _radius
	_scene.add_child(wheel)
	tire = wheel.get_node("Tire")
	if step < 2:
		# Keep dust local to the worn tyre. The underlying fleet mesh is cached.
		var skin := tire as MeshInstance3D
		var road_dust := skin.get_active_material(0).duplicate() as StandardMaterial3D
		road_dust.albedo_color = Color(1.44,1.26,1.03)
		road_dust.roughness = 1.0
		skin.material_override = road_dust
	_backdrop()
	if step in [0,3]:
		if paint.a == 0:
			paint = Color("#397849") if _tractor else Color("#c73e29")
		_chassis(paint)
		_trolley()
		_build_impact_gun()
		_gun.scale = Vector3.ONE * (1.72 / _radius)
		_nuts(step == 0)
	else:
		_machine()
	resized.connect(_frame_wheel)


func _aim(direction: Vector3, focus: Vector3, vertical_span: float) -> void:
	_camera.position = focus + direction
	_camera.look_at(focus)
	_framing = vertical_span
	_frame_wheel()


func _backdrop() -> void:
	var room := _parts(_scene)
	room.box(Vector3(0,-1.42,0), Vector3(13,.04,13), Color("#697581"), Parts.Finish.CONCRETE)
	for x in range(-5,6):
		room.box(Vector3(x,-1.396,0), Vector3(.012,.006,12), GRIP)
	for z in range(-4,5):
		room.box(Vector3(0,-1.395,z), Vector3(12,.006,.012), GRIP)
	room.box(Vector3(-2.2,.3,0), Vector3(.1,7,16), Color("#33424d"))
	for z in range(-24,25):
		room.box(Vector3(-2.145,.4,z*.28), Vector3(.01,5,.008), GRIP)
	room.box(Vector3(-2.14,.28,0), Vector3(.02,.08,16), PAINT)
	room.box(Vector3(-2.14,.19,0), Vector3(.02,.02,16), ALLOY)
	room.box(Vector3(-2.11,-1.325,0), Vector3(.10,.15,16), BLACK)
	for z in [-2.16, 2.16]:
		room.box(Vector3(.5,-1.39,z), Vector3(6,.008,.075), GUIDE)
	room.shadow(0,0,3.8,4.0,.73,-1.383)
	room.bake()


func _chassis(paint: Color) -> void:
	var body := _parts(_scene)
	body.box(Vector3(-.72,.34,0), Vector3(.18,1.76,4), GRIP, RUBBER)
	body.rod(Vector3(-.4,-.23,-1.4), Vector3(-.55,-.06,1.4), .067, BLACK)
	body.drum(Vector3(-.54,0,0),.24,.75,BLACK,AXLE)
	body.drum(Vector3(-.28,0,0),.44,.22,SHAFT,AXLE)
	body.drum(Vector3(-.15,0,0),.4,.09,GRIP,AXLE)
	body.drum(Vector3(-.02,0,0),.14,.30,ALLOY,AXLE)
	for index in count:
		body.drum(_bolt_center(index)-Vector3(.19,0,0),.014/_radius,.39,SHAFT,AXLE)
	# Ribbed step and the overhanging curved mudguard.
	for i in range(-10,11):
		var angle := i * .136
		var axis := Vector3(0, cos(angle), sin(angle))
		var roll := Vector3(angle,0,0)
		body.box(axis*1.12, Vector3(.83,.065,.17), BLACK, RUBBER, roll)
		body.box(axis*1.185, Vector3(.81,.08,.17), paint, Parts.Finish.PAINT, roll)
		body.box(axis*1.14 + Vector3(.412,0,0), Vector3(.035,.1,.17), GRIP, RUBBER, roll)
	for side in [-1,1]:
		body.box(Vector3(-.08,.67,side*1.58), Vector3(.7,1.5,.75), paint)
		body.box(Vector3(.272,.35,side*1.58), Vector3(.035,.08,.70), BLACK)
		body.box(Vector3(.295,.35,side*1.45), Vector3(.03,.065,.17), GUIDE, Parts.Finish.LIGHT)
		body.box(Vector3(-.12,-.33,side*1.38), Vector3(.66,.83,.08), BLACK)
		for y in [-.12,-.44,-.76]:
			body.box(Vector3(-.02,y,side*1.61), Vector3(.59,.045,.45), SHAFT, STEEL)
			for j in 6:
				body.box(Vector3(-.23+j*.085,y+.024,side*1.61), Vector3(.038,.013,.45), BLACK, RUBBER)
	body.bake()


func _bolt_center(index: int) -> Vector3:
	var angle := TAU*index / count
	return Vector3(_face+.015/_radius, _pcd*cos(angle), _pcd*sin(angle))


func _nuts(installed: bool) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = .021/_radius
	shape.bottom_radius = shape.top_radius
	shape.height = .036/_radius
	shape.radial_segments = 6
	shape.rings = 0
	var finish := StandardMaterial3D.new()
	finish.albedo_color = CHROME
	finish.metallic = .72
	finish.roughness = .24
	for i in count:
		var nut := MeshInstance3D.new()
		nut.mesh = shape
		nut.material_override = finish
		nut.position = _bolt_center(i)
		nut.rotation = AXLE
		nut.visible = installed
		_scene.add_child(nut)
		_bolts.append(nut)


func _trolley() -> void:
	_cart = _parts(_scene)
	for z in [-.56,.56]:
		_cart.box(Vector3(.3,-1.21,z), Vector3(1.47,.10,.12), HYDRAULIC)
		for x in [-.34,.93]:
			_cart.drum(Vector3(x,-1.302,z), .098,.13,BLACK,Parts.FORWARD,RUBBER)
			_cart.drum(Vector3(x,-1.302,z), .046,.14,ALLOY,Parts.FORWARD)
		_cart.box(Vector3(.77,-.88,z), Vector3(.1,.69,.115), HYDRAULIC)
		_cart.box(Vector3(.83,-.88,z), Vector3(.026,.54,.042), SHAFT, STEEL)
	_cart.box(Vector3(.84,-1.21,0), Vector3(.13,.11,1.18), GRIP)
	_cart.rod(Vector3(.77,-.56,-.59),Vector3(.77,-.56,.59),.041,BLACK)
	_cart.rod(Vector3(.94,-1.18,.47),Vector3(1.14,-.38,.47),.023,CHROME)
	_cart.drum(Vector3(1.15,-.34,.47),.04,.19,BLACK,Vector3(0,0,-.24))
	_cart.bake()
	_rollers = _parts(_cart)
	for sign_z in [-1,1]:
		var z: float = sign_z*.46
		_rollers.drum(Vector3(0,-.956,z),.075,.92,ALLOY,AXLE)
		_rollers.drum(Vector3(.45,-.956,z),.078,.07,GUIDE,AXLE)
		_rollers.box(Vector3(.625,-.96,z), Vector3(.34,.10,.14), SHAFT, STEEL)
		_rollers.box(Vector3(.765,-.955,z), Vector3(.17,.18,.26), PAINT)
	_rollers.bake()


func _machine() -> void:
	var stand := _parts(_scene)
	stand.box(Vector3(-.10,-1.29,0),Vector3(3.28,.19,2.1),GRIP)
	for z in [-.83,.83]:
		stand.box(Vector3(-.11,-1.15,z),Vector3(3.27,.13,.16),SHAFT,STEEL)
		stand.rod(Vector3(-1.6,-1.075,z),Vector3(1.51,-1.075,z),.045,CHROME)
		for i in 12:
			stand.box(Vector3(-1.5+i*.25,-1.284,z*1.27),Vector3(.125,.17,.018),GUIDE,Parts.Finish.PAINT,Vector3(0,0,-.4))
	# The tyre rests on the loading ramp when the jaws retract.
	stand.box(Vector3(.88,-1.144,0),Vector3(1.48,.112,1.42),SHAFT,STEEL)
	for z in [-.35,.35]:
		stand.drum(Vector3(.87,-1.013,z),.075,1.48,ALLOY,AXLE)
		stand.drum(Vector3(1.625,-1.013,z),.057,.05,BLACK,AXLE)
	for i in 10:
		stand.box(Vector3(.24+i*.137,-1.081,0),Vector3(.061,.016,.41),GRIP)
	stand.shadow(.88,0,1.84,1.3,.62,-1.066)
	stand.box(Vector3(-1.24,-.41,0), Vector3(.77,1.62,1.32),HYDRAULIC)
	stand.box(Vector3(-1.24,.416,0),Vector3(.79,.055,1.35),BLACK)
	stand.box(Vector3(-1.15,.575,0),Vector3(.33,.26,.81),GRIP)
	for z in [-.24,.24]:
		stand.drum(Vector3(-1.15,.736,z),.082,.071,SHAFT,Vector3.ZERO,STEEL)
		stand.rod(Vector3(-1.15,.765,z),Vector3(-1.46,.747,z),.031,BLACK)
		stand.rod(Vector3(-1.46,.747,z),Vector3(-1.55,.436,z),.031,BLACK)
	for z in [-.672,.672]:
		stand.box(Vector3(-1.24,-.43,z),Vector3(.63,1.28,.018),GRIP)
		for i in 8:
			stand.box(Vector3(-1.24,-.72+i*.081,z*1.038),Vector3(.50,.03,.044),BLACK)
	stand.drum(Vector3(-.74,0,0),.37,.4,MOTOR,AXLE)
	for i in 5:
		stand.drum(Vector3(-.59-i*.057,0,0),.383,.018,GRIP,AXLE)
	stand.drum(Vector3(-.51,0,0),.21,.37,CHROME,AXLE)
	for i in 8:
		var angle := TAU*i/8
		stand.drum(Vector3(-.529,.29*cos(angle),.29*sin(angle)),.037,.04,GRIP,AXLE)
	# Front traverse with the cylinder, pressure line and its steel piston.
	stand.box(Vector3(.46,-1.24,-1.29),Vector3(2.1,.18,.45),HYDRAULIC)
	stand.drum(Vector3(.44,-1.09,-1.23),.065,2.23,CHROME,AXLE)
	stand.drum(Vector3(1.08,-1.05,-1.38),.084,1.04,GRIP,AXLE)
	stand.drum(Vector3(.2,-1.05,-1.38),.049,.77,CHROME,AXLE)
	stand.bake()
	_spindle = _parts(_scene)
	_spindle.drum(Vector3(.35,0,0),.167,.17,GRIP,AXLE)
	_spindle.drum(Vector3(.45,0,0),.1,.073,PAINT,AXLE)
	_spindle.drum(Vector3(.494,0,0),.05,.029,ALLOY,AXLE)
	for i in 4:
		var angle := PI*.25 + TAU*i/4
		var arm := Vector3(0,cos(angle),sin(angle))
		_spindle.box(arm*.238+Vector3(.38,0,0),Vector3(.10,.28,.107),SHAFT,STEEL,Vector3(angle,0,0))
		var jaw := _parts(_spindle)
		jaw.box(Vector3(.34,0,0), Vector3(.17,.24,.093),ALLOY,STEEL)
		jaw.box(Vector3(.34,.095,0),Vector3(.205,.08,.112),GUIDE)
		jaw.drum(Vector3(.432,.014,0),.032,.04,GRIP,AXLE)
		jaw.rotation.x = angle
		jaw.bake()
		_jaws.append(jaw)
	_spindle.bake()
	_carriage = _parts(_scene)
	_carriage.box(Vector3(.01,-1.025,-1.26),Vector3(.36,.24,.42),MOTOR)
	_carriage.box(Vector3(0,-.56,-1.27),Vector3(.21,.98,.18),PAINT)
	_carriage.drum(Vector3(.116,-.88,-1.27),.072,.05,CHROME,AXLE)
	_carriage.drum(Vector3(.12,-.88,-1.27),.033,.056,GRIP,AXLE)
	_carriage.drum(Vector3(0,-.015,-1.27),.129,.28,GRIP,AXLE)
	_carriage.bake()
	_head = _parts(_carriage)
	_head.drum(Vector3(0,-.015,-1.29),.052,.84,CHROME,Parts.FORWARD)
	_head.box(Vector3(0,-.015,-.86),Vector3(.134,.13,.157),GRIP)
	_head.bake()
	_disc = _parts(_head)
	_disc.position = Vector3(0,-.015,-.76)
	_disc.drum(Vector3.ZERO,.135,.069,ALLOY,AXLE)
	_disc.drum(Vector3(.034,0,0),.105,.068,GUIDE,AXLE)
	_disc.drum(Vector3(.075,0,0),.05,.04,GRIP,AXLE)
	_disc.drum(Vector3(.068,.073,0),.016,.016,SHAFT,AXLE)
	_disc.bake()
	_nozzle = _parts(_scene)
	var last := Vector3(.29,.397,-.397)
	for i in 14:
		var t := (i+1) / 14.0
		var point := Vector3(.29+.94*t,.397-1.68*t*t,-.397-.43*t)
		_nozzle.rod(last,point,.021,Color("#48afbe"))
		last = point
	_nozzle.drum(Vector3(.34,.397,-.397),.046,.155,GUIDE,AXLE)
	_nozzle.bake()
	_nozzle.hide()


func move_nut(index: int, progress: float, tightening: bool) -> void:
	var nut := _bolts[index]
	var turn := 1.0-progress if tightening else progress
	nut.position.x = _bolt_center(index).x + .057*turn
	nut.basis = Basis(Vector3.RIGHT,turn*TAU*4)*Basis(Vector3.BACK,PI/2)
	nut.visible = turn < 1
	_gun.visible = progress > 0 and progress < 1
	_gun.position = nut.position + Vector3(.01+.003*sin(progress*93),0,0)
	_gun.rotation.x = .33+.03*sin(progress*66)
	_socket.rotation.x = turn*TAU*4


func animate(task: int, progress: float, deviation: float) -> void:
	var t := smoothstep(0.0,1.0,progress)
	if _cart:
		_vehicle_pose(task,t,deviation)
	else:
		_machine_pose(task,t,deviation)


func _vehicle_pose(task: int, t: float, deviation: float) -> void:
	var pull := 0.0
	var height := 0.0
	var zoom := 0.0
	match task:
		Task.SUPPORT:
			height = minf(0,deviation)*.32
			zoom = t
		Task.LOOSEN, Task.TIGHTEN:
			zoom = 1.0
		Task.PULL:
			pull = t
			zoom = 1.0 - smoothstep(0,.35,t)
		Task.LIFT:
			pull = 1.0 - t*.74
			wheel.rotation.x = -PI/count
			zoom = .45*t
		Task.MATCH:
			pull = .26*(1.0-t)
			wheel.rotation.x = deviation*TAU/count
			zoom = .45+.55*t
		Task.LOWER:
			height = -.17*smoothstep(0,.35,t)
			zoom = 1.0-smoothstep(0,.4,t)
	var away := Vector3(1.62*pull,-.11*pull,1.06*smoothstep(.43,1.0,pull))
	wheel.position = away
	_cart.position = Vector3(away.x,0,away.z)
	if task == Task.LOWER:
		_cart.position.x += 1.9*smoothstep(.35,1.0,t)
	_rollers.position.y = height + away.y
	var framing := lerpf(3.1,_pcd*3.65,zoom) + .36*pull
	var focus := Vector3(0,-.13,0).lerp(Vector3(_face,0,0),zoom) + away*.48
	_aim(_hub_direction.lerp(Vector3(5,.56,-.92),zoom),focus,framing)


func _machine_pose(task: int, t: float, deviation: float) -> void:
	var clamp_amount := 1.0
	var detached := 0.0
	var aside := 0.0
	var turn := 0.0
	var roller := 0.0
	var width := 1.0
	_nozzle.visible = task == Task.INFLATE
	match task:
		Task.CLAMP:
			clamp_amount = smoothstep(.5,1.0,t)
			roller = -.45*(1.0-t)
		Task.POSITION:
			roller = deviation*.46
		Task.BREAK_BEAD:
			turn = t
			detached = t*.61
		Task.EXTRACT:
			detached = lerpf(.61,1.0,t)
			aside = t
		Task.OFFER:
			detached = 1.0-t*.43
			aside = 1.0-t
			width = .84
		Task.MOUNT:
			turn = t
			detached = .57*(1.0-t)
			width = .84
		Task.INFLATE:
			width = 1.0+minf(0,deviation)*.20
		Task.UNCLAMP:
			clamp_amount = 1.0 - smoothstep(0,.56,t)
	var transfer := 1.0 - clamp_amount
	wheel.position.x = transfer*.9
	_spindle.position.x = -.87*transfer
	for jaw in _jaws:
		jaw.position = jaw.basis.y * (.238 + .175*clamp_amount)
	wheel.rotation.x = TAU*2*turn
	_spindle.rotation.x = wheel.rotation.x
	tire.position = Vector3(.77*detached+.64*aside,-.02*aside,.81*aside)*_radius
	tire.rotation.z = .27*sin(PI*detached)
	tire.scale.x = width
	_carriage.position.x = .348 + .77*detached + .64*transfer
	_head.position.z = roller - .41*aside - .28*transfer
	_disc.rotation.x = turn*TAU*7
	_aim(_machine_direction,Vector3(.12 + .52*aside,-.08,-.06 + .15*aside),3.12 + .47*aside)
