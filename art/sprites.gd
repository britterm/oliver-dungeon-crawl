extends RefCounted
## Canvas renderer. All world coordinates are already in 640x360 camera space.
const A = preload("res://art/layout.gd")
const Cast = preload("res://art/cast.png")
const Ink := Color("#171125")
const Halo := {"red":Color("ff3351"),"green":Color("56f869"),"blue":Color("329aff")}
const Emblems := {
	"red":["....##","...###","..###.","#.##..",".##...","#..#.."],
	"green":[".##.##.","#######","#######",".#####.","..###..","...#..."],
	"blue":["##.##.",".##.##","..##.##",".##.##","##.##."]
}
const TOP := {
	"slime":13,"pea":15,"boar":14,"beetle":13,"fairy":17,"golem":17,
	"imp":15,"cultist":18,"skeleton":18,"frog":36,"mushroom":38,"dragon":39
}
const SWING_SIDE := {"knight":2.3,"berserker":3.4}

func bar_offset(a:Dictionary) -> float:
	return float(TOP.get(a.kind,20)) + (19 if a.halo != "" else 6)

func _piece(c:CanvasItem,kind:String,frame:int,p:Vector2,mag:Vector2,mod:Color,angle:float=0.0) -> void:
	var r := A.region(kind,frame)
	c.draw_set_transform(p.round(),angle,mag)
	c.draw_texture_rect_region(Cast,Rect2(-A.pivot(kind),r.size),r,mod)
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

func portrait(c:CanvasItem,hero:String,center:Vector2,scale_factor:float,time:float) -> void:
	var p := center+Vector2(-3,3)*scale_factor
	_shadow(c,p+Vector2(0,11)*scale_factor,11,scale_factor)
	_piece(c,hero,_idle(time),p,Vector2.ONE*scale_factor,Color.WHITE)
	_hand(c,hero,p,Vector2.RIGHT,0.0,0,0.0,time,scale_factor,Color.WHITE)

func _hand(c:CanvasItem,hero:String,p:Vector2,aim:Vector2,swing:float,mode:int,charge:float,time:float,mag:float,mod:Color) -> void:
	var tool:String = A.TOOLS[A.HEROES.find(hero)]
	var side := 1.0 if aim.x >= 0 else -1.0
	var angle := Vector2(absf(aim.x),aim.y).angle()
	var rest := -0.85 if tool!="bow" else -0.10
	var wrist := Vector2(8,2)
	var hold := rest+angle*0.20+sin(time*3.7)*0.045
	if charge>0:
		# Load the weapon hand before a cast.
		hold = lerp_angle(hold,-1.35,0.4+0.6*charge)
		wrist += Vector2(1,-3)*charge
	if swing>0:
		var strength := smoothstep(0,0.4,swing)
		var a := angle
		var thrust := 5.0
		if mode==0 and SWING_SIDE.has(hero):
			a += (0.5-pow(swing,3.0))*float(SWING_SIDE[hero])
			thrust = 3.0
		elif mode==2 and SWING_SIDE.has(hero):
			a = angle + TAU*(1-swing)
			strength = smoothstep(0.0,0.25,swing)
		elif hero=="archer":
			thrust = (-3.5 if swing>0.8 else 3.0)
			a += sin((1-swing)*PI)*(-0.38 if mode else -0.14)
		elif mode==1 and hero=="berserker":
			a += 1.25-1.7*pow(swing,3.0)
		else:
			a -= sin(swing*PI)*(0.50 if mode==2 else 0.15)
		hold = lerp_angle(hold,a,strength)
		wrist += Vector2.from_angle(a)*strength*thrust
	var where := p+Vector2(side*wrist.x,wrist.y)*mag
	_piece(c,tool,0,where,Vector2(side,1)*mag,mod,side*hold)
	if charge>0:
		var reach := 8.0 if hero=="archer" else 15.0
		var light := where+Vector2(cos(hold)*side,sin(hold))*reach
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
	var frame := _idle(t)
	if a.moving:
		frame = [3,0,4,0][floori(time*(13.5 if a.hero else 9.0))%4]
	if charge>0.0:
		frame = (7 if a.hero else 5)
		if charge>0.8:
			p += Vector2(sin(time*62.0)*0.85,0)
	if swing>0.2:
		frame = 6 if swing>0.44 else 7
		p += aim*3.0*sin(swing*PI)
	if a.flash>0:
		p -= aim*2.0*a.flash
	var mod := Color.WHITE
	if a.hero:
		mod = [Color.WHITE,Color(0.83,1.13,1.37),Color(1.32,1.08,0.74)][a.get("plate",0)]
	if a.slow>0:
		mod = Color(0.7,1.3,1.8)
	if a.flash>0.4:
		mod = Color(2.8,1.75,1.5)
	var scale := Vector2(side,1)
	if charge>0.0:
		_wisp(c,p,a.tint if a.hero else Color("ff6245"),charge,t,a.radius)
	if a.dodge>0:
		# A quick somersault. Keep the silhouette tucked inside the dodge trail.
		var roll:Vector2 = a.get("roll_dir",aim)
		var spin:float = TAU*(1 if roll.x>=0 else -1)*(1-a.dodge)
		for i in [2,1]:
			var ghost := Color(0.64,1.22,1.50,0.28/i)
			_piece(c,kind,5,p-roll*i*7,scale,ghost,spin-i*0.47*side)
		_piece(c,kind,5,p,scale,Color(1.30,1.45,1.55,0.84),spin)
	else:
		_piece(c,kind,frame,p,scale,mod)
		if a.hero:
			var metal:Color = [Color.WHITE,Color(0.68,1.4,1.65),Color(1.7,1.26,0.55)][a.get("metal",0)]
			_hand(c,kind,p,aim,swing,a.mode,charge,t,1.,metal)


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
	var hue:Color = Halo[name]
	c.draw_set_transform(p.round(),0,Vector2(1,0.4))
	c.draw_arc(Vector2.ZERO,10,0,TAU,20,Color(hue,0.21),12)
	c.draw_set_transform(Vector2.ZERO)
	# An ink keyline under the ring holds its contrast over bright warning areas.
	var ring := PackedVector2Array()
	for i in 25:
		var v := Vector2.from_angle(i*TAU/24.0)*Vector2(10.0,3.0)
		ring.append((p+v).round())
	c.draw_polyline(ring,Ink,4)
	c.draw_polyline(ring,hue,2.2)
	var glint:Vector2 = ring[floori(time*16)%24]
	c.draw_rect(Rect2(glint-Vector2.ONE,Vector2(2,2)),Color.WHITE)
	var badge := p+Vector2(10,0)
	c.draw_circle(badge,7.0,Ink)
	c.draw_circle(badge,6.0,hue)
	c.draw_circle(badge,5.0,Ink)
	var glyph:Array = Emblems[name]
	for y in glyph.size():
		var row:String = glyph[y]
		for x in row.length():
			if row[x]=="#":
				c.draw_rect(Rect2(badge+Vector2(x-3,y-3),Vector2.ONE),Color.WHITE)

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

func ground(c:CanvasItem,battle,time:float) -> void:
	for mark in battle.warnings:
		var p:Vector2 = mark.pos
		var t:float = mark.progress
		var r:float = mark.radius
		var red := Color("ff3a44")
		var hot := red.lerp(Color("ffcc74"),pow(t,3.))
		var flicker := absf(sin(time*14.0))
		var edge := Color(hot,0.68+0.32*flicker)
		var film := Color(red,0.11+0.19*t)
		if mark.type=="circle":
			c.draw_circle(p,r,film)
			c.draw_circle(p,r*t,Color(hot,0.15))
			c.draw_arc(p,r,0,TAU,64,Color("49152d"),3.0)
			c.draw_arc(p,r,0,TAU,64,edge,1.55)
			if t>0.01:
				c.draw_arc(p,r,-PI/2,TAU*t-PI/2,48,Color("fff09f"),2.15)
			for j in 4:
				var v := Vector2.from_angle(j*PI/2.0)
				c.draw_line(p+v*(r+3),p+v*(r-4),edge,2.)
		else:
			var u:Vector2 = mark.dir
			var span:float = mark.length
			var end := p+u*span
			var side := u.orthogonal()
			c.draw_line(p,end,film,r*2.)
			for j in [-r,r]:
				var offset:Vector2 = side*j
				c.draw_line(p+offset,end+offset,edge,1.25)
			c.draw_line(p,p+u*span*t,Color(hot,0.64),2.)
			for j in range(0,int(span),30):
				var tip:Vector2 = p+u*(j+fmod(time*38.,30.))
				if tip.distance_to(p)<span:
					c.draw_polyline(PackedVector2Array([tip-u*4.+side*3.,tip,tip-u*4.-side*3.]),edge,1.)

func air(c:CanvasItem,battle,time:float) -> void:
	for fx in battle.effects:
		var p:Vector2 = fx.pos
		var dir:Vector2 = fx.dir
		var r:float = fx.radius
		var progress:float = fx.progress
		var hue:Color = fx.color
		var alpha := 1.0-progress
		var light := Color(hue.lightened(0.55),alpha)
		match fx.type:
			"ring":
				var size := r*(1.-0.7*pow(alpha,3.))
				if size>2:
					c.draw_circle(p,size,Color(hue,alpha*0.12))
					c.draw_arc(p,size,0,TAU,56,Color(hue,alpha*0.34),8.0)
					c.draw_arc(p,size,0,TAU,56,light,1.+alpha*2.)
					c.draw_arc(p,size*0.74,0,TAU,56,Color(hue,alpha*0.48),1.5)
					for j in 10:
						var v := Vector2.from_angle(TAU*j/10.0+progress*0.65)
						_star(c,p+v*size,4.*alpha,light)
						if r>90.0:
							# Radiating petals mark a full-circle hero special.
							var edge := p+v*size
							var wing := v.orthogonal()*4.0
							c.draw_colored_polygon(PackedVector2Array([
								edge+v*8.,edge+wing,edge-v*18.,edge-wing]),Color(hue,alpha*0.86))
							c.draw_line(edge-v*11.,edge+v*5.,light,2.)
			"line":
				var tip:Vector2 = p+dir*fx.length
				var side := dir.orthogonal()
				if battle.boss.get("kind","")=="frog" and hue==battle.boss.tint:
					# A sticky tongue that snaps back toward the king.
					var tongue := p.lerp(tip,1.-pow(progress,3.))
					c.draw_line(p,tip,Color("ef498846"),r*2.)
					c.draw_line(p,tongue,Color("882944"),r*0.88)
					c.draw_line(p,tongue,Color("ff6b95"),r*0.68)
					c.draw_line(p-side*2,tongue-side*2,Color("ffb9c4"),1.8)
					c.draw_circle(tongue,r*0.63,Color("ff6b95"))
					c.draw_circle(tongue-side*3,r*0.21,Color("ffb9c4"))
					continue
				if r<=5.0:
					# Lightning forks between chain targets.
					var path := PackedVector2Array([p])
					for j in range(1,10):
						path.append(p.lerp(tip,j*0.1)+side*sin(j*3.7+roundf(progress*5))*4.7)
					path.append(tip)
					c.draw_polyline(path,Color(hue,alpha*0.54),6.)
					c.draw_polyline(path,light,1.6)
					_star(c,tip,7.,light)
					continue
				c.draw_line(p,tip,Color(hue,alpha*0.22),r*2.)
				if r>=24.0:
					for j in 9:
						var u:=fmod(progress+float(j)*0.197,1.0)
						var beam:=p.lerp(tip,u)+side*sin(j*2.2)*r*0.8
						c.draw_line(beam,beam-dir*12.0,light,1.75)
						_star(c,beam,3.,light)
				c.draw_line(p,tip,Color(hue,alpha*0.68),maxf(2.,r*0.7*alpha))
				c.draw_line(p,tip,light,maxf(1.,r*0.31*alpha))
				for j in [-1.,1.]:
					var shift:Vector2 = side*r*j*(0.52+progress*0.36)
					c.draw_line(p.lerp(tip,0.2)+shift,tip+shift,Color(hue,alpha*0.72),1.)
				_star(c,tip,7.*alpha,light)
			"arc":
				_slash(c,p,dir.angle(),r,fx.angle,hue,progress)
	for shot in battle.shots:
		var p:Vector2 = shot.pos
		var dir:Vector2 = shot.dir
		var r:float = shot.radius
		var hue:Color = shot.color
		var trail := Color(hue,0.3)
		c.draw_line(p-dir*17,p,trail,r)
		if shot.type=="arrow":
			var wing := dir.orthogonal()*3.
			c.draw_line(p-dir*8,p+dir*4,Ink,4.)
			c.draw_line(p-dir*8,p+dir*4,Color("fff1a4"),2.)
			c.draw_colored_polygon(PackedVector2Array([p+dir*6,p-dir+wing,p-dir-wing]),Color.WHITE)
			c.draw_line(p-dir*6,p-dir*10+wing,hue,2.)
			c.draw_line(p-dir*6,p-dir*10-wing,hue,2.)
		else:
			var pulse := sin(time*16.)
			c.draw_circle(p,r+3.+pulse,trail)
			c.draw_circle(p,r+1.5,Ink)
			c.draw_circle(p,r+0.3,hue if shot.hero else Color("ff4b41"))
			c.draw_circle(p,r*0.76,hue.lightened(0.1))
			c.draw_circle(p+dir,r*0.48,Color.WHITE)

func _slash(c:CanvasItem,p:Vector2,center:float,r:float,width:float,hue:Color,t:float) -> void:
	# Each stroke sweeps from the back edge to a glinting leading tip.
	var start := center-width*0.50+width*t*t*0.43
	var stop := center-width*0.5+width*minf(1.,0.58+t*1.55)
	var reach := r*(0.82+t*0.22)
	var face := PackedVector2Array([p])
	var arc := PackedVector2Array()
	for j in 21:
		var angle := lerpf(start,stop,float(j)/20.)
		var v := Vector2.from_angle(angle)
		face.append(p+v*reach)
		arc.append(p+v*reach)
	c.draw_colored_polygon(face,Color(hue,(1.-t)*0.22))
	c.draw_polyline(arc,Color(hue,(1.-t)*0.65),8.-6.*t)
	c.draw_polyline(arc,Color(Color.WHITE,1.-t),3.-2.*t)
	c.draw_arc(p,reach*0.79,start+0.3,stop,26,Color(hue,(1.-t)*0.6),1.6)
	_star(c,p+Vector2.from_angle(stop)*reach,5.*(1.-t),Color.WHITE)
