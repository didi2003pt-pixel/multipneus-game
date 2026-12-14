extends Control
## One service operation. Only completion changes the work order. The player
## may return to the shop at any time and retry from the last checkpoint.

signal completed
signal cancelled
signal sound(id: String)

const Fixture := preload("res://src/service/fixture.gd")
const Instruments := preload("res://src/service/instruments.gd")
const CROSS_ORDER := [0, 2, 4, 1, 3]
const TARGETS := [0.0, 1.29, 4.07]
const TOLERANCE := 0.32
const TRAVEL_TIME := 1.2
const DRIVE_TIME := 0.79
const MOTOR_TIME := 3.2
const SCAN_TIME := 2.85

enum Job { REMOVE, STRIP, FIT, BALANCE, INSTALL }

var car_paint := Color("#158b8d")
var step: int
var side: int
var phase := 0
var clear_bolts: Array[int] = []
var selected := 0
var progress := 0.0
var angle := 0.0
var miss_timer := 0.0
var auto_run := false
var finished := false
var holding := false
var fixture := Fixture.new()
var panel := Instruments.new()
var _closed := false
var _hold_key := false
var _finish_timer := 0.0


func start(job: int, wheel_side: int) -> void:
	step = job
	side = wheel_side
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fixture)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.draw.connect(_render)
	resized.connect(_layout)
	_layout()
	fixture.build(step, car_paint)
	if step == Job.INSTALL:
		fixture.move_wheel(1.0)
	elif step in [Job.STRIP, Job.FIT]:
		fixture.operate_changer(0, 0.0, step == Job.FIT)


func _layout() -> void:
	fixture.size = Vector2(size.x - panel.width_for(size.x), size.y)


func _render() -> void:
	panel.render(self)


func cancel() -> void:
	if not _closed and not finished:
		_closed = true
		sound.emit("click")
		cancelled.emit()


func working_on_bolts() -> bool:
	return (step == Job.REMOVE and phase == 0) or (step == Job.INSTALL and phase == 1)


func aiming() -> bool:
	return step == Job.BALANCE and phase in [1, 2]


func aligned() -> bool:
	return aiming() and absf(angle_difference(angle, TARGETS[phase])) <= TOLERANCE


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
	# Android also emits a mouse event for the first touch. Use that single
	# stream so a long press cannot be counted twice or race a second finger.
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
		elif working_on_bolts() and not holding and not auto_run:
			var nearest := -1
			var distance := 46.0
			for i in 5:
				if i in clear_bolts:
					continue
				var d: float = event.position.distance_to(fixture.bolt_position(i))
				if d < distance:
					nearest = i
					distance = d
			if nearest >= 0:
				selected = nearest
				_activate()
				# A direct touch chooses one bolt. The large button is a
				# hold-to-drive alternative with a crosswise tightening order.
				auto_run = true


func _activate() -> void:
	if finished or _closed or holding or auto_run or miss_timer > 0.0:
		return
	if aiming():
		if aligned():
			fixture.place_weight(phase == 1)
			sound.emit("weight")
			phase += 1
			miss_timer = 0.0
		else:
			miss_timer = 0.76
			sound.emit("error")
		panel.queue_redraw()
		return
	if step == Job.BALANCE:
		auto_run = true
		sound.emit("balancer")
		return
	holding = true
	if working_on_bolts():
		sound.emit("impact")
	elif step in [Job.STRIP, Job.FIT] and phase == 1:
		auto_run = true
		sound.emit("changer")
	elif step == Job.FIT and phase == 2:
		sound.emit("air")
	else:
		sound.emit("clunk")


func _release() -> void:
	if holding:
		holding = false
		if working_on_bolts() and not auto_run:
			progress = 0.0
			fixture.drive_bolt(selected, 0, step == Job.INSTALL)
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
		if _finish_timer <= 0.0:
			_closed = true
			completed.emit()
		return
	if aiming():
		miss_timer = maxf(0.0, miss_timer - delta)
		angle = fposmod(angle + delta * (1.45 if phase == 1 else 1.76), TAU)
		fixture.wheel.rotation.x = -angle
	elif auto_run or holding:
		_update_motion(delta)
	else:
		return
	panel.queue_redraw()


func _update_motion(delta: float) -> void:
	var duration := TRAVEL_TIME
	if working_on_bolts():
		duration = DRIVE_TIME
	elif step == Job.BALANCE:
		duration = SCAN_TIME
	elif step in [Job.FIT, Job.STRIP] and phase == 1:
		duration = MOTOR_TIME
	var previous := progress
	progress = minf(1.0, previous + delta / duration)
	if working_on_bolts():
		fixture.drive_bolt(selected, progress, step == Job.INSTALL)
		if previous < 0.5 and progress >= 0.5:
			sound.emit("impact")
	elif step == Job.BALANCE:
		var travel := smoothstep(0.0, 1.0, progress) - smoothstep(0.0, 1.0, previous)
		angle = fposmod(angle + TAU * 8.0 * travel, TAU)
		fixture.wheel.rotation.x = -angle
	elif step in [Job.FIT, Job.STRIP]:
		fixture.operate_changer(phase, progress, step == Job.FIT)
	else:
		fixture.move_wheel(progress if step == Job.REMOVE else 1.0 - progress)
	if progress >= 1.0:
		_advance()


func _advance() -> void:
	progress = 0.0
	holding = false
	auto_run = false
	if working_on_bolts():
		clear_bolts.append(selected)
		for next: int in CROSS_ORDER:
			if next not in clear_bolts:
				selected = next
				return
	phase += 1
	var count: int = [2, 3, 3, 4, 2][step]
	if phase == count:
		finished = true
		_finish_timer = 1.35 if step == Job.BALANCE else 0.7
		sound.emit("confirm")
	else:
		sound.emit("clunk")
