extends Control
## F6 standalone loop using the same tooling, audio and input as the shop.

const Operation := preload("res://src/service/operation.gd")
const Sound := preload("res://src/audio/sound.gd")

var audio := Sound.new()
var job := 0


func _ready() -> void:
	add_child(audio)
	_run_job()


func _run_job() -> void:
	var station := Operation.new()
	add_child(station)
	station.sound.connect(audio.play)
	station.completed.connect(_next.bind(station))
	station.cancelled.connect(get_tree().quit)
	station.start(job, 0)


func _next(station: Control) -> void:
	station.queue_free()
	job = (job + 1) % 5
	_run_job()
