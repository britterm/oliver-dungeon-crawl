extends "res://ui/menus.gd"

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
		var y:=420 if game.screen=="play" else (80 if game.screen=="bag" else 86)
		panel(296,y-17,368,34,NIGHT,MINT)
		txt(game.note,480,y,15,TEXT,true)
	if p.save_error:
		txt("Could not save. Check browser storage.",480,523,14,ROSE,true,false,4)

func inventory():
	var h:Dictionary=p.heroes[hero]
	var a:Dictionary=run.battle.player
	panel(51,35,858,470)
	label("Inventory",480,75,42)
	label(hero.capitalize(),83,77,31,MINT,false)
	wallet(729,59)
	Icon.icon(self,"heart",Vector2(93,125),1.35)
	var health:="%d / %d HP"%[ceili(a.hp),a.max_hp]
	txt(health,118,125,16,LIGHT)
	Icon.icon(self,"weapon",Vector2(308,125),1.25)
	txt("%d damage"%a.damage,332,125,16,LIGHT)
	Icon.icon(self,"armor",Vector2(529,125),1.4)
	txt("%d armor"%a.armor,555,125,16,LIGHT)
	Icon.icon(self,"potion",Vector2(736,125),1.4)
	txt(quantity(h.potion,"potion"),762,125,16,LIGHT)
	for n in 2:
		var slot:String=["weapon","armor"][n]
		var reagent:String=["whetstone","rivet"][n]
		var x:=82+n*411
		var idx:int=h.worn[slot]
		label(slot.capitalize(),x,172,25,GOLD,false)
		for i in Eco.FORMS.size():
			var y:=195+i*44
			var owned:bool=h.gear[slot][i]>=0
			var worn:bool=idx==i
			var hot:=lit("equip/%s/%d"%[slot,i],Rect2(x,y,384,37),owned and not worn)
			slab(Rect2(x,y,384,37),Color("224153") if worn else (RIM if hot else SLATE))
			if not owned:
				txt("Undiscovered",x+13,y+18,15,FAINT)
				continue
			var name_:String=Eco.label(hero,slot,i)
			if h.gear[slot][i]>0: name_+=" +%d"%h.gear[slot][i]
			txt(name_,x+13,y+18,15,MINT if worn else TEXT)
			var delta:int=p.bonus(hero,slot,i)-p.bonus(hero,slot,idx)
			var diff:="Equip   %s%d"%["+" if delta>=0 else "",delta]
			txt("Equipped" if worn else diff,x+320,y+18,15,MINT if worn or delta>=0 else ROSE,true)
		var maxed:bool=h.gear[slot][idx]>=Eco.MAX_PLUS
		var title_:String="Improve  +%d"%Eco.PLUS[slot]
		button("temper/"+slot,"Maxed" if maxed else title_,x,340,165,34,false,h[reagent]>0 and not maxed)
		Icon.icon(self,reagent,Vector2(x+195,356))
		txt(quantity(h[reagent],reagent),x+217,356,15,TEXT)
	txt("Pick a piece to equip it. Improvements use one whetstone or rivet and stay on that piece.",480,408,15,FAINT,true)
	button("drink","Drink   +%d HP   [H]"%Eco.HEAL,82,441,228,38,false,h.potion>0 and a.hp<a.max_hp)
	button("toggle/auto","Auto-pickup   "+("On" if p.prefs.auto else "Off"),343,441,255,38)
	button("play","Return   [Tab]",632,441,246,38,true)

func _chart(origin:Vector2,size:Vector2,full:bool):
	var dims:=Vector2(26*5,22*4)*32
	var locs:=[]
	for r in run.map.rooms:
		locs.append((origin+r.get_center()/dims*size).round())
	for e in run.map.links:
		var lit_:bool=e.x in run.visits and e.y in run.visits
		draw_line(locs[e.x],locs[e.y],MINT if lit_ else RIM,5 if full else 2)
	for i in locs.size():
		var v:Vector2=locs[i]
		var w:=50 if full else 9
		var h:=29 if full else 6
		var col:=Color("6fa6b6") if i in run.visits else Color("535477")
		if i==locs.size()-1:col=ROSE if not run.has_key else GOLD
		box(v.x-w/2.0-1,v.y-h/2.0-1,w+2,h+2,INK)
		box(v.x-w/2.0,v.y-h/2.0,w,h,col)
		if full:
			if i==locs.size()-1:
				Icon.icon(self,"crown",v,1.45)
			elif i in run.visits:
				for chest in run.chests:
					if run.map.rooms[i].has_point(chest.pos) and not chest.open: Icon.icon(self,"lock",v,1.2)
		elif i==locs.size()-1:diamond(v.x,v.y,3,GOLD)
	var you:Vector2=origin+run.battle.player.pos/dims*size
	diamond(you.x,you.y,9 if full else 5,INK)
	diamond(you.x,you.y,7 if full else 3,Color.WHITE)

func map_page():
	panel(94,29,772,482)
	label(Floors[run.level-1].name,480,71,39)
	_chart(Vector2(145,98),Vector2(670,290),true)
	txt("White diamond = you       Crown = boss       Lock = unopened chest in a visited room",480,404,15,FAINT,true)
	txt("Seed  %d"%run.run_seed,143,463,15,LIGHT)
	txt("%d / %d rooms"%[run.visits.size(),run.map.rooms.size()],689,463,15,LIGHT)
	button("play","Return   [M]",368,442,224,41,true)

func hud():
	var sim=run.battle
	var a:Dictionary=sim.player
	var h:Dictionary=p.heroes[hero]
	var spec:Dictionary=Data.HEROES[hero]
	var b:Dictionary=sim.boss
	if a.flash>0:
		for i in 7:
			draw_rect(SCREEN.grow(-i*3),Color(1,0.2,0.3,a.flash*(0.28-i*0.036)),false,4)
	panel(16,15,239,63,Color("16162feb"))
	game.sprites.portrait(self,hero,Vector2(48,44),1.5,t)
	label(hero.capitalize(),78,34,23,LIGHT,false)
	txt("%d / %d"%[ceili(a.hp),int(a.max_hp)],202,34,14,TEXT,true)
	bar(79,53,157,12,a.hp/a.max_hp,ROSE if a.hp/a.max_hp>0.3 else Color("ef3b39"))
	wallet(792,15)
	if sim.in_boss:
		panel(283,15,394,60,NIGHT,ROSE)
		Icon.icon(self,"crown",Vector2(307,34),1.1)
		label(run.boss_name(),330,34,25,LIGHT,false)
		txt("%d / %d"%[ceili(b.hp),b.max_hp],604,34,15,TEXT,true)
		bar(302,52,356,10,b.hp/b.max_hp,Color("de4963"))
	else:
		slab(Rect2(337,11,286,60),Color("111229ce"))
		txt("%d    /    %s"%[run.level,Floors[run.level-1].name],480,30,26,LIGHT,true,true,5)
		txt(run.objective(),480,55,15,GOLD,true,false,4)
		panel(814,62,130,86,Color("14152ee8"))
		_chart(Vector2(819,67),Vector2(120,76),false)
		txt("Map  [M]",880,162,13,FAINT,true,false,4)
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
		bar(at.x-20,at.y+32,40,3,1-a.dodge_cd/Data.DODGE_COOLDOWN,Color("7ecbff"))
	var target:Dictionary=run.target()
	if game.pilot:
		panel(261,479,435,43)
		txt("Demo     Hold Shift to speed up     Esc to leave",478,500,15,GOLD,true)
		return
	if not target.is_empty():
		panel(347,364,266,38,NIGHT,GOLD)
		label(("" if target.get("locked",false) else "[F]   ")+target.hint,480,383,23,GOLD)
	elif run.clock<8 and run.room==0:
		panel(251,476,457,49,Color("15152fe0"))
		txt("WASD   Move      Shift   Sprint      Space   Dodge",478,489,15,LIGHT,true,false,5)
		txt("F   Open chest      Click   Attack      Hold Q to charge",478,513,14,FAINT,true,false,5)
	elif run.has_key and not sim.in_boss:
		var exit_pos:Vector2=(run.map.exit-game.world.focus)*1.5
		if not Rect2(45,70,870,390).has_point(exit_pos):
			txt("Portal  "+_compass(run.map.exit-a.pos),480,504,17,GOLD,true,false,4)
	elif run.clock<28:
		txt("F   Interact      /      Esc   Pause & controls",480,505,14,FAINT,true,false,4)
	if run.clock<2.6 and run.level>1 and run.room==0:
		var alpha:=minf(1.0,(2.6-run.clock)*2.0)
		slab(Rect2(302,128,356,55),Color(NIGHT,0.88*alpha))
		label("Floor %d    /    %s"%[run.level,Floors[run.level-1].name],480,154,29,Color(GOLD,alpha))
	var point:=get_local_mouse_position().round()
	for vdir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		draw_line(point+vdir*3,point+vdir*10,INK,4)
		draw_line(point+vdir*4,point+vdir*9,GOLD if Input.is_action_pressed("second") else LIGHT,2)
	box(point.x-1,point.y-1,3,3,GOLD)

func _compass(v:Vector2)->String:
	return ["east","southeast","south","southwest","west","northwest","north","northeast"][posmod(roundi(v.angle()/(PI/4)),8)]
