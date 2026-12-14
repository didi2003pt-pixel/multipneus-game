extends "res://src/vehicles/fleet_chassis.gd"


func build(color: Color, plate: String) -> void:
	prepare(color,plate)
	_chassis()
	_bonnet()
	_cab()
	_hitch()
	finish_model()


func _chassis() -> void:
	# Two axles of different sizes, transmission, under-engine sump.
	box(Vector3(0,.70,.14),Vector3(.69,.46,3.54),GRAPHITE)
	box(Vector3(0,.65,.82),Vector3(1.05,.44,1.58),BLACK)
	for axle: Vector3 in [Vector3(.94,.85,1.22), Vector3(.9,.57,-1.34)]:
		drum(Vector3(0,axle.y,axle.z),.105,axle.x*2,DARK,AXLE)
		oval(Vector3(0,axle.y,axle.z),Vector3(.54,.44,.55),GRAPHITE)
		for hand: float in SIDES:
			var hub := Vector3(hand*axle.x,axle.y,axle.z)
			if axle.z > 0:
				heavy_hub(hub,true)
				fender(hub,.64,.082,BLACK,1.06)
				rod(hub+Vector3(hand*.3,.29,.45),hub+Vector3(hand*.3,.52,.78),.034,IRON)
				box(hub+Vector3(0,.52,.817),Vector3(.39,.17,.075),BLACK)
				box(hub+Vector3(0,.52,.866),Vector3(.34,.119,.034),STOP,Finish.LIGHT)
				box(hub+Vector3(hand*.11,.52,.887),Vector3(.11,.119,.013),YELLOW,Finish.LIGHT)
			else:
				drum(hub,.112,.12,IRON,AXLE)
				rod(hub,Vector3(hand*.3,.62,-1.03),.038,STEEL)
				rod(hub,Vector3(hand*.72,1.16,-1.21),.029,IRON)
				fender(hub,.427,.045,GRAPHITE,.94)
	for hand: float in SIDES:
		for z: float in [-.405,.105]:
			rod(Vector3(hand*.84,.32,z),Vector3(hand*.559,1.22,z),.024,IRON)
		for step in 4:
			var x := (.848-.06*step)*hand
			var y := .32+.226*step
			box(Vector3(x,y,-.15),Vector3(.266,.04,.55),GRAPHITE)
			for i in 10:
				box(Vector3(x,y+.023,i*.048-.37),Vector3(.23,.012,.017),STEEL,Finish.STEEL)
		rod(Vector3(hand*.71,.81,-.43),Vector3(hand*.704,1.61,-.43),.022,BLACK)
		rod(Vector3(hand*.704,1.61,-.43),Vector3(hand*.61,1.65,-.25),.022,BLACK)
	# Segmented ballast sits below the radiator.
	box(Vector3(0,.59,-1.95),Vector3(.68,.21,.53),IRON)
	for i in range(-5,6):
		var x := i*.097
		box(Vector3(x,.478,-2.116),Vector3(.088,.355,.39),GRAPHITE)
		box(Vector3(x,.634,-2.08),Vector3(.088,.126,.28),DARK)
	drum(Vector3(0,.57,-2.325),.062,.081,STEEL,FORWARD)


func _bonnet() -> void:
	shell([
		[.76,.36,-1.97,-.21,.095],[.85,.458,-2.108,-.209,.127],
		[1.36,.497,-2.05,-.195,.132],[1.50,.492,-1.993,-.187,.135],
		[1.578,.443,-1.886,-.16,.145],[1.655,.36,-1.015,-.163,.126],
		[1.668,.32,-.476,-.175,.095],
	])
	box(Vector3(0,1.132,-2.083),Vector3(.683,.523,.056),BLACK,Finish.RUBBER,Vector3(.11,0,0))
	for i in 12:
		box(Vector3(0,.909+i*.034,-2.137+i*.0037),Vector3(.653,.013,.024),GRAPHITE)
	headlights(.223,1.36,-2.103,.091)
	box(Vector3(0,1.47,-2.029),Vector3(.63,.021,.065),LAMP,Finish.LIGHT)
	for side: float in SIDES:
		box(Vector3(.491*side,1.186,-1.515),Vector3(.028,.35,.757),BLACK)
		for i in 11:
			box(Vector3(.511*side,1.18,-1.83+i*.063),Vector3(.019,.309,.021),IRON,Finish.PAINT,Vector3(-.25,0,0))
		box(Vector3(.497*side,1.402,-1.1),Vector3(.012,.06,1.51),YELLOW)
		box(Vector3(.492*side,1.49,-1.144),Vector3(.012,.029,1.419),GRAPHITE)
		lettering("T  180",Vector3(.509*side,1.262,-.843),.106,WHITE,side*PI/2)
	# Exhaust stack, heat shield slats, intake snorkel.
	drum(Vector3(-.535,1.812,-.648),.073,1.911,GRAPHITE)
	drum(Vector3(-.535,1.795,-.648),.101,1.025,STEEL)
	for i in 17:
		drum(Vector3(-.535,1.355+i*.053,-.648),.104,.022,IRON)
	rod(Vector3(-.535,2.733,-.648),Vector3(-.535,2.883,-.494),.069,GRAPHITE)
	drum(Vector3(.521,1.78,-.468),.065,1.435,BLACK)
	drum(Vector3(.521,2.468,-.468),.132,.214,IRON)
	drum(Vector3(.521,2.586,-.468),.154,.031,BLACK)


func _cab() -> void:
	shell([[.944,.623,-.255,1.51,.051],[1.19,.67,-.29,1.539,.081],[1.29,.666,-.27,1.534,.079]])
	shell([[1.25,.643,-.267,1.505,.045],[2.65,.733,-.105,1.497,.07]],true)
	shell([[2.61,.777,-.222,1.603,.078],[2.774,.816,-.241,1.643,.093],[2.84,.746,-.165,1.567,.107]])
	for side: float in SIDES:
		for z: float in [-.246,.578,1.472]:
			var front := z < 0
			var start := Vector3(.626*side,1.20,z)
			var end := Vector3(.712*side,2.711,z+.161 if front else z)
			rod(start,end,.045,BLACK)
		rod(Vector3(.668*side,1.6,-.212),Vector3(.668*side,1.6,1.496),.029,BLACK)
		rod(Vector3(.702*side,2.511,-.134),Vector3(1.111*side,2.544,-.442),.026,GRAPHITE)
		rod(Vector3(1.111*side,2.544,-.442),Vector3(1.111*side,2.315,-.442),.021,BLACK)
		mirror(Vector3(1.111*side,2.272,-.44),.189,.341)
		box(Vector3(.707*side,1.876,.427),Vector3(.073,.051,.157),DARK)
		for z: float in [-.222,1.598]:
			box(Vector3(.528*side,2.684,z),Vector3(.32,.107,.081),BLACK)
			box(Vector3(.528*side,2.684,z+.046*signf(z)),Vector3(.276,.083,.031),LAMP,Finish.LIGHT)
		drum(Vector3(.575*side,2.864,.998),.103,.087,GRAPHITE)
		drum(Vector3(.575*side,2.961,.998),.096,.154,YELLOW,Vector3.ZERO,Finish.LIGHT)
	wipers(1.72,-.227,.59)
	registration(Vector3(0,1.365,1.539),true)


func _hitch() -> void:
	box(Vector3(0,.803,1.889),Vector3(.521,.712,.275),GRAPHITE)
	for side: float in SIDES:
		var low := Vector3(.429*side,.384,2.254)
		rod(Vector3(.4*side,.579,1.42),low,.054,DARK)
		drum(low,.087,.078,STEEL,AXLE)
		drum(low,.046,.09,BLACK,AXLE)
		rod(Vector3(.27*side,1.095,1.837),low,.031,STEEL)
		rod(Vector3(.27*side,1.095,1.837),Vector3(.355*side,.717,2.064),.055,IRON)
		for i in 3:
			drum(Vector3(.163*side,.847+i*.094,2.03),.035,.112,STOP if side < 0 else YELLOW,FORWARD)
	drum(Vector3(0,.672,2.057),.126,.223,YELLOW,FORWARD)
	drum(Vector3(0,.672,2.142),.053,.168,STEEL,FORWARD)
	rod(Vector3(0,1.111,1.99),Vector3(0,1.325,2.293),.043,STEEL)
