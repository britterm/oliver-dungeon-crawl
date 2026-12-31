extends RefCounted
## Session orchestration independent of input and CanvasItem, shared by tests and release.
const Map = preload("res://dungeon/map.gd")
const Battle = preload("res://combat/battle.gd")
const Eco = preload("res://core/economy.gd")
const Escape = preload("res://core/escape.gd")
const Roster = preload("res://combat/roster.gd")
const FLOORS = preload("res://dungeon/settings.gd").FLOORS
const LOCKS = ["Copper","Jade","Boss"]
var hard:bool
var start_floor:int
var gate_keys := {}
var reward_spawned := false
var in_portal := false
var boss_only := false
var escaping := false
var rifts: Array[Dictionary] = []
var _chase: Escape
var floor_stats:Dictionary
var secret_door:Vector2
var damage_taken := 0.0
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

func _init(save_data,id:String,seed_value:int,first:int=1,arena:bool=false):
	boss_only = arena
	hard = save_data.prefs.hard
	start_floor = clampi(first,1,FLOORS.size())
	level = start_floor-1
	profile = save_data
	hero = id
	run_seed = seed_value
	assert(profile.heroes[hero].open)
	_next()

func _next():
	level += 1
	clock = 0.0
	in_portal = false
	floor_stats = {"kills":0,"damage":0.0,"coins":0,"parries":0,"chests":0,"boss_time":0.0,"escape_time":0.0}
	room = 0
	visits = {0:true}
	has_key = false
	gate_keys.clear()
	reward_spawned = false
	rng.seed = hash([run_seed,level,"treasure"])
	map = Map.new()
	map.generate(run_seed,level,hard)
	secret_door = map.rooms[0].position + Vector2(16,16)
	if boss_only:
		# A sealed practice arena has no ordinary encounters, loot or route.
		map.spawns = map.spawns.filter(func(s):return s.kind==FLOORS[level-1].boss)
		map.start = map.boss_room.get_center()+Vector2(0,112)
		map.chests.clear()
		room = map.rooms.size()-1
		visits = {room:true}
	battle = Battle.new()
	battle.setup(map,level,hero,profile.stats(hero),hard)
	drops.clear()
	chests.clear()
	for p in map.chests:
		chests.append({"pos":p,"open":false,"at":0.0})

func boss_name() -> String:
	return Roster.MONSTERS[battle.boss.kind].title

func remaining() -> int:
	return battle.enemies.size()-int(battle.boss.hp>0)

func portal_pos() -> Vector2:
	return map.start if escaping else map.exit

func escape_direction() -> Vector2:
	if not escaping: return Vector2.ZERO
	var goal:Vector2=map.start if has_key else battle.boss.pos
	var pos:Vector2=battle.player.pos
	var dir:Vector2=map.steer(pos,goal)
	# The monster steering fallback recenters a body on its current tile.
	# A sprint can overshoot that point and flip a compass back and forth.
	# Aim down the next clear grid step instead.
	if dir.is_equal_approx(pos.direction_to(Map.center(Map.cell_at(pos)))):
		var path:PackedVector2Array=map.path(pos,goal)
		if path.size()>1: return pos.direction_to(path[1])
	return dir

func objective() -> String:
	if escaping and has_key: return "Escape to the start"
	if has_key: return "Enter the portal"
	if battle.boss.hp<=0: return "Take the unlock key"
	if boss_only: return "Defeat "+boss_name()
	for door in map.doors:
		if door.open: continue
		var gate:String = LOCKS[door.id]
		if gate_keys.has(door.id): return "Open the "+gate+" gate"
		for item in drops:
			if item.get("gate",-1)==door.id: return "Take the "+gate+" key"
		return "Hunt for the "+gate+" key"
	return "Defeat "+boss_name()

func tick(dt:float,cmd:Dictionary):
	events.clear()
	if result!="": return
	if in_portal:
		if cmd.get("proceed",false): _proceed()
		return
	clock += dt
	elapsed += dt
	var engaged:bool = battle.in_boss
	if engaged: floor_stats.boss_time += dt
	if escaping: floor_stats.escape_time += dt
	battle.tick(dt,cmd)
	events.append_array(battle.events)
	if not engaged and battle.in_boss:
		events.append({"type":"boss","pos":battle.boss.pos})
	for e in battle.events:
		if e.type=="hit" and e.hero:
			floor_stats.damage += e.amount
			damage_taken += e.amount
		elif e.type=="parry": floor_stats.parries += 1
		elif e.type=="death":
			kills += 1
			floor_stats.kills += 1
			var item:Dictionary
			if e.boss:
				bosses += 1
				item = {"kind":"key","count":1}
			elif not e.actor.get("pursuer",false):
				# The endless chase cannot be farmed for loot or currency.
				var gate:int = e.actor.gate
				item = {"kind":"door_key","count":1,"gate":gate} if gate>=0 else Eco.roll(rng,false,level)
			if not item.is_empty(): _drop(item,e.pos)
	if battle.player.hp<=0:
		result="defeat"
		return
	if not boss_only and level==FLOORS.size() and battle.boss.hp<=0:
		if not escaping:
			escaping=true
			_chase=Escape.new(run_seed)
			rifts=_chase.rifts
			events.append({"type":"escape","pos":battle.boss.pos})
		_chase.tick(dt,battle)
	if not boss_only and not reward_spawned and battle.boss.hp>0 and remaining()==0:
		reward_spawned = true
		chests.append({"pos":map.reward_pos,"open":false,"at":0.0,"special":true})
		events.append({"type":"reward","pos":map.reward_pos})
	var index:int = map.tiles.get(Map.cell_at(battle.player.pos),-1)
	if index>=0:
		room=index
		visits[index]=true
	if profile.prefs.auto:
		for i in range(drops.size()-1,-1,-1):
			if _close(drops[i].pos,41) and _fits(drops[i]): _take(i)
	if cmd.get("interact",false): interact()

func _close(p:Vector2,dist:float) -> bool:
	return battle.player.pos.distance_to(p)<=dist and map.clear(battle.player.pos,p)

func _drop(item:Dictionary,p:Vector2):
	item.pos = p
	item.at = clock
	drops.append(item)

func _fits(item:Dictionary) -> bool:
	return item.kind not in Eco.GEAR or profile.can_take(hero,item)

func _take(i:int):
	if not _fits(drops[i]): return
	var item:Dictionary = drops.pop_at(i)
	if item.kind=="key": has_key=true
	var before:int = profile.coins
	var msg:String
	if item.kind=="door_key":
		gate_keys[item.gate]=true
		msg=LOCKS[item.gate]+" gate key"+("" if hard else "   [M]")
	else:
		msg=profile.collect(hero,item)
	earned += profile.coins-before
	floor_stats.coins += profile.coins-before
	events.append({"type":"pickup","kind":item.kind,"relic":item.kind in Eco.GEAR and item.count==3,"pos":item.pos,"msg":msg})

func target() -> Dictionary:
	if in_portal or result!="": return {}
	# F must still reach the surface with a chest or loot near the entrance.
	if escaping and has_key and _close(portal_pos(),54):
		return {"action":"exit","hint":"Return to the surface","locked":false}
	var choice := {}
	var full := {}
	var dist := 55.0
	for i in drops.size():
		var item:Dictionary = drops[i]
		if _close(item.pos,dist):
			if not _fits(item):
				full={"action":"full","hint":item.kind.capitalize()+" slots full   [Tab]","locked":true}
				continue
			dist = battle.player.pos.distance_to(item.pos)
			var name:String = Eco.label(hero,item.kind,item.count) if item.kind in Eco.GEAR else item.kind
			if item.kind=="door_key": name=LOCKS[item.gate]+" key"
			if item.kind=="key": name="unlock key"
			choice = {"action":"take","idx":i,"hint":"Take "+name}
	for i in chests.size():
		if not chests[i].open and _close(chests[i].pos,minf(51,dist)):
			dist = battle.player.pos.distance_to(chests[i].pos)
			choice = {"action":"chest","idx":i,"hint":"Open relic chest" if chests[i].get("special",false) else "Open chest"}
	if choice.is_empty() and not boss_only:
		for gate in map.doors:
			if gate.open: continue
			for cell in gate.cells:
				if battle.player.pos.distance_to(map.center(cell))<=50:
					var need:bool=not gate_keys.has(gate.id)
					return {"action":"gate","idx":gate.id,"locked":need,
						"hint":("Find the %s key" if need else "Open the %s gate")%LOCKS[gate.id]}
	if choice.is_empty() and battle.boss.hp<=0 and _close(portal_pos(),54):
		return {"action":"exit","hint":"Enter portal" if has_key else objective(),"locked":not has_key}
	if choice.is_empty() and level==1 and not boss_only and _close(secret_door,30):
		return {"action":"secret","hint":"Touch the glint"}
	return full if choice.is_empty() else choice

func interact():
	if result!="": return
	var t := target()
	match t.get("action",""):
		"take": _take(t.idx)
		"gate":
			if not t.locked:
				gate_keys.erase(t.idx)
				map.unlock(t.idx)
				events.append({"type":"gate","pos":map.doors[t.idx].pos})
		"chest":
			var chest:Dictionary = chests[t.idx]
			chest.open = true
			chest.at = clock
			floor_stats.chests += 1
			if chest.get("special",false):
				_drop({"kind":"armor","count":3},chest.pos+Vector2(13,0))
				_drop({"kind":"weapon","count":3},chest.pos-Vector2(13,0))
			else:
				_drop(Eco.roll(rng,true,level),chest.pos)
			events.append({"type":"chest","pos":chest.pos})
		"secret":
			events.append({"type":"secret","pos":secret_door})
		"exit":
			if not has_key or battle.boss.hp>0 or battle.player.hp<=0: return
			in_portal=true
			events.append({"type":"portal","pos":portal_pos()})

func resume_room():
	if in_portal and result=="": in_portal=false

func _proceed():
	in_portal=false
	if boss_only or level==FLOORS.size():
		result="victory"
		if not boss_only:
			profile.wins+=1
			profile.save()
	else:
		_next()
		events.append({"type":"floor","pos":battle.player.pos})
