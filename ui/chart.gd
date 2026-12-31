extends "res://ui/menus.gd"
## The two maps share the actual carved floor, including winding passages
## and pillars. Redraw the static layer only when entering a new room.
const Settings = preload("res://dungeon/settings.gd")
const GRID = preload("res://dungeon/route.gd").SIZE * Settings.STRIDE
var chart:ImageTexture
var chart_id:int
var known_rooms:int

func _floor_chart():
	if chart and chart_id==run.map.get_instance_id() and known_rooms==run.visits.size(): return
	var pixels:=Image.create_empty(GRID.x,GRID.y,false,Image.FORMAT_RGBA8)
	pixels.fill(Color("11122a"))
	for cell in run.map.tiles:
		var id:int=run.map.tiles[cell]
		var col:=Color("464970")
		if id<0: col=Color("877893")
		elif id==run.map.rooms.size()-1: col=Color("753954")
		elif id in run.visits: col=Color("317783")
		var edge:bool=not run.map.tiles.has(cell+Vector2i.UP)
		pixels.set_pixelv(cell,col.lightened(0.28) if edge else col)
	chart=ImageTexture.create_from_image(pixels)
	chart_id=run.map.get_instance_id()
	known_rooms=run.visits.size()

func _chart(origin:Vector2,units:float,full:bool):
	_floor_chart()
	var factor:=units/Settings.TILE
	draw_texture_rect(chart,Rect2(origin,Vector2(GRID)*units),false)
	if full:
		for mob in run.battle.enemies:
			if mob.boss: continue
			var m:Vector2=(origin+mob.pos*factor).round()
			box(m.x-2,m.y-2,5,5,INK)
			box(m.x-1,m.y-1,3,3,ROSE)
		for chest in run.chests:
			var cell:Vector2i=run.map.cell_at(chest.pos)
			var special:bool=chest.get("special",false)
			if chest.open or not (special or run.map.tiles.get(cell,-1) in run.visits): continue
			var v:Vector2=origin+chest.pos*factor
			if special:
				var shift:Vector2=run.map.doors.back().pos.direction_to(chest.pos)*12
				Icon.icon(self,"weapon",v+shift,1.05)
			else: Icon.chest(self,v,false,0.0,false,0.51)
	if run.battle.boss.hp>0:
		var boss:Vector2=origin+run.map.boss_room.get_center()*factor
		if full: Icon.icon(self,"crown",boss,1.38)
		else: diamond(boss.x,boss.y,4,GOLD)
	else:
		var gate:Vector2=origin+run.portal_pos()*factor
		draw_arc(gate,(11 if full else 5)+sin(t*4),0,TAU,24,GOLD,2.5)
		diamond(gate.x,gate.y,6 if full else 3,MINT)
	for door in run.map.doors:
		if door.open: continue
		var point:Vector2=origin+door.pos*factor
		var tint:Color=Icon.GATES[door.id]
		if full: Icon.icon(self,"lock",point,1.07,tint)
		else:
			diamond(point.x,point.y,4,INK)
			diamond(point.x,point.y,3,tint)
	for item in run.drops:
		if item.kind not in ["door_key","key"]: continue
		var point:Vector2=origin+item.pos*factor
		Icon.icon(self,"key",point,1.2 if full else 0.67,Icon.GATES[item.get("gate",2)])
	var you:Vector2=origin+run.battle.player.pos*factor
	if full: draw_arc(you,10+sin(t*4),0,TAU,28,Color(MINT,0.8),1.6)
	diamond(you.x,you.y,8 if full else 5,INK)
	diamond(you.x,you.y,6 if full else 3,Color.WHITE)

func map_page():
	panel(33,24,894,491)
	label("%d   /   %s"%[run.level,Floors[run.level-1].name],321,68,37)
	txt("Seed  %d"%run.run_seed,750,66,16,FAINT,true)
	panel(57,98,534,366,INK)
	_chart(Vector2(64,105),4.0,true)
	label(run.objective(),752,118,26,GOLD)
	for gate in run.map.doors:
		var y:int=166+gate.id*33
		var ready:bool=run.gate_keys.has(gate.id)
		var col:Color=Icon.GATES[gate.id]
		Icon.icon(self,"key" if ready else "lock",Vector2(630,y),1.14,col)
		txt(run.LOCKS[gate.id]+" gate",652,y,16,col)
		txt("Open" if gate.open else ("Key held" if ready else "Locked"),833,y,15,MINT if gate.open or ready else FAINT,true)
	box(617,260,269,2,RIM)
	diamond(631,286,6,Color.WHITE)
	txt("You",652,286,15)
	if run.battle.boss.hp>0:
		Icon.icon(self,"crown",Vector2(781,286),1.25)
		txt("Boss",801,286,15)
	else:
		draw_arc(Vector2(781,286),9,0,TAU,24,GOLD,2.5)
		diamond(781,286,5,MINT)
		txt("Portal",801,286,15)
	box(628,316,7,7,ROSE)
	txt("%d foes left"%run.remaining(),652,319,15)
	Icon.chest(self,Vector2(781,319),false,0.0,false,0.72)
	txt("Chest",801,319,15)
	if run.escaping:
		txt("The swarm is coming!",752,368,16,ROSE,true)
		txt("Use F at the starting portal.",752,393,16,LIGHT,true)
	elif run.reward_spawned:
		txt("All ordinary foes defeated!",752,368,16,MINT,true)
		txt("Relic chest opened" if run.chests.back().open else "Relic waiting at the boss gate",752,393,16,LIGHT,true)
	elif run.battle.boss.hp<=0:
		txt("Arena cleared!",752,368,16,MINT,true)
		txt("Use F at the portal.",752,393,16,LIGHT,true)
	else:
		txt("Clear all ordinary foes for",752,368,16,FAINT,true)
		txt("a relic at the boss gate.",752,393,16,LIGHT,true)
	txt("%d / %d rooms visited"%[run.visits.size(),run.map.rooms.size()],324,486,15,FAINT,true)
	button("play","Return   [M]",640,437,224,41,true)
