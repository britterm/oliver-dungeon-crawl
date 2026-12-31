extends "res://ui/chart.gd"
## Carried slots are a compact view of owned forms. Stable form IDs keep
## the selected piece and its improvements together when another is sold.
const Items = preload("res://ui/item_icons.gd")
const STOCK = Eco.COMMON + Eco.RARE

func inventory():
	var h:Dictionary=p.heroes[hero]
	var a:Dictionary=run.battle.player
	panel(30,22,900,496)
	game.sprites.portrait(self,hero,Vector2(73,60),1.5,t,h.worn.weapon,h.worn.armor)
	label(hero.capitalize(),111,59,30,Data.HEROES[hero].tint,false)
	for i in 3:
		var x:int=304+i*151
		Icon.icon(self,["heart","weapon","armor"][i],Vector2(x,59),1.35)
		txt(["%d / %d HP"%[ceili(a.hp),a.max_hp],"%d damage"%a.damage,"%d armor"%a.armor][i],x+21,59,16)
	wallet(749,42)
	box(58,92,841,2,RIM)
	_grids(false,119)
	_details("bag",111,306)
	box(58,430,841,2,RIM)
	Items.draw(self,Vector2(78,470),hero,"potion",0,37)
	label(h.potion,107,470,24,LIGHT,false)
	button("drink","Drink   +%d HP   [H]"%Eco.HEAL,157,450,198,39,false,h.potion>0 and a.hp<a.max_hp)
	button("toggle/auto","Auto-pickup   "+("On" if p.prefs.auto else "Off"),375,450,233,39)
	button("play","Return   [Tab]",630,450,266,39,true)

func market():
	panel(30,22,900,496)
	var tab:String=game.market_tab
	if not run:
		button("cycle/-1","<",58,44,38,33)
		button("cycle/1",">",261,44,38,33)
	else:
		game.sprites.portrait(self,hero,Vector2(77,60),1.44,t,p.heroes[hero].worn.weapon,p.heroes[hero].worn.armor)
	label(hero.capitalize(),179,60,26,Data.HEROES[hero].tint)
	label("Lantern Shop",480,60,41,GOLD)
	wallet(749,42)
	for i in 3:
		var id:String=["supplies","buy","sell"][i]
		button("browse/"+id,["Supplies","Buy gear","Sell gear"][i],61+i*283,95,271,36,id==tab)
	if tab=="supplies":
		_supplies()
	else:
		_grids(tab=="buy",162)
		_details(tab,149,284)
	button("back","Portal" if run else "Back",61,455,180,38)
	button("exchange","Buy 1 key   /   %d coins"%Eco.KEY_COST,260,455,359,38)
	button("shop","Upgrades",637,455,261,38)

func _supplies():
	var h:Dictionary=p.heroes[hero]
	for i in 3:
		var item:String=["potion","whetstone","rivet"][i]
		var y:int=192+83*i
		slab(Rect2(61,y-36,837,72),SLATE)
		Items.draw(self,Vector2(105,y),hero,item,0,48)
		label(item.capitalize(),150,y-11,27,LIGHT,false)
		txt(["Restores 45 HP","Improves a weapon","Improves armor"][i],150,y+13,15,FAINT)
		txt("Held  %d"%h[item],333,y,15,MINT)
		if item=="potion":
			button("buy/potion/0","Buy   %d coins"%Eco.buy_price(item,0),425,y-19,146,38,p.coins>=Eco.buy_price(item,0))
		var price:int=Eco.SALES[item]
		for n in 2:
			var count:int=1 if n==0 else 5
			button("trade/%s/%d"%[item,count],"Sell %d   +%d"%[count,price*count],585+152*n,y-19,140,38,false,h[item]>=count)
	txt("Items belong to this hero. All heroes share the coins.",480,421,16,FAINT,true)

func _grids(buying:bool,top:int):
	var h:Dictionary=p.heroes[hero]
	var bag:bool=game.screen=="bag"
	for n in 2:
		var slot:String=["weapon","armor"][n]
		var forms:Array=STOCK if buying else p.owned(hero,slot)
		var cols:int=Eco.COMMON.size() if buying else 5
		var width:int=48 if buying else 76
		var height:=58 if bag else 53
		var y:int=top+n*(155 if bag else 143)
		label("Weapons" if n==0 else "Armor",62,y,25,GOLD,false)
		var used:int=p.owned(hero,slot).size()
		txt("%d / %d held"%[used,Eco.CAPACITY],391,y,15,ROSE if used>=Eco.CAPACITY else FAINT,true)
		for cell in cols*2:
			var x:=62+(cell%cols)*width
			var yy:=y+20+int(cell/cols)*height
			var r:=Rect2(x,yy,width-(5 if buying else 7),height-6)
			var pt:=r.get_center().round()
			if cell>=forms.size():
				if not buying:
					slab(r,Color("242542"))
					diamond(pt.x,pt.y,3,Color("494b70"))
				continue
			var form:int=forms[cell]
			var chosen:bool=game.focus_slot==slot and game.focus_form==form
			var hot:=lit("inspect/%s/%d"%[slot,form],r)
			var equipped:bool=h.worn[slot]==form
			var edge:Color=GOLD if chosen else (LIGHT if hot else MINT if equipped else Color("a37bce") if form==3 else RIM)
			slab(r,edge)
			slab(r.grow(-2),Color("464163") if chosen else (Color("31495b") if equipped else SLATE))
			Items.draw(self,pt,hero,slot,form,36 if buying else 44 if bag else 40)
			if equipped: diamond(x+8,yy+9,5,MINT)
			elif buying and h.gear[slot][form]>=0: diamond(x+8,yy+9,4,FAINT)
			for mark in maxi(0,h.gear[slot][form]):
				box(r.end.x-10,yy+7+mark*6,5,4,GOLD)

func _details(mode:String,y:int,height:int):
	var h:Dictionary=p.heroes[hero]
	var slot:String=game.focus_slot
	var form:int=game.focus_form
	var worn:int=h.worn[slot]
	var plus:int=h.gear[slot][form]
	var equipped:=form==worn
	var title:=Eco.label(hero,slot,form)
	var stat:="damage" if slot=="weapon" else "armor"
	var bonus:int=p.bonus(hero,slot,form)
	var delta:int=bonus-p.bonus(hero,slot,worn)
	var title_color:Color=GOLD if form==3 else MINT if equipped else LIGHT
	panel(464,y,434,height,Color("20223f"),Color("857197"))
	slab(Rect2(486,y+19,78,76),INK)
	Items.draw(self,Vector2(525,y+57),hero,slot,form,66)
	label(title+(" +%d"%plus if plus>0 else ""),580,y+38,27,title_color,false)
	var kind:="Relic" if form==3 else "Starter" if form==0 else slot.capitalize()
	txt(kind+("   /   Equipped" if equipped else "   /   Owned" if plus>=0 else ""),581,y+68,15,FAINT)
	box(487,y+109,387,2,RIM)
	label("+%d %s"%[bonus,stat],489,y+135,24,LIGHT,false)
	if not equipped:
		txt("Change  %+d"%delta,799,y+136,16,MINT if delta>=0 else ROSE,true)
	txt(Eco.describe(hero,slot,form),489,y+169,15,TEXT)
	if mode=="buy":
		var cost:=Eco.buy_price(slot,form)
		var full:bool=p.owned(hero,slot).size()>=Eco.CAPACITY
		var hint:="Already in your bag" if plus>=0 else "Sell a piece to make space" if full else "You need %d more coins."%(cost-p.coins) if cost>p.coins else "Stored in your bag until equipped"
		txt(hint,681,y+205,15,FAINT,true)
		button("buy/%s/%d"%[slot,form],"Buy for %d coins"%cost,514,y+227,334,38,true,plus<0 and not full and p.coins>=cost)
		return
	var value:=Eco.sell_price(slot,form,plus)
	var sellable:=not equipped and form>0
	if mode=="bag":
		var supply:="whetstone" if slot=="weapon" else "rivet"
		Items.draw(self,Vector2(507,y+213),hero,supply,0,30)
		txt(quantity(h[supply],supply),531,y+213,15,TEXT)
		var ready:bool=equipped and plus<Eco.MAX_PLUS and h[supply]>0
		button("temper/"+slot,"Maxed" if plus>=Eco.MAX_PLUS else "Improve  +%d"%Eco.PLUS[slot],710,y+196,162,34,false,ready)
		button("equip/%s/%d"%[slot,form],"Equipped" if equipped else "Equip",487,y+248,164,38,true,not equipped)
		button("offer","Sell   +%d coins"%value if sellable else "Cannot sell",664,y+248,208,38,false,sellable)
	else:
		txt("Starter gear stays with you." if form==0 else "Equip another piece before selling." if equipped else "Includes any improvements.",681,y+206,15,FAINT,true)
		if equipped and form>0:
			button("equip/"+slot+"/0","Switch to starter",514,y+227,334,38)
		else:
			button("offer","Sell for %d coins"%value if sellable else "Cannot sell",514,y+227,334,38,true,sellable)

func confirm_sale():
	var slot:String=game.focus_slot
	var form:int=game.focus_form
	var plus:int=p.heroes[hero].gear[slot][form]
	panel(220,104,520,332,NIGHT,GOLD)
	label("Sell this item?",480,153,40,GOLD)
	Items.draw(self,Vector2(480,216),hero,slot,form,68)
	label(Eco.label(hero,slot,form)+(" +%d"%plus if plus>0 else ""),480,276,29,LIGHT)
	txt("You will lose the piece and its improvements.",480,317,16,FAINT,true)
	button("back","Keep",251,363,190,40)
	button("sell_piece","Sell for %d coins"%Eco.sell_price(slot,form,plus),460,363,247,40,true)
