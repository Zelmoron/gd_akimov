extends Node2D

@onready var player = get_node("../Player")

var radius: float = 150
var speed: float = 2
var angle: float = 0


func _process(delta: float) -> void:
	angle += speed * delta
	position = player.position + Vector2(cos(angle), sin(angle)) * radius
	rotation = angle
