extends RefCounted
## Dimensioned wheel profiles in metres. +X is the service side. The bolt
## positions are shared by the road model and the heavy tyre machine.

const Wheels := preload("res://src/vehicles/wheel_factory.gd")
const Batch := preload("res://src/vehicles/mesh_batch.gd")
const RUBBER := Color("2c2d30")
const LUG := Color("38393b")
const DARK := Color("16171a")
const STEEL := Color("9ba4ae")
const ALLOY := Color("d9e1e3")
const IRON := Color("616773")
const ENAMEL := Color("dedaca")
const HUB := Color("4a5359")
static var _tires := {}
static var _rims := {}


static func make(kind: String, bolts: bool = true) -> Node3D:
	var tractor := kind == "tractor"
	if not _tires.has(kind):
		_tires[kind] = _tractor_tire() if tractor else _truck_tire()
	var key := kind + ("_bolts" if bolts else "_empty")
	if not _rims.has(key):
		_rims[key] = _rim(tractor,bolts)
	var wheel := Node3D.new()
	for part: String in ["Tire", "Rim"]:
		var surface := MeshInstance3D.new()
		surface.name = part
		surface.mesh = _tires[kind] if part == "Tire" else _rims[key]
		wheel.add_child(surface)
	return wheel


static func _truck_tire() -> ArrayMesh:
	var tire := Batch.new()
	var profile: Array[Vector2] = [
		Vector2(.126,.292), Vector2(.137,.313), Vector2(.134,.319),
		Vector2(.15,.35), Vector2(.157,.395), Vector2(.157,.42),
		Vector2(.155,.45), Vector2(.157,.454), Vector2(.155,.46),
		Vector2(.15,.48), Vector2(.142,.495), Vector2(.129,.502),
	]
	_casing(tire,profile)
	for row in range(-2,3):
		var x := row * .054
		var r := .515 - .001 * row * row
		for i in 56:
			var a := TAU * i / 56 + .022 * posmod(row,2)
			var b := a + TAU / 56 - .008
			var shift := .021 if row >= 0 else -.021
			_block(tire,x-.024,x+.024,r,a,b,shift,.501)
	return tire.mesh(0,.84)


static func _tractor_tire() -> ArrayMesh:
	var tire := Batch.new()
	var profile: Array[Vector2] = [
		Vector2(.205,.482), Vector2(.234,.516), Vector2(.232,.529),
		Vector2(.255,.545), Vector2(.278,.592), Vector2(.289,.642),
		Vector2(.287,.689), Vector2(.281,.702), Vector2(.282,.711),
		Vector2(.264,.748), Vector2(.234,.775), Vector2(.199,.785),
	]
	_casing(tire,profile)
	for hand: int in [-1,1]:
		for i in 20:
			var a := TAU * i / 20 + .102 * hand
			# Alternating, swept chevrons over a recessed agricultural casing.
			_block(tire,.019*hand,.172*hand,.85,a,a+.099,.124,.775)
			_block(tire,.172*hand,.263*hand,.85,a+.124,a+.223,.107,.740)
			var offset := Wheels._polar(0,.655,a)
			var side := Vector3.RIGHT * hand
			tire.beam(offset + side*.289, Wheels._polar(hand*.289,.67,a+.136),.022,.003,side,Color("3c3b39"))
	return tire.mesh(0,.9)


static func _casing(tire: Batch, profile: Array[Vector2]) -> void:
	var colors: Array[Color] = []
	for i in profile.size()-1:
		colors.append(DARK if i < 2 else RUBBER)
	Wheels._profile(tire,profile,colors)
	var top := profile.back() as Vector2
	var base := profile.front() as Vector2
	Wheels._ring(tire,top,Vector2(-top.x,top.y),RUBBER)
	Wheels._ring(tire,Vector2(-base.x,base.y),base,DARK)
	profile.reverse()
	colors.reverse()
	for i in profile.size():
		profile[i].x *= -1
	Wheels._profile(tire,profile,colors)


static func _block(batch: Batch, left: float, right: float, r: float, a: float, b: float, offset: float, base: float) -> void:
	var corners := [
		Wheels._polar(left,r,a), Wheels._polar(left,r,b),
		Wheels._polar(right,r,b+offset), Wheels._polar(right,r,a+offset),
	]
	var normal := Wheels._polar(0,1,(a+b+offset)/2)
	batch.quad(corners[0],corners[1],corners[2],corners[3],normal,LUG)
	var center: Vector3 = (corners[0]+corners[2])*.5
	for i in 4:
		var p: Vector3 = corners[i]
		var q: Vector3 = corners[(i+1)%4]
		var down := Vector3(1,base/r,base/r)
		batch.quad(p,q,q*down,p*down,(p+q)*.5-center,RUBBER)


static func _rim(tractor: bool, bolts: bool) -> ArrayMesh:
	var batch := Batch.new()
	var finish := ENAMEL if tractor else ALLOY
	var face := .15 if tractor else .124
	var lip := .225 if tractor else .135
	var radius := .5 if tractor else .302
	var inset := -.023 if tractor else .008
	var ring := .16 if tractor else .1675
	var count := 8 if tractor else 10
	var edge := .30 if tractor else .204
	var section: Array[Vector2] = [
		Vector2(-lip,0), Vector2(-lip,radius-.019), Vector2(-lip,radius),
		Vector2(lip,radius), Vector2(lip+.009,radius-.01), Vector2(lip+.009,radius-.023),
		Vector2(lip,radius-.034), Vector2(inset+.045,radius-.039),
		Vector2(inset,radius-.072), Vector2(inset,edge), Vector2(face-.019,edge-.005),
		Vector2(face,edge-.021), Vector2(face,.115), Vector2(face+.015,.104),
		Vector2(face+.018,.086), Vector2(face+.04,.078), Vector2(face+.04,0)
	]
	var colors: Array[Color] = [HUB,STEEL,HUB,STEEL,ALLOY,finish,IRON,STEEL,finish,STEEL,finish,finish,HUB,IRON,HUB,STEEL]
	section.reverse()
	colors.reverse()
	Wheels._profile(batch,section,colors)
	for i in count:
		var angle := TAU*i/count
		var vent := Wheels._polar(0,(edge+radius-.055)/2,angle+PI/count)
		var hole := .037 if tractor else .016
		Wheels._ring(batch,Vector2(inset+.009,0),Vector2(inset+.009,hole),DARK,16,vent)
		Wheels._ring(batch,Vector2(inset+.009,hole),Vector2(inset+.012,hole+.004),IRON,16,vent)
		var socket := Wheels._polar(0,ring,angle)
		Wheels._ring(batch,Vector2(face+.002,0),Vector2(face+.002,.022),DARK,12,socket)
		if bolts:
			Wheels._ring(batch,Vector2(face+.039,0),Vector2(face+.039,.014),ALLOY,6,socket)
			Wheels._ring(batch,Vector2(face+.039,.014),Vector2(face+.035,.02),STEEL,6,socket)
			Wheels._ring(batch,Vector2(face+.035,.02),Vector2(face,.02),IRON,6,socket)
		if tractor:
			var mount := Wheels._polar(.154,.207,angle)
			var end := Wheels._polar(.025,.406,angle)
			batch.beam(mount,end,.085,.022,Vector3.RIGHT,finish)
			Wheels._ring(batch,Vector2(.065,0),Vector2(.065,.017),IRON,6,Wheels._polar(0,.388,angle))
	return batch.mesh(.33,.38)
