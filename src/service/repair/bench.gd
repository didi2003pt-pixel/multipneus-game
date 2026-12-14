extends SubViewportContainer

const Wheels := preload("res://src/vehicles/wheel_factory.gd")
const Parts := preload("res://src/workshop/geometry.gd")
const RUBBER := Color("181c22")
const STEEL := Color("c2d0db")
const ORANGE := Color("fa641f")
const AXLE := Vector3(0,0,PI/2)
const FORWARD := Vector3(PI/2,0,0)

var _scene := Node3D.new()
var _camera := Camera3D.new()
var _wheel := Wheels.make_wheel(false)
var _nail: Parts
var _hole: Parts
var _pliers: Parts
var _patch: Parts
var _roller: Parts
var _liner: Parts
var _inflator: Parts
var _lamp := OmniLight3D.new()
var _frame_size := .92

func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := SubViewport.new()
	view.own_world_3d = true
	view.gui_disable_input = true
	view.msaa_3d = Viewport.MSAA_2X
	add_child(view)
	view.add_child(_scene)
	_scene.add_child(_camera)
	_scene.add_child(_wheel)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = .008
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("dae4f6")
	environment.ambient_light_energy = .41
	_camera.environment = environment
	for source: Vector3 in [Vector3(-1,1.7,.5),Vector3(.8,.3,1.1)]:
		var light := DirectionalLight3D.new()
		_scene.add_child(light)
		light.look_at(-source)
		light.light_energy = 1.18 if source.x < 0 else .58
		light.light_color = Color("eff6ff") if source.x < 0 else Color("fff3db")
	_scene.add_child(_lamp)
	_lamp.position = Vector3(.075,.12,.08)
	_lamp.omni_range = .32
	_lamp.light_energy = .62
	_build_stand()
	_build_nail()
	_build_inside()
	_build_inflator()
	resized.connect(_frame)
	update_scene(0,0,0)

func _parts(parent: Node3D) -> Parts:
	var part := Parts.new()
	parent.add_child(part)
	part.begin(false)
	return part

func _build_stand() -> void:
	var bench := _parts(_scene)
	bench.box(Vector3(0,0,-.73),Vector3(4,4,.055),Color("273442"))
	for i in range(-10,11):
		bench.box(Vector3(i*.15,0,-.694),Vector3(.004,3,.01),Parts.IRON)
	bench.box(Vector3(0,.15,-.685),Vector3(4,.05,.01),ORANGE)
	bench.box(Vector3(0,.113,-.685),Vector3(4,.006,.01),STEEL)
	bench.box(Vector3(0,-.402,0),Vector3(3,.042,2),Parts.IRON)
	bench.shadow(0,0,.85,1.3,.96,-.379)
	bench.box(Vector3(0,-.375,0),Vector3(.5,.05,.64),RUBBER)
	for side in [-1,1]:
		var x: float = .178*side
		bench.drum(Vector3(0,-.296,side*.208),.045,.4,STEEL,AXLE)
		bench.box(Vector3(x,-.316,0),Vector3(.028,.094,.595),ORANGE)
		for z in [-.208,.208]:
			bench.drum(Vector3(x*1.16,-.296,z),.018,.012,RUBBER,AXLE)
			bench.drum(Vector3(x*1.2,-.296,z),.009,.013,STEEL,AXLE)
		bench.box(Vector3(side*.62,-.226,-.458),Vector3(.55,.32,.38),ORANGE)
		for i in 4:
			bench.box(Vector3(side*.62,-.118-i*.07,-.256),Vector3(.51,.058,.02),Parts.DARK)
			bench.box(Vector3(side*.62,-.102-i*.07,-.23),Vector3(.31,.013,.024),STEEL)
		bench.box(Vector3(side*.62,-.048,-.458),Vector3(.58,.04,.419),RUBBER)
	for i in 4:
		var x := -.433 - .053*i
		bench.drum(Vector3(x,.043,-.313),.021,.142,ORANGE if i%2 else STEEL)
		bench.drum(Vector3(x,.123,-.313),.018,.02,RUBBER)
	bench.bake()

func _build_nail() -> void:
	_nail = _parts(_wheel)
	_nail.drum(Vector3(0,0,.307),.004,.074,STEEL,FORWARD)
	_nail.drum(Vector3(0,0,.344),.012,.005,STEEL,FORWARD)
	_nail.box(Vector3(0,0,.347),Vector3(.017,.002,.001),RUBBER)
	_nail.bake()
	_hole = _parts(_wheel)
	_hole.drum(Vector3(0,0,.329),.006,.002,Color("07070a"),FORWARD)
	_hole.bake()
	_pliers = _parts(_wheel)
	for side in [-1,1]:
		var dir: float = side
		_pliers.rod(Vector3(dir*.011,0,.337),Vector3(dir*.019,.049,.374),.008,STEEL)
		_pliers.rod(Vector3(dir*.019,.049,.374),Vector3(-dir*.03,.14,.45),.009,STEEL)
		_pliers.rod(Vector3(-dir*.016,.113,.423),Vector3(-dir*.046,.225,.514),.016,ORANGE,Parts.Finish.PAINT)
	_pliers.drum(Vector3(0,.079,.397),.022,.025,STEEL,FORWARD)
	_pliers.drum(Vector3(0,.079,.412),.011,.008,Parts.IRON,FORWARD)
	_pliers.bake()

func _build_inside() -> void:
	# The inner surface faces the axis. Ribs and the repair unit sit on that lining.
	_liner = _parts(_wheel)
	for index in range(-16,17):
		var angle := index*.054
		var axis := Vector3(0,-sin(angle),cos(angle))
		_liner.box(axis*.199,Vector3(.193,.011,.003),Color("353b41"),Parts.Finish.RUBBER,Vector3(angle,0,0))
		_liner.box(axis*.197,Vector3(.189,.0007,.001),Color("555960"),Parts.Finish.RUBBER,Vector3(angle,0,0))
	_liner.drum(Vector3(0,0,.194),.004,.006,Color("060709"),FORWARD)
	_liner.bake()
	_patch = _parts(_wheel)
	_patch.drum(Vector3(0,0,.191),.037,.003,Color("161821"),FORWARD,Parts.Finish.RUBBER)
	_patch.drum(Vector3(0,0,.189),.033,.002,Color("30343d"),FORWARD,Parts.Finish.RUBBER)
	_patch.drum(Vector3(0,0,.188),.017,.003,RUBBER,FORWARD)
	_patch.drum(Vector3(0,0,.185),.007,.003,Color("262933"),FORWARD)
	_patch.drum(Vector3(0,0,.209),.004,.041,RUBBER,FORWARD)
	for side in [-1,1]:
		_patch.box(Vector3(side*.024,0,.187),Vector3(.007,.0015,.001),STEEL)
	_patch.bake()
	_roller = _parts(_wheel)
	_roller.drum(Vector3(0,0,.165),.020,.059,STEEL,AXLE)
	for i in range(-9,10):
		_roller.drum(Vector3(i*.003,0,.165),.021,.0015,Parts.IRON,AXLE)
	for side in [-1,1]:
		_roller.rod(Vector3(side*.032,0,.165),Vector3(side*.03,-.034,.13),.003,STEEL)
		_roller.rod(Vector3(side*.03,-.034,.13),Vector3(0,-.044,.12),.003,STEEL)
	_roller.rod(Vector3(0,-.042,.12),Vector3(0,-.16,.037),.012,ORANGE,Parts.Finish.PAINT)
	_roller.bake()

func _build_inflator() -> void:
	_inflator = _parts(_wheel)
	# Match the valve stem on the alloy wheel.
	var valve := Vector3(.105,.183*cos(.12),.183*sin(.12))
	_inflator.drum(valve+Vector3(.028,0,0),.014,.064,STEEL,AXLE)
	_inflator.box(valve+Vector3(.031,.014,0),Vector3(.048,.008,.013),ORANGE)
	_inflator.drum(valve+Vector3(.066,0,0),.012,.022,Parts.IRON,AXLE)
	var last := valve + Vector3(.077,0,0)
	for step in range(1,13):
		var angle := PI*.5*step/12
		var point := valve + Vector3(.077+.123*sin(angle),.123*(cos(angle)-1.),0)
		_inflator.rod(last,point,.009,RUBBER)
		last = point
	_inflator.rod(last,last-Vector3(0,.68,0),.009,RUBBER)
	_inflator.bake()

func _frame() -> void:
	_camera.size = _frame_size * maxf(1, size.y / maxf(1,size.x))

func _focus(eye: Vector3, target: Vector3, framing: float) -> void:
	_camera.position = eye
	_camera.look_at(target)
	_frame_size = framing
	_frame()

func leak_position() -> Vector2:
	return _camera.unproject_position(_wheel.to_global(Vector3(0,0,.347)))

func update_scene(phase: int, angle: float, progress: float) -> void:
	var inside := phase in [2,3]
	var extraction := progress if phase == 1 else 0.
	_wheel.rotation.x = angle
	_liner.visible = inside
	_lamp.visible = inside
	_nail.visible = phase < 2
	var lift := smoothstep(0,.61,extraction)
	var pull := smoothstep(.49,1.,extraction)
	_nail.position = Vector3(.04*pull,.24*pull,.105*lift)
	_hole.visible = phase < 4
	_inflator.visible = phase == 4
	_pliers.visible = phase == 1
	_pliers.position = _nail.position
	_wheel.get_node("Rim").visible = not inside
	_wheel.get_node("Rim").position.x = smoothstep(.68,1,progress) if phase == 1 else 0.
	_patch.visible = inside
	var approach := 1.-smoothstep(0,.76,progress) if phase == 2 else 0.
	var pivot := Vector3(0,0,.19)
	_patch.rotation.y = approach*.64
	_patch.position = pivot - _patch.basis*pivot + Vector3(.066,.008,-.103)*approach
	_roller.visible = phase == 3
	_roller.position.y = -.06*cos(progress*PI*5.)
	if inside:
		_focus(Vector3(.041,.01,-.003),Vector3(0,0,.19),.16)
	elif phase == 1:
		_focus(Vector3(.57,.48,1.85),Vector3(0,.061,.32),.383)
	else:
		_focus(Vector3(.88,.4,2.1),Vector3(0,-.026,0),.91)
