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
	header("Upgrades" if shop else ("Unlocks" if game.screen=="unlock" else "Choose your hero"))
	var h:Dictionary=p.heroes[hero]
	var stats:Dictionary=p.stats(hero)
	var i:=0
	for id in Eco.CLASSES:
		var x:=39+(i%4)*121
		var y:=106+int(i/4)*112
		var unlocked:bool=p.heroes[id].open
		var chosen:bool=hero==id
		var hot:=lit("hero/"+id,Rect2(x,y,109,103),not run)
		var tint:Color=Data.HEROES[id].tint
		panel(x,y,109,103,SLATE.lerp(tint,0.17 if chosen else 0.0),GOLD if chosen else (LIGHT if hot else RIM))
		if chosen: diamond(x+11,y+11,4,GOLD)
		game.sprites.portrait(self,id,Vector2(x+54,y+32-(2 if hot else 0)),1.75,t+i*0.55,p.heroes[id].worn.weapon,p.heroes[id].worn.armor)
		label(id.capitalize(),x+54,y+68,23,tint)
		if unlocked:
			txt(Eco.CLASSES[id][2],x+54,y+87,13,FAINT,true)
		else:
			Icon.icon(self,"lock",Vector2(x+30,y+87),0.85)
			txt("%d keys"%Eco.price(id),x+65,y+87,13,GOLD,true)
		i+=1
	panel(538,106,382,328,NIGHT,Color("9b795f"))
	label(hero.capitalize(),565,139,37,Data.HEROES[hero].tint,false)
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
			var y:=253+n*58
			label(["Click","E + Click","Hold Q"][n],565,y,21,GOLD,false)
			label(Eco.Weapons.attack_name(hero,h.worn.weapon,n),667,y,24,LIGHT,false)
			txt(Eco.Weapons.attack_desc(hero,h.worn.weapon,n),565,y+22,15,FAINT)
	button("back","Portal" if run else "Back",39,462,142,41)
	if shop or game.screen=="unlock":
		button("exchange","Buy 1 key   /   %d coins"%Eco.KEY_COST,199,462,310,41)
	if run:
		button("sell","Visit shop",538,462,382,41,true)
	elif shop and h.open:
		button("select","Choose hero",538,462,382,41,true)
	elif h.open:
		button("start","Choose floor" if game.debug_mode else "Enter the dungeon",538,462,382,41,true)
	else:
		button("open","Unlock for %d keys"%Eco.price(hero),538,462,382,41,true)

func levels():
	header("Practice")
	label("Explore a floor",333,103,28,MINT)
	label("Fight a boss",672,103,28,ROSE)
	for i in Floors.size():
		var y:=139+60*i
		var spec:Dictionary=Floors[i]
		button("level/%d"%(i+1),"%d    /    %s"%[i+1,spec.name],151,y,357,45,i==0)
		button("arena/%d"%(i+1),Data.MONSTERS[spec.boss].title,540,y,276,45)
		Icon.icon(self,"crown",Vector2(575,y+22),1.1)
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
	txt("+25% monster HP, up to 3 halos, no maps.",480,405,16,FAINT,true)
	button("back","Back",363,443,234,42,true)

func controls():
	panel(85,40,790,462)
	label("How to play",480,82,45)
	var rows=[
		["WASD / Arrows","Move"],["Shift","Hold to sprint"],["Space / X / Ctrl","Dodge while moving"],
		["Tap Shift again","Dodge during a sprint"],
		["Mouse","Aim"],["Left click","Attack  (hold to repeat)"],["E + click","Second weapon attack"],
		["Q","Hold and release to cast"],["F","Open, pick up or descend"],["Tab / H","Inventory / drink potion"],
		["Right click / R","Parry just before a hit"],["Esc","Pause   /   No map"] if run and (run.hard or run.boss_only) else ["M / Esc","Map / pause"]
	]
	for i in rows.size():
		var y:=122+i*25
		txt(rows[i][0],118,y,15,GOLD)
		txt(rows[i][1],248,y,15,TEXT)
	box(505,119,2,285,RIM)
	label("Spot the halos",536,137,28,LIGHT,false)
	for i in 3:
		var col:Color=[ROSE,Color("71f385"),Color("6caaff")][i]
		game.sprites.halo(self,Vector2(546,177+i*35),["red","green","blue"][i],t)
		txt(["Red sword   /   More damage","Green heart   /   More health","Blue arrows   /   Faster"][i],573,177+i*35,15,col)
	for i in 6:
		txt(["Hunt enemies for three gate keys.","Clear all foes for a relic chest.","Knockback cancels attacks.","Take the boss key and exit with F.","After the last boss, race back","to the starting room!"][i],536,275+i*24,15,FAINT)
	if run:button("back","Got it",363,438,234,40,true)
	else:
		button("back","Got it",230,438,234,40,true)
		button("demo","Watch a run",496,438,234,40)

func pause():
	panel(305,55,350,430)
	label("Paused",480,98,48)
	txt("Seed  %d"%run.run_seed,480,139,16,FAINT,true)
	button("play","Resume",348,170,264,46,true)
	if run.hard or run.boss_only:
		txt("Hard mode   /   No maps" if run.hard else "Boss practice",480,250,17,ROSE,true)
	else: button("map","Dungeon map",348,232,264)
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
		if run.escaping: _sunrise()
		for i in 74:
			var u:=t*1.4+i*0.5
			var y:=fposmod(i*81+t*(38+i%45),560)-10
			var x:=fposmod(187*i+sin(u*2)*13,960)
			draw_set_transform(Vector2(x,y),u,Vector2.ONE)
			box(-3,-2,7,2+absf(sin(u))*3,[MINT,ROSE,GOLD,Color("a483f4")][i%4])
		draw_set_transform(Vector2.ZERO)
	panel(183,42,594,456,NIGHT,Color("b28657"))
	label(("Boss defeated!" if run.boss_only else "Back on the surface!") if victory else "Fallen in battle",480,93,51,GOLD if victory else ROSE)
	var h:Dictionary=p.heroes[hero]
	game.sprites.portrait(self,hero,Vector2(288,207),4.3,t,h.worn.weapon,h.worn.armor)
	label(hero.capitalize(),295,302,28)
	var rows:=[["Bosses defeated","%d / %d"%[run.bosses,1 if run.boss_only else Floors.size()-run.start_floor+1]],["Monsters slain",run.kills],["Damage taken",ceili(run.damage_taken)],["Coins earned",run.earned],["Adventure time",elapsed(run.elapsed)]]
	for i in rows.size():
		txt(rows[i][0],425,151+i*35,18,FAINT)
		label(rows[i][1],680,151+i*35,27,LIGHT)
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

func floor_report():
	var f:Dictionary=run.floor_stats
	var h:Dictionary=p.heroes[hero]
	panel(108,37,744,466,NIGHT,Color("b68d5c"))
	for i in 2:
		diamond(206+548*i,84,7,GOLD)
		box(164+548*i,83,34,2,Color("86524a"))
		box(214+548*i,83,34,2,Color("86524a"))
	label("Boss practice" if run.boss_only else "Surface portal" if run.escaping else "Floor %d complete!"%run.level,480,83,44,GOLD)
	label(Floors[run.level-1].name+"   /   "+run.boss_name(),480,126,26,LIGHT)
	# Let the hero stand in a small version of the return gate.
	var at:=Vector2(262,240)
	for i in 3:
		var turn:=t*(1.3+i*0.43)+i*2.0
		draw_arc(at,72+i*5,turn,turn+4.6,56,Color(MINT,0.30+i*0.18),3)
		diamond(at.x+cos(turn)*(72+i*5),at.y+sin(turn)*(72+i*5),5,LIGHT)
	game.sprites.portrait(self,hero,at,3.2,t,h.worn.weapon,h.worn.armor)
	label(hero.capitalize(),262,345,26,Data.HEROES[hero].tint)
	if run.escaping: txt("Escape time   "+elapsed(f.escape_time),262,372,15,MINT,true)
	var fields:=[["Monsters slain",f.kills],["Damage taken",ceili(f.damage)],["Parries",f.parries],
		["Chests opened",f.chests],["Coins collected",f.coins],["Boss time",elapsed(f.boss_time)],["Floor time",elapsed(run.clock)]]
	for i in fields.size():
		var y:=172+i*30
		txt(fields[i][0],415,y,17,FAINT)
		label(fields[i][1],706,y,24,LIGHT)
	if game.pilot:
		txt("Demo     /     Continuing through the portal",480,438,17,MINT,true)
		return
	var advance:="Finish practice" if run.boss_only else "To the surface" if run.escaping else "Enter floor %d"%(run.level+1)
	txt("The swarm is still outside. Leave now to win!" if run.escaping else "Shop and train here, or return to the arena to collect loot.",480,399,16,FAINT,true)
	button("proceed",advance,614,428,205,42,true)
	button("back","Rejoin swarm" if run.escaping else "Return to room",140,428,178,42)
	button("sell","Shop",332,428,116,42)
	button("shop","Upgrades",463,428,136,42)

# Dawn over the treetops. Use stepped silhouettes so the landscape stays
# crisp at small window sizes, like the dungeon tiles below it.
func _sunrise():
	var sky:=[Color("42326b"),Color("8654a0"),Color("ee8296"),Color("ffcc89")]
	for band in 30:
		var k:=int(band/10)
		box(0,band*10,960,10,sky[k].lerp(sky[k+1],(band%10)*0.1))
	for i in 30:
		diamond((i*193)%956,10+(i*67)%139,2+sin(i+t*2),Color("ffe7ca"))
	for i in range(-11,12):
		var width:=floori(sqrt(130-i*i))*4
		box(94-width,194+i*4,2*width,4,Color("fff1ac"))
	for i in 14:
		var x:=floorf(fposmod(i*137+t*(2+i%3),1070))-95
		var y:=105+i*47%138
		box(x,y,90,5,Color("ffc6a8"))
		box(x+34,y-5,36,5,Color("ffc6a8"))
	for layer in 3:
		var col:Color=[Color("a06086"),Color("603e78"),Color("33345d")][layer]
		for i in 120:
			var y:=235+layer*57+floorf(11*sin(i*0.19+layer*4)+5*cos(i*0.44))*4
			box(i*8,y,8,540-y,col)
	for i in 29:
		var x:=i*36-6
		var y:=316+((i*79)%103)
		var col:=Color("202444")
		box(x-4,y+50,8,140,col)
		for branch in 3:
			for j in 8:
				var radius:=4*(j+1+branch)
				box(x-radius,y+branch*25+j*8,radius*2,8,col)
	box(0,471,960,69,Color("171731"))
	for i in 90:
		var x:=i*53%960
		var y:=473+i*7%69
		box(x,y,3,8,Color("407065"))
		diamond(x,y,3,MINT if i%3 else GOLD)
