extends RefCounted
## A single atlas keeps inventory grids and loose treasure on one texture.
const Layout = preload("res://art/layout.gd")
const Goods = preload("res://art/goods.png")

static func draw(c:CanvasItem,center:Vector2,hero:String,slot:String,form:int=0,size:float=32.0) -> void:
	var region := Layout.item(hero,slot,form)
	var extent := Vector2.ONE*size
	c.draw_texture_rect_region(Goods,Rect2((center-extent*0.5).round(),extent),region)
