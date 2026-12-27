extends RefCounted
## Session orchestration independent of input and CanvasItem, shared by tests and release.
const Map = preload("res://dungeon/map.gd")
const Battle = preload("res://combat/battle.gd")
const Eco = preload("res://core/economy.gd")
const Roster = preload("res://combat/roster.gd")
var profile
var hero:String
var run_seed:int
var level := 0
var map
var battle
var drops := []
var chests := []
var visits := {}
var room := 0
var events := []
var bosses := 0
var kills := 0
var earned := 0
var elapsed := 0.0
var clock := 0.0
var result := ""
var has_key := false
var rng := RandomNumberGenerator.new()

func _init(save_data,id:String,seed_value:int):
	profile = save_data
	hero = id
	run_seed = seed_value
	assert(profile.heroes[hero].open)
	_next()

func _next():
	level += 1
	clock = 0.0
	room = 0
	visits = {0:true}
	has_key = false
	rng.seed = hash([run_seed,level,"treasure"])
	map = Map.new()
	map.generate(run_seed,level)
	battle = Battle.new()
	battle.setup(map,level,hero,profile.stats(hero))
	drops.clear()
	chests.clear()
	for p in map.chests:
		chests.append({"pos":p,"open":false,"at":0.0})

func boss_name() -> String:
	return Roster.MONSTERS[battle.boss.kind].title

func objective() -> String:
	if has_key: return "Enter the portal"
	if battle.boss.hp<=0: return "Collect the boss key"
	return "Defeat "+boss_name()

func tick(dt:float,cmd:Dictionary):
	events.clear()
	if result!="": return
	clock += dt
	elapsed += dt
	var engaged:bool = battle.in_boss
	battle.tick(dt,cmd)
	events.append_array(battle.events)
	if not engaged and battle.in_boss:
		events.append({"type":"boss","pos":battle.boss.pos})
	for e in battle.events:
		if e.type=="death":
			var item:Dictionary
			if e.boss:
				bosses += 1
				item = {"kind":"key","count":1}
			else:
				kills += 1
				item = Eco.roll(rng,false,level)
			if not item.is_empty(): _drop(item,e.pos)
	if battle.player.hp<=0:
		result="defeat"
		return
	var index:int = map.tiles.get(Map.cell_at(battle.player.pos),-1)
	if index>=0:
		room=index
		visits[index]=true
	if profile.prefs.auto:
		for i in range(drops.size()-1,-1,-1):
			if _close(drops[i].pos,41): _take(i)
	if cmd.get("interact",false): interact()

func _close(p:Vector2,dist:float) -> bool:
	return battle.player.pos.distance_to(p)<=dist and map.clear(battle.player.pos,p)

func _drop(item:Dictionary,p:Vector2):
	item.pos = p
	item.at = clock
	drops.append(item)

func _take(i:int):
	var item:Dictionary = drops.pop_at(i)
	if item.kind=="key": has_key=true
	var before:int = profile.coins
	var msg:String = profile.collect(hero,item)
	earned += profile.coins-before
	events.append({"type":"pickup","kind":item.kind,"pos":item.pos,"msg":msg})

func target() -> Dictionary:
	var choice := {}
	var dist := 55.0
	for i in drops.size():
		var item:Dictionary = drops[i]
		if _close(item.pos,dist):
			dist = battle.player.pos.distance_to(item.pos)
			var name:String = Eco.label(hero,item.kind,item.count) if item.kind in Eco.GEAR else item.kind
			choice = {"action":"take","idx":i,"hint":"Take "+name}
	for i in chests.size():
		if not chests[i].open and _close(chests[i].pos,minf(51,dist)):
			dist = battle.player.pos.distance_to(chests[i].pos)
			choice = {"action":"chest","idx":i,"hint":"Open chest"}
	if choice.is_empty() and _close(map.exit,54):
		var msg := "Finish the crawl" if level==3 else "Descend to floor %d"%(level+1)
		choice = {"action":"exit","hint":msg if has_key else objective(),"locked":not has_key}
	return choice

func interact():
	if result!="": return
	var t := target()
	match t.get("action",""):
		"take": _take(t.idx)
		"chest":
			var chest:Dictionary = chests[t.idx]
			chest.open = true
			chest.at = clock
			_drop(Eco.roll(rng,true,level),chest.pos)
			events.append({"type":"chest","pos":chest.pos})
		"exit":
			if not has_key or battle.boss.hp>0: return
			if level==3:
				result="victory"
				profile.wins+=1
				profile.save()
			else:
				_next()
				events.clear()
				events.append({"type":"floor","pos":battle.player.pos})
