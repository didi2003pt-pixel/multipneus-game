extends "res://src/service/instruments.gd"
## Same instrument frame and controls as the light-vehicle station.

const Cycle := preload("res://src/service/heavy/cycle.gd")
const Task := Cycle.Task
const GAUGES := {
	Task.SUPPORT: "ALTURA DOS ROLOS",
	Task.POSITION: "POSIÇÃO DO DISCO",
	Task.INFLATE: "PRESSÃO DO PNEU",
	Task.MATCH: "ALINHAMENTO DOS PERNOS",
}


func arrange(bounds: Vector2) -> void:
	var panel_width := width_for(bounds.x)
	var margin := 38.0
	_width = panel_width - 2*margin
	_origin = Vector2(bounds.x-panel_width+margin, (bounds.y-720)*.5)
	action = Rect2(_origin + Vector2(0,553),Vector2(_width,86))


func render(op: Control) -> void:
	arrange(size)
	var divider := size.x-width_for(size.x)
	draw_rect(Rect2(divider,0,size.x-divider,size.y),DARK)
	draw_rect(Rect2(divider,0,2,size.y),RAIL)
	if not op.finished:
		draw_circle(back.get_center(),34,Color("#10161ddb"),true,-1,true)
		draw_polyline(PackedVector2Array([Vector2(66,47),Vector2(53,60),Vector2(66,73)]), PALE,4,true)
	var section := "TRATOR   /   EIXO TRASEIRO" if op.kind == "tractor" else "CAMIÃO   /   EIXO DIANTEIRO"
	_text(section,0,68,21,ACCENT,Brand.BOLD)
	_text(Cycle.TITLES[op.step],0,135,49,PALE,Brand.DISPLAY)
	var length := (_width - 18)/4
	for i in 4:
		draw_rect(Rect2(_origin + Vector2((length+6)*i,165),Vector2(length,5)), ACCENT if i<=op.step else RAIL)
	if op.finished:
		_checklist(op)
		_rect(action,GOOD,9)
		_center(Cycle.DONE[op.step],608,31,DARK)
		return
	if op.task in Cycle.TIMED:
		_gauge(op)
	elif op.on_nuts():
		_bolts(op)
	else:
		_checklist(op)
	var message: String = Cycle.INSTRUCTIONS[op.task]
	if op.miss_timer > 0.0:
		message = "Segue a ordem de aperto.\nToca na posição laranja." if op.on_nuts() else "Fora da zona verde.\nVolta a tentar."
	var lines := message.split("\n")
	for index in lines.size():
		_text(lines[index],0,461+index*32,25,WARN if op.miss_timer > 0.0 else PALE,Brand.BODY)
	_action(op)


func _action(op: Control) -> void:
	var label: String = Cycle.LABELS[op.task]
	var cue := "Mantém premido" if OS.has_feature("mobile") else "Mantém E premido"
	if op.auto_run:
		cue = ""
	elif op.aiming() or op.task in Cycle.MOTOR:
		cue = "Toca para ativar" if OS.has_feature("mobile") else "Premir E"
	var color := GOOD if op.aligned() else ACCENT
	_rect(action,color.darkened(.22) if op.progress > 0 else color,9)
	if op.progress > 0:
		var fill := Rect2(action.position,Vector2(maxf(15,action.size.x*op.progress),action.size.y))
		_rect(fill,color.lightened(.12),8)
	_center(label,607,31,DARK)
	_center(cue,680,21,DIM)


func _checklist(op: Control) -> void:
	var stages: Array = Cycle.STAGES[op.step]
	for i in stages.size():
		var y := 216+i*54
		var point := _origin + Vector2(15,y)
		if i < op.phase:
			_tick(point)
		else:
			draw_circle(point,13,ACCENT if i == op.phase else RAIL,false,3,true)
			if i == op.phase:
				draw_circle(point,6,ACCENT,true,-1,true)
		_text(Cycle.LABELS[stages[i]],46,y+9,26,PALE if i == op.phase else DIM,Brand.BOLD)


func _bolts(op: Control) -> void:
	_text("PORCAS",0,239,21,DIM,Brand.BOLD)
	var total: int = op.fixture.count
	var done: int = op.completed_nuts.size()
	_text("%d / %d" % [done,total],0,326,76,PALE,Brand.DISPLAY)
	var w := (_width+5) / total-5
	for i in total:
		var mark := Rect2(_origin+Vector2((w+5)*i,362),Vector2(w,10))
		draw_rect(mark,GOOD if i<done else RAIL)
		if i == done:
			mark.size.x *= op.progress
			draw_rect(mark,ACCENT)
		var point: Vector2 = op.fixture.bolt_position(i)
		if i in op.completed_nuts:
			_tick(point)
			continue
		var tint := ACCENT if i == op.selected else PALE
		draw_circle(point,23,Color("#111820ca"),false,8,true)
		draw_circle(point,23,tint,false,4,true)
		if i == op.selected and op.progress > 0:
			draw_arc(point,28,-PI/2,TAU*op.progress-PI/2,40,GOOD,6,true)


func _gauge(op: Control) -> void:
	var target: float = Cycle.GOALS[op.task]
	var pointer: float = lerpf(op.cursor,target,op.progress)
	var delta := pointer-target
	var value := "%+.1f cm" % (delta*14)
	if op.task == Task.MATCH:
		value = "%+.1f°" % (delta*360/op.fixture.count)
	if op.task == Task.INFLATE:
		var pressure := 1.6 if op.kind == "tractor" else 8.5
		value = "%.1f bar" % (pressure+delta*1.25)
		_text(("Alvo   %.1f bar" % pressure).replace(".",","),_width-145,307,21,DIM,Brand.BOLD)
	_text(GAUGES[op.task],0,232,20,DIM,Brand.BOLD)
	var ink := GOOD if op.aligned() or op.auto_run else PALE
	_text(value.replace(".",","),0,312,59,ink,Brand.DISPLAY)
	var base := _origin + Vector2(0,364)
	draw_rect(Rect2(base-Vector2(0,9),Vector2(_width,18)),RAIL)
	var start := base + Vector2((target-Cycle.TOLERANCE)*_width,-9)
	draw_rect(Rect2(start,Vector2(2*Cycle.TOLERANCE*_width,18)),GOOD)
	for i in 21:
		var tick := base + Vector2(_width*i/20.0,12)
		draw_line(tick,tick+Vector2(0,13 if i%5 == 0 else 6),DIM,2,true)
	var p := base+Vector2(pointer*_width,0)
	draw_line(p-Vector2(0,18),p+Vector2(0,16),DARK,10,true)
	draw_line(p-Vector2(0,18),p+Vector2(0,16),PALE,5,true)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-10,-24),p+Vector2(10,-24),p+Vector2(0,-12)]),PALE)
