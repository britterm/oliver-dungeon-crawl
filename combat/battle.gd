extends RefCounted
## Deterministic simulation. No scene, save, or input dependencies.
## A tick publishes a fresh list of events for sound, drops and feedback.

const Data := preload("res://combat/roster.gd")
const Vitals := preload("res://combat/vitals.gd")
const Arsenal := preload("res://combat/arsenal.gd")
const Brain := preload("res://combat/brain.gd")

var map
var level: int
var player: Dictionary
var boss: Dictionary
var enemies := []
var in_boss := false
var events := []
var warnings := []
var shots := []
var effects := []
var pattern_rng := RandomNumberGenerator.new()
var _hard := false
var _serial := 0
var _near := []

func setup(dungeon, floor_number: int, hero: String, stats: Dictionary, hard := false) -> void:
	map = dungeon
	level = floor_number
	_hard = hard
	pattern_rng.seed = hash([map.start, map.boss_room.position, level])
	_serial = 0
	in_boss = false
	enemies.clear()
	events.clear()
	warnings.clear()
	shots.clear()
	effects.clear()
	_near.clear()
	boss = {}
	var base: Dictionary = Data.HEROES[hero]
	player = _actor(hero, map.start, 9.0, base)
	player.merge({
		"armor":0.0, "max_hp":float(base.max_hp), "hp":float(base.max_hp),
		"cooldown":0.0, "dodge_cd":0.0, "roll_dir":Vector2.ZERO, "guard":0.0,
		"attack_cd":0.0, "parry":0.0, "parry_cd":0.0,
		"ailment":"", "ailment_time":0.0,
		"stamina":100.0, "rest_cd":0.0, "exhausted":false, "sprinting":false
	})
	player.hero = true
	update_stats(stats)
	player.hp = player.max_hp
	for spawn in map.spawns:
		_spawn(spawn)

func spawn_pursuer(kind:String, pos:Vector2) -> Dictionary:
	var mob:=_spawn({"kind":kind, "pos":pos})
	mob.awake=true
	mob.pursuer=true
	return mob

func _spawn(spawn:Dictionary) -> Dictionary:
	var spec: Dictionary = Data.MONSTERS[spawn.kind]
	var is_boss: bool = spec.role == "boss"
	var radius := 17.0 if is_boss else (12.0 if spec.role == "smash" else 9.0)
	var mob := _actor(spawn.kind, spawn.pos, radius, spec)
	mob.boss = is_boss
	mob.gate = spawn.get("gate", -1)
	if not is_boss:
		mob.halos = spawn.get("halos", []).duplicate()
		if mob.halos.is_empty() and spawn.get("halo", "") != "":
			mob.halos.append(spawn.halo)
		if not mob.halos.is_empty():
			mob.halo = mob.halos[0]
	if "blue" in mob.halos:
		mob.speed *= Data.HALO_POWER
	if "red" in mob.halos:
		mob.damage *= Data.HALO_POWER
	var hp: float = spec.hp * (1.25 if _hard else 1.0)
	if "green" in mob.halos:
		hp *= Data.HALO_POWER
	mob.merge({
		"hp":hp, "max_hp":hp, "plan":[], "timer":0.0, "recovery":0.0,
		"intent":0, "pattern":-1, "awake":false, "alert_cd":0.0, "steer":Vector2.ZERO,
		"steer_cd":0.0, "rest":0.30 + (_serial % 5) * 0.07
	})
	if is_boss:
		boss = mob
	enemies.append(mob)
	return mob

func _actor(kind: String, pos: Vector2, radius: float, spec: Dictionary) -> Dictionary:
	_serial += 1
	return {
		"id":_serial, "kind":kind, "pos":pos, "radius":radius, "hero":false,
		"halo":"", "halos":[], "boss":false, "speed":float(spec.speed), "damage":float(spec.damage),
		"aim":Vector2.RIGHT, "moving":false, "mode":0, "swing":0.0, "flash":0.0,
		"dodge":0.0, "slow":0.0, "charge":0.0, "tint":spec.tint,
		"element":"", "hurt":0.0, "heal":0.0, "push":Vector2.ZERO
	}

func update_stats(stats: Dictionary) -> void:
	player.max_hp = float(stats.max_hp)
	player.damage = float(stats.damage)
	player.armor = float(stats.armor)
	player.weapon = clampi(stats.get("weapon", 0), 0, 17)
	player.speed = float(Data.HEROES[player.kind].speed) + stats.get("speed_bonus", 0.0)
	player.regen = Data.REGEN_PLAYER + stats.get("regen", 0.0)
	player.stamina_regen = Data.STAMINA_REGEN + stats.get("stamina_regen", 0.0)
	player.dodge_delay = Data.DODGE_COOLDOWN - stats.get("dodge", 0.0)
	player.parry_time = Data.PARRY_TIME + stats.get("parry_time", 0.0)
	player.hp = minf(player.hp, player.max_hp)

func tick(dt: float, cmd: Dictionary) -> void:
	events.clear()
	if player.hp <= 0.0 or dt <= 0.0:
		return
	# Single-use inputs must not repeat when catching up a slow frame.
	player.heal += maxf(0.0, cmd.get("heal", 0.0))
	var steps := maxi(1, ceili(dt * 30.0))
	for i in steps:
		_step(dt / steps, cmd, i == 0)
		if player.hp <= 0.0:
			break

func _step(dt: float, cmd: Dictionary, first: bool) -> void:
	warnings.clear()
	for i in range(effects.size() - 1, -1, -1):
		effects[i].progress += dt / effects[i].duration
		if effects[i].progress >= 1.0:
			effects.remove_at(i)
	_ailment(dt)
	_drive(dt, cmd, first)
	_engagement()
	Arsenal.use(self, dt, cmd)
	_engagement() # A lunge can carry the hero across the boundary.
	_near.clear()
	for m in enemies:
		if m.boss:
			if in_boss:
				_near.append(m)
		elif m.pos.distance_squared_to(player.pos) <= 4.0 * Data.SIGHT * Data.SIGHT or m.awake or m.flash > 0.0 or m.hurt > 0.0:
			_near.append(m)
	# A knockback shot arriving on the last frame of a windup must
	# interrupt before Brain can release the attack.
	_advance_shots(dt)
	Brain.alert(self, _near, dt)
	for m in _near:
		_recover(m, dt)
		Brain.act(self, m, dt, _near)
	_settle(dt)

func _engagement() -> void:
	var engaged: bool = not boss.is_empty() and boss.hp > 0.0 and map.boss_room.has_point(player.pos)
	if in_boss and not engaged:
		# No invisible attacks at the doorway, and no reset to full health.
		boss.plan.clear()
		boss.element = ""
		boss.charge = 0.0
		boss.rest = 0.42
		boss.moving = false
		boss.flash = 0.0
		_clear_boss_shots()
	in_boss = engaged

func _clear_boss_shots() -> void:
	for i in range(shots.size() - 1, -1, -1):
		if shots[i].boss:
			shots.remove_at(i)

func _recover(a: Dictionary, dt: float) -> void:
	a.flash = maxf(0.0, a.flash - dt * 7.5)
	a.swing = maxf(0.0, a.swing - dt * 4.7)
	a.slow = maxf(0.0, a.slow - dt)

func _drive(dt: float, cmd: Dictionary, first: bool) -> void:
	_recover(player, dt)
	player.cooldown = maxf(0.0, player.cooldown - dt)
	player.attack_cd = maxf(0.0, player.attack_cd - dt)
	player.guard = maxf(0.0, player.guard - dt)
	player.parry_cd = maxf(0.0, player.parry_cd - dt)
	player.parry = maxf(0.0, player.parry - dt)
	player.dodge_cd = maxf(0.0, player.dodge_cd - dt)
	player.dodge = maxf(0.0, player.dodge - dt / Data.DODGE_TIME)
	var aim: Vector2 = cmd.get("aim", Vector2.ZERO)
	if aim.length_squared() > 0.001:
		player.aim = aim.normalized()
	var move: Vector2 = cmd.get("move", Vector2.ZERO)
	move = move.limit_length(1.0)
	if first and cmd.get("dodge", false) and player.dodge_cd <= 0.0 and not move.is_zero_approx():
		player.dodge_cd = player.dodge_delay
		player.dodge = 1.0
		player.parry = 0.0
		player.guard = maxf(player.guard, Data.DODGE_TIME + 0.11)
		player.roll_dir = move.normalized()
		events.append({"type":"dodge","pos":player.pos,"kind":player.kind})
	elif first and cmd.get("parry", false) and player.parry_cd <= 0.0 and player.dodge <= 0.0:
		player.parry = player.parry_time
		player.parry_cd = Data.PARRY_COOLDOWN
	if player.stamina <= 0.0:
		player.exhausted = true
	elif player.stamina >= 30.0:
		player.exhausted = false
	player.sprinting = cmd.get("sprint", false) and not player.exhausted and not move.is_zero_approx() and player.dodge <= 0.001
	var velocity: Vector2 = move * player.speed
	if player.ailment == "tide":
		velocity *= 0.78
	if player.dodge > 0.001:
		velocity = player.roll_dir * Data.DODGE_SPEED
	elif player.sprinting:
		velocity *= Data.SPRINT
	var was: Vector2 = player.pos
	if not velocity.is_zero_approx():
		player.pos = map.slide(player.pos, velocity * dt, player.radius)
	player.moving = player.pos.distance_squared_to(was) > 0.0001
	player.sprinting = player.sprinting and player.moving
	if player.sprinting:
		player.stamina = maxf(0.0, player.stamina - Data.SPRINT_COST * dt)
		player.rest_cd = maxf(player.rest_cd, Data.STAMINA_DELAY)
		player.exhausted = player.stamina <= 0.0
	else:
		player.rest_cd = maxf(0.0, player.rest_cd - dt)
		if player.rest_cd <= 0.0:
			player.stamina = minf(100.0, player.stamina + player.stamina_regen * dt)

func _afflict(element: String) -> void:
	# One effect can be active at a time. Repeated hits refresh it.
	player.ailment = element
	player.ailment_time = Data.ELEMENTS[element].time
	if element == "star":
		player.stamina = maxf(0.0, player.stamina - 21.0)
		player.rest_cd = player.ailment_time
	events.append({"type":"element", "pos":player.pos, "element":element})

func _ailment(dt: float) -> void:
	if player.ailment_time <= 0.0:
		return
	var before: float = player.ailment_time
	player.ailment_time = maxf(0.0, before - dt)
	if player.ailment_time < 0.000001:
		player.ailment_time = 0.0
	if player.ailment == "fire":
		# Two brief pulses at 0.5s and 1s. Like any other damage,
		# combine these with active healing before checking for death.
		if ceili(before * 2.0) > ceili(player.ailment_time * 2.0):
			player.hurt += 2.0
	if player.ailment_time <= 0.0:
		player.ailment = ""

func hurt_player(raw_damage: float, attacker := {}, element := "") -> void:
	if player.parry > 0.0:
		player.parry = 0.0
		player.guard = maxf(player.guard, Data.HURT_GRACE)
		player.stamina = minf(100.0, player.stamina + 32.0)
		events.append({"type":"parry","pos":player.pos,"kind":player.kind})
		var gold := Color("fff58b")
		fx("ring", player.pos, 49.0, gold, player.aim, 0.0, 0.0, 0.31, player, -2)
		if not attacker.is_empty() and attacker.hp > 0.0 and player.pos.distance_to(attacker.pos) <= 220.0 and map.clear(player.pos, attacker.pos):
			var direction: Vector2 = player.pos.direction_to(attacker.pos)
			fx("line", player.pos, 6.0, gold, direction, player.pos.distance_to(attacker.pos), 0.0, 0.18, player, -2)
			hurt_mob(attacker, player.damage * 1.65, player.pos, 0.0, 0.8)
		return
	if player.guard > 0.0:
		return
	player.hurt += maxf(1.0, raw_damage - player.armor)
	player.guard = Data.HURT_GRACE
	if element != "":
		_afflict(element)

func hurt_mob(m: Dictionary, amount: float, source: Vector2, push: float, slow: float) -> void:
	if m.boss and not in_boss:
		return
	m.hurt += amount
	m.awake = true
	if not m.boss:
		if push != 0.0:
			var away := source.direction_to(m.pos)
			if away.is_zero_approx():
				away = player.aim
			m.push += away * push
			m.plan.clear()
			m.element = ""
			m.timer = 0.0
			m.charge = 0.0
			m.rest = maxf(m.rest, 0.23)
		m.slow = maxf(m.slow, slow)

func _settle(dt: float) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var m: Dictionary = enemies[i]
		if m.hurt == 0.0 and m.hp == m.max_hp:
			continue
		var regen := Data.REGEN_MONSTER
		if m.boss:
			regen = 0.0 if in_boss else m.max_hp * Data.REGEN_BOSS_FRACTION
		_apply_health(m, regen * dt)
		if m.hp <= 0.0:
			events.append({"type":"death","boss":m.boss,"kind":m.kind,"pos":m.pos,"actor":m,"gate":m.gate})
			enemies.remove_at(i)
			if m.boss:
				in_boss = false
				_clear_boss_shots()
	var healing: float = player.regen * dt
	if player.ailment == "spore":
		healing *= 0.25
	_apply_health(player, healing)

func _apply_health(a: Dictionary, regen: float) -> void:
	var before: float = a.hp
	a.hp = Vitals.resolve(before, a.max_hp, a.hurt, a.heal + regen)
	if a.heal > 0.0:
		var actual: float = a.hp - Vitals.resolve(before, a.max_hp, a.hurt, regen)
		if actual > 0.0:
			events.append({"type":"heal","kind":a.kind,"hero":a.hero,"amount":actual,"pos":a.pos})
	if a.hurt > 0.0:
		a.flash = 1.0
		events.append({"type":"hit","amount":a.hurt,"hero":a.hero,"pos":a.pos,"kind":a.kind})
	a.heal = 0.0
	a.hurt = 0.0

func fx(style: String, pos: Vector2, radius: float, color: Color, dir := Vector2.RIGHT, length := 0.0, angle := 0.0, duration := 0.24, owner := {}, mode := -1) -> void:
	if owner.is_empty():
		owner = player
	effects.append({
		"type":style, "pos":pos, "radius":radius, "color":color, "dir":dir,
		"hero":owner.hero,"kind":owner.kind,"weapon":owner.get("weapon", 0),"element":owner.element,
		"mode":owner.mode if mode == -1 else mode,
		"length":length, "angle":angle, "progress":0.0, "duration":duration
	})

func launch(a: Dictionary, spec: Dictionary, dir: Vector2, damage: float, color: Color) -> void:
	shots.append({
		"type":spec.style, "pos":a.pos, "dir":dir, "radius":spec.get("width", 4.0),
		"color":color, "hero":a.hero, "boss":a.boss, "damage":damage,
		"source":a, "kind":a.kind, "mode":a.mode, "weapon":a.get("weapon", 0), "element":a.element,
		"fade":1.0, "fade_range":maxf(1.0, spec.reach * 0.25),
		"push":spec.get("push", 0.0), "slow":spec.get("slow", 0.0),
		"speed":spec.speed, "left":spec.reach, "splash":spec.get("splash", 0.0),
		"pierce":spec.get("pierce", false), "hit":{}
	})

func _advance_shots(dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]
		var motion := minf(s.left, s.speed * dt)
		var start: Vector2 = s.pos
		var next: Vector2 = start + s.dir * motion
		s.left -= motion
		s.fade = clampf(s.left / s.fade_range, 0.0, 1.0)
		if not map.clear(s.pos, next):
			s.left = 0.0
		else:
			s.pos = next
			if s.hero:
				for m in _near:
					if m.id in s.hit or not _crosses(start, s, m):
						continue
					if s.splash <= 0.0:
						hurt_mob(m, s.damage, start - s.dir * 14.0, s.push, s.slow)
					s.hit[m.id] = true
					if not s.pierce:
						s.left = 0.0
						break
			elif _crosses(start, s, player):
				hurt_player(s.damage, s.source, s.element)
				s.left = 0.0
		if s.left <= 0.0:
			if s.splash > 0.0:
				for m in _near:
					if m.pos.distance_to(s.pos) <= s.splash + m.radius and map.clear(s.pos, m.pos):
						hurt_mob(m, s.damage, s.pos, s.push, s.slow)
				fx("ring", s.pos, s.splash, s.color, s.dir, 0.0, 0.0, 0.24, s)
			shots.remove_at(i)


func _crosses(start: Vector2, shot: Dictionary, actor: Dictionary) -> bool:
	# A fast arrow can leave a point-blank foe behind in one 30 Hz step.
	# Sweep the entire segment and reject contact across a wall corner.
	var reach: float = actor.radius + shot.radius
	var point := Geometry2D.get_closest_point_to_segment(actor.pos, start, shot.pos)
	return point.distance_squared_to(actor.pos) <= reach * reach and map.clear(point, actor.pos)
