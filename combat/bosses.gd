extends RefCounted
## Attacks advance deterministically. Below half HP each boss changes
## the geometry of its signature attack, not the warning duration.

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
		m.plan.append(line(m, dir, 345.0, 6.0, speed))

static func plan(m: Dictionary, p: Dictionary, room: Rect2) -> void:
	var fierce: bool = m.hp <= m.max_hp * 0.5
	m.mode = m.intent % 3
	match m.kind:
		"frog":
			# Splash, tongue, spray, tongue.
			m.recovery = 1.03
			match m.intent % 4:
				0:
					m.windup = 0.88
					m.plan.append(circle(m, confine(p.pos, room), 75.0 if fierce else 63.0, true))
				2:
					m.windup = 0.68
					_volley(m, 7 if fierce else 5, 0.32, 165.0)
				_:
					m.windup = 0.56
					m.plan.append(line(m, m.aim, 280.0, 16.0 if fierce else 12.0))
		"mushroom":
			# A rotating spore wheel alternates with a constellation
			# of eruptions around the player, leaving escape lanes.
			m.recovery = 0.92
			match m.intent % 4:
				0, 2:
					m.windup = 0.87
					m.plan.append(circle(m, p.pos, 56.0))
					var count := 5 if fierce else 3
					for i in count:
						var angle: float = i * TAU / count + m.intent * 0.69
						var spot: Vector2 = p.pos + Vector2.from_angle(angle) * 107.0
						if room.has_point(spot):
							m.plan.append(circle(m, spot, 37.0))
				1:
					m.windup = 0.62
					var spokes := 15 if fierce else 11
					_volley(m, spokes, TAU / spokes, 117.0)
				3:
					m.windup = 0.74
					m.plan.append(circle(m, m.pos, 86.0))
					_volley(m, 5, 0.33, 180.0)
		"dragon":
			# Wing charge, fire breath, meteors, fireballs.
			m.recovery = 0.85 if fierce else 0.97
			match m.intent % 4:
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
					for i in [-1, 1]:
						var spot: Vector2 = p.pos + m.aim.orthogonal() * i * 95.0
						if room.has_point(spot):
							m.plan.append(circle(m, spot, 43.0))
				3:
					m.windup = 0.55
					_volley(m, 9 if fierce else 7, 0.28, 205.0)
