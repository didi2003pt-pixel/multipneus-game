extends Node3D

# Measurements are in centimetres. Each moving part uses one vertex-coloured mesh.
const SKIN := [Color("d89b74"), Color("c5845e"), Color("955641"), Color("ac6b48"), Color("deb085"), Color("c07d5a")]
const HAIR := [Color("48241c"), Color("524943"), Color("241921"), Color("2a1c17"), Color("b1aa9e"), Color("1e141a")]
const IRIS := [Color("416f61"), Color("523123"), Color("553021"), Color("38251f"), Color("535d6b"), Color("59411c")]
const COAT := [Color("167578"), Color("98431f"), Color("7c2438"), Color("366c98"), Color("3d603c"), Color("ad4b2b")]
const PANTS := [Color("263752"), Color("72614f"), Color("282635"), Color("232937"), Color("58483b"), Color("283e59")]
const SHIRT := [Color("f9e9cf"), Color("283541"), Color("f5d9bb"), Color("ecedda"), Color("efe1be"), Color("efe4cf")]
const SHOES := [Color("e9e2d4"), Color("583d2b"), Color("322030"), Color("804621"), Color("3c2b21"), Color("513b2c")]
const GOLD := Color("f6c575")
const DARK := Color("1b171e")
const SCALE_FACTOR := [0.0097, 0.01025, 0.00987, 0.0105, 0.0099, 0.0096]

const PROFILES := [0, 1, 2, 1, 1, 0]
var _customer := -1
var _index: int = -1
var _skin: Color
var _hair: Color
var _coat: Color
var _body: Node3D
var _torso: MeshInstance3D
var _head: MeshInstance3D
var _eyes: MeshInstance3D
var _arms: Array[MeshInstance3D] = []
var _legs: Array[MeshInstance3D] = []
var _material := StandardMaterial3D.new()
var _time: float = 0.0
var _stride: float = 0.0
var _travel: float = 0.0
var _previous: Vector3
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func set_client(index: int) -> void:
	if index == _customer and _body:
		return
	_customer = clampi(index, 0, PROFILES.size()-1)
	_index = PROFILES[_customer]
	_skin = SKIN[_customer]
	_hair = HAIR[_customer]
	_coat = COAT[_customer]
	_time = _index * 0.8
	_previous = position
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.roughness = 0.8
	if _body:
		remove_child(_body)
		_body.queue_free()
		_legs.clear()
		_arms.clear()
	_body = Node3D.new()
	_body.name = "Customer"
	_body.scale = Vector3.ONE * SCALE_FACTOR[_customer]
	add_child(_body)
	_clothes()
	_torso = _part(_body, "Torso", Vector3(0, 96, 0))
	for side: int in [-1, 1]:
		_leg(side)
		_legs.append(_part(_body, "Leg", Vector3(0, 88, 0)))
		_arm(side)
		_arms.append(_part(_torso, "Sleeve", Vector3(0, 44, 0)))
	_face()
	_hairstyle()
	_head = _part(_torso, "Head", Vector3(0, 55, 1.5))
	_expression()
	_eyes = _part(_head, "Eyes", Vector3(0, 11.1, 0))


func _process(delta: float) -> void:
	if not _body or not is_visible_in_tree():
		return
	_time += delta
	var distance := position.distance_to(_previous)
	_previous = position
	_travel = move_toward(_travel, clampf(distance / maxf(delta, 0.001), 0.0, 1.0), delta * 9.0)
	_stride += delta * 8.3 * _travel
	var gait := sin(_stride) * _travel
	for side in 2:
		var direction := 1.0 if side == 0 else -1.0
		_legs[side].rotation.x = 0.32 * direction * gait
		_arms[side].rotation.x = direction * (0.024 * sin(1.7 * _time) - 0.24 * gait)
	_body.position.y = absf(gait) * 0.013
	_torso.rotation.z = 0.012 * sin(_time * 1.11)
	_torso.rotation.y = 0.042 * sin(_time * 0.87) - 0.09 * gait
	_torso.scale.y = 1.0 + 0.005 * sin(_time * 2.45)
	_head.rotation = Vector3(0.025 * sin(_time * 1.85), 0.085 * sin(_time * 0.77), 0.029 * cos(_time * 1.4))
	var blink := absf(fmod(_time, 3.71) - 2.27)
	_eyes.scale.y = 0.085 + 0.915 * smoothstep(0.0, 0.08, blink)


func _face() -> void:
	var width := 1.08 if _index == 1 else 1.0
	var jaw := 6.7 if _index == 1 else 5.8
	_loft(_skin, [
		[0.0, 0.1, 0.1, 6.5], [0.3, 2.3, 2.2, 6.9], [1.1, 3.9, 4.7, 5.0],
		[2.8, jaw, 7.2, 2.7], [5.0, 6.75 * width, 8.75, 1.48],
		[8.3, 7.87 * width, 9.48, 1.12], [10.0, 8.0 * width, 9.5, 1.05],
		[11.5, 7.97 * width, 9.5, 0.8], [13.5, 8.05 * width, 9.86, 0.85],
		[16.0, 8.1 * width, 9.83, 0.8], [19.25, 7.5 * width, 9.1, 0.5],
		[21.4, 6.1, 7.6, 0.45], [23.1, 3.8, 4.3, 0.4], [23.8, 0.05, 0.05, 0.25],
	], 24, 2.45)
	# The bridge blends into the brow. The tip is slightly warmer.
	_loft(_skin, [[6.5, 0.5, 0.45, 10.37], [6.82, 1.38, 1.22, 10.92],
		[7.43, 1.33, 1.63, 10.99], [8.14, 0.92, 1.41, 10.85],
		[11.3, 0.75, 0.56, 10.07], [13.5, 1.4, 0.7, 9.9]])
	for s: int in [-1, 1]:
		_oval(Vector3(s * 1.02, 7.15, 11.05), Vector3(0.72, 0.58, 0.87), _skin)
		_oval(Vector3(s * 0.93, 6.85, 11.62), Vector3(0.38, 0.18, 0.28), _skin.darkened(0.47))
		_oval(Vector3(s * 8.0 * width, 8.7, 0.42), Vector3(1.5, 2.7, 1.45), _skin)
		_oval(Vector3(s * 8.5 * width, 8.9, 1.21), Vector3(0.68, 1.68, 0.77), _skin.darkened(0.19))
		if _index != 1:
			_oval(Vector3(s * 8.4, 6.43, 1.56), Vector3.ONE * 0.44, GOLD)
			_hoop(Vector3(s * 8.39, 5.35, 1.51), Vector2(0.62, 1.13), GOLD, 0.12)
		var brow := _hair.darkened(0.2)
		_tube(brow, [Vector3(s * 1.28, 13.0, 10.63), Vector3(s * 2.5, 13.59, 10.56),
			Vector3(s * 4.42, 13.71, 9.83), Vector3(s * 5.37, 13.43, 9.09),
			Vector3(s * 6.31, 12.92, 8.14)], [0.19, 0.43, 0.37, 0.23, 0.04])
		if _index == 0:
			for mark: Vector3 in [Vector3(3.13, 8.83, 10.2), Vector3(3.79, 8.64, 10.0), Vector3(4.5, 9.04, 9.5)]:
				mark.x *= s
				_oval(mark, Vector3.ONE * 0.114, _skin.darkened(0.24), 6, 4)
	var lip := Color("b44c47") if _index == 0 else Color("8a3743")
	if _index == 1:
		lip = Color("985343")
	_tube(lip, [Vector3(-3.03, 4.63, 9.83), Vector3(-1.75, 4.33, 10.18),
		Vector3(0, 4.18, 10.2), Vector3(1.61, 4.33, 10.18), Vector3(3.03, 4.72, 9.83)],
		[0.08, 0.31, 0.41, 0.31, 0.08])
	_tube(lip.darkened(0.4), [Vector3(-3.12, 4.67, 9.77), Vector3(-1.9, 4.55, 10.22),
		Vector3(-0.74, 4.63, 10.37), Vector3(0, 4.48, 10.42), Vector3(0.74, 4.63, 10.37),
		Vector3(1.9, 4.55, 10.22), Vector3(3.12, 4.79, 9.77)], [0.07, 0.16, 0.22, 0.16, 0.22, 0.16, 0.07])


func _expression() -> void:
	for s: int in [-1, 1]:
		var x := 3.34 * s
		var forward := 0.12 if _index == 1 else 0.0
		var origin := Vector3(x, 0, 9.95 + forward)
		var tilt := Basis(Vector3.UP, 0.35 * s)
		_oval(origin, Vector3(1.83, 0.87, 0.58), Color("fff5e3"), 16, 8, tilt)
		_oval(Vector3(s * 3.18, 0.05, 10.38 + forward), Vector3(0.8, 0.86, 0.28), IRIS[_customer], 12, 8, tilt)
		_oval(Vector3(s * 3.17, 0.095, 10.58 + forward), Vector3(0.49, 0.57, 0.15), DARK, 12, 8, tilt)
		_oval(Vector3(s * 3.15 - 0.13, 0.36, 10.74 + forward), Vector3.ONE * 0.13, Color.WHITE, 8)
		var lash := [Vector3(-1.82 * s, -0.18, 0.05), Vector3(-1.12 * s, 0.54, 0.23),
			Vector3(0, 0.81, 0.3), Vector3(1.02 * s, 0.66, 0.33), Vector3(1.71 * s, 0.07, 0.21),
			Vector3(2.07 * s, 0.22, 0.15)]
		for i in lash.size():
			lash[i] = origin + tilt * lash[i]
		_tube(DARK, lash, [0.045, 0.135, 0.17, 0.19, 0.16, 0.02])


func _hairstyle() -> void:
	match _index:
		0:
			# Swept auburn hair gathered into a loose topknot.
			_oval(Vector3(0, 14.6, -3.1), Vector3(9.33, 10.9, 8.8), _hair, 18)
			_oval(Vector3(-0.88, 19.58, 9.91), Vector3(3.21, 1.86, 1.08), _hair)
			_oval(Vector3(0.3, 22.4, -7.1), Vector3(6.51, 5.87, 6.5), _hair, 15)
			_oval(Vector3(0.3, 20.05, -6.4), Vector3(6.6, 0.53, 6.4), _coat)
			for s: int in [-1, 1]:
				var center := Vector3(3.8 * s, 19.16, 3.54)
				var lean := Basis(Vector3.BACK, -s * 0.74)
				_oval(center, Vector3(7.5, 5.6, 7.8), _hair, 16, 10, lean)
				for k in 3:
					var f := float(k)
					_tube(_hair.lightened(0.064 if k == 1 else 0.026), [
						Vector3(-2, 19.53 + f, 11.39 - 0.16 * f), Vector3(-2 + s * 0.95, 18.61 + f, 11.31), Vector3(s * 3, 17.45 + f, 11.43),
						Vector3(s * 6.88, 16.03 + f, 10.25), Vector3(s * 8.18, 13.1 + f, 7.17),
						Vector3(s * 7.82, 8.6 + f, 4.48)], [0.17, 0.35, 0.47, 0.62, 0.52, 0.04])
				_tube(_hair, [Vector3(s * 6.2, 17.5, 8), Vector3(s * 7.94, 13.3, 5.65),
					Vector3(s * 8.34, 9.1, 4), Vector3(s * 7.84, 5.1, 4.74)], [2.4, 1.67, 0.83, 0.09])
		1:
			_beard_and_cap()
		2:
			_oval(Vector3(0, 15.6, -3.45), Vector3(10.43, 10.75, 10.38), _hair)
			var rng := RandomNumberGenerator.new()
			rng.seed = 32
			for i in 30:
				var a := i * 2.4
				var radius := sqrt(float(i) / 30.0)
				var knot := Vector3(9.9 * radius * cos(a), 23.8 - 7.1 * radius * radius, -2.05 + radius * sin(a) * 10.0)
				_oval(knot, Vector3.ONE * rng.randf_range(3.5, 5.3), _hair.lightened(rng.randf_range(0, 0.042)), 9, 6)
			var frame := Color("40252a")
			for s: int in [-1, 1]:
				_hoop(Vector3(s * 3.7, 11.02, 11.27), Vector2(2.93, 2.32), frame, 0.21)
				_tube(GOLD, [Vector3(s * 6.65, 11.82, 11.32), Vector3(s * 8.2, 11.7, 6),
					Vector3(s * 8.33, 11.4, 0)], [0.16, 0.15, 0.14])
			_tube(frame, [Vector3(-0.9, 11.56, 11.32), Vector3(0, 11.82, 11.4),
				Vector3(0.9, 11.56, 11.32)], [0.18, 0.18, 0.18])


func _beard_and_cap() -> void:
	var beard := _hair.lightened(0.06)
	_oval(Vector3(0, 13.78, -2.88), Vector3(9.28, 9.74, 8.94), beard, 18)
	_loft(beard, [[-0.8, 0.1, 0.1, 6], [-0.38, 3.21, 3.74, 6.28], [0.87, 5.27, 5.9, 4.72],
		[2.43, 6.92, 7.65, 3.0], [3.7, 7.12, 7.7, 2.07]], 18, 2.5)
	for s: int in [-1,1]:
		_tube(beard, [Vector3(s * 7.97, 15.7, 2.9), Vector3(s * 7.8, 9, 3.46),
			Vector3(s * 6.49, 5.55, 6.67), Vector3(s * 4.42, 3.63, 8.65), Vector3(s * 2, 2, 8.1)],
			[1.46, 1.27, 1.66, 1.74, 1.81])
		_tube(_hair, [Vector3(0.0, 5.72, 10.38), Vector3(s * 1.75, 5.67, 10.34),
			Vector3(s * 3.25, 5.18, 9.87), Vector3(s * 4.2, 4.27, 9.46)], [0.34, 0.72, 0.61, 0.32])
	if _customer == 4:
		_oval(Vector3(0, 18.7, -1.6), Vector3(9.2, 6.85, 10.1), _hair, 20)
		for s: int in [-1,1]:
			_hoop(Vector3(3.55*s, 11.35, 11.25), Vector2(3.04, 2.3), DARK, 0.18)
		_tube(DARK, [Vector3(-0.74,11.7,11.25), Vector3(0.74,11.7,11.25)], [0.19,0.19])
		return
	var cap := Color("243449") if _customer == 1 else Color("913426")
	_loft(cap, [[14.67, 9.92, 11.2, 0.13], [16.4, 10.14, 11.83, 0.01],
		[20.4, 9.68, 10.89, -0.16], [23.89, 8.19, 8.91, -0.24],
		[25.04, 4.7, 5.8, -0.34], [25.58, 0.1, 0.1, -0.52]], 18)
	_oval(Vector3(0, 15.4, 10.06), Vector3(9.37, 0.58, 6.9), cap, 20)
	_oval(Vector3(0, 25.56, -0.55), Vector3(0.8, 0.58, 0.8), cap.lightened(0.13))
	_oval(Vector3(0, 19.31, 11.34), Vector3(2.38, 2.02, 0.46), Color("b8814d"))
	_hoop(Vector3(0, 19.31, 11.78), Vector2(1.63, 1.35), cap, 0.115)
	for side: int in [-1, 1]:
		var seam := [Vector3(0, 25.56, -0.5), Vector3(side * 3.32, 24.9, 3.83),
			Vector3(side * 5.94, 23.8, 6.26), Vector3(side * 7.21, 20.25, 7.27),
			Vector3(side * 7.33, 16.37, 8.19)]
		_tube(cap.lightened(0.12), seam, [0.12, 0.12, 0.12, 0.12, 0.12])


func _clothes() -> void:
	var male := _index == 1
	var coat_size := 1.15 if male else 1.0
	var shirt: Color = SHIRT[_customer]
	# Torso pivot at the waist, 96 cm above the floor.
	_loft(_skin.darkened(0.08), [[45, 7.85, 7, 0.9], [54, 5.84, 5.33, 1.25],
		[63, 5.66, 5.75, 1.44], [65, 6, 6.12, 1.5]])
	_loft(_coat, [[-8, 20.48, 12.24], [-4.6, 20.5, 12.67], [0, 19.67, 12.39],
		[4.28, 18.42 * coat_size, 12.5], [6.8, 18.46 * coat_size, 11.81],
		[13, 17.21 * coat_size, 11.28], [26, 18.39 * coat_size, 12.37],
		[34, 18.56 * coat_size, 13.41], [40, 18.86 * coat_size, 12.42],
		[45, 19.76 * coat_size, 10.83], [48.75, 17.81 * coat_size, 8.44],
		[52.46, 8.12, 7.62], [52.75, 5.1, 5.26]], 18, 2.4)
	if _index != 2:
		_loft(_coat.darkened(0.18), [[-8.75, 20.53, 12.35], [-8.35, 20.86, 12.65],
			[-3.73, 20.94, 12.98], [-3.35, 19.35, 12.56]], 18, 2.4)
	# Contrast inset and natural layered collar.
	_loft(shirt, [[-7.95, 4.82, 1.72, 11.76], [6.74, 5.24, 2.31, 10.96],
		[13.77, 5.86, 2.16, 10.15], [25.8, 6.07, 2.56, 10.95], [34, 6.5, 2.25, 12.1],
		[40.5, 7, 2.4, 10.86], [47, 7.93, 2.04, 9.02], [51.9, 7.17, 1.06, 7.22]], 12, 3.2)
	var trim := _coat.lightened(0.072)
	for s: int in [-1, 1]:
		var zip := [Vector3(s * 5.12, -8.13, 12.93), Vector3(s * 5.03, 5.21, 12.53),
			Vector3(s * 5.62, 13.37, 11.69), Vector3(s * 5.86, 25.8, 12.56),
			Vector3(s * 6.21, 34, 13.53), Vector3(s * 6.8, 41.31, 12.42),
			Vector3(s * 7.45, 49.81, 9.26), Vector3(s * 5.14, 54.41, 5.84)]
		_tube(_coat.darkened(0.27), zip, [0.87, 0.88, 0.87, 0.9, 0.9, 0.94, 1.12, 1.6])
		if _index == 0:
			for i in zip.size():
				zip[i].z += 0.95
			_tube(Color("dfc08a"), zip, [0.18, 0.18, 0.18, 0.2, 0.22, 0.22, 0.24, 0.24])
		else:
			_tube(trim, [Vector3(s * 5.72, 26.42, 12.4), Vector3(s * 9.11, 38.3, 11.03),
				Vector3(s * 11.34, 45, 8.86), Vector3(s * 8.35, 52.33, 5.74),
				Vector3(s * 6.21, 53.42, -1.2)], [0.31, 2.58, 2.86, 2.1, 1.62])
		var pocket := [Vector3(s * 9.21, 2.8, 11.88), Vector3(s * 12.58, 9.12, 9.96),
			Vector3(s * 14.11, 13, 8.25)]
		_tube(_coat.darkened(0.45), pocket, [0.55, 0.55, 0.5])
		if _index == 0:
			_tube(GOLD, [Vector3(0, 42, 13.3), Vector3(s * 3.28, 45.01, 11.95),
				Vector3(s * 5.09, 51.01, 8.93), Vector3(s * 6.57, 53.04, 1.5)],
				[0.14, 0.14, 0.13, 0.13])
		elif _index == 1:
			_tube(trim, [Vector3(s * 9.5, 33.67, 12.99), Vector3(s * 15, 33.67, 11.21),
				Vector3(s * 19, 33.67, 9.24)], [0.85, 0.84, 0.72])
			_oval(Vector3(s * 14.37, 32.87, 12.28), Vector3.ONE * 0.56, GOLD)
	if _customer == 3:
		for s: int in [-1,1]:
			_tube(Color("d3dcdb"), [Vector3(7*s,25,11.85), Vector3(13*s,25,10.29), Vector3(20*s,25,6.6)], [1.32,1.32,1.32])
	if _index == 0:
		_oval(Vector3(0, 41.11, 13.64), Vector3(0.78, 1.09, 0.35), GOLD)
		_hoop(Vector3(6.96, 38.12, 14.19), Vector2(0.52, 1.11), GOLD, 0.21)
		_oval(Vector3(6.89, 39.5, 13.55), Vector3(0.53, 0.78, 0.63), GOLD)
	elif _index == 2:
		var scarf := Color("e4a048")
		_loft(scarf, [[43.2, 8.26, 7.16, 5.63], [46.81, 13.29, 11.66, 3.45],
			[49.38, 12.79, 11.92, 3.01], [51.83, 13.18, 11.13, 2.31],
			[54.47, 11.42, 9.56, 1.02], [55.44, 8.45, 7.92, 1], [55.27, 4.08, 4.73, 1.0]], 20)
		for y: float in [45.89, 49.0, 50.07]:
			_tube(scarf.darkened(0.28), [Vector3(-12.14, y + 3.79, 6.44),
				Vector3(-7.55, y + 1.77, 12.93), Vector3(-1.77, y + 0.38, 15.01),
				Vector3(4.4, y + 0.19, 14.44), Vector3(11.03, y + 0.68, 9.61)],
				[0.21, 0.33, 0.34, 0.33, 0.21])


func _arm(s: int) -> void:
	var offset := 0.1 if _index == 1 else -3.22
	var x := (23.06 + offset) * s
	var elbow := x + s * 3.0
	var wrist := x + s * 3.74
	_loft(_coat, [[-47, 4.65, 4.18, 7.8, wrist], [-44, 5.36, 5.1, 7.08, wrist],
		[-42, 5.1, 4.86, 6.43, wrist], [-35, 5.62, 5.83, 4.88, elbow],
		[-29.8, 6.05, 6.16, 1.11, elbow], [-28.31, 6.26, 6.56, 0, elbow],
		[-26.92, 6.19, 6.1, -0.3, elbow], [-22, 5.93, 6.38, -1.08, elbow],
		[-19.8, 6.11, 6.85, -1.12, elbow], [-8, 6.48, 7.2, -0.35, x + s * 1.3],
		[-1.3, 6.22, 7.71, 0, x], [2.18, 5.92, 7.28, 0, x - s * 1.34],
		[4.32, 3.77, 4.82, 0, x - s * 2.08], [4.78, 0.1, 0.1, 0, x - s * 2.35]])
	_loft(_coat.darkened(0.21), [[-49.37, 4.1, 4.12, 8.39, wrist],
		[-48.94, 4.72, 4.67, 8.17, wrist], [-45.11, 5.19, 4.97, 7.37, wrist],
		[-44.62, 4.83, 4.77, 7.21, wrist]])
	_oval(Vector3(wrist, -51.87, 8.9), Vector3(2.94, 7.06, 4.57), _skin)
	for i in 4:
		var y := -61.6 + absf(1.0 - i) * 0.81
		var z := 12.32 - i * 2.12
		_tube(_skin, [Vector3(wrist, -54.23, z), Vector3(wrist - s * 0.7, -58.95, z),
			Vector3(wrist - s * 2, y, z), Vector3(wrist - s * 2.3, y - 0.65, z)],
			[1.2, 1.15, 0.95, 0.45])
	_tube(_skin, [Vector3(wrist, -51.47, 11.79), Vector3(wrist - s * 1.65, -53.85, 13.24),
		Vector3(wrist - s * 3.57, -56.44, 14.16)], [1.71, 1.4, 0.89])


func _leg(s: int) -> void:
	var x := s * 9.17
	var ankle := s * (12.09 if _index != 1 else 13.01)
	var z := s * 2.44
	_loft(PANTS[_customer], [[-78.76, 6.05, 6.79, z, ankle], [-76.9, 6.94, 7.41, z, ankle],
		[-73, 6.25, 7.24, z, ankle], [-64.96, 6.89, 8.01, z - 1.23, ankle],
		[-51, 7.22, 8.51, z - 0.76, ankle], [-43.53, 7.25, 8.31, z, ankle],
		[-40.42, 7.48, 8.94, z + 1.2, ankle], [-38, 7.02, 8.53, z, ankle],
		[-33.83, 7.92, 9.35, z, ankle], [-16, 8.6, 9.63, 0, x],
		[1, 8.95, 9.22, 0, s * 8.58], [8, 9.02, 8.85, 0, s * 8.15]])
	var shoe: Color = SHOES[_customer]
	var sole := Color("eee3cf") if _index == 0 else Color("262128")
	_loft(sole, [[-88, 0.06, 0.06, z + 5.15, ankle], [-88, 6.03, 13.42, z + 5.15, ankle], [-87.53, 6.33, 13.74, z + 5, ankle],
		[-85.38, 6.39, 13.92, z + 5.07, ankle]], 12, 2.7)
	_loft(shoe, [[-85.42, 6.27, 13.67, z + 5.16, ankle], [-82, 6.25, 13.25, z + 4.81, ankle],
		[-80.09, 5.92, 11.31, z + 3.63, ankle], [-77.54, 5.92, 7.23, z + 1.19, ankle],
		[-76.51, 5.03, 6.2, z, ankle]], 12, 2.62)
	for i in 3:
		var lace := Vector3(ankle, -78.15 - i, z + 9.41 + 2.0 * i)
		_tube(shoe.lightened(0.25), [lace + Vector3(-3.1, 0, 0), lace + Vector3(3.1, 0, 0)], [0.22, 0.22])


# Rings are ordered from bottom to top: height, X radius, Z radius, optional Z/X offsets.
func _loft(color: Color, rings: Array, steps: int = 12, shape: float = 2.0) -> void:
	var start := _points.size()
	for i in steps:
		var angle := TAU * float(i) / float(steps)
		var x := sin(angle)
		var z := cos(angle)
		var k := pow(pow(absf(x), shape) + pow(absf(z), shape), -1.0 / shape)
		for ring: Array in rings:
			var offset_z: float = ring[3] if ring.size() >= 4 else 0
			var offset_x: float = ring[4] if ring.size() >= 5 else 0
			_points.append(Vector3(offset_x + ring[1] * x * k, ring[0], offset_z + ring[2] * z * k))
	_surface(start, color, steps, rings.size())


func _oval(center: Vector3, radii: Vector3, color: Color, steps: int = 10, stacks: int = 7, rot: Basis = Basis.IDENTITY) -> void:
	var start := _points.size()
	for i in steps:
		var angle := TAU * float(i) / float(steps)
		var around := Vector3(sin(angle), 0, cos(angle))
		for j in stacks + 1:
			var a := PI * (float(j) / float(stacks) - 0.5)
			var direction := around * maxf(cos(a), 0.001) + Vector3.UP * sin(a)
			_points.append(center + rot * (radii * direction))
	_surface(start, color, steps, stacks + 1)


func _hoop(center: Vector3, size: Vector2, color: Color, radius: float) -> void:
	var path: Array[Vector3] = []
	var sizes: Array[float] = []
	for i in 19:
		var a := TAU * i / 18.0
		path.append(center + Vector3(size.x * cos(a), size.y * sin(a), 0))
		sizes.append(radius)
	_tube(color, path, sizes)


func _tube(color: Color, path: Array, sizes: Array) -> void:
	const STEPS := 6
	var start := _points.size()
	var fronts: Array[Vector3] = []
	var rights: Array[Vector3] = []
	var front := Vector3.BACK
	for i in path.size():
		var axis: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if absf(axis.dot(front)) > 0.99:
			front = Vector3.UP
		var right := axis.cross(front).normalized()
		front = right.cross(axis)
		fronts.append(front)
		rights.append(right)
	for i in STEPS:
		var angle := TAU * float(i) / STEPS
		for j in path.size():
			_points.append(path[j] + sizes[j] * (fronts[j] * cos(angle) + rights[j] * sin(angle)))
	_surface(start, color, STEPS, path.size())


func _surface(start: int, color: Color, steps: int, count: int) -> void:
	for i in steps:
		var base := start + i * count
		var next := start + ((i + 1) % steps) * count
		var prev := start + ((i + steps - 1) % steps) * count
		for j in count:
			var around := _points[next + j] - _points[prev + j]
			var up := _points[base + mini(j + 1, count - 1)] - _points[base + maxi(j - 1, 0)]
			_normals.append(around.cross(up).normalized())
			_colors.append(color)
			if j < count - 1:
				_indices.append_array(PackedInt32Array([base + j, base + j + 1, next + j,
					next + j, base + j + 1, next + j + 1]))


func _part(parent: Node3D, title: String, pivot: Vector3) -> MeshInstance3D:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_points = PackedVector3Array()
	_colors = PackedColorArray()
	_normals = PackedVector3Array()
	_indices = PackedInt32Array()
	var part := MeshInstance3D.new()
	part.name = title
	part.mesh = mesh
	part.material_override = _material
	part.position = pivot
	parent.add_child(part)
	return part
