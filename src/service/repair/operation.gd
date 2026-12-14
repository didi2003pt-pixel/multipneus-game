extends Control
## Optical tester and tyre repair bench use the same touch controls and
## confirmation flow. Only a successful final check advances the work order.

signal completed
signal cancelled
signal sound(id: String)

const Bench := preload("res://src/service/repair/bench.gd")
const Tester := preload("res://src/service/repair/tester.gd")
const Instruments := preload("res://src/service/repair/instruments.gd")
const TURN := PI / 12
const LEAK_ANGLE := .14
const PUNCTURE_TIMES := [.65,1.7,1.35,2.4,2.8]
const PUNCTURE_SOUNDS := ["air","clunk","rubber","rubber","air"]
const TESTER_TIMES := [.55,.55,2.6]

var phase := 0
var finished := false
var holding := false
var auto_run := false
var progress := 0.
var offset := Vector2i(-5,3)
var is_tyre := false
var miss_timer := 0.
var panel := Instruments.new()
var bench: Bench
var tester: Tester
var elapsed := 0.
var angle := 0.
var _dragging := false
var _pointer := Vector2.ZERO
var _closed := false
var _finish_timer := 1.65

func start(job: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	is_tyre = job == "puncture"
	if is_tyre:
		bench = Bench.new()
		add_child(bench)
		angle = -randi_range(5,12)*TURN
	else:
		tester = Tester.new()
		add_child(tester)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.draw.connect(_render)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var area := Vector2(panel.layout(size),size.y)
	if is_tyre:
		bench.size = area
	else:
		tester.size = area
	_update_view()

func _render() -> void:
	panel.render(self)

func _update_view() -> void:
	if is_tyre:
		bench.update_scene(phase,angle,progress)
	else:
		tester.show_reading(phase,offset,progress,phase == 2 and auto_run)
	panel.queue_redraw()

func cancel() -> void:
	if not _closed and not finished:
		_closed = true
		sound.emit("click")
		cancelled.emit()

func aiming() -> bool:
	return phase == 0 if is_tyre else phase < 2

func aligned() -> bool:
	if not aiming():
		return true
	return absf(angle) <= LEAK_ANGLE if is_tyre else offset == Vector2i.ZERO

func _can_move() -> bool:
	return aiming() and not _closed and not auto_run

func _hand_tool() -> bool:
	return is_tyre and phase in [1,2,3]

func _move_arrow(direction: Vector2i) -> void:
	if not _can_move():
		return
	if is_tyre:
		angle = wrapf(angle+TURN*(direction.x-direction.y),-PI,PI)
	else:
		offset = (offset+direction).clamp(Vector2i(-9,-5),Vector2i(9,5))
	miss_timer = 0.
	sound.emit("confirm" if aligned() else "click")
	_update_view()

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or _closed:
		return
	if event.keycode == KEY_E:
		get_viewport().set_input_as_handled()
		if event.echo:
			return
		if event.pressed:
			_activate()
		else:
			_release()
	elif event.pressed:
		match event.keycode:
			KEY_ESCAPE: cancel()
			KEY_LEFT: _move_arrow(Vector2i.LEFT)
			KEY_RIGHT: _move_arrow(Vector2i.RIGHT)
			KEY_UP: _move_arrow(Vector2i.UP)
			KEY_DOWN: _move_arrow(Vector2i.DOWN)
			_: return
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	# Use the mouse events emulated by Android for a single contact stream.
	if _closed or finished:
		return
	if event is InputEventMouseMotion and _dragging:
		if _can_move():
			_drag(event.position)
		elif _hand_tool():
			_work_tool(event.position)
		return
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	if not event.pressed:
		_release()
		return
	if panel.back.has_point(event.position):
		cancel()
		return
	if panel.action.has_point(event.position):
		_activate()
		return
	if _hand_tool() and not (holding or auto_run) and event.position.x < bench.size.x:
		_dragging = true
		_pointer = event.position
		sound.emit(PUNCTURE_SOUNDS[phase])
		return
	if not _can_move():
		return
	for i in (2 if is_tyre else 4):
		if panel.arrows[i].has_point(event.position):
			_move_arrow(panel.DIRECTIONS[i])
			return
	if is_tyre:
		if absf(angle) < 1.07 and event.position.distance_to(bench.leak_position()) < 50.:
			angle = 0.
			_activate()
			return
		_dragging = event.position.x < bench.size.x
	else:
		_dragging = tester.aperture.has_point(event.position)
	_pointer = event.position

func _drag(point: Vector2) -> void:
	var moved := point - _pointer
	var ready_before := aligned()
	if is_tyre:
		angle = wrapf(angle + (moved.y+moved.x)*.006,-PI,PI)
		_pointer = point
	else:
		var step := Vector2i((moved/tester.cell).round())
		if step == Vector2i.ZERO:
			return
		_pointer += Vector2(step)*tester.cell
		offset = (offset+step).clamp(Vector2i(-9,-5),Vector2i(9,5))
	if aligned() and not ready_before:
		sound.emit("confirm")
	miss_timer = 0.
	_update_view()

func _work_tool(point: Vector2) -> void:
	# Drag the pliers upwards, slide the patch across and roll vertically.
	# Once seated, finish the last fraction of travel automatically.
	var motion := point-_pointer
	_pointer = point
	var distance: float = [-motion.y/285.,motion.x/250.,absf(motion.y)/1650.][phase-1]
	progress = clampf(progress+distance,0.,.8)
	if progress >= .8:
		_dragging = false
		auto_run = true
	_update_view()

func _activate() -> void:
	if finished or _closed or holding or auto_run:
		return
	if not aligned():
		miss_timer = 1.6
		sound.emit("error")
		panel.queue_redraw()
		return
	_dragging = false
	miss_timer = 0.
	if is_tyre:
		angle = 0.
		holding = _hand_tool()
		sound.emit(PUNCTURE_SOUNDS[phase])
	else:
		sound.emit("tester" if phase == 2 else "click")
	auto_run = not holding
	_update_view()

func _release() -> void:
	_dragging = false
	holding = false
	panel.queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release()

func _process(delta: float) -> void:
	if _closed:
		return
	if finished:
		_finish_timer -= delta
		if _finish_timer <= 0.:
			_closed = true
			completed.emit()
		return
	if miss_timer > 0.:
		miss_timer = maxf(0.,miss_timer-delta)
		panel.queue_redraw()
	if is_tyre and phase == 0 and absf(angle)<1.07:
		elapsed += delta
		panel.queue_redraw()
	if not (auto_run or holding):
		return
	var duration: float = PUNCTURE_TIMES[phase] if is_tyre else TESTER_TIMES[phase]
	progress = minf(1.,progress+delta/duration)
	if progress == 1.:
		phase += 1
		progress = 0.
		holding = false
		auto_run = false
		finished = phase == (PUNCTURE_TIMES.size() if is_tyre else TESTER_TIMES.size())
		if not is_tyre and phase == 1:
			offset = Vector2i(6,-4)
		sound.emit("confirm")
	_update_view()
