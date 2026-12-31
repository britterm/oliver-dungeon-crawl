extends RefCounted
## Form 0 is the hero's own kit. Forms 1 and 2 change one move.
## Form 3 is found in the full-clear chest and also transforms Q.
## Forms 4–12, 16 and 17 are named enchantments. Forms 13–15 replace
## both regular moves with a distinct weapon style for that hero.
## Patches use the same pixel and power units as the base roster.

const Data := preload("res://combat/roster.gd")
const TINTS := [Color.WHITE, Color("73ecff"), Color("ff82ad"), Color("ffe06b"),
	Color("6dffba"), Color("a890ff"), Color("ff685e"), Color("50bcff"),
	Color("9be550"), Color("ffb263"), Color("ff85eb"), Color("cfe5ff"), Color("807bff"),
	Color("4be3b8"), Color("ffa253"), Color("f5e58e"), Color("e974be"), Color("948cff")]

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

const CHARMS = {
	"knight":["Petal Edge","Eclipse Steel"], "archer":["Bloomshot","Star Quiver"],
	"mage":["Cherry Spark","Cosmic Quill"], "berserker":["Petal Storm","Night Splitter"],
	"druid":["Pink Clover","Twilit Thorn"], "tempest":["Blossom Pike","Dusk Lance"],
	"rogue":["Plum Knife","Shadow Spike"], "bard":["Pink Duet","Twilight Lyre"],
	"paladin":["Spring Dawn","Vesper Bell"], "frost":["Cherry Ice","Fading Light"],
	"alchemist":["Bloom Brew","Night Potion"], "reaper":["Petal Reap","Dark Crescent"]
}

# The three alternative weapons replace the entire attack, rather than
# merging fields like the enchantments. A melee replacement for an arrow
# must not inherit a projectile's speed, piercing or contact effect.
const STYLES = {
	"knight":[
		{"name":"Short Sword","attacks":["Quick Cut","Rush"],"tips":["Fast close cuts","Dash and stab"],
		 "moves":[{"style":"slash","reach":44,"fan":117,"delay":0.23,"power":0.72},
				  {"style":"thrust","reach":88,"width":13,"step":36,"delay":0.44,"power":1.18}]},
		{"name":"Greatsword","attacks":["Cleaver","Crater"],"tips":["Wide heavy swings","Shove with a slam"],
		 "moves":[{"style":"slash","reach":73,"fan":176,"delay":0.55,"power":1.55},
				  {"style":"slam","reach":64,"width":51,"push":37,"delay":0.86,"power":1.94}]},
		{"name":"Rapier","attacks":["Needle","Riposte"],"tips":["Narrow jabs","Guard and lunge"],
		 "moves":[{"style":"thrust","reach":97,"width":8,"delay":0.27,"power":0.77},
				  {"style":"thrust","reach":127,"width":15,"step":33,"guard":0.18,"delay":0.74,"power":1.6}]}
	],
	"archer":[
		{"name":"Longbow","attacks":["Broadhead","Pinning Shot"],"tips":["Piercing arrows","Slow in a line"],
		 "moves":[{"style":"arrow","reach":220,"speed":504,"pierce":true,"delay":0.4,"power":1.36},
				  {"style":"thrust","reach":212,"width":9,"slow":1.25,"delay":0.62,"power":1.69}]},
		{"name":"Crossbow","attacks":["Iron Bolt","Bolt Barrage"],"tips":["Heavy bolt","Twin shoving bolts"],
		 "moves":[{"style":"arrow","reach":185,"speed":562,"width":7,"delay":0.49,"power":1.87},
				  {"style":"arrow","reach":157,"speed":462,"count":2,"fan":12,"push":19,"delay":0.72,"power":1.28}]},
		{"name":"Shortbow","attacks":["Flit","Quiver Fan"],"tips":["Rapid close shots","Five-arrow fan"],
		 "moves":[{"style":"arrow","reach":143,"speed":405,"delay":0.18,"power":0.68},
				  {"style":"arrow","reach":149,"speed":358,"count":5,"fan":64,"delay":0.68,"power":0.67}]}
	],
	"mage":[
		{"name":"Spellbook","attacks":["Runes","Page Storm"],"tips":["Link three foes","Sweep pages around"],
		 "moves":[{"style":"chain","reach":156,"width":12,"hop":70,"count":3,"delay":0.45,"power":0.89},
				  {"style":"burst","reach":93,"push":24,"delay":0.76,"power":1.38}]},
		{"name":"Sun Orb","attacks":["Solar Flare","Gravity Well"],"tips":["Wide explosions","Pull a group inward"],
		 "moves":[{"style":"orb","reach":162,"speed":260,"splash":57,"delay":0.57,"power":1.34},
				  {"style":"slam","reach":94,"width":69,"push":-40,"delay":0.92,"power":1.71}]},
		{"name":"Pixie Wand","attacks":["Glimmer","Twinkles"],"tips":["Rapid sparks","Three slowing bolts"],
		 "moves":[{"style":"orb","reach":154,"speed":421,"delay":0.26,"power":0.65},
				  {"style":"orb","reach":185,"speed":380,"count":3,"fan":34,"slow":0.84,"delay":0.71,"power":0.69}]}
	],
	"berserker":[
		{"name":"Hatchet","attacks":["Chop","Axe Toss"],"tips":["Quick chops","Throw through foes"],
		 "moves":[{"style":"slash","reach":52,"fan":128,"delay":0.32,"power":0.68},
				  {"style":"arrow","reach":165,"speed":319,"pierce":true,"width":8,"delay":0.71,"power":1.14}]},
		{"name":"Greataxe","attacks":["Split Oak","Ground Break"],"tips":["Long slow swings","Shove all around"],
		 "moves":[{"style":"slash","reach":80,"fan":210,"delay":0.71,"power":1.41},
				  {"style":"burst","reach":91,"push":56,"delay":1.0,"power":1.67}]},
		{"name":"Warpick","attacks":["Puncture","Pick Hook"],"tips":["Piercing lunges","Hook a foe closer"],
		 "moves":[{"style":"thrust","reach":81,"width":14,"step":9,"delay":0.49,"power":1.01},
				  {"style":"thrust","reach":113,"width":24,"push":-42,"delay":0.82,"power":1.41}]}
	],
	"druid":[
		{"name":"Thorn Branch","attacks":["Bramble","Root Wall"],"tips":["Slow with a sweep","Grow a spiked wall"],
		 "moves":[{"style":"slash","reach":75,"fan":147,"slow":0.44,"delay":0.37,"power":1.11},
				  {"style":"thrust","reach":123,"width":34,"push":28,"delay":0.73,"power":1.61}]},
		{"name":"Sunflower","attacks":["Seed Pair","Sunbeam"],"tips":["Fire twin seeds","Siphon 3 HP in a line"],
		 "moves":[{"style":"orb","reach":174,"speed":353,"count":2,"fan":11,"delay":0.44,"power":0.74},
				  {"style":"thrust","reach":174,"width":17,"drain":3,"delay":0.87,"power":1.64}]},
		{"name":"Crystal Orb","attacks":["Dewdrop","Spore Cloud"],"tips":["Burst on impact","Slow all around"],
		 "moves":[{"style":"orb","reach":162,"speed":313,"splash":42,"delay":0.46,"power":1.21},
				  {"style":"burst","reach":104,"slow":1.1,"delay":0.88,"power":1.62}]}
	],
	"tempest":[
		{"name":"Javelin","attacks":["Hurl","Rushdown"],"tips":["Throw through foes","Guarded rush"],
		 "moves":[{"style":"arrow","reach":173,"speed":408,"pierce":true,"delay":0.42,"power":1.18},
				  {"style":"thrust","reach":95,"width":19,"guard":0.14,"step":47,"delay":0.6,"power":1.37}]},
		{"name":"Halberd","attacks":["Gust","Storm Eye"],"tips":["Heavy sweep","Pull all around"],
		 "moves":[{"style":"slash","reach":93,"fan":134,"delay":0.53,"power":1.55},
				  {"style":"burst","reach":108,"push":-36,"delay":0.81,"power":1.68}]},
		{"name":"Reef Trident","attacks":["Triple Jab","Sea Spray"],"tips":["Broad jabs","Three piercing waves"],
		 "moves":[{"style":"thrust","reach":74,"width":26,"delay":0.34,"power":1.11},
				  {"style":"arrow","reach":165,"speed":330,"pierce":true,"count":3,"fan":36,"delay":0.67,"power":0.73}]}
	],
	"rogue":[
		{"name":"Stiletto","attacks":["Poke","Blink"],"tips":["Rapid pokes","Blink through foes"],
		 "moves":[{"style":"thrust","reach":58,"width":8,"delay":0.14,"power":0.76},
				  {"style":"thrust","reach":102,"width":12,"step":56,"guard":0.13,"delay":0.51,"power":1.98}]},
		{"name":"Kukri","attacks":["Carve","Whirl"],"tips":["Broad slashes","Sweep all around"],
		 "moves":[{"style":"slash","reach":57,"fan":154,"delay":0.27,"power":1.38},
				  {"style":"burst","reach":73,"delay":0.6,"power":2.47}]},
		{"name":"Throwing Stars","attacks":["Flick","North Star"],"tips":["Rapid star toss","Slow in a five-star fan"],
		 "moves":[{"style":"arrow","reach":143,"speed":450,"delay":0.22,"power":0.93},
				  {"style":"arrow","reach":135,"speed":380,"count":5,"fan":62,"slow":0.71,"delay":0.73,"power":0.85}]}
	],
	"bard":[
		{"name":"Reed Flute","attacks":["Whistle","Lullaby"],"tips":["Piercing notes","Slow all around"],
		 "moves":[{"style":"orb","reach":173,"speed":358,"pierce":true,"delay":0.31,"power":0.89},
				  {"style":"burst","reach":98,"slow":1.2,"delay":0.8,"power":1.65}]},
		{"name":"Golden Harp","attacks":["Chord","Ballad"],"tips":["Three-note fan","Link four foes"],
		 "moves":[{"style":"orb","reach":146,"speed":359,"count":3,"fan":41,"delay":0.45,"power":0.56},
				  {"style":"chain","reach":177,"width":18,"count":4,"hop":103,"delay":0.78,"power":1.58}]},
		{"name":"Hunting Horn","attacks":["Fanfare","Thunder"],"tips":["Broad sound waves","Shove a line of foes"],
		 "moves":[{"style":"slash","reach":103,"fan":139,"delay":0.41,"power":1.13},
				  {"style":"thrust","reach":171,"width":39,"push":46,"delay":0.94,"power":1.8}]}
	],
	"paladin":[
		{"name":"Mace","attacks":["Knock","Bash"],"tips":["Quick swings","Guard and bash"],
		 "moves":[{"style":"slash","reach":56,"fan":147,"delay":0.39,"power":0.84},
				  {"style":"thrust","reach":75,"width":27,"step":26,"push":23,"guard":0.25,"delay":0.91,"power":1.35}]},
		{"name":"Maul","attacks":["Earthfall","Quake"],"tips":["Heavy crushing hits","Shove all around"],
		 "moves":[{"style":"slam","reach":55,"width":54,"delay":0.67,"power":1.41},
				  {"style":"burst","reach":106,"push":55,"delay":1.0,"power":1.64}]},
		{"name":"Flail","attacks":["Swirl","Chain Lash"],"tips":["Sweep all around","Pull with the chain"],
		 "moves":[{"style":"burst","reach":56,"delay":0.57,"power":1.03},
				  {"style":"thrust","reach":128,"width":16,"push":-62,"delay":0.72,"power":1.31}]}
	],
	"frost":[
		{"name":"Ice Wand","attacks":["Frost Ray","Snowfall"],"tips":["Quick chilling beam","Hail ahead"],
		 "moves":[{"style":"thrust","reach":126,"width":8,"slow":0.37,"delay":0.31,"power":0.81},
				  {"style":"slam","reach":89,"width":58,"slow":1.12,"delay":0.79,"power":1.54}]},
		{"name":"Snowflake Orb","attacks":["Snowball","Snowdrift"],"tips":["Slowing explosions","Push all around"],
		 "moves":[{"style":"orb","reach":168,"speed":312,"splash":43,"slow":0.52,"delay":0.48,"power":1.25},
				  {"style":"burst","reach":105,"push":38,"delay":0.86,"power":1.61}]},
		{"name":"Ice Spear","attacks":["Skewer","Hailstone"],"tips":["Slow with a jab","Throw through foes"],
		 "moves":[{"style":"thrust","reach":99,"width":16,"slow":0.61,"delay":0.34,"power":1.02},
				  {"style":"arrow","reach":202,"speed":447,"pierce":true,"push":26,"delay":0.72,"power":1.52}]}
	],
	"alchemist":[
		{"name":"Acid Vial","attacks":["Spatter","Spray"],"tips":["Quick acid bursts","Three slowing shots"],
		 "moves":[{"style":"orb","reach":145,"speed":370,"splash":24,"delay":0.31,"power":0.73},
				  {"style":"orb","reach":139,"speed":331,"count":3,"fan":31,"slow":0.93,"delay":0.7,"power":0.66}]},
		{"name":"Powder Keg","attacks":["Blast","Detonate"],"tips":["Large explosions","Shove all around"],
		 "moves":[{"style":"orb","reach":152,"speed":222,"splash":64,"delay":0.7,"power":1.52},
				  {"style":"burst","reach":103,"push":47,"delay":0.94,"power":1.76}]},
		{"name":"Glass Retort","attacks":["Bubble","Fumes"],"tips":["Piercing bubbles","Slow with a wide mist"],
		 "moves":[{"style":"orb","reach":178,"speed":368,"pierce":true,"delay":0.37,"power":0.82},
				  {"style":"slash","reach":113,"fan":128,"slow":1.2,"delay":0.81,"power":1.62}]}
	],
	"reaper":[
		{"name":"Sickle","attacks":["Prune","Reap"],"tips":["Rapid leeching cuts","Spin to steal 3 HP"],
		 "moves":[{"style":"slash","reach":47,"fan":123,"drain":1,"delay":0.29,"power":0.73},
				  {"style":"burst","reach":71,"drain":3,"delay":0.82,"power":1.6}]},
		{"name":"Great Scythe","attacks":["Fell","Thresh"],"tips":["Wide leeching cuts","Pull all around"],
		 "moves":[{"style":"slash","reach":91,"fan":209,"drain":2,"delay":0.61,"power":1.43},
				  {"style":"burst","reach":105,"push":-46,"delay":0.91,"power":1.57}]},
		{"name":"Chain Hook","attacks":["Snag","Soul Tether"],"tips":["Pull with quick jabs","Link three foes"],
		 "moves":[{"style":"thrust","reach":102,"width":9,"push":-17,"delay":0.53,"power":1.09},
				  {"style":"chain","reach":159,"width":15,"count":3,"hop":85,"slow":0.93,"delay":0.84,"power":1.43}]}
	]
}

static func attack_name(hero:String, form:int, mode:int) -> String:
	if form in [13,14,15] and mode<2:
		return STYLES[hero][form-13].attacks[mode]
	return Data.HEROES[hero][["primary","secondary","special"][mode]]

static func attack_desc(hero:String, form:int, mode:int) -> String:
	if form in [13,14,15] and mode<2:
		return STYLES[hero][form-13].tips[mode]+"."
	return Data.HEROES[hero][["primary_desc","secondary_desc","special_desc"][mode]]

static func label(hero:String, form:int) -> String:
	if form in [13,14,15]: return STYLES[hero][form-13].name
	if form>=16: return CHARMS[hero][form-16]
	return ITEMS[hero][form-1].name if form<=3 else FAMILY_NAMES[hero][form-4]

static func describe(hero:String, form:int) -> String:
	if form in [13,14,15]: return "  /  ".join(STYLES[hero][form-13].tips)
	if form==16: return "Primary hits 25% harder below half HP."
	if form==17: return "Second attack releases 8 slowing stars."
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
	elif form in [13,14,15] and mode<2:
		spec = STYLES[hero][form-13].moves[mode].duplicate()
	elif mode == 0:
		match form:
			4: spec.delay *= 0.85
			6: spec.echo = {"style":"orb","power":0.23,"reach":126,"speed":340,"splash":22}
			9: spec.guard = 0.075
			12: spec.echo = {"style":"chain","power":0.24,"reach":114,"width":16,"count":2,"hop":85}
			16: spec.low_hp_bonus = 0.25
	elif mode == 1:
		match form:
			5: spec.echo = {"style":"burst","reach":71,"power":0.42}
			7: spec.slow = 1.5
			8: spec.push = -86.0 if hero=="reaper" else -26.0
			10: spec.echo = {"style":"orb","power":0.29,"reach":151,"speed":380,"count":2,"fan":12}
			11:
				spec.power *= 1.1
				spec.stamina = 9
			17: spec.echo = {"style":"orb","power":0.19,"reach":112,"speed":284,"count":8,"fan":315,"slow":0.58}
	spec.tint = TINTS[form]
	return spec
