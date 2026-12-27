extends RefCounted
## Combat data in pixels and seconds. Strike power scales the equipped weapon.
## "fan" is total spread in degrees. "reach" for a shot is its flight distance.

const HEROES := {
	"knight": {
		"max_hp":135, "armor":4, "damage":20, "speed":90, "tint":Color("ffde69"),
		"primary":"Crescent", "primary_desc":"Cut a wide arc in front of you.",
		"secondary":"Lance Step", "secondary_desc":"Lunge through a line of foes.",
		"special":"Sunwheel", "special_desc":"Blast foes away on all sides.",
		"moves":[
			{"style":"slash","power":1.0,"reach":58,"delay":0.35,"fan":134},
			{"style":"thrust","power":1.5,"reach":110,"delay":0.57,"width":13,"step":28},
			{"style":"burst","power":5.0,"reach":123,"delay":0.24,"push":60},
		]
	},
	"archer": {
		"max_hp":100, "armor":2, "damage":16, "speed":103, "tint":Color("a3f97f"),
		"primary":"Quickshot", "primary_desc":"Loose a single long-range arrow.",
		"secondary":"Split Shot", "secondary_desc":"Fire three arrows in a fan.",
		"special":"Starfall", "special_desc":"Fling a fan of piercing arrows.",
		"moves":[
			{"style":"arrow","power":1.0,"reach":332,"delay":0.28,"speed":418},
			{"style":"arrow","power":0.86,"reach":249,"delay":0.57,"speed":360,"count":3,"fan":26},
			{"style":"arrow","power":2.4,"reach":360,"delay":0.22,"speed":466,"count":7,"fan":64,"pierce":true},
		]
	},
	"mage": {
		"max_hp":88, "armor":1, "damage":24, "speed":95, "tint":Color("bc9bff"),
		"primary":"Spark", "primary_desc":"Throw an orb that bursts on hit.",
		"secondary":"Ice Lance", "secondary_desc":"Pierce and slow foes in a line.",
		"special":"Starfire", "special_desc":"Sweep a wide beam of light.",
		"moves":[
			{"style":"orb","power":1.0,"reach":259,"delay":0.44,"speed":290,"splash":36},
			{"style":"thrust","power":1.2,"reach":210,"delay":0.72,"width":12,"slow":0.85,"tint":Color("78e4ff")},
			{"style":"thrust","power":5.5,"reach":320,"delay":0.24,"width":52,"tint":Color("ffe2ff")},
		]
	},
	"berserker": {
		"max_hp":158, "armor":4, "damage":34, "speed":78, "tint":Color("ff984d"),
		"primary":"Half Moon", "primary_desc":"Sweep your axe in a huge arc.",
		"secondary":"Fault Line", "secondary_desc":"Slam the ground ahead of you.",
		"special":"Blood Moon", "special_desc":"Spin and siphon health on hit.",
		"moves":[
			{"style":"slash","power":1.0,"reach":68,"delay":0.51,"fan":195},
			{"style":"slam","power":1.45,"reach":66,"delay":0.8,"width":51,"push":25},
			{"style":"burst","power":3.6,"reach":104,"delay":0.28,"drain":22,"tint":Color("ff4d79")},
		]
	},
	"druid": {
		"max_hp":120, "armor":3, "damage":22, "speed":95, "tint":Color("56f4ac"),
		"primary":"Briar", "primary_desc":"Shoot a piercing thorn.",
		"secondary":"Root Snare", "secondary_desc":"Burst and slow foes up ahead.",
		"special":"Rebloom", "special_desc":"Heal and blast away nearby foes.",
		"moves":[
			{"style":"orb","power":1.0,"reach":274,"delay":0.34,"speed":331,"pierce":true},
			{"style":"slam","power":1.65,"reach":90,"delay":0.77,"width":77,"slow":1.2},
			{"style":"burst","power":4.6,"reach":134,"delay":0.22,"heal":31,"push":38},
		]
	},
	"tempest": {
		"max_hp":125, "armor":4, "damage":24, "speed":105, "tint":Color("70ddff"),
		"primary":"Skewer", "primary_desc":"Thrust your spear straight ahead.",
		"secondary":"Stormcall", "secondary_desc":"Chain lightning between foes.",
		"special":"Thunderstep", "special_desc":"Dash through foes with a bolt.",
		"moves":[
			{"style":"thrust","power":1.0,"reach":85,"delay":0.30,"width":14},
			{"style":"chain","power":1.2,"reach":179,"delay":0.54,"width":26,"count":4,"hop":125},
			{"style":"thrust","power":6.0,"reach":235,"delay":0.17,"width":37,"step":145,"guard":0.44},
		]
	}
}

const HALO_POWER := 1.5
const REGEN_PLAYER := 1.8
const REGEN_MONSTER := 1.55
const REGEN_BOSS_FRACTION := 0.025
const SPECIAL_CHARGE := 0.95
const SPECIAL_COOLDOWN := 4.8
const DODGE_TIME := 0.20
const DODGE_COOLDOWN := 0.95
const DODGE_SPEED := 325.0
const SPRINT := 1.60
const HURT_GRACE := 0.43

# Windup is the time from telegraph to impact. Recover is the delay until
# another attack can be queued. Ranged "count" grows on later floors.
const MONSTERS := {
	"slime":{"role":"bite","hp":104,"damage":12,"speed":55,"windup":0.54,"recover":0.92,"reach":36,"area":26,"tint":Color("a9ef62")},
	"pea":{"role":"shoot","hp":93,"damage":11,"speed":44,"windup":0.63,"recover":1.52,"reach":202,"count":1,"speed_shot":135,"tint":Color("c1fc54")},
	"boar":{"role":"smash","hp":187,"damage":18,"speed":39,"windup":0.77,"recover":1.55,"reach":56,"area":54,"tint":Color("ff9766")},
	"beetle":{"role":"bite","technique":"horn","hp":124,"damage":14,"speed":61,"windup":0.54,"recover":0.87,"reach":40,"area":30,"tint":Color("64ddff")},
	"fairy":{"role":"shoot","hp":103,"damage":13,"speed":48,"windup":0.65,"recover":1.61,"reach":210,"count":2,"speed_shot":151,"tint":Color("ff89ee")},
	"golem":{"role":"smash","technique":"quakes","hp":220,"damage":22,"speed":41,"windup":0.76,"recover":1.47,"reach":59,"area":56,"tint":Color("97f5e8")},
	"imp":{"role":"bite","technique":"flare","hp":145,"damage":16,"speed":66,"windup":0.48,"recover":0.82,"reach":43,"area":33,"tint":Color("ff9564")},
	"cultist":{"role":"shoot","hp":118,"damage":15,"speed":52,"windup":0.67,"recover":1.75,"reach":220,"count":3,"speed_shot":174,"tint":Color("ff72d6")},
	"skeleton":{"role":"smash","technique":"cleave","hp":249,"damage":25,"speed":45,"windup":0.8,"recover":1.4,"reach":66,"area":62,"tint":Color("ffab65")},
	"frog":{"role":"boss","hp":1910,"damage":18,"speed":54,"tint":Color("aded5d"),"title":"King Ribbit"},
	"mushroom":{"role":"boss","hp":2310,"damage":20,"speed":46,"tint":Color("ff92f9"),"title":"Queen Morella"},
	"dragon":{"role":"boss","hp":2730,"damage":23,"speed":68,"tint":Color("ff7b4b"),"title":"Emberwing"}
}
