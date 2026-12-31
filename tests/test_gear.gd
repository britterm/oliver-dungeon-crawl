extends SceneTree
## Exercise the catalogs, the two independent bag capacities, purchases,
## gear sales and the actual combat stats/moves of every new item.
const Profile = preload("res://core/profile.gd")
const Eco = preload("res://core/economy.gd")
const Battle = preload("res://combat/battle.gd")
const Map = preload("res://dungeon/map.gd")
const Roster = preload("res://combat/roster.gd")

var fixture:=Map.new()
var seen:={}
var failures:=0
var checks:=0

func check(ok:bool, context:String):
	checks+=1
	if ok: return
	failures+=1
	push_error(context)

func _init():
	fixture.generate(616,1)
	fixture.spawns.clear()
	fixture.spawns.append({"kind":"boar","pos":fixture.start+Vector2.RIGHT*40})
	for hero in Roster.HEROES:
		for form in range(1,18):
			_item(hero,form)
		_trade(hero)
	check(seen.size()==408,"408 distinct non-starter equipment names")
	_rolls()
	print("Gear: %d checks, %d failures"%[checks,failures])
	quit(int(failures!=0))

func _item(hero:String,form:int):
	var p:=Profile.new()
	p.heroes[hero].open=true
	var sim:=Battle.new()
	var base:Dictionary=p.stats(hero)
	sim.setup(fixture,1,hero,base)
	for slot in Eco.GEAR:
		var title:=Eco.label(hero,slot,form)
		var text:=Eco.describe(hero,slot,form)
		check(not seen.has(title) and title.length()<=15,title+" has a unique short name")
		check(text.length()>0 and text.length()<=45,text+" fits the item description")
		seen[title]=true
		var item:={"kind":slot,"count":form}
		check(p.can_take(hero,item) and not p.collect(hero,item).is_empty(),title+" collected")
		check(p.heroes[hero].worn[slot]==0 and p.equip(hero,slot,form),title+" manually equipped")
	var a:Dictionary=sim.player
	a.hp-=20
	var hp:float=a.hp
	var stats:=p.stats(hero)
	sim.update_stats(stats)
	var perks:=Eco.Armor.bonuses(hero,form)
	var label_:=Eco.label(hero,"armor",form)
	check(a.hp==hp and not perks.is_empty(),label_+" doesn't heal on equip")
	check(a.weapon==form and a.armor==base.armor+Eco.GEAR.armor[form],label_+" defense")
	check(a.max_hp==base.max_hp+perks.get("max_hp",0),label_+" health")
	check(a.damage==base.damage+Eco.GEAR.weapon[form]+perks.get("damage",0),label_+" damage")
	check(a.speed==Roster.HEROES[hero].speed+perks.get("speed_bonus",0),label_+" speed")
	check(a.regen==Roster.REGEN_PLAYER+perks.get("regen",0),label_+" healing")
	check(a.stamina_regen==Roster.STAMINA_REGEN+perks.get("stamina_regen",0),label_+" stamina")
	check(a.parry_time==Roster.PARRY_TIME+perks.get("parry_time",0),label_+" parry")
	check(a.dodge_delay==Roster.DODGE_COOLDOWN-perks.get("dodge",0),label_+" dodge")
	check(p.equip(hero,"armor",0),label_+" removed")
	sim.update_stats(p.stats(hero))
	check(a.hp==hp and a.max_hp==base.max_hp and a.regen==Roster.REGEN_PLAYER,label_+" resets on unequip")
	if form in [13,14,15]:
		_style(p,hero,form)
	elif form>=4: _move(sim,hero,form)

func _style(p,hero:String,form:int):
	var label_:=Eco.label(hero,"weapon",form)
	for mode in 2:
		var sim:=Battle.new()
		sim.setup(fixture,1,hero,p.stats(hero))
		var a:Dictionary=sim.player
		var m:Dictionary=sim.enemies.front()
		m.rest=2.0
		var spec:=Eco.Weapons.move_for(hero,form,mode)
		var hint:=Eco.Weapons.attack_desc(hero,form,mode)
		check(Eco.Weapons.attack_name(hero,form,mode).length()<=13,label_+" attack name fits")
		check(hint.length()<=39 and hint.length()>4,label_+" attack tip fits")
		check(spec.reach<=220 and spec.delay>0 and spec.power>0,label_+" attack tuning")
		for other in [0,13,14,15]:
			if other==form: continue
			var baseline:=Eco.Weapons.move_for(hero,other,mode)
			check(spec.style!=baseline.style or spec.reach!=baseline.reach or spec.delay!=baseline.delay,label_+" changes attack "+str(mode))
		sim.tick(1.0/60,{"attack":true,"alt":mode==1,"aim":Vector2.RIGHT})
		check(a.mode==mode and a.attack_cd==spec.delay,label_+" cadence")
		var visuals:Array=sim.effects+sim.shots
		check(not visuals.is_empty() and visuals.all(func(v):return v.hero and v.weapon==form and v.mode==mode),label_+" effects")
		sim.tick(0.27,{})
		check(m.hp<m.max_hp,label_+" hits in mode "+str(mode))
		if spec.has("slow"): check(m.slow>0,label_+" slows")
		if spec.has("step"): check(a.pos.x>fixture.start.x,label_+" advances")
	var special:=Eco.Weapons.move_for(hero,form,2)
	var original:Dictionary=Roster.HEROES[hero].moves[2]
	special.erase("tint")
	var baseline:Dictionary=original.duplicate()
	baseline.erase("tint")
	check(special==baseline,label_+" preserves the hero's special")

func _move(sim,hero:String,form:int):
	# The three original weapons have live move tests in test_combat.gd.
	var mode:=0 if form in [4,6,9,12,16] else 1
	var label_:=Eco.label(hero,"weapon",form)
	var base:Dictionary=Roster.HEROES[hero].moves[mode]
	var spec:=Eco.Weapons.move_for(hero,form,mode)
	var a:Dictionary=sim.player
	var m:Dictionary=sim.enemies.front()
	# Keep the target outside the knight/paladin dash so the split
	# bolts are still visible on the first tick.
	if form==10 or (form==17 and hero in ["knight","paladin"]): m.pos+=Vector2.RIGHT*48
	if form==16: a.hp=0.49*a.max_hp
	m.rest=2.0
	a.stamina=50.0
	sim.tick(1.0/60,{"attack":true,"alt":mode==1,"aim":Vector2.RIGHT})
	match form:
		4: check(a.attack_cd<base.delay,label_+" attack speed")
		5,6,10,12: check(spec.has("echo") and sim.effects.size()+sim.shots.size()>=2,label_+" second effect")
		9: check(a.guard>0,label_+" shield")
		11: check(a.stamina>=59 and spec.power>base.power,label_+" stamina and power")
		17: check(sim.shots.size()>=8 and spec.echo.count==8,label_+" slowing stars")
	sim.tick(0.25,{})
	check(a.mode==mode and m.hp<m.max_hp,label_+" hits")
	if form==7: check(m.slow>1.0,label_+" lasting slow")
	if form==8: check(spec.push<0,label_+" pull")
	if form==16: check(m.max_hp-m.hp>a.damage*base.power*1.2,label_+" bonus when hurt")

func _trade(hero:String):
	var p:=Profile.new()
	p.coins=5000
	if not p.heroes[hero].open:
		check(not p.buy(hero,"potion") and not p.buy(hero,"weapon",4),hero+" requires unlock")
	p.heroes[hero].open=true
	var h:Dictionary=p.heroes[hero]
	var balance:int=p.coins
	check(p.buy(hero,"potion") and p.coins==balance-Eco.BUY_POTION and h.potion==Eco.POTIONS+1,hero+" buys potion")
	for slot in Eco.GEAR:
		var price:=Eco.buy_price(slot,1)
		balance=p.coins
		p.coins=price-1
		check(not p.buy(hero,slot,1) and p.coins==price-1,slot+" insufficient funds")
		p.coins=balance
		for invalid in [-1,0,3,18]:
			check(not p.buy(hero,slot,invalid),slot+" starter, relic, invalid purchase rejected")
		for form in [1,2,4,5,6,7,8,9,10]:
			balance=p.coins
			check(p.buy(hero,slot,form) and p.coins==balance-Eco.buy_price(slot,form),slot+" exact price")
			check(not p.buy(hero,slot,form),slot+" duplicate purchase rejected")
		check(p.owned(hero,slot).size()==Eco.CAPACITY,slot+" has ten slots")
		var treasure:={"kind":slot,"count":3}
		balance=p.coins
		check(not p.can_take(hero,treasure) and p.collect(hero,treasure).is_empty(),slot+" relic stays on ground")
		check(not p.buy(hero,slot,11) and p.coins==balance,slot+" cannot overfill")
		var duplicate:={"kind":slot,"count":1}
		check(p.can_take(hero,duplicate) and not p.collect(hero,duplicate).is_empty(),slot+" duplicates still scrap")
		check(p.coins==balance+Eco.SCRAP_COINS,slot+" credit for duplicate")
		check(p.equip(hero,slot,10),slot+" equip bought piece")
		check(not p.sell_gear(hero,slot,0) and not p.sell_gear(hero,slot,10),slot+" protect starter and equipped gear")
		h["whetstone" if slot=="weapon" else "rivet"]=1
		check(p.temper(hero,slot) and p.equip(hero,slot,0),slot+" temper and unequip")
		balance=p.coins
		check(p.sell_gear(hero,slot,10) and p.coins==balance+Eco.sell_price(slot,10,1),slot+" improvement resale")
		check(not p.sell_gear(hero,slot,10),slot+" cannot sell twice")
		check(p.can_take(hero,treasure) and not p.collect(hero,treasure).is_empty(),slot+" relic fits after sale")
	check(p.owned(hero,"weapon").size()==10 and p.owned(hero,"armor").size()==10,hero+" independent capacities")

func _rolls():
	var rng:=RandomNumberGenerator.new()
	rng.seed=2287
	for chest in [true,false]:
		var odds:Dictionary=Eco.CHEST if chest else Eco.ENEMY
		var total:=0
		for weight in odds.values(): total+=weight
		check(total==100 and odds.potion==(9 if chest else 2),"stable potion odds")
		check(odds.whetstone==odds.rivet and odds.rivet==(20 if chest else 5),"raised improvement supply odds")
		var choices:={"weapon":{},"armor":{}}
		for i in 8000:
			var item:=Eco.roll(rng,chest,1+i%5)
			if item.get("kind","") in choices:
				choices[item.kind][item.count]=true
		for slot in choices:
			var found:Dictionary=choices[slot]
			check(found.size()==16 and not found.has(0) and not found.has(3),slot+" random pool excludes starter and relic")
