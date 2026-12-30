## A deterministic dungeon. Locks, scenery and challenge modifiers use
## separate seeds so changing difficulty does not reroll the floor.
extends "res://dungeon/navigation.gd"

const Route := preload("res://dungeon/route.gd")

var start: Vector2
var exit: Vector2
var boss_room: Rect2
var rooms: Array[Rect2] = []
var links: Array[Vector2i] = []
var spawns: Array[Dictionary] = []
var chests: Array[Vector2] = []
var doors: Array[Dictionary] = []
var reward_pos: Vector2
var _rng := RandomNumberGenerator.new()
var _floor: Dictionary

func generate(seed_value: int, level: int, hard: bool = false) -> void:
	_rng.seed = hash(Vector2i(seed_value, level))
	_floor = Settings.FLOORS[level - 1]
	tiles.clear()
	_locked.clear()
	rooms.clear()
	spawns.clear()
	chests.clear()
	doors.clear()
	var locks := RandomNumberGenerator.new()
	locks.seed = hash([seed_value, level, "locks"])
	var length: int = _floor.route
	var gates: Array[int] = [locks.randi_range(3, 5), locks.randi_range(length - 6, length - 4), length - 1]
	var route := Route.new(_rng, length, _floor.rooms, gates)
	var last: int = _floor.rooms - 1
	# Public room order always has the arena last.
	var arena: Vector2i = route.cells.pop_at(route.last)
	route.cells.append(arena)
	route.sections.remove_at(route.last)
	route.sections.append(3)
	links = route.edges
	for i in links.size():
		for axis in 2:
			var id := links[i][axis]
			if id == route.last:
				links[i][axis] = last
			elif id > route.last:
				links[i][axis] -= 1

	var hubs: Array[Vector2i] = []
	for i in route.cells.size():
		var hub := route.cells[i] * Settings.STRIDE + Settings.STRIDE / 2
		hub += Vector2i(_rng.randi_range(-1, 1), _rng.randi_range(-1, 1))
		hubs.append(hub)
		var size := Vector2i(_pick(Settings.ROOM_WIDTHS), _pick(Settings.ROOM_HEIGHTS))
		if i == 0:
			size = Settings.ENTRY_SIZE
		elif i == last:
			size = Settings.ARENA_SIZE
		_room(i, hub, size, i != 0 and i != last)
	for link in links:
		_passage(hubs[link.x], hubs[link.y])
	# The first edges follow the main route even after renumbering.
	for gate in gates:
		var edge := links[gate - 1]
		_add_door(hubs[edge.x], hubs[edge.y], rooms[edge.y])
	_rebuild(Rect2i(Vector2i.ZERO, Settings.STRIDE * Route.SIZE))
	start = center(hubs[0])
	boss_room = rooms[-1]
	exit = center(hubs[-1] + Vector2i(0, -5))
	_populate(hubs)
	_assign_keys(locks, route.sections)
	_set_halos(hard)

func _add_door(a: Vector2i, b: Vector2i, room: Rect2) -> void:
	# Across all three corridor cells, exactly one tile outside the
	# destination hall. The bend and guards stay on the approach side.
	var axis := 0 if absi(a.x - b.x) > absi(a.y - b.y) else 1
	var step := Vector2i.ZERO
	step[axis] = signi(b[axis] - a[axis])
	var middle := b
	middle[axis] = cell_at(room.position)[axis] - 1 if step[axis] > 0 else cell_at(room.end)[axis]
	var across := Vector2i(-step.y, step.x)
	var cells: Array[Vector2i] = [middle - across, middle, middle + across]
	for cell in cells:
		_locked[cell] = true
	doors.append({"id": doors.size(), "axis": axis, "pos": center(middle), "open": false,
		"approach": center(middle - step), "cells": cells})
	if doors.size() == 3:
		reward_pos = center(middle - step * 2)

func unlock(id: int) -> void:
	if id < 0 or id >= doors.size() or doors[id].open:
		return
	doors[id].open = true
	for cell in doors[id].cells:
		_locked.erase(cell)
		_nav.set_point_solid(cell, false)
	_cached.clear()

func _assign_keys(locks: RandomNumberGenerator, sections: Array[int]) -> void:
	# Every key goes on a living chamber monster between consecutive
	# gates. Selecting only existing spawns also preserves pack balance.
	var candidates := [[], [], []]
	for entry in spawns:
		entry.gate = -1
		var room: int = tiles[cell_at(entry.pos)]
		if room > 0 and room < rooms.size() - 1:
			candidates[sections[room]].append(entry)
	for i in candidates.size():
		var pack: Array = candidates[i]
		pack[locks.randi_range(0, pack.size() - 1)].gate = i

func _set_halos(hard: bool) -> void:
	# Draw without replacement to avoid streaks of exclusively triple halos.
	# Two is the most common count, one and three stay equally frequent.
	var stack_sizes: Array[int] = []
	for entry in spawns:
		var halos: Array[String] = []
		if not entry.halo.is_empty():
			halos.append(entry.halo)
			if hard:
				var pool := Settings.HALOS.duplicate()
				pool.erase(entry.halo)
				if stack_sizes.is_empty():
					stack_sizes.assign([1, 2, 2, 3])
				var total: int = stack_sizes.pop_at(_rng.randi_range(0, stack_sizes.size() - 1))
				for i in range(1, total):
					halos.append(pool.pop_at(_rng.randi_range(0, pool.size() - 1)))
		entry.halos = halos

func _pick(options: Array):
	return options[_rng.randi_range(0, options.size() - 1)]

func _room(id: int, hub: Vector2i, size: Vector2i, irregular: bool) -> void:
	var bounds := Rect2i(hub - size / 2, size)
	rooms.append(Rect2(bounds.position * TILE, size * TILE))
	# Chamfered halls, side niches, quatrefoils and columned galleries.
	# Every obstruction is outside the two crossing entrance lanes.
	var plan := _rng.randi_range(0, 5) if irregular else 0
	var corners := _rng.randi_range(1, 4) if irregular else 0
	var half := size / 2
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var p := Vector2i(x, y)
			var off := (p - hub).abs()
			var rim := half - off
			if rim.x + rim.y < corners:
				continue
			if plan == 1 and off.x >= 3 and off.y >= 3 and rim.x < 3:
				continue
			if plan == 2 and off.x >= 4 and off.y >= 3 and rim.y < 2:
				continue
			if plan == 3 and off.x == 4 and off.y == 3:
				continue
			if plan == 4 and off.x in [3, 4] and off.y == 2:
				continue
			if plan == 5 and off.x == 2 and off.y in [2, 3]:
				continue
			tiles[p] = id

func _passage(a: Vector2i, b: Vector2i) -> void:
	# The bend always lies in the unoccupied gap between adjacent halls.
	var axis := 0 if absi(a.x - b.x) > absi(a.y - b.y) else 1
	var mid_a := a
	var mid_b := b
	mid_a[axis] = (a[axis] + b[axis]) / 2
	mid_b[axis] = mid_a[axis]
	_dig(a, mid_a)
	_dig(mid_a, mid_b)
	_dig(mid_b, b)

func _dig(a: Vector2i, b: Vector2i) -> void:
	for y in range(mini(a.y, b.y) - 1, maxi(a.y, b.y) + 2):
		for x in range(mini(a.x, b.x) - 1, maxi(a.x, b.x) + 2):
			var p := Vector2i(x, y)
			if not tiles.has(p):
				tiles[p] = -1

func _populate(hubs: Array[Vector2i]) -> void:
	# Entry supplies plus bonus chests favoring blind alleys.
	var treasure := []
	var degree := []
	degree.resize(hubs.size())
	degree.fill(0)
	for link in links:
		degree[link.x] += 1
		degree[link.y] += 1
	for i in range(1, hubs.size() - 1):
		treasure.insert(_rng.randi_range(0, treasure.size()), i)
	for i in range(1, hubs.size() - 1):
		if degree[i] == 1:
			treasure.erase(i)
			treasure.push_front(i)
	treasure.resize(_floor.chests - 1)
	chests.append(center(hubs[0] + Vector2i(_pick([-2, 2]), -1)))

	for i in range(1, hubs.size() - 1):
		var spots := _spots(i)
		if i in treasure:
			chests.append(spots.pop_back())
		var count := _rng.randi_range(_floor.pack[0], _floor.pack[1])
		for n in count:
			var roll := _rng.randf()
			var role := 0
			if roll < _floor.heavy_rate:
				role = 2
			elif roll < _floor.heavy_rate + _floor.shooter_rate:
				role = 1
			var halo := ""
			if n == 0 and i <= Settings.HALOS.size():
				halo = Settings.HALOS[i - 1]
			elif _rng.randf() < _floor.halo_rate:
				halo = _pick(Settings.HALOS)
			spawns.append({"pos": spots.pop_back(), "kind": _floor.mobs[role], "halo": halo})
	# Main-route sentinels, keeping the entrance and boss retreat clear.
	for i in range(1, _floor.route - 2):
		var a := hubs[i]
		var b := hubs[i + 1]
		var axis := 0 if absi(a.x - b.x) > absi(a.y - b.y) else 1
		var side := signi(b[axis] - a[axis])
		var midpoint := (b[axis] + a[axis]) / 2
		a[axis] = midpoint - side
		b[axis] = midpoint + side
		spawns.append({"pos": center(a), "kind": _floor.mobs[2], "halo": ""})
		if _floor.shooter_interval > 0 and i % _floor.shooter_interval == 0:
			spawns.append({"pos": center(b), "kind": _floor.mobs[1], "halo": ""})
	spawns.append({"pos": boss_room.get_center(), "kind": _floor.boss, "halo": ""})

func _spots(id: int) -> Array[Vector2]:
	# Sample without replacement on a staggered lattice. Every option is
	# at least two tiles from its neighbors and inset from the room edge.
	var r := rooms[id]
	var spots: Array[Vector2] = []
	var start_cell := cell_at(r.position) + Vector2i.ONE
	var end_cell := cell_at(r.end) - Vector2i.ONE
	for y in range(start_cell.y, end_cell.y, 2):
		var inset := _rng.randi_range(0, 1)
		for x in range(start_cell.x + inset, end_cell.x, 2):
			var p := Vector2i(x, y)
			if tiles.get(p) == id:
				spots.insert(_rng.randi_range(0, spots.size()), center(p))
	return spots
