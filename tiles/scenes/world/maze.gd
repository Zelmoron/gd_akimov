extends Node2D

# Размер лабиринта в комнатах
@export var width: int = 15
@export var height: int = 10
@export var border: int = 20

@onready var water: TileMapLayer = $water
@onready var ground: TileMapLayer = $ground

# Массив родителей для системы непересекающихся множеств (DSU)
var parent: Array[int] = []
var walls: StaticBody2D = null

func _ready() -> void:
	generate_maze()

# Ставим котика снаружи перед входом в лабиринт (слева по центру)
func _place_character(character: CharacterBody2D) -> void:
	var mid_y := (Vector2i(width, height) / 2).y
	var spawn_cell := Vector2i(border - 2, border + mid_y * 2 + 1)
	character.global_position = ground.to_global(ground.map_to_local(spawn_cell))

# Поиск корня множества (DSU)
func find_root(x: int) -> int:
	while parent[x] != x:
		parent[x] = parent[parent[x]]
		x = parent[x]
	return x

# Объединение двух множеств (DSU)
func unite(a: int, b: int) -> void:
	var root_a := find_root(a)
	var root_b := find_root(b)
	if root_a != root_b:
		parent[root_a] = root_b

func generate_maze() -> void:
	water.clear()
	ground.clear()

	# Общий размер лабиринта в тайлах
	var map_w := width * 2 + 1
	var map_h := height * 2 + 1

	# 1. Заливаем фон (пол, по которому ходит персонаж)
	for x in range(map_w + border * 2):
		for y in range(map_h + border * 2):
			water.set_cell(Vector2i(x, y), 0, Vector2i(randi() % 4, 0))

	# 2. Инициализируем DSU: каждая комната сначала в своём множестве
	parent.clear()
	for i in range(width * height):
		parent.append(i)

	# Клетки, где будут проходы (без стен)
	var floor_set: Dictionary = {}

	# Добавляем сами комнаты
	for x in range(width):
		for y in range(height):
			floor_set[Vector2i(border + x * 2 + 1, border + y * 2 + 1)] = true

	# Делаем вход слева и выход справа по центру
	var mid_y := (Vector2i(width, height) / 2).y
	var gate_y := border + mid_y * 2 + 1
	floor_set[Vector2i(border, gate_y)] = true
	floor_set[Vector2i(border + map_w - 1, gate_y)] = true

	# 3. Собираем все стены (рёбра) между соседними комнатами
	var edges: Array = []
	for x in range(width):
		for y in range(height):
			if x + 1 < width:
				edges.append([Vector2i(x, y), Vector2i(x + 1, y)])
			if y + 1 < height:
				edges.append([Vector2i(x, y), Vector2i(x, y + 1)])

	# Перемешиваем рёбра в случайном порядке (алгоритм Крускала)
	edges.shuffle()

	# 4. Проходим по всем рёбрам и убираем стену, если комнаты в разных множествах
	for edge in edges:
		var a: Vector2i = edge[0]
		var b: Vector2i = edge[1]

		var id_a := a.y * width + a.x
		var id_b := b.y * width + b.x

		if find_root(id_a) != find_root(id_b):
			unite(id_a, id_b)
			var wall_x := border + a.x + b.x + 1
			var wall_y := border + a.y + b.y + 1
			floor_set[Vector2i(wall_x, wall_y)] = true

	# 5. Все остальные клетки лабиринта становятся зелёными стенами с коллизией
	if walls:
		walls.queue_free()
	walls = StaticBody2D.new()
	add_child(walls)

	var wall_shape := RectangleShape2D.new()
	wall_shape.size = Vector2(14, 14)

	var wall_cells: Array[Vector2i] = []
	for x in range(border, border + map_w):
		for y in range(border, border + map_h):
			var cell := Vector2i(x, y)
			if not floor_set.has(cell):
				wall_cells.append(cell)
				var col := CollisionShape2D.new()
				col.shape = wall_shape
				col.position = ground.map_to_local(cell)
				walls.add_child(col)

	# 6. Рисуем стены зелёным тайлсетом
	ground.set_cells_terrain_connect(wall_cells, 0, 0)
