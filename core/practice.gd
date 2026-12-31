extends RefCounted
## Arrange a newly generated practice run. Only the debug menu supplies these
## isolated profiles. Once placed, play uses the normal Run and Battle logic.
const Run = preload("res://core/run.gd")
const Map = preload("res://dungeon/map.gd")
const STEP := 1.0 / 60.0

static func prepare(run: Run, kind: String, index: int = 0) -> String:
	if not run.profile.path.is_empty():
		return "play"
	var battle = run.battle
	var map: Map = run.map
	if run.boss_only:
		if kind == "fierce":
			battle.boss.hp = battle.boss.max_hp * 0.5
			run.tick(STEP, {})
		return "play"
	match kind:
		"room":
			if index < 0 or index >= map.rooms.size(): return "play"
			var pos := _room_spawn(run, index)
			# Branch rooms need the gates on their route, regardless of their ID.
			for gate in map.doors:
				if not map.path(map.start, pos).is_empty(): break
				map.unlock(gate.id)
			_place(run, pos)
		"gate":
			if index < 0 or index >= map.doors.size(): return "play"
			for i in index: map.unlock(i)
			run.gate_keys[index] = true
			var gate: Dictionary = map.doors[index]
			var choices: Array[Vector2] = []
			for cell in gate.cells:
				var p: Vector2 = Map.center(cell) + (gate.approach - gate.pos)
				if map.walkable(p, battle.player.radius): choices.append(p)
			_place(run, _safest(run, choices, gate.approach))
		"relic":
			for gate in map.doors: map.unlock(gate.id)
			battle.enemies = [battle.boss]
			_place(run, map.reward_pos)
			run.tick(0.0, {}) # Let Run create the actual full-clear chest.
		"escape", "swarm", "portal", "victory":
			if kind != "portal" and run.level != Run.FLOORS.size(): return "play"
			if kind == "swarm" and (index < 0 or index >= map.rooms.size()): return "play"
			var entry := map.rooms.size()-1
			if kind == "swarm": entry = index
			elif kind != "escape" and run.level == Run.FLOORS.size(): entry = 0
			_after_boss(run, entry)
			if kind in ["escape", "swarm"]: return "play"
			battle.player.pos = run.portal_pos()
			run.tick(0.0, {"interact":true})
			if kind == "portal": return "portal"
			var wins: int = run.profile.wins
			run.tick(0.0, {"proceed":true})
			run.profile.wins = wins
			return "summary"
		"secret":
			if run.level != 1: return "play"
			_place(run, run.secret_door)
			return "secret"
		"defeat":
			battle.hurt_player(battle.player.max_hp + battle.player.armor + 1.0)
			run.tick(STEP, {})
			return "summary"
	return "play"

static func _after_boss(run: Run, entry: int) -> void:
	for gate in run.map.doors: run.map.unlock(gate.id)
	_place(run, _room_spawn(run, run.map.rooms.size() - 1))
	var battle = run.battle
	run.tick(STEP, {}) # Engage the boss before delivering the finishing blow.
	battle.enemies = [battle.boss]
	# Move before settling the hit so the first wave targets the selected
	# room. Allow for the boss regenerating on the tick we leave its arena.
	battle.hurt_mob(battle.boss, battle.boss.max_hp * 2.0, battle.player.pos, 0, 0)
	if entry != run.map.rooms.size()-1:
		_place(run, _room_spawn(run, entry))
	run.tick(STEP, {}) # Starts the same timed rifts as an ordinary final kill.
	# The exit needs the key flag, but practice jumps must never mint currency.
	run.drops.clear()
	run.has_key = true

static func _place(run: Run, pos: Vector2) -> void:
	var map: Map = run.map
	run.battle.player.pos = pos
	# Never drop a second copy of a skipped or prefetched gate key.
	for mob in run.battle.enemies:
		if mob.gate >= 0 and (map.doors[mob.gate].open or mob.gate in run.gate_keys):
			mob.gate = -1
	for point in map.path(map.start, pos):
		var room: int = map.tiles[Map.cell_at(point)]
		if room >= 0:
			run.room = room
			run.visits[room] = true

static func _room_spawn(run: Run, index: int) -> Vector2:
	var map: Map = run.map
	if index == 0: return map.start
	if index == map.rooms.size() - 1: return map.boss_room.get_center() + Vector2(0, 112)
	var bounds := map.rooms[index]
	var first := Map.cell_at(bounds.position)
	var end := Map.cell_at(bounds.end)
	var choices: Array[Vector2] = []
	for y in range(first.y, end.y):
		for x in range(first.x, end.x):
			var tile := Vector2i(x, y)
			if map.tiles.get(tile) == index: choices.append(Map.center(tile))
	return _safest(run, choices, bounds.get_center())

static func _safest(run: Run, choices: Array[Vector2], center: Vector2) -> Vector2:
	# Prefer the middle of a room once there's space to react to the pack.
	var best := center
	var score := -INF
	for p in choices:
		var space := 112.0
		for mob in run.battle.enemies:
			space = minf(space, p.distance_to(mob.pos) - mob.radius)
		for chest in run.chests:
			space = minf(space, p.distance_to(chest.pos))
		var value := space - 0.1 * p.distance_to(center)
		if value > score:
			best = p
			score = value
	return best
