extends "res://src/workshop/geometry.gd"
## Small tools in the light bay, plus the removable alignment deck.

const SIDES := [-1.0,1.0]
const GREEN := Color("#73edb1")
const CYAN := Color("#60dbee")
const SCREEN := Color("#142934")
const CONSOLE := Vector3(-3.76,1.52,-1.7)
const TESTER := Vector3(-1.6,1,-3.15)

var _alignment_parts: Array[Node3D] = []

func _ready() -> void:
	begin()
	zone("DiagnosticTools")
	_console()
	_headlamp_tester()
	_puncture_tools()
	zone("Alignment")
	_alignment()
	bake()
	for child: Node in get_children():
		if child.name.begins_with("Alignment"):
			_alignment_parts.append(child)
	set_alignment(false)

func set_alignment(active: bool) -> void:
	for part in _alignment_parts:
		part.visible = active

func _console() -> void:
	var center := CONSOLE - Vector3.UP*1.52
	shadow(center.x,center.z,1.65,1.93)
	barrier(center+Vector3.UP*0.91,Vector3(0.82,1.82,1.19))
	for s: float in SIDES:
		for t: float in SIDES:
			drum(center+Vector3(0.18*s,0.071,t*0.371),0.071,0.064,BLACK,AXLE)
	box(center+Vector3.UP*0.131,Vector3(0.59,0.084,0.963),DARK)
	box(center+Vector3.UP*0.515,Vector3(0.5,0.739,0.898),ORANGE)
	box(center+Vector3.UP*0.926,Vector3(0.634,0.083,1.02),DARK)
	for i: int in 3:
		box(center+Vector3(0.254,0.316+i*0.21,0),Vector3(0.027,0.175,0.785),IRON)
		box(center+Vector3(0.273,0.368+i*0.21,0),Vector3(0.044,0.022,0.64),STEEL,Finish.STEEL)
	# Keyboard and cabinet-top power controls.
	box(center+Vector3(0.157,0.986,-0.01),Vector3(0.179,0.038,0.525),BLACK)
	for i: int in 4:
		box(center+Vector3(0.1+0.039*i,1.006,-0.01),Vector3(0.029,0.009,0.5),STEEL)
	for s: float in SIDES:
		drum(center+Vector3(0.12,0.989,s*0.365),0.045,0.043,ORANGE)
		drum(center+Vector3(0.12,1.023,s*0.365),0.032,0.026,GREEN if s > 0 else Color("#dc3a30"))
	box(center+Vector3(-0.109,1.244,0),Vector3(0.094,0.583,0.119),IRON)
	box(CONSOLE,Vector3(0.127,0.598,1.022),BLACK)
	box(CONSOLE+Vector3.RIGHT*0.067,Vector3(0.012,0.542,0.971),SCREEN,Finish.LIGHT)
	lettering("GEOMETRIA  3D",CONSOLE+Vector3(0.077,0.191,0),0.080,WHITE,PI/2)
	for s: float in SIDES:
		box(CONSOLE+Vector3(0.078,-0.041,s*0.31),Vector3(0.008,0.215,0.071),CYAN,Finish.LIGHT,Vector3(0.124*s,0,0))
		box(CONSOLE+Vector3(0.079,-0.219,s*0.165),Vector3(0.008,0.029,0.28),GREEN,Finish.LIGHT)
	box(CONSOLE+Vector3(0.078,-0.031,0),Vector3(0.008,0.018,0.543),WHITE)
	drum(CONSOLE+Vector3(0.086,-0.031,0),0.074,0.017,CYAN,AXLE,Finish.LIGHT)
	drum(CONSOLE+Vector3(0.097,-0.031,0),0.057,0.017,SCREEN,AXLE,Finish.LIGHT)
	box(center+Vector3(-0.131,1.96,0),Vector3(0.075,0.217,1.242),DARK)
	box(center+Vector3(-0.131,1.847,0),Vector3(0.078,0.024,1.242),ORANGE)
	lettering("ALINHAMENTO",center+Vector3(-0.086,1.968,0),0.176,WHITE,PI/2)
	for s: float in SIDES:
		box(center+Vector3(-0.13,1.75,0.371*s),Vector3(0.074,0.232,0.033),IRON)

func _headlamp_tester() -> void:
	var stand := TESTER - Vector3.UP
	barrier(stand+Vector3.UP*0.798,Vector3(0.654,1.596,0.706))
	shadow(stand.x,stand.z,1.54,1.58)
	for s: float in SIDES:
		box(stand+Vector3(0.213*s,0.114,0),Vector3(0.092,0.072,0.706),DARK)
		for t: float in SIDES:
			drum(stand+Vector3(0.213*s,0.062,0.31*t),0.062,0.066,BLACK,AXLE)
	box(stand+Vector3.UP*0.109,Vector3(0.50,0.073,0.145),ORANGE)
	box(stand+Vector3(-0.237,0.823,0),Vector3(0.063,1.464,0.086),IRON,Finish.STEEL)
	box(stand+Vector3(-0.207,0.823,0),Vector3(0.021,1.442,0.047),WHITE)
	box(stand+Vector3(-0.068,1.55,0),Vector3(0.46,0.078,0.123),DARK)
	box(stand+Vector3(-0.068,1.55,0.061),Vector3(0.414,0.046,0.009),CYAN,Finish.LIGHT)
	box(TESTER,Vector3(0.423,0.35,0.553),ORANGE)
	box(TESTER+Vector3(0,0,-0.184),Vector3(0.438,0.358,0.19),DARK)
	box(TESTER+Vector3(0,0.177,-0.06),Vector3(0.308,0.02,0.263),BLACK)
	box(TESTER+Vector3(0,0.189,-0.06),Vector3(0.264,0.009,0.21),CYAN,Finish.LIGHT)
	drum(TESTER+Vector3.BACK*0.311,0.171,0.102,BLACK,FORWARD)
	drum(TESTER+Vector3.BACK*0.365,0.14,0.015,Color("#4fb9dd"),FORWARD)
	drum(TESTER+Vector3.BACK*0.378,0.112,0.017,Color("#215a77"),FORWARD)
	lettering("FARÓIS",TESTER+Vector3(0.219,0,0.094),0.071,WHITE,PI/2)
	for i: int in 3:
		drum(TESTER+Vector3(0.223,0.087-i*0.087,-0.182),0.028,0.031,STEEL,AXLE)

func _puncture_tools() -> void:
	# Patch tray and vulcanising press on the steel worktop.
	var base := Vector3(1.0,1.057,-4.91)
	box(base+Vector3.UP*0.029,Vector3(0.497,0.058,0.479),DARK)
	box(base+Vector3(-0.182,0.241,0),Vector3(0.091,0.421,0.117),ORANGE)
	box(base+Vector3(-0.04,0.413,0),Vector3(0.364,0.089,0.117),ORANGE)
	drum(base+Vector3(0.069,0.378,0),0.042,0.389,STEEL)
	drum(base+Vector3(0.069,0.184,0),0.088,0.056,BLACK)
	drum(base+Vector3(0.069,0.08,0),0.095,0.065,STEEL)
	drum(base+Vector3(0.069,0.55,0),0.017,0.267,IRON,AXLE)
	for s: float in SIDES:
		oval(base+Vector3(0.069+s*0.13,0.55,0),Vector3.ONE*0.049,BLACK)
	var tray := base+Vector3(-0.656,0.026,0)
	box(tray,Vector3(0.589,0.052,0.328),ORANGE)
	box(tray+Vector3.UP*0.023,Vector3(0.551,0.013,0.294),DARK)
	for i: int in 6:
		drum(tray+Vector3(0.155*(i%3-1),0.046,0.068 if i > 2 else -0.068),0.05,0.034,STEEL)
	box(Vector3(0.75,2.38,-5.035),Vector3(2.31,0.236,0.065),DARK)
	lettering("REPARAÇÃO DE FUROS",Vector3(0.75,2.38,-4.994),0.181,WHITE)

func _alignment() -> void:
	# Front turntables, rear slip plates and hanging optical beam.
	for side: float in SIDES:
		var x := 0.855*side
		box(Vector3(x,0.125,0),Vector3(0.55,0.194,4.16),IRON,Finish.STEEL)
		box(Vector3(x+0.273*side,0.142,0),Vector3(0.028,0.101,4.16),ORANGE)
		drum(Vector3(x,0.235,-1.405),0.255,0.027,STEEL)
		box(Vector3(x,0.235,1.405),Vector3(0.482,0.027,0.866),STEEL,Finish.STEEL)
		for k: float in SIDES:
			box(Vector3(x,0.107,k*2.268),Vector3(0.55,0.032,0.44),YELLOW,Finish.PAINT,Vector3(k*0.5,0,0))
			_alignment_target(side,1.405*k)
		var optical := Vector3(side*1.63,2.41,-2.84)
		rod(optical,Vector3(side*1.63,4.43,-2.75),0.026,STEEL)
		box(optical,Vector3(0.427,0.232,0.284),ORANGE)
		for s: float in SIDES:
			drum(optical+Vector3(s*0.11,0,0.164),0.078,0.112,BLACK,FORWARD)
			drum(optical+Vector3(s*0.11,0,0.221),0.052,0.014,CYAN,FORWARD,Finish.LIGHT)
	box(Vector3(0,2.41,-2.84),Vector3(3.42,0.144,0.166),DARK)

func _alignment_target(side: float,z: float) -> void:
	var origin := Vector3(side*1.048,0.62,z)
	for i: int in 3:
		var angle := TAU*i/3
		var point := origin+Vector3(0,cos(angle),sin(angle))*0.245
		rod(origin,point,0.018,STEEL)
		drum(point+Vector3.LEFT*side*0.062,0.029,0.164,YELLOW,AXLE)
	drum(origin,0.07,0.15,IRON,AXLE)
	var plate := origin+Vector3.RIGHT*side*0.14
	box(plate,Vector3(0.055,0.289,0.31),DARK)
	for i: int in 4:
		for j: int in 4:
			var spot := plate+Vector3(side*0.031,(i-1.5)*0.064,(j-1.5)*0.069)
			drum(spot,0.021 if i != j else 0.013,0.008,WHITE,AXLE,Finish.LIGHT)
