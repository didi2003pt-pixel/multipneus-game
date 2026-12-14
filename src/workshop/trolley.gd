extends "res://src/workshop/geometry.gd"
## The trolley's two roller forks slide under the tyre from positive X.
## The handle is behind the hydraulic ram so both sides remain clear.

func _ready() -> void:
	begin(false)
	zone("Trolley")
	shadow(0,0,1.58,1.65,0.7)
	for side: float in [-1,1]:
		var z := 0.465*side
		for x: float in [-0.38,0.34]:
			box(Vector3(x,0.115,z),Vector3(0.13,0.055,0.11),IRON)
			drum(Vector3(x,0.069,z),0.069,0.08,BLACK,FORWARD,Finish.RUBBER)
			drum(Vector3(x,0.069,z),0.035,0.085,STEEL,FORWARD)
		box(Vector3(-0.027,0.167,z),Vector3(0.895,0.102,0.14),ORANGE)
		for x: float in [-0.411,0.178]:
			box(Vector3(x,0.212,0.368*side),Vector3(0.046,0.088,0.167),IRON)
			drum(Vector3(x,0.236,0.346*side),0.032,0.075,WHITE,AXLE)
		drum(Vector3(-0.12,0.238,0.346*side),0.068,0.537,STEEL,AXLE)
		for i: int in 6:
			drum(Vector3(-0.346+i*0.09,0.238,0.346*side),0.069,0.018,DARK,AXLE)
		box(Vector3(0.345,0.653,0.31*side),Vector3(0.092,1.008,0.083),ORANGE)
		box(Vector3(0.294,0.632,0.31*side),Vector3(0.018,0.823,0.042),STEEL,Finish.STEEL)
		rod(Vector3(0.335,0.61,0.311*side),Vector3(0.025,0.19,z),0.029,DARK)
		drum(Vector3(0.345,1.142,0.32*side),0.042,0.217,BLACK,FORWARD,Finish.RUBBER)
	box(Vector3(0.315,0.171,0),Vector3(0.186,0.099,0.934),ORANGE)
	drum(Vector3(0.345,1.142,0),0.033,0.86,IRON,FORWARD)
	box(Vector3(0.345,0.977,0),Vector3(0.061,0.168,0.578),DARK)
	lettering("1,5 t",Vector3(0.307,0.977,0),0.103,YELLOW,-PI/2)
	lettering("1,5 t",Vector3(0.383,0.977,0),0.103,YELLOW,PI/2)
	drum(Vector3(0.35,0.441,0),0.086,0.474,ORANGE)
	drum(Vector3(0.35,0.756,0),0.041,0.279,WHITE)
	rod(Vector3(0.38,0.21,0),Vector3(0.53,0.165,0),0.031,IRON)
	box(Vector3(0.514,0.174,0),Vector3(0.155,0.037,0.151),BLACK,Finish.RUBBER,Vector3(0,0,-0.23))
	bake()
