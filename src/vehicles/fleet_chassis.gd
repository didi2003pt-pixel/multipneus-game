extends "res://src/workshop/geometry.gd"
## Rounded section lofts for the vehicles. Paint and glass use the same
## clear-coat shader as the compact. Small fittings use instanced meshes.

const Batch := preload("res://src/vehicles/mesh_batch.gd")
const Coat := preload("res://src/vehicles/finish.gdshader")
const LAMP := Color("daefff")
const STOP := Color("ef3132")
const METAL := Color("c2ccd1")
const GRAPHITE := Color("30363e")
const SIDES := [-1.0,1.0]
var painted := Batch.new()
var glazing := Batch.new()
var tint: Color
var number: String


func prepare(color: Color, plate: String) -> void:
	tint = color
	number = plate
	begin(false)


func finish_model() -> void:
	surface(painted.mesh(.3,.3,true),false)
	surface(glazing.mesh(.2,.2,true),true)
	bake()


func surface(mesh: ArrayMesh, glass: bool) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var finish := ShaderMaterial.new()
	finish.shader = Coat
	finish.set_shader_parameter("tint",Color("17222e") if glass else tint)
	finish.set_shader_parameter("glass",glass)
	part.material_override = finish
	add_child(part)
	return part


# Each horizontal slice holds height, half width, front Z, rear Z and corner radius.
func shell(slices: Array, glass: bool = false) -> void:
	var batch := glazing if glass else painted
	var previous: Array[Vector3] = []
	for row: Array in slices:
		var y: float = row[0]
		var w: float = row[1]
		var front: float = row[2]
		var back: float = row[3]
		var r: float = row[4]
		var vertices: Array[Vector3] = []
		for quadrant in 4:
			var corner := Vector3((w-r) if quadrant in [0,3] else (r-w),y,back-r if quadrant < 2 else front+r)
			for segment in 5:
				var angle := (quadrant+segment*.25)*PI*.5
				vertices.append(corner + Vector3(cos(angle),0,sin(angle))*r)
		for i in vertices.size():
			var a := vertices[i-1]
			var b := vertices[i]
			if not previous.is_empty():
				var outside := (b-a).cross(Vector3.UP) * -1
				batch.quad(previous[i-1],previous[i],b,a,outside,Color.WHITE)
			if row == slices[0] or row == slices[-1]:
				var center := Vector3(0,y,(front+back)*.5)
				var normal := Vector3.UP if row == slices[-1] else Vector3.DOWN
				batch.quad(a,b,center,center,normal,Color.WHITE)
		previous = vertices


func fender(hub: Vector3, width: float, thickness: float, color: Color, arc: float = 1.1) -> void:
	var radius := hub.y + .048
	var segments := 18
	var half := width * .5 * Vector3.RIGHT
	var outer := radius + thickness
	var edge := half * signf(hub.x)
	for i in segments:
		var angle := lerpf(-arc,arc,float(i)/segments)
		var a := Vector3.UP.rotated(Vector3.RIGHT,angle)
		var b := Vector3.UP.rotated(Vector3.RIGHT,angle+arc*2/segments)
		var top := hub+a*outer
		var bottom := hub+b*outer
		var p := hub+a*radius
		var q := hub+b*radius
		painted.quad(top-half,top+half,bottom+half,bottom-half,a,Color.WHITE)
		painted.quad(top+edge,bottom+edge,q+edge,p+edge,edge,Color.WHITE)
		painted.quad(top-edge,bottom-edge,q-edge,p-edge,-edge,Color.WHITE)
		painted.quad(p-half,p+half,q+half,q-half,-a,Color("636363"))
		if i == 0:
			painted.quad(top-half,top+half,p+half,p-half,Vector3.FORWARD,Color.WHITE)
		if i == segments-1:
			painted.quad(bottom-half,bottom+half,q+half,q-half,Vector3.BACK,Color.WHITE)
		rod(p+edge,q+edge,.014,color)


func registration(at: Vector3, rear: bool) -> void:
	var sign := 1.0 if rear else -1.0
	box(at,Vector3(.56,.138,.027),BLACK)
	box(at+Vector3.BACK*sign*.016,Vector3(.525,.112,.01),Color("efefdf"))
	box(at+Vector3(-.242*sign,0,.022*sign),Vector3(.039,.111,.008),Color("1c469d"))
	var label := Label3D.new()
	label.text = number
	label.font_size = 82
	label.pixel_size = .001
	label.outline_size = 0
	label.modulate = BLACK
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.position = at+Vector3(.017*sign,0,.024*sign)
	label.rotation.y = 0.0 if rear else PI
	add_child(label)


func mirror(at: Vector3, width: float, height: float) -> void:
	var body := Vector3(width,height,minf(width,.14))
	box(at,body,GRAPHITE)
	box(at+Vector3.BACK*body.z*.51,Vector3(width*.88,height*.88,.013),STEEL,Finish.STEEL)
	box(at+Vector3.FORWARD*body.z*.51,Vector3(width*.84,.018,.012),YELLOW,Finish.LIGHT)


func wipers(height: float, z: float, half_width: float) -> void:
	for hand: float in SIDES:
		var arm := Vector3(hand*half_width*.73,height,z)
		var end := arm+Vector3(-hand*half_width*.43,.08,0)
		rod(arm,end,.012,BLACK)
		rod(end+Vector3.LEFT*half_width*.24,end+Vector3.RIGHT*half_width*.25,.015,GRAPHITE)


func headlights(x: float, y: float, z: float, size: float) -> void:
	for side: float in SIDES:
		var at := Vector3(side*x,y,z)
		drum(at,size*1.2,.054,BLACK,FORWARD)
		drum(at+Vector3.FORWARD*.032,size*1.05,.026,METAL,FORWARD)
		drum(at+Vector3.FORWARD*.049,size*.85,.012,LAMP,FORWARD,Finish.LIGHT)
		drum(at+Vector3.FORWARD*.058,size*.63,.018,Color("abc6d9"),FORWARD)
		drum(at+Vector3.FORWARD*.074,size*.35,.016,LAMP,FORWARD,Finish.LIGHT)


# The brake drum and studs stay visible while the loose wheel is in the trolley.
func heavy_hub(at: Vector3, agricultural: bool) -> void:
	var count := 8 if agricultural else 10
	var pitch := .16 if agricultural else .1675
	var side := signf(at.x)
	drum(at,.19,.132,IRON,AXLE)
	drum(at,.182,.145,STEEL,AXLE)
	drum(at,.114,.181,GRAPHITE,AXLE)
	drum(at,.078,.204,IRON,AXLE)
	for i in count:
		var angle := TAU*i/count
		var point := at + Vector3(.083*side,cos(angle)*pitch,sin(angle)*pitch)
		drum(point,.018,.036,GRAPHITE,AXLE)
		drum(point,.012,.066,METAL,AXLE)
