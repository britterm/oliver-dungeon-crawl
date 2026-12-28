extends "res://ui/chart.gd"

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
		"select","unlock","shop","sell":heroes()
		"levels":levels()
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
		var x:=82+n*438
		var width:=420 if n==0 else 358
		var idx:int=h.worn[slot]
		label(slot.capitalize(),x,166,25,GOLD,false)
		for i in Eco.GEAR[slot].size():
			var y:int=184+i*46
			var owned:bool=h.gear[slot][i]>=0
			var worn:bool=idx==i
			var row:=Rect2(x,y,width,42)
			var hot:=lit("equip/%s/%d"%[slot,i],row,owned and not worn)
			slab(row,Color("224153") if worn else (RIM if hot else SLATE))
			if not owned:
				txt("Clear a floor for this relic" if i==3 else "Undiscovered",x+13,y+21,15,GOLD if i==3 else FAINT)
				continue
			var name_:String=Eco.label(hero,slot,i)
			if h.gear[slot][i]>0: name_+=" +%d"%h.gear[slot][i]
			var unique:bool=slot=="weapon" and i>0
			txt(name_,x+13,y+(12 if unique else 21),15,MINT if worn else TEXT)
			if unique:txt(Eco.RELICS[hero][i-1].desc,x+13,y+30,14,FAINT)
			var delta:int=p.bonus(hero,slot,i)-p.bonus(hero,slot,idx)
			var diff:="Equip   %s%d"%["+" if delta>=0 else "",delta]
			txt("Equipped" if worn else diff,x+width-57,y+(12 if unique else 21),14,MINT if worn or delta>=0 else ROSE,true)
		var maxed:bool=h.gear[slot][idx]>=Eco.MAX_PLUS
		var title_:String="Improve  +%d"%Eco.PLUS[slot]
		button("temper/"+slot,"Maxed" if maxed else title_,x,378,158,34,false,h[reagent]>0 and not maxed)
		Icon.icon(self,reagent,Vector2(x+186,394))
		txt(quantity(h[reagent],reagent),x+205,394,15,TEXT)
		if n==1:txt("Improve the equipped item with one supply.",x+2,343,14,FAINT)
	button("drink","Drink   +%d HP   [H]"%Eco.HEAL,82,441,228,38,false,h.potion>0 and a.hp<a.max_hp)
	button("toggle/auto","Auto-pickup   "+("On" if p.prefs.auto else "Off"),343,441,255,38)
	button("play","Return   [Tab]",632,441,246,38,true)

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
	game.sprites.portrait(self,hero,Vector2(43,45),1.33,t,h.worn.weapon)
	label(hero.capitalize(),78,34,23,LIGHT,false)
	txt("%d / %d"%[ceili(a.hp),int(a.max_hp)],202,34,14,TEXT,true)
	bar(79,53,157,12,a.hp/a.max_hp,ROSE if a.hp/a.max_hp>0.3 else Color("ef3b39"))
	label("Sprint",79,80,16,GOLD if a.exhausted else MINT,false)
	bar(124,76,112,8,a.stamina/100.0,GOLD if a.exhausted else MINT)
	label("Parry",47,79,16,GOLD if a.parry_cd<=0 else FAINT)
	bar(30,89,34,4,1-a.parry_cd/Data.PARRY_COOLDOWN,GOLD)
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
		if not run.hard:
			panel(804,62,140,98,Color("14152ee8"))
			_chart(Vector2(809,67),1.0,false)
			txt("Map  [M]",875,174,13,FAINT,true,false,4)
		else: txt("HARD    /    Map  [M]",869,72,15,ROSE,true,false,4)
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
		panel(309,364,342,38,NIGHT,GOLD)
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
		txt("Right click   Parry      /      Esc   Pause & controls",480,505,14,FAINT,true,false,4)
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
