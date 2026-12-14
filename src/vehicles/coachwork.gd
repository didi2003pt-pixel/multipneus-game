extends RefCounted
## Section loft for a compact hatchback. All /x/ coordinates are mirrored about
## the longitudinal centreline. The cabin, lights and trim sample the same shell.

const Batch := preload("res://src/vehicles/mesh_batch.gd")
const TRIM := Color("24272c")
const SEAM := Color("14191e")
const BLACK := Color("0d0f12")
const SILVER := Color("a8b2bc")
const RED := Color("981520")
const LED := Color("ff3437")
const SIDE_END := 1.88
const SILL := .155
const AXLE := 1.275
const ARCH := .376

var _body := Batch.new()
var _glass := Batch.new()
var _parts := Batch.new()
var _lights := Batch.new()


func build() -> Dictionary:
	for side: int in [-1, 1]:
		_fuselage(side)
		_windows(side)
		_doors(side)
		_mirror(side)
		_lamps(side)
		_bumper(side)
	_spoiler()
	var lights := _lights.mesh(0.0, .24)
	var material := lights.surface_get_material(0) as StandardMaterial3D
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return {
		"Paint": _body.mesh(.3, .24, true), "Glass": _glass.mesh(.1, .16, true),
		"Trim": _parts.mesh(.18, .43), "Lights": lights,
	}


func _grid(batch: Batch, u: Array, v: Array, sample: Callable, normal: Vector3, color: Color = Color.WHITE) -> void:
	var previous: Array[Vector3] = []
	for row: float in v:
		var current: Array[Vector3] = []
		for x: float in u:
			current.append(sample.call(x, row))
		if not previous.is_empty():
			for i in u.size() - 1:
				batch.quad(previous[i], previous[i + 1], current[i + 1], current[i], normal, color)
		previous = current


func _belt(z: float) -> float:
	return .922 + z * .041 - .100 * smoothstep(-1.06, -1.95, z) - .030 * smoothstep(1.70, 1.93, z)


func _width(z: float) -> float:
	return .870 + .026 * smoothstep(.60, 1.26, absf(z)) - .084 * smoothstep(1.56, 1.98, absf(z))


func _cut(z: float) -> float:
	var offset := absf(absf(z) - AXLE)
	if offset > ARCH + .00001:
		return SILL
	return .329 + sqrt(maxf(0.0, ARCH * ARCH - offset * offset))


func _side(side: int, z: float, y: float, lift: float = 0.0) -> Vector3:
	var h := (y - SILL) / (_belt(z) - SILL)
	var x := _width(z) - .071 * smoothstep(.38, 0, h)
	x += .008 * smoothstep(.48, .72, h) - .018 * smoothstep(.72, .79, h)
	x -= .071 * smoothstep(.81, 1.0, h)
	var distance := Vector2(absf(z) - AXLE, maxf(0.0, y - .329)).length()
	x += .022 * smoothstep(ARCH + .105, ARCH, distance)
	return Vector3(side * (x + lift), y, z)


func _deck(side: int, u: float, z: float) -> Vector3:
	var shoulder := _side(side, z, _belt(z))
	var edge := smoothstep(.62, 1.0, u)
	var center := 1.0 - u * u
	var reach := .175 * (1.0 - edge * .74 - .26 * u * u)
	var hood := smoothstep(-.74, -1.45, z)
	var crease := .017 * smoothstep(.55, .81, u) * (1.0 - edge)
	return Vector3(
		shoulder.x * u,
		shoulder.y + .034 * center + hood * crease,
		z + signf(z) * smoothstep(1.54, SIDE_END, absf(z)) * reach)


func _end(end: int, u: float, y: float, offset: float = 0.0) -> Vector3:
	var z := SIDE_END * end
	var corner := _side(1, z, y)
	var deck := _deck(1, absf(u), z)
	var t := smoothstep(.52, _belt(z), y)
	var h := (y - SILL) / (_belt(z) - SILL)
	var x := lerpf(corner.x, _width(z) - .017, (1.0 - absf(u)) * .8)
	x = lerpf(x, _side(1, z, _belt(z)).x, t * (1.0 - absf(u)))
	var lip := .009 - .050 * smoothstep(.4, 0.0, h) - .009 * smoothstep(.57, .81, h)
	return Vector3(u * x, y + t * (deck.y - _belt(z)), deck.z + end * (offset + lip * (1.0 - u * u)))


func _fuselage(side: int) -> void:
	var outward := Vector3.RIGHT * side
	var lengths := [-SIDE_END, -1.84, -1.78, -1.70, -.82, -.67, -.50, -.2, .15, .41, .67, .82,
		1.70, 1.78, 1.84, SIDE_END]
	for axle: float in [-AXLE, AXLE]:
		lengths.append(axle - ARCH - .0001)
		lengths.append(axle + ARCH + .0001)
		for i in 25:
			lengths.append(axle - ARCH * cos(PI * i / 24.0))
		_wheel_well(side, axle)
	lengths.sort()
	var heights := [0.0, .056, .14, .29, .45, .60, .70, .72, .79, .84, .89, .93, .97, 1.0]
	var spans := [0.0, .19, .40, .54, .62, .70, .75, .80, .85, .90, .95, .98, 1.0]
	_grid(_body, lengths, heights, func(z: float, h: float) -> Vector3:
		return _side(side, z, maxf(_cut(z), lerpf(SILL, _belt(z), h))), outward)
	_grid(_body, spans, lengths, func(u: float, z: float) -> Vector3:
		return _deck(side, u, z), Vector3.UP)
	_grid(_body, spans, heights, func(u: float, h: float) -> Vector3:
		return _end(side, u, lerpf(SILL, _belt(SIDE_END * side), h)), Vector3.BACK * side)
	_grid(_body, spans, heights, func(u: float, h: float) -> Vector3:
		return _end(side, -u, lerpf(SILL, _belt(SIDE_END * side), h)), Vector3.BACK * side)
	# Slim black threshold and chassis, recessed between the wheel housings.
	_parts.beam(Vector3(side * .808, .183, -.89), Vector3(side * .808, .183, .89), .055, .066, outward, TRIM)
	_parts.beam(Vector3(0, .29, 0), Vector3(.523 * side, .29, 0), 3.78, .124, Vector3.DOWN, BLACK)
	for end: float in [-1.0, 1.0]:
		var inner := .528
		var edge := end * (AXLE - ARCH)
		_parts.quad(Vector3(side * inner, .175, edge), Vector3(side * inner, .175, 0),
			_side(side, 0, SILL), _side(side, edge, SILL), Vector3.DOWN, BLACK)
	# Bonnet section joint.
	var seam := Vector3.ZERO
	for z: float in [-1.88,-1.84,-1.78,-1.70,-1.61,-1.48,-1.27,-1.04,-.87,-.80]:
		var point := _deck(side, .76 + .11 * (z + 1.88), z) + Vector3.UP * .0035
		if seam != Vector3.ZERO:
			_parts.beam(seam, point, .008, 0.0, Vector3.UP, SEAM)
		seam = point


func _wheel_well(side: int, axle: float) -> void:
	var outward := Vector3.RIGHT * side
	var rim: Array[Vector2] = [Vector2(-ARCH, SILL)]
	for i in 25:
		var angle := PI * i / 24.0
		rim.append(Vector2(-ARCH * cos(angle), .329 + ARCH * sin(angle)))
	rim.append(Vector2(ARCH, SILL))
	var hub := Vector3(side * .513, .329, axle)
	var previous: Array[Vector3] = []
	for point in rim:
		var radial := Vector2(point.x, maxf(0, point.y - .329)).normalized()
		var p := _side(side, axle + point.x, point.y, .004)
		var q := _side(side, axle + point.x + radial.x * .022, point.y + radial.y * .022, .004)
		var inner := Vector3(hub.x, point.y, p.z)
		var lip := p - outward * .027 + Vector3(0, -radial.y, -radial.x) * .009
		if not previous.is_empty():
			var inside := Vector3(0, -radial.y, -radial.x)
			_parts.quad(previous[0], previous[1], q, p, outward, TRIM)
			_parts.quad(previous[0], p, lip, previous[2], inside, SEAM)
			_parts.quad(previous[2], lip, inner, previous[3], inside, BLACK)
			_parts.quad(previous[3], inner, hub, hub, outward, BLACK)
		previous = [p,q,lip,inner]
	_parts.quad(previous[3], Vector3(hub.x, SILL, axle - ARCH), hub, hub, outward, BLACK)
	_parts.beam(Vector3(side * .512, .329, axle), Vector3(side * .512, .595, axle), .068, .17, outward, TRIM)
	_parts.beam(Vector3(side * .513, .329, axle), Vector3(side * .513, .294, axle), .134, .248, outward, BLACK)


func _cabin(u: float, v: float, t: float) -> Vector3:
	var z_front := lerpf(-1.025 + .187 * u * u, -.211 + .115 * u * u, t)
	var z_rear := lerpf(1.877 - .128 * u * u, 1.382 - .095 * u * u, t)
	z_front -= .104 * t * (1.0 - t)
	z_rear += .128 * t * (1.0 - t)
	var z := lerpf(z_front, z_rear, v)
	var width := _width(z) - .083
	var x := u * (lerpf(width, .650, t) + .133 * t * (1.0 - t))
	var roof := 1.465 - .047 * u * u - .047 * pow(2.0 * v - 1.0, 2.0)
	var base := _belt(z) + .028 * (1.0 - u * u) - .019
	return Vector3(x, lerpf(base, roof, t), z)


func _windows(side: int) -> void:
	var spans := [0.0, .23, .42, .6, .76, .86, .92, .96, .987, 1.0]
	var height := [0.0, .11, .33, .50, .67, .78, .92, 1.0]
	var length := [0.0, .09, .27, .49, .66, .80, .93, 1.0]
	_grid(_body, spans, length, func(u: float, v: float) -> Vector3:
		return _cabin(side * u, v, 1.0), Vector3.UP)
	# Windscreens are framed by polished A/C pillars.
	for v: float in [0.0, 1.0]:
		var normal := Vector3(0, .88, 2.0 * v - 1.0)
		var sample := func(u: float, t: float) -> Vector3: return _cabin(side * u, v, t)
		var glass_span := [0.0, .2, .4, .60, .75, .85, .905, .933]
		_grid(_glass, glass_span, [.041, .11, .33, .50, .67, .78, .92, .964], sample, normal)
		_grid(_parts, glass_span, [0.0, .041], sample, normal, TRIM)
		_grid(_parts, glass_span, [.964, 1.0], sample, normal, SEAM)
		_grid(_parts, [.933, .948], height, sample, normal, SEAM)
		_grid(_body, [.948, .972, .99, 1.0], height, sample, normal)
	# Side windows. C-pillar widens as the beltline sweeps towards the roof.
	var outward := Vector3.RIGHT * side
	var edge := func(p: float, t: float) -> Vector3:
		var b := lerpf(.472, .426, t)
		var c := lerpf(.92, .758, t * t)
		var v := p * b * 2.0 if p < .50 else lerpf(b, c, (p - .50) * 2.0)
		return _cabin(side, v, t)
	var rows := [.107, .24, .45, .60, .76, .869, .895]
	var columns := [0.0, .028, .038, .064, .22, .39, .468, .534, .65, .76, .87, .958, .992, 1.0]
	_grid(_body, columns, [0.0, .054, .071], edge, outward)
	_grid(_parts, columns, [.071, .085], edge, outward, SILVER)
	_grid(_parts, columns, [.085, .107], edge, outward, SEAM)
	_grid(_parts, columns, [.895, .922], edge, outward, SEAM)
	_grid(_body, columns, [.922, .960, 1.0], edge, outward)
	_grid(_body, [0.0, .028], rows, edge, outward)
	_grid(_parts, [.028, .038], rows, edge, outward, SEAM)
	_grid(_glass, [.038, .064, .22, .39, .468], rows, edge, outward)
	_grid(_parts, [.468, .50, .534], rows, edge, outward, SEAM)
	_grid(_glass, [.534, .65, .76, .87, .958, .992], rows, edge, outward)
	_grid(_parts, [.992, 1.0], rows, edge, outward, SEAM)
	_grid(_body, [0.0, .25, .6, .90, 1.0], [0.0, .054, .071, .085, .107, .24, .45, .60, .76, .869, .895, .922, .96, 1.0],
		func(q: float, t: float) -> Vector3: return _cabin(side, lerpf(lerpf(.92, .758, t*t), 1.0, q), t), outward)
	# Wiper sweep at the foot of the windscreen.
	for i in 6:
		var u := float(i) / 8.0
		_parts.beam(_cabin(side * u, 0, .073) + Vector3.FORWARD * .006,
			_cabin(side * (u+.125), 0, .073) + Vector3.FORWARD * .006, .015, .009, Vector3.FORWARD, TRIM)


func _doors(side: int) -> void:
	var outward := Vector3.RIGHT * side
	for seam: Array in [[-.82,-.81,-.78,-.77,-.769,-.767,-.766,-.766,-.764,-.762,-.762,-.760],
		[.383,.383,.382,.378,.373,.365,.358,.355,.351,.348,.344,.342],
		[1.46,1.43,1.402,1.35,1.293,1.18,1.008,.974,.88,.86,.852,.845]]:
		var heights := [1.0,.96,.93,.89,.84,.79,.72,.69,.50,.29,.16,.07]
		var last := Vector3.ZERO
		for i in heights.size():
			var z: float = seam[i]
			var y := lerpf(SILL, _belt(z), heights[i])
			if y < _cut(z):
				continue
			var point := _side(side, z, y, .005)
			if not last.is_zero_approx():
				for k in 4:
					var a := last.lerp(point, k / 4.0)
					var b := last.lerp(point, (k + 1) / 4.0)
					_parts.beam(_side(side, a.z, a.y, .005), _side(side, b.z, b.y, .005), .006, 0, outward, SEAM)
			last = point
	for z: float in [.208, 1.065]:
		var center := _side(side, z, lerpf(SILL, _belt(z), .84), .003)
		_parts.beam(center + Vector3.FORWARD * .084, center + Vector3.BACK * .084, .048, .012, outward, TRIM)
		_body.beam(center + Vector3.FORWARD * .084, center + Vector3.BACK * .084, .031, .028, outward, Color.WHITE)
		_parts.beam(center + Vector3.FORWARD * .062, center + Vector3.BACK * .064, .012, .029, outward, SILVER)


func _mirror(side: int) -> void:
	var outward := Vector3.RIGHT * side
	_parts.beam(Vector3(side * .773, .962, -.668), Vector3(side * .938, 1.01, -.674), .069, .058, Vector3.UP, TRIM)
	var center := Vector3(side * .965, 1.054, -.669)
	var surface := func(angle: float, z: float) -> Vector3:
		var taper := sqrt(1.0 - z * z)
		return center + Vector3(.123 * cos(angle) * taper, .060 * sin(angle) * taper, z * .102)
	for i in 16:
		var start := TAU * i / 16.0
		var end := TAU * (i + 1) / 16.0
		var radial := Vector3(cos(start), sin(start), 0)
		_grid(_body if i < 8 else _parts, [start, end], [-1.0,-.8,-.52,-.20,.12,.32], surface,
			radial + Vector3.FORWARD * .32, Color.WHITE if i < 8 else TRIM)
		var a: Vector3 = surface.call(start, .32)
		var b: Vector3 = surface.call(end, .32)
		var back := center + Vector3.BACK * .03264
		_parts.quad(a,b,b.lerp(back,.17),a.lerp(back,.17), Vector3.BACK, TRIM)
		_glass.quad(a.lerp(back,.17),b.lerp(back,.17),back,back,Vector3.BACK,Color.WHITE)


func _stripe(end: int, side: int, points: Array, color: Color, lift: float = .012, light: bool = false) -> void:
	var surface := _lights if light else _parts
	for i in points.size() - 1:
		var a: Array = points[i]
		var b: Array = points[i + 1]
		surface.quad(_end(end, side * a[0], a[1], lift), _end(end, side * a[0], a[2], lift),
			_end(end, side * b[0], b[2], lift), _end(end, side * b[0], b[1], lift), Vector3.BACK * end, color)


func _lamps(side: int) -> void:
	# Two swept LED blades over the front projector recess.
	_stripe(-1, side, [[0,.54,.696],[.27,.54,.699],[.44,.55,.690],[.61,.59,.664],[.74,.64,.65]], BLACK)
	_stripe(-1, side, [[0,.552,.564],[.27,.552,.564],[.44,.562,.574],[.61,.601,.613]], SILVER, .019)
	_stripe(-1, side, [[.37,.606,.701],[.53,.61,.725],[.67,.616,.738],
		[.74,.628,.742],[.82,.649,.737],[.89,.676,.730],[.95,.710,.722]], SEAM, .019)
	_stripe(-1, side, [[.43,.665,.684],[.53,.678,.698],[.68,.697,.714],[.74,.701,.719],
		[.82,.706,.722],[.89,.710,.718]], Color("cef2ff"), .031, true)
	_stripe(-1, side, [[.57,.637,.646],[.68,.647,.662],[.74,.658,.675],[.82,.679,.697]],
		Color("c1e0f0"), .030, true)
	# Connected rear light bar and raised wraparound lamp.
	_stripe(1, side, [[0,.735,.824],[.30,.741,.832],[.48,.746,.839],[.62,.752,.856],
		[.71,.752,.863],[.80,.767,.869],[.87,.782,.872],[.95,.815,.874],[1.0,.827,.873]], TRIM, .012)
	_stripe(1, side, [[0,.774,.797],[.3,.779,.802],[.48,.782,.808],[.62,.790,.818],
		[.71,.798,.829],[.80,.808,.841],[.87,.822,.849],[.95,.837,.858],[1.0,.845,.861]], RED, .018)
	_stripe(1, side, [[.42,.789,.795],[.6,.796,.806],[.71,.805,.816],[.8,.817,.827],
		[.87,.829,.839],[.95,.843,.853],[.989,.850,.856]], LED, .029, true)
	_stripe(1, side, [[.5,.752,.768],[.6,.757,.777],[.71,.763,.785],[.8,.775,.794],[.87,.792,.806]], LED, .029, true)
	var edge := _end(1, side, .827, .012)
	var top := _end(1, side, .873, .012)
	for i in 5:
		var z := SIDE_END - .042 * i
		var a := _side(side, z, .827 + .010*i, .006)
		var b := _side(side, z, .873, .006)
		_parts.quad(edge,top,b,a,Vector3.RIGHT * side, RED)
		edge = a
		top = b


func _bumper(end: int) -> void:
	var normal := Vector3.BACK * end
	var center := Vector3(0, .447, 2.084 * end)
	var mount := center - normal * .052
	_parts.beam(mount + Vector3.LEFT * .29, mount + Vector3.RIGHT * .29, .146, .055, normal, TRIM)
	_parts.beam(center + Vector3.LEFT * .262, center + Vector3.RIGHT * .262, .11, .006, normal, Color("f5f4e7"))
	_parts.beam(center + Vector3.LEFT * end * .262, center + Vector3.LEFT * end * .229, .11, .007, normal, Color("2150ab"))
	for side: int in [-1, 1]:
		_stripe(end, side, [[0,.152,.229],[.28,.152,.23],[.48,.152,.239],[.62,.152,.25],
			[.71,.152,.29],[.8,.152,.287],[.89,.152,.262],[.95,.152,.222],[1,.152,.188]], TRIM)
		if end == -1:
			_stripe(end, side, [[0,.23,.33],[.3,.231,.33],[.44,.241,.33],[.57,.253,.269]], BLACK, .016)
			_stripe(end, side, [[0,.33,.493],[.3,.33,.491],[.44,.33,.439],[.57,.269,.269]], BLACK, .016)
			for i in 4:
				var h := .255 + i * .039
				_stripe(end, side, [[0,h,h+.011],[.514-i*.029,h,h+.011]], Color("3c4248"), .021)
			_stripe(end, side, [[.62,.261,.378],[.7,.257,.43],[.8,.274,.47],[.858,.32,.49],[.89,.462,.488]], BLACK, .016)
			_stripe(end, side, [[.652,.303,.319],[.7,.304,.319],[.8,.318,.341],[.84,.346,.357]], SILVER, .024)
		else:
			_stripe(end, side, [[.60,.373,.390],[.72,.380,.412],[.81,.393,.425],[.88,.410,.434]], RED, .019)
			var outline := [[0,.546], [.27,.545], [.42,.55], [.59,.563], [.657,.58], [.69,.63],
				[.71,.695], [.72,.75], [.736,.86], [.756,.9], [.784,.946]]
			for j in outline.size() - 1:
				var start := _end(end, side * outline[j][0], outline[j][1], .004)
				var finish := _end(end, side * outline[j+1][0], outline[j+1][1], .004)
				_parts.beam(start, finish, .007, .001, normal, SEAM)
			for i in 3:
				var point := _end(end, (.09 + .138 * i) * side, .205, .014)
				_parts.beam(point + Vector3.DOWN * .053, point + Vector3.UP * .03, .024, .027, normal, SEAM)
		# Distinctive, unbranded chevron.
		var crest := Vector3(0, .628 if end < 0 else .645, 2.071 * end)
		_parts.beam(crest + Vector3.DOWN * .017, crest + Vector3(side * .056,.018,0), .017, .011, normal, SILVER)
		_parts.beam(crest + Vector3.DOWN * .034, crest + Vector3(side * .046,-.006,0), .009, .011, normal, SILVER)


func _spoiler() -> void:
	for i in range(-8,8):
		var a := _cabin(i / 8.0, 1.0, 1.0)
		var b := _cabin((i+1) / 8.0, 1.0, 1.0)
		var shelf := Vector3(0,.008,.153)
		var drop := Vector3.DOWN * .031
		_body.quad(a,b,b+shelf,a+shelf,Vector3.UP,Color.WHITE)
		_parts.quad(a+drop,b+drop,b+shelf+drop,a+shelf+drop,Vector3.DOWN,SEAM)
		_parts.quad(a+shelf,b+shelf,b+shelf+drop,a+shelf+drop,Vector3.BACK,RED if absf(i+.5) < 3 else TRIM)
		if i == -8 or i == 7:
			var edge := a if i < 0 else b
			_parts.quad(edge,edge+shelf,edge+shelf+drop,edge+drop,Vector3.RIGHT * i,TRIM)
	for i in range(-3,6):
		var a := _cabin(i * .085, 1.0, .106)
		var b := _cabin((i+1) * .085, 1.0, .106)
		_parts.beam(a + Vector3.BACK * .008, b + Vector3.BACK * .008, .016, .014, Vector3.BACK, TRIM)
