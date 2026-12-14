extends SceneTree
## After importing the project, run godot --audio-driver Dummy -s tools/render_fleet.gd
## with a graphical display. All renders use the vehicles, registrations and paint
## from the playable appointments.

const Bay := preload("res://src/application/bay.gd")
const Fleet := preload("res://src/vehicles/fleet.gd")
const Game := preload("res://src/domain/game.gd")
const Parts := preload("res://src/workshop/geometry.gd")
const OUTPUT := "res://assets/ui/fleet/"
const SIZE := Vector2i(760, 310)

var studio := SubViewport.new()
var camera := Camera3D.new()


func _initialize() -> void:
	_render_fleet.call_deferred()


func _light(direction: Vector3, color: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	studio.add_child(light)
	light.look_at(-direction)
	light.light_color = color
	light.light_energy = energy


func _prepare_studio() -> void:
	studio.size = SIZE * 2
	studio.transparent_bg = true
	studio.own_world_3d = true
	studio.msaa_3d = Viewport.MSAA_2X
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(studio)
	studio.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("cddceb")
	camera.environment.ambient_light_energy = 0.65
	_light(Vector3(0.65, 1.15, -1.0), Color("fff3dc"), 1.35)
	_light(Vector3(-0.2, 0.4, 1.0), Color("caddff"), 1.2)


func _contact_shadows(model: Node3D, kind: String, bounds: Vector3) -> void:
	var floor_shade := Parts.new()
	model.add_child(floor_shade)
	floor_shade.begin(false)
	floor_shade.shadow(0, 0, bounds.x * 1.4, bounds.z * 1.18, 0.69, 0.0)
	for hub: Vector3 in Fleet.hubs(kind):
		floor_shade.shadow(hub.x, hub.z, hub.y * 1.75, hub.y * 2.0, 0.95, 0.001)
	floor_shade.bake()


func _capture(job: Dictionary, paint: Color) -> Error:
	var model := Fleet.create(job.kind, paint, job.plate)
	studio.add_child(model)
	var bounds: Vector3 = Bay.BOUNDS[job.kind]
	_contact_shadows(model, job.kind, bounds)
	var center := Vector3.UP * bounds.y * 0.5
	var view := Vector3(1.0, 0.29, -0.75)
	if job.job == "headlights":
		view = Vector3(0.77, 0.26, -1.0)
	camera.position = center + view * 12
	camera.look_at(center)
	camera.size = bounds.y * 2.2
	await process_frame
	await RenderingServer.frame_post_draw
	# Measure the visible silhouette, including mirrors and the contact shadows.
	var silhouette := studio.get_texture().get_image().get_used_rect()
	if not silhouette.has_area():
		push_error("No image rendered for " + job.job)
		return ERR_CANT_CREATE
	var offset := Vector2(silhouette.get_center() - studio.size / 2)
	camera.position += camera.basis * Vector3(offset.x, -offset.y, 0) * camera.size / studio.size.y
	var coverage := Vector2(silhouette.size) / Vector2(studio.size)
	camera.size *= maxf(coverage.x, coverage.y) / 0.965
	await process_frame
	await RenderingServer.frame_post_draw
	var image := studio.get_texture().get_image()
	model.free()
	image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	print(job.job, "   ", image.get_used_rect())
	return image.save_png(OUTPUT + job.job + ".png")


func _render_fleet() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Use a graphical display to render the vehicle cards.")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(OUTPUT) != OK:
		push_error("Cannot create " + OUTPUT)
		quit(1)
		return
	_prepare_studio()
	var game := Game.new()
	game.start_shift()
	var jobs := game.jobs()
	for index in jobs.size():
		if await _capture(jobs[index], Bay.PAINT[index]) != OK:
			quit(1)
			return
	quit()
