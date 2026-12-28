extends RefCounted
## Only durable state goes here. Floors, HP, coordinates and loose items are ephemeral.
const Eco = preload("res://core/economy.gd")
const Heroes = preload("res://combat/roster.gd").HEROES
const STORE = "user://oliver-v1.json"
const WEB_KEY = "oliver.dungeon.v1"
var path:String
var coins := 0
var keys := 0
var wins := 0
var heroes := {}
var prefs := {"auto":true,"music":55,"effects":75,"mute":false,"shake":true,"hard":false}
var save_error := false

func _init(filename:String=""):
	path = filename # Empty path means an isolated in-memory profile.
	for id in Heroes:
		heroes[id] = {
			"open":Eco.price(id)==0, "potion":Eco.POTIONS, "whetstone":0, "rivet":0,
			"tiers":{"max_hp":0,"armor":0,"damage":0},
			"gear":{"weapon":[0,-1,-1,-1],"armor":[0,-1,-1]},
			"worn":{"weapon":0,"armor":0}
		}
	if path.is_empty():
		return
	var data := {}
	if OS.has_feature("web") and path==STORE:
		# A synchronous mirror covers reloads before the browser flushes IndexedDB.
		var raw = JavaScriptBridge.eval("try { localStorage.getItem('"+WEB_KEY+"') } catch(e) { null }")
		if raw is String:
			data = _decode(raw)
	if data.is_empty():
		for src in [path,path+".bak"]:
			if FileAccess.file_exists(src):
				data = _decode(FileAccess.get_file_as_string(src))
				if not data.is_empty():
					break
	if data.is_empty():
		return
	for key in ["coins","keys","wins"]:
		set(key,_num(data.get(key),0,999999999))
	for key in prefs:
		var v = data.prefs.get(key)
		if prefs[key] is bool:
			if v is bool: prefs[key] = v
		else:
			prefs[key] = _num(v,0,100,prefs[key])
	for id in heroes:
		var s = data.heroes.get(id)
		if not s is Dictionary: continue
		var h:Dictionary = heroes[id]
		h.open = h.open or (s.get("open") is bool and s.open)
		for key in ["potion","whetstone","rivet"]:
			h[key] = _num(s.get(key),0,999999,h[key])
		if s.get("tiers") is Dictionary:
			for key in h.tiers:
				h.tiers[key] = _num(s.tiers.get(key),0,Eco.COSTS.size())
		if not s.get("gear") is Dictionary: continue
		for slot in h.gear:
			var pieces = s.gear.get(slot)
			if not pieces is Array: continue
			for i in mini(pieces.size(),h.gear[slot].size()):
				var low := 0 if i==0 else -1
				h.gear[slot][i] = _num(pieces[i],low,Eco.MAX_PLUS,low)
			if s.get("worn") is Dictionary:
				var idx := _num(s.worn.get(slot),0,h.gear[slot].size()-1)
				if h.gear[slot][idx]>=0: h.worn[slot] = idx

func _num(v,low:int,high:int,fallback:int=0) -> int:
	return clampi(int(v),low,high) if typeof(v) in [TYPE_FLOAT,TYPE_INT] else fallback

func _decode(s:String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(s)!=OK: return {}
	var data = parser.data
	if data is Dictionary and data.get("version")==1 and data.get("heroes") is Dictionary and data.get("prefs") is Dictionary:
		return data
	return {}

func save() -> void:
	if path.is_empty(): return
	var payload := JSON.stringify({"version":1,"coins":coins,"keys":keys,"wins":wins,"heroes":heroes,"prefs":prefs})
	var backup_ok := false
	if OS.has_feature("web") and path==STORE:
		backup_ok = bool(JavaScriptBridge.eval("try { localStorage.setItem('"+WEB_KEY+"', "+JSON.stringify(payload)+"); true } catch(e) { false }"))
	save_error = not backup_ok
	var f := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f: return
	f.store_string(payload)
	f.flush()
	var ok := f.get_error()==OK
	f.close()
	if not ok: return
	if FileAccess.file_exists(path) and not _decode(FileAccess.get_file_as_string(path)).is_empty():
		DirAccess.copy_absolute(path,path+".bak")
	if DirAccess.rename_absolute(path+".tmp",path)==OK:
		save_error = OS.has_feature("web") and not backup_ok and not OS.is_userfs_persistent()

func sell(id:String,item:String,count:int=1) -> bool:
	if not id in heroes or not heroes[id].open or not item in Eco.SALES: return false
	var h:Dictionary = heroes[id]
	if count<=0 or h[item]<count: return false
	h[item] -= count
	coins += count*Eco.SALES[item]
	save()
	return true

func buy_key() -> bool:
	if coins<Eco.KEY_COST: return false
	coins -= Eco.KEY_COST
	keys += 1
	save()
	return true

func unlock(id:String) -> bool:
	if not id in heroes or heroes[id].open or keys<Eco.price(id): return false
	heroes[id].open = true
	keys -= Eco.price(id)
	save()
	return true

func train(id:String,stat:String) -> bool:
	if not id in heroes or not heroes[id].open or not stat in Eco.PER_TIER: return false
	var n:int = heroes[id].tiers[stat]
	if n>=Eco.COSTS.size() or coins<Eco.COSTS[n]: return false
	coins -= Eco.COSTS[n]
	heroes[id].tiers[stat] += 1
	save()
	return true

func stats(id:String) -> Dictionary:
	var h:Dictionary = heroes[id]
	var result := {"weapon":h.worn.weapon}
	for key in Eco.PER_TIER:
		result[key] = float(Heroes[id][key]+h.tiers[key]*Eco.PER_TIER[key])
	result.damage += bonus(id,"weapon",h.worn.weapon)
	result.armor += bonus(id,"armor",h.worn.armor)
	return result

func bonus(id:String,slot:String,i:int) -> int:
	return Eco.GEAR[slot][i]+maxi(0,heroes[id].gear[slot][i])*Eco.PLUS[slot]

func equip(id:String,slot:String,i:int) -> bool:
	var h:Dictionary = heroes[id]
	if not h.open or not slot in Eco.GEAR or i<0 or i>=h.gear[slot].size() or h.gear[slot][i]<0: return false
	h.worn[slot] = i
	save()
	return true

func temper(id:String,slot:String) -> bool:
	var h:Dictionary = heroes[id]
	if not h.open or not slot in Eco.GEAR: return false
	var reagent := "whetstone" if slot=="weapon" else "rivet"
	var i:int = h.worn[slot]
	if h[reagent]<=0 or h.gear[slot][i]>=Eco.MAX_PLUS: return false
	h[reagent] -= 1
	h.gear[slot][i] += 1
	save()
	return true

func collect(id:String,item:Dictionary) -> String:
	var h:Dictionary = heroes[id]
	var kind:String = item.kind
	var n:int = item.count
	var msg:String
	match kind:
		"key":
			keys += n
			msg = "+1 unlock key"
		"coin":
			coins += n
			msg = "+%d coin%s"%[n,"s" if n!=1 else ""]
		"weapon","armor":
			if h.gear[kind][n] < 0:
				h.gear[kind][n] = 0
				msg = Eco.label(id,kind,n)+"   [Tab]"
			else:
				var value:int = 24 if kind=="weapon" and n==3 else Eco.SCRAP_COINS
				coins += value
				msg = "Spare gear   +%d coins"%value
		"potion","whetstone","rivet":
			h[kind] += n
			msg = "+%d "%n + kind
		_: return ""
	save()
	return msg

func drink(id:String,actor:Dictionary) -> float:
	var h:Dictionary = heroes[id]
	if h.potion<=0 or actor.hp<=0 or actor.hp>=actor.max_hp: return 0.0
	var amount := minf(Eco.HEAL,actor.max_hp-actor.hp)
	actor.hp += amount
	h.potion -= 1
	save()
	return amount
