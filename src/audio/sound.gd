extends Node

# All sounds are short mono PCM buffers, synthesised once and then reused.
const RATE := 16000
const DURATIONS := {
	"click": 0.075, "confirm": 0.33, "error": 0.24, "payment": 0.65,
	"step": 0.24, "door": 0.71, "impact": 0.4, "clunk": 0.29,
	"air": 0.53, "weight": 0.24, "changer": 3.0, "balancer": 3.0,
	"hydraulic": 3.0, "rollers": 1.35, "tester": 0.61, "rubber": 0.74,
	"room": 2.0, "compressor": 2.3,
}
var _samples: Dictionary = {}
var _random := RandomNumberGenerator.new()
var _effects: Array[AudioStreamPlayer] = []
var _channel: int = 0


func _ready() -> void:
	for bus: String in ["SFX", "Ambient"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, "Master")

	# The dummy driver has no output and leaves active playback queued at exit.
	if AudioServer.get_driver_name() == "Dummy" and Engine.get_write_movie_path().is_empty():
		return

	for i in 8:
		_effects.append(_player("SFX"))
	_random.seed = 7354
	for id: String in DURATIONS:
		_samples[id] = _synthesise(id, DURATIONS[id])

	var room := _player("Ambient")
	room.stream = _samples.room
	room.play()
	var compressor := _player("Ambient")
	compressor.stream = _samples.compressor
	var interval := Timer.new()
	interval.wait_time = 31.0
	interval.timeout.connect(compressor.play.bind(0.0))
	add_child(interval)
	interval.start()


func _player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func set_volume(master: float, effects: float) -> void:
	for bus: String in ["Master", "SFX"]:
		var index := AudioServer.get_bus_index(bus)
		var level := clampf(master if bus == "Master" else effects, 0.0, 1.0)
		AudioServer.set_bus_mute(index, level == 0.0)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(level, 0.0001)))


func play(id: String) -> void:
	if not DURATIONS.has(id):
		push_warning("Unknown sound: " + id)
		return
	if _effects.is_empty():
		return
	var player := _effects[_channel]
	_channel = (_channel + 1) % _effects.size()
	player.stream = _samples[id]
	player.pitch_scale = _random.randf_range(0.91, 1.07) if id in ["step", "clunk", "impact", "weight"] else 1.0
	player.play()


func _synthesise(id: String, duration: float) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	var size := roundi(RATE * duration)
	bytes.resize(2 * size)
	var low := 0.0
	var mid := 0.0
	var phase := 0.0
	for i in size:
		var t := float(i) / RATE
		var noise := _random.randf_range(-1.0, 1.0)
		low += 0.067 * (noise - low)
		mid += 0.39 * (noise - mid)
		var high := noise - mid
		var sample := 0.0
		match id:
			"room":
				# Integer harmonics meet at a zero crossing every two seconds.
				var fade := minf(1.0, 10.0 * minf(t, duration - t))
				sample = 0.011 * sin(TAU * t * 100.0) + 0.005 * sin(TAU * t * 149.5)
				sample += (0.09 * low + 0.009 * mid) * fade
			"compressor":
				phase += TAU * (35.0 + 13.0 * smoothstep(0.0, 0.23, t)) / RATE
				var pulse := 0.5 + 0.5 * sin(phase)
				sample = (0.042 * sin(phase * 2.0) + pulse * (0.18 * low + 0.06 * mid))
				sample *= smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(1.65, 1.78, t))
				sample += 0.048 * high * exp(-8.0 * absf(t - 1.8))
			"impact":
				# Discrete hammer strokes on top of a compressed air whine.
				var blow := fmod(t, 0.048)
				var knock := 0.42 * sin(TAU * 188.0 * blow) + 0.33 * mid + 0.18 * high
				sample = exp(-113.0 * blow) * knock
				sample += 0.095 * high + 0.062 * sin(TAU * t * (1130.0 - 590.0 * t))
				sample *= 1.0 - smoothstep(0.31, duration, t)
			"changer", "balancer":
				var changing := id == "changer"
				var speed := smoothstep(0.0, 0.64, t) * (1.0 - smoothstep(2.16, 3.0, t))
				phase += TAU * (38.0 + speed * (41.0 if changing else 98.0)) / RATE
				var friction := 0.58 + 0.42 * sin(phase * (0.034 if changing else 0.069))
				sample = 0.09 * sin(phase) + 0.034 * sin(phase * 3.02)
				sample += friction * (0.21 * low + 0.095 * mid)
				if changing:
					sample += 0.086 * high * exp(-4.0 * absf(t - 1.0))
					sample += 0.08 * sin(phase * 5.1) * exp(-7.0 * absf(t - 1.65))
				else:
					sample += 0.032 * sin(phase * 6.0)
				sample *= sqrt(speed)
			"hydraulic":
				var load_factor := sin(PI * t / duration)
				phase += TAU * (56.0 - 11.0 * load_factor + 1.6 * low) / RATE
				var valve := exp(-18.0 * absf(t - 0.36)) + exp(-13.0 * absf(t - 2.57))
				sample = 0.066 * sin(phase) + 0.034 * sin(phase * 2.0) + 0.018 * sin(phase * 9.0)
				sample += mid * 0.083 + low * 0.29 + high * valve * 0.22
				sample *= smoothstep(0.0,0.12,t) * (1.0 - smoothstep(2.55,duration,t))
			"rollers":
				var travel := 0.5 - 0.5 * cos(PI * t / duration)
				var bump := exp(-20.0 * fmod(travel * 8.0,1.0))
				sample = (low * 0.38 + mid * 0.05 + bump * (mid * 0.42 + 0.12 * sin(TAU*170*t)))
				sample *= sin(PI * t / duration)
			"rubber":
				sample = (mid * 0.19 + low * 0.27) * absf(sin(PI * 3.0 * t / duration))
			"tester":
				var tick := fmod(t,0.21)
				sample = sin(TAU * t * 1240.0) * 0.072 * exp(-28.0 * tick)
				sample += mid * 0.12 * exp(-42.0 * t)
			"air":
				sample = (0.23 * high + 0.27 * mid) * (1.0 - smoothstep(0.06, duration, t))
			"step":
				sample = low * exp(-17.0 * t) + 0.18 * sin(TAU * t * 95.0) * exp(-34.0 * t)
				sample += (mid * 0.19 + high * 0.048) * exp(-33.0 * absf(t - 0.088))
			"clunk", "weight":
				var pitch := 131.0 if id == "clunk" else 1210.0
				sample = (0.23 * sin(TAU * pitch * t) + 0.11 * sin(TAU * 2.37 * pitch * t)) * exp(-22.0 * t)
				sample += 0.41 * noise * exp(-109.0 * t)
			"door":
				sample = 0.32 * mid * exp(-85.0 * t) + 0.08 * low
				sample += 0.024 * sin(TAU * (385.0 + 148.0 * t) * t) * sin(t * 5.0)
				sample += (0.42 * mid + 0.27 * sin(TAU * 119.0 * t)) * exp(-34.0 * absf(t - 0.5))
			"click":
				sample = (0.15 * sin(TAU * 640.0 * t) + 0.15 * high) * exp(-84.0 * t)
			"error":
				sample = 0.135 * sin(TAU * t * (333.0 - 300.0 * t)) * exp(-9.0 * t)
			"confirm", "payment":
				sample = _bell(t, 659.25) + _bell(t - 0.084, 987.77)
				if id == "payment":
					sample += _bell(t - 0.19, 1318.51) + _bell(t - 0.29, 1661.22)
		if id != "room":
			sample *= minf(1.0, t * 800.0) * minf(1.0, (duration - t) * 60.0)
		bytes.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	if id == "room":
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = size
	return stream


func _bell(t: float, frequency: float) -> float:
	if t < 0.0:
		return 0.0
	return 0.12 * (sin(TAU * frequency * t) + 0.33 * sin(2.01 * TAU * frequency * t)) * exp(-13.0 * t)
