extends "res://src/workshop/geometry.gd"

const Brand := preload("res://src/config/brand.gd")
const WALL := Color("#d6dad9")
const LOWER := Color("#4c5961")
const TILE := Color("#787f83")
const AIR := Color("#25bbd7")
const SIDES := [-1.0, 1.0]
const HeavyBay := preload("res://src/workshop/heavy_bay.gd")
const Diagnostics := preload("res://src/workshop/diagnostics.gd")

var heavy_bay := HeavyBay.new()
var diagnostics := Diagnostics.new()

func _ready() -> void:
	begin()
	_daylight()
	_shell()
	_roof()
	zone("Slab", false)
	_floor()
	zone("Exterior")
	_facade()
	_forecourt()
	zone("Lift")
	_lift()
	zone("Stations", false)
	_machines()
	zone("Desk")
	_reception()
	zone("Stock", false)
	_shapes["StockTyre"] = _stock_tyre_mesh()
	_storage()
	_bench()
	zone("Detail", false)
	_details()
	bake()
	heavy_bay.name = "HeavyBay"
	heavy_bay.stock_mesh = _shapes["StockTyre"]
	add_child(heavy_bay)
	diagnostics.name = "DiagnosticStations"
	add_child(diagnostics)

func set_alignment(active: bool) -> void:
	diagnostics.set_alignment(active)

func set_trolley_taken(taken: bool) -> void:
	heavy_bay.get_node("WheelTrolley").visible = not taken

func _daylight() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	world.environment = env
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("#2d7fc0")
	sky.sky_horizon_color = Color("#ddedf2")
	sky.sky_curve = 0.26
	sky.ground_horizon_color = Color("#cdd0c9")
	sky.ground_bottom_color = Color("#4b4d51")
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a3b6cd")
	env.ambient_light_energy = 0.65
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-29, 24, 0)
	sun.light_color = Color("#ffebc9")
	sun.light_energy = 0.79
	sun.shadow_enabled = true
	sun.shadow_bias = 0.10
	sun.shadow_normal_bias = 0.60
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 24
	add_child(sun)
	_lamp(Vector3(-3.9,3.35,1.3),Color("#ffefd4"),2.04,5.6)
	_lamp(Vector3(3.55,3.2,0.12),Color("#ccedff"),1.95,6.1)
	_lamp(Vector3(0,3,-3.25),Color("#eaf7ff"),1.25,4.6)
	_lamp(Vector3(9.61,4.31,1.1),Color("#fff0df"),2.53,7.3)
	_lamp(Vector3(14.03,4.15,-1.7),Color("#daeeff"),2.92,7.8)

func _lamp(at: Vector3, color: Color, strength: float, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.position = at
	lamp.light_energy = strength
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.25
	add_child(lamp)

func _shell() -> void:
	var sections := [
		[0.0,1.25,LOWER], [1.25,1.42,ORANGE], [1.42,1.48,DARK],
		[1.48,5.0,WALL]
	]
	for row: Array in sections:
		var y: float = (row[0]+row[1])*0.5
		var h: float = row[1]-row[0]
		box(Vector3(0,y,-5.58), Vector3(14,h,0.16), row[2],Finish.CONCRETE)
		for s: float in SIDES:
			if s < 0:
				box(Vector3(-7.08,y,0),Vector3(0.16,h,11.3),row[2],Finish.CONCRETE)
			else:
				# Keep the aisle between the two workshops open at floor level.
				box(Vector3(7.08,y,-1.325),Vector3(0.16,h,8.65),row[2],Finish.CONCRETE)
				box(Vector3(7.08,y,5.425),Vector3(0.16,h,0.45),row[2],Finish.CONCRETE)
			box(Vector3(5.25*s,y,5.58),Vector3(3.5,h,0.16),row[2],Finish.CONCRETE)
	box(Vector3(7.08,3.75,4.1),Vector3(0.16,2.50,2.2),WALL,Finish.CONCRETE)
	barrier(Vector3(7.1,2.5,-1.325),Vector3(0.2,5,8.65))
	barrier(Vector3(7.1,2.5,5.425),Vector3(0.2,5,0.45))
	barrier(Vector3(-7.1,2.5,0),Vector3(0.2,5,11.6))
	box(Vector3(0,4.37,5.58),Vector3(7,1.26,0.16),WALL)
	barrier(Vector3(0,2.5,-5.6),Vector3(14.4,5,0.2))
	box(Vector3(0,0.085,-5.47),Vector3(14,0.17,0.06),DARK)
	for s: float in SIDES:
		barrier(Vector3(5.25*s,2.5,5.58),Vector3(3.5,5,0.16))
		box(Vector3(6.96*s,0.085,-1.25 if s > 0 else 0.0),Vector3(0.08,0.17,8.5 if s > 0 else 11),DARK)
		for z: float in [-5.37,-2.75,0.0,2.75,5.37]:
			box(Vector3(6.92*s,2.5,z),Vector3(0.16,5.0,0.16),IRON,Finish.STEEL)
		for z: float in [-4.02,-1.37,1.37,4.02]:
			if s > 0:
				continue
			box(Vector3(6.955*s,3.59,z),Vector3(0.11,1.28,2.3),DARK)
			for i: int in 4:
				box(Vector3(6.89*s,3.59,z+(i-1.5)*0.55),Vector3(0.04,1.14,0.51),Color("#cae4ed"),Finish.LIGHT)
			box(Vector3(6.845*s,3.43,z),Vector3(0.05,0.045,2.24),IRON)
			box(Vector3(6.81*s,2.91,z),Vector3(0.17,0.07,2.35),STEEL,Finish.STEEL)
		# Compressed-air ring and roller shutter runners.
		drum(Vector3(6.78*s,2.68,0),0.032,10.82,AIR,FORWARD)
		box(Vector3(3.52*s,1.92,5.42),Vector3(0.14,3.84,0.14),IRON,Finish.STEEL)
		box(Vector3(3.52*s,3.82,3.2),Vector3(0.12,0.12,4.5),STEEL,Finish.STEEL)
		for z: float in [1.02,3.34]:
			box(Vector3(3.52*s,4.35,z),Vector3(0.04,1.15,0.04),IRON)
	drum(Vector3(0,2.68,-5.3),0.032,13.54,AIR,AXLE)
	for i: int in 12:
		box(Vector3(0,3.82,5.23-i*0.36), Vector3(6.9,0.075,0.35),STEEL,Finish.STEEL)
	box(Vector3(0,3.76,5.43),Vector3(7,0.09,0.08),DARK)
	box(Vector3(0,3.7,-5.4),Vector3(6.4,1.54,0.14),DARK)
	box(Vector3(0,3.0,-5.32),Vector3(6.4,0.07,0.03),ORANGE)
	_brand_sign(Vector3(0,3.85,-5.30),0.89)

func _brand_sign(at: Vector3, factor: float) -> void:
	for i: int in 3:
		box(at+Vector3(-2.16+0.25*i,0,0)*factor,Vector3(0.15,0.56,0.028)*factor,ORANGE,Finish.PAINT,Vector3(0,0,-0.36))
	lettering(Brand.NAME,at+Vector3.RIGHT*factor*0.56,0.84*factor)
	lettering(Brand.TAGLINE,at+Vector3.DOWN*factor*0.53,0.285*factor,ORANGE)

func _roof() -> void:
	box(Vector3(0,5.06,0),Vector3(14.6,0.13,11.72),Color("#727b81"))
	for i: int in 48:
		box(Vector3(i*0.3-7,4.975,0),Vector3(0.05,0.05,11.41),STEEL,Finish.STEEL)
	for z: float in [-5.27,-2.75,0.0,2.75,5.27]:
		box(Vector3(0,4.85,z),Vector3(14,0.14,0.18),IRON,Finish.STEEL)
		box(Vector3(0,4.42,z),Vector3(14,0.08,0.10),DARK)
		for i: int in 18:
			var rise: float = 0.51 if i % 2 == 0 else -0.51
			box(Vector3(i*0.77-6.545,4.64,z),Vector3(0.87,0.045,0.045),IRON,Finish.STEEL,Vector3(0,0,rise))
	for x: float in [-4.7,0.0,4.7]:
		for z: float in [-4.02,-1.37,1.37,4.02]:
			if x == 0 and z > 0:
				continue
			for s: float in SIDES:
				drum(Vector3(x+s*0.96,4.52,z),0.014,0.94,IRON)
				box(Vector3(x,4.006,z+s*0.063),Vector3(2.42,0.043,0.053),Color("#f8fcff"),Finish.LIGHT)
			box(Vector3(x,4.064,z),Vector3(2.5,0.084,0.23),STEEL,Finish.STEEL)

func _floor() -> void:
	barrier(Vector3(4.5,-0.16,3.5),Vector3(29,0.32,19))
	box(Vector3(0,-0.08,0),Vector3(14,0.16,11.24),TILE,Finish.CONCRETE)
	box(Vector3(0,0.001,0),Vector3(4.53,0.002,6.2),Color("#68757a"),Finish.CONCRETE)
	for x: float in [-6,-4,-2,0,2,4,6]:
		box(Vector3(x,0.002,0),Vector3(0.008,0.001,11.12),LOWER)
	for z: float in [-4,-2,0,2,4]:
		box(Vector3(0,0.002,z),Vector3(14,0.001,0.008),LOWER)
	for s: float in SIDES:
		box(Vector3(s*2.26,0.005,0),Vector3(0.075,0.004,6.2),YELLOW)
		box(Vector3(0,0.005,s*3.1),Vector3(4.6,0.004,0.075),YELLOW)
		for i: int in 7:
			box(Vector3(s*(2.14-i*0.16),0.007,2.91),Vector3(0.078,0.003,0.295),YELLOW,Finish.PAINT,Vector3(0,s*0.52,0))
		for i: int in 10:
			box(Vector3(s*1.42,0.004,i*0.23+3.32),Vector3(0.076,0.004,0.124),WHITE)
		for i: int in 4:
			shadow(s*(0.756+i*0.044),2.72,0.065,6.9,0.14)
	shadow(0,-5.55,23,1.63,0.5)
	shadow(0,0,3.32,6.25,0.78)
	shadow(0,0,2.13,5.13,0.55)
	for s: float in SIDES:
		shadow(7*s,0,1.7,18,0.6)
		shadow(5.24*s,5.5,5.6,1.3)
	# Recessed drain with transverse slats.
	box(Vector3(0,0.003,4.67),Vector3(5.8,0.008,0.23),DARK)
	for i: int in 96:
		box(Vector3(i*0.06-2.85,0.01,4.67),Vector3(0.023,0.008,0.21),STEEL,Finish.STEEL)


func _lift() -> void:
	for s: float in SIDES:
		var x := 1.66*s
		shadow(x,-0.36,1.26,1.4)
		barrier(Vector3(x,1.7,-0.36), Vector3(0.39,3.4,0.47))
		box(Vector3(x,0.035,-0.36),Vector3(0.54,0.07,0.64),DARK,Finish.STEEL)
		box(Vector3(x,1.77,-0.36),Vector3(0.31,3.48,0.36),ORANGE)
		box(Vector3(x,3.5,-0.36),Vector3(0.34,0.08,0.4),IRON,Finish.STEEL)
		box(Vector3(x-s*0.16,1.8,-0.36),Vector3(0.03,3.28,0.23),DARK)
		drum(Vector3(x-s*0.19,1.8,-0.36),0.032,3.33,WHITE)
		box(Vector3(x-s*0.22,0.48,-0.36),Vector3(0.16,0.46,0.28),IRON,Finish.STEEL)
		box(Vector3(x,2.1,-0.175),Vector3(0.206,1.12,0.034),DARK)
		for j: int in 3:
			box(Vector3(x,2.36-j*0.09,-0.155),Vector3(0.16,0.045,0.01),ORANGE,Finish.PAINT,Vector3(0,0,0.44))
		lettering("3.5 T",Vector3(x,1.76,-0.153),0.085)
		box(Vector3(x,1.19,-0.13),Vector3(0.215,0.33,0.14),IRON,Finish.STEEL)
		for i: int in 3:
			drum(Vector3(x,1.1+i*0.09,-0.043),0.032,0.045,[Color.RED,YELLOW,Color.LIME_GREEN][i],FORWARD,Finish.PAINT)
		for k: float in SIDES:
			drum(Vector3(x-s*0.21,0.09,-0.36+k*0.26),0.035,0.04,STEEL)
			drum(Vector3(x+s*0.21,0.09,-0.36+k*0.26),0.035,0.04,STEEL)
			var start := Vector3(x-s*0.24,0.312,-0.36+k*0.11)
			var end := Vector3(s*0.73,0.312,k*0.79)
			var angle := Vector3(0,(end-start).signed_angle_to(Vector3.RIGHT, Vector3.DOWN),0)
			box((start+end)*0.5,Vector3(start.distance_to(end),0.105,0.13),YELLOW,Finish.PAINT,angle)
			drum(start,0.073,0.13,IRON)
			drum(end+Vector3.UP*0.056,0.073,0.073,BLACK)
	box(Vector3(0,3.49,-0.36),Vector3(3.35,0.11,0.18),IRON,Finish.STEEL)
	box(Vector3(0,3.495,-0.265),Vector3(1.38,0.25,0.04),ORANGE)
	lettering("BOX    01",Vector3(0,3.495,-0.241),0.22)

func _machines() -> void:
	# Changer turntable and four clamps, tyre axis is vertical.
	var c := Vector3(5.64,0,-0.85)
	shadow(c.x,c.z,2.4,1.9,0.84)
	_machine_label("DESMONTADORA", c.z)
	_machine_base(c)
	box(c+Vector3(0.43,0.85,0),Vector3(0.18,1.62,0.16),ORANGE)
	box(c+Vector3(0.22,1.62,0),Vector3(0.58,0.13,0.16),DARK)
	box(c+Vector3(0.25,1.59,0),Vector3(0.13,0.19,0.20),ORANGE)
	drum(c+Vector3(0.05,1.5,0),0.026,0.58,WHITE)
	drum(c+Vector3(0.05,1.8,0),0.058,0.05,BLACK)
	box(c+Vector3(0.104,1.219,0),Vector3(0.154,0.056,0.042),STEEL,Finish.STEEL)
	drum(c+Vector3(0,0.822,0),0.124,0.17,IRON)
	drum(c+Vector3(0,0.903,0),0.30,0.042,STEEL)
	for s: float in SIDES:
		for t: float in SIDES:
			box(c+Vector3(0.127*s,0.931,0.127*t),Vector3(0.177,0.028,0.062),IRON,Finish.STEEL,Vector3(0,-s*t*PI/4,0))
			box(c+Vector3(0.15*s,0.959,0.15*t),Vector3(0.044,0.056,0.05),WHITE,Finish.STEEL)
	for i: int in 3:
		box(c+Vector3(-0.385,0.088,i*0.14-0.14),Vector3(0.19,0.058,0.085),DARK,Finish.RUBBER,Vector3(0,0,0.39))
	# Horizontal spindle and raised protective hood.
	var b := Vector3(5.88,0,1.45)
	shadow(5.7,b.z,2.6,2.1,0.84)
	_machine_label("EQUILIBRADORA",b.z)
	_machine_base(b)
	barrier(b+Vector3(-0.74,0.91,0),Vector3(0.4,0.51,0.66))
	box(b+Vector3(0,0.817,0),Vector3(0.71,0.22,0.76),IRON)
	drum(b+Vector3(-0.40,0.91,0),0.153,0.17,DARK,AXLE)
	drum(b+Vector3(-0.63,0.91,0),0.039,0.46,WHITE,AXLE)
	drum(b+Vector3(-0.91,0.91,0),0.031,0.11,STEEL,AXLE)
	for i: int in 12:
		var a := i*0.159-0.69
		box(b+Vector3(-0.57,1.02+cos(a)*0.46,sin(a)*0.46+0.14),Vector3(0.46,0.04,0.078),DARK,Finish.RUBBER,Vector3(a,0,0))
	rod(b+Vector3(-0.36,0.84,0.28),b+Vector3(-0.44,1.21,0.54),0.025,STEEL)
	box(b+Vector3(0.21,1.35,0),Vector3(0.088,0.88,0.10),BLACK)
	box(b+Vector3(0.12,1.785,0),Vector3(0.11,0.39,0.64),DARK)
	box(b+Vector3(0.061,1.78,0),Vector3(0.008,0.313,0.58),BLACK)
	lettering("AUTO  •  16″",b+Vector3(0.05,1.79,0),0.095,Color("#91ffe6"),-PI/2)
	for i: int in 4:
		drum(b+Vector3(0,0.97,-0.24+0.105*i),0.038,0.093,STEEL)
	# Pneumatic couplings, overhead line, coiled hose.
	drum(Vector3(6.78,1.91,-2.04),0.031,1.6,AIR)
	drum(Vector3(6.78,1.32,-2.04),0.052,0.18,YELLOW)
	_coil(Vector3(6.73,1.13,-2.04),0.265,ORANGE)
	rod(Vector3(6.65,0.86,-2.04),c+Vector3(0.44,0.18,-0.26),0.021,DARK)

func _machine_base(at: Vector3) -> void:
	barrier(at+Vector3(0,0.68,0),Vector3(1.1,1.36,0.93))
	box(at+Vector3(0,0.065,0),Vector3(0.75,0.13,0.75),BLACK)
	box(at+Vector3(0,0.413,0),Vector3(0.66,0.625,0.7),ORANGE)
	box(at+Vector3(0,0.732,0),Vector3(0.69,0.07,0.72),DARK)
	box(at+Vector3(-0.332,0.47,0),Vector3(0.012,0.24,0.56),DARK)
	lettering(Brand.NAME,at+Vector3(-0.34,0.47,0),0.088,WHITE,-PI/2)
	for i: int in 5:
		box(at+Vector3(-0.332,0.222,i*0.05-0.1),Vector3(0.02,0.096,0.018),IRON)

func _machine_label(title: String, z: float) -> void:
	box(Vector3(6.87,2.275,z),Vector3(0.1,0.42,2.09),DARK)
	box(Vector3(6.81,2.275,z-0.983),Vector3(0.03,0.42,0.123),ORANGE)
	lettering(title,Vector3(6.81,2.275,z+0.06),0.246,WHITE,-PI/2)
	box(Vector3(4.73,0.005,z),Vector3(0.055,0.004,1.47),YELLOW)
	for s: float in SIDES:
		box(Vector3(5.49,0.005,z+s*0.735),Vector3(1.57,0.004,0.055),YELLOW)

func _coil(at: Vector3, radius: float, color: Color) -> void:
	var start := at + Vector3.UP*radius
	for i: int in range(1,49):
		var angle := TAU*i/16.0
		var point := at + Vector3(-i*0.0025,cos(angle)*radius,sin(angle)*radius)
		rod(start,point,0.022,color,Finish.RUBBER)
		start = point

func _reception() -> void:
	var timber := Color("#966541")
	var desk := Vector3(-5.35,0,2.4)
	barrier(desk+Vector3.UP*0.52,Vector3(2.9,1.04,0.8))
	shadow(desk.x,desk.z,4.76,1.98)
	box(desk+Vector3.UP*0.46,Vector3(2.72,0.92,0.66),DARK)
	box(desk+Vector3.UP*0.96,Vector3(2.9,0.08,0.8),timber)
	box(desk+Vector3(0,0.896,0.344),Vector3(2.7,0.024,0.022),ORANGE,Finish.LIGHT)
	for i: int in 18:
		box(desk+Vector3(-1.28+0.052*i,0.49,0.346),Vector3(0.038,0.71,0.04),timber)
	lettering(Brand.NAME,desk+Vector3(0.443,0.5,0.344),0.244)
	box(desk+Vector3(0.44,0.35,0.344),Vector3(1.11,0.023,0.01),ORANGE)
	box(desk+Vector3(0.33,1.006,-0.078),Vector3(0.33,0.012,0.23),WHITE)
	for i: int in 7:
		box(desk+Vector3(0.37,1.014,-i*0.024),Vector3(0.19,0.002,0.005),STEEL)
	rod(desk+Vector3(0.25,1.018,-0.03),desk+Vector3(0.22,1.018,-0.17),0.006,AIR)
	_computer(Vector3(-5.95,1.35,2.4))
	# Timber and slate partition, with a service light over the counter.
	barrier(Vector3(-5.45,1.38,0.25),Vector3(3.1,2.76,0.14))
	box(Vector3(-5.45,1.38,0.25),Vector3(3.1,2.76,0.14),DARK)
	for i: int in 20:
		box(Vector3(-6.86+i*0.049,1.35,0.335),Vector3(0.032,2.7,0.05),timber)
	box(Vector3(-5.4,2.76,1.52),Vector3(3.2,0.135,2.94),IRON)
	box(Vector3(-5.4,2.76,2.991),Vector3(3.2,0.073,0.023),ORANGE)
	box(Vector3(-5.4,2.682,1.91),Vector3(2.55,0.04,0.123),WHITE,Finish.LIGHT)
	lettering("RECEÇÃO",Vector3(-4.96,2.18,0.335),0.465)
	lettering(Brand.TAGLINE,Vector3(-4.96,1.88,0.335),0.142,ORANGE)
	_plant(Vector3(-6.60,0,0.80),0.78)
	# Keep the service board above the customer's head in the clerk's view.
	var board := Vector3(-5.3,2.69,5.423)
	box(board+Vector3.BACK*0.042,Vector3(2.94,1.78,0.056),DARK)
	box(board+Vector3(0,0.846,-0.005),Vector3(2.94,0.085,0.038),ORANGE)
	lettering("CORUCHE",board+Vector3.UP*0.49,0.372,WHITE,PI)
	lettering("AZERVADINHA    •    DESDE 2013",board+Vector3.UP*0.187,0.164,ORANGE,PI)
	lettering("PNEUS    /    FUROS    /    ALINHAMENTOS",board+Vector3.DOWN*0.16,0.146,WHITE,PI)
	lettering("LIGEIROS    •    PESADOS    •    AGRÍCOLAS",board+Vector3.DOWN*0.419,0.146,WHITE,PI)
	lettering("FOCAGEM DE FARÓIS",board+Vector3.DOWN*0.678,0.146,WHITE,PI)
	# Three seats and a poster in the waiting area.
	barrier(Vector3(-6.67,0.5,4.175),Vector3(0.63,1,1.94))
	for z: float in [3.58,4.18,4.78]:
		shadow(-6.58,z,1.05,0.86)
		box(Vector3(-6.58,0.44,z),Vector3(0.46,0.095,0.56),DARK)
		box(Vector3(-6.805,0.66,z),Vector3(0.092,0.47,0.56),IRON)
		box(Vector3(-6.754,0.852,z),Vector3(0.016,0.027,0.52),ORANGE)
		for s: float in SIDES:
			rod(Vector3(-6.42,0.018,z+s*0.21),Vector3(-6.51,0.44,z+s*0.21),0.024,STEEL)
			rod(Vector3(-6.76,0.018,z+s*0.21),Vector3(-6.69,0.44,z+s*0.21),0.024,STEEL)
	box(Vector3(-6.96,1.79,4.18),Vector3(0.11,0.86,1.23),DARK)
	lettering("SEGURANÇA",Vector3(-6.88,1.99,4.18),0.195,WHITE,PI/2)
	lettering("Verifique a pressão\ndos pneus a frio.",Vector3(-6.88,1.69,4.18),0.124,ORANGE,PI/2)

func _computer(at: Vector3) -> void:
	box(at+Vector3.DOWN*0.338,Vector3(0.265,0.024,0.164),BLACK)
	box(at+Vector3.DOWN*0.209,Vector3(0.084,0.226,0.065),IRON)
	box(at,Vector3(0.627,0.36,0.052),BLACK)
	box(at+Vector3.FORWARD*0.027,Vector3(0.59,0.315,0.007),DARK,Finish.LIGHT)
	box(at+Vector3(0,0.113,-0.031),Vector3(0.589,0.076,0.003),ORANGE,Finish.LIGHT)
	lettering(Brand.NAME,at+Vector3(0,0.114,-0.034),0.047,WHITE,PI)
	lettering("Gestão de stock",at+Vector3(0,0.009,-0.034),0.044,WHITE,PI)
	lettering(Brand.NAME,at+Vector3(0,0,0.03),0.048,STEEL)
	for i: int in 3:
		box(at+Vector3(0,-0.062-0.029*i,-0.033),Vector3(0.438,0.008,0.003),STEEL)
	box(at+Vector3(0,-0.336,-0.243),Vector3(0.464,0.028,0.144),BLACK)
	for i: int in 14:
		for j: int in 4:
			box(at+Vector3((i-6.5)*0.031,-0.319,-0.199-j*0.03),Vector3(0.027,0.01,0.024),IRON)
	oval(at+Vector3(-0.29,-0.327,-0.25),Vector3(0.065,0.051,0.103),BLACK)

func _plant(at: Vector3, factor: float) -> void:
	shadow(at.x,at.z,0.95*factor,0.85*factor,0.5)
	drum(at+Vector3.UP*0.23*factor,0.23*factor,0.46*factor,IRON)
	drum(at+Vector3.UP*0.445*factor,0.247*factor,0.046*factor,STEEL)
	drum(at+Vector3.UP*0.47*factor,0.217*factor,0.015*factor,Color("#4c3324"))
	for i: int in 15:
		var azimuth := 2.4*i
		var point := Vector3(0.16,0.69,0).rotated(Vector3.UP,azimuth)
		var leaf := Vector3(0.122,0.49+(i%4)*0.109,0.11)*factor
		oval(at+point*factor,leaf,Color("#4d7745").lightened((i%3)*0.064),Vector3(0,azimuth,-0.21-(i%4)*0.173))

func _storage() -> void:
	for s: float in SIDES:
		var center := Vector3(s*4.74,0,-4.88)
		shadow(center.x,center.z,4.98,1.93)
		barrier(center+Vector3.UP*1.23,Vector3(3.05,2.46,0.93))
		for t: float in SIDES:
			for z: float in SIDES:
				box(center+Vector3(1.45*t,1.23,z*0.292),Vector3(0.065,2.46,0.064),IRON,Finish.STEEL)
		for i: int in 3:
			var height := 0.095+0.763*i
			box(center+Vector3.UP*height,Vector3(2.98,0.076,0.68),ORANGE)
			box(center+Vector3(0,height+0.035,0),Vector3(2.96,0.027,0.66),IRON)
			for j: int in 11:
				if j+i == 12 or (i==2 and j<3 and s>0):
					continue
				var point := center+Vector3((j-5)*0.247,height+0.361,0)
				_tyre(point,AXLE)
				if j%4 == 2:
					box(point+Vector3(0,0.016,0.32),Vector3(0.144,0.143,0.013),WHITE)
					box(point+Vector3(0,0.046,0.329),Vector3(0.129,0.034,0.003),AIR)
			box(center+Vector3(0,height,0.349),Vector3(0.57,0.102,0.017),WHITE)
			lettering(["185 / 65 R15","205 / 55 R16","225 / 45 R17"][i],center+Vector3(0,height,0.361),0.069,DARK)
		box(center+Vector3(0,2.397,0),Vector3(2.98,0.08,0.68),IRON)
	# Separate return bay and stacked casings.
	box(Vector3(-6.89,1.67,-1.34),Vector3(0.081,0.35,1.94),DARK)
	lettering("PNEUS EM FIM DE VIDA",Vector3(-6.84,1.67,-1.34),0.184,WHITE,PI/2)
	barrier(Vector3(-6.42,0.55,-1.34),Vector3(0.93,1.1,1.84))
	for s: float in SIDES:
		shadow(-6.39,-1.34+s*0.39,1.3,1.35)
		for i: int in (5 if s>0 else 3):
			_tyre(Vector3(-6.39+i*0.021,i*0.21+0.105,-1.34+s*0.39), Vector3.ZERO)

func _tyre(at: Vector3, angle: Vector3) -> void:
	_place("StockTyre", Finish.RUBBER, at, Vector3.ONE, Color("#24272b"), angle)

func _stock_tyre_mesh() -> ArrayMesh:
	# Revolve a hollow casing with two narrow tread channels. All stored tyres
	# reuse this one mesh, including the horizontal stacks behind reception.
	var profile := PackedVector2Array([
		Vector2(0.184,-0.079), Vector2(0.245,-0.105), Vector2(0.299,-0.096),
		Vector2(0.315,-0.074), Vector2(0.318,-0.041), Vector2(0.308,-0.031),
		Vector2(0.318,-0.022), Vector2(0.318,0.022), Vector2(0.308,0.031),
		Vector2(0.318,0.041), Vector2(0.315,0.074), Vector2(0.299,0.096),
		Vector2(0.245,0.105), Vector2(0.184,0.079)
	])
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 16
	var count := profile.size()
	for i: int in SEGMENTS:
		var angle := TAU*i/SEGMENTS
		var radial := Vector3(cos(angle),0,sin(angle))
		for j: int in count:
			var tangent := profile[(j+1)%count] - profile[j-1]
			var normal := radial*tangent.y - Vector3.UP*tangent.x
			mesh.set_normal(normal.normalized())
			mesh.add_vertex(radial*profile[j].x + Vector3.UP*profile[j].y)
			var next := (j+1)%count
			var a := i*count
			var b := ((i+1)%SEGMENTS)*count
			for index: int in [a+j, b+j, a+next, a+next, b+j, b+next]:
				mesh.add_index(index)
	return mesh.commit()

func _bench() -> void:
	barrier(Vector3(0,0.53,-4.95),Vector3(5.4,1.06,0.96))
	shadow(0,-4.98,7.85,1.74)
	box(Vector3(0,1.014,-4.95),Vector3(5.34,0.085,0.83),STEEL,Finish.STEEL)
	box(Vector3(0,1.735,-5.374),Vector3(5.31,1.31,0.12),IRON)
	box(Vector3(0,2.38,-5.25),Vector3(5.41,0.122,0.39),DARK)
	box(Vector3(0,2.306,-5.13),Vector3(5.1,0.035,0.051),WHITE,Finish.LIGHT)
	for i: int in 5:
		var x := (i-2)*1.038
		box(Vector3(x,0.499,-4.96),Vector3(1.02,0.956,0.74),DARK)
		for j: int in 5:
			var y := 0.16+j*0.18
			box(Vector3(x,y,-4.583),Vector3(0.928,0.16,0.063),ORANGE if i%2==0 else IRON)
			box(Vector3(x,y+0.046,-4.538),Vector3(0.67,0.026,0.034),STEEL,Finish.STEEL)
	for i: int in 11:
		var x := (i-5)*0.197
		var handle := Vector3(x,1.88,-5.266)
		var length := 0.184 + (i%6)*0.043
		drum(handle+Vector3.UP*(length*0.46),0.042,0.036,STEEL,FORWARD)
		drum(handle+Vector3(0,length*0.46,0.023),0.024,0.016,DARK,FORWARD)
		box(handle,Vector3(0.033,length,0.031),STEEL,Finish.STEEL)
		box(handle-Vector3.UP*(length*0.53),Vector3(0.052,0.104,0.046),ORANGE)
	for s: float in SIDES:
		for i: int in 4:
			box(Vector3(s*(1.38+i*0.349),1.831,-5.23),Vector3(0.331,0.83,0.241),LOWER)
			box(Vector3(s*(1.31+i*0.349),1.639,-5.098),Vector3(0.031,0.152,0.047),STEEL,Finish.STEEL)
		for i: int in 6:
			var can := Vector3((1.09+i*0.161)*s,1.18,-4.96)
			drum(can,0.059,0.24,WHITE)
			drum(can,0.062,0.108,ORANGE if i%2==0 else IRON)
			drum(can+Vector3.UP*0.135,0.052,0.04,DARK)
	_compressor()

func _compressor() -> void:
	var c := Vector3(6.26,0,-3.39)
	shadow(c.x,c.z,1.57,2.64)
	barrier(c+Vector3.UP*0.5,Vector3(0.84,1.02,1.53))
	drum(c+Vector3.UP*0.436,0.273,1.013,Color("#ad3426"),FORWARD,Finish.PAINT)
	for s: float in SIDES:
		oval(c+Vector3(0,0.436,s*0.51),Vector3(0.546,0.546,0.306),Color("#ad3426"))
		for t: float in SIDES:
			drum(c+Vector3(0.212*t,0.128,s*0.38),0.127,0.091,BLACK,AXLE)
	box(c+Vector3.UP*0.727,Vector3(0.37,0.058,0.76),IRON)
	drum(c+Vector3.UP*0.893,0.15,0.43,DARK,FORWARD)
	for i: int in 7:
		drum(c+Vector3(0,0.893,-0.175+i*0.057),0.168,0.017,IRON,FORWARD)
	drum(c+Vector3(-0.15,1.067,0.002),0.092,0.071,WHITE,AXLE)
	box(c+Vector3(-0.189,1.067,0.002),Vector3(0.01,0.116,0.013),DARK,Finish.PAINT,Vector3(0.628,0,0))

func _facade() -> void:
	box(Vector3(0,4.52,5.816),Vector3(14.55,1.63,0.42),DARK)
	box(Vector3(0,5.363,5.842),Vector3(14.64,0.098,0.49),ORANGE)
	box(Vector3(0,3.713,6.042),Vector3(14.59,0.083,0.058),ORANGE)
	_brand_sign(Vector3(0,4.729,6.062),1.16)
	for s: float in SIDES:
		for i: int in 22:
			box(Vector3(s*(3.28+0.171*i),4.565,6.03),Vector3(0.055,1.46,0.051),IRON,Finish.STEEL)
		box(Vector3(s*5.31,1.849,5.676),Vector3(3.616,3.698,0.14),Color("#888886"),Finish.CONCRETE)
		box(Vector3(s*3.652,1.85,5.848),Vector3(0.318,3.7,0.341),ORANGE)
		box(Vector3(s*7.002,1.85,5.848),Vector3(0.31,3.7,0.341),DARK)
		box(Vector3(s*5.32,0.247,5.75),Vector3(3.076,0.494,0.13),IRON)
		# Exterior shop windows and aluminium sills.
		box(Vector3(s*5.31,1.755,5.748),Vector3(2.51,1.68,0.117),DARK)
		for j: int in 4:
			var x := s*5.31+(j-1.5)*0.593
			box(Vector3(x,1.755,5.815),Vector3(0.548,1.548,0.028),Color("#335362"),Finish.STEEL)
		box(Vector3(s*5.31,1.467,5.84),Vector3(2.51,0.074,0.073),DARK)
		box(Vector3(s*5.31,0.893,5.854),Vector3(2.71,0.081,0.21),LOWER,Finish.STEEL)
		box(Vector3(s*5.31,1.97,5.85),Vector3(2.51,0.421,0.05),DARK)
		for j: int in 2:
			var x := s*(4.48+1.66*j)
			rod(Vector3(x,3.25,5.7),Vector3(x,3.25,6.15),0.025,DARK)
			box(Vector3(x,3.195,6.107),Vector3(0.37,0.164,0.188),DARK)
			box(Vector3(x,3.101,6.107),Vector3(0.323,0.032,0.165),WHITE,Finish.LIGHT)
		_plant(Vector3(s*6.53,0,6.204),1.2)
		barrier(Vector3(s*6.53,0.44,6.204),Vector3(0.57,0.88,0.57))
		shadow(s*5.33,5.94,4.9,1.64)
		# Bollards at the door.
		drum(Vector3(s*3.65,0.395,6.42),0.078,0.79,YELLOW)
		drum(Vector3(s*3.65,0.791,6.42),0.078,0.039,BLACK)
		drum(Vector3(s*3.65,0.04,6.42),0.153,0.081,DARK)
		for h: float in [0.41,0.57,0.73]:
			drum(Vector3(s*3.65,h,6.42),0.081,0.079,BLACK)
		barrier(Vector3(s*3.65,0.41,6.42),Vector3(0.18,0.82,0.18))
	lettering("RECEÇÃO    ›",Vector3(-5.31,1.972,5.886),0.333)
	lettering("PNEUS   /   OFICINA",Vector3(5.31,1.972,5.886),0.292)
	lettering("01",Vector3(3.653,3.263,6.028),0.239)
	lettering("DIAS ÚTEIS    •    08:30 — 18:00",Vector3(-5.31,1.302,5.885),0.136)
	lettering("SÁBADO    •    08:30 — 13:00",Vector3(-5.31,1.085,5.885),0.136)

func _forecourt() -> void:
	zone("Pavement", false)
	box(Vector3(4.44,-0.113,10.96),Vector3(31,0.222,10.74),Color("#62666b"),Finish.CONCRETE)
	box(Vector3(0,-0.154,0),Vector3(110,0.215,104),Color("#928467"),Finish.CONCRETE)
	zone("Boundary")
	# Walls along either side of the workshop lead out to striped parking bays.
	barrier(Vector3(4.39,1.2,12.13),Vector3(27.72,2.4,0.26))
	box(Vector3(4.39,0.45,12.17),Vector3(27.59,0.91,0.34),Color("#acaca0"),Finish.CONCRETE)
	box(Vector3(4.39,0.93,12.17),Vector3(27.68,0.077,0.4),IRON)
	for i: int in 115:
		box(Vector3(-9.36+i*0.24,1.216,12.193),Vector3(0.035,0.54,0.037),IRON,Finish.STEEL)
	box(Vector3(4.39,1.5,12.193),Vector3(27.66,0.049,0.054),DARK)
	barrier(Vector3(-8.15,1.2,5.56),Vector3(2.31,2.4,0.32))
	box(Vector3(-8.15,0.91,5.56),Vector3(2.31,1.82,0.32),WALL,Finish.CONCRETE)
	for s: float in SIDES:
		zone("Boundary")
		var edge := -9.29 if s < 0 else 18.076
		barrier(Vector3(edge,1.2,8.94),Vector3(0.19,2.4,6.75))
		box(Vector3(edge,0.6,8.94),Vector3(0.19,1.21,6.74),WALL,Finish.CONCRETE)
		box(Vector3(edge,1.25,8.94),Vector3(0.24,0.091,6.74),IRON)
		for i: int in 3:
			var x := s*(4.02+2.34*i)
			box(Vector3(x,0.003,9.5),Vector3(0.076,0.004,4.38),WHITE)
			if i != 2:
				box(Vector3(x+s*1.17,0.007,7.36),Vector3(2.33,0.005,0.076),WHITE)
				box(Vector3(x+s*1.17,0.07,11.31),Vector3(1.38,0.14,0.224),DARK)
				for k: float in SIDES:
					box(Vector3(x+s*1.17+k*0.34,0.079,11.31),Vector3(0.255,0.142,0.228),YELLOW)
		# Small perimeter around local terrain, no walkable streets.
		zone("Houses",false)
		_house(Vector3(edge+7.82*s,0,9.55),Color("#beae94"),2)
		zone("Trees")
		_tree(Vector3(edge+3.46*s,0,2.35),1.37)
		_tree(Vector3(edge+1.25*s,0,8.13),1.04)
		_tree(Vector3(edge+1.20*s,0,12.65),1.23)
		_tree(Vector3(s*4.73,0,15.77),0.98)
		zone("Hills", false)
		oval(Vector3(s*12,-1.62,-15),Vector3(24,7.65,13.2),Color("#678253"))
		oval(Vector3(s*24,-2.61,30),Vector3(99,17,14),Color("#627257"))
	zone("Houses",false)
	_house(Vector3(-9.42,0,18.75),Color("#c7c3ad"),2)
	_house(Vector3(0.48,0,20.28),Color("#b4b1a1"),1)
	_house(Vector3(9.56,0,19.92),Color("#ccb286"),2)

func _house(at: Vector3, stucco: Color, storeys: int) -> void:
	var height := 2.88*storeys
	box(at+Vector3.UP*(height*0.5),Vector3(7.61,height,5.9),stucco)
	box(at+Vector3.UP*0.32,Vector3(7.64,0.64,5.98),Color("#678099"))
	box(at+Vector3(-1.28,height+0.91,-0.45),Vector3(0.49,1.68,0.54),stucco)
	box(at+Vector3(-1.28,height+1.77,-0.45),Vector3(0.62,0.152,0.69),Color("#74301e"))
	for s: float in SIDES:
		box(at+Vector3(0,height+0.5,s*1.61),Vector3(8.08,0.209,3.447),Color("#aa512d"),Finish.PAINT,Vector3(0.331*s,0,0))
	for level: int in storeys:
		for i: int in 3:
			var window := at+Vector3((i-1)*2.34,1.53+level*2.88,-2.97)
			box(window,Vector3(1.21,1.49,0.2),Color("#364851"))
			box(window,Vector3(0.063,1.49,0.23),WHITE)
			box(window+Vector3.DOWN*0.75,Vector3(1.42,0.082,0.37),WHITE)
			for s: float in SIDES:
				box(window+Vector3.RIGHT*s*0.81,Vector3(0.421,1.49,0.116),Color("#365963"))

func _tree(at: Vector3, factor: float) -> void:
	var wood := Color("#614735")
	drum(at+Vector3.UP*1.52*factor,0.144*factor,3.07*factor,wood,Vector3.ZERO,Finish.PAINT)
	for i: int in 7:
		var azimuth := 2.4*i
		var point := at + Vector3(1.1,2.97+(i%3)*0.46,0).rotated(Vector3.UP,azimuth)*factor
		rod(at+Vector3.UP*1.74*factor,point,0.086*factor,wood,Finish.PAINT)
		oval(point,Vector3(2.46,1.98,2.16)*factor,Color("#4c6a37").lightened((i%3)*0.057))
	oval(at+Vector3.UP*4.24*factor,Vector3(2.93,2.42,3.1)*factor,Color("#678146"))

func _details() -> void:
	# Baked-looking falloff at corners, under the air line and around tall racks.
	# Plane normals point towards the interior so a single soft mask suffices.
	for s: float in SIDES:
		var inward := Vector3(0,0,s*PI/2)
		for z: float in [-5.0,-2.75,0.0,2.75,5.0]:
			if s < 0 or z < 2.8:
				shade(Vector3(6.982*s,2.46,z),5.03,0.95,0.42,inward)
		shade(Vector3(6.985*s,2.64,0),0.29,10.87,0.31,inward)
		shade(Vector3(6.985*s,0,-1.25 if s > 0 else 0.0),1.71,8.5 if s > 0 else 10.88,0.46,inward)
		shade(Vector3(6.985*s,4.77,0),0.84,10.85,0.62,inward)
		shade(Vector3(4.79*s,1.14,-5.478),5.24,4.58,0.67,FORWARD)
		shade(Vector3(6.985*s,1.3,-4.75),4.3,2.65,0.54,inward)
		shade(Vector3(6.985*s,2.24,1.431*s),0.63,2.93,0.35,inward)
		# Two packed sets of valves ready for collection atop the racking.
		for i: int in 2:
			var parcel := Vector3((4.9+0.67*i)*s,2.64,-4.94)
			box(parcel,Vector3(0.61,0.405,0.47),Color("#ae8556"))
			box(parcel,Vector3(0.098,0.408,0.475),Color("#ceb78b"))
			box(parcel+Vector3(-0.15,0.048,0.239),Vector3(0.172,0.13,0.008),WHITE)
			for j: int in 7:
				box(parcel+Vector3(-0.206+j*0.018,0.051,0.244),Vector3(0.01,0.076,0.003),IRON)
	shade(Vector3(0,4.77,-5.475),13.9,0.88,0.66,FORWARD)
	shade(Vector3(0,3.54,-5.477),9.98,2.78,0.54,FORWARD)
	shade(Vector3(0,2.63,-5.477),13.9,0.24,0.32,FORWARD)
	shade(Vector3(0,1.48,-5.48),8.36,3.72,0.47,FORWARD)
	shade(Vector3(-5.41,2.672,0.329),5.01,1.96,0.77,FORWARD)
	shade(Vector3(-5.99,1.98,0.324),0.88,3.96,0.57,FORWARD)
	shade(Vector3(-6.984,1.41,0.24),4.5,1.2,0.57,Vector3(0,0,-PI/2))
	for s: float in SIDES:
		shadow(1.48*s,-4.96,1.62,0.45,0.51,1.059)
	shadow(-5.95,2.49,1.03,0.56,0.52,1.003)
	# Compressed-air outlet with a hanging gauge on the balancer side.
	var gauge := Vector3(6.75,1.67,2.51)
	drum(gauge+Vector3.UP*0.494,0.031,1.118,AIR)
	drum(gauge,0.146,0.142,DARK,AXLE)
	drum(gauge+Vector3.LEFT*0.074,0.122,0.012,WHITE,AXLE)
	box(gauge+Vector3(-0.083,0.044,0.015),Vector3(0.013,0.112,0.009),Color.DARK_RED,Finish.PAINT,Vector3(0.34,0,0))
	_coil(Vector3(6.748,1.156,2.51),0.27,DARK)
	# Compact fire point and steel roller cabinet by the gate.
	drum(Vector3(3.964,1.02,5.247),0.122,0.66,Color("#bf281f"),Vector3.ZERO,Finish.PAINT)
	drum(Vector3(3.964,1.02,5.247),0.124,0.204,WHITE)
	drum(Vector3(3.964,1.395,5.247),0.046,0.10,DARK)
	box(Vector3(3.992,1.452,5.247),Vector3(0.223,0.038,0.053),BLACK)
	box(Vector3(3.964,1.822,5.464),Vector3(0.477,0.167,0.063),Color("#bc3029"))
	lettering("EXTINTOR",Vector3(3.964,1.822,5.423),0.095,WHITE,PI)
	rod(Vector3(3.964,1.351,5.286),Vector3(3.964,1.346,5.49),0.044,IRON)
	var cart := Vector3(4.97,0,4.97)
	barrier(cart+Vector3.UP*0.49,Vector3(1.29,0.98,0.71))
	shadow(cart.x,cart.z,2.22,1.48)
	for s: float in SIDES:
		for t: float in SIDES:
			drum(cart+Vector3(s*0.45,0.085,t*0.236),0.085,0.052,BLACK,AXLE)
	box(cart+Vector3.UP*0.544,Vector3(1.22,0.805,0.65),ORANGE)
	box(cart+Vector3.UP*0.968,Vector3(1.25,0.058,0.72),DARK)
	for i: int in 5:
		box(cart+Vector3(0,0.268+i*0.144,-0.337),Vector3(1.111,0.136,0.044),DARK)
		box(cart+Vector3(0,0.313+i*0.144,-0.369),Vector3(0.84,0.029,0.028),STEEL,Finish.STEEL)
	for j: int in 11:
		drum(cart+Vector3(0.076*j-0.372,1.035,-0.16),0.016+j*0.0016,0.076,STEEL)
