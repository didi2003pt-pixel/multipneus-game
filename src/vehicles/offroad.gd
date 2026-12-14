extends "res://src/vehicles/fleet_chassis.gd"
## Short overhangs, separate arches and a tall hardtop above a ladder chassis.

func build(color: Color, plate: String) -> void:
	prepare(color,plate)
	_running_gear()
	_cabin()
	_roof_rack()
	_nose()
	_tailgate()
	finish_model()


func _running_gear() -> void:
	box(Vector3(0,.52,0),Vector3(1.43,.31,3.98),GRAPHITE)
	for axle: float in [-1.35,1.35]:
		drum(Vector3(0,.405,axle),.082,1.68,IRON,AXLE)
		oval(Vector3(0,.405,axle),Vector3(.326,.27,.39),GRAPHITE)
		for hand: float in SIDES:
			fender(Vector3(hand*.856,.405,axle),.325,.071,BLACK,1.58)
			box(Vector3(hand*.826,.343,axle+.464),Vector3(.299,.24,.046),DARK)
	shell([[.372,.744,-.89,.89,.06],[.438,.846,-.89,.89,.05],
		[.815,.855,-.89,.89,.05],[.933,.851,-.89,.89,.05]])
	for hand: float in SIDES:
		box(Vector3(.876*hand,.37,0),Vector3(.222,.074,1.63),BLACK)
		rod(Vector3(.983*hand,.353,-.817),Vector3(.983*hand,.353,.817),.033,STEEL)
		for i in 13:
			box(Vector3(.913*hand,.415,i*.112-.67),Vector3(.125,.013,.028),IRON)


func _cabin() -> void:
	shell([[.733,.706,-.892,2,.079],[.88,.855,-.89,2.01,.066],
		[1.199,.857,-.883,2.01,.077],[1.274,.846,-.88,2.0,.078],
		[1.294,.815,-.85,1.97,.073]])
	shell([[1.277,.838,-.871,1.982,.075],[1.814,.784,-.546,1.918,.07]],true)
	shell([[1.795,.82,-.603,1.961,.085],[1.859,.835,-.598,1.958,.093],
		[1.902,.818,-.57,1.94,.096],[1.936,.724,-.495,1.86,.13]])
	wipers(1.307,-.871,.735)
	for hand: float in SIDES:
		var x := hand*.858
		rod(Vector3(x*.92,1.28,-.842),Vector3(x*.86,1.832,-.53),.063,BLACK)
		rod(Vector3(x*.926,1.279,1.942),Vector3(x*.865,1.826,1.874),.082,GRAPHITE)
		box(Vector3(.806*hand,1.544,.995),Vector3(.062,.545,.096),BLACK,Finish.PAINT,Vector3(0,0,.099*hand))
		for z: float in [-.82,.129,.936]:
			rod(Vector3(.836*hand,1.279,z if z>0 else -.76),Vector3(.783*hand,1.82,z if z>0 else -.48),.042,tint)
			box(Vector3(x,.889,z),Vector3(.013,.796,.01),BLACK)
		for z: float in [-.784,.169]:
			for y: float in [.63,1.032]:
				box(Vector3(x,y,z),Vector3(.037,.045,.086),GRAPHITE)
			box(Vector3(x,1.142,z+.753),Vector3(.051,.039,.159),BLACK)
		box(Vector3(x,1.253,.034),Vector3(.024,.032,1.767),BLACK)
		rod(Vector3(x,1.28,-.72),Vector3(hand*.996,1.398,-.714),.023,BLACK)
		mirror(Vector3(hand*1.013,1.431,-.718),.176,.189)


func _nose() -> void:
	shell([[.56,.702,-2.059,-.8,.064],[1.077,.717,-2.073,-.809,.087],
		[1.109,.738,-2.083,-.809,.082],[1.179,.67,-2.034,-.802,.097],
		[1.207,.514,-1.993,-.784,.093]])
	for hand: float in SIDES:
		rod(Vector3(hand*.415,1.203,-1.958),Vector3(hand*.593,1.199,-.941),.012,tint)
		box(Vector3(hand*.721,1.029,-1.751),Vector3(.037,.141,.058),BLACK)
		box(Vector3(hand*.718,.991,-1.12),Vector3(.024,.05,.094),ORANGE,Finish.LIGHT)
	for i in 7:
		var x := (i-3)*.125
		box(Vector3(x,.874,-2.084),Vector3(.082,.327,.023),BLACK)
		for cap: float in SIDES:
			drum(Vector3(x,.874+cap*.16,-2.084),.041,.025,BLACK,FORWARD)
		for slat in 8:
			box(Vector3(x,.746+.038*slat,-2.098),Vector3(.072,.009,.009),IRON)
	headlights(.562,.925,-2.072,.106)
	box(Vector3(0,.535,-2.078),Vector3(1.77,.223,.201),GRAPHITE)
	box(Vector3(0,.402,-2.038),Vector3(.95,.11,.162),STEEL,Finish.STEEL)
	for hand: float in SIDES:
		drum(Vector3(hand*.747,.538,-2.183),.077,.044,BLACK,FORWARD)
		drum(Vector3(hand*.747,.538,-2.211),.049,.011,LAMP,FORWARD,Finish.LIGHT)
		rod(Vector3(hand*.46,.514,-2.202),Vector3(hand*.46,.813,-2.218),.039,BLACK)
	rod(Vector3(-.46,.813,-2.218),Vector3(.46,.813,-2.218),.039,BLACK)
	registration(Vector3(0,.535,-2.19),false)


func _tailgate() -> void:
	box(Vector3(0,.58,1.925),Vector3(1.59,.377,.233),tint)
	box(Vector3(0,.436,2.056),Vector3(1.85,.177,.167),GRAPHITE)
	for hand: float in SIDES:
		var x := hand*.694
		box(Vector3(x,1.012,2.037),Vector3(.218,.226,.069),BLACK)
		box(Vector3(x,1.012,2.084),Vector3(.188,.191,.033),STOP,Finish.LIGHT)
		box(Vector3(x,1.021,2.103),Vector3(.124,.041,.013),WHITE)
	drum(Vector3(0,1.106,2.092),.141,.267,DARK,FORWARD)
	var spare := preload("res://src/vehicles/car.gd").make_wheel()
	spare.position = Vector3(0,1.106,2.164)
	spare.rotation.y = -PI*.5
	spare.scale = Vector3.ONE*(.405/.329)
	add_child(spare)
	registration(Vector3(0,.464,2.145),true)


func _roof_rack() -> void:
	# Two low-profile tubular rails with crossbars and four driving lamps.
	for hand: float in SIDES:
		var x := .685*hand
		for z: float in [-.246,.767,1.66]:
			box(Vector3(x,1.936,z),Vector3(.108,.105,.114),BLACK)
		rod(Vector3(x,1.995,-.335),Vector3(x,1.995,1.72),.022,GRAPHITE)
		for z: float in [-.32,1.708]:
			rod(Vector3(x,1.995,z),Vector3(x,2.079,z),.017,BLACK)
		rod(Vector3(x,2.079,-.336),Vector3(x,2.079,1.723),.016,GRAPHITE)
		for x_lamp: float in [.164,.491]:
			drum(Vector3(hand*x_lamp,2.038,-.386),.065,.104,GRAPHITE,FORWARD)
			drum(Vector3(hand*x_lamp,2.038,-.443),.048,.019,LAMP,FORWARD,Finish.LIGHT)
	for i in 8:
		box(Vector3(0,1.985,-.32+i*.29),Vector3(1.397,.034,.058),BLACK)
