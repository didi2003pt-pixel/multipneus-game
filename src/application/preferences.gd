extends RefCounted

const PATH := "user://settings.cfg"
var values := {"master": 0.8, "effects": 0.9, "sensitivity": 1.0, "fullscreen": false, "vsync": true}

func _init() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		for key: String in values:
			var option: Variant = file.get_value("game",key,values[key])
			if typeof(option) == typeof(values[key]):
				values[key] = option

func write() -> Error:
	var file := ConfigFile.new()
	for key: String in values:
		file.set_value("game", key, values[key])
	return file.save(PATH)

func apply(player: CharacterBody3D, audio: Node) -> void:
	player.sensitivity = values.sensitivity
	audio.set_volume(values.master,values.effects)
	if DisplayServer.get_name() == "headless":
		return
	if not OS.has_feature("mobile"):
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if mode != DisplayServer.window_get_mode():
			DisplayServer.window_set_mode(mode)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)

