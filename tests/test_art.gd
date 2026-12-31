extends SceneTree
## Inspect the same body anchors and frames that reach the canvas. The weapon
## wrist can move independently during special attacks.
class Probe:
	extends "res://art/sprites.gd"
	var pose:int
	var anchor:Vector2

	func _dressed(c:CanvasItem,id:String,frame:int,p:Vector2,mag:Vector2,mod:Color,plate:int,t:float) -> void:
		pose=frame
		anchor=p
		super(c,id,frame,p,mag,mod,plate,t)


class Harness:
	extends Node2D
	const A:=preload("res://art/layout.gd")
	const Icons:=preload("res://ui/item_icons.gd")
	var count:=0
	func _draw():
		var sprites:=Probe.new()
		var img:=Icons.Goods.get_image()
		assert(img.get_size()==A.GOODS)
		var keys:={}
		for item in A.SUPPLIES:
			Icons.draw(self,Vector2(22,22),"knight",item,0,48)
			keys[hash(img.get_region(A.item("knight",item,0)).get_data())]=true
		for id in A.HEROES:
			for form in A.FORMS:
				var p:=Vector2(form*50+60,150)
				sprites.portrait(self,id,p,1.44,2.4,form,form)
				for dir in [Vector2.RIGHT, Vector2.ZERO, Vector2.LEFT]:
					var frames:={}
					for at in [0.0,0.08,0.16,0.42]:
						sprites.walker(self,id,p,2.,at,form,form,dir,dir)
						frames[sprites.pose]=true
					assert(frames.size()>=2)
				for mode in 3:
					for dir in [Vector2.RIGHT,Vector2.UP,Vector2.LEFT]:
						sprites._hand(self,id,p,dir,0.75,mode,0.0,3.1,1.0,form)
						sprites._projectile(self,{"pos":p,"dir":dir,"radius":4.,"color":Color.RED,"mode":mode,"hero":true,"kind":id,"weapon":form,"type":"arrow","fade":0.4},1.2)
				for slot in ["weapon","armor"]:
					var icon:=img.get_region(A.item(id,slot,form))
					assert(icon.get_used_rect().size.x>=9 and icon.get_used_rect().size.y>=9)
					var key:=hash(icon.get_data())
					if key in keys: print("icon collision ",id," ",form," ",slot)
					keys[key]=true
					Icons.draw(self,p,id,slot,form,44)
				for element in ["","spore","tide","fire","star"]:
					var hero:={"id":1,"kind":id,"hero":true,"boss":false,"moving":true,"sprinting":true,"pos":p,"charge":0.3,"plate":form,"metal":form,"ailment":element,"ailment_time":1.0 if element else 0.0,"mode":2,"aim":Vector2.RIGHT,"radius":9.,"flash":0.,"slow":0.,"dodge":0.,"tint":Color.WHITE,"swing":0.7}
					hero.swing=0.0
					hero.charge=1.0
					sprites.actor(self,hero,0.0)
					assert(sprites.pose==3 and sprites.anchor==p)
					hero.charge=0.0
					hero.swing=0.7
					sprites.actor(self,hero,0.11)
					assert(sprites.pose==4 and sprites.anchor==p)
					hero.moving=false
					hero.aim=Vector2.UP
					sprites.actor(self,hero,0.12)
					assert(sprites.anchor==p)
					var spec:={"pos":p,"dir":Vector2.UP,"length":94.,"radius":23.,"color":Color.RED,"element":element,"progress":0.7,"weapon":0,"mode":0,"kind":"slime","hero":false,"fade":0.6}
					var line:=spec.duplicate()
					line.type="line"
					var circle:=spec.duplicate()
					circle.type="circle"
					var ring:=spec.duplicate()
					ring.type="ring"
					var shot:=spec.duplicate()
					shot.type="orb"
					shot.radius=5.0
					var sim:={"effects":[line,ring],"warnings":[line,circle],"shots":[shot]}
					sprites.ground(self,sim,1.8)
					sprites.air(self,sim,1.8)
					count+=1
		assert(keys.size()==435)
		assert(count==1080)
		print("PASS %d icons and %d animated combinations with grounded casts"%[keys.size(),count])
		get_tree().quit()
func _initialize():
	root.add_child(Harness.new())
