extends RefCounted

const HEROES := ["knight","archer","mage","berserker","druid","tempest"]
const CREATURES := ["slime","pea","boar","beetle","fairy","golem","imp","cultist","skeleton"]
const BOSSES := ["frog","mushroom","dragon"]
const TOOLS := ["sword","bow","staff","axe","wand","spear"]
const ROWS := HEROES + CREATURES + BOSSES + TOOLS
const FRAMES := 8
const SHEET := Vector2i(768,840)

static func pivot(kind:String) -> Vector2i:
	if BOSSES.has(kind):
		return Vector2i(48,45)
	if TOOLS.has(kind):
		return Vector2i(14,20)
	return Vector2i(20,22)

static func region(kind:String,frame:int) -> Rect2i:
	if BOSSES.has(kind):
		return Rect2i(96*frame,600+BOSSES.find(kind)*80,96,80)
	if TOOLS.has(kind):
		return Rect2i(320+TOOLS.find(kind)*48,0,48,40)
	return Rect2i(frame*40,ROWS.find(kind)*40,40,40)

