extends RefCounted
## Opt-in, read-only snapshot for browser automation. No input or save mutation.
static func publish(game):
	var d:={"debug":game.debug_mode,"hard":game.profile.prefs.hard,"screen":game.screen,"hero":game.hero,"coins":game.profile.coins,"keys":game.profile.keys,
		"auto":game.profile.prefs.auto,"music":game.profile.prefs.music,"mute":game.profile.prefs.mute,
		"gear":game.profile.heroes[game.hero],"demo":game.pilot!=null,"track":game.sound.current}
	if game.debug_mode:
		d.practiceSeed=game.practice_seed
		d.jump=game.last_jump
		if game.screen in ["levels","rooms"]:
			d.picks={}
			for zone in game.ui.zones:
				var pos:Vector2=zone.r.get_center()
				d.picks[zone.id]=[pos.x,pos.y]
	var run=game.run
	if run:
		var a:Dictionary=run.battle.player
		var marks:Array=run.battle.warnings
		var warning:Dictionary={} if marks.is_empty() else marks[0]
		d.merge({"warningCount":marks.size(),"warningProgress":warning.get("progress",0.0),
			"warningKind":warning.get("type",""),"warningElement":warning.get("element",""),
			"room":run.room,"bossMax":run.battle.boss.max_hp})
		if game.screen=="secret":
			d.merge({"secretX":game.secret_pos.x,"secretY":game.secret_pos.y,
				"walking":not game.secret_move.is_zero_approx(),"facing":game.secret_facing.x})
		var chest:Dictionary=run.chests[0] if not run.chests.is_empty() else {"pos":Vector2.ZERO,"open":false}
		d.merge({"bossOnly":run.boss_only,"report":run.floor_stats,"portal":run.in_portal,
			"mapAllowed":not run.hard and not run.boss_only,"bossHp":run.battle.boss.hp,
			"bossX":run.battle.boss.pos.x,"bossY":run.battle.boss.pos.y,
			"exitX":run.portal_pos().x,"exitY":run.portal_pos().y,"hasKey":run.has_key,
			"startX":run.map.start.x,"startY":run.map.start.y,"escaping":run.escaping,
			"rifts":run.rifts.size(),"pursuers":run.battle.enemies.filter(func(m):return m.get("pursuer",false)).size() if run.escaping else 0})
		d.merge({"hp":a.hp,"max":a.max_hp,"x":a.pos.x,"y":a.pos.y,"dodge":a.dodge_cd,
			"mode":a.mode,"swing":a.swing,"charge":a.charge,"cooldown":a.cooldown,
			"stamina":a.stamina,"parry":a.parry_cd,"hardRun":run.hard,
			"minimap":not run.hard and not run.boss_only and not run.battle.in_boss and game.screen=="play",
			"gates":run.map.doors.filter(func(x):return x.open).size(),"reward":run.reward_spawned,
			"floor":run.level,"time":run.elapsed,"boss":run.battle.in_boss,"kills":run.kills,
			"defeated":run.bosses,"result":run.result,"opened":chest.open,"levelTime":run.clock,
			"chestX":chest.pos.x,"chestY":chest.pos.y,"drops":run.drops.size(),"target":run.target().get("action","")})
	JavaScriptBridge.eval("window.oliverState="+JSON.stringify(d)+";void 0",true)
