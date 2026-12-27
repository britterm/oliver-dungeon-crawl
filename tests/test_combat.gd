extends SceneTree
## Small live simulation fixtures in a generated entry chamber.

const Battle := preload("res://combat/battle.gd")
const Data := preload("res://combat/roster.gd")
const Map := preload("res://dungeon/map.gd")
const Vitals := preload("res://combat/vitals.gd")
const DT := 1.0 / 60.0
var fixture := Map.new()
var checks := 0
var failures := 0

func _init() -> void:
	fixture.generate(313, 1)
	_motion()
	_health()
	_equipment()
	_halos()
	_attacks()
	_projectiles()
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

func _ai() -> void:
	for kind in Data.MONSTERS:
		if Data.MONSTERS[kind].role == "boss":
			continue
		var sim = make(kind, "knight", 140.0)
		var warned := false
		for i in 300:
			sim.tick(DT, {})
			if not sim.warnings.is_empty():
				warned = true
			if sim.player.hp < sim.player.max_hp:
				break
		check(warned and sim.player.hp < sim.player.max_hp, kind + " warns and connects")

func _bosses() -> void:
	for kind in ["frog","mushroom","dragon"]:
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
