extends "res://src/vehicles/fleet_chassis.gd"


func build(color: Color, plate: String) -> void:
	prepare(color,plate)
	_ladder_frame()
	_cab()
	_front()
	_box_van()
	finish_model()


func _ladder_frame() -> void:
	for axle: float in [-2.36,2.1]:
		var center := Vector3(0,.515,axle)
		drum(center,.107,2.086,GRAPHITE,AXLE)
		oval(center,Vector3(.518,.448,.537),IRON)
		for hand: float in SIDES:
			var hub := Vector3(1.025*hand,.515,axle)
			heavy_hub(hub,false)
			if axle < 0:
				fender(hub,.414,.061,BLACK,1.51)
			else:
				fender(Vector3(.892*hand,.515,axle),.722,.05,GRAPHITE,1.32)
				box(Vector3(.893*hand,.379,2.705),Vector3(.694,.563,.045),BLACK,Finish.RUBBER)
			for side: float in SIDES:
				box(Vector3(hand*.467,.68,axle+side*.35),Vector3(.142,.217,.227),IRON)
	for hand: float in SIDES:
		box(Vector3(hand*.46,.774,0),Vector3(.161,.467,7.13),DARK)
		box(Vector3(hand*.45,.628,0),Vector3(.189,.047,7.15),BLACK)
		# Diesel tank, retaining straps and guard rails.
		drum(Vector3(.85*hand,.658,-.169),.305,1.838,METAL,FORWARD)
		for i in [-1,1]:
			drum(Vector3(.85*hand,.658,-.169+.607*i),.318,.089,GRAPHITE,FORWARD)
			drum(Vector3(.85*hand,.658,-.169+.61*i),.32,.04,STEEL,FORWARD)
			box(Vector3(.846*hand,.728,-.12+1.191*i),Vector3(.46,.742,.087),GRAPHITE)
		drum(Vector3(.929*hand,.96,-.336),.071,.079,BLACK)
		for y: float in [.566,.82]:
			box(Vector3(1.18*hand,y,-.12),Vector3(.081,.127,2.722),STEEL,Finish.STEEL)
			box(Vector3(1.224*hand,y,-.12),Vector3(.015,.021,2.617),METAL)
		for i in 3:
			box(Vector3(1.022*hand,.437+.252*i,-3.161),Vector3(.449,.085,.486),GRAPHITE)
			for j in 8:
				box(Vector3(1.025*hand,.485+.252*i,-3.36+j*.059),Vector3(.388,.017,.024),STEEL,Finish.STEEL)


func _cab() -> void:
	shell([
		[1.063,1.135,-3.567,-1.3,.141],[1.146,1.22,-3.609,-1.216,.154],
		[1.678,1.229,-3.647,-1.19,.176],[1.913,1.198,-3.658,-1.19,.202],
		[1.966,1.186,-3.622,-1.193,.197],
	])
	shell([[1.9,1.183,-3.635,-1.935,.162],[2.803,1.171,-3.442,-1.935,.158]],true)
	shell([[1.912,1.198,-2.015,-1.19,.079],[2.803,1.187,-2.015,-1.187,.085]])
	shell([[2.772,1.195,-3.484,-1.197,.168],[2.966,1.201,-3.466,-1.203,.163],
		[3.077,1.16,-3.308,-1.211,.162],[3.327,1.123,-2.623,-1.222,.116],
		[3.43,1.111,-1.947,-1.198,.099]])
	box(Vector3(0,2.79,-3.516),Vector3(2.218,.085,.188),GRAPHITE)
	for i in range(-2,3):
		box(Vector3(i*.423,2.925,-3.487),Vector3(.156,.051,.035),LAMP,Finish.LIGHT)
	for side: float in SIDES:
		var low := Vector3(1.153*side,1.903,-3.555)
		var high := Vector3(1.154*side,2.809,-3.364)
		rod(low,high,.066,GRAPHITE)
		rod(low+Vector3.RIGHT*.034*side,high+Vector3.RIGHT*.034*side,.052,tint,Finish.PAINT)
		box(Vector3(1.193*side,2.387,-2.908), Vector3(.026,.848,.049),BLACK)
		box(Vector3(1.195*side,2.377,-2.03), Vector3(.028,.856,.068),GRAPHITE)
		box(Vector3(1.228*side,1.513,-1.977), Vector3(.018,.764,.016),GRAPHITE)
		box(Vector3(1.23*side,1.717,-2.197),Vector3(.042,.09,.212),BLACK)
		box(Vector3(1.256*side,1.725,-2.197),Vector3(.043,.024,.185),STEEL)
		for i in 4:
			box(Vector3(1.207*side,2.062+i*.087,-1.528),Vector3(.031,.049,.339),GRAPHITE)
		box(Vector3(1.218*side,1.862,-2.437),Vector3(.027,.051,1.875),BLACK)
		box(Vector3(1.235*side,1.351,-2.603),Vector3(.026,.05,1.568),METAL)
		for y: float in [1.951,2.649]:
			rod(Vector3(1.155*side,y,-3.269),Vector3(1.413*side,y,-3.374),.032,BLACK)
		rod(Vector3(1.413*side,1.833,-3.374),Vector3(1.413*side,2.648,-3.374),.03,BLACK)
		mirror(Vector3(1.409*side,2.337,-3.404),.226,.492)
		mirror(Vector3(1.409*side,1.974,-3.404),.226,.167)
		lettering("R  380",Vector3(1.244*side,1.564,-3.032),.112,WHITE,side*PI/2)
	wipers(1.961,-3.649,.98)


func _front() -> void:
	shell([[.352,1.128,-3.63,-3.387,.109],[.428,1.242,-3.684,-3.363,.11],
		[.967,1.245,-3.65,-3.336,.106],[1.119,1.214,-3.655,-3.315,.096]])
	box(Vector3(0,.984,-3.106),Vector3(1.72,.298,.727),GRAPHITE)
	box(Vector3(0,1.047,-3.666),Vector3(1.621,1.107,.092),BLACK)
	for i in 10:
		var width := 1.516-.06*maxi(0,6-i)
		box(Vector3(0,.568+i*.103,-3.724),Vector3(width,.068,.049),GRAPHITE)
		if i%2 == 1:
			box(Vector3(0,.592+i*.103,-3.751),Vector3(width,.017,.014),METAL,Finish.STEEL)
	for side: float in SIDES:
		box(Vector3(1.008*side,.796,-3.672),Vector3(.4,.287,.065),DARK)
		box(Vector3(1.011*side,.91,-3.718),Vector3(.39,.047,.034),LAMP,Finish.LIGHT)
		box(Vector3(1.172*side,.793,-3.716),Vector3(.061,.184,.02),YELLOW,Finish.LIGHT)
		for x: float in [.903,1.051]:
			drum(Vector3(x*side,.788,-3.72),.064,.037,STEEL,FORWARD)
			drum(Vector3(x*side,.788,-3.744),.052,.014,LAMP,FORWARD,Finish.LIGHT)
		box(Vector3(.969*side,.493,-3.693),Vector3(.301,.092,.057),DARK)
		box(Vector3(.969*side,.493,-3.727),Vector3(.267,.069,.023),LAMP,Finish.LIGHT)
		rod(Vector3(0,1.666,-3.694),Vector3(.179*side,1.783,-3.694),.033,METAL)
	registration(Vector3(0,.573,-3.761),false)


func _box_van() -> void:
	box(Vector3(0,1.16,1.305),Vector3(2.513,.101,4.647),DARK)
	box(Vector3(0,2.344,1.305),Vector3(2.456,2.275,4.594),Color("e1e3df"))
	for side: float in SIDES:
		for y: float in [1.212,3.456]:
			box(Vector3(1.232*side,y,1.305),Vector3(.06,.099,4.653),STEEL,Finish.STEEL)
		for i in 8:
			var z := -.767+i*.593
			box(Vector3(1.242*side,1.14,z),Vector3(.032,.069,.151),YELLOW,Finish.LIGHT)
			box(Vector3(1.242*side,3.293,z),Vector3(.026,.128,.021),STEEL)
		for z: float in [-.971,3.569]:
			box(Vector3(1.232*side,2.327,z),Vector3(.046,2.254,.088),STEEL,Finish.STEEL)
		box(Vector3(1.235*side,2.321,1.308),Vector3(.021,1.089,4.524),DARK)
		box(Vector3(1.246*side,1.797,1.308),Vector3(.018,.067,4.516),tint)
		lettering("SORRAIA",Vector3(1.249*side,2.529,1.295),.566,WHITE,side*PI/2)
		lettering("TRANSPORTES    •    CORUCHE",Vector3(1.249*side,2.071,1.295),.177,METAL,side*PI/2)
		# Double rear doors, recessed locks and bumper.
		box(Vector3(.606*side,2.34,3.613),Vector3(1.201,2.172,.043),WHITE)
		box(Vector3(1.171*side,2.341,3.641),Vector3(.056,2.134,.034),STOP)
		for y: float in [1.33,3.345]:
			box(Vector3(.606*side,y,3.641),Vector3(1.162,.046,.026),STOP)
		for y: float in [1.596,2.275,3.115]:
			box(Vector3(1.126*side,y,3.666),Vector3(.206,.092,.063),STEEL,Finish.STEEL)
		for x: float in [.203,.972]:
			drum(Vector3(x*side,2.322,3.67),.027,2.209,STEEL)
			box(Vector3(side*(x-.077),1.818,3.69),Vector3(.236,.057,.044),GRAPHITE)
		box(Vector3(.854*side,.85,3.522),Vector3(.627,.227,.157),BLACK)
		box(Vector3(.853*side,.853,3.606),Vector3(.546,.168,.044),STOP,Finish.LIGHT)
		box(Vector3(1.051*side,.853,3.632),Vector3(.132,.162,.024),YELLOW,Finish.LIGHT)
		box(Vector3(.466*side,.715,3.376),Vector3(.117,.766,.143),DARK)
	box(Vector3(0,.386,3.452),Vector3(2.359,.16,.169),METAL,Finish.STEEL)
	registration(Vector3(0,.389,3.546),true)
