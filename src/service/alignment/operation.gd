extends Control
## A complete alignment. Corrections stay local until the player accepts the final reading.
signal completed
signal cancelled
signal sound(id: String)

const Rack := preload("res://src/service/alignment/rack.gd")
const Console := preload("res://src/service/alignment/console.gd")
enum Phase { MOUNT, ROLL, LEFT, RIGHT, CENTER, ADJUST, VERIFY, REPORT }

# Individual toe is in hundredths of a degree. Steering is in whole degrees.
const INITIAL := [-12, 26]
const NOMINAL := 5
const SWEEP := 20
const STEERING_RATIO := 7.5
const ROLL_SECONDS := 3.2
const SCAN_SECONDS := 2.2

var car_paint := Color("3661ae")
var plate := ""
var phase := Phase.MOUNT
var toe: Array[int] = [INITIAL[0], INITIAL[1]]
var steering := 0
var side := 0
var mounted: Array[int] = []
var running := false
var progress := 0.0
var warning := ""
var rack := Rack.new()
var panel := Console.new()
var _closed := false
var _direction := 0
var _repeat_in := 0.0
var _warning_time := 0.0
var _turning_wheel := false
var _last_angle := 0.0
var _wheel_angle := 0.0

func start(kind: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(rack)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.draw.connect(_render)
	resized.connect(_layout)
	_layout()
	rack.build(kind, car_paint, plate)
	_refresh()

func _layout() -> void:
	panel.layout(size)
	rack.size = Vector2(panel.divider, size.y)

func _render() -> void:
	panel.render(self)

func target_angle() -> int:
	if phase == Phase.LEFT:
		return -SWEEP
	if phase == Phase.RIGHT:
		return SWEEP
	return 0

func turning() -> bool:
	return phase in [Phase.LEFT, Phase.RIGHT, Phase.CENTER]

func angle_ok() -> bool:
	var tolerance := 0 if phase == Phase.CENTER else 1
	return absi(steering - target_angle()) <= tolerance

func toe_ok(index: int) -> bool:
	return absi(toe[index] - NOMINAL) <= 1

func corrected() -> bool:
	return steering == 0 and toe_ok(0) and toe_ok(1)

func cancel() -> void:
	if not _closed:
		_closed = true
		sound.emit("click")
		cancelled.emit()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_direction = 0
		_turning_wheel = false

func _unhandled_input(event: InputEvent) -> void:
	if _closed or not event is InputEventKey or event.echo:
		return
	if event.keycode not in [KEY_LEFT, KEY_RIGHT, KEY_TAB, KEY_E, KEY_ESCAPE]:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed:
		if event.keycode in [KEY_LEFT, KEY_RIGHT]:
			_direction = 0
		return
	match event.keycode:
		KEY_ESCAPE: cancel()
		KEY_E: _confirm()
		KEY_TAB: _select(1 - side)
		KEY_LEFT: _hold(-1)
		KEY_RIGHT: _hold(1)

func _gui_input(event: InputEvent) -> void:
	# The project emulates the first touch as a mouse button on Android.
	if _closed:
		return
	if event is InputEventMouseMotion and _turning_wheel:
		_rotate_wheel(event.position - panel.wheel_center)
		accept_event()
		return
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	_turning_wheel = false
	if not event.pressed:
		_direction = 0
	elif panel.back.has_point(event.position):
		cancel()
	elif panel.action.has_point(event.position):
		_confirm()
	elif phase == Phase.MOUNT:
		for i in 4:
			if event.position.distance_to(rack.target(i)) <= 55:
				_mount(i)
				return
	elif turning() and event.position.distance_to(panel.wheel_center) <= 94:
		_direction = 0
		_turning_wheel = true
		_last_angle = (event.position - panel.wheel_center).angle()
		_wheel_angle = steering * STEERING_RATIO
	elif panel.minus.has_point(event.position):
		_hold(-1)
	elif panel.plus.has_point(event.position):
		_hold(1)
	elif phase == Phase.ADJUST:
		for i in 2:
			if panel.tabs[i].has_point(event.position) or panel.meters[i].has_point(event.position) or event.position.distance_to(rack.target(i+2)) <= 55:
				_select(i)
				return

func _rotate_wheel(offset: Vector2) -> void:
	# Ignore jumps through the hub. Sum short arcs so the rim can cross ±PI.
	var delta := angle_difference(_last_angle,offset.angle())
	_last_angle = offset.angle()
	if offset.length() < 24 or absf(delta) > PI / 2:
		return
	_wheel_angle = clampf(_wheel_angle + rad_to_deg(delta), -25 * STEERING_RATIO, 25 * STEERING_RATIO)
	var degrees := roundi(_wheel_angle / STEERING_RATIO)
	if degrees != steering:
		steering = degrees
		_clear_warning()
		_refresh()

func _hold(direction: int) -> void:
	if not (turning() or phase == Phase.ADJUST):
		return
	_turning_wheel = false
	_direction = direction
	_repeat_in = 0.32
	sound.emit("click")
	_nudge()

func _nudge() -> void:
	if phase == Phase.ADJUST:
		toe[side] = clampi(toe[side] + _direction, -30, 40)
	else:
		steering = clampi(steering + _direction, -25, 25)
	_clear_warning()
	_refresh()

func _select(index: int) -> void:
	if phase != Phase.ADJUST:
		return
	_direction = 0
	side = index
	_clear_warning()
	sound.emit("click")
	_refresh()

func _mount(index: int) -> void:
	if index in mounted:
		return
	mounted.append(index)
	sound.emit("clunk")
	if mounted.size() == 4:
		phase = Phase.ROLL
	_refresh()

func _confirm() -> void:
	if running or _closed:
		return
	_turning_wheel = false
	_direction = 0
	match phase:
		Phase.MOUNT:
			for i in 4:
				if i not in mounted:
					_mount(i)
					return
		Phase.ROLL, Phase.VERIFY:
			progress = 0.0
			running = true
			sound.emit("rollers" if phase == Phase.ROLL else "tester")
		Phase.LEFT, Phase.RIGHT, Phase.CENTER:
			if not angle_ok():
				_reject("Atinge o ângulo indicado.")
				return
			_next()
		Phase.ADJUST:
			if not corrected():
				_reject("Acerta as duas rodas na zona verde.")
				return
			_next()
		Phase.REPORT:
			_closed = true
			sound.emit("confirm")
			completed.emit()
			return
	_refresh()

func _reject(message: String) -> void:
	warning = message
	_warning_time = 1.8
	sound.emit("error")
	panel.queue_redraw()

func _clear_warning() -> void:
	warning = ""
	_warning_time = 0.0

func _next() -> void:
	phase = (phase + 1) as Phase
	progress = 0.0
	running = false
	_clear_warning()
	sound.emit("confirm")

func _refresh() -> void:
	var roll := progress if phase == Phase.ROLL else 0.0
	rack.measure(mounted, steering, toe, roll)
	panel.queue_redraw()

func _process(delta: float) -> void:
	if _closed or not rack.is_inside_tree():
		return
	if _warning_time > 0.0:
		_warning_time -= delta
		if _warning_time <= 0.0:
			_clear_warning()
			panel.queue_redraw()
	if _direction:
		_repeat_in -= delta
		if _repeat_in <= 0.0:
			_repeat_in = 0.065 if turning() else 0.09
			_nudge()
			# Allow a little extra time to release on the exact reading.
			if (turning() and steering == target_angle()) or (phase == Phase.ADJUST and toe[side] == NOMINAL):
				_repeat_in = 0.33
	if running:
		var duration := ROLL_SECONDS if phase == Phase.ROLL else SCAN_SECONDS
		progress = minf(1.0, progress + delta / duration)
		if progress >= 1.0:
			_next()
		_refresh()
