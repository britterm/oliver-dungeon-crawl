extends Node2D
const Icon = preload("res://ui/icons.gd")
const Title = preload("res://assets/heading.ttf")
const Body = preload("res://assets/body.ttf")
const Cover = preload("res://assets/cover.png")
const Eco = preload("res://core/economy.gd")
const Data = preload("res://combat/roster.gd")
const Floors = preload("res://dungeon/settings.gd").FLOORS
const SCREEN = Rect2(0,0,960,540)
const INK = Color("100f26")
const NIGHT = Color("181933")
const SLATE = Color("292c50")
const RIM = Color("575884")
const LIGHT = Color("fff1c7")
const TEXT = Color("f3f1ff")
const GOLD = Color("ffcb5c")
const MINT = Color("78f2cc")
const FAINT = Color("b6bcdf")
const ROSE = Color("ff7882")
var game
var zones := []
var keyboard := false
var selected := ""
var body := FontVariation.new()
var t := 0.0
var p
var hero:String
var run

func _ready():
	body.base_font=Body
	body.variation_opentype={"weight":715}
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func reset():
	selected=""
	zones.clear()
	queue_redraw()

func mouse_nav():
	keyboard=false

func click(pt:Vector2):
	for z in zones:
		if z.r.has_point(pt):
			game.action(z.id)
			return

func accept():
	if zones.is_empty():return
	keyboard=true
	for z in zones:
		if z.id==selected:
			game.action(selected)
			return
	game.action(zones[0].id)

func navigate(key,shift):
	if zones.is_empty():return
	keyboard=true
	var idx:=0
	for i in zones.size():
		if zones[i].id==selected:idx=i
	if key==KEY_TAB:
		selected=zones[posmod(idx+(-1 if shift else 1),zones.size())].id
		return
	var dir:Vector2={KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}[key]
	var best:=INF
	var id:String=zones[idx].id
	for z in zones:
		var delta:Vector2=z.r.get_center()-zones[idx].r.get_center()
		if delta.dot(dir)<3: continue
		var score:=delta.length()+absf(delta.cross(dir))*2
		if score<best:
			best=score
			id=z.id
	selected=id

func box(x,y,w,h,col):
	draw_rect(Rect2(x,y,w,h),col)

func slab(r:Rect2,col:Color,cut:=4):
	box(r.position.x+cut,r.position.y,r.size.x-2*cut,r.size.y,col)
	box(r.position.x,r.position.y+cut,cut,r.size.y-cut*2,col)
	box(r.end.x-cut,r.position.y+cut,cut,r.size.y-cut*2,col)

func panel(x,y,w,h,col:=NIGHT,rim:=RIM):
	var r:=Rect2(x,y,w,h)
	slab(Rect2(x-2,y-2,w+4,h+7),INK,7)
	slab(r,rim,5)
	slab(r.grow(-2),col,4)
	box(x+8,y+2,w-16,2,Color(1,1,1,0.045))

func txt(value,x,y,size:=16,col:=TEXT,center:=false,display:=false,outline:=0):
	var f:Font=Title if display else body
	var s:=str(value)
	var pos:=Vector2(x,y+(f.get_ascent(size)-f.get_descent(size))*0.5)
	if center:pos.x-=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*0.5
	pos=pos.round()
	if outline>0:draw_string_outline(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,outline,INK)
	draw_string(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func label(value,x,y,size:=24,col:=LIGHT,center:=true):
	txt(value,x,y,size,col,center,true)

func lit(id:String,r:Rect2,enabled:=true)->bool:
	if not enabled:return false
	if selected=="":selected=id
	zones.append({"id":id,"r":r})
	return selected==id if keyboard else r.has_point(get_local_mouse_position())

func button(id:String,text:String,x,y,w,h:=39,primary:=false,active:=true):
	var r:=Rect2(x,y,w,h)
	var hot:=lit(id,r,active)
	var bg:=Color("ffbc49") if primary else SLATE
	var rim:=Color("fff098") if primary else Color("6c709e")
	var fg:=Color("341630") if primary else LIGHT
	if not active:
		bg=Color("22243f")
		rim=Color("3a3e60")
		fg=Color("888caf")
	elif hot:
		bg=Color("ffdf72") if primary else Color("3d4170")
		rim=Color("fff5c6") if primary else GOLD
		y-=1
	slab(Rect2(x-2,y-2,w+4,h+6),INK)
	slab(Rect2(x,y,w,h+2),Color("a94d32") if primary and active else Color("11142f"))
	slab(Rect2(x,y,w,h-1),rim)
	slab(Rect2(x+2,y+2,w-4,h-5),bg,3)
	box(x+6,y+2,w-12,2,Color(1,1,1,0.18))
	var font_size:=30 if h>44 else (24 if h>=36 else 21)
	label(text,x+w*0.5,y+h*0.5-1,font_size,fg)
	if hot and w>170:
		diamond(x+14,y+h*0.5-1,4,fg)
		diamond(x+w-14,y+h*0.5-1,4,fg)

func diamond(x,y,d,col):
	# A fading footstep can shrink below a pixel. At screen coordinates
	# its area can round down to zero during polygon triangulation.
	if d<0.5: return
	draw_colored_polygon(PackedVector2Array([Vector2(x,y-d),Vector2(x+d,y),Vector2(x,y+d),Vector2(x-d,y)]),col)

func wallet(x:=787,y:=18):
	panel(x,y,153,35,Color("141531"),Color("555579"))
	Icon.icon(self,"coin",Vector2(x+21,y+17),1.45)
	label(p.coins,x+36,y+17,23,GOLD,false)
	box(x+85,y+7,2,21,RIM)
	Icon.icon(self,"key",Vector2(x+102,y+17),1.28)
	label(p.keys,x+118,y+17,23,LIGHT,false)

func bar(x,y,w,h,frac:float,col:Color):
	box(x-2,y-2,w+4,h+4,INK)
	box(x,y,w,h,Color("424260"))
	var size:=roundf(w*clampf(frac,0,1))
	box(x,y,size,h,col)
	box(x,y,size,2,col.lightened(0.35))
	box(x,y+h-2,size,2,col.darkened(0.27))

func header(title:String):
	label(title,480,51,48)
	for side in [-1,1]:
		diamond(480+side*205,51,5,GOLD)
		box(480+side*239-27,50,54,2,Color("b98550"))
	wallet()

func backdrop():
	draw_texture_rect(Cover,SCREEN,false)
	if game.screen!="title":box(0,0,960,540,Color("0a0c21ce"))
	for i in 55:
		var k:=i*12.87
		var x:=fposmod(i*89.0+sin(t*0.7+k)*15,960)
		var y:=fposmod(550-i*67-t*(4+i%11),550)
		var col:=Color("ffe883")
		col.a=0.65*pow(sin(t*1.2+k),2)
		box(x,y,2,2,col)
		if i%4==0 and col.a>0.52:
			box(x-2,y,6,1,col)
			box(x,y-2,1,6,col)

func elapsed(seconds:float)->String:
	return "%d:%02d"%[int(seconds/60.0),int(seconds)%60]

func quantity(count:int,word:String) -> String:
	return "%d %s%s"%[count,word,"" if count==1 else "s"]
