extends RefCounted
## Form IDs persist in the save. The first two slots inherit the old armor
## pieces and their upgrades. The third slot is the full-clear treasure.

const NAMES = {
	"knight": ["Rimeplate", "Rose Knight", "Sun King",
		"Windmill Mail", "Comet Guard", "Forge Plate", "Coral Rampart",
		"Briar Guard", "Bell Tower", "Ruby Crest", "Lunar Sentry", "Black Rook",
		"Lily Bastion", "Sunforge", "Kite Crest", "Petal Plate", "Twilight Helm"],
	"archer": ["Frost Fletch", "Robin Red", "Wildfire Hood",
		"Kestrel Wing", "Stargazer", "Firefinch", "Otter Coat",
		"Ivy Hood", "Copper Quail", "Quartz Cap", "Owl Feather", "Raven Hide",
		"Leaf Hood", "Ember Cloak", "Eagle Eye", "Plum Cap", "Night Heron"],
	"mage": ["Iceweave", "Silk Scroll", "Astral Veil",
		"Zephyr Rune", "Nova Robe", "Cinder Pages", "Ocean Ink",
		"Mossy Grimoire", "Brass Sigil", "Ruby Glyph", "Moon Script", "Abyss Robe",
		"Sprout Scroll", "Phoenix Robe", "Winged Rune", "Blossom Robe", "Dusk Codex"],
	"berserker": ["Ice Bear", "Boar Hide", "Bearskin",
		"Howling Gale", "Zodiac Hide", "Volcano Vest", "Shark Skin",
		"Wildwood", "Iron Ox", "Crystal Fang", "Lunar Wolf", "Night Panther",
		"Fern Hide", "Wildfire Pelt", "Gryphon Mane", "Cherry Bear", "Star Beast"],
	"druid": ["Winter Fern", "Rose Garden", "Elderbloom",
		"Mallow Fluff", "Aster Bloom", "Fire Petal", "Lotus Pad",
		"Oak Bark", "Bell Blossom", "Glass Orchid", "Moon Moss", "Nightshade",
		"Lily Pad", "Flame Bud", "Sunbird", "Plum Blossom", "Twilight Vine"],
	"tempest": ["Hail Guard", "Rose Tempest", "Cloud Atlas",
		"Trade Winds", "Meteor Shower", "Heat Wave", "Blue Cyclone",
		"Green Gale", "Copper Vane", "Glass Sky", "Moon Nimbus", "Dark Horizon",
		"Reed Guard", "Solar Storm", "West Wind", "Petal Gale", "Afterglow"],
	"rogue": ["Ice Mask", "Crimson Cowl", "Foxfire",
		"Silent Step", "Star Thief", "Soot Cape", "Mist Cloak",
		"Ivy Mask", "Lucky Penny", "Gem Thief", "Silver Foot", "Shadowcat",
		"Green Hood", "Torch Thief", "Golden Owl", "Blossom Veil", "Dusk Mask"],
	"bard": ["Ice Chimes", "Rose Ballad", "Brass Choir",
		"Whistling Silk", "Star Serenade", "Flame Waltz", "Siren Song",
		"Reed Jacket", "Bell Chorus", "Glass Melody", "Moon Sonata", "Dark Aria",
		"Flute Reed", "Hearth Song", "Skylark", "Petal Chorus", "Dusk Serenade"],
	"paladin": ["Frost Chapel", "Rose Chapel", "Saint's Guard",
		"Breeze Chapel", "Astral Arch", "Holy Flame", "Holy Water",
		"Green Abbey", "Bronze Altar", "Glass Halo", "Moon Shrine", "Night Watch",
		"Clover Crest", "Flame Abbey", "Angel Guard", "Spring Altar", "Dusk Abbey"],
	"frost": ["Ice Floe", "Pink Glacier", "Snowglobe Coat",
		"Snowdrift", "Polar Lights", "Warm Mittens", "Iceberg",
		"Pine Needles", "Copper Sled", "Crystal Wrap", "Silver Snow", "Polar Night",
		"Winter Mint", "Steam Coat", "Golden Swan", "Cherry Snow", "Dusk Glacier"],
	"alchemist": ["Cold Flask", "Cherry Soda", "Midas Apron",
		"Mint Froth", "Violet Vapor", "Pepper Apron", "Bubble Suit",
		"Herbal Vest", "Copper Kettle", "Glass Vial", "Moon Tonic", "Ink Spill",
		"Pond Scum", "Molten Flask", "Amber Elixir", "Petal Broth", "Eclipse Ink"],
	"reaper": ["Ice Tomb", "Grave Rose", "Ghost Silk",
		"Hollow Wind", "Soul Stars", "Funeral Pyre", "Ghost Ship",
		"Grave Moss", "Last Toll", "Quartz Skull", "Bone Shroud", "Lost Soul",
		"Green Shade", "Phoenix Ash", "Gold Raven", "Petal Dust", "Eclipse Cowl"]
}

const RELICS = {
	"knight":{"max_hp":14, "parry_time":0.05},
	"archer":{"speed_bonus":9, "dodge":0.11},
	"mage":{"regen":0.6, "stamina_regen":12},
	"berserker":{"max_hp":16, "damage":2},
	"druid":{"max_hp":12, "regen":0.6},
	"tempest":{"speed_bonus":9, "stamina_regen":15},
	"rogue":{"parry_time":0.06, "dodge":0.12},
	"bard":{"stamina_regen":15, "dodge":0.12},
	"paladin":{"regen":0.55, "parry_time":0.06},
	"frost":{"speed_bonus":8, "regen":0.55},
	"alchemist":{"damage":2, "stamina_regen":16},
	"reaper":{"damage":2, "parry_time":0.06}
}

# Common armor enchantments. Base defense and tempering are in economy.gd.
const BUFFS = [
	{}, {"stamina_regen":8}, {"max_hp":7, "stamina_regen":6}, {},
	{"speed_bonus":6}, {"dodge":0.08}, {"damage":2}, {"parry_time":0.04},
	{"regen":0.4}, {"max_hp":12}, {"speed_bonus":6, "damage":1},
	{"dodge":0.08, "stamina_regen":6}, {"parry_time":0.04, "max_hp":6},
	{"regen":0.25, "stamina_regen":4}, {"damage":2, "max_hp":5},
	{"speed_bonus":4, "stamina_regen":4}, {"regen":0.25, "max_hp":4},
	{"parry_time":0.03, "dodge":0.07}
]

const UNITS = {
	"max_hp":"+%s max HP", "damage":"+%s attack", "speed_bonus":"+%s speed",
	"regen":"+%s HP/s", "stamina_regen":"+%s stamina/s",
	"dodge":"-%ss dodge cooldown", "parry_time":"+%ss parry window"
}

static func bonuses(hero:String, form:int) -> Dictionary:
	return RELICS[hero] if form==3 else BUFFS[form]

static func describe(hero:String, form:int) -> String:
	var effects:=PackedStringArray()
	var stats:=bonuses(hero,form)
	for key in stats:
		effects.append(UNITS[key] % str(stats[key]))
	return "  /  ".join(effects)
