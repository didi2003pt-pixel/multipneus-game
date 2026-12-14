extends Control

const Kit := preload("res://scenes/ui/components/kit.gd")
const Brand := preload("res://src/config/brand.gd")
const Game := preload("res://src/domain/game.gd")

signal selected(index: int)
signal closed

func show_jobs(game: Game) -> void:
	Kit.full(self)
	var center := CenterContainer.new()
	Kit.backdrop(self,Color("080e16e8")).add_child(center)
	Kit.full(center)
	var layout := Kit.column(center,18)
	layout.custom_minimum_size.x = 1140
	var header := Kit.row(layout,16)
	Kit.button(header,"",closed.emit,false,"back",66,62)
	Kit.heading(header,"AGENDA DA OFICINA",46)
	Kit.space(header)
	Kit.symbol(header,"clock",Kit.ACCENT)
	Kit.label(header,game.clock(),24)
	Kit.label(header,"  /  ",24,Kit.MUTED)
	Kit.label(header,game.money(game.balance()),25,Kit.LIGHT,Brand.BOLD)
	var jobs := game.jobs()
	var count := game.summary()
	var caption := Kit.row(layout)
	Kit.label(caption,"Escolhe a próxima marcação",24,Kit.MUTED)
	Kit.space(caption)
	Kit.label(caption,"%d de %d concluídas" % [count.services,jobs.size()],22,Kit.MUTED)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",15)
	grid.add_theme_constant_override("v_separation",15)
	layout.add_child(grid)
	for index in jobs.size():
		_card(grid,game,jobs[index],index)

func _card(parent: Control, game: Game, job: Dictionary, index: int) -> void:
	var tile := Button.new()
	tile.name = "Job%d" % index
	tile.custom_minimum_size = Vector2(370,244)
	tile.focus_mode = Control.FOCUS_NONE
	tile.disabled = job.done
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.add_theme_stylebox_override("normal",Kit.box(Color("1d2835"),12,Color("ffffff2b")))
	tile.add_theme_stylebox_override("hover",Kit.box(Color("2a3949"),12,Kit.ACCENT))
	tile.add_theme_stylebox_override("pressed",Kit.box(Color("3a4552"),12,Kit.ACCENT))
	tile.add_theme_stylebox_override("disabled",Kit.box(Color("142729"),12,Color("6fe4b25c")))
	parent.add_child(tile)
	tile.pressed.connect(selected.emit.bind(index))
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.texture = load("res://assets/ui/fleet/%s.png" % job.job)
	tile.add_child(image)
	Kit.place(image,Vector2.ZERO,Vector2(12,21),Vector2(346,139))
	var nameplate := Kit.label(tile,job.vehicle.to_upper(),17,Kit.MUTED,Brand.BOLD)
	nameplate.position = Vector2(18,9)
	var state: String = "Concluído" if job.done else job.name
	var tone := Kit.SUCCESS if job.done else Kit.MUTED
	var info := Kit.label(tile,state,20,tone)
	info.position = Vector2(18,201)
	var cost := game.money(job.total)
	if job.job == "tyres" and not job.done:
		cost = "desde " + cost
	var price := Kit.label(tile,cost,20,tone,Brand.BOLD)
	price.position = Vector2(350-price.get_minimum_size().x,201)
	var title := Kit.heading(tile,job.title.to_upper(),31)
	title.position = Vector2(17,157)
	var arrow := Kit.symbol(tile,"check" if job.done else "arrow",Kit.SUCCESS if job.done else Kit.ACCENT,28)
	arrow.position = Vector2(322,159)
	if job.done:
		image.modulate = Color(0.7,0.8,0.8,0.5)
		title.modulate.a = 0.65
