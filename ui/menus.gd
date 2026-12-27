extends "res://ui/kit.gd"

func title():
	var x:=195
	wallet()
	for side in [-1,1]:
		diamond(x+side*40,54,4,GOLD)
		box(x+side*82-34,53,68,2,Color("dc9448"))
	label("THE",x,54,29,GOLD)
	txt("DUNGEON",x,107,88,Color("76405a"),true,true,9)
	label("DUNGEON",x,102,88,Color("fff1c7"))
	txt("CRAWL",x,172,98,Color("ae4533"),true,true,9)
	label("CRAWL",x,165,98,GOLD)
	label("GAME",x,217,30,LIGHT)
	for side in [-1,1]:
		diamond(x+side*102,217,3,GOLD)
		box(x+side*72-24,216,48,2,Color("df994a"))
	button("select","Play",69,252,252,49,true)
	button("shop","Upgrades",69,314,252,38)
	button("unlock","Unlocks",69,363,252,38)
	button("controls","How to play",69,412,121,36)
	button("settings","Settings",200,412,121,36)
	txt("A game designed by Oliver",x,493,15,Color("d3d4e7"),true,false,4)

func heroes():
	var shop:bool=game.screen=="shop"
	header("Upgrades" if shop else ("Unlocks" if game.screen=="unlock" else "Choose your hero"))
	var h:Dictionary=p.heroes[hero]
	var spec:Dictionary=Data.HEROES[hero]
	var stats:Dictionary=p.stats(hero)
	var i:=0
	for id in Eco.CLASSES:
		var x:=39+(i%3)*161
		var y:=106+int(i/3)*171
		var unlocked:bool=p.heroes[id].open
		var chosen:bool=hero==id
		var hot:=lit("hero/"+id,Rect2(x,y,148,157))
		var tint:Color=Data.HEROES[id].tint
		panel(x,y,148,157,SLATE.lerp(tint,0.12 if chosen else 0.0),GOLD if chosen else (LIGHT if hot else RIM))
		if chosen:
			diamond(x+15,y+15,5,GOLD)
		game.sprites.portrait(self,id,Vector2(x+74,y+54-(4 if hot else 0)),2.7,t+i*0.55)
		label(id.capitalize(),x+74,y+109,26,tint)
		if unlocked:
			txt(Eco.CLASSES[id][2],x+74,y+134,14,FAINT,true)
		else:
			Icon.icon(self,"lock",Vector2(x+44,y+134))
			txt("%d keys"%Eco.price(id),x+84,y+134,14,GOLD,true)
		i+=1
	panel(538,106,382,328,NIGHT,Color("9b795f"))
	label(hero.capitalize(),565,139,37,spec.tint,false)
	txt(Eco.CLASSES[hero][1],565,170,16)
	var keys:=["max_hp","damage","armor"]
	if shop:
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
	if shop or game.screen=="unlock":
		button("exchange","Buy 1 key   /   %d coins"%Eco.KEY_COST,199,462,310,41)
	if shop and h.open:
		button("select","Choose hero",538,462,382,41,true)
	elif h.open:
		button("start","Enter the dungeon",538,462,382,41,true)
	else:
		button("open","Unlock for %d keys"%Eco.price(hero),538,462,382,41,true)

func settings():
	panel(223,55,514,430)
	label("Settings",480,100,46)
	for i in 2:
		var y:=171+i*65
		var name_:String=["music","effects"][i]
		var v:int=p.prefs[name_]
		txt(["Music","Sound effects"][i],264,y,17,LIGHT)
		button("volume/"+name_+"/-5","-",420,y-17,39,34)
		button("volume/"+name_+"/5","+",655,y-17,39,34)
		bar(479,y-6,97,12,v/100.0,MINT)
		txt("%d%%"%v,614,y,15,TEXT,true)
	for i in 2:
		var key:String=["mute","shake"][i]
		txt(["Mute all sounds","Screen shake"][i],264,304+i*49,17,LIGHT)
		button("toggle/"+key,"On" if p.prefs[key] else "Off",570,287+i*49,124,34)
	button("back","Back",363,406,234,42,true)

func controls():
	panel(85,40,790,462)
	label("How to play",480,82,45)
	var rows=[
		["WASD / Arrows","Move"],["Shift","Hold to sprint"],["Ctrl / Space","Dodge while moving"],
		["Mouse","Aim"],["Left click","Attack  (hold to repeat)"],["E + click","Second weapon attack"],
		["Q","Hold and release to cast"],["F","Open, pick up or descend"],["Tab / H","Inventory / drink potion"],
		["M / Esc","Map / pause"]
	]
	for i in rows.size():
		var y:=126+i*31
		txt(rows[i][0],118,y,15,GOLD)
		txt(rows[i][1],248,y,15,TEXT)
	box(505,119,2,285,RIM)
	label("Spot the halos",536,137,28,LIGHT,false)
	for i in 3:
		var col:Color=[ROSE,Color("71f385"),Color("6caaff")][i]
		game.sprites.halo(self,Vector2(546,177+i*35),["red","green","blue"][i],t)
		txt(["Red sword   /   More damage","Green heart   /   More health","Blue arrows   /   Faster"][i],573,177+i*35,15,col)
	for i in 5:
		txt(["Dodge out of glowing attacks.","You heal even during fights.","Bosses heal only if you retreat.","Take the boss key, then press F","at the portal to go on."][i],536,292+i*24,15,FAINT)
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
	txt("You keep your gear, potions, coins and keys.",480,244,17,TEXT,true)
	txt("Your next run starts on floor 1.",480,276,17,FAINT,true)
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
	var rows:=[["Bosses defeated","%d / 3"%run.bosses],["Monsters slain",run.kills],["Coins earned",run.earned],["Adventure time",elapsed(run.elapsed)]]
	for i in rows.size():
		txt(rows[i][0],425,164+i*37,18,FAINT)
		label(rows[i][1],680,164+i*37,27,LIGHT)
	if game.pilot:
		txt("Demo complete. Your own save is unchanged.",480,355,16,MINT,true)
		button("title","Main menu",363,414,234,48,true)
		return
	txt("Saved for next time",480,344,16,MINT,true)
	var kept:=Eco.label(hero,"weapon",h.worn.weapon)+"   /   "+Eco.label(hero,"armor",h.worn.armor)
	txt(kept+"   /   "+quantity(h.potion,"potion"),480,370,16,TEXT,true)
	button("title","Main menu",221,414,246,48)
	button("start","Play again",493,414,246,48,true)
	wallet()
