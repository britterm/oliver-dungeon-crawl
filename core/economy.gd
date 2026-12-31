extends RefCounted
## Entries follow combat/roster.gd. Each piece has its own temper level.
const Weapons = preload("res://combat/relics.gd")
const Armor = preload("res://core/armor.gd")
const RELICS = Weapons.ITEMS
const CLASSES = {
	"knight":[0,"Sturdy sword fighter", "Sword", "Plate"],
	"archer":[0,"Fleet-footed sharpshooter", "Bow", "Leathers"],
	"mage":[0,"Fragile spell slinger", "Staff", "Robe"],
	"berserker":[3,"Slow, life-stealing bruiser", "Axe", "Mail"],
	"druid":[5,"Healing forest guardian", "Wand", "Mantle"],
	"tempest":[7,"Lightning-fast lancer", "Spear", "Aegis"],
	"rogue":[4,"Nimble dagger duelist", "Dagger", "Cloak"],
	"bard":[5,"Musical mischief maker", "Lute", "Doublet"],
	"paladin":[6,"Heavy hammer guardian", "Hammer", "Plate"],
	"frost":[7,"Ice and snow sorcerer", "Scepter", "Wraps"],
	"alchemist":[8,"Explosive potion brewer", "Flask", "Apron"],
	"reaper":[9,"Phantom scythe wielder", "Scythe", "Shroud"]
}
# Gear arrays map form ID to attack or defense bonus. Form 0 is starter
# equipment. Each bag holds ten of eighteen pieces, including the starter.
const CAPACITY = 10
const GEAR = {
	"weapon":[0,3,6,9,3,4,3,4,6,5,6,6,6,3,6,4,4,6],
	"armor":[0,1,2,3,1,1,1,1,2,2,2,2,2,1,2,1,1,2]
}
const COMMON = [1,4,5,6,7,13,15,16]
const RARE = [2,8,9,10,11,12,14,17]
const RARE_ODDS = [0.08,0.34,0.54,0.68,0.8]
const BUY_POTION = 18
const BUY_GEAR = [0,140,230,0]
const SELL_GEAR = [0,18,32,48]
const TEMPER_PREMIUM = 7
const PLUS = {"weapon":2,"armor":1}
const MAX_PLUS = 2
const COSTS = [40,85,160]
const KEY_COST = 100
const PER_TIER = {"damage":2,"max_hp":12,"armor":1}
const HEAL = 45.0
const POTIONS = 2
const CHEST = {"potion":9,"weapon":26,"armor":25,"whetstone":20,"rivet":20}
const ENEMY = {"coin":51,"potion":2,"weapon":3,"armor":3,"whetstone":5,"rivet":5,"none":31}
const COINS = [1,3]
const SCRAP_COINS = 4
const SALES = {"rivet":6,"whetstone":8,"potion":5}

static func price(id:String) -> int:
	return CLASSES[id][0]

static func style(slot:String,form:int) -> int:
	if slot not in GEAR or form<0 or form>=GEAR[slot].size(): return 0
	if form<=3: return form
	return 2 if form in RARE else 1

static func label(id:String,slot:String,form:int) -> String:
	if slot not in GEAR: return slot.capitalize()
	if form==0: return "Trail "+CLASSES[id][2 if slot=="weapon" else 3]
	if slot=="weapon": return Weapons.label(id,form)
	return Armor.NAMES[id][form-1]

static func describe(id:String,slot:String,form:int) -> String:
	if slot=="potion": return "Drink to restore up to %d HP."%int(HEAL)
	if slot not in GEAR: return ""
	if form==0: return "Starting gear. Always available."
	if slot=="weapon": return Weapons.describe(id,form)
	return Armor.describe(id,form)

static func buy_price(slot:String,form:int=0) -> int:
	if slot=="potion" and form==0: return BUY_POTION
	return BUY_GEAR[style(slot,form)]

static func sell_price(slot:String,form:int,temper:int=0) -> int:
	var grade:=style(slot,form)
	if grade==0 or temper<0 or temper>MAX_PLUS: return 0
	return SELL_GEAR[grade]+temper*TEMPER_PREMIUM

static func roll(rng:RandomNumberGenerator,chest:bool,level:int) -> Dictionary:
	var odds:Dictionary = CHEST if chest else ENEMY
	var value := rng.randf()*float(odds.values().reduce(func(a,b):return a+b))
	for kind in odds:
		value -= odds[kind]
		if value < 0:
			if kind == "none":
				return {}
			var count := rng.randi_range(COINS[0],COINS[1]) if kind=="coin" else 1
			# Equipment is resolved against the current class at pickup.
			if kind in GEAR:
				var pool:Array = RARE if rng.randf()<RARE_ODDS[level-1] else COMMON
				count = pool[rng.randi_range(0,pool.size()-1)]
			return {"kind":kind,"count":count}
	return {}
