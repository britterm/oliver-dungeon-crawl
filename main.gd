extends Node
const Practice = preload("res://core/practice.gd")
const Controls = preload("res://core/controls.gd")
const Profile = preload("res://core/profile.gd")
const Run = preload("res://core/run.gd")
const Roster = preload("res://combat/roster.gd")
const Eco = preload("res://core/economy.gd")
var input_buffer = Controls.new()
var world = preload("res://ui/world.gd").new()
var ui = preload("res://ui/interface.gd").new()
var sound = preload("res://core/sound.gd").new()
var sprites = preload("res://art/sprites.gd").new()
var profile
var pilot
var spectator_profile
var demo_accumulator := 0.0
var blur_callback
var inspect := false
var debug_mode := false
var seed_override := 0
var practice_seed := 0
var practice_floor := 1
var practice_map: Run.Map
var practice_service := false
var practice_swarm := false
var last_jump := ""
var run
var hero := "knight"
var screen := "title"
var focus_slot := "weapon"
var focus_form := 0
var market_tab := "supplies"
var sale_page := ""
var secret_pos := Vector2.ZERO
var secret_move := Vector2.ZERO
var secret_facing := Vector2.RIGHT
var demo_pause := 0.0
var return_to := "title"
var ignore_click := false
var ending := 0.0
var note := ""
var note_time := 0.0
var now := 0.0
var last_hit := -1.0
var last_foe := -1.0

func _ready():
	Controls.install()
	if OS.has_feature("web"):
		debug_mode=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('debug')==='true'"))
	if debug_mode:
		profile=Profile.new()
		for h in profile.heroes.values(): h.open=true
	elif profile==null:
		profile=Profile.new(Profile.STORE)
	world.sprites=sprites
	world.visible=false
	ui.game=self
	add_child(world)
	add_child(ui)
	add_child(sound)
	sound.setup(profile.prefs)
	get_window().focus_exited.connect(_lost_focus)
	if OS.has_feature("web"):
		blur_callback=JavaScriptBridge.create_callback(_lost_focus)
		JavaScriptBridge.get_interface("window").addEventListener("blur",blur_callback)
		inspect=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('inspect')==='1'"))
		seed_override=int(JavaScriptBridge.eval("Number(new URLSearchParams(location.search).get('seed')) || 0"))
		JavaScriptBridge.eval("""(() => {
			const c=document.querySelector('canvas');
			if(!c) return;
			c.addEventListener('contextmenu',e=>e.preventDefault());
			window.addEventListener('keydown',e=>{
				if(document.activeElement===c && (['Tab','ArrowUp','ArrowDown','ArrowLeft','ArrowRight','Space'].includes(e.code) ||
				 (e.ctrlKey && ['KeyW','KeyA','KeyS','KeyD','KeyE','KeyQ','KeyF'].includes(e.code)))) e.preventDefault();
			},{capture:true});
		})()""",true)

func _lost_focus(_event=null):
	if screen=="play" and not pilot:
		for action_name in Controls.KEYS: Input.action_release(action_name)
		Input.action_release("fire")
		change("pause")

func focus_item(slot:String,form:int):
	focus_slot=slot
	focus_form=form
	note_time=0
	ui.reset()

func browse(tab:String):
	market_tab=tab
	var index:int=profile.heroes[hero].worn.weapon
	if tab=="buy":
		index=1
		for form in range(1,Eco.GEAR.weapon.size()):
			if form!=3 and profile.heroes[hero].gear.weapon[form]<0:
				index=form
				break
	elif tab=="sell":
		for slot in ["weapon","armor"]:
			for form in profile.owned(hero,slot):
				if form>0 and form!=profile.heroes[hero].worn[slot]:
					focus_item(slot,form)
					return
	focus_item("weapon",index)

func _can_practice() -> bool:
	return debug_mode and not pilot and profile.path.is_empty()

func change(page:String):
	if page in ["levels","rooms"] and not _can_practice(): return
	if page=="map" and run and (run.hard or run.boss_only): return
	if page=="portal" and (not run or not run.in_portal): return
	if page in ["shop","sell"] and run and not run.in_portal: return
	screen=page
	input_buffer.reset()
	ignore_click=true
	ui.reset()
	note_time=0
	Input.mouse_mode=Input.MOUSE_MODE_HIDDEN if page=="play" else Input.MOUSE_MODE_VISIBLE
	if page=="secret":
		secret_pos=Vector2(480,413)
		secret_move=Vector2.ZERO
		secret_facing=Vector2.RIGHT
	if page=="levels" and practice_seed==0:
		practice_seed=seed_override if seed_override>0 else randi_range(100000,999999)
	if page in ["title","levels"]:
		practice_map=null
		practice_service=false
		last_jump=""
		if pilot:
			pilot=null
			profile=spectator_profile
			spectator_profile=null
		run=null
		world.run=null
		world.visible=false
		if not profile.heroes[hero].open: hero="knight"

func tell(text:String):
	note=text
	note_time=2.1

func start(first:int=1,arena:bool=false):
	if not profile.heroes[hero].open: return
	var value:=seed_override if seed_override>0 else randi_range(100000,999999)
	run=Run.new(profile,hero,411 if pilot else value,first,arena)
	if pilot:
		demo_accumulator=0
		pilot.setup(run,true) # Demonstrate the full-clear chest on the first floor.
	world.enter(run)
	world.visible=true
	change("play")

func _jump(id:String):
	if not _can_practice() or (screen not in ["levels","rooms"] and id!=last_jump): return
	var parts:=id.split("/")
	var kind:=parts[1]
	var index:=int(parts[3]) if parts.size()>3 else 0
	last_jump=id
	practice_map=null
	run=Run.new(profile,hero,practice_seed,int(parts[2]),kind in ["arena","fierce"])
	var page:=Practice.prepare(run,kind,index)
	world.enter(run)
	world.visible=true
	change(page)

func _input(e):
	if e is InputEventMouseMotion:
		ui.mouse_nav()
		return
	if not (e is InputEventMouseButton or e is InputEventKey):return
	if screen=="play" and not pilot: input_buffer.capture(e)
	if not e.is_pressed() or e.is_echo(): return
	sound.activated=true
	if e is InputEventKey and run and _can_practice() and not e.is_command_or_control_pressed():
		if e.keycode==KEY_J:
			action("practice")
			return
		if e.keycode==KEY_T and last_jump!="":
			action("retry")
			return
	if screen=="ending": return
	if screen=="secret":
		if e.is_action_pressed("pause"): action("back")
		return
	if pilot:
		if e.is_action_pressed("pause") or screen=="summary" or e is InputEventMouseButton:
			change("title")
		return
	if screen=="play":
		if e.is_action_pressed("bag"): action("bag")
		elif e.is_action_pressed("map"):
			if run.hard: tell("Maps are disabled in hard mode.")
			elif not run.boss_only: action("map")
		elif e.is_action_pressed("pause"): action("pause")
		elif e.is_action_pressed("drink"): action("drink")
		return
	if e.is_action_pressed("pause") or (screen=="bag" and e.is_action_pressed("bag")) or (screen=="map" and e.is_action_pressed("map")):
		action("back")
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT: ui.click(e.position)
	elif e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		ui.accept()
	elif e.keycode in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT,KEY_TAB]:
		ui.navigate(e.keycode,e.shift_pressed)
	elif e.keycode==KEY_H and screen=="bag": action("drink")

func action(id:String):
	if id=="":return
	sound.play("back" if id=="back" else "menu")
	var parts:=id.split("/")
	match parts[0]:
		"back":
			match screen:
				"controls","settings":change(return_to)
				"levels":change("select")
				"rooms":change("levels")
				"map","pause","bag","secret":change("play")
				"confirm_sale":change(sale_page)
				"portal":
					run.resume_room()
					change("play")
				"shop","sell":change("portal" if run else ("levels" if practice_service else "title"))
				"leave":change("pause")
				_:change("title")
		"controls","settings":
			return_to=screen
			change(id)
		"title","pause","bag","map","play","leave","select","shop","unlock","sell":
			if id in ["sell","shop"] and not profile.heroes[hero].open: hero="knight"
			if id=="bag":focus_item("weapon",profile.heroes[hero].worn.weapon)
			if id=="sell":browse("supplies")
			if id=="unlock":
				for k in profile.heroes:
					if not profile.heroes[k].open:
						hero=k
						break
			change(id)
		"hero":
			if run: return
			hero=parts[1]
			note_time=0
		"demo":
			spectator_profile=profile
			profile=Profile.new()
			profile.prefs.shake=spectator_profile.prefs.shake
			pilot=preload("res://core/pilot.gd").new()
			hero="knight"
			start()
		"start":
			if debug_mode: change("levels")
			else: start()
		"practice":
			if _can_practice(): change("levels")
		"retry":
			if run and last_jump!="": _jump(last_jump)
		"jump": _jump(id)
		"swarm":
			if _can_practice() and screen=="rooms" and practice_floor==Run.FLOORS.size():
				practice_swarm=not practice_swarm
				ui.reset()
				ui.selected="swarm"
		"rooms","service","reroll","fund":
			if not _can_practice() or screen!="levels": return
			match parts[0]:
				"rooms":
					practice_floor=int(parts[1])
					practice_swarm=false
					practice_map=Run.Map.new()
					practice_map.generate(practice_seed,practice_floor,profile.prefs.hard)
					change("rooms")
				"service":
					practice_service=true
					action(parts[1])
				"reroll":
					practice_seed=randi_range(100000,999999)
				"fund":
					profile.coins+=1000
					sound.play("coin")
		"proceed":
			if screen!="portal" or not run.in_portal: return
			change("play")
			_step(0.0,{"proceed":true},false)
		"browse":browse(parts[1])
		"cycle":
			if run: return
			var ids:Array=profile.heroes.keys().filter(func(k):return profile.heroes[k].open)
			hero=ids[posmod(ids.find(hero)+int(parts[1]),ids.size())]
			browse(market_tab)
		"inspect":focus_item(parts[1],int(parts[2]))
		"buy":
			if screen!="sell":return
			var form:=int(parts[2])
			var slot:String=parts[1]
			if profile.buy(hero,slot,form):
				sound.play("coin")
				tell("Bought "+("a potion" if slot=="potion" else Eco.label(hero,slot,form))+".")
				ui.reset()
			else:tell("Check your coins and free slots.")
		"offer":
			if screen not in ["sell","bag"]:return
			sale_page=screen
			change("confirm_sale")
		"sell_piece":
			if screen!="confirm_sale":return
			var before:int=profile.coins
			if profile.sell_gear(hero,focus_slot,focus_form):
				sound.play("coin")
				if sale_page=="bag": focus_item(focus_slot,profile.heroes[hero].worn[focus_slot])
				else: browse("sell")
				change(sale_page)
				tell("Sold for %d coins."%(profile.coins-before))
			else:change(sale_page)
		"trade":
			var item:String=parts[1]
			var count:int=int(parts[2])
			if profile.sell(hero,item,count):
				tell("Sold %s for %d coins."%[ui.quantity(count,item),count*Eco.SALES[item]])
				sound.play("coin")
		"open":
			if profile.unlock(hero):
				ui.selected="start"
				tell(hero.capitalize()+" joined your party!")
				sound.play("key")
			else:tell("You need "+ui.quantity(Eco.price(hero)-profile.keys,"more key")+".")
		"train":
			if profile.train(hero,parts[1]):
				if run: run.battle.update_stats(profile.stats(hero))
				tell("Upgrade saved for "+hero.capitalize()+".")
				sound.play("pickup")
			else: tell("Collect more coins in the dungeon.")
		"exchange":
			if profile.buy_key():sound.play("key")
			else:tell("You need %d coins for a key."%Eco.KEY_COST)
		"drink":
			var amount:float=profile.drink(hero,run.battle.player)
			if amount>0:
				world.reaction({"type":"drink","pos":run.battle.player.pos,"msg":"+%d HP"%ceili(amount)})
				sound.play("potion")
				if screen=="bag": tell("Recovered %d HP."%ceili(amount))
			else:tell("Health is full." if run.battle.player.hp>=run.battle.player.max_hp else "No potions left.")
		"equip":
			if profile.equip(hero,parts[1],int(parts[2])):
				if run:run.battle.update_stats(profile.stats(hero))
				ui.reset()
				sound.play("pickup")
		"temper":
			if profile.temper(hero,parts[1]):
				run.battle.update_stats(profile.stats(hero))
				sound.play("chest")
				tell("Equipped "+parts[1]+" improved.")
		"toggle":
			profile.prefs[parts[1]]=not profile.prefs[parts[1]]
			profile.save()
		"volume":
			profile.prefs[parts[1]]=clampi(profile.prefs[parts[1]]+int(parts[2]),0,100)
			profile.save()
			sound.play("coin")

func _physics_process(dt):
	if screen=="secret":
		# Consume F on the same physics tick as ordinary dungeon interactions.
		# Returning to play during _input would also use that press to re-enter.
		if Input.is_action_just_pressed("interact"):
			action("back")
			return
		var move:=Input.get_vector("west","east","north","south")
		var old_pos:=secret_pos
		secret_pos=(secret_pos+move*dt*190).clamp(Vector2(181,262),Vector2(779,426))
		secret_move=old_pos.direction_to(secret_pos)
		if secret_move.x!=0: secret_facing=secret_move
		return
	if screen=="portal" and pilot:
		demo_pause-=dt*(8 if Input.is_action_pressed("sprint") else 1)
		if demo_pause<=0: action("proceed")
		return
	if screen!="play":return
	if pilot:
		# Same simulation, no changes to attributes or encounters. The demo's
		# entire save lives in memory and never touches a player's progress.
		var speed:=48.0 if Input.is_action_pressed("sprint") else 1.0
		demo_accumulator+=dt*speed
		while demo_accumulator>=1.0/30.0 and screen=="play":
			demo_accumulator-=1.0/30.0
			_step(1.0/30.0,pilot.command(run.battle),speed>1)
		return
	var aim:Vector2=world.get_local_mouse_position()-run.battle.player.pos
	var cmd:Dictionary=input_buffer.read(aim.normalized(),ignore_click,dt,run.battle.player.dodge_cd)
	if not Input.is_action_pressed("fire"):ignore_click=false
	_step(dt,cmd,false)

func _step(dt:float,cmd:Dictionary,fast:bool):
	run.tick(dt,cmd)
	for e in run.events:
		if e.type=="floor":
			world.enter(run)
			if pilot:pilot.setup(run)
		elif e.type=="portal":
			demo_pause=2.6
			change("portal")
		elif e.type=="secret":
			change("secret")
		elif e.type=="reward":tell("Relic chest at the boss gate!"+("" if run.hard else "  [M]"))
		else:
			world.reaction(e)
			if e.type=="pickup" and e.get("relic",false): tell("Relic collected!   Check your bag  [Tab]")
		if not fast:_sound_event(e)
	world.advance(dt)
	if run.result!="":
		if run.result=="defeat":
			world.reaction({"type":"death","actor":run.battle.player,"pos":run.battle.player.pos,"boss":false})
		sound.play("key" if run.result=="victory" else "boss",0.8)
		ending=0.78
		change("ending")

func _process(dt):
	now+=dt
	note_time=maxf(0,note_time-dt)
	if screen=="ending":
		ending-=dt
		world.advance(dt)
		if ending<=0:change("summary")
	var track:=0
	if run!=null and run.result=="":track=3 if run.battle.in_boss or (run.escaping and not run.in_portal) else [0,1,2,1,0][run.level-1]
	sound.mix(dt,track,run!=null and screen!="play")
	ui.queue_redraw()
	if inspect:preload("res://core/inspect.gd").publish(self)

func _sound_event(e):
	match e.type:
		"hit":
			if e.hero:sound.play("hurt")
			elif now-last_hit>0.065:
				last_hit=now
				sound.play("hit",randf_range(0.92,1.16))
		"attack":
			if e.hero:sound.play(e.kind,0.74 if e.alt else 1.0)
			elif now-last_foe>0.28:
				last_foe=now
				sound.play("foe")
		"death":
			if e.boss:sound.play("key")
			else:sound.play("down",randf_range(0.88,1.1))
		"pickup":sound.play(e.kind if e.kind in ["coin","key"] else "pickup")
		"floor","reward","secret","portal":sound.play("key")
		"escape":sound.play("boss",1.25)
		_:sound.play(e.type)
