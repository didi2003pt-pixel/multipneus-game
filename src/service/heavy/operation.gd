extends Control
## A service step commits only after its full sequence succeeds. The action
## button supports continuous tightening. Direct taps drive one nut at a time.

signal completed
signal cancelled
signal sound(id: String)

const Cycle := preload("res://src/service/heavy/cycle.gd")
const Task := Cycle.Task
const Fixture := preload("res://src/service/heavy/fixture.gd")
const Instruments := preload("res://src/service/heavy/instruments.gd")
const CROSS_EIGHT := [0,4,2,6,1,5,3,7]
const CROSS_TEN := [0,5,2,7,4,9,1,6,3,8]

var kind: String
var car_paint := Color.TRANSPARENT
var step: int
var phase := 0
var task: int
var progress := 0.0
var cursor := 0.0
var miss_timer := 0.0
var selected := 0
var completed_nuts: Array[int] = []
var holding := false
var auto_run := false
var finished := false
var fixture := Fixture.new()
var panel := Instruments.new()
var _closed := false
var _hold_key := false
var _elapsed := 0.0
var _finish_timer := 0.0


func start(vehicle: String, stage: int) -> void:
	kind = vehicle
	step = stage
	task = Cycle.STAGES[step][0]
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fixture)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.draw.connect(_render)
	resized.connect(_layout)
	_layout()
	fixture.assemble(kind,step,car_paint)
	fixture.animate(task,progress,deviation())


func _layout() -> void:
	fixture.size = Vector2(size.x - panel.width_for(size.x),size.y)
	panel.arrange(size)


func _render() -> void:
	panel.render(self)


func cancel() -> void:
	if not _closed and not finished:
		_closed = true
		sound.emit("click")
		cancelled.emit()


func on_nuts() -> bool:
	return task in [Task.LOOSEN, Task.TIGHTEN]


func aiming() -> bool:
	return task in Cycle.TIMED and not auto_run and not finished


func deviation() -> float:
	return cursor - float(Cycle.GOALS.get(task,0.0))


func aligned() -> bool:
	return aiming() and miss_timer <= 0.0 and absf(deviation()) <= Cycle.TOLERANCE


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or event.echo or _closed:
		return
	if event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		cancel()
	elif event.keycode == KEY_E:
		get_viewport().set_input_as_handled()
		_hold_key = event.pressed
		if event.pressed:
			_activate()
		else:
			_release()


func _gui_input(event: InputEvent) -> void:
	# Touch is mapped to mouse by the project. Consume just one stream.
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	if not event.pressed:
		if not _hold_key:
			_release()
		return
	if panel.back.has_point(event.position):
		cancel()
	elif panel.action.has_point(event.position):
		_activate()
	elif event.position.x < fixture.size.x and not _closed and not finished:
		if aiming():
			_activate()
		elif on_nuts() and not holding and not auto_run and miss_timer <= 0:
			_tap_nut(event.position)


func _tap_nut(at: Vector2) -> void:
	var nearest := -1
	var radius := 46.0
	for i in fixture.count:
		if i in completed_nuts:
			continue
		var distance := at.distance_to(fixture.bolt_position(i))
		if distance < radius:
			nearest = i
			radius = distance
	if nearest == -1:
		return
	if task == Task.TIGHTEN and nearest != selected:
		_miss()
		return
	selected = nearest
	auto_run = true
	sound.emit("impact")


func _activate() -> void:
	if _closed or finished or auto_run or holding or miss_timer > 0.0:
		return
	if aiming():
		if not aligned():
			_miss()
			return
		auto_run = true
		sound.emit("weight")
	elif task in Cycle.MOTOR:
		auto_run = true
		sound.emit("hydraulic")
	else:
		holding = true
		sound.emit("impact" if on_nuts() else "clunk")


func _miss() -> void:
	miss_timer = .8
	sound.emit("error")
	panel.queue_redraw()


func _release() -> void:
	if holding:
		holding = false
		if on_nuts():
			progress = 0.0
			fixture.move_nut(selected,0.0,task == Task.TIGHTEN)
		panel.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_hold_key = false
		_release()


func _process(delta: float) -> void:
	if _closed or not fixture.is_inside_tree():
		return
	if finished:
		_finish_timer -= delta
		if _finish_timer <= 0:
			_closed = true
			completed.emit()
		return
	if miss_timer > 0.0:
		miss_timer = maxf(0.0,miss_timer - delta)
		panel.queue_redraw()
		return
	if aiming():
		_elapsed += delta
		var rate := .42 if task == Task.INFLATE else .57
		cursor = pingpong(rate*_elapsed,1.0)
		fixture.animate(task,0.0,deviation())
	elif holding or auto_run:
		_drive(delta)
	else:
		return
	panel.queue_redraw()


func _drive(delta: float) -> void:
	var seconds := Cycle.MOVE_SECONDS
	if task in Cycle.TIMED:
		seconds = Cycle.ALIGN_SECONDS
	elif on_nuts():
		seconds = Cycle.NUT_SECONDS
	elif task in Cycle.MOTOR:
		seconds = Cycle.SPIN_SECONDS
	progress = minf(1,progress + delta/seconds)
	if on_nuts():
		fixture.move_nut(selected,progress,task == Task.TIGHTEN)
	else:
		fixture.animate(task,progress,deviation()*(1.0-progress))
	if progress < 1:
		return
	progress = 0
	auto_run = false
	if on_nuts():
		completed_nuts.append(selected)
		var sequence := CROSS_EIGHT if fixture.count == 8 else CROSS_TEN
		for i: int in sequence:
			if i not in completed_nuts:
				selected = i
				if holding:
					sound.emit("impact")
				return
	_advance()


func _advance() -> void:
	holding = false
	phase += 1
	_elapsed = 0
	cursor = 0
	if phase == Cycle.STAGES[step].size():
		finished = true
		_finish_timer = .85
		sound.emit("confirm")
		return
	task = Cycle.STAGES[step][phase]
	sound.emit("air" if task == Task.INFLATE else "clunk")
	fixture.animate(task,0.0,deviation())
