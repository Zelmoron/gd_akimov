extends AnimatableBody2D

var origin: Vector2
var amplitude: Vector2 = Vector2.ZERO
var speed: float = 0.0
var phase: float = 0.0

func setup(start: Vector2, move_amplitude: Vector2, move_speed: float) -> void:
	origin = start
	position = start
	amplitude = move_amplitude
	speed = move_speed
	phase = randf() * TAU

func _physics_process(delta: float) -> void:
	if speed == 0.0:
		return
	phase += delta * speed
	position = origin + amplitude * sin(phase)
