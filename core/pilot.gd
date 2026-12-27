extends RefCounted
## Skill pilot. Reads geometry and warnings and returns movement and action input.
var tour := []
var key := false
var evasive := true
var dodges := 0
var _explore := false

func setup(map, explore := false) -> void:
	tour.clear()
	key = false
	dodges = 0
	_explore = explore
	if explore:
		# Visit all rooms before the arena. Boss is always the last room.
		var visited := {}
		_visit(map, 0, visited)
		tour.erase(0)
	tour.append(map.rooms.size() - 1)

func _visit(map, index: int, visited: Dictionary) -> void:
	if index in visited or index == map.rooms.size() - 1:
		return
	visited[index] = true
	tour.append(index)
	for edge in map.links:
		if edge.x == index:
			_visit(map, edge.y, visited)
		elif edge.y == index:
			_visit(map, edge.x, visited)

func command(sim) -> Dictionary:
	var p: Dictionary = sim.player
	var pos: Vector2 = p.pos
	var map = sim.map
	var target := {}
	var nearest := 300.0
	for m in sim.enemies:
		var d := pos.distance_to(m.pos)
		if m.boss and not sim.in_boss:
			continue
		if d < nearest and absf(pos.y - m.pos.y) < 175.0 and map.clear(pos,m.pos):
			nearest = d
			target = m

	var dest: Vector2 = map.boss_room.get_center()
	if sim.boss.hp <= 0.0:
		if pos.distance_to(sim.boss.pos) < 12.0:
			key = true
		dest = map.exit if key else sim.boss.pos
	elif not tour.is_empty():
		dest = map.rooms[tour.front()].get_center()
		if pos.distance_to(dest) < 29.0 and tour.size() > 1:
			tour.pop_front()
		if _explore and target.is_empty():
			for m in sim.enemies:
				if not m.boss and map.rooms[tour.front()].has_point(m.pos):
					dest = m.pos
					break

	var direction := Vector2.ZERO
	var aim := Vector2.ZERO
	var dodge := false
	var attack := false
	var charge := false
	var alt := false
	if target.is_empty():
		direction = map.steer(pos, dest)
	else:
		aim = pos.direction_to(target.pos)
		if aim.is_zero_approx():
			aim = p.aim
		var melee: bool = p.kind in ["knight","berserker","tempest"]
		var ideal := 39.0 if melee else 133.0
		if nearest > ideal:
			direction = map.steer(pos, target.pos)
		elif not melee and nearest < 70.0:
			direction = -aim
		attack = nearest < (109.0 if melee else 250.0)
		alt = (melee and nearest > 60.0) or (p.kind == "archer" and nearest < 32.0)
		charge = p.cooldown <= 0.0 and p.charge < 1.0 and (nearest < 195 or p.charge > 0.0)
		if sim.in_boss:
			direction = _stay(map.boss_room, pos, direction)
	if evasive:
		var escape := _escape(sim)
		if not escape.is_zero_approx():
			direction = escape
			dodge = p.dodge_cd <= 0.0
			if dodge:
				dodges += 1
	var interact: bool = sim.boss.hp <= 0.0 and (pos.distance_to(sim.boss.pos) < 12.0 or pos.distance_to(map.exit) < 25.0)
	return {"interact":interact, "move":direction, "dodge":dodge, "sprint":evasive, "aim":aim, "attack":attack, "alt":alt, "charge":charge}

func _stay(room: Rect2, pos: Vector2, dir: Vector2) -> Vector2:
	return dir if room.grow(-20.0).has_point(pos + dir * 15.0) else pos.direction_to(room.get_center())

func _escape(sim) -> Vector2:
	var pos: Vector2 = sim.player.pos
	if sim.player.guard > 0.07:
		return Vector2.ZERO
	for w in sim.warnings:
		if w.progress < 0.75:
			continue
		if w.type == "circle":
			if pos.distance_to(w.pos) <= w.radius + 14.0:
				var away: Vector2 = w.pos.direction_to(pos)
				if away.is_zero_approx():
					away = w.dir
				return _free_side(sim, away)
		else:
			# Save the roll for the moving volley rather than its windup.
			if w.speed > 0.0 and sim.in_boss and pos.distance_to(w.pos) > 75:
				continue
			var end: Vector2 = w.pos + w.dir * w.length
			if pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,w.pos,end)) < w.radius + 15:
				return _free_side(sim, w.dir.orthogonal())
	for s in sim.shots:
		if not s.hero and pos.distance_to(s.pos) < 43.0 and s.dir.dot(s.pos.direction_to(pos)) > 0.68:
			# Cut through the wave while invulnerable instead of crossing
			# the neighboring lanes after grace expires.
			if sim.in_boss and sim.player.dodge_cd <= 0.0:
				return _free_side(sim, -s.dir)
			return _free_side(sim, s.dir.orthogonal())
	return Vector2.ZERO

func _free_side(sim, dir: Vector2) -> Vector2:
	var p: Vector2 = sim.player.pos
	for option in [dir, -dir, dir.orthogonal(), -dir.orthogonal()]:
		var goal: Vector2 = p + option * 72.0
		if sim.in_boss and not sim.map.boss_room.grow(-18.0).has_point(goal):
			continue
		if sim.map.clear(p,goal) and sim.map.walkable(goal, 9.0):
			return option
	return dir
