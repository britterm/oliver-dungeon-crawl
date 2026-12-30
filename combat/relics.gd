extends RefCounted
## Form 0 is the hero's own kit. Forms 1 and 2 change one move.
## Form 3 is found in the full-clear chest and also transforms Q.
## Forms 4–12 are rolled from themed weapon families, with a name per class.
## Patches use the same pixel and power units as the base roster.

const Data := preload("res://combat/roster.gd")
const TINTS := [Color.WHITE, Color("73ecff"), Color("ff82ad"), Color("ffe06b"),
	Color("6dffba"), Color("a890ff"), Color("ff685e"), Color("50bcff"),
	Color("9be550"), Color("ffb263"), Color("ff85eb"), Color("cfe5ff"), Color("807bff")]

const ITEMS := {
	"knight":[
		{"name":"Frostfoil", "desc":"Crescent slows foes in a wider arc.",
		 0:{"fan":203,"slow":0.70}},
		{"name":"Battering Ram", "desc":"Lance Step shoves foes out of attacks.",
		 1:{"push":42,"width":20}},
		{"name":"Dawnbringer", "desc":"Cut all around. Q adds a beam of sun.",
		 0:{"style":"burst","reach":64},
		 2:{"echo":{"style":"thrust","reach":214,"width":27,"power":2.2}}},
	],
	"archer":[
		{"name":"Glasswing", "desc":"Quickshot pierces lines of enemies.",
		 0:{"pierce":true}},
		{"name":"Cherry Bomb", "desc":"Split Shot bursts on impact.",
		 1:{"splash":30}},
		{"name":"Goldfinch", "desc":"Fire twin arrows. Q rains 11 shafts.",
		 0:{"count":2,"fan":5,"power":0.69},
		 2:{"count":11,"fan":76,"slow":1.8}},
	],
	"mage":[
		{"name":"Snowglobe", "desc":"Spark slows foes in a larger burst.",
		 0:{"splash":47,"slow":0.61}},
		{"name":"Rose Thorn", "desc":"Ice Lance siphons 4 HP on hit.",
		 1:{"drain":4}},
		{"name":"Supernova", "desc":"Spark splits in 3. Q adds a nova.",
		 0:{"count":3,"fan":26,"power":0.54},
		 2:{"echo":{"style":"burst","power":2.4,"reach":112,"push":42}}},
	],
	"berserker":[
		{"name":"Whirligig", "desc":"Half Moon whirls in a full circle.",
		 0:{"style":"burst","reach":77}},
		{"name":"Crimson Crag", "desc":"Fault Line pulls a wider crowd in.",
		 1:{"width":70,"push":-50}},
		{"name":"Kingbreaker", "desc":"Cuts hurl axes. Q adds a shockwave.",
		 0:{"echo":{"style":"arrow","power":0.34,"reach":138,"speed":256,"pierce":true}},
		 2:{"echo":{"style":"slam","power":2.0,"reach":90,"width":90,"push":55}}},
	],
	"druid":[
		{"name":"Bluebell", "desc":"Briar chills every foe it touches.",
		 0:{"slow":0.57}},
		{"name":"Snapdragon", "desc":"Root Snare also knocks foes back.",
		 1:{"push":35}},
		{"name":"Honeycomb", "desc":"Fire three thorns. Q calls a swarm.",
		 0:{"count":3,"fan":22,"power":0.53},
		 2:{"echo":{"style":"orb","power":1.38,"reach":200,"speed":345,"count":9,"fan":120,"pierce":true}}},
	],
	"tempest":[
		{"name":"Windchill", "desc":"Stormcall chills up to six foes.",
		 1:{"slow":0.8,"count":6}},
		{"name":"Gale Rider", "desc":"Skewer with a small, guarded dash.",
		 0:{"step":14,"guard":0.075}},
		{"name":"Bolt Catcher", "desc":"Thrusts arc. Q lands a thunderclap.",
		 0:{"echo":{"style":"chain","power":0.34,"reach":112,"width":16,"count":3,"hop":87}},
		 2:{"echo":{"style":"burst","power":2.6,"reach":108,"push":42}}},
	],
	"rogue":[
		{"name":"Icicle Fang", "desc":"Pinwheel pierces and slows foes.",
		 1:{"pierce":true,"slow":0.92}},
		{"name":"Mosquito", "desc":"Shiv steals 1 HP per cut.",
		 0:{"drain":1}},
		{"name":"Crown Jewel", "desc":"Toss five knives. Q doubles spin damage.",
		 1:{"count":5,"fan":36},
		 2:{"echo":{"style":"burst","power":9.6,"reach":122,"push":48}}},
	],
	"bard":[
		{"name":"Winter Waltz", "desc":"Refrain slows up to three foes.",
		 0:{"slow":0.5,"count":3}},
		{"name":"Heartstrings", "desc":"Bass Drop heals 5 HP on hit.",
		 1:{"drain":5}},
		{"name":"Angel Choir", "desc":"Play 4 notes. Q heals and pulses.",
		 0:{"count":4,"hop":112},
		 2:{"heal":16,"echo":{"style":"burst","power":2.8,"reach":144,"push":46}}},
	],
	"paladin":[
		{"name":"Avalanche", "desc":"Hammer blows slow a wider crowd.",
		 0:{"width":57,"slow":0.75}},
		{"name":"Roseguard", "desc":"Bulwark gives a longer shield.",
		 1:{"guard":0.48}},
		{"name":"Cathedral", "desc":"Send out bells. Q adds holy fire.",
		 0:{"echo":{"style":"orb","power":0.32,"reach":146,"speed":255,"splash":46}},
		 2:{"echo":{"style":"chain","power":2.4,"reach":192,"width":62,"count":5,"hop":113}}},
	],
	"frost":[
		{"name":"Blue Glacier", "desc":"Icicle splinters on contact.",
		 0:{"splash":41}},
		{"name":"Frostbite", "desc":"Ice Floes sweeps foes backward.",
		 1:{"push":11}},
		{"name":"Solstice", "desc":"Pierce with ice. Q fires 9 shards.",
		 0:{"pierce":true,"power":1.2},
		 2:{"echo":{"style":"arrow","power":1.65,"reach":199,"speed":340,"pierce":true,"count":9,"fan":95}}},
	],
	"alchemist":[
		{"name":"Glue Pot", "desc":"Taffy Trap pulls foes together.",
		 1:{"push":-40,"width":80}},
		{"name":"Hot Sauce", "desc":"Fizz Bomb also sprays hot sparks.",
		 0:{"echo":{"style":"arrow","power":0.19,"reach":128,"count":3,"fan":42,"speed":295}}},
		{"name":"Midas Brew", "desc":"Twin flasks. Q sets off 9 rockets.",
		 0:{"count":2,"fan":14,"power":0.67},
		 2:{"count":9,"fan":81,"push":11}},
	],
	"reaper":[
		{"name":"Moon Hook", "desc":"Soul Hook also slows for 2 seconds.",
		 1:{"slow":2.0}},
		{"name":"Red Lantern", "desc":"Harvest steals 3 HP per sweep.",
		 0:{"drain":3}},
		{"name":"Last Light", "desc":"Sweep all around. Q calls ghosts.",
		 0:{"style":"burst","reach":80},
		 2:{"echo":{"style":"orb","power":1.6,"reach":190,"count":7,"fan":118,"speed":280,"splash":38}}},
	]
}

const FAMILY_NAMES = {
	"knight": ["Windcutter","Star Brand","Hot Iron","Tidebreaker","Briar Blade","Bell Guard","Prism Edge","Pale Saber","Black Knight"],
	"archer": ["Wingtip","Orion","Firefly","Wavecrest","Thorn String","Copper Hawk","Shardshot","Moonbow","Nightjar"],
	"mage": ["Gust","Cosmos","Kindling","River Rune","Willow Rod","Brass Wand","Crystal Key","Luna","Void Star"],
	"berserker": ["Windmill","Meteor","Firewood","Sea Wolf","Oak Splitter","Gong","Glass Axe","Silver Fang","Void Cleaver"],
	"druid": ["Dandelion","Stardust","Firethorn","Dewdrop","Bramble","Bellflower","Glass Lily","Moonflower","Black Orchid"],
	"tempest": ["Jetstream","Star Lance","Sun Flare","Trident","Thorn Pike","Church Spire","Quartz Spear","Crescent Pike","Skybreaker"],
	"rogue": ["Swiftwing","Star Shank","Matchstick","Sea Needle","Barbed Fang","Bell Tinker","Diamond Tip","Silver Sliver","Blackout"],
	"bard": ["Wind Song","Starlight","Bonfire","High Note","Rosewood","Brass Band","Crystal Duet","Nocturne","Night Opera"],
	"paladin": ["Gale Hammer","Star Fall","Forge Heart","Floodgate","Iron Root","Bell Clapper","Prism Hammer","Moonstone","Black Belfry"],
	"frost": ["Flurry","Star Flake","Cold Fire","Snowmelt","Fir Branch","Sleigh Bell","Ice Prism","Snow Moon","Midnight Sun"],
	"alchemist": ["Mint Fizz","Nebula","Firewater","Soda Pop","Burr Brew","Copper Still","Gem Juice","Lunar Elixir","Violet Storm"],
	"reaper": ["Wind Scythe","Soul Nova","Hellfire","Ghost Wave","Hooked Vine","Death Knell","Glass Reaper","Pale Harvest","Night Terror"]
}

const FAMILY_DESC = [
	"Primary attack recovers 15% sooner.",
	"Second attack pulses around you.",
	"Primary attack also fires an ember.",
	"Second attack slows foes for 1.5s.",
	"Second attack pulls enemies inward.",
	"Primary attack briefly guards you.",
	"Second attack casts twin crystal bolts.",
	"Second attack adds 9 stamina, +10% power.",
	"Primary attack adds a lightning arc."
]

static func label(hero:String, form:int) -> String:
	return ITEMS[hero][form-1].name if form<=3 else FAMILY_NAMES[hero][form-4]

static func describe(hero:String, form:int) -> String:
	return ITEMS[hero][form-1].desc if form<=3 else FAMILY_DESC[form-4]

static func move_for(hero: String, form: int, mode: int) -> Dictionary:
	var base: Dictionary = Data.HEROES[hero].moves[mode]
	if form == 0:
		return base
	var spec := base.duplicate()
	if form <= 3:
		var item: Dictionary = ITEMS[hero][form - 1]
		if item.has(mode):
			spec.merge(item[mode], true)
	elif mode == 0:
		match form:
			4: spec.delay *= 0.85
			6: spec.echo = {"style":"orb","power":0.23,"reach":126,"speed":340,"splash":22}
			9: spec.guard = 0.075
			12: spec.echo = {"style":"chain","power":0.24,"reach":114,"width":16,"count":2,"hop":85}
	elif mode == 1:
		match form:
			5: spec.echo = {"style":"burst","reach":71,"power":0.42}
			7: spec.slow = 1.5
			8: spec.push = -86.0 if hero=="reaper" else -26.0
			10: spec.echo = {"style":"orb","power":0.29,"reach":151,"speed":380,"count":2,"fan":12}
			11:
				spec.power *= 1.1
				spec.stamina = 9
	spec.tint = TINTS[form]
	return spec
