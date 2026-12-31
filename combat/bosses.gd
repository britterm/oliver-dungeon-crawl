extends RefCounted
## A seeded draw chooses each pattern, omitting only the last choice.
## Every hazard is locked when the warning appears. Half health changes
## the shapes and density of hazards while preserving reaction time.

# Elemental effects belong to specific, recognizable attacks. Pattern
# selection remains random even after the boss becomes enraged.
const ELEMENTAL_PATTERNS := {
	"frog": [], "mushroom": [1], "dragon": [1],
	"leviathan": [1, 3], "eclipse": [1, 2]
}

static func confine(pos: Vector2, room: Rect2) -> Vector2:
	return pos.clamp(room.position + Vector2(19,19), room.end - Vector2(19,19))

static func circle(m: Dictionary, center: Vector2, radius: float, leap := false) -> Dictionary:
	return {
		"type":"circle", "pos":center, "dir":m.aim, "length":0.0, "radius":radius,
		"color":m.tint, "leap":leap, "progress":0.0
	}

static func line(m: Dictionary, dir: Vector2, reach: float, radius: float, speed := 0.0, dash := false) -> Dictionary:
	return {
		"type":"line", "pos":m.pos, "dir":dir, "length":reach, "radius":radius,
		"color":m.tint, "speed":speed, "dash":dash, "progress":0.0
	}

static func _volley(m: Dictionary, count: int, spacing: float, speed: float) -> void:
	for i in count:
		var dir: Vector2 = m.aim.rotated((i - (count - 1) * 0.5) * spacing)
		m.plan.append(line(m, dir, 268.0, 6.0, speed))

static func _spokes(m: Dictionary, count: int, radius: float, length: float) -> void:
	for i in count:
		m.plan.append(line(m, m.aim.rotated(i * TAU / count), length, radius))

static func _satellites(m: Dictionary, center: Vector2, room: Rect2, count: int, offset: float, radius: float, angle: float) -> void:
	for i in count:
		var spot := center + Vector2.from_angle(angle + i * TAU / count) * offset
		if room.has_point(spot):
			m.plan.append(circle(m, spot, radius))

static func _clip_lines(m: Dictionary, room: Rect2) -> void:
	# Shorten the ray itself. Clamping just its endpoint on each axis
	# would move the landing spot sideways off a diagonal warning.
	for i in m.plan.size():
		var mark: Dictionary = m.plan[i]
		if mark.type != "line":
			continue
		var bounds := room.grow(-19.0 if mark.dash else -0.125)
		for axis in 2:
			var speed: float = mark.dir[axis]
			if is_zero_approx(speed):
				continue
			var edge := bounds.end[axis] if speed > 0.0 else bounds.position[axis]
			mark.length = minf(mark.length, (edge - mark.pos[axis]) / speed)
		if mark.length < 1.0:
			# Pinned against an edge, the shoulder slam is stationary.
			m.plan[i] = circle(m, mark.pos, mark.radius)

static func plan(m: Dictionary, p: Dictionary, room: Rect2, rng: RandomNumberGenerator) -> void:
	var fierce: bool = m.hp <= m.max_hp * 0.5
	var size := 5 if m.kind in ["leviathan", "eclipse"] else 4
	var next := rng.randi_range(0, size - (1 if m.pattern < 0 else 2))
	if m.pattern >= 0 and next >= m.pattern:
		next += 1
	m.pattern = next
	m.mode = next % 3
	match m.kind:
		"frog":
			m.recovery = 1.03
			match next:
				0:
					m.windup = 0.88
					m.plan.append(circle(m, confine(p.pos, room), 75.0 if fierce else 63.0, true))
				1:
					m.windup = 0.56
					m.plan.append(line(m, m.aim, 280.0, 16.0 if fierce else 12.0))
				2:
					m.windup = 0.68
					_volley(m, 7 if fierce else 5, 0.32, 165.0)
				3:
					# Twin lily pads pop beside the target.
					m.windup = 0.74
					m.plan.append(circle(m, p.pos, 44.0))
					_satellites(m, p.pos, room, 2, 78.0, 39.0 if fierce else 30.0, m.aim.angle())
		"mushroom":
			m.recovery = 0.92
			match next:
				0:
					m.windup = 0.87
					m.plan.append(circle(m, p.pos, 56.0))
					_satellites(m, p.pos, room, 5 if fierce else 3, 107.0, 37.0, rng.randf_range(0,TAU))
				1:
					m.windup = 0.62
					var spokes := 15 if fierce else 11
					_volley(m, spokes, TAU / spokes, 117.0)
				2:
					# Mycelium bursts along the approach.
					m.windup = 0.75
					m.plan.append(circle(m, p.pos, 48.0))
					m.plan.append(circle(m, m.pos.lerp(p.pos, 0.5), 52.0))
					m.plan.append(circle(m, m.pos, 68.0 if fierce else 57.0))
				3:
					m.windup = 0.74
					m.plan.append(circle(m, m.pos, 86.0))
					_volley(m, 5, 0.33, 180.0)
		"dragon":
			m.recovery = 0.85 if fierce else 0.97
			match next:
				0:
					m.windup = 0.59
					m.plan.append(line(m, m.aim, 267.0, 26.0, 0.0, true))
				1:
					m.windup = 0.69
					for i in range(-1, 2):
						m.plan.append(line(m, m.aim.rotated(i * 0.34), 252.0, 17.0))
				2:
					m.windup = 0.82
					m.plan.append(circle(m, p.pos, 72.0))
					_satellites(m, p.pos, room, 2, 95.0, 43.0, m.aim.orthogonal().angle())
				3:
					m.windup = 0.55
					_volley(m, 9 if fierce else 7, 0.28, 205.0)
		"leviathan":
			m.recovery = 0.82 if fierce else 0.95
			match next:
				0:
					# A Kraken's crown of lunging tentacles.
					m.windup = 0.69
					_spokes(m, 8 if fierce else 6, 15.0, 224.0)
				1:
					# The crest of a wave breaks across the arena.
					m.windup = 0.84
					for i in range(-2, 3):
						var spot: Vector2 = p.pos + m.aim.orthogonal() * i * 76.0
						if room.has_point(spot):
							m.plan.append(circle(m, spot, 55.0 if fierce else 48.0))
				2:
					m.windup = 0.60
					_volley(m, 7, 0.25, 193.0)
					m.plan.append(circle(m, m.pos, 61.0))
				3:
					# Dive, landing among four smaller splashes.
					m.windup = 0.90
					m.plan.append(circle(m, confine(p.pos, room), 67.0, true))
					_satellites(m, p.pos, room, 4, 114.0, 38.0, rng.randf_range(0, TAU))
				4:
					m.windup = 0.61
					m.plan.append(line(m, m.aim, 285.0, 31.0 if fierce else 24.0))
		"eclipse":
			m.recovery = 0.80 if fierce else 0.92
			match next:
				0:
					m.windup = 0.72
					m.plan.append(circle(m, m.pos, 63.0))
					_spokes(m, 5 if fierce else 4, 18.0, 266.0)
				1:
					m.windup = 0.62
					var rays := 15 if fierce else 13
					_volley(m, rays, TAU / rays, 186.0)
				2:
					m.windup = 0.78
					m.plan.append(circle(m, p.pos, 59.0))
					_satellites(m, p.pos, room, 5, 121.0, 42.0, rng.randf_range(0, TAU))
				3:
					# A shooting star leaves a blast at takeoff.
					m.windup = 0.68
					m.plan.append(circle(m, m.pos, 73.0))
					m.plan.append(line(m, m.aim, 270.0, 22.0, 0.0, true))
				4:
					m.windup = 0.66
					m.plan.append(circle(m, p.pos, 40.0))
					_volley(m, 7 if fierce else 5, 0.36, 201.0)
	_clip_lines(m, room)
	m.recovery += rng.randf_range(-0.075, 0.095)
