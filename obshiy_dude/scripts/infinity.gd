extends Node2D

var camera: Camera2D
var player: CharacterBody2D
var hud: Node2D

@onready var platforms = $platforms
@onready var spawn: Marker2D = $Spawn

@export var platform_scene: PackedScene
@export var fruit_scene: PackedScene
@export var offscreen_distance: float = 300.0
@export var min_gap: float = 130.0
@export var max_gap: float = 170.0
@export var max_gap_limit: float = 260.0
@export var min_y: float = 300.0
@export var max_y: float = 500.0
@export var fall_y: float = 720.0
@export var finish_distance: float = 3000.0
@export var max_health: int = 3
@export var seconds_per_level: float = 15.0

var spawned: Array[Node] = []
var right_x: float = 0.0
var fruit_spawned: bool = false
var health: int = max_health
var run_time: float = 0.0
var laps: int = 0

func _ready() -> void:
	health = max_health
	reset_track()

func difficulty() -> float:
	return 1.0 + run_time / seconds_per_level

func _process(delta: float) -> void:
	if not camera or not player:
		return
	run_time += delta

	if player.global_position.y > fall_y:
		take_damage()
		return

	var half_w = get_viewport_rect().size.x / 2
	var left_edge = camera.get_screen_center_position().x - half_w
	var right_edge = camera.get_screen_center_position().x + half_w
	while right_x < right_edge + offscreen_distance:
		right_x += randf_range(min_gap, max_gap) * gap_factor()
		create_platform(right_x)

	for i in range(spawned.size() - 1, -1, -1):
		var platform = spawned[i]
		if platform.origin.x < left_edge - offscreen_distance:
			platform.queue_free()
			spawned.remove_at(i)

	update_hud()

func gap_factor() -> float:
	return min(1.0 + (difficulty() - 1.0) * 0.15, max_gap_limit / max_gap)

func create_platform(x: float, moving: bool = true) -> Node:
	var platform = platform_scene.instantiate()
	platforms.add_child(platform)
	var start = Vector2(x, randf_range(min_y, max_y))
	if not moving:
		start = spawn.position + Vector2(0, 60)
		platform.setup(start, Vector2.ZERO, 0.0)
	else:
		var d = difficulty()
		var amplitude = Vector2(randf_range(0, 20 * d), randf_range(10, 25 * d))
		var speed = min(1.0 + d * 0.4, 5.0)
		platform.setup(start, amplitude.limit_length(120), speed)
	spawned.append(platform)

	if moving and not fruit_spawned and x - spawn.position.x >= finish_distance:
		spawn_fruit(platform)
	return platform

func spawn_fruit(platform: Node) -> void:
	fruit_spawned = true
	var fruit = fruit_scene.instantiate()
	fruit.position = Vector2(0, -40)
	fruit.collected.connect(_on_fruit_collected, CONNECT_DEFERRED)
	platform.add_child(fruit)

func _on_fruit_collected() -> void:
	laps += 1
	reset_track()

func take_damage() -> void:
	health -= 1
	if health <= 0:
		health = max_health
		run_time = 0.0
		laps = 0
	reset_track()

func reset_track() -> void:
	for platform in spawned:
		platform.queue_free()
	spawned.clear()
	fruit_spawned = false
	create_platform(spawn.position.x, false)
	right_x = spawn.position.x
	if player:
		player.global_position = spawn.global_position
		player.velocity = Vector2.ZERO
	update_hud()

func update_hud() -> void:
	if not hud:
		return
	hud.max_health = max_health
	hud.current_health = health
	var distance = 0
	if player:
		distance = int(max(player.global_position.x - spawn.global_position.x, 0) / 10)
	hud.set_info("Сложность: %.1f\nДо фрукта: %d м\nКругов: %d" % [difficulty(), max(int(finish_distance / 10) - distance, 0), laps])
