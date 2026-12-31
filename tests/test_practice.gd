extends SceneTree
## Exercise every destination on fresh layouts, then keep playing the same run.
const Profile = preload("res://core/profile.gd")
const Run = preload("res://core/run.gd")
const Practice = preload("res://core/practice.gd")
const Map = preload("res://dungeon/map.gd")

func _init():
	var args := OS.get_cmdline_user_args()
	var seeds := 3 if args.is_empty() else maxi(1, int(args[0]))
	for i in seeds:
		var profile := Profile.new()
		profile.prefs.hard = i % 2 == 1
		profile.prefs.auto = i % 3 == 0
		profile.coins = 123
		profile.keys = 4
		profile.wins = 2
		var layout := hash(["practice", i])
		for level in range(1, 6):
			_rooms(profile, layout, level)
			_gates(profile, layout, level)
			_fights(profile, layout, level)
			_portal(profile, layout, level)
		_escape(profile, layout)
		_other(profile, layout)
		assert(profile.coins == 123 and profile.keys == 4 and profile.wins == 2)
		assert(profile.path.is_empty())
	print("PASS practice • every floor, room, gate, fight, portal and ending over %d seeds" % seeds)
	quit()

func _safe(r: Run):
	var player: Dictionary = r.battle.player
	assert(r.map.walkable(player.pos, player.radius))
	assert(not r.map.path(r.map.start, player.pos).is_empty())
	for mob in r.battle.enemies:
		assert(player.pos.distance_to(mob.pos) > player.radius + mob.radius)

func _carriers(r: Run):
	for door in r.map.doors:
		var count := 0
		for mob in r.battle.enemies:
			if mob.gate == door.id: count += 1
		assert(count == int(not door.open and door.id not in r.gate_keys))

func _rooms(p: Profile, layout: int, level: int):
	var size: int = Run.FLOORS[level-1].rooms
	for index in size:
		var r := Run.new(p, "knight", layout, level)
		assert(Practice.prepare(r, "room", index) == "play")
		_safe(r)
		_carriers(r)
		assert(r.room == index and index in r.visits)
		if index==0:
			for gate in r.map.doors:
				var next:Vector2=gate.pos+(gate.pos-gate.approach)
				assert(r.map.tiles[Map.cell_at(next)]>0)
		assert(r.map.tiles[Map.cell_at(r.battle.player.pos)] == index)
		assert(r.gate_keys.is_empty() and not r.boss_only)
		r.tick(0.016, {})
		assert(r.battle.in_boss == (index == size - 1))

func _gates(p: Profile, layout: int, level: int):
	for index in 3:
		var r := Run.new(p, "knight", layout, level)
		assert(Practice.prepare(r, "gate", index) == "play")
		_safe(r)
		_carriers(r)
		for gate in r.map.doors: assert(gate.open == (gate.id < index))
		var target := r.target()
		assert(target.action == "gate" and target.idx == index and not target.locked)
		r.tick(0.016, {"interact":true})
		assert(r.map.doors[index].open and r.gate_keys.is_empty())
		_carriers(r)
	var relic := Run.new(p, "knight", layout, level)
	assert(Practice.prepare(relic, "relic") == "play")
	_safe(relic)
	assert(relic.remaining() == 0 and relic.reward_spawned and relic.battle.boss.hp > 0)
	assert(relic.target().action == "chest" and relic.chests[relic.target().idx].special)
	relic.tick(0.016, {"interact":true})
	assert(relic.drops.size() == 2 and relic.floor_stats.chests == 1)
	for item in relic.drops: assert(item.count == 3)

func _fights(p: Profile, layout: int, level: int):
	for kind in ["level", "arena", "fierce"]:
		var r := Run.new(p, "knight", layout, level, kind != "level")
		assert(Practice.prepare(r, kind) == "play")
		_safe(r)
		assert(r.battle.player.pos == r.map.start)
		var boss: Dictionary = r.battle.boss
		assert(boss.hp == boss.max_hp * (0.5 if kind == "fierce" else 1.0))
		if kind == "fierce":
			assert(r.battle.in_boss)
			r.battle.hurt_mob(boss, boss.max_hp, r.battle.player.pos, 0, 0)
			r.tick(0.016, {})
			assert(r.bosses == 1 and not r.escaping)

func _portal(p: Profile, layout: int, level: int):
	var r := Run.new(p, "knight", layout, level)
	assert(Practice.prepare(r, "portal") == "portal")
	assert(r.in_portal and r.has_key and r.bosses == 1 and r.kills == 1)
	assert(r.drops.is_empty() and r.battle.player.pos == r.portal_pos())
	var time := r.clock
	r.tick(1.0, {})
	assert(r.clock == time)
	r.resume_room()
	assert(r.target().action == "exit")
	r.tick(0.016, {"interact":true})
	assert(r.in_portal)
	r.tick(0.016, {"proceed":true})
	if level == 5:
		assert(r.result == "victory" and p.wins == 3)
		p.wins -= 1 # A real Continue action counts in this disposable profile.
	else:
		assert(r.level == level + 1 and r.result == "" and not r.has_key)
		assert(not r.in_portal and r.battle.player.pos == r.map.start)

func _escape(p: Profile, layout: int):
	for i in Run.FLOORS[-1].rooms:
		var chase:=Run.new(p,"knight",layout,5)
		assert(Practice.prepare(chase,"swarm",i)=="play")
		assert(chase.room==i and chase.escaping and chase.has_key)
		assert(chase.battle.enemies.is_empty() and not chase.rifts.is_empty())
		for rift in chase.rifts:
			assert(rift.pos.distance_to(chase.battle.player.pos)<350)
		assert((chase.target().get("action","")=="exit")==(i==0))
		_safe(chase)
	var r := Run.new(p, "knight", layout, 5)
	assert(Practice.prepare(r, "escape") == "play")
	_safe(r)
	assert(r.escaping and not r.in_portal and r.has_key and r.drops.is_empty())
	assert(r.map.boss_room.has_point(r.battle.player.pos) and r.battle.boss.hp == 0)
	assert(r.portal_pos() == r.map.start and not r.escape_direction().is_zero_approx())
	for gate in r.map.doors: assert(gate.open)
	assert(not r.rifts.is_empty())
	for frame in 100: r.tick(1.0 / 60, {})
	assert(r.battle.enemies.any(func(m): return m.get("pursuer", false)))
	r.battle.player.pos = r.map.start
	r.tick(0.016, {"interact":true})
	assert(r.in_portal and r.floor_stats.escape_time > 1.55)

func _other(p: Profile, layout: int):
	var secret := Run.new(p, "knight", layout)
	assert(Practice.prepare(secret, "secret") == "secret")
	_safe(secret)
	assert(secret.target().action == "secret")
	var win := Run.new(p, "knight", layout, 5)
	assert(Practice.prepare(win, "victory") == "summary" and win.result == "victory")
	var death := Run.new(p, "knight", layout, 2)
	assert(Practice.prepare(death, "defeat") == "summary" and death.result == "defeat")
	assert(death.battle.player.hp == 0 and death.damage_taken > 0)
	var blocked := Run.new(p, "knight", layout, 5)
	p.path = "memory-only"
	assert(Practice.prepare(blocked, "escape") == "play")
	p.path = ""
	assert(not blocked.escaping and blocked.battle.player.pos == blocked.map.start)
