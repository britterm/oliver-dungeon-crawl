extends SceneTree
const Game = preload("res://main.gd")

func _initialize():
	_exercise.call_deferred()

func _exercise():
	var g=Game.new()
	g.profile=g.Profile.new()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	for screen in ["title","select","unlock","shop","sell","levels","controls","settings"]:
		g.change(screen)
		await process_frame
		await process_frame
		assert(g.ui.zones.size()>0)
	g.profile.coins=510
	g.profile.keys=90
	for id in g.profile.heroes:
		g.hero=id
		g.change("select")
		if not g.profile.heroes[id].open:g.action("open")
		g.profile.prefs.hard=id!="knight"
		g.action("start")
		await process_frame
		for level in 5:
			if level>0:
				g.run._next()
				g.world.enter(g.run)
			for screen in ["play","map","bag","pause","leave","summary"]:
				g.change(screen)
				g.world.advance(0.02)
				await process_frame
				await process_frame
			g.change("play")
			var drawn:={}
			for spawn in g.run.map.spawns:
				if spawn.halo not in drawn or spawn==g.run.map.spawns[-1]:
					drawn[spawn.halo]=true
					g.run.battle.player.pos=spawn.pos
					g.run.tick(0.03,{"attack":true,"aim":Vector2.RIGHT})
					g.world.camera=spawn.pos
					g.world.advance(0.02)
					await process_frame
			g.action("bag")
			g.action("toggle/auto")
			g.action("drink")
		g.action("title")
	# Enter the real portal, trade and return to the original live arena.
	g.hero="knight"
	g.profile.coins=1000
	g.profile.prefs.hard=false
	g.profile.prefs.auto=true
	g.start(1,true)
	var sim=g.run.battle
	var entry:Vector2=sim.player.pos
	sim.player.pos=g.run.map.center(g.run.map.doors[-1].cells[0])
	assert(g.run.target().is_empty())
	sim.player.pos=entry
	g._step(0.02,{},false)
	sim.hurt_mob(sim.boss,10000,sim.player.pos,0,0)
	g._step(0.02,{},false)
	sim.player.pos=sim.boss.pos
	g._step(0.02,{},false)
	sim.player.pos=g.run.map.exit
	g._step(0.02,{"interact":true},false)
	assert(g.screen=="portal" and g.run.in_portal)
	assert(g.run.floor_stats.kills==1 and g.run.kills==1)
	await process_frame
	await process_frame
	g.action("sell")
	g.action("buy/potion/0")
	g.action("browse/buy")
	g.action("buy/armor/4")
	g.action("buy/weapon/5")
	await process_frame
	await process_frame
	assert(g.profile.coins==702)
	g.action("browse/sell")
	g.action("inspect/weapon/5")
	g.action("offer")
	await process_frame
	await process_frame
	g.action("sell_piece")
	assert(g.screen=="sell" and g.profile.coins==720 and g.profile.heroes.knight.gear.weapon[5]==-1)
	g.action("back")
	assert(g.screen=="portal")
	g.action("shop")
	g.action("hero/mage")
	assert(g.hero=="knight")
	var before:float=sim.player.max_hp
	var hp:float=sim.player.hp
	g.action("train/max_hp")
	assert(sim.player.max_hp==before+12 and sim.player.hp==hp)
	g.action("back")
	g.action("back")
	assert(g.screen=="play" and g.run.battle==sim and sim.player.pos==g.run.map.exit)
	g._step(0.02,{"interact":true},false)
	g.action("proceed")
	assert(g.run.result=="victory" and g.profile.wins==0)
	g.change("title")
	g.profile.prefs.hard=true
	g.start()
	g.action("map")
	assert(g.screen=="play")
	g.action("pause")
	g.action("map")
	assert(g.screen=="pause")
	g.action("back")
	g.run.battle.player.pos=g.run.secret_door
	g._step(0.02,{"interact":true},false)
	assert(g.screen=="secret")
	await process_frame
	await process_frame
	g.action("back")
	g.run.battle.hurt_player(99999)
	g._step(0.02,{},false)
	g.change("portal")
	assert(g.run.result=="defeat" and g.screen!="portal")
	print("PASS all screens, gear exchange, return portal, hard map lock and secrets")
	quit()
