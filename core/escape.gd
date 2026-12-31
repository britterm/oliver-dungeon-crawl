extends RefCounted
## The final flight back to the entrance. Rifts telegraph a spawn, never a hit.
const Map = preload("res://dungeon/map.gd")
const LIMIT = 16
const DESPAWN_RANGE = 690.0
var rifts: Array[Dictionary] = []
var _wave := 0
var _next := 0.0
var _rng := RandomNumberGenerator.new()

func _init(seed_value: int):
	_rng.seed = hash([seed_value, "escape"])

func tick(dt: float, battle) -> void:
	for i in range(rifts.size()-1,-1,-1):
		var rift: Dictionary = rifts[i]
		rift.remaining -= dt
		if rift.remaining <= 0.0:
			battle.spawn_pursuer(rift.kind,rift.pos)
			rifts.remove_at(i)
	_next -= dt
	if _next > 0.0: return
	# Give the hero time to claim the key, then bring groups closer together.
	_next = maxf(3.4, 5.4 - _wave*0.16)
	var pos: Vector2 = battle.player.pos
	var active := rifts.size()
	# Recycle only off-screen pursuers that have fallen far behind. The
	# original population (including any surviving carriers) is untouched.
	for i in range(battle.enemies.size()-1,-1,-1):
		var m: Dictionary = battle.enemies[i]
		if not m.get("pursuer",false): continue
		if pos.distance_to(m.pos)>DESPAWN_RANGE:
			battle.enemies.remove_at(i)
		else:
			active += 1
	var map = battle.map
	var path: PackedVector2Array = map.path(pos,map.start)
	var side := 1 if _rng.randi_range(0,1)==0 else -1
	var kind: String = ["comet","oracle","comet","titan"][_wave % 4]
	var delay := 1.55 if _wave==0 else 1.0
	# Two interceptors on the route, with the rest flanking from behind.
	# Tile centers are body-safe even in the narrow passages.
	for i in mini(LIMIT-active,5 if _wave==0 else 4):
		if i<2 and path.size()>5:
			var index := mini(path.size()-1, (7 if i==0 else 5))
			if _place(map,pos,path[index],kind if i==0 else "comet",delay): continue
		var angle: float = [0.0,0.5,1.0,0.75,1.5][i] * PI * side
		var forward: Vector2 = map.steer(pos,map.start)
		for attempt in 16:
			var dir := Vector2.from_angle(forward.angle()+angle+attempt*PI/8.0)
			var tile := Map.cell_at(pos+dir*_rng.randf_range(122.0,172.0))
			if _place(map,pos,Map.center(tile),"comet",delay): break
	_wave += 1

func _place(map, pos:Vector2, tile:Vector2, kind:String, delay:float) -> bool:
	if tile.distance_to(pos)<95.0 or tile.distance_to(map.start)<76.0: return false
	if not map.walkable(tile,12.0): return false
	for rift in rifts:
		if tile.distance_to(rift.pos)<48.0: return false
	# Do not open a rift across a wall in an unrelated room.
	var path: PackedVector2Array = map.path(pos,tile)
	if path.is_empty() or path.size()>10: return false
	rifts.append({"pos":tile,"kind":kind,"remaining":delay,"duration":delay})
	return true
