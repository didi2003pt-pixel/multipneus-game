extends Control

const Kit := preload("res://scenes/ui/components/kit.gd")
const Brand := preload("res://src/config/brand.gd")
const Prefs := preload("res://src/application/preferences.gd")

signal command(id: String)
signal adjusted
var vehicle_label: Label

func _ready() -> void:
	Kit.full(self)

func send(id: String) -> Callable:
	return command.emit.bind(id)

func home(can_resume: bool) -> void:
	var fade := TextureRect.new()
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.offsets = PackedFloat32Array([0.0,0.28,0.55,1.0])
	gradient.gradient.colors = PackedColorArray([Color("080e16ff"),Color("080e16eb"),Color("080e1630"),Color("080e1605")])
	fade.texture = gradient
	add_child(fade)
	Kit.full(fade)
	var area := Control.new()
	add_child(area)
	Kit.place(area,Vector2(0,0.5),Vector2(70,-297),Vector2(510,600))
	var brand := Kit.heading(area,Brand.NAME,102)
	brand.position = Vector2(-4,-8)
	var descriptor := Kit.heading(area,"SIMULATOR",58,Kit.ACCENT)
	descriptor.position = Vector2(0,89)
	for i in 3:
		var slash := Polygon2D.new()
		slash.polygon = PackedVector2Array([Vector2(0,0),Vector2(12,0),Vector2(0,40),Vector2(-12,40)])
		slash.color = Color(Kit.ACCENT,1-i*0.24)
		slash.position = Vector2(descriptor.get_minimum_size().x + 29 + i*19,108)
		area.add_child(slash)
	var address := Kit.label(area,"AZERVADINHA    /    CORUCHE",18,Kit.MUTED,Brand.BOLD)
	address.position = Vector2(1,159)
	var options := Kit.column(area,9)
	options.position = Vector2(0,208)
	options.size.x = 354
	var resume := Kit.button(options,"Continuar",send("continue"),can_resume,"play",354,62)
	resume.disabled = not can_resume
	if resume.disabled:
		resume.get_child(0).modulate.a = 0.45
	Kit.button(options,"Novo jogo",send("new"),not can_resume,"plus",354,62)
	Kit.button(options,"Turno clássico",send("classic"),false,"wheel",354,58)
	Kit.button(options,"Definições",send("settings"),false,"tune",354,58)
	var secondary := Kit.row(options,10)
	Kit.button(secondary,"Créditos",send("credits"),false,"info",184,56)
	Kit.grow(Kit.button(secondary,"Sair",send("quit"),false,"exit",160,56))
	var footer := Kit.label(area,Brand.TAGLINE,20,Kit.MUTED)
	footer.position = Vector2(1,563)
	var controls := Kit.row(self,8)
	Kit.place(controls,Vector2.ONE,Vector2(-454,-103),Vector2(395,60))
	Kit.button(controls,"",send("prev_vehicle"),false,"back",66,60)
	var caption := Kit.card(controls,Color("111820e5"),5)
	Kit.grow(caption)
	vehicle_label = Kit.heading(caption,"",28)
	vehicle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Kit.button(controls,"",send("next_vehicle"),false,"arrow",66,60)

func pause() -> void:
	var options := Kit.dialog(self,"PAUSA",510)
	Kit.button(options,"Continuar",send("resume"),true,"play")
	Kit.button(options,"Guardar",send("save"),false,"save")
	Kit.button(options,"Definições",send("settings"),false,"tune")
	Kit.button(options,"Menu principal",send("home"),false,"menu")
	Kit.button(options,"Sair",send("quit"),false,"exit")

func confirm_new() -> void:
	var panel := Kit.dialog(self,"COMEÇAR DE NOVO?",640)
	Kit.label(panel,"O novo jogo substitui o progresso guardado.",24)
	var actions := Kit.row(panel)
	Kit.grow(Kit.button(actions,"Voltar",send("back")))
	Kit.grow(Kit.button(actions,"Novo jogo",send("start"),true))

func credits() -> void:
	var panel := Kit.dialog(self,"CRÉDITOS",680)
	Kit.heading(panel,Brand.NAME + " SIMULATOR",36,Kit.ACCENT)
	Kit.label(panel,"%s  ·  0.3.0" % Brand.TAGLINE,23)
	Kit.label(panel,"Motor  ·  Godot Engine 4.7.2\nTipografia  ·  Barlow, de Jeremy Tribby (OFL)\nModelação 3D e áudio  ·  Geração procedural",22,Kit.MUTED)
	Kit.button(panel,"Licenças",send("licenses"),false,"info")
	Kit.button(panel,"Voltar",send("back"),true,"back")

func licenses() -> void:
	var panel := Kit.dialog(self,"LICENÇAS",920)
	var scroll := RichTextLabel.new()
	scroll.custom_minimum_size = Vector2(844,380)
	scroll.add_theme_font_size_override("normal_font_size",18)
	scroll.text = Engine.get_license_text() + "\n\n" + FileAccess.get_file_as_string("res://assets/ui/BarlowLicense.txt")
	for component: String in Engine.get_license_info():
		scroll.text += "\n\n" + component + "\n" + Engine.get_license_info()[component]
	panel.add_child(scroll)
	Kit.button(panel,"Créditos",send("credits"),true,"back")

func settings(prefs: Prefs) -> void:
	var panel := Kit.dialog(self,"DEFINIÇÕES",755)
	var keys := {"master":"Volume geral","effects":"Efeitos sonoros","sensitivity":"Sensibilidade"}
	for key: String in keys:
		var bar := Kit.row(panel)
		Kit.label(bar,keys[key],23).custom_minimum_size.x = 205
		var slider := HSlider.new()
		slider.min_value = 0.2 if key == "sensitivity" else 0
		slider.max_value = 2 if key == "sensitivity" else 1
		slider.step = 0.05
		slider.value = prefs.values[key]
		slider.custom_minimum_size.y = 56
		slider.add_theme_stylebox_override("slider",Kit.box(Color("344052"),6,Color.TRANSPARENT,0,6))
		slider.add_theme_stylebox_override("grabber_area",Kit.box(Kit.ACCENT,6,Color.TRANSPARENT,0,6))
		slider.add_theme_stylebox_override("grabber_area_highlight",Kit.box(Color("ff9245"),6,Color.TRANSPARENT,0,6))
		var grip := GradientTexture2D.new()
		grip.width = 24
		grip.height = 36
		grip.gradient = Gradient.new()
		grip.gradient.colors = PackedColorArray([Kit.LIGHT,Kit.LIGHT])
		for state in ["grabber","grabber_highlight"]:
			slider.add_theme_icon_override(state,grip)
		bar.add_child(slider)
		Kit.grow(slider)
		var percentage := Kit.label(bar,"%d%%" % roundi(slider.value * 100),22,Kit.MUTED)
		percentage.custom_minimum_size.x = 70
		slider.value_changed.connect(func(value: float) -> void:
			prefs.values[key] = value
			percentage.text = "%d%%" % roundi(value * 100)
			adjusted.emit())
	for key: String in ["fullscreen","vsync"]:
		if key == "fullscreen" and OS.has_feature("mobile"):
			continue
		var bar := Kit.row(panel)
		Kit.label(bar,"Ecrã inteiro" if key == "fullscreen" else "Sincronização vertical",23)
		Kit.space(bar)
		var toggle := Kit.button(bar,"Sim" if prefs.values[key] else "Não",Callable(),false,"",144,54)
		toggle.pressed.connect(func() -> void:
			prefs.values[key] = not prefs.values[key]
			toggle.text = "Sim" if prefs.values[key] else "Não"
			adjusted.emit())
	Kit.button(panel,"Guardar definições",send("apply"),true,"check")
