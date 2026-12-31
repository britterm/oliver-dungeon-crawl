extends RefCounted
## Attack execution is shared by every compatible weapon. Hero definitions
## determine geometry, damage coefficients, timing and bonus effects.

const Data := preload("res://combat/roster.gd")
const Relics := preload("res://combat/relics.gd")

static func use(sim, dt: float, cmd: Dictionary) -> void:
	var p: Dictionary = sim.player
	var mode := int(cmd.get("alt", false))
	var strength := 1.0
	if cmd.get("charge", false) and p.cooldown <= 0.0:
		p.charge = minf(1.0, p.charge + dt / Data.SPECIAL_CHARGE)
		return
	if p.charge > 0.0:
		strength = lerpf(0.30, 1.0, p.charge)
		p.charge = 0.0
		p.cooldown = Data.SPECIAL_COOLDOWN
		mode = 2
	elif not cmd.get("attack", false) or p.attack_cd > 0.0:
		return
	var spec := Relics.move_for(p.kind, p.weapon, mode)
	if spec.has("low_hp_bonus") and p.hp < p.max_hp * 0.5:
		strength += spec.low_hp_bonus
	p.attack_cd = spec.delay
	p.swing = 1.0
	p.mode = mode
	sim.events.append({
		"type":"special" if mode == 2 else "attack", "pos":p.pos, "kind":p.kind,
		"alt":mode == 1, "hero":true
	})
	var color: Color = spec.get("tint", p.tint)
	if mode == 2:
		color = color.lightened(0.22)
	p.guard = maxf(p.guard, spec.get("guard", 0.0) * strength)
	p.stamina = minf(100.0, p.stamina + spec.get("stamina", 0.0) * strength)
	_cast(sim, spec, strength, color)
	# Echoes use the post-step origin, so a dash can finish in a nova.
	if spec.has("echo"):
		_cast(sim, spec.echo, strength, color.lightened(0.22))

static func _cast(sim, spec: Dictionary, strength: float, color: Color) -> void:
	var p: Dictionary = sim.player
	var power: float = p.damage * spec.power * strength
	p.heal += spec.get("heal", 0.0) * strength
	var count: int = spec.get("count", 1)
	var fan := deg_to_rad(spec.get("fan", 0))
	if spec.style == "arrow" or spec.style == "orb":
		for i in count:
			var angle := fan * (float(i) / (count - 1) - 0.5) if count > 1 else 0.0
			sim.launch(p, spec, p.aim.rotated(angle), power, color)
		return
	var origin: Vector2 = p.pos
	var tip: Vector2 = p.pos + p.aim * spec.reach
	if not sim.map.clear(origin, tip):
		tip = clipped(sim.map, origin, tip)
	var radius: float = spec.get("width", spec.reach)
	if spec.style == "chain":
		_chain(sim, spec, origin, tip, power, color)
		return
	match spec.style:
		"thrust":
			sim.fx("line", origin, radius, color, p.aim, tip.distance_to(origin))
		"slash":
			sim.fx("arc", origin, radius, color, p.aim, 0.0, fan)
		"slam":
			origin = tip
			sim.fx("ring", origin, radius, color)
		"burst":
			sim.fx("ring", origin, radius, color, p.aim, 0.0, 0.0, 0.37)

	var connected := false
	for m in sim.enemies:
		if m.boss and not sim.in_boss:
			continue
		var delta: Vector2 = m.pos - origin
		if spec.style == "thrust":
			var point := Geometry2D.get_closest_point_to_segment(m.pos, origin, tip)
			if m.pos.distance_to(point) > m.radius + radius:
				continue
		else:
			if delta.length() > radius + m.radius:
				continue
			if spec.style == "slash" and delta.length() > m.radius + p.radius and absf(delta.angle_to(p.aim)) > fan * 0.5:
				continue
		if sim.map.clear(origin, m.pos):
			connected = true
			sim.hurt_mob(m, power, origin, spec.get("push", 0.0), spec.get("slow", 0.0))
	if spec.has("step"):
		p.pos = sim.map.slide(p.pos, p.aim * spec.step, p.radius)
	if connected:
		p.heal += spec.get("drain", 0.0) * strength

static func clipped(map, origin: Vector2, tip: Vector2) -> Vector2:
	# End long attacks and their art on the near side of the wall.
	var safe := origin
	for i in 9:
		var mid := (safe + tip) * 0.5
		if map.clear(origin, mid):
			safe = mid
		else:
			tip = mid
	return safe

static func _chain(sim, spec: Dictionary, origin: Vector2, tip: Vector2, power: float, color: Color) -> void:
	var visited := {}
	for i in spec.count:
		var target := {}
		var nearest := INF
		for m in sim.enemies:
			if m.id in visited or (m.boss and not sim.in_boss):
				continue
			var distance := origin.distance_to(m.pos)
			if distance >= nearest:
				continue
			if i > 0 and distance > spec.hop:
				continue
			if i == 0 and m.pos.distance_to(Geometry2D.get_closest_point_to_segment(m.pos, origin, tip)) > m.radius + spec.width:
				continue
			if sim.map.clear(origin, m.pos):
				target = m
				nearest = distance
		if target.is_empty():
			if i == 0:
				sim.fx("line", origin, 4.0, color, sim.player.aim, origin.distance_to(tip))
			break
		visited[target.id] = true
		sim.fx("line", origin, 5.0, color, origin.direction_to(target.pos), nearest)
		sim.hurt_mob(target, power, origin, spec.get("push", 0.0), spec.get("slow", 0.0))
		origin = target.pos
