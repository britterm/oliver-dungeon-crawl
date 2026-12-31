extends RefCounted
## Each plan is both a warning and an exact hit shape. Destinations are
## locked at telegraph start, so a well-timed sidestep always works.

const Data := preload("res://combat/roster.gd")
const Arsenal := preload("res://combat/arsenal.gd")
const Bosses := preload("res://combat/bosses.gd")

# Only seeing the player sends an alert. An ally around a corner can
# answer it but cannot pass it along until it sees the player itself.
static func alert(sim, near: Array, dt: float) -> void:
	for m in near:
		if m.boss:
			continue
		m.alert_cd = maxf(0.0, m.alert_cd - dt)
		if m.alert_cd > 0.0 or m.pos.distance_squared_to(sim.player.pos) > Data.SIGHT * Data.SIGHT:
			continue
		if not sim.map.clear(m.pos, sim.player.pos):
			continue
		m.alert_cd = 0.6
		m.awake = true
		for ally in near:
			if ally.boss or ally.awake or m.pos.distance_squared_to(ally.pos) > Data.SIGHT * Data.SIGHT:
				continue
			if sim.map.clear(m.pos, ally.pos):
				ally.awake = true
				sim.events.append({"type":"alert", "pos":ally.pos, "kind":ally.kind})

static func act(sim, m: Dictionary, dt: float, near: Array) -> void:
	var p: Dictionary = sim.player
	var distance: float = p.pos.distance_to(m.pos)
	var spec: Dictionary = Data.MONSTERS[m.kind]
	m.moving = false
	if not m.push.is_zero_approx():
		var portion: Vector2 = m.push * minf(1.0, dt * 14.0)
		m.pos = sim.map.slide(m.pos, portion, m.radius)
		m.push -= portion
		if m.push.length_squared() < 0.25:
			m.push = Vector2.ZERO

	if not m.plan.is_empty():
		m.timer -= dt
		if m.timer <= 0.0:
			_strike(sim, m)
		else:
			_publish(sim, m)
		return

	if m.swing == 0.0:
		m.element = ""
	# Once alerted, continue chasing along walkable paths, even after
	# leaving the spawn room and losing direct sight.
	if not m.boss and not m.awake:
		return

	if distance > 0.001:
		m.aim = m.pos.direction_to(p.pos)
	m.rest -= dt
	var vertical := absf(p.pos.y - m.pos.y)
	if m.rest <= 0.0 and vertical < 160.0:
		if m.boss and distance < 287.0:
			Bosses.plan(m, p, sim.map.boss_room, sim.pattern_rng)
		elif not m.boss and distance <= spec.reach and sim.map.clear(m.pos, p.pos):
			_plan(sim, m, p, spec)
		if not m.plan.is_empty():
			m.element = ""
			if m.boss and m.pattern in Bosses.ELEMENTAL_PATTERNS[m.kind]:
				m.element = Data.FLOOR_ELEMENTS[sim.level - 1]
			for mark in m.plan:
				mark.element = m.element
				if m.element != "":
					mark.color = Data.ELEMENTS[m.element].color
			m.timer = m.windup
			m.intent += 1
			_publish(sim, m)
			return

	var direction := Vector2.ZERO
	var stop: float = 31.0 if m.boss else 0.68 * spec.reach
	if distance > stop or not sim.map.clear(m.pos, p.pos):
		if m.boss:
			direction = m.aim
		else:
			m.steer_cd -= dt
			if m.steer_cd <= 0.0:
				m.steer = sim.map.steer(m.pos, p.pos)
				m.steer_cd = 0.10
			direction = m.steer
	# Soft avoidance keeps crowds legible without blocking a dodge.
	if not m.boss:
		for other in near:
			if other.id == m.id:
				continue
			var away: Vector2 = m.pos - other.pos
			var reach: float = m.radius + other.radius + 6.0
			if away.length_squared() < reach * reach:
				direction += away.normalized() * ((reach - away.length()) * 0.11)
	if direction.is_zero_approx():
		return
	var motion := direction.limit_length(1.0) * float(m.speed) * dt * (0.45 if m.slow > 0.0 else 1.0)
	var next: Vector2 = sim.map.slide(m.pos, motion, m.radius)
	if m.boss:
		next = Bosses.confine(next, sim.map.boss_room)
	m.moving = next.distance_squared_to(m.pos) > 0.001
	m.pos = next

static func _plan(sim, m: Dictionary, p: Dictionary, spec: Dictionary) -> void:
	m.windup = spec.windup
	m.recovery = spec.recover
	var technique: String = spec.get("technique", "") if m.intent % 2 == 1 else ""
	if technique == "ripple":
		for i in range(-1, 2):
			var spot: Vector2 = p.pos + m.aim * i * 58.0
			if sim.map.clear(m.pos, spot):
				m.plan.append(Bosses.circle(m, spot, 32.0))
	elif technique == "nova":
		m.plan.append(Bosses.circle(m, p.pos, 41.0))
		for i in 4:
			var spot: Vector2 = p.pos + m.aim.rotated(i * PI * 0.5) * 78.0
			if sim.map.clear(m.pos, spot):
				m.plan.append(Bosses.circle(m, spot, 24.0))
	elif spec.role == "shoot":
		for i in spec.count:
			var offset: float = (i - (spec.count - 1) * 0.5) * 0.22
			if spec.count == 2:
				offset = i * (0.28 if m.intent % 2 == 0 else -0.28)
			var dir: Vector2 = m.aim.rotated(offset)
			var end: Vector2 = m.pos + dir * 249.0
			if not sim.map.clear(m.pos, end):
				end = Arsenal.clipped(sim.map, m.pos, end)
			m.plan.append(Bosses.line(m, dir, m.pos.distance_to(end), 5.0, spec.speed_shot))
	else:
		var center: Vector2 = m.pos.move_toward(p.pos, 19.0)
		match technique:
			"horn":
				var tip := Arsenal.clipped(sim.map, m.pos, m.pos + m.aim * 72.0)
				m.plan.append(Bosses.line(m, m.aim, m.pos.distance_to(tip), 15.0))
			"flare":
				for i in range(-1, 2):
					m.plan.append(Bosses.line(m, m.aim.rotated(i * 0.48), 99.0, 6.0, 165.0))
			"quakes":
				for i in range(-1, 2):
					var spot: Vector2 = center + m.aim.orthogonal() * i * 59.0
					if sim.map.clear(center, spot):
						m.plan.append(Bosses.circle(m, spot, 42.0))
			"cleave":
				for i in [-1, 0, 1]:
					var dir: Vector2 = m.aim.rotated(i * 0.52)
					var tip := Arsenal.clipped(sim.map, m.pos, m.pos + dir * 88.0)
					m.plan.append(Bosses.line(m, dir, m.pos.distance_to(tip), 16.0))
			"pincers":
				for i in [-1, 1]:
					var spot: Vector2 = p.pos + m.aim.orthogonal() * i * 25.0
					if sim.map.clear(m.pos, spot):
						m.plan.append(Bosses.circle(m, spot, 31.0))
				if m.plan.is_empty():
					m.plan.append(Bosses.circle(m, center, spec.area))
			"flood":
				for i in 3:
					var spot: Vector2 = center + m.aim * i * 50.0
					if sim.map.clear(m.pos, spot):
						m.plan.append(Bosses.circle(m, spot, 45.0))
			"tail":
				m.plan.append(Bosses.circle(m, m.pos, 41.0))
				var tip := Arsenal.clipped(sim.map, m.pos, m.pos + m.aim * 130.0)
				m.plan.append(Bosses.line(m, m.aim, m.pos.distance_to(tip), 11.0))
			"cross":
				for i in 4:
					var dir: Vector2 = m.aim.rotated(i * PI * 0.5)
					var tip := Arsenal.clipped(sim.map, m.pos, m.pos + dir * 109.0)
					m.plan.append(Bosses.line(m, dir, m.pos.distance_to(tip), 18.0))
			_:
				m.plan.append(Bosses.circle(m, center, spec.area))

static func _publish(sim, m: Dictionary) -> void:
	m.charge = 1.0 - m.timer / m.windup
	for mark in m.plan:
		mark.progress = m.charge
		sim.warnings.append(mark)

static func _strike(sim, m: Dictionary) -> void:
	m.charge = 0.0
	m.rest = m.recovery
	m.swing = 1.0
	sim.events.append({
		"type":"attack", "pos":m.pos, "kind":m.kind, "hero":false,
		"alt":false, "boss":m.boss, "element":m.element
	})
	var p: Dictionary = sim.player
	var damage: float = m.damage
	for mark in m.plan:
		if mark.type == "circle":
			if mark.leap:
				m.pos = mark.pos
			if mark.pos.distance_to(p.pos) <= mark.radius + p.radius and sim.map.clear(mark.pos, p.pos):
				sim.hurt_player(damage, m, mark.element)
			sim.fx("ring", mark.pos, mark.radius, mark.color, mark.dir, 0.0, 0.0, 0.24, m)
		elif mark.speed > 0.0:
			sim.launch(m, {
				"style":"orb", "reach":mark.length, "speed":mark.speed, "width":mark.radius
			}, mark.dir, damage, mark.color)
		else:
			var end: Vector2 = mark.pos + mark.dir * mark.length
			var point := Geometry2D.get_closest_point_to_segment(p.pos, mark.pos, end)
			if point.distance_to(p.pos) <= mark.radius + p.radius and sim.map.clear(mark.pos, p.pos):
				sim.hurt_player(damage, m, mark.element)
			sim.fx("line", mark.pos, mark.radius, mark.color, mark.dir, mark.length, 0.0, 0.24, m)
			if mark.dash:
				m.pos = Bosses.confine(end, sim.map.boss_room)
	m.plan.clear()
