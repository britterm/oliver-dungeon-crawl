extends SceneTree
const Profile = preload("res://core/profile.gd")
const Eco = preload("res://core/economy.gd")
func _init():
	var file := OS.get_temp_dir()+"/oliver-test-%d.json"%OS.get_process_id()
	var p = Profile.new(file)
	assert(not p.train("knight","armor") and not p.unlock("druid") and not p.buy_key())
	assert(p.keys==0 and p.coins==0)
	var other = p.stats("archer")
	p.coins=Eco.KEY_COST+Eco.COSTS[0]
	assert(p.train("knight","armor") and p.stats("knight").armor==5)
	assert(p.stats("archer")==other)
	assert(p.buy_key() and p.coins==0 and p.keys==1)
	assert(p.heroes.size()==12)
	assert(not p.sell("rogue","potion"))
	for id in Profile.Heroes.keys().slice(3):
		p.keys = Eco.price(id)
		assert(not p.train(id,"damage"))
		assert(p.unlock(id) and p.keys==0 and p.heroes[id].open)
		assert(not p.unlock(id))
	var full=Profile.new()
	full.coins=5000
	for id in ["mage","knight","archer"]:
		for stat in Eco.PER_TIER:
			var initial:float=full.stats(id)[stat]
			for cost in Eco.COSTS:
				var previous:int=full.coins
				assert(full.train(id,stat) and full.coins==previous-cost)
			var before:int=full.coins
			assert(not full.train(id,stat) and full.coins==before)
			assert(full.stats(id)[stat]==initial+Eco.COSTS.size()*Eco.PER_TIER[stat])
	assert(full.stats("tempest").damage==Profile.Heroes.tempest.damage)
	var actor = {"hp":80.0,"max_hp":90.0}
	assert(p.drink("mage",actor)==10 and p.drink("mage",actor)==0)
	for slot in Eco.GEAR:
		assert(not p.equip("mage",slot,2))
		p.collect("mage",{"kind":slot,"count":2})
		assert(p.heroes.mage.worn[slot]==0)
		assert(p.equip("mage",slot,2))
		assert(not p.temper("mage",slot))
		p.collect("mage",{"kind":"whetstone" if slot=="weapon" else "rivet","count":3})
		assert(p.temper("mage",slot) and p.temper("mage",slot) and not p.temper("mage",slot))
		assert(p.equip("mage",slot,0) and p.bonus("mage",slot,0)==0)
		assert(p.equip("mage",slot,2))
	var old_coins:int=p.coins
	p.collect("mage",{"kind":"weapon","count":2})
	assert(p.coins==old_coins+Eco.SCRAP_COINS and p.heroes.mage.gear.weapon[2]==Eco.MAX_PLUS)
	for item in Eco.SALES:
		assert(not p.sell("mage",item,-1) and not p.sell("mage",item,0))
		var n:int=p.heroes.mage[item]
		var wallet:int=p.coins
		assert(not p.sell("mage",item,n+1))
		assert(n>0 and p.sell("mage",item,n))
		assert(p.coins==wallet+n*Eco.SALES[item] and p.heroes.mage[item]==0)
	assert(not p.sell("mage","weapon") and not p.sell("ghost","potion"))
	p.collect("mage",{"kind":"potion","count":1})
	p.prefs.hard=true
	p.keys=9
	p.coins=173
	p.prefs.auto=false
	p.save()
	assert(not p.save_error)
	var loaded = Profile.new(file)
	assert(loaded.heroes==p.heroes and loaded.coins==173 and loaded.keys==9 and not loaded.prefs.auto)
	assert(loaded.prefs.hard and loaded.heroes.mage.potion==1 and loaded.stats("mage")==p.stats("mage"))
	loaded.save()
	FileAccess.open(file,FileAccess.WRITE).store_string("{broken")
	assert(Profile.new(file).heroes==p.heroes)
	# A pre-expansion profile has six heroes, three weapon slots and no hard flag.
	var old:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(file+".bak"))
	for id in Profile.Heroes.keys().slice(6): old.heroes.erase(id)
	old.prefs.erase("hard")
	for h in old.heroes.values():
		h.gear.weapon.resize(3)
		h.gear.armor.resize(3)
	FileAccess.open(file,FileAccess.WRITE).store_string(JSON.stringify(old))
	var upgraded=Profile.new(file)
	assert(upgraded.coins==173 and not upgraded.prefs.hard)
	assert(upgraded.heroes.size()==12 and not upgraded.heroes.rogue.open)
	assert(upgraded.heroes.mage==p.heroes.mage)
	assert(upgraded.stats("mage").weapon==2)
	upgraded.collect("mage",{"kind":"weapon","count":3})
	assert(upgraded.equip("mage","weapon",3) and Profile.new(file).stats("mage").weapon==3)
	# A twelve-hero save from the first expansion may have a tempered
	# relic weapon equipped but still uses three armor positions.
	var legacy:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(file))
	for h in legacy.heroes.values():
		h.gear.weapon.resize(4)
		h.gear.armor.resize(3)
	legacy.heroes.mage.gear.weapon[3]=2
	legacy.coins=3000
	FileAccess.open(file,FileAccess.WRITE).store_string(JSON.stringify(legacy))
	var expanded:=Profile.new(file)
	assert(expanded.heroes.mage.gear.weapon[3]==2 and expanded.stats("mage").weapon==3)
	assert(expanded.heroes.mage.gear.armor[2]==2 and expanded.heroes.mage.worn.armor==2)
	assert(expanded.owned("mage","weapon")==[0,2,3] and expanded.owned("mage","armor")==[0,2])
	# Fill both bags with non-contiguous IDs. Reload, sell, buy and check
	# that compacting the grid cannot change the worn piece or its temper.
	for slot in Eco.GEAR:
		for id in [4,5,6,7,8,9,12]:
			assert(expanded.buy("mage",slot,id))
		if slot=="armor": expanded.collect("mage",{"kind":slot,"count":3})
		assert(expanded.equip("mage",slot,12) and expanded.owned("mage",slot).size()==10)
		assert(not expanded.buy("mage",slot,11))
	var reloaded:=Profile.new(file)
	assert(reloaded.heroes==expanded.heroes and reloaded.coins==expanded.coins)
	for slot in Eco.GEAR:
		assert(reloaded.sell_gear("mage",slot,5) and reloaded.buy("mage",slot,11))
		assert(reloaded.heroes.mage.worn[slot]==12)
		assert(reloaded.heroes.mage.gear[slot][5]==-1 and reloaded.heroes.mage.gear[slot][11]==0)
		assert(not reloaded.sell_gear("mage",slot,12))
	assert(reloaded.buy("mage","potion"))
	var last:=Profile.new(file)
	assert(last.heroes==reloaded.heroes and last.coins==reloaded.coins)
	assert(last.heroes.mage.gear.weapon[3]==2 and last.heroes.mage.gear.armor[2]==2)
	# Import the previous 13-form save, then replace one piece with
	# the newest gear. Never free a slot by truncating an older form.
	var armory:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(file))
	armory.coins=500
	for h in armory.heroes.values():
		for slot in Eco.GEAR: h.gear[slot].resize(13)
	FileAccess.open(file,FileAccess.WRITE).store_string(JSON.stringify(armory))
	var modern:=Profile.new(file)
	assert(modern.heroes==last.heroes)
	for slot in Eco.GEAR:
		assert(modern.owned("mage",slot).size()==10 and not modern.buy("mage",slot,17))
		assert(modern.sell_gear("mage",slot,11) and modern.buy("mage",slot,17))
		assert(modern.equip("mage",slot,17))
		modern.collect("mage",{"kind":"whetstone" if slot=="weapon" else "rivet","count":1})
		assert(modern.temper("mage",slot))
	var newest:=Profile.new(file)
	assert(newest.heroes==modern.heroes and newest.coins==modern.coins)
	assert(newest.stats("mage").weapon==17 and newest.heroes.mage.worn.armor==17)
	assert(newest.heroes.mage.gear.armor[17]==1 and newest.heroes.mage.gear.weapon[17]==1)
	for suffix in ["",".bak"]: DirAccess.remove_absolute(file+suffix)
	print("PASS progression, equipment and save recovery")
	quit()
