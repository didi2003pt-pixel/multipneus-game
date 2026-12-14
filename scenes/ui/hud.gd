extends Control

const Kit := preload("res://scenes/ui/components/kit.gd")
const Brand := preload("res://src/config/brand.gd")
const Walker := preload("res://src/player/walker.gd")
const Game := preload("res://src/domain/game.gd")

signal action(key: String)
var player: Walker
var targets: Array = []
var markers := {}
var game: Game
var primary: Button
var objective_title: Label
var current := ""
var destination := ""
var touch_mode := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Kit.full(self)

func configure(session: Game, actor: Walker, goals: Array, on_touch: bool) -> void:
	game = session
	player = actor
	targets = goals
	touch_mode = on_touch
	var strip := Kit.card(self, Color("10161eeb"),14)
	Kit.place(strip,Vector2.ZERO,Vector2(42,24),Vector2(0,0))
	var status := Kit.row(strip,12)
	Kit.symbol(status,"clock",Kit.ACCENT,22)
	Kit.label(status,"Dia 1   ·   " + game.clock(),22)
	Kit.label(status,"  " + game.money(game.balance()) + "  ",23,Kit.LIGHT,Brand.BOLD)
	Kit.symbol(status,"star",Color("ffb859"),22)
	Kit.label(status,str(game.reputation),22)
	var pause := Kit.button(self,"",action.emit.bind("pause"),false,"pause",66,62)
	Kit.place(pause,Vector2(1,0),Vector2(-108,24),Vector2(66,62))
	if game.stage in ["work","ready"]:
		var order := Kit.button(self,"#" + game.order.id,action.emit.bind("order"),false,"notes",152,62)
		Kit.place(order,Vector2(1,0),Vector2(-274,24),Vector2(152,62))
	var goal_panel := Kit.card(self,Color("10161ee5"),14)
	Kit.place(goal_panel,Vector2.ZERO,Vector2(42,94),Vector2.ZERO)
	var info := Kit.column(goal_panel,3)
	var header := "OBJETIVO"
	if game.client_index == 0:
		header = "TUTORIAL    %02d / 13" % game.tutorial
	elif game.stage == "work" and game.order.has("service_step"):
		header = "%s    %d / %d" % [game.order.name.to_upper(),game.service_step+1,game.service_steps().size()]
	elif game.stage == "work":
		header = "RODAS CONCLUÍDAS    %d / 2" % game.wheels.count(5)
	objective_title = Kit.label(info,header,17,Kit.ACCENT,Brand.BOLD)
	Kit.label(info,game.objective(),22)
	for target: Area3D in targets:
		var glyph := "wheel"
		if target.id == "desk":
			glyph = "person"
		elif target.id in ["computer","alignment"]:
			glyph = "pc"
		var marker := Kit.button(self,"",action.emit.bind(target.id),true,glyph,66,64)
		var style := Kit.box(Kit.ACCENT,34,Color("ffffffb0"))
		style.set_border_width_all(3)
		for state in ["normal","hover","pressed"]:
			marker.add_theme_stylebox_override(state,style)
		marker.size = Vector2(66,64)
		markers[target.id] = marker
	primary = Kit.button(self,"Ir até à estação",func() -> void: action.emit(current),true,"compass",320,78)
	Kit.place(primary,Vector2.ONE,Vector2(-367,-118),Vector2(320,78))
	if not touch_mode:
		var hints := Kit.card(self,Color("10161ece"),12)
		Kit.place(hints,Vector2(0,1),Vector2(42,-93),Vector2.ZERO)
		Kit.label(hints,"WASD   Andar      E   Interagir      Esc   Pausa",19)
	queue_redraw()

func update_tutorial() -> void:
	if game.client_index == 0:
		objective_title.text = "TUTORIAL    %02d / 13" % game.tutorial

func refresh(key: String, prompt: String, nearby: bool) -> void:
	current = key
	var label := prompt if nearby else ("Ir até " + prompt)
	if player.walking_to != "":
		label = "Parar"
	elif not touch_mode:
		label = "[E]   " + label
	if label != destination:
		destination = label
		primary.text = label
		primary.get_child(0).kind = "arrow" if nearby else "compass"
		primary.get_child(0).queue_redraw()
		var width := maxf(320,primary.get_minimum_size().x + 10)
		Kit.place(primary,Vector2.ONE,Vector2(-width-47,-118),Vector2(width,78))
	for target: Area3D in targets:
		var marker: Button = markers[target.id]
		var point: Vector3 = target.global_position + Vector3.UP * 0.30
		if target.id == "desk":
			point += Vector3(0,0.30,0.65)
		var behind := player.camera.is_position_behind(point)
		marker.visible = not behind and player.walking_to == "" and not nearby
		if marker.visible:
			var projected := player.camera.unproject_position(point)
			marker.position = projected - marker.size / 2
			marker.visible = projected.x > 40 and projected.x < size.x-40 and projected.y > 112 and projected.y < size.y-144
	if touch_mode:
		queue_redraw()

func _draw() -> void:
	var center := size / 2
	draw_circle(center,4.0,Color("10161ed0"),true,-1,true)
	draw_circle(center,2.4,Color.WHITE,true,-1,true)
	if not touch_mode or player == null:
		return
	var origin := Vector2(145,size.y - 143)
	if player.walk_touch != -1:
		origin = player.stick_origin
	draw_circle(origin,85,Color("0c162571"),true,-1,true)
	draw_circle(origin,84,Color("ffffff60"),false,2,true)
	for i in 4:
		var dir := Vector2.UP.rotated(i * PI/2)
		draw_line(origin+dir*62,origin+dir*73,Color("ffffff8a"),3,true)
	draw_circle(origin + player.stick * 58,37,Color("ecf2f89b"),true,-1,true)
