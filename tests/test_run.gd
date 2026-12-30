extends SceneTree
## Quick integration path. Isolate transitions by arranging the rooms and final hit.
## Full navigation and unmodified battles live in the pilot tests.
const Profile = preload("res://core/profile.gd")
const Run = preload("res://core/run.gd")

func _gates_and_reward(run):
	var p=run.profile
	var sim=run.battle
	var keys:int=p.keys
	var before:int=run.chests.size()
	for gate in run.map.doors:
		sim.player.pos=gate.approach
		assert(run.target().locked)
		run.interact()
		assert(not gate.open)
		var m:Dictionary=sim.enemies.filter(func(a):return a.gate==gate.id).front()
		sim.hurt_mob(m,10000,sim.player.pos,0,0)
		run.tick(0.02,{})
		assert(run.drops.size()==1 and run.drops[0].gate==gate.id)
		sim.player.pos=run.drops[0].pos
		p.prefs.auto=gate.id!=1
		run.tick(0.02,{"interact":not p.prefs.auto})
		assert(gate.id in run.gate_keys and p.keys==keys and not run.has_key)
		sim.player.pos=gate.approach
		run.interact()
		assert(gate.open and run.gate_keys.is_empty() and not run.reward_spawned)
	assert(run.chests.size()==before)
	for m in sim.enemies:
		if not m.boss: sim.hurt_mob(m,9999,sim.player.pos,0,0)
	run.tick(0.02,{})
	assert(run.reward_spawned and run.remaining()==0 and run.chests.size()==before+1)
	assert(run.chests.back().special and not run.map.boss_room.has_point(run.chests.back().pos))
	sim.player.pos=run.map.reward_pos
	run.tick(0.02,{"interact":true})
	assert(run.chests.back().open and run.drops.back().count==3 and run.drops.back().kind=="weapon")
	run.tick(0.02,{})
	assert(run.chests.size()==before+1 and p.heroes[run.hero].gear.weapon[3]==0)
	assert(p.heroes[run.hero].gear.armor[3]==0)
	assert(p.keys==keys and not run.has_key)
	run.drops.clear()

func _init():
	for hero in Profile.Heroes:
		var p = Profile.new()
		p.keys = p.Eco.price(hero)
		if p.keys: assert(p.unlock(hero))
		var run = Run.new(p,hero,2323)
		var count := 0
		for level in range(1,6):
			var b = run.battle
			assert(run.level==level and p.keys==level-1)
			p.prefs.auto=false
			b.player.pos=run.chests[0].pos
			run.tick(0.02,{"interact":true})
			assert(run.chests[0].open and run.drops.size()==1)
			run.tick(0.02,{})
			assert(run.drops.size()==1)
			run.tick(0.02,{"interact":true})
			run.tick(0.02,{"interact":true})
			assert(run.drops.is_empty())
			b.player.pos=run.map.exit
			run.tick(0.02,{"interact":true})
			assert(run.level==level and run.result=="")
			_gates_and_reward(run)
			p.prefs.auto=false
			b.boss.hp=1
			b.player.pos=b.boss.pos-Vector2(16,0)
			for i in 30:
				run.tick(1.0/60,{"attack":true,"aim":Vector2.RIGHT})
				if b.boss.hp<=0: break
			assert(b.boss.hp<=0 and run.drops.size()==1 and p.keys==level-1)
			b.player.pos=run.map.exit
			run.tick(0.02,{"interact":true})
			assert(run.level==level and run.result=="")
			b.player.pos=run.drops[0].pos
			p.prefs.auto=level!=2
			run.tick(0.02,{"interact":level==2})
			assert(p.keys==level and run.drops.is_empty())
			b.player.pos=run.map.exit
			run.tick(0.02,{"interact":true})
			assert(run.in_portal and run.floor_stats.kills==run.map.spawns.size())
			assert(run.floor_stats.chests==2 and run.result=="")
			var time:float=run.elapsed
			run.tick(1.0,{"move":Vector2.RIGHT,"interact":true})
			assert(run.elapsed==time and run.in_portal and run.battle==b)
			run.resume_room()
			run.tick(0.02,{"interact":true})
			assert(run.in_portal and p.keys==level and b.player.pos==run.map.exit)
			run.tick(0.0,{"proceed":true})
			assert(not run.in_portal)
			count+=1
		assert(run.result=="victory" and p.wins==1 and count==5)
		var again = Run.new(p,hero,57)
		again.battle.player.hp=1
		assert(p.drink(hero,again.battle.player)>0)
		var snapshot = p.heroes.duplicate(true)
		again._drop({"kind":"coin","count":999},again.map.exit)
		again.battle.hurt_player(500)
		again.tick(0.02,{})
		assert(again.result=="defeat" and p.coins<999 and p.keys==5 and p.heroes==snapshot)
	var debug=Profile.new()
	debug.prefs.hard=true
	var fifth=Run.new(debug,"archer",1234,5)
	debug.prefs.hard=false
	assert(fifth.level==5 and fifth.hard and fifth.bosses==0)
	for floor_id in range(1,6):
		var duel=Run.new(debug,"mage",194,floor_id,true)
		duel.tick(0.02,{})
		assert(duel.battle.in_boss and duel.battle.enemies.size()==1 and duel.chests.is_empty())
		assert(duel.battle.boss.kind==Run.FLOORS[floor_id-1].boss)
		duel.battle.hurt_player(11)
		duel.tick(0.02,{})
		assert(duel.floor_stats.damage==11-duel.battle.player.armor)
	var secret=Run.new(debug,"mage",711)
	secret.battle.player.pos=secret.secret_door
	assert(secret.target().action=="secret")
	secret.tick(0.02,{"interact":true})
	assert(secret.events.any(func(e):return e.type=="secret"))
	_full_bag()
	print("PASS twelve heroes, 60 floors, three gates each, relics, defeat and replay")
	quit()

func _full_bag():
	var p:=Profile.new()
	var run:=Run.new(p,"knight",711)
	for form in p.Eco.COMMON+p.Eco.RARE:
		if p.owned("knight","armor").size()==p.Eco.CAPACITY: break
		p.collect("knight",{"kind":"armor","count":form})
	var pos:Vector2=run.battle.player.pos
	run._drop({"kind":"armor","count":3},pos)
	run._drop({"kind":"door_key","count":1,"gate":0},pos)
	p.prefs.auto=false
	run.interact()
	assert(0 in run.gate_keys and run.drops.size()==1 and run.target().action=="full")
	p.prefs.auto=true
	run.tick(0.02,{})
	assert(run.drops.size()==1)
	p.sell_gear("knight","armor",1)
	run.tick(0.02,{})
	assert(run.drops.is_empty() and p.heroes.knight.gear.armor[3]==0)
