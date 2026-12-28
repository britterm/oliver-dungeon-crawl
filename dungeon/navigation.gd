## Geometry and collision share the same sparse walkable grid.
extends RefCounted

const Settings := preload("res://dungeon/settings.gd")
const TILE := Settings.TILE
const HALF := Vector2.ONE * TILE * 0.5
const BLOCK := TILE * 0.45
const BODY := 12.0

var tiles := {} # Vector2i → room ID, or -1 for a corridor
var _nav := AStarGrid2D.new()
var _cached := {}
var _locked := {} # Overlay shared by collision, sight, projectiles and A*.

func _rebuild(region: Rect2i) -> void:
	_cached.clear()
	_nav.region = region
	_nav.cell_size = Vector2.ONE * TILE
	_nav.offset = HALF
	_nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_nav.update()
	_nav.fill_solid_region(region, true)
	for cell in tiles:
		if not _locked.has(cell):
			_nav.set_point_solid(cell, false)

func passable(cell: Vector2i) -> bool:
	return tiles.has(cell) and not _locked.has(cell)

static func cell_at(pos: Vector2) -> Vector2i:
	return Vector2i((pos / TILE).floor())

static func center(cell: Vector2i) -> Vector2:
	return Vector2(cell * TILE) + HALF

func walkable(pos: Vector2, radius: float = 0.0) -> bool:
	if radius <= 0.0:
		return passable(cell_at(pos))
	var a := cell_at(pos - Vector2.ONE * radius)
	var b := cell_at(pos + Vector2.ONE * radius)
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if not passable(Vector2i(x, y)):
				return false
	return true

func slide(pos: Vector2, motion: Vector2, radius: float) -> Vector2:
	# Split even dashes into short swept steps to avoid tunneling. Clamp
	# the blocked axis to the wall and keep the other axis free.
	var count := maxi(1, ceili(maxf(absf(motion.x), absf(motion.y)) / BLOCK))
	var step := motion / count
	for i in count:
		for axis in 2:
			if step[axis] == 0.0:
				continue
			var goal := pos
			goal[axis] += step[axis]
			if walkable(goal, radius):
				pos = goal
				continue
			var sign_dir := signf(step[axis])
			var boundary := (goal[axis] + radius * sign_dir) / TILE
			boundary = floorf(boundary) if sign_dir > 0 else ceilf(boundary)
			goal[axis] = boundary * TILE - (radius + 0.01) * sign_dir
			if (goal[axis] - pos[axis]) * sign_dir > 0.0 and walkable(goal, radius):
				pos = goal
	return pos

func clear(a: Vector2, b: Vector2) -> bool:
	# Grid traversal visits every crossed cell, including thin corner hits.
	var origin := cell_at(a)
	var target := cell_at(b)
	if not passable(origin) or not passable(target):
		return false
	var delta := b - a
	var step := Vector2i(delta.sign())
	var t := Vector2(INF, INF)
	var span := Vector2(INF, INF)
	for axis in 2:
		if step[axis] != 0 and origin[axis] != target[axis]:
			var boundary := (origin[axis] + maxi(0, step[axis])) * TILE
			t[axis] = (boundary - a[axis]) / delta[axis]
			span[axis] = TILE / absf(delta[axis])
	while origin != target:
		var i := 0 if t.x <= t.y else 1
		if t.x == t.y and not passable(origin + Vector2i(0, step.y)):
			return false
		origin[i] += step[i]
		if not passable(origin):
			return false
		if origin[i] == target[i]:
			t[i] = INF
		else:
			t[i] += span[i]
	return true

func path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var from := cell_at(a)
	var to := cell_at(b)
	if not passable(from) or not passable(to):
		return PackedVector2Array()
	var key := Vector4i(from.x, from.y, to.x, to.y)
	if not _cached.has(key):
		if _cached.size() >= 384:
			_cached.clear()
		_cached[key] = _nav.get_point_path(from, to)
	return _cached[key]

func _body_clear(a: Vector2, b: Vector2) -> bool:
	# The two outer corners of a swept square bound its occupied strip.
	var offset := Vector2(-(b.y - a.y), b.x - a.x).sign() * BODY
	return clear(a + offset, b + offset) and clear(a - offset, b - offset)

func steer(a: Vector2, b: Vector2) -> Vector2:
	if _body_clear(a, b):
		return a.direction_to(b)
	var points := path(a, b)
	# Look ahead just far enough for smooth bends and door navigation.
	for i in range(mini(4, points.size() - 1), 0, -1):
		if _body_clear(a, points[i]):
			return a.direction_to(points[i])
	if points.size() == 1:
		return a.direction_to(b)
	return a.direction_to(center(cell_at(a)))
