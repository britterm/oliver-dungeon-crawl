## Build a long critical path first, then add branches, with optional
## shortcuts through the branches. All links join cardinal neighbors.
extends RefCounted

const DIRECTIONS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const SIZE := Vector2i(5, 4)
const BOARD := Rect2i(Vector2i.ZERO, SIZE)

var cells: Array[Vector2i] = []
var edges: Array[Vector2i] = []
var sections: Array[int] = []
var last: int
var _rng: RandomNumberGenerator

func _init(rng: RandomNumberGenerator, length: int, total: int, gates: Array[int]) -> void:
	assert(length >= 3 and length <= total and total < SIZE.x * SIZE.y)
	_rng = rng
	last = length - 1
	var first := Vector2i(_rng.randi_range(0, SIZE.x - 1), _rng.randi_range(0, SIZE.y - 1))
	assert_path(first)
	var depth := []
	var section := 0
	for i in length:
		depth.append(i)
		if i in gates:
			section += 1
		sections.append(section)
		if i > 0:
			edges.append(Vector2i(i - 1, i))

	# Draw from the current frontier. Unused cells are reachable without
	# going through the boss since removing one vertex never splits BOARD.
	while cells.size() < total:
		var fringe := []
		for i in cells.size():
			if i == last:
				continue
			for step in DIRECTIONS:
				var neighbor: Vector2i = cells[i] + step
				if BOARD.has_point(neighbor) and neighbor not in cells:
					fringe.append([i, neighbor])
		var link: Array = fringe[_rng.randi_range(0, fringe.size() - 1)]
		var origin: int = link[0]
		edges.append(Vector2i(origin, cells.size()))
		depth.append(depth[origin] + 1)
		sections.append(sections[origin])
		cells.append(link[1])

	# A loop can join nearby branches on the same side of a lock.
	# Never create a second way around a gate, even at equal depth.
	for i in range(length, cells.size()):
		for j in i:
			if j != last and absi(depth[i] - depth[j]) <= 1 and cells[i].distance_squared_to(cells[j]) == 1:
				var edge := Vector2i(j, i)
				if sections[i] == sections[j] and edge not in edges and _rng.randf() < 0.85:
					edges.append(edge)
					break

func assert_path(first: Vector2i) -> void:
	# Keep the actual search out of assert() in release builds.
	var found := _extend(first)
	assert(found, "Requested route is longer than the available grid")

func _extend(cell: Vector2i) -> bool:
	cells.append(cell)
	if cells.size() == last + 1:
		return true
	var steps := DIRECTIONS.duplicate()
	while not steps.is_empty():
		var neighbor: Vector2i = cell + steps.pop_at(_rng.randi_range(0, steps.size() - 1))
		if BOARD.has_point(neighbor) and neighbor not in cells and _extend(neighbor):
			return true
	cells.pop_back()
	return false
