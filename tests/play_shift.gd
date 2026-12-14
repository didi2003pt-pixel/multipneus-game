extends "res://tests/play_day.gd"
## Play the six appointments out of order. Use the same buttons, player,
## camera, work orders and saves as a mobile session.

const Alignment := preload("res://src/service/alignment/operation.gd")
const Repair := preload("res://src/service/repair/operation.gd")

const Heavy := preload("res://src/service/heavy/operation.gd")

func touch(point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = root.get_final_transform() * point
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func press(point: Vector2) -> void:
	touch(point,true)
	touch(point,false)

func drag(from: Vector2, to: Vector2) -> void:
	touch(from,true)
	var event := InputEventScreenDrag.new()
	event.position = root.get_final_transform() * to
	event.relative = event.position - root.get_final_transform() * from
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	touch(to,false)

func alignment() -> void:
	var op: Alignment = app.operation
	for i in 4:
		press(op.rack.target(i))
	require(op.phase == Alignment.Phase.ROLL,"Targets")
	press(op.panel.action.get_center())
	for i in 180:
		if op.turning(): break
		await process_frame
	for phase in [Alignment.Phase.LEFT,Alignment.Phase.RIGHT,Alignment.Phase.CENTER]:
		require(op.phase == phase,"Steering sweep")
		var target := op.target_angle()
		for position in absi(target - op.steering):
			press((op.panel.plus if target > op.steering else op.panel.minus).get_center())
		press(op.panel.action.get_center())
	require(op.phase == Alignment.Phase.ADJUST,"Measure")
	press(op.panel.action.get_center())
	require(op.phase == Alignment.Phase.ADJUST and op.warning != "","Rejected invalid toe")
	for index in 2:
		if op.side != index:
			press(op.panel.tabs[index].get_center())
		for position in absi(Alignment.NOMINAL - op.toe[index]):
			press((op.panel.plus if op.toe[index] < Alignment.NOMINAL else op.panel.minus).get_center())
	press(op.panel.action.get_center())
	require(op.phase == Alignment.Phase.VERIFY,"New measurement")
	press(op.panel.action.get_center())
	for i in 180:
		if op.phase == Alignment.Phase.REPORT: break
		await process_frame
	press(op.panel.action.get_center())
	await settle()
	require(app.mode == "play" and app.player.walking_to == "","Report touch reached HUD")
	operations += 1

func repair() -> void:
	var op: Repair = app.operation
	var point := op.size*Vector2(.32,.5)
	for frame in 900:
		if app.mode != "service": break
		if not op.auto_run and not op.finished:
			if not op.is_tyre and not op.aligned():
				var center := op.tester.aperture.get_center()
				drag(center+Vector2(op.offset)*op.tester.cell,center)
			elif not op.is_tyre or op.phase == 4:
				press(op.panel.action.get_center())
			elif op.phase == 0:
				if not op.aligned():
					var distance := Vector2(-op.angle/.006,0)
					drag(point-distance*.5,point+distance*.5)
				press(op.bench.leak_position())
			elif op.phase == 1:
				drag(point+Vector2(0,125),point-Vector2(0,125))
			elif op.phase == 2:
				drag(point-Vector2(210,0),point)
			else:
				drag(point+Vector2(0,240),point-Vector2(0,240))
		await process_frame
	require(app.mode == "play","Repair")
	operations += 1
	await settle()

func heavy() -> void:
	var op: Heavy = app.operation
	var button := op.panel.action.get_center()
	var held := false
	for frame in 900:
		if app.mode != "service": break
		if held and not op.holding:
			touch(button,false)
			held = false
		elif not held and not op.auto_run and not op.finished:
			if op.on_nuts():
				press(op.fixture.bolt_position(op.selected))
			elif not op.aiming() or op.aligned():
				touch(button,true)
				held = true
		await process_frame
	require(app.mode == "play","Heavy machinery")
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
	await choose("Novo jogo")
	await choose("Saltar")
	var count := 0
	for index in [1,4,0,3,5,2]:
		require(app.mode == "board","Expected agenda")
		await tap(app.screen.find_child("Job%d" % index,true,false))
		require(app.game.client_index == index,"Appointment selection")
		for i in 90: await process_frame
		require(app.player.position.z < 1.98 and app.bay.person.position.z > 3.0,"Reception reversed")
		await approach()
		await choose("Criar orçamento")
		if index == 0: await choose("Escolher",1)
		await choose("Apresentar")
		require(app.game.stage == "work","Missing work order")
		print("Serving ",app.game.client().job)
		for step in [10,1,4,5,5,1][index]:
			if step == 0 and index in [3,4]:
				await approach(true)
				continue
			await approach()
			require(app.mode == "service","Expected an operation")
			if index == 1:
				press(app.operation.panel.back.get_center())
				await settle()
				require(app.game.service_step == 0 and app.game.stage == "work","Cancel")
				await approach()
				await alignment()
			elif app.operation is Heavy:
				await heavy()
			elif app.operation is Repair:
				await repair()
			else:
				await perform()
			if index == 4 and step == 2:
				var previous := app.game.balance()
				await tap(app.hud.get_child(1))
				await choose("Menu principal")
				await choose("Continuar")
				require(app.game.service_step == 3 and app.game.balance() == previous,"Missing rim or incorrect cost")
				require(not app.bay.car.wheel(1).visible,"Wheel state not restored")
		require(app.game.stage == "ready","Inspection")
		await approach()
		await choose("Finalizar serviço")
		count += 1
		require(app.game.stage == "receipt" and app.game.summary().services == count,"Payment")
		await choose("Fechar" if count == 6 else "Agenda")
		if count < 6:
			var tile: Button = app.screen.find_child("Job%d" % index,true,false)
			require(tile.disabled,"Completed booking still selectable")
	require(app.mode == "day_end" and operations == 24,"Daily summary")
	await choose("Continuar")
	await choose("Continuar")
	require(app.mode == "day_end" and app.game.summary().services == 6,"Final restore")
	print("PASS: 6 appointments, ",operations," operations, 2 trolley pickups, 6 payments")
	quit()
