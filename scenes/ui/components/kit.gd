extends RefCounted

const Brand := preload("res://src/config/brand.gd")
const Symbol := preload("res://scenes/ui/components/symbol.gd")
const ACCENT := Brand.ORANGE
const INK := Color("11151b")
const MUTED := Color("adbaca")
const LIGHT := Color("f5f7fb")
const SUCCESS := Color("6fe4b2")
const SURFACE := Color("202934")

static func full(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

static func place(control: Control, anchor: Vector2, offset: Vector2, dimensions: Vector2) -> void:
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.size = dimensions
	control.position = anchor * control.get_parent_control().size + offset

static func box(color: Color, radius: int = 8, line: Color = Color.TRANSPARENT, horizontal: int = 0, vertical: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(1 if line.a > 0 else 0)
	style.border_color = line
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	return style

static func card(parent: Node, color: Color = SURFACE, padding: int = 16, line: Color = Color("ffffff18")) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box(color, 9, line, padding, padding))
	parent.add_child(panel)
	return panel

static func column(parent: Node, gap: int = 12) -> VBoxContainer:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", gap)
	parent.add_child(list)
	return list

static func row(parent: Node, gap: int = 14) -> HBoxContainer:
	var list := HBoxContainer.new()
	list.add_theme_constant_override("separation", gap)
	parent.add_child(list)
	return list

static func grow(item: Control) -> void:
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL

static func space(parent: Node) -> void:
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grow(spacer)
	parent.add_child(spacer)

static func label(parent: Node, value: String, pixels: int = 24, color: Color = LIGHT, font: Font = Brand.BODY) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_color_override("font_color", color)
	item.add_theme_font_size_override("font_size",pixels)
	item.add_theme_font_override("font",font)
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

static func heading(parent: Node, value: String, pixels: int = 48, color: Color = LIGHT) -> Label:
	return label(parent,value,pixels,color,Brand.DISPLAY)

static func symbol(parent: Node, kind: String, color: Color = LIGHT, pixels: int = 26) -> Control:
	var glyph := Symbol.new(kind,color,pixels)
	parent.add_child(glyph)
	return glyph

static func button(parent: Node, value: String, action: Callable, primary: bool = false, glyph: String = "", width: int = 0, height: int = 62) -> Button:
	var btn := Button.new()
	btn.text = value
	btn.custom_minimum_size = Vector2(width,height)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", box(ACCENT if primary else Color("222c38ef"), 8, Color("ffffff20"), 18))
	btn.add_theme_stylebox_override("hover", box(Color("ff853c") if primary else Color("334252"), 8, Color("ffffff40"), 18))
	btn.add_theme_stylebox_override("pressed",box(Color("f05a12") if primary else Color("445568"),8,Color.TRANSPARENT,18))
	btn.add_theme_stylebox_override("disabled",box(Color("1d252e90"),8,Color("ffffff13"),18))
	for state in ["font_color","font_hover_color","font_pressed_color"]:
		btn.add_theme_color_override(state,INK if primary else LIGHT)
	btn.add_theme_color_override("font_disabled_color",Color("8995a2"))
	parent.add_child(btn)
	if glyph != "":
		var icon := symbol(btn,glyph,INK if primary else LIGHT)
		place(icon,Vector2(0,0.5),Vector2(19,-14),Vector2(28,28))
		if value != "":
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			for style in ["normal","hover","pressed","disabled"]:
				btn.get_theme_stylebox(style).content_margin_left = 62
	if action.is_valid():
		btn.pressed.connect(action)
	return btn

static func backdrop(parent: Control, color: Color = Color("070c13b0")) -> ColorRect:
	var shade := ColorRect.new()
	shade.color = color
	parent.add_child(shade)
	full(shade)
	return shade

static func line(parent: Node) -> void:
	var rule := ColorRect.new()
	rule.custom_minimum_size.y = 1
	rule.color = Color("ffffff24")
	parent.add_child(rule)

static func dialog(parent: Control, title: String, width: int = 850) -> VBoxContainer:
	var shade := backdrop(parent)
	var center := CenterContainer.new()
	shade.add_child(center)
	full(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	panel.custom_minimum_size.x = width
	var list := column(panel,16)
	heading(list,title,46)
	line(list)
	return list

static func stat(parent: Node, title: String, value: String, color: Color = LIGHT) -> void:
	var strip := row(parent)
	label(strip, title, 23, MUTED)
	space(strip)
	label(strip, value, 25, color, Brand.BOLD)

static func replacement(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

