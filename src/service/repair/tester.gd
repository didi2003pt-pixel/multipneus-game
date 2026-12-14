extends Control

const Brand := preload("res://src/config/brand.gd")
const Lens := preload("res://src/service/repair/beam.gdshader")
const CASE := Color("37424c")
const BLACK := Color("0d1117")
const SILVER := Color("8795a4")
const GRID := Color("a6c6d353")
const MINT := Color("6cf0bb")
const AMBER := Color("ffba55")

var aperture := Rect2()
var cell := 0.0
var _screen := ColorRect.new()
var _reticle := Control.new()
var _shader := ShaderMaterial.new()
var _lamp := 0
var _position := Vector2.ZERO
var _scanning := false
var _scan := 0.0
var _styles := {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shader.shader = Lens
	_screen.material = _shader
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen)
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_reticle)
	_reticle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reticle.draw.connect(_draw_scale)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var w := minf(920, size.x - 156)
	var h := minf(size.y - 342, w * .56)
	aperture = Rect2((size.x-w)*.5, (size.y-h)*.5-27, w, h)
	cell = h/16
	_screen.position = aperture.position
	_screen.size = aperture.size
	_shader.set_shader_parameter("aspect", w/h)
	queue_redraw()
	_reticle.queue_redraw()

func show_reading(phase: int, offset: Vector2i, progress: float, scanning: bool) -> void:
	_lamp = phase if phase < 2 else int(progress >= .5)
	_position = Vector2(offset)
	_scanning = scanning
	_scan = fmod(progress*2, 1)
	_shader.set_shader_parameter("deviation", _position / 16.)
	_shader.set_shader_parameter("intensity", .65 + .35 * sin(_scan * PI) if scanning else 1.)
	queue_redraw()
	_reticle.queue_redraw()

func _rounded(area: Rect2, tint: Color, radius: int) -> void:
	var key := Vector2i(tint.to_rgba32(),radius)
	if not _styles.has(key):
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(radius)
		style.bg_color = tint
		_styles[key] = style
	draw_style_box(_styles[key], area)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("171f28"))
	for i in range(-1,int(size.x/100)+2):
		draw_line(Vector2(i*100,0), Vector2(i*100+.5*size.y, size.y), Color("1d2630"), 48)
	var frame := aperture.grow_individual(47,73,47,43)
	_rounded(frame.grow(6), BLACK, 25)
	_rounded(frame, SILVER, 20)
	_rounded(frame.grow_side(SIDE_TOP,-4), CASE, 20)
	_rounded(aperture.grow(18), Color("252e39"), 14)
	_rounded(aperture.grow(13), BLACK, 11)
	var middle := aperture.get_center()
	var label := "MÉDIO ESQUERDO" if _lamp == 0 else "MÉDIO DIREITO"
	draw_string(Brand.BOLD, Vector2(aperture.position.x + 32,aperture.position.y-36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)
	draw_circle(aperture.position+Vector2(9,-43),11,BLACK,true,-1,true)
	draw_circle(aperture.position+Vector2(9,-43),7,MINT,true,-1,true)
	# Spirit level built into the casing
	var level := Rect2(aperture.end.x-125,aperture.position.y-54,121,22)
	_rounded(level,BLACK,10)
	_rounded(level.grow(-4),Color("b1dc6e"),7)
	draw_circle(level.get_center(),7,Color("f3ffd1"),true,-1,true)
	for side in [-1,1]:
		var tick := level.get_center() + Vector2(13*side,0)
		draw_line(tick-Vector2(0,8),tick+Vector2(0,8),BLACK,2)
		for height in [-1,1]:
			var screw := middle + (aperture.size/2+Vector2(31,12))*Vector2(side,height)
			draw_circle(screw,9,BLACK,true,-1,true)
			draw_circle(screw,6,SILVER,true,-1,true)
			draw_line(screw-Vector2(4,4),screw+Vector2(4,4),BLACK,2)
	for i in range(-13,14):
		draw_rect(Rect2(middle.x+i*12-3,aperture.end.y+24,6,11),BLACK)

func _draw_scale() -> void:
	var center := aperture.get_center()
	var start := aperture.position
	var end := aperture.end
	for x in range(-int(aperture.size.x/(2*cell)),int(aperture.size.x/(2*cell))+1):
		var pos := center.x + cell*x
		_reticle.draw_line(Vector2(pos,start.y),Vector2(pos,end.y),GRID,1)
		var length := 12 if x%4 == 0 else 6
		_reticle.draw_line(Vector2(pos,start.y),Vector2(pos,start.y+length),SILVER,2)
		_reticle.draw_line(Vector2(pos,end.y),Vector2(pos,end.y-length),SILVER,2)
	for y in range(-7,8):
		var pos := center.y+cell*y
		_reticle.draw_line(Vector2(start.x,pos),Vector2(end.x,pos),GRID,1)
		if y%2 == 0:
			_reticle.draw_string(Brand.BOLD,Vector2(start.x+10,pos-4),str(-y),HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("e4f0fe"))
	var pattern := PackedVector2Array([Vector2(start.x,center.y), center, center+Vector2(.478,-.128)*aperture.size.y, Vector2(end.x,center.y-aperture.size.y*.128)])
	_reticle.draw_line(Vector2(center.x,start.y),Vector2(center.x,end.y),BLACK,3)
	_reticle.draw_line(Vector2(center.x,start.y),Vector2(center.x,end.y),Color("ffded98e"),1)
	_reticle.draw_polyline(pattern,BLACK,4,true)
	_reticle.draw_polyline(pattern,Brand.ORANGE,2,true)
	var elbow := center + _position*cell
	for color: Color in [BLACK,MINT if _position == Vector2.ZERO else AMBER]:
		var thickness := 7 if color == BLACK else 3
		_reticle.draw_circle(elbow,15,color,false,thickness,true)
		for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_reticle.draw_line(elbow+dir*11,elbow+dir*24,color,thickness,true)
	if _scanning:
		var x := lerpf(start.x,end.x,_scan)
		_reticle.draw_line(Vector2(x,start.y),Vector2(x,end.y),MINT,3)
		_reticle.draw_rect(Rect2(x,start.y,mini(20,roundi(end.x-x)),aperture.size.y),Color(MINT,.18))
