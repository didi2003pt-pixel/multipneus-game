extends Area3D

signal interacted(station: String)

var id: String
var prompt: String
var reason: String
var approach: Vector3
var focus: Vector3

func _init(key: String, point: Vector3, destination: Vector3, action: String) -> void:
	id = key
	name = id
	position = point
	approach = destination
	focus = point
	prompt = action
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.53
	shape.shape = sphere
	add_child(shape)

func get_prompt() -> String:
	return prompt

func can_interact(context: Array) -> bool:
	return id in context

func interact(context: Array) -> void:
	if can_interact(context):
		interacted.emit(id)

func get_blocked_reason() -> String:
	return reason

