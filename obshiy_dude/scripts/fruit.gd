extends Area2D

signal collected

const FPS = 20.0

@onready var sprite: Sprite2D = $Sprite2D

var time: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	time += delta
	sprite.frame = int(time * FPS) % sprite.hframes

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		collected.emit()
		queue_free()
