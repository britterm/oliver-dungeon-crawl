extends RefCounted
## Entries follow combat/roster.gd. Each piece has its own temper level.
const RELICS = preload("res://combat/relics.gd").ITEMS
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
const FORMS = ["Trail", "Moonlit", "Royal"]
const GEAR = {"weapon":[0,3,6,9],"armor":[0,1,2]}
const PLUS = {"weapon":2,"armor":1}
const MAX_PLUS = 2
const COSTS = [40,85,160]
const KEY_COST = 100
const PER_TIER = {"damage":2,"max_hp":12,"armor":1}
const HEAL = 45.0
const POTIONS = 2
const CHEST = {"potion":9,"weapon":28,"armor":27,"whetstone":18,"rivet":18}
const ENEMY = {"coin":51,"potion":2,"weapon":3,"armor":3,"whetstone":4,"rivet":4,"none":33}
const COINS = [1,3]
const SCRAP_COINS = 4
const SALES = {"rivet":6,"whetstone":8,"potion":5}

static func price(id:String) -> int:
	return CLASSES[id][0]

static func label(id:String,slot:String,form:int) -> String:
	if slot=="weapon" and form>0: return RELICS[id][form-1].name
	return FORMS[form]+" "+CLASSES[id][2 if slot=="weapon" else 3]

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
				count = 2 if rng.randf() < [0.08,0.34,0.54,0.68,0.8][level-1] else 1
			return {"kind":kind,"count":count}
	return {}
