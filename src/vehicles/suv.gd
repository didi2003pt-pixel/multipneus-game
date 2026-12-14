extends "res://src/vehicles/fleet_chassis.gd"
## Shares lights, door lines and the lower assemblies with the compact.
## The wider greenhouse, straighter tail and raised belt line are lofted
## in coachwork space, before fitting the longer wheelbase.

const DIMENSIONS := Vector3(1.076,.37/.329,1.405/1.275)
static var _panels: Dictionary = {}


class TouringBody:
	extends "res://src/vehicles/coachwork.gd"

	func _belt(z: float) -> float:
		return .946 + z*.026 - .054*smoothstep(-1.06,-1.95,z)

	func _cabin(u: float, v: float, t: float) -> Vector3:
		var point := super._cabin(u,v,t)
		var rear := smoothstep(.3,1,v)
		point.z += t * lerpf(-.109,.276,rear)
		point.y += t * (.060 + .019*rear)
		point.x += t * u * .04
		return point

	func _wheel_well(side: int, axle: float) -> void:
		super._wheel_well(side,axle)
		var last := Vector3.ZERO
		for i in 25:
			var angle := PI*i/24
			var radius := ARCH+.027
			var point := _side(side,axle-radius*cos(angle),.329+radius*sin(angle),.009)
			if i:
				_parts.beam(last,point,.049,.009,Vector3.RIGHT*side,TRIM)
			last = point

	func _doors(side: int) -> void:
		super._doors(side)
		var outward := Vector3.RIGHT*side
		for i in 14:
			var z := -.86 + .122*i
			var a := _side(side,z,.257,.008)
			var b := _side(side,z+.122,.257,.008)
			_parts.beam(a,b,.148,.029,outward,TRIM)
			_parts.beam(a,b,.019,.035,outward,SILVER)

	func _spoiler() -> void:
		super._spoiler()
		for side: int in [-1,1]:
			var previous := Vector3.ZERO
			for i in 13:
				var p := _cabin(side*.818,.039+i*.074,1)
				var lift := .023 if i in [0,12] else .06
				var next := p+Vector3.UP*lift
				if i in [0,1,6,11,12]:
					_parts.beam(p-Vector3.UP*.021,next,.066,.059,Vector3.RIGHT*side,TRIM)
				if i:
					_parts.beam(previous,next,.042,.058,Vector3.RIGHT*side,SILVER)
					_parts.beam(previous,next,.042,.003,Vector3.LEFT*side,SILVER)
				previous = next


func build(color: Color, plate: String) -> void:
	prepare(color,plate)
	if _panels.is_empty():
		_panels = TouringBody.new().build()
	for part: String in _panels:
		var panel: MeshInstance3D
		if part == "Paint" or part == "Glass":
			panel = surface(_panels[part],part == "Glass")
		else:
			panel = MeshInstance3D.new()
			panel.mesh = _panels[part]
			add_child(panel)
		panel.scale = DIMENSIONS
		panel.name = part
	for end: float in SIDES:
		var label := Label3D.new()
		label.font_size = 82
		label.pixel_size = .0011
		label.outline_size = 0
		label.modulate = BLACK
		label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		label.position = Vector3(end*.016,.447,end*2.092)*DIMENSIONS
		label.rotation.y = 0.0 if end == 1 else PI
		label.text = plate
		add_child(label)
		box(Vector3(end*.904,.205,0),Vector3(.138,.065,1.93),GRAPHITE)
		rod(Vector3(end*.967,.215,-.92),Vector3(end*.967,.215,.92),.017,STEEL)
		drum(Vector3(end*.635,.44,-2.186),.069,.106,BLACK,FORWARD)
		drum(Vector3(end*.635,.44,-2.246),.046,.016,LAMP,FORWARD,Finish.LIGHT)
		box(Vector3(0,.222,2.246*end),Vector3(.873,.048,.123),STEEL,Finish.STEEL)
		for rib in range(-2,3):
			box(Vector3(rib*.136,.222,2.308*end),Vector3(.063,.036,.012),BLACK)
	bake()
