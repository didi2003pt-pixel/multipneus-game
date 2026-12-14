extends Node

const Brand := preload("res://src/config/brand.gd")
const Game := preload("res://src/domain/game.gd")
const Walker := preload("res://src/player/walker.gd")
const Station := preload("res://src/interaction/interactable.gd")
const Bay := preload("res://src/application/bay.gd")
const Prefs := preload("res://src/application/preferences.gd")
const Kit := preload("res://scenes/ui/components/kit.gd")
const Menus := preload("res://scenes/ui/menus.gd")
const Desk := preload("res://scenes/ui/desk.gd")
const Hud := preload("res://scenes/ui/hud.gd")
const Operation := preload("res://src/service/operation.gd")
const Sound := preload("res://src/audio/sound.gd")
const START := Vector3(-1.5,0.02,4.45)

@onready var player: Walker = $Player
@onready var camera: Camera3D = $World/Camera
@onready var screen: Control = $UI/Screen
@onready var audio: Sound = $Audio

var game := Game.new()
var bay := Bay.new()
var prefs := Prefs.new()
var mode := ""
var playing := false
var hud: Hud
var operation: Operation
var toast: PanelContainer
var fps: Label
var intro := 0.0
var touch := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
var targets := []
var current := ""
var _toast_tween: Tween

func _ready() -> void:
	$GameSystems.add_child(bay)
	bay.build(self)
	bay.sync(game)
	for station: Station in bay.stations.values():
		station.interacted.connect(_interact)
	player.stepped.connect(audio.play.bind("step"))
	player.obstructed.connect(notify.bind("Caminho bloqueado. Aproxima-te da estação.",true))
	player.reached.connect(_arrived)
	prefs.apply(player,audio)
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	fps = Kit.label($UI,"",18)
	fps.visible = false
	fps.position = Vector2(6,0)
	_home()

func _change(next: String) -> void:
	mode = next
	get_viewport().disable_3d = mode == "service"
	player.enabled = mode == "play"
	player.reset_input()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if player.enabled and not touch else Input.MOUSE_MODE_VISIBLE
	Kit.replacement(screen)
	if is_instance_valid(toast):
		toast.hide()

func _menu(next: String) -> void:
	_change(next)
	var menus := Menus.new()
	screen.add_child(menus)
	menus.command.connect(_command)
	menus.adjusted.connect(prefs.apply.bind(player,audio))
	match mode:
		"home": menus.home(game.has_save())
		"confirm": menus.confirm_new()
		"pause": menus.pause()
		"settings": menus.settings(prefs)
		"credits": menus.credits()
		"licenses": menus.licenses()

func _home() -> void:
	playing = false
	bay.settle(game)
	bay.carried.hide()
	bay.on_changer.hide()
	for side in 2:
		bay.car.wheel(side).show()
	camera.make_current()
	camera.fov = 45
	camera.position = Vector3(2.34,1.85,-4.91)
	camera.look_at(Vector3(1.01,1.03,0.65))
	_menu("home")

func _command(id: String) -> void:
	audio.play("click")
	match id:
		"new":
			if game.has_save():
				_menu("confirm")
			else:
				_start()
		"start": _start()
		"continue": _resume_save()
		"resume": _play()
		"credits","licenses","settings": _menu(id)
		"back","apply": _back()
		"home":
			if _save():
				_home()
		"save":
			if _save():
				notify("Jogo guardado.")
		"quit":
			if not playing or _save():
				get_tree().quit()

func _start() -> void:
	game = Game.new()
	playing = true
	player.position = START
	player.face(Vector3(-4.2,1.32,1.35))
	bay.sync(game)
	bay.client_walk(true)
	audio.play("door")
	_change("intro")
	camera.make_current()
	intro = 0.0
	_cinematic(0)
	var skip := Kit.button(screen,"Saltar",_play,false,"arrow",164)
	Kit.place(skip,Vector2.ONE,Vector2(-208,-101),Vector2(164,62))
	_save()

func _cinematic(delta: float) -> void:
	intro += delta
	var t := smoothstep(0,1,intro / 4.2)
	camera.fov = 61
	camera.position = Vector3(2.1,2.1,13.3).lerp(START + Vector3.UP*Walker.EYES,t)
	camera.look_at(Vector3(0,3.8,5.25).lerp(Vector3(-4.2,1.32,1.35),t))
	if intro >= 4.2:
		_play()

func _save() -> bool:
	game.extra = {"position":[player.position.x,player.position.y,player.position.z],
		"yaw":player.rotation.y, "pitch":player.camera.rotation.x}
	var result := game.save()
	if not result.ok:
		notify(result.message,true)
	return result.ok

func _resume_save() -> void:
	var restored := Game.new()
	var result := restored.load_save()
	if not result.ok:
		notify(result.message,true)
		return
	game = restored
	playing = true
	var p: Array = game.extra.get("position",[START.x,START.y,START.z])
	player.position = Vector3(p[0],p[1],p[2])
	player.rotation.y = game.extra.get("yaw",0.0)
	player.camera.rotation.x = game.extra.get("pitch",0.0)
	bay.sync(game)
	_play()
	if result.message != "":
		notify(result.message)

func _play() -> void:
	bay.settle(game)
	player.camera.make_current()
	if game.stage in ["receipt","day_end"]:
		_panel(game.stage)
		return
	_change("play")
	targets = bay.goals(game)
	var locations := []
	for id: String in targets:
		locations.append(bay.stations[id])
	hud = Hud.new()
	screen.add_child(hud)
	hud.configure(game,player,locations,touch)
	hud.action.connect(_action)
	_update_guide()

func _near(station: Station) -> bool:
	var relative := player.position-station.position
	relative.y = 0
	if station.id == "desk":
		return relative.length() < 3.05 and player.position.z > 2.82
	if station.id == "computer":
		return relative.length() < 2.2 and player.position.z > 2.82
	if station.id in Bay.REAR:
		return relative.length() <= 2.2 and signf(player.position.x) == signf(station.position.x)
	return relative.length() < 2.45

func _update_guide() -> void:
	var best := INF
	for key: String in targets:
		var station: Station = bay.stations[key]
		var distance := station.position.distance_squared_to(player.position)
		if distance < best:
			current = key
			best = distance
	var goal: Station = bay.stations[current]
	var near := _near(goal)
	var prompt: String = goal.get_prompt() if near else Bay.NAMES[current]
	hud.refresh(current,prompt,near)

func _action(key: String) -> void:
	if mode != "play":
		return
	audio.play("click")
	if key == "pause":
		_menu("pause")
		return
	if key == "order":
		_panel("order")
		return
	if player.walking_to != "":
		player.stop_route()
		return
	var station: Station = bay.stations[key]
	if not station.can_interact(targets):
		notify(station.get_blocked_reason(),true)
	elif _near(station):
		player.face(station.focus)
		station.interact(targets)
	else:
		player.guide(key,station.approach,station.focus)

func _arrived(key: String) -> void:
	if key in Bay.REAR:
		game.mark_tutorial(7)
		hud.update_tutorial()
	audio.play("confirm")

func _interact(key: String) -> void:
	match game.stage:
		"reception","quote","computer","ready":
			_panel(game.stage)
		"work":
			var index := game.active_wheel()
			if key in Bay.REAR:
				index = Bay.REAR.find(key)
			_service(index,game.wheels[index])

func _panel(next: String, error: String = "") -> void:
	_change(next)
	var desk := Desk.new(game)
	screen.add_child(desk)
	desk.requested.connect(_request)
	match next:
		"reception": desk.reception()
		"quote": desk.quotes(error)
		"computer": desk.computer()
		"ready","order": desk.work_order(next == "ready")
		"receipt","day_end": desk.results(next == "day_end")

func _request(action: String, value: String) -> void:
	audio.play("click")
	var result: Dictionary
	match action:
		"close":
			_play()
			return
		"finish":
			if _save():
				_home()
			return
		"talk": result = game.talk()
		"propose": result = game.propose(value)
		"decide": result = game.decide(value)
		"pay": result = game.pay()
		"next": result = game.next_client()
		_: return
	if not result.ok:
		if action == "propose":
			_panel("quote",result.message)
			audio.play("error")
			_save()
		else:
			notify(result.message,true)
		return
	bay.sync(game)
	if game.stage == "quote":
		_panel("quote")
	elif game.stage in ["receipt","day_end"]:
		_panel(game.stage)
		bay.client_walk(false)
		audio.play("payment" if action == "pay" else "door")
	else:
		_play()
		audio.play("confirm")
		notify(result.message)
	_save()

func _service(index: int, step: int) -> void:
	_change("service")
	operation = Operation.new()
	screen.add_child(operation)
	operation.car_paint = Bay.PAINT[game.client_index]
	operation.sound.connect(audio.play)
	operation.cancelled.connect(_play)
	operation.completed.connect(_completed.bind(index,step))
	operation.start(step,index)

func _completed(index: int, step: int) -> void:
	var result := game.advance(index,step)
	bay.sync(game)
	_play()
	notify(result.message,not result.ok)
	if result.ok:
		_save()

func notify(message: String, warning: bool = false) -> void:
	if warning:
		audio.play("error")
	if is_instance_valid(toast):
		toast.queue_free()
	if _toast_tween:
		_toast_tween.kill()
	toast = Kit.card($UI,Color("10161ef5"),14)
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := Kit.row(toast)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Kit.symbol(bar,"info" if warning else "check",Kit.ACCENT if warning else Kit.SUCCESS)
	Kit.label(bar,message,22)
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.position.y = 100
	_toast_tween = create_tween()
	_toast_tween.tween_interval(3 if warning else 1.8)
	_toast_tween.tween_property(toast,"modulate:a",0,0.3)
	_toast_tween.tween_callback(toast.hide)

func _back() -> void:
	match mode:
		"intro","pause","order","ready","quote","computer","reception": _play()
		"play": _menu("pause")
		"settings":
			if prefs.write() != OK:
				notify("Erro ao guardar as definições.",true)
			else:
				_menu("pause" if playing else "home")
		"service": operation.cancel()
		"licenses": _menu("credits")
		"receipt","day_end":
			if _save():
				_home()
		"home": get_tree().quit()
		_: _home()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F3:
			fps.visible = not fps.visible
		elif event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_back()
		elif event.keycode == KEY_E and mode == "play":
			var aimed := player.in_sight(3.4)
			_action(aimed.id if aimed else current)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_TAB and mode == "play" and game.stage in ["work","ready"]:
			_panel("order")
	if mode == "play":
		if event is InputEventScreenTouch and not touch:
			touch = true
			_play()
		player.handle_input(event)

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_command("quit")
	elif what == NOTIFICATION_APPLICATION_PAUSED and playing:
		player.reset_input()
		_save()
		if mode == "play":
			_menu("pause")

func _process(delta: float) -> void:
	if mode == "intro":
		_cinematic(delta)
	elif mode == "play":
		_update_guide()
	if fps.visible:
		fps.text = "%d FPS" % Engine.get_frames_per_second()

