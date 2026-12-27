extends SceneTree
## Quick integration path. Isolate transitions by arranging the rooms and final hit.
## Full navigation and unmodified battles live in the pilot tests.
const Profile = preload("res://core/profile.gd")
const Run = preload("res://core/run.gd")

func _init():
	for hero in Profile.Heroes:
		var p = Profile.new()
		p.keys = p.Eco.price(hero)
		if p.keys: assert(p.unlock(hero))
		var run = Run.new(p,hero,2323)
		var count := 0
		for level in range(1,4):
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
			count+=1
		assert(run.result=="victory" and p.wins==1 and count==3)
		var again = Run.new(p,hero,57)
		again.battle.player.hp=1
		assert(p.drink(hero,again.battle.player)>0)
		var snapshot = p.heroes.duplicate(true)
		again._drop({"kind":"coin","count":999},again.map.exit)
		again.battle.hurt_player(500)
		again.tick(0.02,{})
		assert(again.result=="defeat" and p.coins<999 and p.keys==3 and p.heroes==snapshot)
	print("PASS six hero sessions, three gates, once-only rewards, defeat and replay")
	quit()
