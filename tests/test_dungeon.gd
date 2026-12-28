extends SceneTree

const Map := preload("res://dungeon/map.gd")
const CARDINALS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var m := Map.new()
var failures := 0
var current := "Geometry"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := maxi(1, int(args[0])) if not args.is_empty() else 128
	_geometry()
	for level in range(1, 6):
		var fingerprints := {}
		var counts := {}
		var carriers := {}
		var total_distance := 0
		var total_mobs := 0
		for n in seeds:
			current = "Floor %d, seed %d" % [level, n]
			var hard := n % 2 == 0
			m.generate(n, level, hard)
			var before := _fingerprint()
			_expect(not fingerprints.has(before), "Repeated layout")
			fingerprints[before] = true
			_check_halos(hard, counts)
			_locks(carriers)
			_audit(level)
			total_distance += m.path(m.start, m.exit).size()
			total_mobs += m.spawns.size()
			if n < 8:
				_steer()
				m.generate(n, level, hard)
				_expect(before == _fingerprint())
				var baseline := hash([m.rooms, m.links, m.doors, m.chests])
				var spawns := m.spawns.duplicate(true)
				m.generate(n, level, not hard)
				_expect(baseline == hash([m.rooms, m.links, m.doors, m.chests]))
				for i in spawns.size():
					spawns[i].halos = m.spawns[i].halos
					_expect(spawns[i] == m.spawns[i], "Difficulty rerolled a pack")
		if seeds >= 16:
			_expect(counts.has(1) and counts.has(2) and counts.has(3), "Missing hard halo combinations")
			_expect(carriers.size() >= 8, "Not enough variation in boss key holders")
		print("Floor %d: %d distinct seeds, mean %d tiles to exit, %d enemies incl. boss" %
			[level, seeds, total_distance / seeds, total_mobs / seeds])
	print("Dungeon checks passed." if failures == 0 else "%d failures" % failures)
	quit(1 if failures else 0)

func _fingerprint() -> int:
	return hash([m.rooms, m.links, m.chests, m.doors, m.reward_pos, m.spawns, m.tiles])

func _check_halos(hard: bool, counts: Dictionary) -> void:
	for entry in m.spawns:
		var halos: Array = entry.halos
		if entry.halo.is_empty():
			_expect(halos.is_empty())
			continue
		_expect(halos[0] == entry.halo and halos.size() <= (3 if hard else 1))
		for h in halos:
			_expect(h in Map.Settings.HALOS and halos.count(h) == 1)
		if hard:
			counts[halos.size()] = true

func _locks(carriers: Dictionary) -> void:
	_expect(m.doors.size() == 3)
	var keys := {}
	for i in m.spawns.size():
		var spawn := m.spawns[i]
		if spawn.gate != -1:
			_expect(spawn.gate in [0, 1, 2] and not keys.has(spawn.gate) and i != m.spawns.size() - 1)
			keys[spawn.gate] = spawn.pos
			if spawn.gate == 2:
				carriers[i] = true
		_expect(m.walkable(spawn.pos, 12), "Enemy caught in a lock")
	_expect(keys.size() == 3)
	_expect(m.walkable(m.reward_pos, 12) and not m.boss_room.has_point(m.reward_pos))
	_expect(m.reward_pos.distance_to(m.doors[-1].pos) == 2 * Map.TILE)
	_expect(m.path(m.start, m.exit).is_empty(), "Arena reachable before unlocking doors")
	for i in m.doors.size():
		var door := m.doors[i]
		_expect(door.id == i and not door.open and door.cells.size() == 3)
		var step: Vector2 = door.pos - door.approach
		_expect(absf(step[door.axis]) == Map.TILE and step[1 - door.axis] == 0)
		_expect(not m.path(m.start, keys[i]).is_empty(), "Key inaccessible")
		_expect(not m.path(keys[i], door.approach).is_empty(), "Gate inaccessible")
		var goal: Vector2 = keys[i + 1] if i < 2 else m.exit
		_expect(m.path(m.start, goal).is_empty(), "Bypass around gate %d" % i)
		if i == 2:
			_expect(not m.path(m.start, m.reward_pos).is_empty() and m.clear(m.reward_pos, door.approach))
		for cell in door.cells:
			var pos := Map.center(cell)
			_expect(m.tiles[cell] == -1 and not m.walkable(pos))
			_expect(not m.clear(pos - step, pos + step) and not m.clear(pos + step, pos - step))
			for direction in [step, -step]:
				var dash := m.slide(pos - direction, direction * 5.0, 9)
				_expect(dash.distance_to(pos - direction) < Map.TILE and m.walkable(dash, 9))
		m.unlock(i)
		_expect(door.open and m.clear(door.approach, door.pos + step))
		_expect(not m.path(m.start, goal).is_empty(), "Locked path cached after unlock")
		for cell in door.cells:
			_expect(m.walkable(Map.center(cell), 12))

func _audit(level: int) -> void:
	var config: Dictionary = Map.Settings.FLOORS[level - 1]
	_expect(m.rooms.size() == config.rooms and m.chests.size() == config.chests)
	_audit_graph(config.route)
	_expect(m.boss_room == m.rooms[-1])
	_expect(m.boss_room.has_point(m.exit) and m.rooms[0].has_point(m.start))
	_expect(m.spawns[-1].kind == config.boss and m.boss_room.has_point(m.spawns[-1].pos))
	for i in m.rooms.size():
		for j in i:
			_expect(not m.rooms[i].grow(Map.TILE).intersects(m.rooms[j]))
	var frontier := [Map.cell_at(m.start)]
	var seen := {frontier[0]: true}
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		for step in CARDINALS:
			var p: Vector2i = cell + step
			if not seen.has(p) and m.tiles.has(p):
				frontier.append(p)
				seen[p] = true
	_expect(seen.size() == m.tiles.size(), "Disconnected floor")
	var occupied := {}
	var halos := {}
	var guards := 0
	for entry in m.spawns:
		var is_boss: bool = entry.kind == config.boss
		_expect(is_boss == m.boss_room.has_point(entry.pos))
		_expect(is_boss or entry.kind in config.mobs)
		_expect(entry.halo.is_empty() or entry.halo in Map.Settings.HALOS)
		halos[entry.halo] = true
		_expect(m.walkable(entry.pos, 17 if is_boss else 12))
		if m.tiles.get(Map.cell_at(entry.pos)) == -1:
			guards += 1
			_expect(entry.halo.is_empty())
		_check_space(occupied, entry.pos)
	_expect(guards >= config.route - 3)
	for halo in Map.Settings.HALOS:
		_expect(halos.has(halo))
	for chest in m.chests:
		_expect(m.walkable(chest, 12))
		_check_space(occupied, chest)
	_check_space(occupied, m.start)
	_check_space(occupied, m.exit)
	_check_space(occupied, m.reward_pos)
	_expect(m.walkable(m.start, 9) and m.walkable(m.exit, 9))
	var path := m.path(m.start, m.exit)
	_expect(not path.is_empty() and path[0] == m.start and path[-1] == m.exit)
	for i in range(1, path.size()):
		_expect(m.clear(path[i - 1], path[i]))
		_expect(m.slide(path[i - 1], path[i] - path[i - 1], 12).is_equal_approx(path[i]))
	_expect(not m.clear(m.start, m.exit))
	# Even a single very long step stops at the first wall.
	var stopped := m.slide(m.start, Vector2.LEFT * 10000.0, 9)
	_expect(m.walkable(stopped, 9) and not m.walkable(stopped + Vector2.LEFT, 9))

func _audit_graph(length: int) -> void:
	var neighbors := []
	for i in m.rooms.size():
		neighbors.append([])
	for edge in m.links:
		_expect(edge.x != edge.y and edge.y not in neighbors[edge.x])
		neighbors[edge.x].append(edge.y)
		neighbors[edge.y].append(edge.x)
	var frontier := [0]
	var count := {0: 1}
	while not frontier.is_empty():
		var room: int = frontier.pop_front()
		for linked in neighbors[room]:
			if not count.has(linked):
				count[linked] = count[room] + 1
				frontier.append(linked)
	_expect(count.size() == m.rooms.size())
	_expect(count.get(m.rooms.size() - 1) == length, "Shortcut to the boss")
	_expect(neighbors[-1].size() == 1, "Boss needs one retreat path")

func _geometry() -> void:
	# No shooting through a diagonal crack. A dash along the wall keeps
	# its glancing component even with an obstacle in the other direction.
	m.tiles = {Vector2i.ZERO: 0, Vector2i.ONE: 0}
	var a := Map.center(Vector2i.ZERO)
	var b := Map.center(Vector2i.ONE)
	_expect(not m.clear(a, b) and not m.clear(b, a))
	m.tiles[Vector2i.RIGHT] = 0
	_expect(not m.clear(a, b) and not m.clear(b, a))
	m.tiles[Vector2i.DOWN] = 0
	_expect(m.clear(a, b) and m.clear(b, a))
	_expect(not m.walkable(Vector2(58, 32), 9))
	var along := m.slide(a, Vector2(105, 28), 9)
	_expect(m.walkable(along, 9) and is_equal_approx(along.y, 44.0))
	_expect(not m.walkable(along + Vector2.RIGHT, 9))

func _check_space(occupied: Dictionary, pos: Vector2) -> void:
	var p := Map.cell_at(pos)
	for y in range(-1, 2):
		for x in range(-1, 2):
			_expect(not occupied.has(p + Vector2i(x, y)))
	occupied[p] = true

func _steer() -> void:
	var pos := m.start
	for i in 8000:
		if pos.distance_to(m.exit) <= 6:
			return
		var next := m.slide(pos, m.steer(pos, m.exit) * 4, 12)
		_expect(pos != next and m.walkable(next, 12), "Navigation stalled at %s" % pos)
		if pos == next:
			return
		pos = next
	_expect(false, "Could not reach arena")

func _expect(passed: bool, explanation := "Dungeon invariant failed") -> void:
	if not passed:
		failures += 1
		push_error("%s • %s" % [current, explanation])
