extends SceneTree
## Small live simulation fixtures in a generated entry chamber.

const Battle := preload("res://combat/battle.gd")
const Bosses := preload("res://combat/bosses.gd")
const Data := preload("res://combat/roster.gd")
const Relics := preload("res://combat/relics.gd")
const Map := preload("res://dungeon/map.gd")
const Vitals := preload("res://combat/vitals.gd")
const DT := 1.0 / 60.0
var fixture := Map.new()
var checks := 0
var failures := 0

func _init() -> void:
	fixture.generate(313, 1)
	_motion()
	_stamina()
	_parry()
	_interrupt()
	_health()
	_equipment()
	_halos()
	_hard()
	_stack_mix()
	_pack_alert()
	_pursuit()
	_elements()
	_status_effects()
	_armor()
	_attacks()
	_weapons()
	_projectiles()
	_fade()
	_ai()
	_bosses()
	print("Combat: %d checks, %d failures" % [checks, failures])
	quit(int(failures != 0))

func check(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(context)

func make(kind := "slime", hero := "knight", dist := 40.0, halo := ""):
	fixture.spawns.clear()
	fixture.spawns.append({"pos":fixture.start + Vector2.RIGHT * dist, "kind":kind, "halo":halo})
	var sim := Battle.new()
	sim.setup(fixture, 1, hero, Data.HEROES[hero])
	return sim

func _motion() -> void:
	var sim = make("pea", "knight", 180.0)
	var p: Dictionary = sim.player
	sim.tick(0.25, {"move":Vector2.ONE})
	check(is_equal_approx(p.pos.distance_to(fixture.start), p.speed * 0.25), "No diagonal bonus")
	var origin: Vector2 = p.pos
	sim.tick(0.25, {"move":Vector2.RIGHT,"sprint":true})
	check(is_equal_approx(p.pos.distance_to(origin), p.speed * 0.25 * Data.SPRINT), "Sprint speed")
	sim.tick(DT, {"dodge":true})
	check(p.dodge == 0.0, "Dodge needs movement")
	sim.tick(DT, {"dodge":true,"move":Vector2.LEFT})
	check(p.dodge > 0.0 and p.guard > 0.0, "Dodge grace")
	sim.hurt_player(50.0)
	sim.tick(0.24, {})
	check(p.hp == p.max_hp, "Dodge evades a hit")
	sim.tick(DT, {"dodge":true,"move":Vector2.RIGHT})
	check(p.dodge == 0.0, "Dodge cooldown")

func _stamina() -> void:
	var sim = make()
	sim.enemies.clear()
	var p: Dictionary = sim.player
	sim.tick(0.5, {"sprint":true})
	check(p.stamina == 100.0, "No cost while standing")
	for i in 18:
		sim.tick(0.24, {"move":Vector2.LEFT if i % 2 else Vector2.RIGHT,"sprint":true})
	check(p.stamina == 0.0 and p.exhausted, "Sustained sprint empties reserve")
	var pos: Vector2 = p.pos
	sim.tick(0.20, {"sprint":true,"move":Vector2.RIGHT})
	check(is_equal_approx(p.pos.distance_to(pos), p.speed * 0.20), "Walk speed on empty")
	sim.tick(0.85, {})
	check(p.stamina > 0.0 and p.exhausted, "Recover before restarting sprint")
	sim.tick(4.0, {})
	check(p.stamina == 100.0 and not p.exhausted, "Full recovery")

func _parry() -> void:
	var sim = make("slime","knight",27.0)
	var m: Dictionary = sim.enemies[0]
	var p: Dictionary = sim.player
	p.stamina = 21.0
	m.rest = 0.0
	sim.tick(DT, {})
	check(not m.plan.is_empty(), "Parry fixture has a live bite")
	m.timer = DT
	sim.tick(DT, {"parry":true})
	check(p.hp == p.max_hp and m.hp < m.max_hp, "Timed parry counters without harm")
	check(p.parry == 0.0 and p.stamina > 50.0 and p.guard > 0.0, "Parry consumes window, grants grace and stamina")
	check(sim.events.any(func(e): return e.type == "parry"), "A successful parry emits feedback")
	check(sim.effects.any(func(e): return e.type == "ring" and e.mode == -2), "Parry ring")
	sim.tick(0.51, {"parry":true})
	check(p.parry == 0.0 and p.parry_cd > 0.0, "Cannot parry during cooldown")
	sim.hurt_player(19.0, m)
	sim.tick(DT, {})
	check(p.hp < p.max_hp, "Late hit gets through")

	var ranged = make("pea","mage",44.0)
	var pea: Dictionary = ranged.enemies[0]
	ranged.launch(pea, {"style":"orb","speed":201,"reach":145}, Vector2.LEFT, 16.0, pea.tint)
	ranged.tick(0.2, {"parry":true})
	check(ranged.player.hp == ranged.player.max_hp and pea.hp < pea.max_hp and ranged.shots.is_empty(), "Missile parry")
	var miss = make()
	miss.tick(Data.PARRY_TIME + 0.04, {"parry":true})
	miss.hurt_player(20.0)
	miss.tick(DT, {})
	check(miss.player.hp < miss.player.max_hp, "Early parry expires")

func _interrupt() -> void:
	for hero in ["berserker", "reaper", "frost", "knight"]:
		var sim = make("slime",hero,14.0)
		var m: Dictionary = sim.enemies[0]
		var p: Dictionary = sim.player
		m.rest = 0.0
		sim.tick(DT, {})
		m.timer = DT
		var origin: Vector2 = m.pos
		if hero == "frost":
			p.weapon = 2
		sim.tick(DT, {"attack":true,"alt":true})
		if hero == "knight":
			check(p.hp < p.max_hp, "Ordinary attacks still trade damage")
			continue
		check(not m.pos.is_equal_approx(origin), hero + " displaces foe")
		check(m.charge == 0.0 and m.plan.is_empty() and sim.warnings.is_empty(), hero + " clears windup")
		check(p.hp == p.max_hp and m.swing == 0.0, hero + " interrupts on the impact frame")

func _health() -> void:
	check(Vitals.resolve(10.0, 12.0, 5.0, 2.0) == 7.0, "Independent deltas")
	check(Vitals.resolve(10.0, 12.0, 11.0, 2.0) == 1.0, "Clamp after heal")
	check(Vitals.resolve(0.0, 12.0, 0.0, 2.0) == 0.0, "No resurrection")
	check(Vitals.resolve(9.0, 12.0, 0.0, 4.0) == 12.0, "Max clamp")
	var sim = make()
	var p: Dictionary = sim.player
	var m: Dictionary = sim.enemies[0]
	p.hp = 10.0
	m.hp = 4.0
	sim.hurt_mob(m, 2.0, p.pos, 0.0, 0.0)
	sim.hurt_player(9.0)
	sim.tick(DT, {"heal":2.0})
	check(is_equal_approx(p.hp, 7.0 + DT * Data.REGEN_PLAYER), "Armor, hit, passive and explicit heal")
	check(is_equal_approx(m.hp, 2.0 + DT * Data.REGEN_MONSTER), "Monster regen in combat")
	m.awake = false
	m.pos = fixture.start + Vector2(0, 600)
	var prev: float = m.hp
	sim.tick(DT, {})
	check(m.hp > prev, "Monster regen off screen")
	sim.hurt_mob(m, 100.0, p.pos, 0.0, 0.0)
	sim.tick(DT, {})
	check(sim.enemies.is_empty() and m.hp == 0.0, "Death removes actor")
	sim.tick(DT, {})
	check(sim.events.is_empty(), "Single death event")

func _equipment() -> void:
	var sim = make()
	sim.player.hp = 19.0
	sim.update_stats({"max_hp":144, "damage":36, "armor":5})
	check(sim.player.hp == 19.0, "Gear swap does not heal")
	sim.tick(DT, {"attack":true})
	check(sim.enemies[0].hp < sim.enemies[0].max_hp - 35.0, "Weapon bonus applied")

func _halos() -> void:
	for kind in Data.MONSTERS:
		if Data.MONSTERS[kind].role == "boss":
			continue
		var normal: Dictionary = make(kind).enemies[0]
		for halo in ["red","green","blue"]:
			var a: Dictionary = make(kind, "knight", 90.0, halo).enemies[0]
			for stat in {"red":"damage","green":"max_hp","blue":"speed"}:
				var key: String = {"red":"damage","green":"max_hp","blue":"speed"}[stat]
				var expected: float = normal[key] * (Data.HALO_POWER if halo == stat else 1.0)
				check(is_equal_approx(a[key], expected), "%s %s %s" % [kind, halo, key])

func _hard() -> void:
	var sim := Battle.new()
	fixture.spawns.clear()
	fixture.spawns.append({"kind":"oracle","pos":fixture.start + Vector2(40,0),"halos":["blue","green","red"],"gate":2})
	fixture.spawns.append({"kind":"eclipse","pos":fixture.boss_room.get_center()})
	sim.setup(fixture, 5, "knight", Data.HEROES.knight, true)
	var m: Dictionary = sim.enemies[0]
	var spec: Dictionary = Data.MONSTERS.oracle
	check(is_equal_approx(m.hp, spec.hp * 1.25 * Data.HALO_POWER), "Hard HP and green halo stack")
	check(m.speed == spec.speed * Data.HALO_POWER and m.damage == spec.damage * Data.HALO_POWER, "Blue and red stack")
	check(m.halo == "blue" and m.halos.size() == 3 and m.hp == m.max_hp, "Display all halos")
	check(sim.boss.max_hp == Data.MONSTERS.eclipse.hp * 1.25 and sim.boss.halos.is_empty(), "Hard boss HP")
	sim.hurt_mob(m, 1000.0, sim.player.pos, 0.0, 0.0)
	sim.tick(DT, {})
	var event: Dictionary = sim.events.back()
	check(event.type == "death" and event.actor.gate == 2 and event.gate == 2, "Transfer gate key on death")

func _attacks() -> void:
	for hero in Data.HEROES:
		for mode in 3:
			var sim = make("boar", hero)
			var p: Dictionary = sim.player
			var m: Dictionary = sim.enemies[0]
			if mode == 2:
				sim.tick(1.0, {"charge":true,"aim":Vector2.RIGHT})
				check(p.charge == 1.0 and m.hp == m.max_hp, hero + " full windup")
				sim.tick(DT, {"aim":Vector2.RIGHT})
				check(p.charge == 0.0 and p.cooldown > 0.0, hero + " release")
			else:
				sim.tick(DT, {"attack":true,"alt":mode == 1,"aim":Vector2.RIGHT})
			check(p.mode == mode and p.swing == 1.0, "%s mode %d" % [hero, mode])
			sim.tick(0.25, {})
			check(m.hp < m.max_hp, "%s attack %d hits" % [hero, mode])

func _weapons() -> void:
	var names := {}
	for hero in Data.HEROES:
		check(Relics.ITEMS[hero].size() == 3, hero + " gets three relics")
		for form in range(1,4):
			var item: Dictionary = Relics.ITEMS[hero][form - 1]
			check(not item.name in names and item.name.length() <= 15 and item.desc.length() <= 44, item.name + " is a unique, readable label")
			names[item.name] = true
			check(item.has(0) or item.has(1), item.name + " changes a weapon move")
			if form == 3:
				check(item.has(2), item.name + " empowers Q")
			for mode in 3:
				if not item.has(mode):
					continue
				var spec := Relics.move_for(hero, form, mode)
				check(spec != Data.HEROES[hero].moves[mode], item.name + " overrides attack")
				var sim = make("boar",hero)
				var stats: Dictionary = Data.HEROES[hero].duplicate()
				stats.weapon = form
				sim.update_stats(stats)
				var m: Dictionary = sim.enemies[0]
				var p: Dictionary = sim.player
				m.rest = 3.0
				p.hp *= 0.5
				if mode == 2:
					sim.tick(1.0, {"charge":true})
					sim.tick(DT, {})
				else:
					sim.tick(DT, {"attack":true,"alt":mode == 1})
				check(p.mode == mode and p.weapon == form, item.name + " equipped")
				var visuals: Array = sim.effects + sim.shots
				check(not visuals.is_empty() and visuals.all(func(v): return v.hero and v.weapon == form and v.mode == mode and v.kind == hero), item.name + " effects")
				if spec.has("echo"):
					check(visuals.size() > 1, item.name + " echo")
				sim.tick(0.26, {})
				check(m.hp < m.max_hp, item.name + " does damage")
				if spec.has("slow"):
					check(m.slow > 0.0, item.name + " slows")
				if spec.has("drain"):
					check(p.hp >= p.max_hp * 0.5 + spec.drain, item.name + " drains")
	check(names.size() == 36, "All 36 unique weapons")

func _projectiles() -> void:
	var sim = make("slime", "archer", 0.0)
	var m: Dictionary = sim.enemies[0]
	sim.tick(1.0 / 30.0, {"attack":true,"aim":Vector2.RIGHT})
	check(m.hp < m.max_hp, "Fast arrows sweep point-blank targets")
	var far = make("slime", "mage", 96.0)
	var foe: Dictionary = far.enemies[0]
	var block := Map.cell_at(fixture.start + Vector2(48,0))
	var tile: int = fixture.tiles[block]
	fixture.tiles.erase(block)
	far.tick(DT, {"attack":true,"aim":Vector2.RIGHT})
	far.tick(0.4, {})
	check(foe.hp == foe.max_hp and far.shots.is_empty(), "Projectile and splash respect solid walls")
	far.tick(0.1, {"attack":true,"alt":true,"aim":Vector2.RIGHT})
	check(foe.hp == foe.max_hp, "Ice Lance respects solid walls")
	fixture.tiles[block] = tile
	var pierce = make("slime", "druid", 70.0)
	var victim: Dictionary = pierce.enemies[0]
	pierce.tick(DT, {"attack":true,"aim":Vector2.RIGHT})
	pierce.tick(0.35, {})
	var lost: float = victim.max_hp - victim.hp
	check(lost > pierce.player.damage - 1 and lost <= pierce.player.damage, "Pierce hits each foe once")

func _fade() -> void:
	for hero in ["archer","mage","rogue","druid","alchemist","frost"]:
		var sim = make("boar",hero)
		var start: Vector2 = fixture.boss_room.get_center()
		sim.player.pos = start
		var m: Dictionary = sim.enemies[0]
		m.pos = start + Vector2(251,0)
		m.speed = 0.0
		sim.tick(DT, {"attack":true,"alt":hero == "rogue"})
		check(not sim.shots.is_empty() and sim.shots[0].fade == 1.0, hero + " bright shot")
		var fading := false
		for i in 60:
			sim.tick(DT, {})
			for s in sim.shots:
				if s.fade > 0.0 and s.fade < 1.0:
					fading = true
		check(fading and sim.shots.is_empty(), hero + " shot fades and expires")
		check(m.hp == m.max_hp, hero + " cannot snipe distant target")

func _ai() -> void:
	for kind in Data.MONSTERS:
		if Data.MONSTERS[kind].role == "boss":
			continue
		for variant in 2:
			var sim = make(kind, "knight", 140.0)
			var warned := false
			sim.enemies[0].intent = variant
			for i in 300:
				sim.tick(DT, {})
				if not sim.warnings.is_empty():
					warned = true
				if sim.player.hp < sim.player.max_hp or sim.enemies[0].intent > variant + 1:
					break
			check(warned and sim.player.hp < sim.player.max_hp, "%s move %d warns and connects" % [kind, variant])

func _bosses() -> void:
	for kind in ["frog","mushroom","dragon","leviathan","eclipse"]:
		var sim = make(kind)
		var m: Dictionary = sim.boss
		m.pos = fixture.boss_room.get_center()
		var p: Dictionary = sim.player
		m.hp = 500.0
		sim.tick(0.4, {})
		var recovered: float = m.hp
		check(recovered > 500.0 and recovered < m.max_hp, kind + " heals outside")
		p.pos = m.pos - Vector2(62, 0)
		sim.tick(0.65, {})
		check(sim.in_boss and m.hp == recovered, kind + " no active regen")
		check(not sim.warnings.is_empty(), kind + " warns")
		p.pos = fixture.start
		sim.tick(DT, {})
		check(not sim.in_boss and m.hp > recovered and sim.warnings.is_empty(), kind + " retreat")
		recovered = m.hp
		p.pos = m.pos - Vector2(52, 0)
		sim.tick(7.0, {})
		check(sim.in_boss and m.hp == recovered and p.hp < p.max_hp, kind + " returns at actual HP")
		sim.hurt_mob(m, 10000.0, p.pos, 0.0, 0.0)
		sim.tick(DT, {})
		check(not sim.in_boss and m.hp == 0.0 and sim.enemies.is_empty(), kind + " defeat")
		check(sim.events[-1].type == "death" and sim.events[-1].boss, kind + " emits boss reward")
		_patterns(kind)

func _patterns(kind: String) -> void:
	var sim = make(kind)
	var m: Dictionary = sim.boss
	m.pos = fixture.boss_room.get_center()
	sim.player.pos = m.pos + Vector2(42.0,67.0)
	m.aim = m.pos.direction_to(sim.player.pos)
	var transitions := {}
	var replay = make(kind)
	replay.boss.pos = m.pos
	replay.player.pos = sim.player.pos
	replay.boss.aim = m.aim
	var contained := true
	for i in 100:
		var last: int = m.pattern
		m.plan.clear()
		replay.boss.plan.clear()
		if i == 50:
			m.hp *= 0.45
			replay.boss.hp = m.hp
		Bosses.plan(m, sim.player, fixture.boss_room, sim.pattern_rng)
		Bosses.plan(replay.boss, replay.player, fixture.boss_room, replay.pattern_rng)
		check(m.pattern != last and not m.plan.is_empty() and m.windup >= 0.5, kind + " chooses a fresh telegraph")
		check(m.plan == replay.boss.plan and m.recovery == replay.boss.recovery, kind + " replay has the same telegraphs")
		for mark in m.plan:
			if mark.type != "line":
				continue
			var end: Vector2 = mark.pos + mark.dir * mark.length
			contained = contained and fixture.boss_room.has_point(end)
			if mark.dash:
				contained = contained and end.is_equal_approx(Bosses.confine(end, fixture.boss_room))
		transitions[Vector2i(last, m.pattern)] = true
	check(contained, kind + " lines and diagonal landings stop within the arena")
	check(transitions.size() > 10, kind + " branches instead of cycling")

func _stack_mix() -> void:
	var layout := Map.new()
	for level in range(1, 6):
		for seed_value in 8:
			layout.generate(seed_value, level, true)
			var mix: Array[int] = []
			for spawn in layout.spawns:
				if spawn.halos.is_empty():
					continue
				mix.append(spawn.halos.size())
				if mix.size() == 4:
					mix.sort()
					check(mix == [1, 2, 2, 3], "Hard halo mix")
					mix.clear()

func _passage() -> RefCounted:
	# Two rooms and a long bend in between. Long enough to cross the old
	# distance and spawn leashes during pursuit.
	var map := Map.new()
	map.start = Map.center(Vector2i(1, 3))
	for x in range(0, 24):
		for y in range(1, 6):
			map.tiles[Vector2i(x,y)] = 0 if x < 10 else -1
	for x in range(20, 25):
		for y in range(1, 21):
			map.tiles[Vector2i(x,y)] = 1 if y > 10 else -1
	map._rebuild(Rect2i(0,0,26,22))
	return map

func _pack_alert() -> void:
	var map = _passage()
	var sim := Battle.new()
	# The farthest monster could hear a chain but is outside the
	# original observer's sight radius. Deliberately reverse spawn order.
	for x in [16, 11, 5]:
		map.spawns.append({"kind":"slime", "pos":Map.center(Vector2i(x,3))})
	sim.setup(map, 1, "mage", Data.HEROES.mage)
	sim.tick(DT, {})
	check(not sim.enemies[0].awake, "Indirect alerts do not chain")
	check(sim.enemies[1].awake and sim.enemies[1].moving, "An alerted ally pursues on the same tick")
	check(sim.enemies[2].awake, "Direct sight awakens observer")
	check(sim.events.size() == 1 and sim.events[0].type == "alert" and sim.events[0].pos == map.spawns[1].pos, "Alert feedback only for the ally")
	sim.tick(0.7, {})
	check(not sim.events.any(func(e): return e.type == "alert"), "No repeated alerts for the same ally")
	for y in range(1, 6):
		map.tiles.erase(Vector2i(8, y))
	map._rebuild(Rect2i(0,0,26,22))
	sim.setup(map, 1, "archer", Data.HEROES.archer)
	sim.tick(DT, {})
	check(sim.enemies[2].awake and not sim.enemies[1].awake, "Walls block alerts")
	var generated := Map.new()
	generated.generate(427, 1)
	var gate: Dictionary = generated.doors[0]
	var beyond: Vector2 = gate.pos * 2.0 - gate.approach
	generated.spawns.clear()
	generated.spawns.append({"kind":"boar", "pos":beyond})
	generated.spawns.append({"kind":"slime", "pos":gate.approach})
	sim.setup(generated, 1, "knight", Data.HEROES.knight)
	sim.player.pos = gate.approach
	sim.tick(DT, {})
	check(sim.enemies[1].awake and not sim.enemies[0].awake, "Locked gates block alerts")
	generated.unlock(0)
	sim.tick(DT, {})
	check(sim.enemies[0].awake, "Sight works through an open gate")

func _pursuit() -> void:
	for kind in ["slime", "pea", "boar"]:
		var map = _passage()
		map.spawns.append({"kind":kind,"pos":Map.center(Vector2i(6,3))})
		var sim := Battle.new()
		sim.setup(map, 1, "knight", Data.HEROES.knight)
		sim.tick(DT, {})
		var m: Dictionary = sim.enemies[0]
		sim.player.pos = Map.center(Vector2i(22,19))
		check(not map.clear(m.pos, sim.player.pos), "Retreat around a corner")
		var walked := true
		for i in 1200:
			sim.tick(1.0 / 30.0, {})
			walked = walked and m.awake and map.walkable(m.pos, m.radius)
			if sim.player.hp < sim.player.max_hp:
				break
		check(walked and map.tiles[Map.cell_at(m.pos)] == 1, kind + " pursues through a bend into a new room")
		check(sim.player.hp < sim.player.max_hp, kind + " attacks after a long chase")

func _elements() -> void:
	for level in range(1, 6):
		var floor_spec: Dictionary = Map.Settings.FLOORS[level - 1]
		for kind in floor_spec.mobs:
			for intent in 2:
				var sim = make(kind,"knight",23.0)
				var m: Dictionary = sim.enemies[0]
				sim.level = level
				m.rest = 0
				m.intent = intent
				sim.tick(DT, {})
				check(not sim.warnings.is_empty() and sim.warnings.all(func(mark):return mark.element == ""), kind + " ordinary warning")
				m.timer = DT
				sim.tick(DT, {})
				var visuals: Array = sim.shots + sim.effects
				check(not visuals.is_empty() and visuals.all(func(v):return v.element == ""), kind + " ordinary strikes")
				sim.tick(0.35, {})
				check(sim.player.ailment.is_empty(), kind + " never inflicts an element")
		var sim = make(floor_spec.boss)
		var boss: Dictionary = sim.boss
		sim.level = level
		var patterns := {}
		var charged := 0
		for i in 80:
			boss.pos = fixture.boss_room.get_center()
			sim.player.pos = boss.pos - Vector2(72,0)
			sim.player.hp = sim.player.max_hp
			sim.player.guard=0
			sim.player.ailment=""
			sim.player.ailment_time=0
			sim.shots.clear()
			sim.effects.clear()
			boss.rest = 0
			sim.tick(DT, {})
			var element: String = boss.element
			if boss.pattern not in patterns and element!="": charged += 1
			patterns[boss.pattern]=element
			check(not sim.warnings.is_empty() and sim.warnings.all(func(mark):return mark.element == element), boss.kind + " element matches warning")
			if element != "":
				check(element==Data.FLOOR_ELEMENTS[level-1] and sim.warnings[0].color == Data.ELEMENTS[element].color, boss.kind + " warning color")
			boss.timer=DT
			sim.tick(DT,{})
			var visuals:Array=sim.shots+sim.effects
			check(not visuals.is_empty() and visuals.all(func(v):return v.element==element),boss.kind+" effect matches warning")
			if level==2 and boss.pattern==1:
				boss.element=""
				sim.tick(0.55,{})
				check(sim.player.ailment=="spore","Spore volley retains its original element")
			if patterns.size()==(5 if level>=4 else 4):break
		check(patterns.size()==(5 if level>=4 else 4),boss.kind+" saw all patterns")
		check(charged==0 if level==1 else (charged>0 and charged<patterns.size()/2.0),boss.kind+" only selected patterns are elemental")

func _status_effects() -> void:
	for element in Data.ELEMENTS:
		var sim = make()
		var p: Dictionary = sim.player
		sim.enemies.clear()
		p.parry = 0.1
		sim.hurt_player(8.0, {}, element)
		check(p.ailment.is_empty() and p.hurt == 0.0, "Parry stops " + element)
		sim.hurt_player(8.0, {}, element)
		check(p.ailment.is_empty() and p.hurt == 0.0, "Invulnerability stops " + element)
		sim.tick(0.6, {})
		sim.hurt_player(8.0, {}, element)
		check(p.ailment == element and sim.events.back().type == "element", "Feedback for " + element)
		var pos: Vector2 = p.pos
		sim.tick(1.0, {"move":Vector2.RIGHT})
		match element:
			"spore":
				check(is_equal_approx(p.hp, p.max_hp - 4.0 + Data.REGEN_PLAYER * 0.25), "Spores weaken passive healing")
			"fire":
				check(is_equal_approx(p.hp, p.max_hp - 8.0 + Data.REGEN_PLAYER), "Burn pulses and healing stack")
			"tide":
				check(absf(pos.distance_to(p.pos) - 0.78 * p.speed) < 0.01, "Tide slows movement")
				sim.tick(DT, {"move":Vector2.LEFT,"dodge":true})
				check(p.dodge > 0.0, "Can still dodge the tide")
			"star":
				check(p.stamina == 79.0, "Star drain delays stamina recovery")
		sim.tick(3.0, {})
		check(p.ailment == "" and p.ailment_time == 0.0 and p.stamina == 100.0, element + " effect expires")

func _armor() -> void:
	var sim = make()
	var p: Dictionary = sim.player
	sim.enemies.clear()
	p.hp -= 10.0
	p.stamina = 0.0
	var stats: Dictionary = Data.HEROES.knight.duplicate()
	stats.merge({"speed_bonus":5.0,"regen":0.5,"stamina_regen":8.0,"parry_time":0.04,"dodge":0.11,"weapon":12})
	sim.update_stats(stats)
	sim.update_stats(stats)
	check(p.hp == p.max_hp - 10.0 and p.weapon == 12, "Extended gear IDs and no free healing")
	var start: Vector2 = p.pos
	sim.tick(1.0, {"move":Vector2.RIGHT})
	check(absf(start.distance_to(p.pos) - Data.HEROES.knight.speed - 5.0) < 0.01, "Armor speed applied once")
	check(is_equal_approx(p.hp, p.max_hp - 10.0 + Data.REGEN_PLAYER + 0.5), "Armor regeneration")
	check(is_equal_approx(p.stamina, Data.STAMINA_REGEN + 8.0), "Armor stamina regeneration")
	sim.tick(DT, {"parry":true})
	check(is_equal_approx(p.parry, Data.PARRY_TIME + 0.04), "Armor parry duration")
	sim.tick(DT, {"dodge":true, "move":Vector2.LEFT})
	check(is_equal_approx(p.dodge_cd, Data.DODGE_COOLDOWN - 0.11), "Armor dodge cooldown")
	sim.update_stats(Data.HEROES.knight)
	check(p.speed == Data.HEROES.knight.speed and p.regen == Data.REGEN_PLAYER, "Removing armor clears its bonuses")
