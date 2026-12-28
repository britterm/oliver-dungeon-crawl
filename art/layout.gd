extends RefCounted

const HEROES := ["knight","archer","mage","berserker","druid","tempest",
	"rogue","bard","paladin","frost","alchemist","reaper"]
const CREATURES := ["slime","pea","boar","beetle","fairy","golem","imp","cultist","skeleton",
	"crab","wisp","sentinel","comet","oracle","titan"]
const BOSSES := ["frog","mushroom","dragon","leviathan","eclipse"]
const TOOLS := ["sword","bow","staff","axe","wand","spear",
	"dagger","lute","hammer","scepter","flask","scythe"]
const ROWS := HEROES + CREATURES + BOSSES + TOOLS
const FRAMES := 8
const METALS := 4
const BOSS_Y := 27*40
const SHEET := Vector2i(96*FRAMES,BOSS_Y+80*5)

static func pivot(kind:String) -> Vector2i:
	if BOSSES.has(kind):
		return Vector2i(48,45)
	if TOOLS.has(kind):
		return Vector2i(14,20)
	return Vector2i(20,22)

static func region(kind:String,frame:int) -> Rect2i:
	if BOSSES.has(kind):
		return Rect2i(96*frame,BOSS_Y+BOSSES.find(kind)*80,96,80)
	if TOOLS.has(kind):
		# Weapon variants sit in the corresponding hero's row.
		return Rect2i(40*FRAMES+frame*48,TOOLS.find(kind)*40,48,40)
	return Rect2i(frame*40,ROWS.find(kind)*40,40,40)

