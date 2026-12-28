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
	print("PASS all screens and floor variants")
	quit()
