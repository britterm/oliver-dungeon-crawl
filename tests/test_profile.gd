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
	for id in ["berserker","druid","tempest"]:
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
	p.keys=9
	p.coins=173
	p.prefs.auto=false
	p.save()
	assert(not p.save_error)
	var loaded = Profile.new(file)
	assert(loaded.heroes==p.heroes and loaded.coins==173 and loaded.keys==9 and not loaded.prefs.auto)
	assert(loaded.heroes.mage.potion==1 and loaded.stats("mage")==p.stats("mage"))
	loaded.save()
	FileAccess.open(file,FileAccess.WRITE).store_string("{broken")
	assert(Profile.new(file).heroes==p.heroes)
	for suffix in ["",".bak"]: DirAccess.remove_absolute(file+suffix)
	print("PASS progression, equipment and save recovery")
	quit()
