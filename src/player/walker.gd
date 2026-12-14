extends CharacterBody3D

signal stepped
signal reached(station: String)
signal obstructed

const CELL := 0.4
const EYES := 1.6
const RADIUS := 0.28
var camera := Camera3D.new()
var sensitivity := 1.0
var enabled := false
var walk_touch := -1
var look_touch := -1
var stick_origin := Vector2.ZERO
var stick := Vector2.ZERO
var walking_to := ""
var path := PackedVector2Array()
var aim_at := Vector3.ZERO
var route := AStarGrid2D.new()
var stall_time := 0.0
var step_distance := 0.0
var focus_time := 0.0
var capsule := CapsuleShape3D.new()

func _ready() -> void:
	capsule.height = 1.75
	capsule.radius = RADIUS
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = capsule.height / 2.0
	add_child(collider)
	camera.position.y = EYES
	camera.near = 0.045
	camera.far = 90
	camera.fov = 69
	add_child(camera)
	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(50)

func reset_input() -> void:
	walk_touch = -1
	look_touch = -1
	stick = Vector2.ZERO
	stop_route()
	velocity = Vector3.ZERO

func stop_route() -> void:
	walking_to = ""
	path.clear()
	stall_time = 0
	focus_time = 0

func handle_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.42:
				walk_touch = event.index
				stick_origin = event.position
			else:
				look_touch = event.index
		elif event.index == walk_touch:
			stick = Vector2.ZERO
			walk_touch = -1
		elif event.index == look_touch:
			look_touch = -1
	elif event is InputEventScreenDrag:
		if event.index == walk_touch:
			stick = ((event.position - stick_origin) / 78).limit_length()
		elif event.index == look_touch:
			look(event.relative * 0.0042)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			look(event.relative * 0.0026)

func look(amount: Vector2) -> void:
	stop_route()
	rotation.y -= amount.x * sensitivity
	camera.rotation.x = clampf(camera.rotation.x - amount.y * sensitivity, -1.32, 1.23)

func face(point: Vector3, weight: float = 1) -> void:
	var direction := (point - camera.global_position).normalized()
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x,-direction.z), weight)
	camera.rotation.x = lerpf(camera.rotation.x, asin(direction.y), weight)

func in_sight(distance: float) -> Area3D:
	var start := camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(start,start - camera.global_basis.z * distance,2)
	ray.collide_with_areas = true
	ray.collide_with_bodies = false
	return get_world_3d().direct_space_state.intersect_ray(ray).get("collider")

func _grid_cell(point: Vector3) -> Vector2i:
	return Vector2i(roundi(point.x / CELL),roundi(point.z / CELL))

# The workshop is static. Sample walkable space once, with enough room for the shoulders.
func prepare_route() -> void:
	route.region = Rect2i(-23,-14,47,45)
	route.cell_size = Vector2.ONE * CELL
	route.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	route.update()
	var query := PhysicsShapeQueryParameters3D.new()
	var probe := CapsuleShape3D.new()
	probe.radius = RADIUS + 0.09
	probe.height = 1.64
	query.shape = probe
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var space := get_world_3d().direct_space_state
	for x in range(route.region.position.x,route.region.end.x):
		for z in range(route.region.position.y,route.region.end.y):
			query.transform = Transform3D(Basis.IDENTITY, Vector3(x * CELL,0.94,z * CELL))
			route.set_point_solid(Vector2i(x,z), not space.intersect_shape(query,1).is_empty())

func _nearest(cell: Vector2i) -> Vector2i:
	var result := cell
	var best := INF
	for x in range(cell.x-2,cell.x+3):
		for z in range(cell.y-2,cell.y+3):
			var other := Vector2i(x,z)
			if route.is_in_boundsv(other) and not route.is_point_solid(other):
				if other.distance_squared_to(cell) < best:
					best = other.distance_squared_to(cell)
					result = other
	return result

func guide(key: String, destination: Vector3, focus: Vector3) -> void:
	stop_route()
	if route.region.size == Vector2i.ZERO:
		prepare_route()
	var start := _nearest(_grid_cell(position))
	var end := _nearest(_grid_cell(destination))
	if route.is_in_boundsv(start) and route.is_in_boundsv(end):
		path = route.get_point_path(start,end)
	if path.is_empty():
		obstructed.emit()
		return
	walking_to = key
	aim_at = focus

func _auto_move(delta: float) -> Vector2:
	var here := Vector2(position.x,position.z)
	while not path.is_empty() and path[0].distance_to(here) < 0.17:
		path.remove_at(0)
	if path.is_empty():
		face(aim_at, minf(delta * 11,1))
		focus_time += delta
		if focus_time > 0.38:
			face(aim_at)
			var key := walking_to
			stop_route()
			reached.emit(key)
		return Vector2.ZERO
	var ahead := path[mini(3,path.size()-1)]
	var distance := here.distance_to(path[-1])
	face(aim_at if distance < 1.35 else Vector3(ahead.x,1.3,ahead.y), minf(delta * 6,1))
	if get_real_velocity().length() < 0.15:
		stall_time += delta
		if stall_time > 0.65:
			stop_route()
			obstructed.emit()
			return Vector2.ZERO
	else:
		stall_time = 0
	return here.direction_to(path[0]) * minf(3.35,distance * 5)

func _physics_process(delta: float) -> void:
	if not enabled:
		return
	var keys := Vector2(
		int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W)))
	var input := (stick + keys).limit_length()
	var motion := input.rotated(-rotation.y) * (4.6 if Input.is_key_pressed(KEY_SHIFT) else 2.65)
	if input.length_squared() > 0.01:
		stop_route()
	elif walking_to != "":
		motion = _auto_move(delta)
	velocity.x = move_toward(velocity.x,motion.x,delta*19)
	velocity.z = move_toward(velocity.z,motion.y,delta*19)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 20 * delta
	move_and_slide()
	var travelled := get_position_delta()
	step_distance += Vector2(travelled.x,travelled.z).length()
	if step_distance > 0.87:
		stepped.emit()
		step_distance = 0
	if position.y < -2:
		position = Vector3(0,0.03,4)
		reset_input()

