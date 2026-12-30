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


# Inventory art lives in a companion sheet. The top strip holds the new
# hand poses. Existing hand poses stay in cast.png for atlas compatibility.
const FORMS := 13
const ITEM := 32
const ICON_Y := 40*12
const GOODS := Vector2i((FORMS-METALS)*48, ICON_Y+ITEM*(12*2+1))
const SUPPLIES := ["potion","whetstone","rivet"]

static func hand(hero:String,form:int) -> Rect2i:
	return Rect2i((form-METALS)*48,HEROES.find(hero)*40,48,40)

static func item(hero:String,slot:String,form:int) -> Rect2i:
	var row := HEROES.find(hero)
	if slot=="armor": row+=HEROES.size()
	if slot in SUPPLIES:
		row=HEROES.size()*2
		form=SUPPLIES.find(slot)
	return Rect2i(form*ITEM,ICON_Y+row*ITEM,ITEM,ITEM)
