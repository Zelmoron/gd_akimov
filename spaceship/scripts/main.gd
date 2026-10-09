extends Node2D

@onready var player = get_node("Player")
@onready var enemies = $enemies
@onready var life_label = $lifeLabel
@onready var enemy_scene = preload("res://scenes/enemy.tscn")

var count := 10

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for i in count:
		var enemy_instance = enemy_scene.instantiate()
		enemy_instance.scale = Vector2(0.7,0.7)
		enemies.add_child(enemy_instance)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	for child in enemies.get_children():
		child.separate(enemies)
		child.cohesion(enemies)
		child.align(enemies)

	life_label.text = "Время жизни: %.1f" % player.life_time
