extends RefCounted
## A small shared pixel alphabet for the wallet, inventory and floor pickups.
const GATES = [Color("ff9665"),Color("6fffba"),Color("ffda55")]
const INK = Color("170f27")
const GOLD = Color("ffc252")
const SHINE = Color("fff6ad")
const EDGE = Color("bb542a")
const ICE = Color("9ec6e3")
const BLUE = Color("5773a4")
const PEARL = Color("e1faf6")
const RED = Color("ee3954")

static func box(c:CanvasItem,x,y,w,h,col):
	c.draw_rect(Rect2(x,y,w,h),col)

static func icon(c:CanvasItem,id:String,pos:Vector2,s:float=1.0,tint:Color=GOLD):
	c.draw_set_transform(pos.round(),0,Vector2.ONE*s)
	match id:
		"coin":
			for i in 4:
				var col:Color=[INK,EDGE,GOLD,SHINE][i]
				var w:int=[6,5,5,3][i]
				var y:int=[0,0,-1,-1][i]
				box(c,-w+2,-w-1+y,w*2-4,w*2+2,col)
				box(c,-w,-w+1+y,w*2,w*2-2,col)
			box(c,-1,-4,2,6,Color("ed9728"))
		"key":
			box(c,-6,-8,12,9,INK)
			box(c,-2,0,6,9,INK)
			box(c,-5,-7,10,7,tint.darkened(0.45))
			box(c,-4,-7,8,6,tint)
			box(c,-2,-6,4,4,INK)
			box(c,-1,0,2,8,tint)
			box(c,1,3,2,2,tint)
			box(c,1,6,2,2,SHINE)
			box(c,-4,-7,5,1,SHINE)
		"potion","heart":
			if id=="heart":
				for d in [-1,1]:
					box(c,d*3-3,-5,6,7,RED)
					box(c,d*3-2,-6,4,2,RED)
				for i in 5: box(c,i-5,2+i,10-2*i,1,RED)
				box(c,-4,-4,2,2,SHINE)
			else:
				box(c,-4,-8,8,7,INK)
				box(c,-6,-3,12,10,INK)
				box(c,-4,6,8,2,INK)
				box(c,-2,-7,4,3,EDGE)
				box(c,-3,-5,6,2,PEARL)
				box(c,-5,-2,10,7,ICE)
				box(c,-4,0,8,6,RED)
				box(c,-3,5,6,2,Color("af224e"))
				box(c,-3,-1,2,3,Color.WHITE)
		"weapon","whetstone":
			c.draw_set_transform(pos.round(),0.78,Vector2.ONE*s)
			box(c,-3,-8,6,11,INK)
			box(c,-2,-7,4,10,ICE)
			box(c,-2,-6,2,8,PEARL)
			box(c,-1,-9,2,3,PEARL)
			box(c,-5,2,10,3,EDGE)
			box(c,-5,2,10,2,GOLD)
			box(c,-1,4,2,4,EDGE)
			box(c,-2,8,4,2,GOLD)
		"armor","rivet":
			for i in 6: box(c,-6+i,i,12-i*2,2,ICE if i<4 else BLUE)
			box(c,-6,-6,12,7,ICE)
			box(c,-4,-4,8,6,BLUE)
			box(c,-1,-5,2,9,PEARL)
			box(c,-4,-2,8,2,PEARL)
		"lock":
			box(c,-4,-7,8,8,PEARL)
			box(c,-2,-5,4,6,INK)
			box(c,-6,-2,12,9,EDGE)
			box(c,-6,-2,12,7,tint)
			box(c,-1,0,2,4,INK)
		"crown":
			box(c,-7,-2,14,6,GOLD)
			for i in [-7,-1,5]: box(c,i,-5,2,5,SHINE)
			box(c,-6,4,12,2,EDGE)
			box(c,-1,0,2,2,RED)
	if id in ["whetstone","rivet"]:
		c.draw_set_transform(pos.round(),0,Vector2.ONE*s)
		box(c,2,-8,9,3,Color("62ffaf"))
		box(c,5,-11,3,9,Color("62ffaf"))
	c.draw_set_transform(Vector2.ZERO)

static func chest(c:CanvasItem,p:Vector2,opened:bool,age:float,special:=false,size:=1.0):
	c.draw_set_transform(p.round(),0,Vector2.ONE*size)
	if special and not opened:
		c.draw_circle(Vector2.ZERO,22+sin(age*4)*2,Color("e5aeff44"))
		for i in 5:
			var phase:=age*2+i*TAU/5
			box(c,18*cos(phase),15*sin(phase)-6,2,3,SHINE)
	box(c,-14,7,28,5,Color(0,0,0,0.5))
	box(c,-12,-3,24,14,INK)
	box(c,-11,-2,22,11,Color("814331"))
	box(c,-10,1,20,5,Color("8348c6") if special else Color("bc5d30"))
	for x in [-10,7]: box(c,x,0,3,9,GOLD)
	var lift:=roundi(lerpf(0,-6,minf(age*6,1.0))) if opened else 0
	box(c,-12,lift-8,24,10,INK)
	box(c,-10,lift-11,20,5,INK)
	box(c,-11,lift-7,22,6,EDGE)
	box(c,-10,lift-9,20,4,Color("eab0ff") if special else Color("e78637"))
	for x in [-10,7]: box(c,x,lift-9,3,9,GOLD)
	box(c,-11,lift-2,22,2,GOLD)
	box(c,-9,lift-9,18,1,SHINE)
	if not opened:
		box(c,-4,-3,8,8,EDGE)
		box(c,-3,-3,6,7,SHINE)
		box(c,-1,-1,2,4,INK)
		var y:float=roundf(-16+sin(age*4)*2)
		box(c,-1,y-3,2,7,SHINE)
		box(c,-3,y,6,1,SHINE)
	else:
		box(c,-11,-4,22,5,INK)
	c.draw_set_transform(Vector2.ZERO)
