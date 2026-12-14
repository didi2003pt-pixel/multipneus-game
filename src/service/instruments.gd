extends Control
## Instrument cluster drawn above the 3D fixture. Layout and targets share
## logical coordinates so the same contact areas work across aspect ratios.

const Brand := preload("res://src/config/brand.gd")
const ACCENT := Brand.ORANGE
const DIM := Color("#b1c0cc")
const DARK := Brand.DARK
const RAIL := Color("#313d4a")
const PALE := Color("#f4f8fa")
const GOOD := Color("#59d89c")
const WARN := Color("#ff674d")
const TITLES := ["RETIRAR RODA", "DESMONTAR PNEU", "MONTAR PNEU", "EQUILIBRAR", "REINSTALAR RODA"]
const ACTIONS := [
	["Desapertar", "Retirar roda"],
	["Fixar roda", "Pisar pedal", "Retirar pneu"],
	["Colocar pneu", "Pisar pedal", "Encher pneu"],
	["Iniciar leitura", "Aplicar 15 g", "Aplicar 10 g", "Verificar"],
	["Encaixar roda", "Apertar"]
]
const INSTRUCTIONS := [
	["Toca em cada parafuso ou usa\no botão para os desapertar.", "Puxa a roda para fora\ndo cubo do carro."],
	["Prende a roda à mesa\nda desmontadora.", "Roda a mesa para libertar\no pneu da jante.", "Separa o pneu usado e\nconserva a jante."],
	["Assenta o pneu novo\nsobre a jante.", "Roda a mesa para encaixar\no rebordo do pneu.", "Enche o pneu até à\npressão de serviço."],
	["Faz girar a roda para medir\no desequilíbrio.", "Toca quando o marcador\nentrar na zona laranja.", "Toca quando o marcador\nentrar na zona laranja.", "Confirma a equilibragem\ncom uma nova leitura."],
	["Alinha a jante com o cubo\ne encaixa a roda.", "Toca nos parafusos ou usa\no botão para apertar em cruz."]
]
const DONE := ["Roda retirada", "Pneu retirado", "Pneu montado", "Roda equilibrada", "Roda instalada"]

var back := Rect2(24, 24, 72, 72)
var action := Rect2()
var _origin := Vector2.ZERO
var _width := 0.0
var _styles: Dictionary = {}


func width_for(view_width: float) -> float:
	return clampf(roundf(view_width * 0.35), 446.0, 508.0)


func render(operation: Control) -> void:
	var panel_width := width_for(size.x)
	var margin := 38.0
	_width = panel_width - 2 * margin
	_origin = Vector2(size.x - panel_width + margin, (size.y - 720) * 0.5)
	action = Rect2(_origin + Vector2(0, 553), Vector2(_width, 86))
	draw_rect(Rect2(size.x - panel_width, 0, panel_width, size.y), DARK)
	draw_rect(Rect2(size.x - panel_width, 0, 2, size.y), RAIL)
	if not operation.finished:
		draw_circle(back.get_center(), 34, Color("#10161ddb"), true, -1, true)
		draw_polyline(PackedVector2Array([Vector2(66, 47), Vector2(53, 60), Vector2(66, 73)]), PALE, 4, true)
	var location := "TRASEIRA ESQUERDA" if operation.side == 0 else "TRASEIRA DIREITA"
	_text(location, 0, 68, 22, ACCENT, Brand.BOLD)
	_text(TITLES[operation.step], 0, 135, 49, PALE, Brand.DISPLAY)
	var length := (_width - 24) / 5
	for i in 5:
		var tint := ACCENT if i <= operation.step else RAIL
		draw_rect(Rect2(_origin + Vector2((length + 6) * i, 165), Vector2(length, 5)), tint)
	if operation.step == operation.Job.BALANCE:
		_readouts(operation)
	elif operation.working_on_bolts():
		_bolts(operation)
	else:
		_checklist(operation)
	if operation.finished:
		_rect(action, GOOD, 9)
		_center(DONE[operation.step], 610, 30, DARK)
		return
	var prompt: String = INSTRUCTIONS[operation.step][operation.phase]
	if operation.miss_timer > 0.0:
		prompt = "Fora da zona.\nTenta de novo na próxima volta."
	var lines := prompt.split("\n")
	for i in lines.size():
		_text(lines[i], 0, 461 + i * 32, 25, WARN if operation.miss_timer > 0.0 else PALE, Brand.BODY)
	_action(operation)


func _text(content: String, x: float, y: float, font_size: int, color: Color, font: Font) -> void:
	draw_string(font, _origin + Vector2(x, y), content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _center(content: String, y: float, font_size: int, color: Color) -> void:
	draw_string(Brand.BOLD, _origin + Vector2(0, y), content, HORIZONTAL_ALIGNMENT_CENTER, _width, font_size, color)


func _rect(area: Rect2, tint: Color, radius: int) -> void:
	if not _styles.has(tint):
		var style := StyleBoxFlat.new()
		style.bg_color = tint
		style.set_corner_radius_all(radius)
		_styles[tint] = style
	draw_style_box(_styles[tint], area)


func _action(op: Control) -> void:
	var text: String = ACTIONS[op.step][op.phase]
	var cue := "Mantém premido" if OS.has_feature("mobile") else "Mantém E premido"
	if op.step == op.Job.BALANCE or (op.step in [op.Job.FIT, op.Job.STRIP] and op.phase == 1):
		cue = "Toca para ativar" if OS.has_feature("mobile") else "Premir E"
		if op.auto_run:
			text = "A medir…" if op.step == op.Job.BALANCE else "A rodar…"
			cue = ""
	elif op.auto_run:
		cue = ""
	var color := GOOD if op.aligned() else ACCENT
	_rect(action, color.darkened(0.27) if op.progress > 0 else color, 9)
	if op.progress > 0.0:
		var fill := Rect2(action.position, Vector2(maxf(15, action.size.x * op.progress), action.size.y))
		_rect(fill, color.lightened(0.08), 8)
	_center(text, 607, 33, DARK)
	_center(cue, 680, 21, DIM)


func _checklist(op: Control) -> void:
	var actions: Array = ACTIONS[op.step]
	for i in actions.size():
		var y := 232 + i * 62
		var tint := DIM
		if i == op.phase:
			tint = PALE
		var center := _origin + Vector2(17, y + 3)
		if i < op.phase:
			_tick(center)
		else:
			draw_circle(center, 13, ACCENT if i == op.phase else RAIL, false, 3, true)
			if i == op.phase:
				draw_circle(center, 6, ACCENT, true, -1, true)
		_text(actions[i], 52, y + 12, 26, tint, Brand.BOLD)


func _tick(center: Vector2) -> void:
	draw_circle(center, 14, GOOD, true, -1, true)
	var points := PackedVector2Array([center + Vector2(-7, 0), center + Vector2(-2, 5), center + Vector2(7, -5)])
	draw_polyline(points, DARK, 3.2, true)


func _bolts(op: Control) -> void:
	var count: int = op.clear_bolts.size()
	_text("PARAFUSOS", 0, 245, 20, DIM, Brand.BOLD)
	_text("%d / 5" % count, 0, 328, 76, PALE, Brand.DISPLAY)
	var length := (_width - 28) / 5
	for i in 5:
		var mark := Rect2(_origin + Vector2((length + 7) * i, 361), Vector2(length, 10))
		draw_rect(mark, GOOD if i < count else RAIL)
		if count == i:
			mark.size.x *= op.progress
			draw_rect(mark, ACCENT)
		var center: Vector2 = op.fixture.bolt_position(i)
		if i in op.clear_bolts:
			_tick(center)
			continue
		var tint := ACCENT if i == op.selected else PALE
		draw_circle(center, 21, Color("#0d1115b3"), false, 8, true)
		draw_circle(center, 21, tint, false, 4, true)
		if i == op.selected and op.progress > 0:
			draw_arc(center, 25, -PI / 2, TAU * op.progress - PI / 2, 40, GOOD, 6, true)


func _readouts(op: Control) -> void:
	var width := (_width - 12) * 0.5
	for i in 2:
		var x := i * (width + 12)
		var pending: bool = op.phase == 0 or (op.phase == 3 and op.auto_run)
		var current: bool = op.phase == i + 1
		var value := "15 g" if i == 0 else "10 g"
		if pending:
			value = "—"
		elif op.phase > i + 1:
			value = "0 g"
		_rect(Rect2(_origin + Vector2(x, 220), Vector2(width, 152)), Color("#202a36"), 9)
		_text("INTERIOR" if i == 0 else "EXTERIOR", x + 17, 263, 21, ACCENT if current else DIM, Brand.BOLD)
		_text(value, x + 17, 337, 60, GOOD if value == "0 g" else PALE, Brand.DISPLAY)
	if not op.aiming():
		return
	var center: Vector2 = op.fixture.size * 0.5
	var radius: float = minf(center.x, center.y) * 0.85
	var target: float = op.TARGETS[op.phase] - PI / 2
	var cursor: Vector2 = center + Vector2.UP.rotated(op.angle) * radius
	draw_circle(center, radius, Color("#111820df"), false, 31, true)
	draw_circle(center, radius, RAIL, false, 6, true)
	draw_arc(center, radius, target - op.TOLERANCE, target + op.TOLERANCE, 34, ACCENT, 21, true)
	draw_circle(cursor, 19, DARK, true, -1, true)
	draw_circle(cursor, 13, GOOD if op.aligned() else PALE, true, -1, true)
