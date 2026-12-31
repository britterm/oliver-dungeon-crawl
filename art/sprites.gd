extends RefCounted
## Canvas renderer. All world coordinates are already in 640x360 camera space.
const A = preload("res://art/layout.gd")
const Cast = preload("res://art/cast.png")
const Goods = preload("res://art/goods.png")
const Elements = preload("res://combat/roster.gd").ELEMENTS
const Ink := Color("#171125")
const Halo := {"red":Color("ff4259"),"green":Color("5bfb80"),"blue":Color("4dafff")}
const Relics = preload("res://combat/relics.gd")
const Metals = Relics.TINTS
# The glint belongs on the working end of the alternate weapons, from
# small throwing stars to the head of the Paladin's long flail.
const TIPS := {
	"knight":[11.,21.,20.],"archer":[4.,14.,10.],"mage":[7.,11.,14.],
	"berserker":[10.,14.,13.],"druid":[13.,12.,8.],"tempest":[21.,20.,22.],
	"rogue":[14.,12.,7.],"bard":[14.,10.,16.],"paladin":[12.,14.,22.],
	"frost":[14.,9.,22.],"alchemist":[5.,7.,8.],"reaper":[12.,18.,22.]
}
const Emblems := {
	"red":["....##","...###","..###.","#.##..",".##...","#..#.."],
	"green":[".##.##.","#######","#######",".#####.","..###..","...#..."],
	"blue":["##.##.",".##.##","..##.##",".##.##","##.##."]
}
const TOP := {
	"slime":13,"pea":15,"boar":14,"beetle":13,"fairy":17,"golem":17,
	"imp":15,"cultist":18,"skeleton":18,"frog":36,"mushroom":38,"dragon":39,
	"crab":15,"wisp":15,"sentinel":17,"comet":16,"oracle":17,"titan":18,
	"leviathan":42,"eclipse":42
}
const SWING_SIDE := {"knight":2.3,"berserker":3.4,"rogue":1.85,"reaper":3.0}

func bar_offset(a:Dictionary) -> float:
	return float(TOP.get(a.kind,20)) + (19 if a.halo != "" else 6)

func _piece(c:CanvasItem,kind:String,frame:int,p:Vector2,mag:Vector2,mod:Color,angle:float=0.0) -> void:
	var separate := frame>=A.METALS and A.TOOLS.has(kind)
	var r := A.hand(A.HEROES[A.TOOLS.find(kind)],frame) if separate else A.region(kind,frame)
	c.draw_set_transform(p.round(),angle,mag)
	c.draw_texture_rect_region(Goods if separate else Cast,Rect2(-A.pivot(kind),r.size),r,mod)
	c.draw_set_transform(Vector2.ZERO)

func _idle(t:float) -> int:
	if fmod(t,3.27) > 3.14:
		return 2
	return floori(t*2.65)%2

func _shadow(c:CanvasItem,p:Vector2,w:float,mag:float=1.0) -> void:
	c.draw_set_transform(p.round(),0,Vector2(1,0.34))
	c.draw_circle(Vector2.ZERO,w*mag,Color(0.04,0.02,0.12,0.52))
	c.draw_circle(Vector2.ZERO,w*mag*0.68,Color(0.04,0.02,0.12,0.4))
	c.draw_set_transform(Vector2.ZERO)

func portrait(c:CanvasItem,hero:String,center:Vector2,scale_factor:float,time:float,metal:int=0,plate:int=0) -> void:
	var p := center+Vector2(-3,3)*scale_factor
	_shadow(c,p+Vector2(0,11)*scale_factor,11,scale_factor)
	_dressed(c,hero,_idle(time),p,Vector2.ONE*scale_factor,Color.WHITE,plate,time)
	_hand(c,hero,p,Vector2.RIGHT,0.0,0,0.0,time,scale_factor,metal)

func _stride(time:float,cadence:float) -> int:
	return [3,0,4,0][floori(time*cadence)%4]

# Walk around the secret chamber without using or mutating the dungeon actor.
func walker(c:CanvasItem,hero:String,p:Vector2,mag:float,time:float,metal:int,plate:int,move:Vector2,facing:Vector2) -> void:
	var side:=1 if facing.x>=0 else -1
	var stepping:=not move.is_zero_approx()
	var frame:=_stride(time,13.5) if stepping else _idle(time)
	var lift:float=[0.,1.,1.,-1.,-1.][frame]
	var sway:=sin(time*13.5*PI/2.)*0.7 if stepping else sin(time*3.7)*0.12
	_shadow(c,p+Vector2(0,11)*mag,11,mag)
	_dressed(c,hero,frame,p,Vector2(side,1)*mag,Color.WHITE,plate,time)
	_hand(c,hero,p+Vector2(0,lift)*mag,Vector2(side,facing.y*0.65+sway),0.0,0,0.0,time,mag,metal)

# Keep the face and weapon colors independent of the worn armor. The
# cape attaches to the shoulders, following the same bob as the baker.
func _dressed(c:CanvasItem,id:String,frame:int,p:Vector2,mag:Vector2,mod:Color,plate:int,t:float) -> void:
	if plate==0:
		_piece(c,id,frame,p,mag,mod)
		return
	var color:Color = Metals[plate]
	var dark := color.darkened(0.53).lerp(Ink,0.23)
	var fold := color.lerp(dark,0.47)
	var light := color.lightened(0.43)
	var trim := Color("ffe176") if plate==3 else color
	var bob:int = [0,1,1,-1,-1,2,0,-1][frame]
	var pin := p.round()+Vector2(0,bob)*mag
	var flutter := roundf(sin(t*5.3))
	c.draw_set_transform(pin,0,mag)
	for i in 4:
		var x := -10-i+int(flutter)
		var y := i*2-1
		var shade := fold if i<2 else dark
		c.draw_rect(Rect2(x-1,y,10,4),Ink)
		c.draw_rect(Rect2(x,y,9,3),shade)
		c.draw_rect(Rect2(x,y,1,2),trim)
		c.draw_rect(Rect2(x+3,y,1,2),dark if i<2 else fold)
	c.draw_rect(Rect2(-13+flutter,7,7,1),trim)
	if plate==3:
		for i in 3:
			var tip := Vector2(-15+i,-6.+i*3.+flutter)
			c.draw_rect(Rect2(tip,Vector2(5-i,3)),Color("bd5729"))
			c.draw_rect(Rect2(tip,Vector2(5-i,2)),trim)
			c.draw_rect(Rect2(tip,Vector2.ONE),Color.WHITE)
		_star(c,Vector2(-16,-4+flutter),2.+sin(t*5.3),Color("fff9be"))
	c.draw_set_transform(Vector2.ZERO)
	_piece(c,id,frame,p,mag,mod)
	# Breastplate, sash, and a gem clasp that matches the large icon.
	c.draw_set_transform(pin,0,mag)
	c.draw_rect(Rect2(-3,2,8,4),dark)
	c.draw_rect(Rect2(-3,2,7,2),fold)
	c.draw_rect(Rect2(-3,2,2,1),light)
	c.draw_rect(Rect2(3,2,2,2),trim)
	c.draw_rect(Rect2(-3,5,8,1),trim)
	c.draw_rect(Rect2(0,2,3,3),color)
	c.draw_rect(Rect2(1,3,1,1),Color.WHITE)
	if plate==3:
		c.draw_rect(Rect2(1,2,1,3),Color("4ce9dd"))
		c.draw_rect(Rect2(1,3,1,1),Color.WHITE)
		c.draw_rect(Rect2(-1,6,5,1),Color("bb5731"))
		_star(c,Vector2(1,3),maxf(0.,sin(t*4.))*2.8,Color("fffabd"))
	c.draw_set_transform(Vector2.ZERO)

func _hand(c:CanvasItem,hero:String,p:Vector2,aim:Vector2,swing:float,mode:int,charge:float,time:float,mag:float,metal:int) -> void:
	var tool:String = A.TOOLS[A.HEROES.find(hero)]
	var side := 1.0 if aim.x >= 0 else -1.0
	var angle := Vector2(absf(aim.x),aim.y).angle()
	var rest := -0.85
	if tool in ["bow","flask"]: rest = -0.10
	if tool in ["hammer","scythe"]: rest = -1.12
	if tool=="lute": rest = -0.48
	var wrist := Vector2(8,2)
	# Keep the bowstring and broad hammer clear of the eyes.
	if tool=="bow": wrist.x += 3.
	if tool=="hammer": wrist.x += 2.
	var alternate:=metal in [13,14,15]
	if alternate:
		if hero in ["mage","frost","druid"] and (metal==14 or (hero=="druid" and metal==15)):
			rest=-0.35
		if hero=="mage" and metal==13: rest=-0.06
		if hero in ["mage","alchemist","archer"]: wrist.x+=2.
	var hold := rest+angle*0.20+sin(time*3.7)*0.045
	if charge>0:
		# Load the weapon hand before a cast.
		hold = lerp_angle(hold,-1.35,0.4+0.6*charge)
		wrist += Vector2(1,-3)*charge
	if swing>0:
		var strength := smoothstep(0,0.4,swing)
		var a := angle
		var thrust := 5.0
		var spin := (hero in ["knight","reaper"] and metal==3) or (hero=="berserker" and metal==1)
		if alternate and mode<2:
			var move:Dictionary=Relics.STYLES[hero][metal-13].moves[mode]
			match move.style:
				"slash":
					a+=(0.5-pow(swing,3.))*deg_to_rad(move.fan)
					thrust=3.
				"thrust":
					thrust=7.*sin(swing*PI)
				"burst":
					a+=TAU*(1.-swing)
					strength=smoothstep(0.,0.25,swing)
				"slam":
					a-=1.6*pow(swing,3.)
				_:
					thrust=-3. if swing>0.8 else 3.
					a-=0.22*sin(swing*PI)
		elif mode==0 and spin:
			a = angle+TAU*(1.-swing)
			strength = smoothstep(0.0,0.25,swing)
		elif mode==0 and SWING_SIDE.has(hero):
			a += (0.5-pow(swing,3.0))*float(SWING_SIDE[hero])
			thrust = 3.0
		elif mode==2 and SWING_SIDE.has(hero):
			a = angle + TAU*(1-swing)
			strength = smoothstep(0.0,0.25,swing)
		elif hero=="archer":
			thrust = (-3.5 if swing>0.8 else 3.0)
			a += sin((1-swing)*PI)*(-0.38 if mode else -0.14)
		elif hero=="bard":
			a -= sin(swing*PI)*0.8
			thrust = 2.0
		elif hero=="alchemist":
			a -= swing*swing*1.8
		elif (mode==1 and hero=="berserker") or (mode==0 and hero=="paladin"):
			a += 1.25-1.7*pow(swing,3.0)
		else:
			a -= sin(swing*PI)*(0.50 if mode==2 else 0.15)
		hold = lerp_angle(hold,a,strength)
		wrist += Vector2.from_angle(a)*strength*thrust
	var where := p+Vector2(side*wrist.x,wrist.y)*mag
	_piece(c,tool,metal,where,Vector2(side,1)*mag,Color.WHITE,side*hold)
	var reach := 15.0
	if hero=="archer": reach = 5.0
	if hero in ["alchemist","bard"]: reach = 7.0
	if hero=="rogue": reach = 10.0
	if alternate: reach=TIPS[hero][metal-13]
	var light := where+Vector2(cos(hold)*side,sin(hold))*reach*mag
	if metal>0:
		var hue:Color = Metals[metal]
		var blink := pow(maxf(0.0,sin(time*4.4)),6.0)
		var weight := 3.0 if metal==3 else (2.0 if metal>=2 else 1.0)
		c.draw_circle(light,(3.+blink+weight)*mag,Color(hue,0.085+blink*0.11))
		_star(c,light,blink*(weight+1.)*mag,Color.WHITE)
	if charge>0:
		var size := charge*(5.0+sin(time*14.0))
		c.draw_circle(light,size*1.3,Color(1.,0.92,0.42,0.25))
		_star(c,light,size,Color("fff4a1"))
		if charge>0.96:
			_star(c,light,3.0,Color.WHITE)

func actor(c:CanvasItem,a:Dictionary,time:float) -> void:
	var p:Vector2 = a.pos
	var aim:Vector2 = a.aim
	var side := 1 if aim.x >= 0 else -1
	var kind:String = a.kind
	var charge:float = a.charge
	var swing:float = a.swing
	var t := time+(fmod(float(a.get("id",0))*0.617,2.0) if !a.hero else 0.0)
	_shadow(c,p+Vector2(0,19 if a.boss else 10),a.radius*1.14)
	if a.hero:
		c.draw_set_transform(p.round()+Vector2(0,9),0,Vector2(1,0.42))
		c.draw_arc(Vector2.ZERO,13.,0,TAU,32,Color(a.tint,0.7),1.8)
		c.draw_set_transform(Vector2.ZERO)
		if a.moving and a.get("sprinting",false):
			# Dust trails expand from the boots as each foot lands.
			for i in 3:
				var phase := fmod(t*3.5+float(i)/3.,1.)
				var cloud := p+Vector2((8.+phase*7.)*(-1 if i%2 else 1),9.-phase*5.)
				c.draw_circle(cloud.round(),3.5*(1.-phase),Color("ecd9ac",0.52*(1.-phase)))
	var frame := _idle(t)
	if a.moving:
		var cadence := 13.5 if a.hero else 9.0
		if a.get("sprinting",false): cadence = 19.
		frame = _stride(time,cadence)
	# Keep the walking cycle and the feet anchored to the ground during Q.
	# The lift, shake and follow-through belong on the casting hand.
	var special:bool=a.hero and (charge>0 or (a.mode==2 and swing>0))
	if charge>0.0:
		if not a.hero: frame = 5
		elif not a.moving: frame = 7
		if not a.hero and charge>0.8:
			p += Vector2(sin(time*62.0)*0.85,0)
	if swing>0.2:
		if not special or not a.moving: frame = 6 if swing>0.44 else 7
		if not special: p += aim*3.0*sin(swing*PI)
	if a.flash>0:
		p -= aim*2.0*a.flash
	var mod := Color.WHITE
	if a.slow>0:
		mod = Color(0.7,1.3,1.8)
	if a.flash>0.4:
		mod = Color(2.8,1.75,1.5)
	var scale := Vector2(side,1)
	if charge>0.0:
		var tone:Color = a.tint if a.hero else Color("ff6245")
		if a.hero and a.get("metal",0)>0: tone = Metals[a.metal]
		elif a.get("element","")!="":
			tone=Elements[a.element].color
			_element(c,p+Vector2(0,8),a.element,t,1.,0.8)
		_wisp(c,p,tone,charge,t,a.radius)
		if a.hero: _seal(c,p,tone,charge,t)
	if a.dodge>0:
		# A quick somersault. Keep the silhouette tucked inside the dodge trail.
		var roll:Vector2 = a.get("roll_dir",aim)
		var spin:float = TAU*(1 if roll.x>=0 else -1)*(1-a.dodge)
		for i in [2,1]:
			var ghost := Color(0.64,1.22,1.50,0.28/i)
			_piece(c,kind,5,p-roll*i*7,scale,ghost,spin-i*0.47*side)
		_piece(c,kind,5,p,scale,Color(1.30,1.45,1.55,0.84),spin)
	else:
		if not a.hero:
			_piece(c,kind,frame,p,scale,mod)
		else:
			_dressed(c,kind,frame,p,scale,mod,a.get("plate",0),time)
			var wrist:=p
			if special:
				if charge>0.8: wrist.x+=sin(time*62.0)*0.85
				if a.moving and frame in [3,4]: wrist.y-=1.
				if swing>0.2: wrist+=aim*3.0*sin(swing*PI)
			_hand(c,kind,wrist,aim,swing,a.mode,charge,t,1.,a.get("metal",a.get("weapon",0)))
			if a.get("parry",0.)>0.:
				_guard(c,p,aim,t)
	if a.hero and a.get("ailment_time",0.)>0.:
		for i in 3:
			var phase := t*4.+i*TAU/3.
			var mote := p+Vector2(cos(phase)*17.,sin(phase)*11.)
			_element(c,mote,a.ailment,t+i,minf(1.,a.ailment_time*4.),0.7)

func _guard(c:CanvasItem,p:Vector2,aim:Vector2,t:float) -> void:
	var gold := Color("ffe862")
	var r := 18.+sin(t*35.)*1.5
	var axis := aim.angle()
	c.draw_circle(p,r,Color(gold,0.10))
	c.draw_arc(p,r,0.,TAU,36,Color(gold,0.68),1.5)
	for j in 3:
		var start := axis+TAU*float(j)/3.
		c.draw_arc(p,r+1.,start-0.75,start+0.75,16,Color(gold,0.45),6.)
		c.draw_arc(p,r+1.,start-0.75,start+0.75,16,Color.WHITE,1.8)
		_star(c,p+Vector2.from_angle(start)*(r+1.),4.,Color.WHITE)

func _seal(c:CanvasItem,p:Vector2,hue:Color,power:float,t:float) -> void:
	var r := lerpf(25.,18.,power)
	var light := Color(hue.lightened(0.42),0.42+power*0.56)
	c.draw_set_transform((p+Vector2(0.,7.)).round(),0.,Vector2(1.,0.52))
	c.draw_circle(Vector2.ZERO,r,Color(hue,power*0.22))
	c.draw_arc(Vector2.ZERO,r,0.,TAU,40,Color(hue,0.45),4.)
	c.draw_arc(Vector2.ZERO,r,-PI/2.,-PI/2.+TAU*power,40,light,2.)
	for j in 6:
		var angle := t*(3. if power<1. else 5.)+TAU*j/6.
		var point := Vector2.from_angle(angle)*r
		c.draw_line(point,Vector2.from_angle(angle+TAU/3.)*r,Color(hue,power*0.65),1.6)
		_star(c,point,3.+power,light)
	c.draw_set_transform(Vector2.ZERO)

func _wisp(c:CanvasItem,p:Vector2,hue:Color,power:float,t:float,r:float) -> void:
	for j in 5:
		var u := fmod(t*1.35+float(j)/5,1.)
		var point := Vector2.from_angle(j*TAU*0.2+t*2.5)
		point *= r+12-8*u*power
		point.y = point.y*0.5 + r - u*r*2.5
		c.draw_rect(Rect2((p+point).round(),Vector2.ONE*(1+roundf(power))),Color(hue,1-u*0.6))
	if power>=0.95:
		c.draw_arc(p,r+8+sin(t*9.0),0,TAU,32,Color(hue,0.65),1.5)

func halo(c:CanvasItem,p:Vector2,name:String,time:float) -> void:
	halos(c,p,[name],time)

func halos(c:CanvasItem,p:Vector2,colors:Array,time:float) -> void:
	var left := p.round()-Vector2((colors.size()-1)*6.,0.)
	for index in colors.size():
		_emblem(c,left+Vector2(12*index,0),colors[index],time+index*0.38)

func _emblem(c:CanvasItem,p:Vector2,name:String,time:float) -> void:
	var hue:Color = Halo[name]
	var shine := 0.5+0.5*sin(time*4.2)
	c.draw_set_transform(p,0,Vector2(1.25,0.94))
	c.draw_circle(Vector2.ZERO,8.+shine,Color(hue,0.11))
	c.draw_circle(Vector2.ZERO,7.,Color(hue,0.25))
	c.draw_circle(Vector2.ZERO,6.25,Ink)
	c.draw_circle(Vector2.ZERO,5.5,hue)
	c.draw_circle(Vector2.ZERO,4.0,Ink.lerp(hue,0.21))
	var angle := time*3.2
	c.draw_arc(Vector2.ZERO,4.9,angle-0.86,angle,7,hue.lightened(0.55),1.)
	c.draw_set_transform(Vector2.ZERO)
	var glint := (p+Vector2.from_angle(angle)*Vector2(6,5)).round()
	c.draw_rect(Rect2(glint-Vector2.ONE,Vector2(2,2)),Color.WHITE)
	var glyph:Array = Emblems[name]
	for y in glyph.size():
		var row:String = glyph[y]
		for x in row.length():
			if row[x]=="#":
				c.draw_rect(Rect2(p+Vector2(x-3,y-3),Vector2.ONE),Color.WHITE)

func death(c:CanvasItem,a:Dictionary,time:float,progress:float) -> void:
	var p:Vector2 = a.pos
	var side := 1. if a.aim.x >= 0 else -1.
	var hue:Color = a.tint
	var lift := sin(progress*PI)*(-12. if a.boss else -8.)
	var fall := smoothstep(0,0.70,progress)
	var opacity := 1.0-smoothstep(0.45,0.9,progress)
	var spark := smoothstep(0.1,0.6,progress)
	_shadow(c,p+Vector2(0,10),a.radius*opacity)
	var tint := Color(2.4,1.8,2.1,opacity)
	var size := Vector2(side,1)*(1.0-fall*0.60)
	_piece(c,a.kind,2,p+Vector2(0,lift),size,tint,-1.35*side*fall)
	for j in 6:
		var v := Vector2.from_angle(TAU*j/6.0+0.3*time)
		var point:Vector2 = p+v*(spark*a.radius*1.5)-Vector2(0,progress*16)
		_star(c,point,3.0*sin(progress*PI),Color(hue,1-progress))

func _star(c:CanvasItem,p:Vector2,r:float,hue:Color) -> void:
	if r<0.5:
		return
	c.draw_line(p-Vector2(r,0),p+Vector2(r,0),hue,1.)
	c.draw_line(p-Vector2(0,r),p+Vector2(0,r),hue,1.)

# The crimson edge never moves. The pale sweep is a clock, so the
# footprint stays readable from the first windup frame to the last.
const DANGER := Color("ff425b")
const EMBER := Color("ffb64d")
const SCARLET := Color("4a102d")

func ground(c:CanvasItem,battle,time:float) -> void:
	# Lay down every translucent field before adding the sharp edges so
	# neighboring explosions never paint their fill over another clock.
	for mark in battle.warnings:
		var p:Vector2 = mark.pos
		var r:float = mark.radius
		var t:=clampf(mark.progress,0.0,1.0)
		var tint:=Color(DANGER,0.15+0.13*t)
		if mark.type=="circle":
			c.draw_circle(p,r,tint)
		else:
			var end:Vector2=p+mark.dir*mark.length
			c.draw_line(p,end,tint,r*2.0)
			# Combat measures distance to the whole segment, including
			# both endpoints. Complete its two semicircular caps.
			var angle:float=mark.dir.angle()
			c.draw_arc(end,r*0.5,angle-PI/2,angle+PI/2,13,tint,r)
			c.draw_arc(p,r*0.5,angle+PI/2,angle+3*PI/2,13,tint,r)
	for mark in battle.warnings:
		var t:=clampf(mark.progress,0.0,1.0)
		var element:String=mark.get("element","")
		var hue:Color=EMBER if element.is_empty() else Elements[element].color
		var flare:=smoothstep(0.78,1.0,t)
		var light:=hue.lightened(0.24+0.6*flare)
		var rim:=DANGER.lerp(Color("ff9170"),flare)
		if mark.type=="circle":
			_warning_circle(c,mark.pos,mark.radius,t,rim,hue,light)
			if not element.is_empty():
				_element(c,mark.pos+Vector2(0,mark.radius*0.51),element,time,1.0,0.97)
		else:
			_warning_lane(c,mark,t,rim,hue,light)
			if not element.is_empty() and mark.length>=36.0:
				_element(c,mark.pos+mark.dir*(mark.length*0.76),element,time,1.0,minf(1.0,mark.radius/9.0))

func _warning_circle(c:CanvasItem,p:Vector2,r:float,t:float,rim:Color,hue:Color,light:Color) -> void:
	var start:=-PI*0.5
	var end:=start+TAU*t
	var large:=r>=39.0
	var sides:=64 if large else 36
	# A turning compass rose on the floor, with a gap around the rim.
	# Small circles use four points, leaving room for actors and loot.
	var points:=8 if large else 4
	var rose:=PackedVector2Array()
	for i in points*2:
		var angle:=t*0.76+i*PI/float(points)
		var reach:=0.72 if i%2==0 else 0.34
		rose.append(p+Vector2.from_angle(angle)*r*reach)
	rose.append(rose[0])
	c.draw_polyline(rose,Color(hue,0.38+0.20*t),1.25)
	c.draw_arc(p,r-5.0,0,TAU,sides,Color(hue,0.52),1.0)
	# Light travels outward from the center, reaching the border at impact.
	var charge:=r*t
	if charge>1.0:
		c.draw_circle(p,charge,Color(hue,0.10+0.08*t))
		c.draw_arc(p,charge,0,TAU,sides,Color(light,0.44),1.5)
	c.draw_arc(p,r-2.5,0,TAU,sides,Color(DANGER,0.35),5.0)
	c.draw_arc(p,r,0,TAU,sides,SCARLET,4.0)
	c.draw_arc(p,r,0,TAU,sides,rim,1.8)
	if t>0.001:
		c.draw_arc(p,r,start,end,maxi(3,ceili(sides*t)),light,2.3)
	for j in 4:
		var axis:=Vector2.from_angle(start+j*PI/2)
		var point:=p+axis*(r-5.0)
		var col:=light if j*0.25<=t else rim
		_shard(c,point,-axis,6.5 if large else 4.5,3.0,col)
		if large:
			var rune:=p+axis.rotated(PI/4.0)*(r-5.0)
			c.draw_rect(Rect2(rune.round()-Vector2.ONE*2,Vector2.ONE*4),SCARLET)
			c.draw_rect(Rect2(rune.round()-Vector2.ONE,Vector2.ONE*2),light)
	# The clock hand leaves a short hot tail on the rim.
	var cursor:=p+Vector2.from_angle(end)*r
	if t>0.015:
		c.draw_arc(p,r,maxf(start,end-0.42),end,9,Color(light,0.42),5.)
	c.draw_circle(cursor,4.5,Color(hue,0.5))
	_star(c,cursor,4.5,Color.WHITE)

# A capsule's center line runs from (0, 0) to (length, 0). Rotate into
# world space once when drawing, including for diagonal volleys.
func _lane_outline(length:float,r:float) -> PackedVector2Array:
	var outline:=PackedVector2Array()
	var steps:=8 if r<=6.0 else 12
	for i in steps+1:
		outline.append(Vector2(length,0)+Vector2.from_angle(-PI/2+i*PI/steps)*r)
	for i in steps+1:
		outline.append(Vector2.from_angle(PI/2+i*PI/steps)*r)
	outline.append(outline[0])
	return outline

func _warning_lane(c:CanvasItem,mark:Dictionary,t:float,rim:Color,hue:Color,light:Color) -> void:
	var r:float=mark.radius
	var span:float=mark.length
	var thin:=r<=6.0
	var tip:=Vector2(span,0)
	var head:=tip*t
	var outline:=_lane_outline(span,r)
	c.draw_set_transform(mark.pos,mark.dir.angle())
	c.draw_polyline(outline,SCARLET,3.3)
	c.draw_polyline(outline,rim,1.4 if thin else 1.9)
	if span>1.0:
		# The two rails fill to an advancing point. Thin projectile paths
		# share one central trail to keep fifteen-way volleys legible.
		if head.x>0.5:
			c.draw_line(Vector2.ZERO,head,Color(hue,0.21),r*1.65)
			if thin:
				c.draw_line(Vector2.ZERO,head,Color(light,0.80),1.2)
			else:
				for side in [-1,1]:
					var rail:=Vector2(0,side*(r-3.0))
					c.draw_line(rail,rail+head,Color(light,0.90),1.8)
		var stride:=44.0 if thin else 36.0
		var x:=6.0+stride*fposmod(t*1.75,1.0)
		var h:=minf(r*0.57,8.0)
		while x<span:
			var chevron:=PackedVector2Array([Vector2(x-h,-h),Vector2(x,0),Vector2(x-h,h)])
			c.draw_polyline(chevron,Color(light,0.86),1.45 if thin else 2.0)
			x+=stride
		if not thin and span>r*2.0:
			# Faceted arrowheads mark the end of a dash or beam.
			_shard(c,tip,Vector2.RIGHT,r*0.75,r*0.39,light)
		c.draw_circle(head,minf(5.,r*0.72),Color(hue,0.46))
		_star(c,head,minf(5.,r*0.72),Color.WHITE)
	c.draw_set_transform(Vector2.ZERO)

func air(c:CanvasItem,battle,time:float) -> void:
	for fx in battle.effects:
		match fx.type:
			"ring": _pulse(c,fx)
			"line": _beam(c,fx)
			"arc": _slash(c,fx)
	for shot in battle.shots:
		_projectile(c,shot,time)

# A tapered, faceted shard. The back half takes the effect's hue while the
# leading tip catches white light. The central line also reads at 1× scale.
func _shard(c:CanvasItem,p:Vector2,v:Vector2,reach:float,w:float,hue:Color) -> void:
	if reach<0.5 or w<0.3 or v.is_zero_approx(): return
	var point := p+v*reach
	var base := p-v*reach*0.6
	var wing := v.orthogonal()*w
	c.draw_colored_polygon(PackedVector2Array([point,p+wing,base,p-wing]),hue)
	c.draw_line(p-v*reach*0.27,point,Color(hue.lightened(0.68),hue.a),1.4)

func _note(c:CanvasItem,p:Vector2,hue:Color) -> void:
	c.draw_circle(p,3.,hue)
	c.draw_line(p+Vector2(2,0),p+Vector2(2,-9),hue,1.8)
	c.draw_line(p+Vector2(2,-9),p+Vector2(6,-7),hue,2.8)
	c.draw_circle(p-Vector2.ONE,1.,Color(Color.WHITE,hue.a))

func _spirit(c:CanvasItem,p:Vector2,hue:Color) -> void:
	c.draw_circle(p,5.,hue)
	for j in 3:
		c.draw_rect(Rect2(p+Vector2(-4+j*3,0),Vector2(2,7 if j!=1 else 5)),hue)
	for j in [-2,2]:
		c.draw_rect(Rect2(p+Vector2(j-1,-2),Vector2(2,3)),Color(Ink,hue.a))

func _pulse(c:CanvasItem,fx:Dictionary) -> void:
	var p:Vector2 = fx.pos
	var hue:Color = fx.color
	var t:float = fx.progress
	var a := 1.-t
	var radius:float = fx.radius
	var r := radius*(1.-0.72*pow(a,3.))
	if r<2.: return
	var parry:bool = fx.mode==-2
	var special:bool = fx.hero and fx.mode==2
	var light := Color(hue.lightened(0.68),a)
	var rim := Color(hue,a)
	c.draw_circle(p,r,Color(hue,a*0.11))
	c.draw_arc(p,r,0.,TAU,56,Color(hue,a*0.32),8.)
	c.draw_arc(p,r,0.,TAU,56,light,1.+a*2.)
	c.draw_arc(p,r*(0.61+t*0.25),0.,TAU,48,Color(hue,a*0.48),1.5)
	if special or parry:
		var offset := t*2.6
		for j in 6:
			var angle := offset+TAU*j/6.
			c.draw_arc(p,r*0.90,angle,angle+0.73,14,light,2.)
		if fx.weapon==3 and not parry:
			# Clear-chest weapons leave an additional sunburst on the ground.
			for j in 8:
				var u := Vector2.from_angle(j*PI/4.-t)
				_shard(c,p+u*(r*0.55),u,r*0.33,4.,Color(hue,a*0.42))
	var count := 12 if radius>=80. or parry else 7
	for j in count:
		var u := Vector2.from_angle(TAU*j/float(count)+t*0.56)
		var edge := p+u*r
		var wave := sin(t*PI+j*2.4)
		if parry:
			_shard(c,edge,u,(19.+wave*8.)*a,3.,rim)
			_star(c,edge,5.*a,light)
			continue
		if fx.get("element","")!="" and j%2==0:
			_element(c,edge,fx.element,t,a,0.9)
			continue
		match fx.kind:
			"frost":
				var top := edge+Vector2(0,-18.*a)
				_shard(c,top,Vector2.DOWN,16.*a,4.,rim)
				_shard(c,edge-u*r*0.35,u,10.*a,3.,rim)
				_star(c,top,4.*a,light)
			"paladin":
				c.draw_line(edge,edge-Vector2(0,30.+wave*16.)*a,Color(hue,a*0.39),4.)
				_star(c,edge-Vector2(0,12)*a,6.*a,light)
			"reaper":
				_spirit(c,edge+Vector2(0,-t*10.),rim)
			"druid":
				var v := u.orthogonal()
				_shard(c,edge,u,10.*a,4.,rim)
				_shard(c,edge-u*8.,v,9.*a,4.,Color("ff98c9",a))
				_star(c,edge,3.*a,light)
			"bard":
				_note(c,edge,rim)
			"rogue":
				var v := u.rotated(t*PI)
				_shard(c,edge,v,13.*a,3.,rim)
				c.draw_line(edge-v*5.-v.orthogonal()*4.,edge-v*5.+v.orthogonal()*4.,light,2.)
			"alchemist":
				if special:
					var color := Color.from_hsv(fmod(0.14*j+p.x*0.01,1.),0.7,1.,a)
					_shard(c,edge,u,14.*a,2.,color)
					c.draw_line(edge-u*13.,edge-u*27.,color,1.5)
					_star(c,edge,3.*a,light)
				else:
					c.draw_arc(edge+Vector2(0,-t*8.),3.+wave,0.,TAU,10,rim,1.4)
					_star(c,edge,2.*a,light)
			"leviathan","wisp","sentinel":
				c.draw_arc(edge,4.+wave*2.,0.,TAU,14,rim,1.5)
				c.draw_circle(edge-Vector2.ONE,1.5,light)
			"eclipse","oracle":
				_shard(c,edge,u.orthogonal(),9.*a,3.,rim)
				_star(c,edge,6.*a,light)
			_:
				_star(c,edge,4.*a,light)
				if fx.hero:
					_shard(c,edge,u,(18. if special else 10.)*a,4.,rim)
					if fx.kind=="berserker":
						c.draw_arc(p,r*(0.60+wave*0.16),u.angle()-0.52,u.angle(),10,rim,3.*a+1.)
	if parry or fx.kind=="paladin":
		var width := (24. if parry else r*0.65)*a
		_star(c,p,width,light)
		_star(c,p,width*0.5,Color(Color.WHITE,a))

func _beam(c:CanvasItem,fx:Dictionary) -> void:
	var p:Vector2 = fx.pos
	var dir:Vector2 = fx.dir
	var tip:Vector2 = p+dir*fx.length
	var side := dir.orthogonal()
	var hue:Color = fx.color
	var t:float = fx.progress
	var a := 1.-t
	var r:float = fx.radius
	var light := Color(hue.lightened(0.62),a)
	var core := Color(hue,a)
	if fx.length<1. or dir.is_zero_approx():
		_star(c,p,5.*a,light)
		return
	if fx.kind=="frog":
		var tongue := p.lerp(tip,1.-pow(t,3.))
		c.draw_line(p,tip,Color("ef498846"),r*2.)
		c.draw_line(p,tongue,Color("882944"),r*0.88)
		c.draw_line(p,tongue,Color("ff6b95"),r*0.68)
		c.draw_line(p-side*2,tongue-side*2,Color("ffb9c4"),1.8)
		c.draw_circle(tongue,r*0.63,Color("ff6b95"))
		c.draw_circle(tongue-side*3,r*0.21,Color("ffb9c4"))
		return
	if fx.mode==-2:
		# Snap a gold riposte to the blocked attacker.
		c.draw_line(p,tip,Color(hue,a*0.4),r*2.)
		c.draw_line(p,tip,light,2.)
		for j in [-1,1]:
			_shard(c,tip,dir.rotated(j*0.6),15.*a,3.,core)
		_star(c,tip,9.*a,light)
		return
	if fx.kind=="bard":
		# A pair of travelling strings and notes anchored to the chord.
		for sign_y in [-1,1]:
			var string := PackedVector2Array()
			for j in 25:
				var f := j/24.
				var wave:float = sign_y*sin(f*TAU*2.+t*TAU)*sin(f*PI)*r
				string.append(p.lerp(tip,f)+side*wave)
			c.draw_polyline(string,Color(hue,a*0.32),5.)
			c.draw_polyline(string,light,1.5)
		for j in 4:
			var f := fmod(j*0.25+t,1.)
			_note(c,p.lerp(tip,f)+side*(sin(f*TAU*2.+t*TAU)*r),core)
		return
	if fx.kind=="reaper":
		# The hook travels back along its chain when it pulls.
		var hook := p.lerp(tip,1.-t*t)
		c.draw_line(p,hook,Color(hue,a*0.33),6.)
		c.draw_line(p,hook,core,1.)
		for i in range(0,int(p.distance_to(hook)),9):
			c.draw_arc(p+dir*i,3.,0,TAU,8,light,1.2)
		c.draw_arc(hook,r*0.8,dir.angle()-2.,dir.angle()+2.,16,core,3.)
		_star(c,hook,6.*a,light)
		return
	if r<=5. or fx.kind=="tempest" and fx.mode==2:
		var path := PackedVector2Array([p])
		for j in range(1,14):
			path.append(p.lerp(tip,j/14.)+side*sin(j*3.7+roundf(t*5))*(r+2.)*0.76)
		path.append(tip)
		c.draw_polyline(path,Color(hue,a*0.46),8.)
		c.draw_polyline(path,light,1.8)
		_star(c,tip,7.*a,light)
		if r<=5.: return
	c.draw_line(p,tip,Color(hue,a*0.21),r*2.)
	c.draw_line(p,tip,Color(hue,a*0.73),maxf(2.,r*0.7*a))
	c.draw_line(p,tip,light,maxf(1.,r*0.31*a))
	for sign_y in [-1.,1.]:
		var shift:Vector2 = side*r*sign_y*(0.52+t*0.36)
		c.draw_line(p.lerp(tip,0.2)+shift,tip+shift,Color(hue,a*0.72),1.)
		if fx.hero and fx.kind=="mage":
			var spiral := PackedVector2Array()
			for j in 29:
				var f := j/28.
				spiral.append(p.lerp(tip,f)+shift*sin(f*TAU*1.8-t*TAU))
			c.draw_polyline(spiral,light,1.7)
	if fx.get("element","")!="":
		for i in 4:
			var f := fmod(t+float(i)/4.,1.)
			_element(c,p.lerp(tip,f)+side*sin(f*TAU*1.5)*r*0.6,fx.element,t,a,0.85)
	if r>=22.:
		for j in 9:
			var u := fmod(t+float(j)*0.197,1.0)
			var beam := p.lerp(tip,u)+side*sin(j*2.2)*r*0.8
			_shard(c,beam,dir,10.,2.,core)
			_star(c,beam,3.*a,light)
	else:
		_shard(c,tip-dir*10.,dir,14.,r*0.65,core)
	_star(c,tip,7.*a,light)

func _projectile(c:CanvasItem,shot:Dictionary,time:float) -> void:
	var p:Vector2 = shot.pos
	var dir:Vector2 = shot.dir
	var side := dir.orthogonal()
	var r:float = shot.radius
	var hue:Color = shot.color
	var alpha:float = shot.fade
	if alpha<=0.: return
	# Apply fade to every layer, down to outlines, fletching and trail.
	var trail := Color(hue,0.29*alpha)
	var rim := Color(Ink,alpha)
	var core := Color(hue,alpha)
	var light := Color(Color.WHITE,alpha)
	var special:bool = shot.hero and shot.mode==2
	var tail := p-dir*(30. if special else 17.)
	c.draw_line(tail,p,trail,r*1.45)
	c.draw_circle(p,r+3.+sin(time*16.),trail)
	if special or shot.weapon==3:
		c.draw_line(tail,p,Color(hue,0.65*alpha),2.)
		_star(c,tail,2.5,light)
	if shot.get("element","")!="":
		_element(c,p,shot.element,time,alpha,maxf(r/5.,0.95))
		for j in 3:
			var offset := side*sin(time*11.+j)*j
			c.draw_circle(p-dir*(8.+j*4.)+offset,2.-j*0.5,Color(hue,alpha*(0.85-j*0.25)))
		return
	if shot.hero and not special:
		if shot.kind=="rogue" and shot.weapon==15:
			for i in 4:
				var tooth:=Vector2.from_angle(time*23.+i*PI/2.)
				_shard(c,p+tooth*3.,tooth,5.,2.,light)
			c.draw_circle(p,3.5,core)
			c.draw_circle(p,1.6,rim)
			return
		if (shot.kind=="tempest" and shot.weapon==13) or (shot.kind=="frost" and shot.weapon==15):
			c.draw_line(p-dir*17.,p,core,3.)
			c.draw_line(p-dir*17.-side,p-side,light,1.)
			_shard(c,p,dir,10.,3.,light)
			return
		if shot.kind=="archer" and shot.weapon==14:
			c.draw_line(p-dir*7.,p,light,3.)
			_shard(c,p,dir,7.,4.,core)
			_shard(c,p,dir,6.,2.,light)
			return
		if shot.kind=="bard" and shot.weapon in [13,14]:
			_note(c,p,light)
			return
		if shot.kind=="alchemist" and shot.weapon==14:
			c.draw_circle(p,r+2.,rim)
			c.draw_circle(p,r,core)
			c.draw_line(p,p+dir.rotated(time*12.)*(r+4.),light,1.5)
			_star(c,p+dir.rotated(time*12.)*(r+4.),3.,core)
			return
	if shot.type=="arrow":
		match shot.kind:
			"frost":
				_shard(c,p,dir,10.,4.,core)
				for j in [-1,1]:
					_shard(c,p-dir*5.,dir.rotated(j*0.75),4.,2.,light)
			"rogue":
				_shard(c,p,dir,9.,3.,light)
				c.draw_line(p-dir*3.-side*4.,p-dir*3.+side*4.,core,2.)
				c.draw_line(p-dir*3.,p-dir*9.,rim,3.)
			"berserker":
				var axis := dir.rotated(time*20.)
				c.draw_line(p-axis*7.,p+axis*5.,core,2.5)
				c.draw_arc(p,6.,axis.angle()-1.3,axis.angle()+1.3,12,core,5.)
				c.draw_arc(p,8.,axis.angle()-1.3,axis.angle()+1.3,12,light,1.5)
			"alchemist":
				_shard(c,p,dir,6.,2.,core)
				_star(c,p,3.,light)
			_:
				var wing := side*3.
				c.draw_line(p-dir*8,p+dir*4,rim,4.)
				c.draw_line(p-dir*8,p+dir*4,Color("fff1a4",alpha),2.)
				c.draw_colored_polygon(PackedVector2Array([p+dir*6,p-dir+wing,p-dir-wing]),light)
				c.draw_line(p-dir*6,p-dir*10+wing,core,2.)
				c.draw_line(p-dir*6,p-dir*10-wing,core,2.)
				if special: _star(c,p+dir*2.,4.,light)
		return
	match shot.kind:
		"druid":
			_shard(c,p,dir,9.,4.,core)
			_shard(c,p-dir*4.,dir.rotated(0.75),5.,2.,core)
			_star(c,p,2.5,light)
		"reaper":
			_spirit(c,p,core)
		"alchemist":
			if special:
				_shard(c,p,dir,9.,4.,core)
				_star(c,p-dir*6.,3.,light)
			else:
				var axis := Vector2.from_angle(time*10.)
				c.draw_line(p,p-axis*7.,light,3.)
				c.draw_circle(p,5.,light)
				c.draw_circle(p,4.,core)
				c.draw_circle(p-axis*2.,1.5,light)
				c.draw_circle(p-axis*8.,2.,Color("a35a34",alpha))
		"paladin":
			c.draw_circle(p,5.,core)
			c.draw_line(p+Vector2(-7,3),p+Vector2(7,3),light,2.)
			c.draw_circle(p+Vector2(0,5),2.,core)
		_:
			c.draw_circle(p,r+1.5,rim)
			c.draw_circle(p,r+0.3,core if shot.hero else Color("ff4b41",alpha))
			c.draw_circle(p,r*0.76,Color(hue.lightened(0.1),alpha))
			c.draw_circle(p+dir,r*0.48,light)
			if shot.kind=="mage" or shot.kind=="eclipse":
				var axis := Vector2.from_angle(time*13.)*(r+2.)
				_star(c,p+axis,2.5,light)
				_star(c,p-axis,2.5,light)
			elif shot.kind in ["leviathan","wisp"]:
				c.draw_arc(p,r+2.,0.,TAU,14,core,1.2)

func _slash(c:CanvasItem,fx:Dictionary) -> void:
	var p:Vector2 = fx.pos
	var axis:Vector2 = fx.dir
	var r:float = fx.radius
	var width:float = fx.angle
	var hue:Color = fx.color
	var t:float = fx.progress
	var a := 1.-t
	# Sweep from the back edge to a bright tip, reversing with the sprite.
	var sign_x := 1. if axis.x>=0. else -1.
	var start := axis.angle()+sign_x*width*(t*t*0.43-0.50)
	var stop := axis.angle()+sign_x*width*(minf(1.,0.58+t*1.55)-0.5)
	var reach := r*(0.82+t*0.18)
	var arc := PackedVector2Array()
	var crescent := PackedVector2Array()
	for j in 25:
		var u := float(j)/24.
		var v := Vector2.from_angle(lerpf(start,stop,u))
		var edge := p+v*reach
		arc.append(edge)
		crescent.append(edge)
	for j in range(23,0,-1):
		var u := float(j)/24.
		var v := Vector2.from_angle(lerpf(start,stop,u))
		crescent.append(p+v*(reach-r*0.23*sin(PI*u)*a))
	c.draw_polyline(arc,Color(hue,a*0.42),6.+a*5.)
	if a>0.06: c.draw_colored_polygon(crescent,Color(hue,a*0.73))
	c.draw_polyline(arc,Color(Color.WHITE,a),1.+a*2.)
	for j in 6:
		var angle := lerpf(start,stop,j/6.)
		var v := Vector2.from_angle(angle)
		_shard(c,p+v*reach,v.rotated(sign_x*0.6),a*7.,2.,Color(hue,a))
		if fx.weapon==1: _star(c,p+v*reach,3.*a,Color(Color.WHITE,a))
	var light := Color(hue.lightened(0.36),a)
	c.draw_arc(p,reach*0.72,start+(stop-start)*0.21,stop,26,light,1.6)
	if fx.kind=="rogue" or fx.weapon==2:
		c.draw_arc(p,reach*0.56,start+(stop-start)*0.38,stop,26,light,1.8)
	_star(c,p+Vector2.from_angle(stop)*reach,6.*a,Color(Color.WHITE,a))

# Each floor's hazard uses one signature in the warning, flight and
# aftereffect. Shapes also identify the element when hues look alike.
func _element(c:CanvasItem,p:Vector2,element:String,t:float,a:float,size:float) -> void:
	if a<=0. or element=="": return
	var hue:Color = Elements[element].color
	var core := Color(hue,a)
	var light := Color(hue.lightened(0.65),a)
	var rim := Color(Ink,a*0.83)
	var pulse := sin(t*9.)
	c.draw_set_transform(p.round(),0,Vector2.ONE*size)
	c.draw_circle(Vector2.ZERO,8.+pulse,Color(hue,a*0.18))
	match element:
		"spore":
			for j in 3:
				var v := Vector2.from_angle(t*2.+j*TAU/3.)*2.9
				c.draw_circle(v,3.6,rim)
				c.draw_circle(v,2.7,core)
				c.draw_circle(v-Vector2(0.6,0.6),1.,light)
			c.draw_circle(Vector2.ZERO,1.2,light)
		"fire":
			var tip := Vector2(pulse*2.,-7.+pulse)
			c.draw_line(Vector2.DOWN,tip,rim,5.)
			c.draw_circle(Vector2.DOWN,5.7,rim)
			c.draw_circle(Vector2.DOWN,4.7,Color("f6442c",a))
			c.draw_line(Vector2.DOWN,tip,core,3.)
			c.draw_line(Vector2(-2,1),Vector2(-4,-4),core,2.)
			c.draw_circle(Vector2.DOWN*2.,2.7,core)
			c.draw_circle(Vector2.DOWN*2.,1.4,light)
		"tide":
			var tip := Vector2(pulse,-6.)
			c.draw_circle(Vector2.DOWN,5.5,rim)
			c.draw_circle(Vector2.DOWN,4.5,Color("327ee7",a))
			_shard(c,Vector2(0,-1),tip.normalized(),5.5,4.,core)
			c.draw_arc(Vector2.DOWN,4.,0.4,3.3,8,core,2.)
			c.draw_circle(Vector2(-1.8,1),1.2,light)
		"star":
			for j in 4:
				var axis := Vector2.from_angle(j*TAU/4.+pulse*0.31)
				c.draw_line(Vector2.ZERO,axis*6.,rim,4.)
				c.draw_line(Vector2.ZERO,axis*5.,core,2.)
			c.draw_circle(Vector2.ZERO,3.5,core)
			_star(c,Vector2.ZERO,3.5,light)
			c.draw_circle(Vector2.ZERO,1.7,light)
	c.draw_set_transform(Vector2.ZERO)
