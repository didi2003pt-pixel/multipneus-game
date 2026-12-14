extends "res://src/workshop/geometry.gd"
## Connected truck hall. The staging lane and service machines share the site's
## world coordinates with the player and vehicle collision shapes.

const Brand := preload("res://src/config/brand.gd")
const WALL := Color("#d6dad9")
const LOWER := Color("#4c5961")
const BLUE := Color("#1a7997")
const SIDES := [-1.0, 1.0]
const CHUCK := Vector3(15.8,1.02,-1.4)
const DOLLY := Vector3(15.8,0,2.3)

var stock_mesh: ArrayMesh

func _ready() -> void:
	begin()
	_shapes["StockTyre"] = stock_mesh
	zone("Annex")
	_walls()
	_ceiling()
	zone("Gate")
	_entry()
	zone("Lane",false)
	_lane()
	zone("Hydraulic")
	_changer()
	zone("Handling")
	_dolly()
	zone("Supplies",false)
	_supplies()
	bake()

func _walls() -> void:
	# Return above the lower roof of the neighbouring light bay.
	box(Vector3(7.10,5.75,0),Vector3(0.16,1.50,11.16),WALL,Finish.CONCRETE)
	shade(Vector3(7.19,5.0,0),1.25,11.5,0.44,Vector3(0,0,-PI/2))
	for row: Array in [[0,1.25,LOWER],[1.25,1.42,ORANGE],[1.42,1.48,DARK],[1.48,6.5,WALL]]:
		var y: float = (row[0]+row[1])*0.5
		var h: float = row[1]-row[0]
		box(Vector3(12.58,y,-5.58),Vector3(11.02,h,0.16),row[2],Finish.CONCRETE)
		box(Vector3(18.08,y,0),Vector3(0.16,h,11.3),row[2],Finish.CONCRETE)
	barrier(Vector3(12.58,3.25,-5.6),Vector3(11.02,6.5,0.2))
	barrier(Vector3(18.08,3.25,0),Vector3(0.16,6.5,11.3))
	box(Vector3(12.58,0.09,-5.46),Vector3(11.02,0.18,0.08),DARK)
	box(Vector3(17.96,0.09,0),Vector3(0.08,0.18,11),DARK)
	for x: float in [7.28,17.87]:
		for z: float in [-5.3,-2.62,0.0,2.72,5.32]:
			box(Vector3(x,3.25,z),Vector3(0.17,6.5,0.19),IRON,Finish.STEEL)
			box(Vector3(x,0.62,z),Vector3(0.22,1.24,0.23),DARK)
			for s: float in SIDES:
				box(Vector3(x+0.086*s,3.25,z),Vector3(0.035,6.5,0.25),IRON)
		box(Vector3(x,4.96,0),Vector3(0.26,0.21,10.76),IRON)
		box(Vector3(x,5.07,0),Vector3(0.13,0.07,10.76),STEEL,Finish.STEEL)
	for z: float in [-4.02,-1.37,1.37,4.02]:
		box(Vector3(17.97,4.0,z),Vector3(0.11,1.48,2.3),DARK)
		for i: int in 4:
			box(Vector3(17.904,4.0,z+(i-1.5)*0.55),Vector3(0.04,1.34,0.51),Color("#cae4ed"),Finish.LIGHT)
		box(Vector3(17.857,3.85,z),Vector3(0.05,0.045,2.24),IRON)
		box(Vector3(17.825,3.26,z),Vector3(0.17,0.07,2.35),STEEL,Finish.STEEL)
	box(Vector3(11,3.58,-5.40),Vector3(6,1.44,0.13),DARK)
	box(Vector3(11,2.88,-5.32),Vector3(6,0.06,0.028),ORANGE)
	lettering("PESADOS   /   AGRÍCOLAS",Vector3(11,3.75,-5.31),0.50)
	lettering("BOX   02     •     CORUCHE",Vector3(11,3.25,-5.31),0.26,ORANGE)
	shade(Vector3(12.58,5.98,-5.49),15,1.7,0.5,FORWARD)
	shade(Vector3(17.975,5.89,0),1.55,11.5,0.52,AXLE)
	shade(Vector3(17.975,0,0),1.92,12,0.52,AXLE)
	for s: float in SIDES:
		box(Vector3(11+s*3.1,1.37,-5.25),Vector3(0.15,2.74,0.15),DARK)
		for i: int in 5:
			box(Vector3(11+s*3.1,0.32+i*0.49,-5.25),Vector3(0.16,0.22,0.16),YELLOW)
		shadow(11+s*3.1,-5.24,0.73,0.70)

func _ceiling() -> void:
	box(Vector3(12.55,6.57,0),Vector3(11.4,0.14,11.72),Color("#737e85"))
	for i: int in 35:
		box(Vector3(7.36+i*0.31,6.475,0),Vector3(0.05,0.05,11.41),STEEL,Finish.STEEL)
	for z: float in [-5.3,-2.62,0.0,2.72,5.32]:
		box(Vector3(12.58,6.35,z),Vector3(10.73,0.15,0.20),IRON,Finish.STEEL)
		box(Vector3(12.58,5.88,z),Vector3(10.73,0.08,0.10),DARK)
		for i: int in 14:
			var rise: float = 0.55 if i % 2 == 0 else -0.55
			box(Vector3(i*0.76+7.64,6.11,z),Vector3(0.89,0.05,0.05),IRON,Finish.STEEL,Vector3(0,0,rise))
	for x: float in [9.18,12.58,15.98]:
		for z: float in [-4.02,-1.37,1.37,4.02]:
			for s: float in SIDES:
				drum(Vector3(x+s*0.84,6.0,z),0.014,1.0,IRON)
				box(Vector3(x,5.44,z+s*0.063),Vector3(2.07,0.043,0.053),WHITE,Finish.LIGHT)
			box(Vector3(x,5.5,z),Vector3(2.15,0.084,0.23),STEEL,Finish.STEEL)
	# Overhead travelling beam parked over the service side.
	box(Vector3(12.58,5.16,-2.72),Vector3(10.76,0.29,0.35),YELLOW)
	for x: float in [7.29,17.87]:
		box(Vector3(x,5.19,-2.72),Vector3(0.39,0.25,1.45),DARK)
	var hoist := Vector3(14.86,4.95,-2.72)
	box(hoist,Vector3(0.72,0.4,0.52),DARK)
	drum(hoist+Vector3.BACK*0.29,0.177,0.18,YELLOW,FORWARD)
	for s: float in SIDES:
		rod(hoist+Vector3(0.14*s,0,0),hoist+Vector3(0.04*s,-1.02,0),0.012,BLACK)
	drum(hoist+Vector3.DOWN*1.07,0.114,0.14,YELLOW,FORWARD)
	var tip := hoist+Vector3.DOWN*1.17
	for i: int in 8:
		var arc := i*0.56
		var point := hoist+Vector3(0.089*sin(arc),-1.27+0.089*cos(arc),0)
		rod(tip,point,0.024,STEEL)
		tip = point

func _entry() -> void:
	# Open shutter, with the same fascia and fluted steel as the light bay.
	for panel: Vector2 in [Vector2(7.07,8.52),Vector2(13.48,18.12)]:
		var w := panel.y-panel.x
		var x := (panel.x+panel.y)*0.5
		box(Vector3(x,2.39,5.58),Vector3(w,4.78,0.16),WALL,Finish.CONCRETE)
		barrier(Vector3(x,2.39,5.62),Vector3(w,4.78,0.27))
		box(Vector3(x,0.48,5.68),Vector3(w,0.96,0.12),LOWER)
		box(Vector3(x,0.98,5.68),Vector3(w,0.10,0.13),ORANGE)
		shadow(x,5.91,w*1.3,1.2)
	box(Vector3(12.67,5.725,5.818),Vector3(10.89,1.93,0.42),DARK)
	box(Vector3(12.67,6.71,5.842),Vector3(10.99,0.098,0.49),ORANGE)
	box(Vector3(12.67,4.775,6.042),Vector3(10.94,0.083,0.058),ORANGE)
	lettering("PESADOS  E  AGRÍCOLAS",Vector3(11.31,5.77,6.05),0.70)
	for i: int in 17:
		box(Vector3(14.91+0.177*i,5.74,6.03),Vector3(0.055,1.79,0.051),IRON,Finish.STEEL)
	box(Vector3(15.8,2.86,5.72),Vector3(3.49,1.52,0.16),DARK)
	lettering(Brand.NAME,Vector3(15.8,3.05,5.811),0.566)
	lettering("CORUCHE   •   DESDE 2013",Vector3(15.8,2.55,5.811),0.258,ORANGE)
	for s: float in SIDES:
		var x := 11.0+2.6*s
		box(Vector3(x,2.39,5.848),Vector3(0.31,4.78,0.341),ORANGE)
		box(Vector3(x,2.39,5.412),Vector3(0.15,4.78,0.13),IRON)
		lettering("02",Vector3(x,4.22,6.029),0.236)
		drum(Vector3(x,0.52,6.4),0.089,1.04,YELLOW)
		drum(Vector3(x,0.049,6.4),0.17,0.098,BLACK)
		for i: int in 3:
			drum(Vector3(x,0.58+0.2*i,6.4),0.092,0.092,BLACK)
		barrier(Vector3(x,0.54,6.4),Vector3(0.22,1.08,0.22))
	for i: int in 3:
		box(Vector3(11,4.84+i*0.26,5.49),Vector3(5,0.249,0.11),STEEL,Finish.STEEL)
	for x: float in [7.84,14.24,17.28]:
		box(Vector3(x,4.37,5.93),Vector3(0.63,0.19,0.54),DARK)
		box(Vector3(x,4.266,5.98),Vector3(0.58,0.027,0.33),WHITE,Finish.LIGHT)
	# Access between the halls, 2.2 m wide and 2.53 m high.
	for z: float in [2.95,5.24]:
		box(Vector3(7.08,1.28,z),Vector3(0.244,2.56,0.106),ORANGE)
	box(Vector3(7.08,2.55,4.095),Vector3(0.244,0.10,2.4),ORANGE)
	for s: float in SIDES:
		box(Vector3(7.08+0.33*s,2.67,4.095),Vector3(0.092,0.37,2.17),DARK)
		var heading := "PESADOS   /   02" if s < 0 else "LIGEIROS   /   01"
		lettering(heading,Vector3(7.08+0.385*s,2.67,4.095),0.246,WHITE,s*PI/2)

func _lane() -> void:
	box(Vector3(12.52,-0.08,0),Vector3(11.04,0.16,11.24),Color("#798288"),Finish.CONCRETE)
	box(Vector3(11,0.001,0),Vector3(4.44,0.002,9.12),Color("#637077"),Finish.CONCRETE)
	for x: float in [8,10,12,14,16]:
		box(Vector3(x,0.002,0),Vector3(0.008,0.001,11.12),LOWER)
	for z: float in [-4,-2,0,2,4]:
		box(Vector3(12.5,0.002,z),Vector3(11,0.001,0.008),LOWER)
	for s: float in SIDES:
		box(Vector3(11+s*2.22,0.005,0),Vector3(0.074,0.005,9.12),YELLOW)
		box(Vector3(11,0.005,s*4.56),Vector3(4.52,0.005,0.075),YELLOW)
		for i: int in 7:
			box(Vector3(11+s*(2.08-i*0.16),0.007,4.36),Vector3(0.078,0.003,0.295),YELLOW,Finish.PAINT,Vector3(0,s*0.52,0))
		for i: int in 10:
			box(Vector3(11+s*2.22,0.004,i*0.59+4.94),Vector3(0.073,0.004,0.34),WHITE)
		for i: int in 5:
			shadow(11+s*(0.92+i*0.046),3.12,0.077,9.0,0.145)
	shadow(12.65,-5.55,17,1.88,0.53)
	shadow(18,0,1.7,18,0.6)
	shadow(11,0,3.98,7.36,0.78)
	shadow(11,0,2.41,5.89,0.51)
	box(Vector3(11,0.003,5.03),Vector3(4.8,0.008,0.23),DARK)
	for i: int in 60:
		box(Vector3(i*0.08+8.64,0.01,5.03),Vector3(0.026,0.008,0.21),STEEL,Finish.STEEL)


func _changer() -> void:
	# The horizontal chuck, jaws and carriage are parked clear of the aisle.
	var stand := Vector3(CHUCK.x,0,CHUCK.z)
	barrier(stand+Vector3(0.52,0.82,0),Vector3(2.35,1.64,2.52))
	shadow(16.32,CHUCK.z,4.32,3.98,0.78)
	box(stand+Vector3(0.53,0.076,0),Vector3(2.26,0.152,2.32),DARK)
	box(stand+Vector3(0.52,0.168,0),Vector3(2.18,0.053,2.24),IRON,Finish.STEEL)
	for s: float in SIDES:
		box(stand+Vector3(0.55,0.202,s*1.07),Vector3(2.19,0.04,0.10),ORANGE)
		box(stand+Vector3(0.23,0.205,s*0.49),Vector3(1.59,0.033,0.116),STEEL,Finish.STEEL)
		for x: float in [-0.46,1.51]:
			drum(stand+Vector3(x,0.215,s*1.07),0.033,0.024,DARK)
	var motor := CHUCK+Vector3(1.15,0,0)
	box(motor+Vector3(0,-0.226,0),Vector3(0.83,1.21,1.02),ORANGE)
	box(motor+Vector3(0,0.386,0),Vector3(0.89,0.094,1.07),DARK)
	box(motor+Vector3(0,-0.245,0.519),Vector3(0.68,0.52,0.07),IRON)
	for i: int in 6:
		box(motor+Vector3(0,-0.06-0.055*i,0.562),Vector3(0.45,0.028,0.025),BLACK)
	box(motor+Vector3(-0.15,0.56,0),Vector3(0.36,0.26,0.65),IRON)
	for s: float in SIDES:
		drum(motor+Vector3(-0.153,0.723,s*0.172),0.064,0.118,STEEL)
		rod(motor+Vector3(-0.153,0.75,s*0.172),motor+Vector3(0.303,0.38,0.251*s),0.026,BLACK)
	drum(CHUCK+Vector3(0.55,0,0),0.32,0.42,BLUE,AXLE)
	for i: int in 5:
		drum(CHUCK+Vector3(0.397+i*0.066,0,0),0.332,0.016,DARK,AXLE)
	drum(CHUCK+Vector3(0.24,0,0),0.102,0.39,STEEL,AXLE)
	drum(CHUCK+Vector3(0.075,0,0),0.224,0.094,DARK,AXLE)
	drum(CHUCK,0.139,0.081,STEEL,AXLE)
	drum(CHUCK+Vector3.LEFT*0.051,0.077,0.065,BLACK,AXLE)
	for i: int in 4:
		var theta := PI/4+i*PI/2
		var axis := Vector3(0,cos(theta),sin(theta))
		box(CHUCK+axis*0.212,Vector3(0.163,0.249,0.109),ORANGE,Finish.PAINT,Vector3(theta,0,0))
		box(CHUCK+axis*0.316+Vector3.LEFT*0.076,Vector3(0.21,0.09,0.115),STEEL,Finish.STEEL,Vector3(theta,0,0))
		drum(CHUCK+axis*0.203+Vector3.LEFT*0.085,0.037,0.024,WHITE,AXLE)
	# Sliding tool arm with a brass tip and bead-breaking disc.
	var tool := stand+Vector3(-0.302,0.235,0.942)
	box(tool,Vector3(0.476,0.126,0.295),BLUE)
	box(tool+Vector3.UP*0.48,Vector3(0.189,0.89,0.203),ORANGE)
	drum(tool+Vector3.UP*1.013,0.065,0.33,WHITE)
	box(tool+Vector3.UP*1.19,Vector3(0.235,0.19,0.256),IRON)
	drum(tool+Vector3(-0.048,1.19,-0.187),0.151,0.063,STEEL,FORWARD)
	rod(tool+Vector3(0,1.19,0.06),tool+Vector3(0,1.223,0.39),0.041,DARK)
	rod(tool+Vector3(0,1.223,0.39),tool+Vector3(0,1.133,0.412),0.041,YELLOW)
	drum(tool+Vector3(-0.12,0.592,0),0.095,0.056,DARK,AXLE)
	# Floor-mounted operator controls.
	var panel := stand+Vector3(-0.53,0,-1.47)
	barrier(panel+Vector3.UP*0.50,Vector3(0.47,1.0,0.58))
	shadow(panel.x,panel.z,0.99,1.04)
	box(panel+Vector3.UP*0.036,Vector3(0.421,0.072,0.54),DARK)
	box(panel+Vector3.UP*0.46,Vector3(0.12,0.87,0.142),ORANGE)
	box(panel+Vector3.UP*0.87,Vector3(0.361,0.18,0.549),IRON)
	for s: float in SIDES:
		drum(panel+Vector3(0,1.037,0.17*s),0.018,0.194,STEEL)
		oval(panel+Vector3(0,1.139,0.17*s),Vector3.ONE*0.083,BLACK)
	drum(panel+Vector3(-0.06,0.985,0),0.062,0.044,YELLOW)
	drum(panel+Vector3(-0.06,1.017,0),0.044,0.046,Color("#de252b"))
	rod(panel+Vector3(0.09,0.072,0),stand+Vector3(-0.34,0.092,-1.02),0.023,BLACK)
	_wall_label("DESMONTADORA HIDRÁULICA",CHUCK.z,3.53)
	_service_box(14.86,17.72,CHUCK.z,1.96)

func _wall_label(title: String,z: float,width: float) -> void:
	box(Vector3(17.68,2.354,z),Vector3(0.16,0.52,width),DARK)
	box(Vector3(17.591,2.354,z-width*0.5+0.078),Vector3(0.025,0.52,0.155),ORANGE)
	lettering(title,Vector3(17.582,2.354,z+0.08),0.253,WHITE,-PI/2)
	for s: float in SIDES:
		box(Vector3(17.86,2.36,z+s*width*0.36),Vector3(0.25,0.11,0.09),IRON)

func _service_box(left: float,right: float,z: float,half_depth: float) -> void:
	var width := right-left
	for s: float in SIDES:
		box(Vector3((left+right)*0.5,0.005,z+s*half_depth),Vector3(width,0.004,0.054),YELLOW)
	box(Vector3(left,0.005,z),Vector3(0.054,0.004,2*half_depth),YELLOW)

func _dolly() -> void:
	_wall_label("ELEVADOR DE RODAS",DOLLY.z,2.88)
	_service_box(14.86,16.98,DOLLY.z,0.86)
	# The barrier moves out of play when the trolley is taken.
	var trolley := preload("res://src/workshop/trolley.gd").new()
	trolley.name = "WheelTrolley"
	trolley.position = DOLLY
	add_child(trolley)
	var body := StaticBody3D.new()
	trolley.add_child(body)
	var bounds := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.04,1.14,1.13)
	bounds.shape = shape
	bounds.position.y = 0.57
	body.add_child(bounds)
	trolley.visibility_changed.connect(func() -> void:
		bounds.set_deferred("disabled",not trolley.visible))

func _supplies() -> void:
	# Racks for commercial sizes, with a compressed-air hose reel.
	var shelf := Vector3(15.91,0,-4.76)
	shadow(shelf.x,shelf.z,5.05,2.35)
	barrier(shelf+Vector3.UP*1.4,Vector3(3.19,2.8,1.19))
	for s: float in SIDES:
		for t: float in SIDES:
			box(shelf+Vector3(s*1.57,1.436,t*0.50),Vector3(0.077,2.872,0.085),IRON)
	for i: int in 3:
		var h := 0.098+i*1.363
		box(shelf+Vector3.UP*h,Vector3(3.21,0.095,1.08),ORANGE)
		if i == 2:
			break
		for j: int in 8-i*2:
			_place("StockTyre",Finish.RUBBER,shelf+Vector3(-1.30+j*0.37,h+0.568,0),Vector3(1.65,1.5,1.65),Color("#252930"),AXLE)
		box(shelf+Vector3(0,h,0.547),Vector3(0.82,0.109,0.021),WHITE)
		lettering("315 / 80 R22.5",shelf+Vector3(0,h,0.562),0.082,DARK)
	lettering("PNEUS   /   PESADOS",shelf+Vector3(0,3.09,0.31),0.26,WHITE)
	box(shelf+Vector3(0,3.09,0.26),Vector3(3.18,0.51,0.07),DARK)
	drum(Vector3(17.68,2.94,0),0.044,10.8,Color("#25bbd7"),FORWARD)
	var hub := Vector3(17.56,1.79,0.822)
	drum(hub,0.328,0.46,BLUE,AXLE)
	for s: float in SIDES:
		drum(hub+Vector3.RIGHT*0.15*s,0.424,0.078,ORANGE,AXLE)
	for i: int in 5:
		drum(hub+Vector3.RIGHT*0.048*(i-2),0.345,0.043,BLACK,AXLE)
	rod(hub+Vector3(0,0,0.327),hub+Vector3(0,-1.33,0.327),0.022,BLACK)
	drum(hub+Vector3(0,-1.33,0.327),0.041,0.15,YELLOW)
	barrier(hub,Vector3(0.49,0.79,0.83))
	var tyres := Vector3(16.19,0,4.51)
	shadow(tyres.x,tyres.z,5.54,2.62)
	barrier(tyres+Vector3.UP*0.86,Vector3(2.44,1.72,1.89))
	for i: int in 4:
		var centre := tyres+Vector3.RIGHT*(i-1.5)*0.586
		_agricultural_tyre(centre+Vector3.UP*0.866)
	for s: float in SIDES:
		box(tyres+Vector3.FORWARD*s*0.446+Vector3.UP*0.064,Vector3(2.56,0.128,0.119),YELLOW)

func _agricultural_tyre(centre: Vector3) -> void:
	_place("StockTyre",Finish.RUBBER,centre,Vector3(2.59,2.65,2.59),Color("#23282c"),AXLE)
	# Paired chevron lugs on each of the 16 faces of the casing.
	for i: int in 16:
		var turn := Basis(Vector3.RIGHT,TAU*(i+0.5)/16)
		for s: float in SIDES:
			var tread := centre+turn*Vector3(0.117*s,0.826,0)
			var angle := (turn*Basis(Vector3.UP,0.56*s)).get_euler()
			box(tread,Vector3(0.296,0.079,0.103),Color("#292f34"),Finish.RUBBER,angle)
