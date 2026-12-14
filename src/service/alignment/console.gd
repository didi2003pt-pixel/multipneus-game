extends Control
## The hit areas are laid out independently from drawing, including in headless builds.
const Brand := preload("res://src/config/brand.gd")
const Kit := preload("res://scenes/ui/components/kit.gd")
const ORANGE := Brand.ORANGE
const DARK := Brand.DARK
const WHITE := Kit.LIGHT
const PALE := Kit.MUTED
const GOOD := Kit.SUCCESS
const RED := Color("ff8269")
const STEEL := Color("25313e")
const BEAM := Color("5bdef6")
const STEPS := ["Alvos óticos","Compensação","Virar à esquerda","Virar à direita","Centrar a direção","Convergência","Verificação","Relatório"]
const ACTIONS := ["Fixar alvo","Iniciar compensação","Registar ângulo","Registar ângulo","Bloquear volante","Confirmar ajuste","Medir novamente","Concluir serviço"]

var divider: float
var back := Rect2(24,24,72,72)
var action: Rect2
var minus: Rect2
var plus: Rect2
var tabs: Array[Rect2] = []
var meters: Array[Rect2] = []
var wheel_center: Vector2
var _width: float
var _origin: Vector2
var _styles := {}

func layout(view: Vector2) -> void:
	var panel_width := clampf(roundf(view.x * 0.365),468,520)
	divider = view.x - panel_width
	wheel_center = Vector2(divider * 0.5,view.y * 0.5 + 32)
	_width = panel_width - 72
	_origin = Vector2(divider + 36,(view.y - 720) * 0.5)
	var half := (_width - 14) / 2
	action = Rect2(_origin + Vector2(0,566),Vector2(_width,84))
	minus = Rect2(_origin + Vector2(0,374),Vector2(half,76))
	plus = Rect2(_origin + Vector2(half+14,374),Vector2(half,76))
	tabs = [
		Rect2(_origin + Vector2(0,183),Vector2(half,104)),
		Rect2(_origin + Vector2(half+14,183),Vector2(half,104))
	]
	meters.clear()
	for direction in [-1,1]:
		var center := Vector2(divider/2 + direction * minf(divider,view.y)*0.405,view.y/2)
		meters.append(Rect2(center-Vector2(68,99), Vector2(136,198)))

func render(op: Control) -> void:
	_rack_overlay(op)
	draw_circle(back.get_center(),35,Color("10161de5"),true,-1,true)
	draw_polyline(PackedVector2Array([Vector2(67,47),Vector2(53,60),Vector2(67,73)]),WHITE,4,true)
	draw_rect(Rect2(divider,0,size.x-divider,size.y),DARK)
	draw_rect(Rect2(divider,0,2,size.y),STEEL)
	_caption("ALINHAMENTO",0,58,22,ORANGE,Brand.BOLD)
	_caption(STEPS[op.phase].to_upper(),0,119,46,WHITE,Brand.DISPLAY)
	var length := (_width - 42) / 8.0
	for i in 8:
		var tint := ORANGE if i <= op.phase else STEEL
		draw_rect(Rect2(_origin + Vector2((length+6)*i,143),Vector2(length,5)),tint)
	match op.phase:
		op.Phase.MOUNT: _targets(op)
		op.Phase.ROLL: _compensate(op)
		op.Phase.LEFT, op.Phase.RIGHT, op.Phase.CENTER: _steer(op)
		op.Phase.ADJUST: _adjust(op)
		op.Phase.VERIFY: _verify(op)
		op.Phase.REPORT: _report(op)
	_action(op)

func _rack_overlay(op: Control) -> void:
	for i in 4:
		var center: Vector2 = op.rack.target(i)
		if i not in op.mounted:
			draw_circle(center,40,Color("0c151dee"),true,-1,true)
			draw_circle(center,38,ORANGE,false,4,true)
			draw_line(center+Vector2(-14,0),center+Vector2(14,0),WHITE,4,true)
			draw_line(center+Vector2(0,-14),center+Vector2(0,14),WHITE,4,true)
			continue
		var head: Vector2 = op.rack.camera_head(i)
		if i < 2:
			head.x += 15 if i == 1 else -15
		draw_line(head,center,Color(BEAM,0.2),6,true)
		draw_line(head,center,BEAM,1.3,true)
		var tint := GOOD
		if i >= 2 and op.phase >= op.Phase.ADJUST and not op.toe_ok(i-2):
			tint = RED
		draw_circle(center,26,tint,false,3,true)
		if i >= 2 and (op.turning() or op.phase >= op.Phase.ADJUST):
			_tyre_meter(op,i-2,center)
	if op.turning():
		_steering_wheel(op)
	if op.phase == op.Phase.VERIFY and op.running:
		var y := (size.y * 0.5) + cos(op.progress*PI) * minf(divider,size.y) * 0.38
		var width := minf(divider,size.y)*0.32
		draw_rect(Rect2(divider/2-width,y-16,width*2,32),Color(BEAM,0.13))
		draw_line(Vector2(divider/2-width,y),Vector2(divider/2+width,y),BEAM,3,true)

func _steering_wheel(op: Control) -> void:
	var accent := GOOD if op.angle_ok() else ORANGE
	draw_circle(wheel_center,85,Color("10161eba"),true,-1,true)
	draw_circle(wheel_center,82,Color("94a8b8"),false,2,true)
	draw_set_transform(wheel_center,deg_to_rad(op.steering * op.STEERING_RATIO))
	for angle: float in [0.0,PI,PI / 2]:
		var tip := Vector2.RIGHT.rotated(angle) * 63
		draw_line(Vector2.ZERO,tip,DARK,17,true)
		draw_line(Vector2.ZERO,tip,Color("a5bacb"),8,true)
	draw_circle(Vector2.ZERO,61,DARK,false,17,true)
	draw_circle(Vector2.ZERO,63,STEEL,false,4,true)
	draw_arc(Vector2.ZERO,61,-PI/2-0.09,-PI/2+0.09,12,accent,16,true)
	draw_circle(Vector2.ZERO,26,DARK,true,-1,true)
	draw_circle(Vector2.ZERO,21,STEEL,true,-1,true)
	draw_circle(Vector2.ZERO,12,accent,false,3,true)
	draw_set_transform(Vector2.ZERO)

func _tyre_meter(op: Control, index: int, endpoint: Vector2) -> void:
	var direction := -1 if index == 0 else 1
	var box := meters[index]
	var center := box.get_center()
	var value: int = op.toe[index]
	var tilt: float = op.steering if op.turning() else (-direction * value * 0.65)
	var tint := GOOD if op.toe_ok(index) else RED
	if op.turning():
		tint = GOOD if op.angle_ok() else ORANGE
	draw_line(endpoint,center,Color(WHITE,0.45),2,true)
	_rect(box,Color("10161ef5"))
	if op.phase == op.Phase.ADJUST and op.side == index:
		draw_rect(Rect2(box.position + Vector2(10,0),Vector2(box.size.x-20,5)),ORANGE)
	_center("ESQ." if index == 0 else "DIR.",center+Vector2(0,-68),18,PALE)
	draw_set_transform(center,deg_to_rad(tilt))
	draw_rect(Rect2(-23,-53,46,106),Color("0d0e13"))
	for rib in range(-2,3):
		draw_rect(Rect2(rib*9-3,-52,6,104),Color("41505e"))
	draw_rect(Rect2(-23,-53,46,106),tint,false,3,true)
	draw_set_transform(Vector2.ZERO)
	draw_dashed_line(center+Vector2.UP*59,center+Vector2.DOWN*59,WHITE,2,7)
	var reading := _angle(op.steering) if op.turning() else _decimal(value)
	_center(reading,center+Vector2(0,83),26,tint)

func _targets(op: Control) -> void:
	_caption("%d / 4" % op.mounted.size(),0,260,86,WHITE,Brand.DISPLAY)
	for i in 4:
		var tint := GOOD if i in op.mounted else PALE
		var x := (i % 2) * (_width/2 + 8)
		var y := 311 if i >= 2 else 377
		var text := "Dianteira" if i >= 2 else "Traseira"
		text += " esq." if i % 2 == 0 else " dir."
		_light(_origin + Vector2(x+10,y),tint,i in op.mounted)
		_caption(text,x+32,y+8,22,tint)
	_hint("Toca nos quatro símbolos + para","fixar os alvos às rodas.")

func _compensate(op: Control) -> void:
	var distance := roundi(sin(op.progress*PI) * 340)
	_caption("DESLOCAÇÃO",0,225,20,PALE,Brand.BOLD)
	_caption("%d mm" % distance,0,309,70,WHITE,Brand.DISPLAY)
	_gauge(distance,0,340,0,-1)
	_hint("Rola o veículo para trás e para a","frente para calibrar os alvos.")

func _steer(op: Control) -> void:
	var tint := GOOD if op.angle_ok() else WHITE
	_caption("DIREÇÃO",0,208,19,PALE,Brand.BOLD)
	_caption("OBJETIVO",_width*0.57,208,19,PALE,Brand.BOLD)
	_caption(_angle(op.steering),0,287,68,tint,Brand.DISPLAY)
	_caption(_angle(op.target_angle()),_width*0.57,287,68,GOOD,Brand.DISPLAY)
	_gauge(op.steering,-25,25,op.target_angle(),0 if op.phase == op.Phase.CENTER else 1)
	_controls(true)
	if op.angle_ok():
		_hint("Ângulo correto.","Confirma para avançar.",GOOD)
	else:
		_hint("Roda o volante ou usa as setas","até chegares à zona verde.")

func _adjust(op: Control) -> void:
	for i in 2:
		var tab := tabs[i]
		var tint := GOOD if op.toe_ok(i) else RED
		_rect(tab,STEEL)
		if op.side == i:
			draw_rect(Rect2(tab.position+Vector2(10,99),Vector2(tab.size.x-20,5)),ORANGE)
		var center := tab.get_center()
		_center("ESQUERDA" if i == 0 else "DIREITA",center+Vector2(0,-19),19,WHITE if i == op.side else PALE)
		_center(_decimal(op.toe[i]),center+Vector2(0,28),38,tint)
	_gauge(op.toe[op.side],-30,40,op.NOMINAL,1)
	_controls(false)
	if op.corrected():
		_hint("Convergência dentro dos limites.","Confirma o ajuste das duas rodas.",GOOD)
	else:
		_hint("Seleciona cada roda e ajusta","a convergência para +0,05°.")

func _controls(arrows: bool) -> void:
	for i in 2:
		var box := minus if i == 0 else plus
		_rect(box,Color("344454"))
		var center := box.get_center()
		if arrows:
			var dir := Vector2.LEFT if i == 0 else Vector2.RIGHT
			draw_line(center - dir*20,center+dir*20,WHITE,4,true)
			draw_polyline(PackedVector2Array([center+dir*5+Vector2.UP*15,center+dir*20,center+dir*5+Vector2.DOWN*15]),WHITE,4,true)
		else:
			_center("−" if i == 0 else "+",center+Vector2(0,15),48,WHITE)

func _gauge(value: int, low: int, high: int, goal: int, tolerance: int) -> void:
	var base := _origin + Vector2(10,331)
	var length := _width-20
	var unit := length / (high-low)
	draw_rect(Rect2(base-Vector2(0,5),Vector2(length,10)),STEEL)
	for tick in 21:
		var line := 12 if tick % 5 == 0 else 7
		var pos := base + Vector2(tick * length/20,0)
		draw_line(pos+Vector2.UP*line,pos+Vector2.DOWN*line,Color("586775"),1.5)
	if tolerance >= 0:
		var radius := unit * (tolerance+0.5)
		draw_rect(Rect2(base+Vector2((goal-low)*unit-radius,-11),Vector2(radius*2,22)),GOOD)
	var cursor := base + Vector2((value-low)*unit,0)
	draw_line(cursor+Vector2.UP*18,cursor+Vector2.DOWN*18,WHITE,4,true)
	draw_colored_polygon(PackedVector2Array([cursor+Vector2(-8,-20),cursor+Vector2(8,-20),cursor+Vector2(0,-10)]),WHITE)

func _verify(op: Control) -> void:
	for i in 2:
		var y := 219+i*64
		_caption("Dianteira esquerda" if i == 0 else "Dianteira direita",0,y,23,PALE)
		_caption(_decimal(op.toe[i]),_width-106,y,27,GOOD,Brand.BOLD)
	_caption("Convergência total",0,347,23,WHITE)
	_caption(_decimal(op.toe[0]+op.toe[1]),_width-106,347,27,GOOD,Brand.BOLD)
	_hint("Repete a leitura dos alvos para","validar a geometria.")

func _report(op: Control) -> void:
	var paper := Rect2(_origin+Vector2(0,178),Vector2(_width,345))
	_rect(paper,Color("eef2f5"))
	_caption(Brand.NAME,19,223,32,DARK,Brand.DISPLAY)
	_caption(op.plate,_width-123,220,21,DARK,Brand.BOLD)
	_caption("ANTES",_width-207,273,17,Color("566474"),Brand.BOLD)
	_caption("DEPOIS",_width-102,273,17,Color("566474"),Brand.BOLD)
	for i in 3:
		var y := 318+i*49
		var before: int = op.INITIAL[i] if i < 2 else op.INITIAL[0]+op.INITIAL[1]
		var after: int = op.toe[i] if i < 2 else op.toe[0]+op.toe[1]
		_caption(["Esquerda","Direita","Total"][i],19,y,22,DARK)
		_caption(_decimal(before),_width-207,y,22,DARK)
		_caption(_decimal(after),_width-102,y,22,Color("006843"),Brand.BOLD)
	draw_dashed_line(_origin + Vector2(17,444),_origin+Vector2(_width-17,444),Color("91a2ae"),2,5)
	_center("ALINHAMENTO APROVADO",_origin+Vector2(_width/2,491),23,Color("006843"))

func _action(op: Control) -> void:
	var label: String = ACTIONS[op.phase]
	var valid: bool = op.phase == op.Phase.REPORT or (op.turning() and op.angle_ok()) or (op.phase == op.Phase.ADJUST and op.corrected())
	var tint := GOOD if valid else ORANGE
	if op.running:
		label = "A compensar…" if op.phase == op.Phase.ROLL else "A medir…"
		_rect(action,tint.darkened(0.33))
		_rect(Rect2(action.position,Vector2(maxf(15,action.size.x*op.progress),action.size.y)),tint)
	else:
		_rect(action,tint)
	_center(label,action.get_center()+Vector2(0,10),29,DARK)
	var cue := ""
	if not OS.has_feature("mobile") and not op.running:
		cue = "E   Confirmar"
		if op.turning():
			cue = "Setas   Rodar       E   Confirmar"
		elif op.phase == op.Phase.ADJUST:
			cue = "Tab   Roda     Setas   Ajustar     E   Confirmar"
	if op.warning != "":
		cue = op.warning
	_center(cue,_origin+Vector2(_width/2,690),19,RED if op.warning != "" else PALE)

func _light(center: Vector2, tint: Color, on: bool) -> void:
	draw_circle(center,10,tint,false,2,true)
	if on:
		draw_circle(center,6,tint,true,-1,true)

func _rect(rect: Rect2, color: Color) -> void:
	if not _styles.has(color):
		_styles[color] = Kit.box(color)
	draw_style_box(_styles[color],rect)

func _caption(text: String, x: float, y: float, pixels: int, color: Color, font: Font = Brand.BODY) -> void:
	draw_string(font,_origin+Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,color)

func _center(text: String, at: Vector2, pixels: int, color: Color) -> void:
	var width := Brand.BOLD.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	draw_string(Brand.BOLD,at-Vector2(width/2,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,color)

func _hint(first: String, second: String, color: Color = WHITE) -> void:
	_caption(first,0,492,24,color)
	_caption(second,0,525,24,color)

func _angle(degrees: int) -> String:
	return "%d°" % degrees

func _decimal(value: int) -> String:
	var formatted := "%+.2f°" % (value * 0.01)
	return formatted.replace(".",",")
