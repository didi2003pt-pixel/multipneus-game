extends Control

const Brand := preload("res://src/config/brand.gd")
const DIRECTIONS := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const ORANGE := Brand.ORANGE
const DARK := Brand.DARK
const WHITE := Color("f5f7fb")
const DIM := Color("b1c0cc")
const RAIL := Color("313d4a")
const PLATE := Color("202a36")
const MINT := Color("6cf0bb")
const AMBER := Color("ffba55")
const TYRE_ACTIONS := ["Marcar fuga","Extrair prego","Aplicar remendo","Vulcanizar","Testar vedação"]
const TYRE_HELP := [
	"Roda o pneu até encontrares\nas bolhas de ar.",
	"Arrasta o alicate para cima\npara puxar o prego.",
	"Arrasta o remendo para a\ndireita até cobrir o furo.",
	"Passa o rolo para cima e para\nbaixo sobre o remendo.",
	"Volta a encher o pneu e verifica\nse mantém a pressão."
]
const LAMP_ACTIONS := ["Fixar esquerdo","Fixar direito","Testar os médios"]
const LAMP_HELP := [
	"Arrasta o feixe ou usa as setas.\nCentra o anel na cruz.",
	"Centra o feixe do farol direito\nna mesma referência.",
	"Faz uma nova leitura\ndos dois faróis."
]

var back := Rect2(24,24,72,72)
var action := Rect2()
var arrows: Array[Rect2] = []
var _surface := 0.
var _origin := Vector2.ZERO
var _width := 0.
var _styles := {}

func layout(bounds: Vector2) -> float:
	var panel_width := clampf(roundf(bounds.x*.35),446,508)
	_surface = bounds.x-panel_width
	_origin = Vector2(_surface+38,(bounds.y-720)/2)
	_width = panel_width-76
	action = Rect2(_origin + Vector2(0,553),Vector2(_width,86))
	arrows.clear()
	for i in 4:
		var x: float = _surface*.5 + [-214.,-114.,22.,122.][i]
		arrows.append(Rect2(x,bounds.y-114,92,76))
	return _surface

func _box(rect: Rect2, color: Color) -> void:
	if not _styles.has(color):
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(9)
		style.bg_color = color
		_styles[color] = style
	draw_style_box(_styles[color],rect)

func _label(text: String, x: float, y: float, pixels: int = 23, color: Color = WHITE, font: Font = Brand.BODY) -> void:
	draw_string(font,_origin+Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,color)

func _center(text: String, y: float, pixels: int, color: Color) -> void:
	draw_string(Brand.BOLD,_origin+Vector2(0,y),text,HORIZONTAL_ALIGNMENT_CENTER,_width,pixels,color)

func render(op: Control) -> void:
	draw_rect(Rect2(_surface,0,size.x-_surface,size.y),DARK)
	draw_rect(Rect2(_surface,0,2,size.y),RAIL)
	_label("BANCADA  ·  4×4" if op.is_tyre else "REGLOSCÓPIO",0,68,22,ORANGE,Brand.BOLD)
	_label("REPARAR FURO" if op.is_tyre else "FOCAGEM DE FARÓIS",0,135,47,WHITE,Brand.DISPLAY)
	var count: int = TYRE_ACTIONS.size() if op.is_tyre else LAMP_ACTIONS.size()
	var width := (_width+6)/count
	for i in count:
		var tint := MINT if op.finished else (ORANGE if i <= op.phase else RAIL)
		draw_rect(Rect2(_origin+Vector2(width*i,165),Vector2(width-6,5)),tint)
	if op.is_tyre:
		_tyre(op)
	else:
		_lamps(op)
	if op.finished:
		_box(action,MINT)
		_center("Furo reparado" if op.is_tyre else "Faróis focados",607,31,DARK)
		return
	draw_circle(back.get_center(),34,Color("10161de8"),true,-1,true)
	draw_polyline(PackedVector2Array([Vector2(66,47),Vector2(53,60),Vector2(66,73)]),WHITE,4,true)
	if op.aiming() and not op.auto_run:
		_controls(op.is_tyre)
	var help: String = TYRE_HELP[op.phase] if op.is_tyre else LAMP_HELP[op.phase]
	if op.miss_timer > 0.:
		help = "Continua a rodar até veres\nbolhas no centro." if op.is_tyre else "O feixe está desviado.\nLeva o anel até à cruz."
	var lines := help.split("\n")
	for index in lines.size():
		_label(lines[index],0,461+index*32,24,AMBER if op.miss_timer > 0. else WHITE)
	_action(op)

func _controls(tyre: bool) -> void:
	for i in (2 if tyre else 4):
		var center := arrows[i].get_center()
		_box(arrows[i].grow(3),Color("10161de8"))
		_box(arrows[i],RAIL)
		var axis := Vector2(DIRECTIONS[i])
		var across := axis.orthogonal()
		var points := PackedVector2Array([center-axis*3+across*13,center+axis*11,center-axis*3-across*13])
		draw_polyline(points,WHITE,4,true)
		draw_line(center-axis*13,center+axis*11,WHITE,4,true)
	if tyre:
		var label := Rect2(arrows[1].end.x+16,arrows[0].position.y,210,76)
		_box(label,Color("10161de8"))
		draw_string(Brand.BOLD,label.position+Vector2(0,47),"Rodar pneu",HORIZONTAL_ALIGNMENT_CENTER,label.size.x,25,WHITE)

func _action(op: Control) -> void:
	var text: String = TYRE_ACTIONS[op.phase] if op.is_tyre else LAMP_ACTIONS[op.phase]
	var holding: bool = op.is_tyre and op.phase in [1,2,3]
	var cue := "Mantém premido" if holding else "Toca para ativar"
	if not OS.has_feature("mobile"):
		cue = "Mantém E premido" if holding else "Premir E"
	if op.auto_run:
		cue = ""
		if not holding:
			text = "A confirmar…" if op.aiming() else "A medir…"
	var tint := MINT if op.aiming() and op.aligned() else ORANGE
	_box(action,tint.darkened(.29) if op.progress > 0 else tint)
	if op.progress > 0:
		_box(Rect2(action.position,Vector2(maxf(15,action.size.x*op.progress),action.size.y)),tint)
	_center(text,607,31,DARK)
	_center(cue,680,21,DIM)

func _tyre(op: Control) -> void:
	if op.phase >= 4:
		_label("PRESSÃO DE ENSAIO",0,228,20,DIM,Brand.BOLD)
		var ratio := 1. if op.finished else smoothstep(0,.57,op.progress)
		var pressure := ("%.1f bar" % (2.4*ratio)).replace(".",",")
		_label(pressure,0,310,65,MINT if op.finished else WHITE,Brand.DISPLAY)
		_box(Rect2(_origin+Vector2(0,338),Vector2(_width,14)),RAIL)
		draw_rect(Rect2(_origin+Vector2(0,338),Vector2(_width*ratio,14)),MINT if ratio==1 else ORANGE)
		if ratio == 1:
			_label("Pressão estável" if op.finished else "A verificar fugas…",0,403,25,MINT)
		return
	if op.phase == 0:
		var in_view: bool = absf(op.angle) < 1.07
		if in_view:
			var hole: Vector2 = op.bench.leak_position()
			for i in 12:
				var age := fmod(op.elapsed*.8+.31*i,1.)
				var bubble := hole + Vector2(sin(i*12.+age*4.)*(10.+16.*age),-age*102.)
				var radius := 4.+age*14.
				draw_circle(bubble,radius,Color(.16,.76,.98,.18*(1.-age)),true,-1,true)
				draw_circle(bubble,radius,Color(.72,.93,1.,1.-age),false,2,true)
				draw_circle(bubble-Vector2.ONE*radius*.4,2.,Color(1.,1.,1.,1.-age),true,-1,true)
			draw_circle(hole,29,MINT if op.aligned() else AMBER,false,3,true)
		_label("DETEÇÃO DE FUGAS",0,236,20,DIM,Brand.BOLD)
		_label("Fuga localizada" if op.aligned() else ("Bolhas de ar" if in_view else "À procura…"),0,302,43,MINT if op.aligned() else WHITE,Brand.DISPLAY)
		for index in 24:
			var segment := _width/24
			var distance := absf(angle_difference(op.angle,TAU*index/24))
			var tint := MINT if distance < .14 and op.aligned() else (ORANGE if distance < .14 else RAIL)
			draw_rect(Rect2(_origin+Vector2(index*segment,338),Vector2(segment-4,38)),tint)
		return
	for i in 4:
		var center := _origin + Vector2(15,217+i*53)
		var tint := MINT if i < op.phase else (ORANGE if op.phase == i else RAIL)
		draw_circle(center,12,tint,false,3,true)
		if i <= op.phase:
			draw_circle(center,6,tint,true,-1,true)
		_label(["Fuga localizada","Extrair prego","Aplicar remendo","Vulcanizar"][i],44,225+i*53,24,WHITE if i == op.phase else DIM)

func _lamps(op: Control) -> void:
	var nameplate := ["FAROL ESQUERDO","FAROL DIREITO","VERIFICAÇÃO","RESULTADO"]
	_label(nameplate[op.phase],0,226,21,DIM,Brand.BOLD)
	var card_width := (_width-12)*.5
	for i in 2:
		var x := i*(card_width+12)
		_box(Rect2(_origin+Vector2(x,252),Vector2(card_width,132)),PLATE)
		var label := "Horizontal" if i == 0 else "Vertical"
		var value: int = op.offset.x if i == 0 else -op.offset.y
		var text := "%+d cm" % value if value != 0 else "0 cm"
		if op.phase >= 2:
			label = "Esquerdo" if i == 0 else "Direito"
			text = "OK" if op.finished or op.progress >= (i+1)*.5 else "—"
		_label(label,x+14,292,21,DIM,Brand.BOLD)
		_label(text,x+14,356,46,MINT if value == 0 and text != "—" else WHITE,Brand.DISPLAY)
