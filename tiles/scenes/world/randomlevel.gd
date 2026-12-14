extends Node2D

enum RandomType{Random, Perlin}

const TREES = [
	{Vector2i(0, 0): Vector2i(0, 0), Vector2i(0, 1): Vector2i(0, 1)},
	{Vector2i(0, 0): Vector2i(1, 0), Vector2i(1, 0): Vector2i(2, 0), Vector2i(0, 1): Vector2i(1, 1), Vector2i(1, 1): Vector2i(2, 1)},
	{Vector2i(0, 0): Vector2i(3, 0), Vector2i(1, 0): Vector2i(4, 0), Vector2i(0, 1): Vector2i(3, 1), Vector2i(1, 1): Vector2i(4, 1)},
]

const BUSHES = [
	{Vector2i(0, 0): Vector2i(0, 3)},
	{Vector2i(0, 0): Vector2i(1, 3)},
	{Vector2i(0, 0): Vector2i(0, 4), Vector2i(1, 0): Vector2i(1, 4)},
]

const DECOR = [
	{Vector2i(0, 0): Vector2i(5, 0)},
	{Vector2i(0, 0): Vector2i(6, 0)},
	{Vector2i(0, 0): Vector2i(7, 0)},
	{Vector2i(0, 0): Vector2i(8, 0)},
	{Vector2i(0, 0): Vector2i(5, 1)},
	{Vector2i(0, 0): Vector2i(6, 1)},
	{Vector2i(0, 0): Vector2i(7, 1)},
	{Vector2i(0, 0): Vector2i(8, 1)},
	{Vector2i(0, 0): Vector2i(3, 2)},
	{Vector2i(0, 0): Vector2i(4, 2)},
	{Vector2i(0, 0): Vector2i(6, 2)},
	{Vector2i(0, 0): Vector2i(7, 2)},
	{Vector2i(0, 0): Vector2i(5, 3)},
	{Vector2i(0, 0): Vector2i(6, 3)},
	{Vector2i(0, 0): Vector2i(7, 3)},
	{Vector2i(0, 0): Vector2i(5, 4)},
	{Vector2i(0, 0): Vector2i(6, 4)},
	{Vector2i(0, 0): Vector2i(8, 2), Vector2i(0, 1): Vector2i(8, 3)},
]

const WATER_TILES = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
const NEIGHBORS = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(-1, 0), Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]

@export var size: Vector2i = Vector2i(60, 40)
@export var random_type: RandomType = RandomType.Perlin
@export var creature: PackedScene = null
@export var ncreatures: int = 1
@export var rng_seed: int = 0
@export var border: int = 2
@export var noise_frequency: float = 0.05
@export var smooth_steps: int = 3
@export var min_lake_size: int = 12
@export_range(0.0, 1.0) var water_level: float = 0.38
@export_range(0.0, 1.0) var forest_level: float = 0.52
@export_range(0.0, 1.0) var tree_chance: float = 0.7
@export_range(0.0, 1.0) var bush_chance: float = 0.08
@export_range(0.0, 1.0) var decor_chance: float = 0.05

@onready var water: TileMapLayer = $water
@onready var ground: TileMapLayer = $ground
@onready var trees: TileMapLayer = $trees
@onready var creatures: Node2D = $creatures

var level: Dictionary = {}

func _ready() -> void:
	var seed_value := rng_seed if rng_seed != 0 else randi()
	level = generate(seed_value)
	_apply(level, seed_value)

func _place_character(character: CharacterBody2D):
	character.global_position = cell_to_global(level.get("spawn", Vector2i.ZERO))

func cell_to_global(cell: Vector2i) -> Vector2:
	return ground.to_global(ground.map_to_local(cell))

func generate(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var water_noise := _make_noise(seed_value)
	var forest_noise := _make_noise(seed_value + 1)

	var land: Dictionary = {}
	for x in size.x:
		for y in size.y:
			var cell := Vector2i(x, y)
			if _in_border(cell):
				continue
			if _sample(water_noise, cell, rng) >= water_level:
				land[cell] = true
	for i in smooth_steps:
		land = _smooth(land)
	_fill_small_lakes(land)

	var objects: Dictionary = {}
	for x in size.x:
		for y in size.y:
			var cell := Vector2i(x, y)
			if not _is_interior(cell, land) or objects.has(cell):
				continue
			var pattern := _pick_pattern(_sample(forest_noise, cell, rng), rng)
			if pattern.is_empty() or not _fits(pattern, cell, land, objects):
				continue
			for offset in pattern:
				objects[cell + offset] = pattern[offset]

	var spawn := _find_spawn(land, objects)
	return {"land": land, "objects": objects, "spawn": spawn}

func free_cells(data: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in data.land:
		if _is_interior(cell, data.land) and not data.objects.has(cell):
			result.append(cell)
	return result

func _apply(data: Dictionary, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	water.clear()
	ground.clear()
	trees.clear()
	for x in size.x:
		for y in size.y:
			water.set_cell(Vector2i(x, y), 0, WATER_TILES[rng.randi() % WATER_TILES.size()])
	var land_cells: Array[Vector2i] = []
	land_cells.assign(data.land.keys())
	ground.set_cells_terrain_connect(land_cells, 0, 0)
	for cell in data.objects:
		trees.set_cell(cell, 0, data.objects[cell])
	_spawn_creatures(data, rng)

func _spawn_creatures(data: Dictionary, rng: RandomNumberGenerator) -> void:
	if creature == null:
		return
	var cells := free_cells(data)
	cells.erase(data.spawn)
	for i in mini(ncreatures, cells.size()):
		var index := rng.randi() % cells.size()
		var node := creature.instantiate()
		creatures.add_child(node)
		node.global_position = cell_to_global(cells[index])
		cells.remove_at(index)

func _smooth(land: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for x in size.x:
		for y in size.y:
			var cell := Vector2i(x, y)
			if _in_border(cell):
				continue
			var count := 0
			for offset in NEIGHBORS:
				if land.has(cell + offset):
					count += 1
			if count >= 5 or (count == 4 and land.has(cell)):
				result[cell] = true
	return result

func _fill_small_lakes(land: Dictionary) -> void:
	var visited: Dictionary = {}
	for x in range(border, size.x - border):
		for y in range(border, size.y - border):
			var start := Vector2i(x, y)
			if land.has(start) or visited.has(start):
				continue
			var region: Array[Vector2i] = [start]
			var touches_border := false
			visited[start] = true
			var i := 0
			while i < region.size():
				var cell := region[i]
				i += 1
				for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var next: Vector2i = cell + offset
					if _in_border(next):
						touches_border = true
						continue
					if land.has(next) or visited.has(next):
						continue
					visited[next] = true
					region.append(next)
			if not touches_border and region.size() < min_lake_size:
				for cell in region:
					land[cell] = true

func _make_noise(seed_value: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = noise_frequency
	return noise

func _sample(noise: FastNoiseLite, cell: Vector2i, rng: RandomNumberGenerator) -> float:
	if random_type == RandomType.Random:
		return rng.randf()
	return clampf((noise.get_noise_2dv(cell) + 1.0) * 0.5, 0.0, 1.0)

func _pick_pattern(forest: float, rng: RandomNumberGenerator) -> Dictionary:
	var roll := rng.randf()
	if forest >= forest_level:
		var density := clampf(inverse_lerp(forest_level, forest_level + 0.15, forest), 0.0, 1.0)
		var trees_roll := tree_chance * (0.3 + 0.7 * density)
		if roll < trees_roll:
			return TREES[rng.randi() % TREES.size()]
		if roll < trees_roll + bush_chance:
			return BUSHES[rng.randi() % BUSHES.size()]
	elif roll < decor_chance:
		return DECOR[rng.randi() % DECOR.size()]
	return {}

func _fits(pattern: Dictionary, anchor: Vector2i, land: Dictionary, objects: Dictionary) -> bool:
	for offset in pattern:
		var cell: Vector2i = anchor + offset
		if objects.has(cell) or not _is_interior(cell, land):
			return false
	return true

func _is_interior(cell: Vector2i, land: Dictionary) -> bool:
	if not land.has(cell):
		return false
	for offset in NEIGHBORS:
		if not land.has(cell + offset):
			return false
	return true

func _in_border(cell: Vector2i) -> bool:
	return cell.x < border or cell.y < border or cell.x >= size.x - border or cell.y >= size.y - border

func _find_spawn(land: Dictionary, objects: Dictionary) -> Vector2i:
	var center := size / 2
	var best := center
	var best_distance := INF
	for cell in land:
		if objects.has(cell) or not _is_interior(cell, land):
			continue
		var distance := Vector2(cell - center).length_squared()
		if distance < best_distance:
			best_distance = distance
			best = cell
	return best
