extends SceneTree
## Run in a fresh XDG_DATA_HOME with --headless --fixed-fps 30.
## Drive the real UI, routes, physics and wheel animations through a full day.

const Main := preload("res://src/application/main.gd")
const Operation := preload("res://src/service/operation.gd")
var app: Main
var operations := 0

func _initialize() -> void:
	call_deferred("run")

func require(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL: ",message," / ",app.mode," / ",app.game.stage," / ",app.player.position)
		quit(1)

func settle() -> void:
	await process_frame
	await process_frame

func tap(button: Button) -> void:
	require(is_instance_valid(button) and not button.disabled, "Button unavailable")
	if not is_instance_valid(button):
		await settle()
		return
	for pressed: bool in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = root.get_final_transform() * button.get_global_rect().get_center()
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	await settle()

func choose(title: String, index: int = 0) -> void:
	for control: Button in app.screen.find_children("*","Button",true,false):
		if control.text.begins_with(title):
			if index == 0:
				await tap(control)
				return
			index -= 1
	require(false,"Missing " + title)
	await settle()

func approach(pickup: bool = false) -> void:
	require(app.mode == "play","Expected walk mode")
	var station: String = app.current
	await tap(app.hud.primary)
	for frame in 640:
		if app.player.walking_to == "":
			break
		await physics_frame
	await settle()
	if app.mode == "play" and app.current == station:
		require(app._near(app.bay.stations[station]),"Could not reach " + station)
		await tap(app.hud.primary)
	if pickup:
		require(app.current == "heavy_wheel" and app.game.service_step == 1,"Missing trolley")
	else:
		require(app.mode != "play","Station failed: " + station)

func key_e(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_E
	event.pressed = pressed
	root.push_input(event,true)

func perform() -> void:
	require(app.mode == "service","Expected an operation")
	var op := app.operation
	var held := false
	for frame in 1050:
		if app.mode != "service":
			break
		if held and not op.holding:
			key_e(false)
			held = false
		elif not held and not op.auto_run and not op.finished and (not op.aiming() or op.aligned()):
			key_e(true)
			held = true
		await process_frame
	key_e(false)
	require(app.mode == "play","Operation timed out")
	operations += 1
	await settle()

func run() -> void:
	root.size = Vector2i(1520,720)
	app = load("res://scenes/main/main.tscn").instantiate()
	app.touch = true
	root.add_child(app)
	if app.game.has_save():
		printerr("Run with an isolated, empty XDG_DATA_HOME.")
		quit(1)
		return
	await settle()
	await choose("Turno clássico")
	require(app.mode == "intro","New game")
	await choose("Saltar")
	for client in 3:
		await approach()
		await choose("Criar orçamento")
		if client < 2:
			if client == 1:
				await choose("Escolher",2)
				await choose("Apresentar")
				require(app.mode == "quote","Premium should be refused")
			await choose("Escolher",1 if client == 0 else 0)
			await choose("Apresentar")
		else:
			await approach()
			await choose("Encomendar")
		require(app.game.stage == "work","Not working")
		for index in 10:
			await approach()
			await perform()
			if client == 0 and index == 2:
				var previous := app.game.to_dict()
				await tap(app.hud.get_child(1))
				await choose("Guardar")
				await choose("Menu principal")
				await choose("Continuar")
				require(app.game.wheels == previous.order.wheels,"Incorrect restore")
				require(app.game.balance() == 245500,"Cost of first tyre")
		require(app.game.stage == "ready","Missing inspection")
		await approach()
		await choose("Finalizar serviço")
		require(app.game.stage == "receipt","Payment failed")
		await choose("Próximo" if client != 2 else "Fechar")
		print("Served ",client+1," / ",app.game.balance())
	require(app.mode == "day_end" and app.game.summary().services == 3,"Wrong daily summary")
	await choose("Continuar")
	require(app.mode == "home","Should return to menu")
	await choose("Continuar")
	require(app.mode == "day_end","Day end not saved")
	print("PASS: ",operations," operations, 3 payments, 2 resumes")
	quit()
