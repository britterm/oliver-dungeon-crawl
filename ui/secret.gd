extends RefCounted
## Beyond the loose pixel. The chamber runs on its own clock and cannot
## move the dungeon actor, reroll loot or advance an encounter.
const RAINBOW = [Color("fa637a"),Color("ff974a"),Color("ffdf68"),Color("86ef91"),Color("69e7ea"),Color("b88bff")]

static func paint(c,player:Vector2,move:Vector2,facing:Vector2):
	var time:float=c.t
	c.box(0,0,960,540,Color("08091a"))
	for i in 84:
		var x:=posmod(83*i,960)
		var y:=posmod(137*i,540)
		var size:=2+int(sin(i+time*3.0)>0.7)
		c.box(x,y,size,size,Color(RAINBOW[i%6],0.5+0.32*sin(time*2+i)))
	# A tiny illuminated arcade, framed by the six stripes of the hidden pixel.
	c.panel(121,48,718,430,Color("241c41"),Color("80678e"))
	for row in 12:
		for column in 14:
			var x:=144+48*column
			var y:=68+32*row
			var tile:=Color("37305b") if row<5 else Color("302744")
			c.box(x,y,46,30,tile.lightened(0.026*((column+row*3)%4)))
			c.box(x,y,46,2,Color(0.72,0.61,1,0.12))
	for i in 6:
		var col:Color=RAINBOW[i]
		for side in [-1,1]:
			c.box(480+side*(352-i*4)-2,65,4,393,col)
			c.box(480+side*(332-i*4)-2,65,4,393,Color(col,0.095))
		c.box(412+22*i,52,24,7,col)
		c.box(412+22*i,464,24,7,col)
	c.slab(Rect2(250,82,460,143),c.INK,12)
	c.label("CREATED BY",480,116,33,c.LIGHT)
	for i in 6:
		var x:=347+i*53
		var y:=174+roundi(sin(time*2.6+i*0.8)*4)
		c.label("OLIVER"[i],x,y+5,81,RAINBOW[i].darkened(0.55))
		c.label("OLIVER"[i],x,y,81,RAINBOW[i])
	for x in [205,755]:
		var light:=Vector2(x,156+sin(time*3)*3)
		for i in 5:
			c.draw_circle(light,19+i*7,Color(1,0.63,0.2,0.07))
		c.box(x-9,175,18,31,c.INK)
		c.box(x-13,171,26,7,c.GOLD)
		c.diamond(light.x,light.y,13,Color("f97239"))
		c.diamond(light.x,light.y+4,8,c.LIGHT)
	for i in 4:
		c.draw_arc(Vector2(480,329),66+4*i,time*0.5+i*PI/2,time*0.5+i*PI/2+1.34,26,Color(RAINBOW[i+1],0.43),3)
	c.draw_set_transform(Vector2(480,329),time*0.25)
	for i in 8:
		var spot:=Vector2.from_angle(TAU*i/8)*48
		c.diamond(spot.x,spot.y,5,RAINBOW[i%6])
	c.draw_set_transform(Vector2.ZERO)
	c.diamond(480,329,19,c.INK)
	c.diamond(480,329,13,RAINBOW[int(time*4)%6])
	var h:Dictionary=c.p.heroes[c.hero]
	if not move.is_zero_approx():
		# Little sparks trail alternating footsteps, matching the room's six lights.
		for i in 3:
			var phase:=fmod(time*2.0+i/3.0,1.0)
			var step:=player+Vector2(0,25)-move.normalized()*phase*58.0
			var beat:=floori(time*2.0+i/3.0)*3-i
			step+=move.orthogonal().normalized()*(7 if beat%2 else -7)
			c.diamond(step.x,step.y,5*(1.0-phase),RAINBOW[posmod(beat,6)])
	c.game.sprites.walker(c,c.hero,player,2.0,time,h.worn.weapon,h.worn.armor,move,facing)
	c.txt("WASD   Move        F   Return to the dungeon",480,508,16,c.FAINT,true)
