extends RefCounted
## Metric profiles use (axial offset, radius). Rim, rubber and brake assembly
## share a wheel centre. Only the latter stays on the car when a wheel is off.

const Batch := preload("res://src/vehicles/mesh_batch.gd")
const ALLOY := Color("bdc8cf")
const GRAPHITE := Color("41474d")
const RUBBER := Color("2c2d30")
const RECESS := Color("101216")

static var _tire: ArrayMesh
static var _worn_tire: ArrayMesh
static var _rim: ArrayMesh
static var _rim_without_bolts: ArrayMesh
static var _brake: ArrayMesh


static func make_wheel(bolts: bool = true) -> Node3D:
	if _tire == null:
		_tire = _build_tire()
	if bolts and _rim == null:
		_rim = _build_rim(true)
	elif not bolts and _rim_without_bolts == null:
		_rim_without_bolts = _build_rim(false)
	var root := Node3D.new()
	var tire := MeshInstance3D.new()
	tire.name = "Tire"
	tire.mesh = _tire
	root.add_child(tire)
	var rim := MeshInstance3D.new()
	rim.name = "Rim"
	rim.mesh = _rim if bolts else _rim_without_bolts
	root.add_child(rim)
	return root


static func set_worn(wheel: Node3D, worn: bool) -> void:
	if worn and _worn_tire == null:
		_worn_tire = _build_tire(true)
	var tire := wheel.get_node("Tire") as MeshInstance3D
	tire.mesh = _worn_tire if worn else _tire


static func _polar(x: float, radius: float, angle: float) -> Vector3:
	return Vector3(x, radius * cos(angle), radius * sin(angle))


static func _ring(batch: Batch, a: Vector2, b: Vector2, color: Color, sides: int = 56, center: Vector3 = Vector3.ZERO) -> void:
	var direction := b - a
	for i in sides:
		var t := TAU * i / sides
		var u := TAU * (i + 1) / sides
		batch.quad(
			center + _polar(a.x, a.y, t), center + _polar(a.x, a.y, u),
			center + _polar(b.x, b.y, u), center + _polar(b.x, b.y, t),
			_polar(direction.y, -direction.x, (t + u) / 2.0), color)


static func _profile(batch: Batch, points: Array[Vector2], colors: Array[Color]) -> void:
	for i in colors.size():
		_ring(batch, points[i], points[i+1], colors[i])


static func _build_tire(worn: bool = false) -> ArrayMesh:
	var tire := Batch.new()
	var ribs := Color("36383b")
	var bead := Color("1d1e20")
	var profile: Array[Vector2] = [
		Vector2(.093, .199), Vector2(.102, .213), Vector2(.101, .218),
		Vector2(.108, .222), Vector2(.113, .241), Vector2(.114, .271),
		Vector2(.112, .286), Vector2(.113, .287), Vector2(.111, .290),
		Vector2(.106, .304), Vector2(.100, .315), Vector2(.089, .322),
	]
	var colors: Array[Color] = [bead, ribs, bead, RUBBER, RUBBER, RUBBER, ribs, RUBBER, RUBBER, ribs, RUBBER]
	if worn:
		for i in colors.size():
			colors[i] = colors[i].lerp(Color("877c6d"), .23)
	_profile(tire, profile, colors)
	profile.reverse()
	colors.reverse()
	for i in profile.size():
		profile[i].x = -profile[i].x
	_profile(tire, profile, colors)
	_ring(tire, Vector2(-.093, .199), Vector2(.093, .199), bead)
	_ring(tire, Vector2(.089, .322), Vector2(-.089, .322), bead)
	if worn:
		# Worn tread retains only shallow longitudinal grooves, with a dusty
		# contact patch and 2 mm of material left above the groove floor.
		for row in range(-2, 3):
			var x := .036 * row
			_profile(tire, [
				Vector2(x+.017, .322), Vector2(x+.016, .324),
				Vector2(x-.016, .324), Vector2(x-.017, .322),
			], [RUBBER, Color("53504e"), RUBBER])
		_lettering(tire)
		return tire.mesh(0.0, .92)
	# Opposing sipes slice the five longitudinal ribs in a chevron pattern.
	for row in range(-2, 3):
		var x := .037 * row
		var radius := .329 - .0006 * row * row
		var slope := .026 * signf(float(row)) if row != 0 else .015
		for i in 52:
			var start := TAU * i / 52.0 + .02 * absf(row)
			var end := start + TAU / 52.0 - .010
			var a := _polar(x - .016, radius, start)
			var b := _polar(x + .016, radius, start + slope)
			var c := _polar(x + .016, radius, end + slope)
			var d := _polar(x - .016, radius, end)
			tire.quad(a, b, c, d, _polar(0, 1, start), Color("323338"))
			tire.quad(a, d, _polar(x - .016, .321, end), _polar(x - .016, .321, start), Vector3.LEFT, bead)
			tire.quad(b, c, _polar(x + .016, .321, end + slope), _polar(x + .016, .321, start + slope), Vector3.RIGHT, bead)
			tire.quad(a, b, _polar(x + .016, .321, start + slope), _polar(x - .016, .321, start), b.cross(a), bead)
	_lettering(tire)
	return tire.mesh(0.0, .86)


static func _lettering(tire: Batch) -> void:
	# Embossed markings follow the sidewall, even on a spinning balancer.
	var strokes := {
		"M":"0600123036", "P":"0600303303", "R":"060030330336", "T":"0030 1016",
		"A":"060110203136 0333", "D":"06002031352606", "I":"0030 1016 0636",
		"L":"000636", "U":"000515253530", "B":"0600203132230333352606",
		"E":"30000636 0323", "S":"300003333606",
	}
	for spec: Array in [["MP RADIAL", 0.0], ["TUBELESS", PI]]:
		var label: String = spec[0]
		for i in label.length():
			var angle: float = spec[1] - (i - label.length() / 2.0) * .080
			for stroke: String in strokes.get(label[i], "").split(" ", false):
				var last := Vector3.ZERO
				for p in range(0, stroke.length(), 2):
					var offset := float(stroke[p]) * .013
					var radius := .269 - float(stroke[p+1]) * .0035
					var point := _polar(.1142, radius, angle - offset)
					if p > 0:
						tire.beam(last, point, .0028, .0008, Vector3.RIGHT, Color("494b50"))
					last = point


static func _build_rim(bolts: bool) -> ArrayMesh:
	var rim := Batch.new()
	_profile(rim, [
		Vector2(-.096, .198), Vector2(-.089, .191), Vector2(.093, .191),
		Vector2(.097, .196), Vector2(.104, .200), Vector2(.104, .207),
		Vector2(.100, .211), Vector2(-.096, .211), Vector2(-.096, .198),
	], [GRAPHITE, Color("333a42"), GRAPHITE, Color("757c84"), ALLOY, ALLOY, GRAPHITE, ALLOY])
	_profile(rim, [
		Vector2(.084, 0), Vector2(.084, .027), Vector2(.084, .030),
		Vector2(.080, .034), Vector2(.080, .073), Vector2(.074, .081),
		Vector2(.028, .077), Vector2(.028, 0),
	], [GRAPHITE, ALLOY, GRAPHITE, Color("747e89"), GRAPHITE, GRAPHITE, GRAPHITE])
	for i in 5:
		var angle := TAU * i / 5.0
		var socket := _polar(0, .054, angle)
		_ring(rim, Vector2(.081, 0), Vector2(.081, .016), RECESS, 12, socket)
		_ring(rim, Vector2(.081, .016), Vector2(.080, .018), ALLOY, 12, socket)
		if bolts:
			_ring(rim, Vector2(.098, 0), Vector2(.098, .010), ALLOY, 6, socket)
			_ring(rim, Vector2(.098, .010), Vector2(.094, .012), ALLOY, 6, socket)
			_ring(rim, Vector2(.094, .012), Vector2(.081, .012), GRAPHITE, 6, socket)
		for hand in [-1, 1]:
			var spoke := angle + PI / 5.0
			var a := _polar(.080, .064, spoke + hand * .24)
			var b := _polar(.080, .064, spoke - hand * .04)
			var c := _polar(.106, .120, spoke + hand * .009)
			var d := _polar(.106, .120, spoke + hand * .245)
			var e := _polar(.102, .201, spoke + hand * .387)
			var f := _polar(.102, .201, spoke + hand * .235)
			for face: Array in [[a,b,c,d], [d,c,f,e]]:
				rim.quad(face[0], face[1], face[2], face[3], Vector3.RIGHT, ALLOY)
				for edge in [0, 2]:
					var p: Vector3 = face[edge]
					var q: Vector3 = face[edge + 1]
					var depth := Vector3.LEFT * .038
					rim.quad(p, q, q + depth, p + depth, p - face[(edge + 3) % 4], GRAPHITE)
				for edge in [1, 3]:
					var p: Vector3 = face[edge]
					var q: Vector3 = face[(edge + 1) % 4]
					var depth := Vector3.LEFT * .038
					var bevel: Vector3 = (p - face[(edge + 3) % 4]).normalized() * .004
					var inset := bevel + Vector3.LEFT * .004
					rim.quad(p, q, q + inset, p + inset, Vector3.RIGHT, Color("818d99"))
					rim.quad(p + inset, q + inset, q + depth, p + depth, bevel, GRAPHITE)
				rim.quad(face[0] + Vector3.LEFT * .038, face[1] + Vector3.LEFT * .038,
					face[2] + Vector3.LEFT * .038, face[3] + Vector3.LEFT * .038, Vector3.LEFT, GRAPHITE)
	var valve := _polar(0, .183, .12)
	_ring(rim, Vector2(.105, .005), Vector2(.058, .005), RECESS, 8, valve)
	_ring(rim, Vector2(.105, 0), Vector2(.105, .005), ALLOY, 8, valve)
	return rim.mesh(.30, .27)


static func make_brake() -> MeshInstance3D:
	if _brake == null:
		var brake := Batch.new()
		_profile(brake, [
			Vector2(.045, 0), Vector2(.045, .032), Vector2(.025, .033),
			Vector2(.025, .072), Vector2(.006, .081), Vector2(.006, .093),
			Vector2(.006, .140), Vector2(.006, .145), Vector2(-.016, .145),
			Vector2(-.016, 0),
		], [GRAPHITE, ALLOY, Color("655d58"), GRAPHITE, Color("606365"),
			Color("8d9395"), GRAPHITE, GRAPHITE, GRAPHITE])
		for i in 5:
			var center := _polar(0, .054, TAU * i / 5.0)
			_ring(brake, Vector2(.026, 0), Vector2(.026, .011), RECESS, 8, center)
		for i in 20:
			for radius: float in [.111, .128]:
				var center := _polar(0, radius, TAU * i / 20.0 + radius * 4.5)
				_ring(brake, Vector2(.007, 0), Vector2(.007, .004), GRAPHITE, 5, center)
		brake.beam(Vector3(-.04, -.055, .123), Vector3(-.04, .055, .123), .067, .076, Vector3.RIGHT, Color("a83224"))
		_brake = brake.mesh(.25, .48)
	var part := MeshInstance3D.new()
	part.mesh = _brake
	return part
