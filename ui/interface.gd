extends "res://ui/gear.gd"
const Secret = preload("res://ui/secret.gd")

func _draw():
	zones.clear()
	p=game.profile
	run=game.run
	hero=game.hero
	t=game.now
	if not run:backdrop()
	elif game.screen not in ["play","ending"]:box(0,0,960,540,Color("07091abe"))
	match game.screen:
		"title":title()
		"select","unlock","shop":heroes()
		"sell":market()
		"portal":floor_report()
		"secret":Secret.paint(self,game.secret_pos,game.secret_move,game.secret_facing)
		"confirm_sale":confirm_sale()
		"levels":levels()
		"rooms":rooms()
		"settings":settings()
		"controls":controls()
		"pause":pause()
		"leave":leave()
		"summary":summary()
		"bag":inventory()
		"map":map_page()
		"play":hud()
		"ending":box(0,0,960,540,Color(0.04,0.04,0.13,0.77-game.ending))
	if game.note_time>0:
		var y:=420 if game.screen=="play" else (60 if game.screen in ["sell","bag"] else 86)
		panel(296,y-17,368,34,NIGHT,MINT)
		txt(game.note,480,y,15,TEXT,true)
	if p.save_error:
		txt("Could not save. Check browser storage.",480,523,14,ROSE,true,false,4)

func hud():
	var sim=run.battle
	var a:Dictionary=sim.player
	var h:Dictionary=p.heroes[hero]
	var spec:Dictionary=Data.HEROES[hero]
	var b:Dictionary=sim.boss
	if a.flash>0:
		for i in 7:
			draw_rect(SCREEN.grow(-i*3),Color(1,0.2,0.3,a.flash*(0.28-i*0.036)),false,4)
	panel(16,15,239,85,Color("16162feb"))
	game.sprites.portrait(self,hero,Vector2(43,45),1.33,t,h.worn.weapon,h.worn.armor)
	label(hero.capitalize(),78,34,23,LIGHT,false)
	txt("%d / %d"%[ceili(a.hp),int(a.max_hp)],202,34,14,TEXT,true)
	bar(79,53,157,12,a.hp/a.max_hp,ROSE if a.hp/a.max_hp>0.3 else Color("ef3b39"))
	label("Sprint",79,80,16,GOLD if a.exhausted else MINT,false)
	bar(124,76,112,8,a.stamina/100.0,GOLD if a.exhausted else MINT)
	label("Parry",47,79,16,GOLD if a.parry_cd<=0 else FAINT)
	bar(30,89,34,4,1-a.parry_cd/Data.PARRY_COOLDOWN,GOLD)
	wallet(792,15)
	if a.ailment_time>0 and not a.ailment.is_empty():
		var hint:String={"spore":"Spores  /  Less healing","fire":"Burning","tide":"Soaked  /  Slowed","star":"Star drain"}[a.ailment]
		var tint:Color={"spore":MINT,"fire":Color("ff9e58"),"tide":Color("8df2ff"),"star":Color("e5afff")}[a.ailment]
		slab(Rect2(18,108,235,26),Color(NIGHT,0.85))
		txt("%s   %.1fs"%[hint,a.ailment_time],135,121,15,tint,true)
	if sim.in_boss:
		panel(283,15,394,60,NIGHT,ROSE)
		Icon.icon(self,"crown",Vector2(307,34),1.1)
		label(run.boss_name(),330,34,25,LIGHT,false)
		txt("%d / %d"%[ceili(b.hp),b.max_hp],604,34,15,TEXT,true)
		bar(302,52,356,10,b.hp/b.max_hp,Color("de4963"))
	else:
		if run.escaping:
			_escape_hud(a.pos)
		else:
			slab(Rect2(337,11,286,60),Color("111229ce"))
			txt("%d    /    %s"%[run.level,Floors[run.level-1].name],480,30,26,LIGHT,true,true,5)
			txt(run.objective(),480,55,15,GOLD,true,false,4)
		if not run.hard and not run.boss_only:
			panel(804,62,140,98,Color("14152ee8"))
			_chart(Vector2(809,67),1.0,false)
			txt("Map  [M]",875,174,13,FAINT,true,false,4)
		elif run.hard: txt("HARD MODE",869,72,15,ROSE,true,false,4)
		if b.hp>0 and b.hp<b.max_hp:
			txt("Boss healing   %d%%"%ceili(100*b.hp/b.max_hp),480,81,15,MINT,true,false,4)
	panel(16,477,217,47)
	Icon.icon(self,"potion",Vector2(38,500),1.45)
	label(h.potion,60,500,26,LIGHT,false)
	txt("H   /   Bag  [Tab]",154,501,15,TEXT,true)
	panel(713,477,231,47)
	var text:String="Q   "+spec.special
	if a.cooldown>0:text+="   %.1fs"%a.cooldown
	elif a.charge>=1:text="Release Q!"
	elif a.charge>0:text="Charging..."
	label(text,828,493,22,GOLD if a.charge>0 else LIGHT)
	var v:float=a.charge if a.charge>0 else 1-a.cooldown/Data.SPECIAL_COOLDOWN
	bar(728,509,200,6,v,GOLD if a.charge else MINT)
	if a.dodge_cd>0:
		var at:Vector2=(a.pos-game.world.focus)*1.5
		bar(at.x-20,at.y+32,40,3,1-a.dodge_cd/a.dodge_delay,Color("7ecbff"))
	var target:Dictionary=run.target()
	if game.pilot:
		panel(261,479,435,43)
		txt("Demo     Hold Shift to speed up     Esc to leave",478,500,15,GOLD,true)
		return
	if not target.is_empty():
		panel(309,364,342,38,NIGHT,GOLD)
		label(("" if target.get("locked",false) else "[F]   ")+target.hint,480,383,23,GOLD)
	elif run.clock<8 and run.room==0:
		panel(251,476,457,49,Color("15152fe0"))
		txt("Shift   Sprint     Tap Shift again or Space   Dodge",478,489,15,LIGHT,true,false,5)
		txt("F   Open chest      Click   Attack      Hold Q to charge",478,513,14,FAINT,true,false,5)
	elif run.escaping:
		txt("Dodge the pink rifts. Follow the gold arrows.",480,504,16,GOLD,true,false,4)
	elif run.has_key and not sim.in_boss:
		var exit_pos:Vector2=(run.portal_pos()-game.world.focus)*1.5
		if not Rect2(45,70,870,390).has_point(exit_pos):
			txt("Portal  "+_compass(run.portal_pos()-a.pos),480,504,17,GOLD,true,false,4)
	elif run.clock<28:
		txt("Right click   Parry      /      Esc   Pause & controls",480,505,14,FAINT,true,false,4)
	if not run.boss_only and run.clock<2.6 and run.level>1 and run.room==0:
		var alpha:=minf(1.0,(2.6-run.clock)*2.0)
		slab(Rect2(302,128,356,55),Color(NIGHT,0.88*alpha))
		label("Floor %d    /    %s"%[run.level,Floors[run.level-1].name],480,154,29,Color(GOLD,alpha))
	var point:=get_local_mouse_position().round()
	for vdir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		draw_line(point+vdir*3,point+vdir*10,INK,4)
		draw_line(point+vdir*4,point+vdir*9,GOLD if Input.is_action_pressed("second") else LIGHT,2)
	box(point.x-1,point.y-1,3,3,GOLD)

func _escape_hud(pos:Vector2):
	panel(302,15,356,62,Color("28172f"),Color("f67591"))
	label("ESCAPE    /    "+elapsed(run.floor_stats.escape_time),480,33,26,Color("ff96a8"))
	var goal:Vector2=run.portal_pos() if run.has_key else run.battle.boss.pos
	var near:bool=pos.distance_to(goal)<53 and run.map.clear(pos,goal)
	var hint:="Return to the starting room" if run.has_key else "Grab the Star Eater’s key"
	if near:hint="Use F to reach the surface" if run.has_key else "Take the key with F"
	txt(hint,480,57,16,GOLD,true)
	if near: return
	# Guide around walls, including in hard mode without a map.
	var dir:Vector2=run.escape_direction()
	if dir.is_zero_approx(): return
	var side:=dir.orthogonal()
	for i in 2:
		var tip:Vector2=(pos-game.world.focus)*1.5+dir*(64+4*sin(t*6)-i*11)
		var arrow:=PackedVector2Array([tip-dir*7-side*8,tip,tip-dir*7+side*8])
		draw_polyline(arrow,INK,7)
		draw_polyline(arrow,GOLD if i==0 else Color("f1994a"),3)

func _compass(v:Vector2)->String:
	return ["east","southeast","south","southwest","west","northwest","north","northeast"][posmod(roundi(v.angle()/(PI/4)),8)]
