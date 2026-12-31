extends "res://ui/kit.gd"
## The practice board shows the actual generated room graph. Picking a room
## creates a fresh run from the displayed seed, never a teleport in a live save.
const Layout = preload("res://dungeon/settings.gd")
const Locks = preload("res://core/run.gd").LOCKS

func _practice_header(title_text:String):
	var worn:Dictionary=p.heroes[hero].worn
	game.sprites.portrait(self,hero,Vector2(52,36),1.5,t,worn.weapon,worn.armor)
	label(hero.capitalize(),84,27,25,Data.HEROES[hero].tint,false)
	txt("Hard mode" if p.prefs.hard else "Normal mode",84,48,14,ROSE if p.prefs.hard else FAINT)
	label(title_text,480,35,44)
	txt("Seed   %d"%game.practice_seed,752,36,15,FAINT,true)

func levels():
	_practice_header("Practice")
	button("jump/escape/5","Enemy run",34,74,259,42,true)
	button("jump/secret/1","Secret room",307,74,230,42)
	button("jump/victory/5","Victory",551,74,182,42)
	button("jump/defeat/1","Defeat",747,74,179,42)
	button("reroll","New layout",815,20,111,33)
	panel(23,125,914,304,Color("14162ef0"))
	for col in [["ENTER FLOOR",193],["EXPLORE",414],["BOSS FIGHT",589],["PHASE 2",766],["REPORT",876]]:
		txt(col[0],col[1],140,13,FAINT,true)
	for i in Floors.size():
		var y:=156+i*56
		var spec:Dictionary=Floors[i]
		var boss:Dictionary=Data.MONSTERS[spec.boss]
		var n:=i+1
		button("jump/level/%d"%n,"%d    /    %s"%[n,spec.name],36,y,314,39)
		diamond(66,y+19,7,boss.tint)
		button("rooms/%d"%n,"Rooms",361,y,105,39)
		button("jump/arena/%d"%n,boss.title,477,y,224,39)
		Icon.icon(self,"crown",Vector2(506,y+19),1.1)
		button("jump/fierce/%d"%n,"Half HP",712,y,101,39)
		button("jump/portal/%d"%n,"Surface" if n==Floors.size() else "Portal",824,y,100,39)
	button("back","Heroes",34,450,142,39)
	button("service/sell","Shop",190,450,141,39)
	button("service/shop","Upgrades",345,450,170,39)
	button("fund","+1000 coins",529,450,178,39)
	wallet(751,452)
	txt("Rooms opens the floor map      •      J   Practice menu      •      T   Retry      •      Temporary save",480,514,15,MINT,true)

func rooms():
	var map=game.practice_map
	var level:int=game.practice_floor
	var swarm:bool=game.practice_swarm
	_practice_header("%d   /   %s"%[level,Floors[level-1].name])
	button("back","Practice",815,20,111,33)
	panel(31,81,552,367,Color("13152ff5"))
	var centers:Array[Vector2]=[]
	var chest_rooms:={}
	for chest in map.chests:
		chest_rooms[map.tiles[map.cell_at(chest)]]=true
	for bounds in map.rooms:
		var cell:=Vector2i(bounds.get_center()/Vector2(Layout.STRIDE*Layout.TILE))
		centers.append(Vector2(99+104*cell.x,135+86*cell.y))
	for link in map.links:
		var a:=centers[link.x]
		var b:=centers[link.y]
		draw_line(a,b,Color("454872"),10)
		draw_line(a,b,Color("99a5d9"),3)
	if not swarm:
		# The tile immediately beyond each door belongs to its destination.
		for door in map.doors:
			var step:Vector2=door.pos-door.approach
			var to:int=map.tiles[map.cell_at(door.pos+step)]
			var lock:=centers[to]-step.normalized()*(52 if door.axis==0 else 43)
			slab(Rect2(lock-Vector2(9,10),Vector2(18,20)),INK,3)
			Icon.icon(self,"lock",lock,1.0,Icon.GATES[door.id])
	for i in centers.size():
		var pt:=centers[i]
		var is_boss:=i==centers.size()-1
		var text:="Start" if i==0 else ("Boss" if is_boss else str(i+1))
		if swarm:
			if is_boss: text="Lair"
			if i==0: text="Exit"
		var action:="swarm" if swarm else "room"
		button("jump/%s/%d/%d"%[action,level,i],text,pt.x-40,pt.y-22,80,44,i==0 if swarm else is_boss)
		if i in chest_rooms: Icon.chest(self,pt+Vector2(31,-17),false,0.0,false,1.05)
	Icon.chest(self,Vector2(53,479),false,0.0)
	txt("Treasure",74,479,15,GOLD)
	if swarm:
		txt("Key collected. All gates open. Race to the exit!",174,479,15,ROSE)
	else:
		for spawn in map.spawns:
			if spawn.gate<0: continue
			var room:int=map.tiles[map.cell_at(spawn.pos)]
			Icon.icon(self,"key",centers[room]+Vector2(-30,-17),1.15,Icon.GATES[spawn.gate])
		Icon.icon(self,"key",Vector2(170,479),1.15)
		txt("Key carrier",186,479,15,MINT)
		txt("Earlier gates on your route start open.",285,479,15,TEXT)
	panel(607,81,322,367,Color("191930f5"))
	label("Jump to a gate",768,111,29)
	txt("Arrive with its key. Press F to open.",768,138,15,FAINT,true)
	for i in Locks.size():
		var y:=161+54*i
		button("jump/gate/%d/%d"%[level,i],Locks[i]+" gate",636,y,264,40)
		Icon.icon(self,"key",Vector2(667,y+20),1.15,Icon.GATES[i])
	button("jump/relic/%d"%level,"Relic chest",636,332,264,40,true)
	Icon.chest(self,Vector2(667,352),false,0.0,true)
	button("jump/portal/%d"%level,"Surface portal" if level==Floors.size() else "Boss portal",636,386,264,40)
	if level==Floors.size():
		button("swarm","Enemy run   /   "+("ON" if swarm else "OFF"),636,462,264,36,swarm)
	else:
		txt("J   Practice menu      •      T   Retry",768,479,16,MINT,true)
	var mode:="the enemy run" if swarm else "a crawl"
	txt("Select any room to start %s there."%mode,480,516,16,ROSE if swarm else FAINT,true)
