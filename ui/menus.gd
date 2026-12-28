extends "res://ui/kit.gd"

func title():
	var x:=195
	wallet()
	txt("CAPES",x,81,111,Color("76405a"),true,true,9)
	label("CAPES",x,75,111,Color("fff1c7"))
	for side in [-1,1]:
		diamond(x+side*41,132,5,GOLD)
		box(x+side*99-45,131,90,3,Color("de9241"))
	label("&",x,132,51,MINT)
	txt("CATACOMBS",x,192,71,Color("ae4533"),true,true,9)
	label("CATACOMBS",x,186,71,GOLD)
	if game.debug_mode:
		txt("DEBUG    /    Practice without saving",x,229,15,MINT,true,false,4)
	elif p.prefs.hard:
		txt("HARD MODE",x,229,15,ROSE,true,false,4)
	button("select","Play",69,252,252,49,true)
	button("shop","Upgrades",69,314,121,38)
	button("sell","Shop",200,314,121,38)
	button("unlock","Unlocks",69,363,252,38)
	button("controls","How to play",69,412,121,36)
	button("settings","Settings",200,412,121,36)
	txt("A game designed by Oliver",x,493,15,Color("d3d4e7"),true,false,4)

func heroes():
	var shop:bool=game.screen=="shop"
	var sell:bool=game.screen=="sell"
	header("Supply shop" if sell else "Upgrades" if shop else ("Unlocks" if game.screen=="unlock" else "Choose your hero"))
	var h:Dictionary=p.heroes[hero]
	var spec:Dictionary=Data.HEROES[hero]
	var stats:Dictionary=p.stats(hero)
	var i:=0
	for id in Eco.CLASSES:
		var x:=39+(i%4)*121
		var y:=106+int(i/4)*112
		var unlocked:bool=p.heroes[id].open
		var chosen:bool=hero==id
		var hot:=lit("hero/"+id,Rect2(x,y,109,103))
		var tint:Color=Data.HEROES[id].tint
		panel(x,y,109,103,SLATE.lerp(tint,0.17 if chosen else 0.0),GOLD if chosen else (LIGHT if hot else RIM))
		if chosen: diamond(x+11,y+11,4,GOLD)
		game.sprites.portrait(self,id,Vector2(x+54,y+32-(2 if hot else 0)),1.75,t+i*0.55,p.heroes[id].worn.weapon)
		label(id.capitalize(),x+54,y+68,23,tint)
		if unlocked:
			txt(Eco.CLASSES[id][2],x+54,y+87,13,FAINT,true)
		else:
			Icon.icon(self,"lock",Vector2(x+30,y+87),0.85)
			txt("%d keys"%Eco.price(id),x+65,y+87,13,GOLD,true)
		i+=1
	panel(538,106,382,328,NIGHT,Color("9b795f"))
	label(hero.capitalize(),565,139,37,spec.tint,false)
	txt(Eco.CLASSES[hero][1],565,170,16)
	var keys:=["max_hp","damage","armor"]
	if sell:
		for n in 3:
			var y:=214+n*62
			var item:String=Eco.SALES.keys()[n]
			var price:int=Eco.SALES[item]
			Icon.icon(self,item,Vector2(573,y),1.35)
			txt(item.capitalize()+"   x%d"%h[item],597,y-6,15,LIGHT)
			txt("%d coins each"%price,597,y+14,14,GOLD)
			for option in 2:
				var count:int=1 if option==0 else 5
				button("trade/%s/%d"%[item,count],"Sell %d"%count,750+76*option,y-14,70,33,false,h.open and h[item]>=count)
		txt("Coins are shared by all heroes." if h.open else "Unlock this hero to trade.",729,397,15,MINT if h.open else GOLD,true)
	elif shop:
		for n in 3:
			var y:=215+n*57
			var key:String=keys[n]
			var tier:int=h.tiers[key]
			var maxed:=tier==Eco.COSTS.size()
			var desc:String=["Health","Weapon","Armor"][n]+"   "+str(int(stats[key]))
			if not maxed:desc+=" > "+str(int(stats[key])+Eco.PER_TIER[key])
			txt(desc,565,y,16,LIGHT)
			txt("Tier %d / %d"%[tier,Eco.COSTS.size()],565,y+19,13,FAINT)
			var price:="Maxed" if maxed else "%d coins"%Eco.COSTS[tier]
			button("train/"+key,price,759,y-9,139,34,not maxed and h.open and p.coins>=Eco.COSTS[tier],h.open and not maxed)
		txt("Permanent for this hero" if h.open else "Unlock this hero to train.",729,397,15,MINT if h.open else GOLD,true)
	else:
		for n in 3:
			var x:=578+n*113
			Icon.icon(self,["heart","weapon","armor"][n],Vector2(x,207),1.4)
			label(int(stats[keys[n]]),x+22,207,24,TEXT,false)
			var field:String=["primary","secondary","special"][n]
			var y:=253+n*58
			label(["Click","E + Click","Hold Q"][n],565,y,21,GOLD,false)
			label(spec[field],667,y,24,LIGHT,false)
			txt(spec[field+"_desc"],565,y+22,15,FAINT)
	button("back","Back",39,462,142,41)
	if shop or sell or game.screen=="unlock":
		button("exchange","Buy 1 key   /   %d coins"%Eco.KEY_COST,199,462,310,41)
	if (shop or sell) and h.open:
		button("select","Choose hero",538,462,382,41,true)
	elif h.open:
		button("start","Choose floor" if game.debug_mode else "Enter the dungeon",538,462,382,41,true)
	else:
		button("open","Unlock for %d keys"%Eco.price(hero),538,462,382,41,true)

func levels():
	header("Choose a floor")
	txt("Debug mode    /    All heroes available    /    Reload to reset practice",480,103,16,MINT,true)
	for i in Floors.size():
		var y:=139+60*i
		var spec:Dictionary=Floors[i]
		button("level/%d"%(i+1),"%d    /    %s"%[i+1,spec.name],172,y,357,45,i==0)
		Icon.icon(self,"crown",Vector2(575,y+22),1.45)
		label(Data.MONSTERS[spec.boss].title,603,y+22,26,LIGHT,false)
	button("back","Back",172,461,160,41)
	label(hero.capitalize()+"    /    "+("Hard" if p.prefs.hard else "Normal"),583,482,27,GOLD)

func settings():
	panel(223,24,514,490)
	label("Settings",480,66,46)
	for i in 2:
		var y:=123+i*52
		var name_:String=["music","effects"][i]
		var v:int=p.prefs[name_]
		txt(["Music","Sound effects"][i],264,y,17,LIGHT)
		button("volume/"+name_+"/-5","-",420,y-17,39,34)
		button("volume/"+name_+"/5","+",655,y-17,39,34)
		bar(479,y-6,97,12,v/100.0,MINT)
		txt("%d%%"%v,614,y,15,TEXT,true)
	for i in 3:
		var key:String=["mute","shake","hard"][i]
		txt(["Mute all sounds","Screen shake","Hard mode"][i],264,230+i*52,17,ROSE if i==2 else LIGHT)
		button("toggle/"+key,"On" if p.prefs[key] else "Off",570,213+i*52,124,34,i==2 and p.prefs.hard)
	txt("Hard mode starts on your next run.",480,381,16,GOLD,true)
	txt("+25% monster HP, up to 3 halos, no minimap.",480,405,16,FAINT,true)
	button("back","Back",363,443,234,42,true)

func controls():
	panel(85,40,790,462)
	label("How to play",480,82,45)
	var rows=[
		["WASD / Arrows","Move"],["Shift","Hold to sprint"],["Ctrl / Space","Dodge while moving"],
		["Mouse","Aim"],["Left click","Attack  (hold to repeat)"],["E + click","Second weapon attack"],
		["Q","Hold and release to cast"],["F","Open, pick up or descend"],["Tab / H","Inventory / drink potion"],
		["Right click / R","Parry just before a hit"],["M / Esc","Map / pause"]
	]
	for i in rows.size():
		var y:=122+i*28
		txt(rows[i][0],118,y,15,GOLD)
		txt(rows[i][1],248,y,15,TEXT)
	box(505,119,2,285,RIM)
	label("Spot the halos",536,137,28,LIGHT,false)
	for i in 3:
		var col:Color=[ROSE,Color("71f385"),Color("6caaff")][i]
		game.sprites.halo(self,Vector2(546,177+i*35),["red","green","blue"][i],t)
		txt(["Red sword   /   More damage","Green heart   /   More health","Blue arrows   /   Faster"][i],573,177+i*35,15,col)
	for i in 6:
		txt(["Hunt enemies for three gate keys.","Clear all foes for a relic chest.","Knockback cancels attacks.","You heal even in battle. Bosses","heal only when you leave.","Take the boss loot and exit with F."][i],536,275+i*24,15,FAINT)
	if run:button("back","Got it",363,438,234,40,true)
	else:
		button("back","Got it",230,438,234,40,true)
		button("demo","Watch a run",496,438,234,40)

func pause():
	panel(305,55,350,430)
	label("Paused",480,98,48)
	txt("Seed  %d"%run.run_seed,480,139,16,FAINT,true)
	button("play","Resume",348,170,264,46,true)
	button("map","Dungeon map",348,232,264)
	button("controls","How to play",348,286,264)
	button("settings","Settings",348,340,264)
	button("leave","End run",348,409,264)

func leave():
	panel(231,145,498,250)
	label("Leave the dungeon?",480,192,40)
	txt("Practice gear resets when you reload." if game.debug_mode else "You keep gear, supplies, coins and unlock keys.",480,244,17,TEXT,true)
	txt("Choose any floor on your next run." if game.debug_mode else "Your next run starts on floor 1.",480,276,17,FAINT,true)
	button("back","Stay",263,320,204,42,true)
	button("title","End run",493,320,204,42)

func summary():
	var victory:bool=run.result=="victory"
	if victory:
		for i in 74:
			var u:=t*1.4+i*0.5
			var y:=fposmod(i*81+t*(38+i%45),560)-10
			var x:=fposmod(187*i+sin(u*2)*13,960)
			draw_set_transform(Vector2(x,y),u,Vector2.ONE)
			box(-3,-2,7,2+absf(sin(u))*3,[MINT,ROSE,GOLD,Color("a483f4")][i%4])
		draw_set_transform(Vector2.ZERO)
	panel(183,42,594,456,NIGHT,Color("b28657"))
	label("Dungeon conquered!" if victory else "Fallen in battle",480,93,51,GOLD if victory else ROSE)
	var h:Dictionary=p.heroes[hero]
	game.sprites.portrait(self,hero,Vector2(295,207),4.7,t)
	label(hero.capitalize(),295,302,28)
	var rows:=[["Bosses defeated","%d / %d"%[run.bosses,Floors.size()-run.start_floor+1]],["Monsters slain",run.kills],["Coins earned",run.earned],["Adventure time",elapsed(run.elapsed)]]
	for i in rows.size():
		txt(rows[i][0],425,164+i*37,18,FAINT)
		label(rows[i][1],680,164+i*37,27,LIGHT)
	if game.pilot:
		txt("Demo complete. Your own save is unchanged.",480,355,16,MINT,true)
		button("title","Main menu",363,414,234,48,true)
		return
	txt("Practice only • Reload to reset practice" if game.debug_mode else "Saved for next time",480,344,16,MINT,true)
	var kept:=Eco.label(hero,"weapon",h.worn.weapon)+"   /   "+Eco.label(hero,"armor",h.worn.armor)
	txt(kept+"   /   "+quantity(h.potion,"potion"),480,370,16,TEXT,true)
	button("title","Main menu",221,414,246,48)
	button("start","Play again",493,414,246,48,true)
	wallet()
