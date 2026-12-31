extends Node2D
const Scenery = preload("res://dungeon/scenery.gd")
const Icon = preload("res://ui/icons.gd")
const Goods = preload("res://ui/item_icons.gd")
const FontFace = preload("res://assets/heading.ttf")
var scenery=Scenery.new()
var sprites
var run
var camera := Vector2.ZERO
var trauma := 0.0
var dust := []
var floating := []
var fading := []
var time := 0.0
var focus := Vector2.ZERO

func enter(session):
	run=session
	time=0
	dust.clear()
	floating.clear()
	fading.clear()
	trauma=0
	scenery.setup(run.map,run.level,run.run_seed)
	camera=run.battle.player.pos
	scale=Vector2(1.5,1.5)
	advance(0.0)

func reaction(e:Dictionary):
	if e.type=="heal":
		reaction({"type":"drink","pos":e.pos,"msg":"+%d HP"%ceili(e.amount)})
		return
	var point:Vector2=e.pos
	var col:=Color("fce48e")
	var amount:=7
	match e.type:
		"death":
			fading.append({"actor":e.actor,"life":0.6})
			col=e.actor.tint
			amount=24 if e.boss else 10
			if e.boss:trauma=4
		"hit":
			col=Color("ff596c") if e.hero else Color("fff4d8")
			if e.hero: trauma=3.6
			floating.append({"pos":point+Vector2(randf_range(-8,8),-46 if not e.hero else -23),"life":0.59,"text":str(ceili(e.amount)),"color":col})
		"pickup","drink":
			col=Color("72ffbf") if e.type=="drink" else Color("ffcd5c")
			floating.append({"pos":point-Vector2(0,15),"life":1.05,"text":e.msg,"color":col})
		"dodge": col=Color("acdcff")
		"special":
			trauma=2
			col=run.battle.player.tint
			amount=18
		"alert":
			amount=0
			floating.append({"pos":point-Vector2(0,46),"life":0.55,"text":"!","color":col})
		"parry":
			amount=22
			floating.append({"pos":point-Vector2(0,34),"life":0.63,"text":"PARRY!","color":col})
		"gate","chest": amount=16
		_:return
	for i in amount:
		dust.append({"pos":point,"v":Vector2.from_angle(randf()*TAU)*randf_range(25,110),"life":randf_range(0.18,0.53),"color":col})

func advance(dt:float):
	time+=dt
	for items in [dust,floating,fading]:
		for i in range(items.size()-1,-1,-1):
			var d:Dictionary=items[i]
			d.life-=dt
			if d.life<=0: items.remove_at(i)
			elif d.has("v"):
				d.pos+=d.v*dt
				d.v.y+=132*dt
			elif d.has("text"):
				d.pos.y-=29*dt
	var player:Dictionary=run.battle.player
	var target:Vector2=player.pos
	if run.battle.in_boss:
		target.x=lerpf(target.x,run.map.boss_room.get_center().x,0.46)
		target.y=lerpf(target.y,run.map.boss_room.get_center().y,0.20)
	camera=camera.lerp(target,1-exp(-dt*14))
	trauma=maxf(0,trauma-17*dt)
	var shake:=Vector2.from_angle(randf()*TAU)*trauma if run.profile.prefs.shake else Vector2.ZERO
	focus=(camera-Vector2(320,180)+shake).round()
	position=-focus*scale
	queue_redraw()

func _draw():
	if not run: return
	var view:=Rect2(focus,Vector2(640,360))
	var area:=view.grow(65)
	var sim=run.battle
	scenery.paint(self,view,time)
	if sim.boss.hp<=0 and area.has_point(run.portal_pos()): _portal(run.portal_pos())
	if run.escaping:
		for rift in run.rifts:
			if area.has_point(rift.pos): _rift(rift)
	if run.level==1 and not run.boss_only and area.has_point(run.secret_door):
		var pixel:Vector2=run.secret_door-Vector2(8,11)
		var sparkle:=Color.from_hsv(fposmod(time*0.27,1.0),0.62,1.0)
		draw_circle(pixel,4+sin(time*4),Color(sparkle,0.22))
		draw_rect(Rect2(pixel-Vector2.ONE,Vector2(3,3)),sparkle)
		if sin(time*3.1)>0.82:
			draw_line(pixel-Vector2(4,0),pixel+Vector2(4,0),sparkle)
			draw_line(pixel-Vector2(0,4),pixel+Vector2(0,4),sparkle)
	# Sparse drifting pollen, spores or embers. Stable positions in world space.
	var color:Color=[Color("ffe07e"),Color("87f8ff"),Color("ff9b56"),Color("88f4ee"),Color("ffd3ff")][run.level-1]
	for i in 25:
		var u:=time*(1.0+0.04*(i%5))+i*13.0
		var point:=Vector2(fposmod(i*133.0+sin(u)*5-focus.x,660)-10,fposmod(i*81.0-u*9-focus.y,390)-15)
		draw_rect(Rect2((point+focus).round(),Vector2.ONE*(1+i%2)),Color(color,0.43*absf(sin(u))))
	if run.room==0 and not run.escaping:
		_entry_arrows()
	if sim.in_boss:
		_threshold()
	for chest in run.chests:
		if area.has_point(chest.pos): Icon.chest(self,chest.pos,chest.open,time-chest.at,chest.get("special",false))
	for item in run.drops:
		if not area.has_point(item.pos):continue
		var p:Vector2=item.pos
		draw_circle(p,7,Color(0,0,0,0.4))
		p.y+=-6+2*sin(time*5+p.x)-9*maxf(0,1-(time-item.at)*4)
		if item.kind in ["door_key","key"]:
			var tint:Color=Icon.GATES[item.get("gate",2)]
			draw_circle(p,18,Color(tint,0.27))
			Icon.icon(self,"key",p,1.6,tint)
		elif item.kind=="coin": Icon.icon(self,item.kind,p)
		else:
			if item.kind in ["weapon","armor"] and item.count==3:
				draw_circle(p,17,Color("fac86555"))
			Goods.draw(self,p,run.hero,item.kind,item.count if item.kind in ["weapon","armor"] else 0,21.0)
	sprites.ground(self,sim,time)
	var visible_actors:=[]
	for actor in sim.enemies:
		if area.has_point(actor.pos): visible_actors.append(actor)
	visible_actors.sort_custom(func(a,b):return a.pos.y<b.pos.y)
	if sim.player.hp>0:
		var worn:Dictionary=run.profile.heroes[run.hero].worn
		var appearance:Dictionary=sim.player.duplicate()
		appearance.plate=worn.armor
		appearance.metal=worn.weapon
		visible_actors.append(appearance)
	for d in fading: sprites.death(self,d.actor,time,1-d.life/0.6)
	for actor in visible_actors:
		sprites.actor(self,actor,time)
	sprites.air(self,sim,time)
	# Keep powers in the foreground. Angle a short leader away from the
	# player's head if their silhouette would cover the threat marker.
	for actor in visible_actors:
		if actor.hero or actor.boss:continue
		var point:Vector2=actor.pos.round()-Vector2(0,sprites.bar_offset(actor)+3)
		if actor.halo!="":
			var ring:Vector2=point+Vector2(0,13+roundf(sin(time*3.6)))
			var towards:Vector2=sim.player.pos-ring
			if absf(towards.y)<22 and absf(towards.x)<30:
				var offset:=Vector2(-28 if towards.x>=0 else 28,-5)
				draw_line(actor.pos+Vector2(0,-9),ring+offset,Color("22152c"),2)
				ring+=offset
				point+=offset
			sprites.halos(self,ring,actor.halos,time)
		elif point.distance_to(sim.player.pos)<18:continue
		var p:=point-Vector2(12,0)
		draw_rect(Rect2(p,Vector2(24,4)),Color("130f22"))
		draw_rect(Rect2(p+Vector2.ONE,Vector2(ceilf(22*actor.hp/actor.max_hp),2)),Color("ff7964"))
	for d in dust:
		draw_rect(Rect2(d.pos.round(),Vector2.ONE*(2 if d.life<0.24 else 3)),d.color)
	for d in floating:
		var p:Vector2=d.pos.round()-Vector2(90,0)
		var col:Color=d.color
		col.a=minf(1,d.life*5)
		draw_string_outline(FontFace,p,d.text,HORIZONTAL_ALIGNMENT_CENTER,180,15,4,Color(Color("130e27"),col.a))
		draw_string(FontFace,p,d.text,HORIZONTAL_ALIGNMENT_CENTER,180,15,col)

func _portal(p:Vector2):
	var glow:=Color("59ffdd") if run.has_key else Color("9583a8")
	if run.escaping and run.has_key:
		glow=Color("ffe47d")
		for i in 3:
			draw_circle(p,44-i*6+sin(time*4)*2,Color(glow,0.13))
		for i in 16:
			var progress:=fposmod(time*0.52+i*0.183,1.0)
			var spark:=p+Vector2(cos(i*7)*22,-progress*60)
			draw_rect(Rect2(spark.round(),Vector2(2,3)),Color(glow,1.0-progress))
	draw_circle(p,24,Color("111022"))
	for i in 12:
		var a:=i*TAU/12.0
		draw_set_transform(p+Vector2.from_angle(a)*22,a)
		draw_rect(Rect2(-4,-5,8,10),Color("555478"))
		draw_rect(Rect2(-4,-5,2,10),glow)
	draw_set_transform(Vector2.ZERO)
	if run.has_key:
		for i in 4:
			var t:=time*2.0+i*PI/2
			draw_arc(p,16-i*3,t,t+4,24,glow,2)
			draw_rect(Rect2(p+Vector2.from_angle(t)*26,Vector2(2,2)),Color.WHITE)
	else: Icon.icon(self,"lock",p,1.4)

func _rift(rift:Dictionary):
	var p:Vector2=rift.pos
	var progress:float=1.0-rift.remaining/rift.duration
	var radius:float=16.0+progress*4
	var edge:=Color("ff5594")
	draw_circle(p,radius+5,Color(edge,0.17))
	draw_circle(p,radius,Color("211538"))
	draw_arc(p,radius,-PI/2,TAU*progress-PI/2,28,edge,2.5)
	for i in 4:
		var a:=i*PI/2+time*3
		var point:=p+Vector2.from_angle(a)*(radius+3)
		draw_rect(Rect2(point.round()-Vector2.ONE,Vector2(3,3)),Color("ffcee7"))
		draw_arc(p,5+progress*8,a,a+1.1,10,Color("a365ff"),2)
	draw_rect(Rect2(p+Vector2(-1,-7),Vector2(3,8)),Color.WHITE)
	draw_rect(Rect2(p+Vector2(-1,3),Vector2(3,3)),Color.WHITE)


# Pull door guides inward so the HUD never conceals the first path.
func _entry_arrows():
	var room:Rect2=run.map.rooms[0]
	for edge in run.map.links:
		if edge.x!=0 and edge.y!=0:continue
		var other:int=edge.x if edge.y==0 else edge.y
		var delta:Vector2=run.map.rooms[other].get_center()-room.get_center()
		var dir:=Vector2(signf(delta.x),0) if absf(delta.x)>absf(delta.y) else Vector2(0,signf(delta.y))
		var at:Vector2=room.get_center()+dir*(room.size*0.5-Vector2(19,32))
		var side:=dir.orthogonal()
		for i in 2:
			var head:Vector2=at+dir*(4*sin(time*4)-i*8)
			var arrow:=PackedVector2Array([head-dir*5+side*7,head,head-dir*5-side*7])
			draw_polyline(arrow,Color("1d1936"),5)
			draw_polyline(arrow,Color("ffdc82"),2)

func _threshold():
	var arena:Rect2=run.map.boss_room
	var last:int=run.map.rooms.size()-1
	for edge in run.map.links:
		if edge.x!=last and edge.y!=last:continue
		var delta:Vector2=run.map.rooms[edge.y if edge.x==last else edge.x].get_center()-arena.get_center()
		var dir:=Vector2(signf(delta.x),0) if absf(delta.x)>absf(delta.y) else Vector2(0,signf(delta.y))
		var at:=arena.get_center()+dir*arena.size*0.5+dir.orthogonal().abs()*16
		for i in range(-5,6):
			var point:=at+dir.orthogonal()*i*8
			draw_rect(Rect2(point-Vector2.ONE*1.5,Vector2(3,3)),Color("ffdd88"))
