extends SceneTree
## The ink workshop. Run godot --headless --script art/bake.gd to repaint cast.png and goods.png.
## All pixels originate here. Positions are relative to each creature's heart.

const A = preload("res://art/layout.gd")
const PAINT = {
	"#":"181326", "k":"30203f", "v":"473055", "w":"fffbea", "i":"c7f4ff",
	"0":"353655", "1":"55527a", "2":"787fa7", "3":"a5aed1", "4":"d9e0f0",
	"R":"852542", "r":"d23147", "f":"ff6041", "p":"ff9893", "K":"552238",
	"Y":"b36125", "y":"ffb224", "l":"ffe265", "L":"fff7ab",
	"B":"233377", "b":"315ad8", "c":"3c9bff", "C":"7de8ff",
	"G":"155c57", "g":"22956a", "h":"6fd24f", "H":"ddff77",
	"M":"4c2a89", "m":"8841cc", "n":"ba72ff", "N":"e4bdff",
	"P":"9c377b", "q":"ee59ac", "Q":"ffafda",
	"T":"135986", "t":"129fa6", "a":"57f0d9", "A":"caffee",
	"D":"6c3641", "d":"a95739", "o":"f28436", "O":"ffcb6c",
	"U":"996263", "u":"e49770", "s":"ffd29c", "S":"ffebbf",
	"x":"32463d", "X":"6c8a39", "e":"9fd642", "E":"e7ffc2",
}
var palette := {}
var book: Image
var cell: Image
var origin := Vector2i.ZERO
var f := 0
var shut := false
var bounce := 0
var step := 0
var reach := 0
var flutter := 0
var flame := 0

func _initialize() -> void:
	assert(A.BOSS_Y == (A.HEROES.size()+A.CREATURES.size())*40)
	assert(A.SHEET.y == A.BOSS_Y+A.BOSSES.size()*80)
	assert(A.TOOLS.size() == A.HEROES.size())
	for key in PAINT:
		palette[key] = Color(PAINT[key])
	book = Image.create_empty(A.SHEET.x, A.SHEET.y, false, Image.FORMAT_RGBA8)
	for kind in A.ROWS:
		for frame in range(A.FRAMES if !A.TOOLS.has(kind) else A.METALS):
			var r := A.region(kind, frame)
			cell = Image.create_empty(r.size.x, r.size.y, false, Image.FORMAT_RGBA8)
			origin = A.pivot(kind)
			f = frame
			shut = f == 2
			bounce = [0,1,1,-1,-1,2,0,-1][f]
			step = [0,0,0,1,-1,0,0,0][f]
			reach = [0,0,0,1,1,-1,3,0][f]
			flutter = [0,1,2,3,-1,1,4,2][f]
			flame = [0,1,2,3,0,1,2,3][f]
			if A.TOOLS.has(kind):
				weapon(kind)
			elif A.HEROES.has(kind):
				hero(kind)
			else:
				call(kind)
			# Always leave room on each side for the single-pixel outline.
			if not Rect2i(Vector2i.ONE,r.size-Vector2i(2,2)).encloses(cell.get_used_rect()):
				push_error("%s frame %d exceeds its cell" % [kind,f])
				quit(1)
				return
			outline()
			book.blit_rect(cell, Rect2i(Vector2i.ZERO,r.size),r.position)
	var err := book.save_png("res://art/cast.png")
	if err:
		push_error("Cannot write cast.png")
	else:
		err = goods()
		if err: push_error("Cannot write goods.png")
	quit(err)

func outline() -> void:
	var copy := cell.duplicate() as Image
	var size := cell.get_size()
	for x in range(1,size.x-1):
		for y in range(1,size.y-1):
			if copy.get_pixel(x,y).a > 0:
				for u in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					if copy.get_pixel(x+u.x,y+u.y).a == 0:
						cell.set_pixel(x+u.x,y+u.y,palette["#"])

func b(col:String,x:int,y:int,w:int=1,h:int=1) -> void:
	cell.fill_rect(Rect2i(origin.x+x,origin.y+y,w,h),palette[col])

func oval(col:String,x:int,y:int,rx:int,ry:int) -> void:
	for j in range(-ry,ry+1):
		var half := minf(rx,floorf((rx+.38)*sqrt(1.0-pow(j/(ry+.48),2.0))))
		b(col,x-int(half),y+j,2*int(half)+1)

func stamp(x:int,y:int,rows:Array,s:int=1) -> void:
	for row:String in rows:
		for i in row.length():
			if row[i] != ".":
				b(row[i],x+i*s,y)
		y += 1

func strip(x:int,y:int,rows:Array,s:int=1) -> void:
	# Solid scan lines, from the bottom layer up.
	for row in rows:
		var left:int = x + row[0]*s
		var width:int = row[1]
		b(row[2], left if s==1 else left-width+1, y, width)
		y+=1

func gleam(x:int,y:int,col:String="w") -> void:
	b(col,x-1,y,3)
	b(col,x,y-1,1,3)

func eye(x:int,y:int,width:int=2,height:int=3,col:String="#",glint:String="w") -> void:
	if shut:
		b(col,x,y+1,width)
	else:
		b(col,x,y,width,height)
		if width >= 2 and height >= 3:
			b(glint,x+width-1,y)

func hero(kind:String) -> void:
	# Three tones of cloth, trim and trailing scarf.
	var cloth:String = {
		"knight":"Bbc4rf","archer":"GghHoO","mage":"Mmnlyl",
		"berserker":"RrfSOD","druid":"GhaEel","tempest":"TtaAlC",
		"rogue":"kMmNqQ","bard":"PqrOyl","paladin":"Yylwrp",
		"frost":"BbcACi","alchemist":"GghHyl","reaper":"k01Nta",
	}[kind]
	var y := bounce
	var x := reach/2
	var cx := x + 1
	var wx := -10-absi(step)*2
	var wy := 1 - flutter
	strip(wx,wy,[[4,7,cloth[0]],[2,8,cloth[1]],[0,9,cloth[1]],[1,10,cloth[0]],[4,7,cloth[0]]])
	b(cloth[2],wx+3,wy+1,4)
	b(cloth[0],wx+3,wy+4,7,3)
	b(cloth[1],wx+5,wy+4,2,3)
	b(cloth[4],wx+4,wy+7,6)
	for j in [-1,1]:
		var bx:int = j*3+step*j
		var by:int = 6 + mini(j*step*2,0)
		stamp(bx-2,by,["#111#","#0DD#","#YddD","DuuDD#","DdddD#","######"])
	if kind == "mage":
		oval(cloth[0],x,y+5,6,5)
		b(cloth[1],x-5,y+5,10,5)
		b("M",x-4,y+7,2,3)
		b("n",x+3,y+6,2,3)
		b("y",x-6,y+10,13)
		gleam(x,y+8,"l")
	elif kind in ["druid","tempest","frost","reaper"]:
		oval(cloth[0],x,y+5,6,4)
		b(cloth[1],cx-3,y+5,7,4)
		b(cloth[2],cx+2,y+4,2,4)
		b(cloth[3],x-5,y+8,11)
		b(cloth[4],cx,y+4,1,4)
	else:
		oval("0",x,y+4,5,3)
		oval(cloth[0],x,y+5,5,2)
		b(cloth[1],x-3,y+5,8,2)
		b(cloth[3],x+1,y+5,2,2)
	oval(cloth[0],x,y+2,6,3)
	b(cloth[1],x-2,y,7,3)
	b(cloth[2],x+2,y,3,2)
	b("D",x-5,y+4,11)
	b("k",x-5,y+5,11)
	b("y",x,y+4,3,2)
	b("L",x+1,y+4,2)
	b("Y",x+1,y+5)
	var sleeve := x-6-step
	var sy := y+2+step-(2 if f==7 else 0)
	oval(cloth[0],sleeve,sy,2,3)
	oval(cloth[1],sleeve,sy-1,2,2)
	b(cloth[2],sleeve-2,sy-1,3)
	b("D",sleeve-2,sy+1,4,3)
	b("o",sleeve-2,sy+1,3)
	b("d",sleeve-1,sy+2,3)
	b("u",sleeve-1,sy+2,1)
	if kind == "knight":
		stamp(sleeve-4,sy-3,["..#yyy#","##lLLly#","#ybccby#","#ybLwly#","#ybbLby#",".ybBBby#",".#ybBy#","..#yy#","...##"])
	if kind == "berserker":
		stamp(sleeve-3,sy-4,[".s.SS.",".SwwSw","SwsSsS","ussuus","DuuDuD",".D..D."])
	if kind == "paladin":
		stamp(sleeve-4,sy-3,["...lly","..lwwly",".lw444ly","lw4ylYly","y4ylwlYy",".y4YlYly",".Y4444y","..Y44y","...YY"])
	if kind == "alchemist":
		stamp(sleeve-3,sy-3,[".YdyY.",".4..4.","4iipi4","4qQQqi","4qqqq4",".3333."])
	b(cloth[4],x-6,y,11,2)
	b(cloth[5],x-4,y+1,7)
	b("y",x+1,y+1,2,2)
	b("L",x+2,y+1)
	var hx:int = x + (1 if f==6 else 0)
	var hy:int = y + (1 if f==5 else 0)
	match kind:
		"knight":
			stamp(hx-10,hy-16-flutter/2,["...rrrrrr","..rffwppffr",".rffrrrrrffr","rppR..RRRrrr","rfR.....Rrr","rR......RRR"])
			b("Y",hx-2,hy-12,4,3)
			b("l",hx-1,hy-12,2,2)
			stamp(hx-7,hy-11,[
				".....33343",
				"...2344www43",
				"..234ww344w43",
				".1234433444443",
				".1233333333333",
				"023344444444444",
				"1w12###########",
				"32#2#00000#000#",
				"02#2#00000#000#",
				".1133333444344",
				"..1231w3w3w33",
				"....12333333"])
			for j in [-1,1]:
				eye(hx+1+j*3,hy-4,2,2 if !shut else 1,"C")
		"archer":
			oval("G",hx,hy-6,8,6)
			oval("g",hx,hy-7,8,5)
			stamp(hx-10,hy-13,[".gggghhhhh","..gghhHHhhhh","...ggghhhhhhgh","..gghhhhhgggghhh",".gghhhgggggggggh",".gghhgggGGGGGGGgh","gghhggGG#######GGh","gghgGG##oooooo##Gg"])
			face(hx,hy,"o","O")
			stamp(hx-10,hy-9,["ggghh","ghhhG","gggG.","GgGos","GgGoO","GggOo",".Gggo",".gggg"])
			stamp(hx-10,hy-15-flutter/2,["yyy.",".llyy.","..Ylly.",".lllly.","...oyo.","....Y."])
		"mage":
			oval("M",hx,hy-5,7,6)
			oval("#",hx+1,hy-4,6,4)
			eye(hx-2,hy-5,2,3,"l")
			eye(hx+4,hy-5,2,3,"l")
			stamp(hx-10,hy-17,[
				".....nnnn",
				"....mNnnnn",
				"...mMmmnnnn",
				"..mM.mmnnmnn",
				"..M.Mmmmnnmmn",
				"...MMmmmmmmnnn",
				"...MMyymmmmmml",
				"..mMMYYylllyyyy",
				".mnnnMMYYYYYmmnnn",
				"mNnnnnnnnnnnnNNNnnn",
				"MMMMMMMMMMMMMMMMMmmM"])
			gleam(hx,hy-13,"L")
			b("y",hx-8,hy-12,1,2)
			gleam(hx-8,hy-10+int(f%2),"l")
		"berserker":
			oval("R",hx,hy-6,8,7)
			oval("d",hx,hy-5,8,7)
			face(hx,hy,"r","o")
			stamp(hx-6,hy-3,[".dooD.....YoR",".dfooodddffoR","..dffD##DffR","..Rrffoofffr","...RrffofrR","....RrrfrR","......RrR"])
			stamp(hx-7,hy-13,["...R...f...r","..RrfRrpoRfR","..rforffrfffr","..rffoofrffrR","..Ddddddddddd","..yyyyyyylyyl","..RrrrYlllyrr"])
			for j in [-1,1]:
				stamp(hx+j*5,hy-13,[".....w","....Sw","....Ss","...SSs","..sSSu",".ySsu.","YYyu..","YYy..."],j)
			b("D",hx-3,hy-5,2)
			b("D",hx+5,hy-5,2)
		"druid":
			oval("R",hx,hy-5,8,7)
			oval("o",hx-1,hy-5,8,6)
			for j in [-1,1]:
				stamp(hx+j*4,hy-17,["..S","..s...s","..s.u.S","..ssSss",".ss.us",".s.uu","uusu","Uuu","Uu"],j)
			face(hx,hy,"d","s")
			stamp(hx-8,hy-12,["....hHhe.Xhhe",".eeXehheeeHh.X","ghHheeghheheeeh","gghehhggggghhHe.","gXhhhggg.g.ggheX",".g.g.g...g....g.","gg"])
			gleam(hx-4,hy-10,"Q")
			b("y",hx-4,hy-10)
			b("A",hx+1,hy-5,2)
			b("q",hx-6,hy-5,1,3)
			b("Q",hx-6,hy-4)
		"tempest":
			oval("B",hx,hy-5,8,7)
			oval("T",hx,hy-6,7,6)
			oval("#",hx+1,hy-4,6,4)
			eye(hx-2,hy-5,2,3,"a")
			eye(hx+4,hy-5,2,3,"a")
			stamp(hx-8,hy-15,["........A.....A","...A...AA....aA",".AaAA.aAaA.aaA",".aAaAAAaaaaAai","..aAaaaaaAaaB","..taaatattttt","..TtttttTyyTtt","..TyyTTTyllyTTy","..TyyylllLlllyy","..TB...Yyyy...B"])
			for j in [-1,1]:
				stamp(hx+j*5,hy-12,["......i","....iwA","...iwAa","..iAAat","..Aaat","yaaat","lytt","yy"],j)
			gleam(hx+1,hy-7,"L")
		"rogue":
			# Velvet cat-ear hood and a trailing silk bandanna.
			oval("k",hx,hy-5,8,6)
			oval("M",hx,hy-6,8,6)
			for j in [-1,1]:
				stamp(hx+j*3,hy-16,[".....n","....nm","...nmm","..nmPm",".nmqPm","nmqPMm","mmmMMM"],j)
			stamp(hx-7,hy-12,["...mmmmmmmn","..mnnmmmmmmmn",".mmmmMmnmmMnnn","mMMMkMmmmkMMMmn","MMkk#kMMk##kMMm","Mk###kkk####kkM"])
			oval("#",hx+1,hy-4,6,3)
			for j in [-1,1]:
				eye(hx+1+j*3,hy-5,2,2,"l")
			stamp(hx-5,hy-2,["qqQQqqqqQQqqq","PqqqqQQqqqqP",".PPqqqqqqqP","...PPPPPP."])
			stamp(hx-13,hy-5-flutter/2,["PqP","qQQqP","..qQQqP","....PqqP","..qqqP","PqqPP"])
			stamp(hx-9,hy-7,["yly","l.y","yly"])
		"bard":
			oval("D",hx,hy-6,8,7)
			face(hx,hy,"d","O")
			stamp(hx-7,hy-7,["ddooOooO..dood","dOoOooo....dOo","oodoo.......dd","dodd",".do","dOdo",".od","yly","doo","do"])
			stamp(hx-10,hy-15,["......qqQQQQq","....qqQQqqqqqqq","..qqQQqqqqqqqqqq",".qqqqqqqqqqqqPPq",".qPPqqqPPPPPPyyl",".PPPPPyllyylllll","...yyYyyPPPPPPPPPP",".PPqqqqqqqqqqqqqqqqq","PPPPPPP","PPPP"])
			stamp(hx-12,hy-18+flutter/2,[".iiA","iiaaa","..iiaa","...iiaa","...aaiat",".....aat","......tt",".......t"])
			gleam(hx-5,hy-11,"L")
		"paladin":
			oval("Y",hx,hy-6,8,7)
			oval("y",hx,hy-7,8,7)
			oval("l",hx+1,hy-9,7,5)
			oval("L",hx+1,hy-10,5,3)
			stamp(hx-7,hy-8,["lyyyyylwylyyyyyy","yY####ylyY#####Y","yY#####yy######Y","ly#####y#######Y","yy#############Y","Yyl##########lyY",".YyylllyyylllyY","..YyyyyyyyyyyY"])
			for j in [-1,1]:
				eye(hx+1+j*3,hy-5,2,3,"C")
				stamp(hx+j*6,hy-15-flutter/2,[".....w","....ww","...ww4","..ww43","..w43.w",".ww3.w4","yw4ww4","ly443","yyl3","Yyy","Yy"],j)
			stamp(hx-1,hy-17,["..l",".yly","ylyly","yLwLy","ylyly",".yly","..y"])
		"frost":
			oval("b",hx,hy-4,8,8)
			oval("C",hx,hy-5,8,7)
			face(hx,hy,"3","i")
			stamp(hx-8,hy-10,["CCiwiwwwiiiiiwi","CiwiwwiwwiwiwwwC","CiwiiwCiC.iC.wii","CiiCi..C.....CiC","3iwC..........CC","CiC...........C","3wiC..........i","3wiC..........C","Cii3..........C","3C3","3iC","3C"])
			for j in [-1,1]:
				stamp(hx+j,hy-18,["i","wi","wwC...i","iwi..ii","Cwi.Cwi",".Ci.wi.","bCiCiC","bCwCCcc","cCwCCCcc"],j)
			gleam(hx+1,hy-10)
			gleam(hx-6,hy-3,"w")
		"alchemist":
			oval("G",hx,hy-6,8,6)
			stamp(hx-9,hy-14,["....hhHHhhHh","..hhHHhhhhhhh",".hgghhhhhgggghh",".ggggggggggggghh","ggggGHhghHhGggggh","ggGDDDDDDDDDDDGGg","DDDyYYYYYYYYYYyDD","uuYYYuuuUUuuYYYuu"])
			face(hx,hy,"U","u")
			b("Y",hx-8,hy-5,16,2)
			for j in [-1,1]:
				var gx:int = hx+1+j*4
				oval("D",gx,hy-5,4,4)
				oval("y",gx,hy-5,4,3)
				oval("T",gx,hy-5,3,2)
				b("t",gx-2,hy-4,5)
				eye(gx,hy-6,2,3,"#")
				b("w",gx-2,hy-6,2)
			stamp(hx-10,hy-17-flutter/2,["..oh","..hee","...eh.hH","...gghe",".....G",".....G"])
			b("u",hx+1,hy-2,2)
		"reaper":
			oval("k",hx,hy-6,9,7)
			oval("#",hx+1,hy-5,7,6)
			stamp(hx-10,hy-16,["........11","......111020","....1100000000","...11000kkkkk01","...100kkkkkkk001","..110kkk####kk001","..10kk########k001",".10kk##########k01",".00k###########k01","10kk###########kk0","10k#############k0","00k#############k0","0kk#############kk","kkk#############kk","kkk#############kk","kkk.............kk"])
			stamp(hx-4,hy-9,["...44ww44","..44wwww44",".44wwwwwww4","344444wwwww4","344444444444","344444444443",".3444##4443","..3w4##4w3","..3w#ww#w3","...4.44.4"])
			for j in [-1,1]:
				oval("#",hx+1+j*3,hy-5,2,2)
				eye(hx+1+j*3,hy-6,2,3,"a")
			stamp(hx-10,hy-9-flutter,[".a..a","..a.a","..A.a","..Aaa",".aatt","attT","tTT","TT"])

func face(x:int,y:int,hair:String,shine:String) -> void:
	oval(hair,x+1,y-4,6,5)
	oval("u",x+2,y-4,5,4)
	b("s",x-2,y-5,9,4)
	b("S",x+3,y-4,3,2)
	b("s",x-1,y-1,6)
	for j in [-1,1]:
		eye(x+1+j*3,y-5)
		b("p",x+2+j*4,y-2)
	b(shine,x-4,y-7,4,2)
	b(shine,x,y-6,1,2)
	b(hair,x+1,y-6,4)
	b("U",x+2,y-2)

func weapon(kind:String,held:=true) -> void:
	if f in [13,14,15]:
		# These are different weapons. Paint their own silhouettes at both
		# scales instead of recoloring the standard tool for the class.
		armory(kind)
		if held: mitten()
		return
	if kind not in ["bow","dagger","lute","flask"]:
		b("D",-5,-1,18,3)
		b("o",-5,-1,18)
		b("d",-4,0,18)
		b("Y",-6,-1,2,3)
		b("l",-6,-1,1,2)
	match kind:
		"sword":
			stamp(2,-5,[".yy", ".ly", "..ly", "..ly44444444444", "..yLwwwiiiiiiiii", "..ylCCCCCC33CCCCi", "..Yy333334433333", "..Yy22222222222","..Yy",".yY",".ly"])
			b("i",7,-2,2)
			b("w",8,-1,2)
			b("w",9,0,2)
			b("C",10,1,2)
			b("b",4,0,2)
		"bow":
			for j in [-1,1]:
				for i in 11:
					var x := -3 - (11-i)/3
					b("S",x,j*i)
				b("y",-4,10*j,2)
				b("o",-3,9*j,3)
				b("d",-1,8*j,3)
				b("Y",0,7*j,3)
				b("y",1,6*j,2)
				b("Y",2,2*j if j>0 else 5*j,2,4)
				b("y",3,2*j if j>0 else 5*j,1,4)
			b("D",1,-1,3,3)
			b("H",3,0)
		"staff":
			stamp(6,-5,["....ly..ly", "...yly.yLy", "..Yly....yl", "..yy..nm..y", ".yY..NQnm..", "YlY.mQwNnm.","yly..mNnm..", "..yl..mn..y","..Yly....yl", "...yly.yLy","....ly..ly"])
			b("y",4,-1,1,3)
		"axe":
			stamp(4,-9,[".ww4......4ww", "..4ww444wwww", "...34433334", "....323332", "....y2022y","....y2112y","...lyy22yyy","..ly11yy111Y.",".yy13yLly31yY", "Yy134YyyY4311Y",".yy13yYyY31y", "..YY11yy111Y", "...Yyy22yyy", "....y2112y","....y2022y","....323332", "...34433334", "..4ww444wwww", ".ww4......4ww"])
		"wand":
			stamp(4,-6,[".....hH", "....ghe..Q", ".h..gg.PQQq", ".hh..PPQQQQq","..hg.PQyLLyq", "...dGqyylllyq", "dYyGoqyyyyyqq","...dGhqqqqqP","..gg..gqPqP",".ghe.gh....", ".he..he",".....g"])
		"spear":
			b("A",-8,-1,18)
			b("T",-8,0,18)
			b("B",-8,1,18)
			b("y",-8,-1,1,3)
			b("l",5,-1,1,3)
			stamp(7,-5,[".C", "..aa", "...ay..A", "...yy.Awwii","...ylAAAiiiwww",".yylLaCCCCCCAiiw","...YyTtttCCCCC","...Yy.Ttttt","...aY..a","..aa",".t"])
		"dagger":
			stamp(-4,-4,["......ly","......yl",".......y.....iww","yyyYdYyl443iiww","lydddylwwwww43","YyddDYlCCC33","......y",".....yY",".....ly"])
			b("q",3,-1,1,2)
		"lute":
			oval("D",3,0,7,6)
			oval("d",4,-1,6,5)
			oval("y",5,-1,5,5)
			oval("O",5,-2,4,4)
			oval("Y",5,-1,2,3)
			oval("D",5,-1,2,2)
			oval("k",5,-1,1,1)
			stamp(8,-4,["......y.y",".....YYyYyy","dddddddoooody","SSSSSSSssYuY","YYYYYYYssdY","ssssssssuY",".....YYYyYy","......y.y"])
			b("l",2,-4,2)
		"hammer":
			stamp(7,-8,[".444wwwww4","44wwwwwww44","12334443321",".133344432",".1YyyyyyY2",".2yylwlyy2","32ylLwLly23","3yylwLwlyy3","4ylylLlyly4","3yYYylyYYy3","32YYYYYYY23",".133344432",".123334432","12334443321","34444444443",".333333333"])
		"scepter":
			stamp(5,-7,[".......C","......iwi","...i..iwC..i","...CwiCwiCwC","...CiiiwiiiC",".C..CcbCbcC..C","..iCbCiiwCbCii","CCiwbCwwwCbwiC","..iCbCiiwCbCii",".C..CcbCbcC..C","...CiiiwiiiC","...CwiCwiCwC","...i..iwC..i","......iwi",".......C"])
			b("i",2,-1,4)
		"flask":
			stamp(1,-6,[".........ooY","........Yooo",".......4i4Y","......4w4i4","...44iwi4C",".4iwiwi4C","4iwwiwi4C","4wHHhhHhC","4wHHhhhgC","3hHHhhhg3","3ghhhggg3",".3ggggg3","..33333"])
			b("A",5,1,2)
		"scythe":
			b("1",-8,-1,18)
			b("m",-8,0,18)
			b("0",-8,1,18)
			stamp(6,-6,["......yl","......yl3","....22yyy4","...2300lY24","..3w401n024","..2w401N0134","ly220nNnM134","..1200mM0124","....12yY1124","...m..001124","......m.0124","........0134","........014","........134","........14",".......14",".......4"])
	if f>=A.METALS:
		enchant(kind)
	elif f>0:
		forge(kind)
	if held: mitten()

func mitten() -> void:
	stamp(-1,-2,["#DD#","Dssu#","DuuD#","DudD#",".DD#"])

func forge(kind:String) -> void:
	# Cold steel, rose quartz and sun gold. Keep each weapon recognisable
	# at native resolution with a different edge and silhouette per tier.
	var tones:String = ["","BTtcCiw","KRPqQSw","DdYylLw"][f]
	for y in cell.get_height():
		for x in cell.get_width():
			var pixel := cell.get_pixel(x,y)
			if pixel.a>0.0:
				cell.set_pixel(x,y,palette[tones[roundi(pixel.get_luminance()*6.)]])
	var px:int = [6,3,12,11,11,12,4,8,12,12,5,12][A.TOOLS.find(kind)]
	var py:int = -1 if kind in ["lute","staff","flask"] else 0
	var reach_y:int = [3,4,3,8,4,2,2,3,7,4,4,3][A.TOOLS.find(kind)]
	match f:
		1:
			for j in [-1,1]:
				for i in 4:
					b("C",px-i,py+j*(reach_y+i),2)
					b("T",px-i,py+j*(reach_y+i-1),2)
			gleam(px,py,"w")
		2:
			for j in [-1,1]:
				stamp(px-1,py+j*reach_y-2,["...pQ","..fQp","rfpP","fP"],j)
			stamp(px-2,py-2,["..q",".qQq","qQwQq",".qQq","..q"])
		3:
			for j in [-1,1]:
				for i in 5:
					b("Y",px-i,py+j*(reach_y+i),4)
					b("L",px-i,py+j*(reach_y+i),1)
					b("y",px-i+1,py+j*(reach_y+i),1)
				b("w",px-4,py+j*(reach_y+4))
			stamp(px-3,py-3,["...y","..yly",".ylAly","ylawaLy",".yltly","..yly","...y"])
			gleam(px+1,py-2)

func slime() -> void:
	var x := reach
	var y := bounce*2
	var rx := 9+bounce
	oval("G",x,y+1,rx,8-bounce)
	oval("g",x,y,rx,7-bounce)
	oval("h",x,y-1,rx-1,6-bounce)
	oval("e",x+1,y-3,rx-3,4-bounce)
	oval("H",x-3,y-4,3,2)
	b("w",x-4,y-5,3)
	b("w",x-6,y-3)
	b("H",x+4,y-5,2)
	for j in [-1,1]:
		eye(x+3*j,y-1,2,3)
		b("p",x+j*5,y+2,2)
	b("G",x,y+3,2)
	if f==6:
		oval("K",x+1,y+3,3,2)
		b("q",x,y+4,2)
		b("w",x+2,y+1,1,2)
	stamp(x-2,y-11,["Hh...hH",".he.ge.","..ege..","...G...","...G..."])

func pea() -> void:
	var x := reach
	var y := bounce
	# Root feet and a ring of sunny petals.
	for j in [-1,1]:
		stamp(0,3+mini(j*step,0),["....ehH","...hhHe","gggeggh","egeghh","GGgggX","gghhggg","Gggggggg"],j)
	b("G",-1,3,4,5)
	b("h",0,4,2,4)
	for j in 7:
		var v := Vector2.from_angle(j*TAU/7.+flutter*0.05)
		var u := x-1+roundi(v.x*6.)
		var h := y-3+roundi(v.y*6.)
		oval("d",u,h,4,4)
		oval("y",u,h-1,4,3)
		oval("l",u-1,h-2,2,2)
	oval("G",x+1,y-3,7,6)
	oval("g",x+1,y-4,7,5)
	oval("h",x+1,y-5,6,4)
	oval("H",x-1,y-7,3,1)
	eye(x-2,y-5)
	eye(x+4,y-5)
	b("e",x+2,y-1,6,3)
	oval("g",x+8,y,4,4)
	oval("H",x+8,y-1,4,3)
	oval("G",x+9,y,3,3)
	oval("k",x+10,y,2+(1 if f==6 else 0),2)

func boar() -> void:
	var x := reach
	var y := bounce
	stamp(-15,-5+flutter,[".ooD.","oD.dD","od...","DdooD","..ddD"])
	for j in [-1,1]:
		stamp(j*7-2,5+mini(j*step*2,0),["DoooD","DdddD","DDdDD","00010","11000"])
	oval("K",x-2,y,12,8)
	oval("D",x-2,y-1,12,8)
	oval("d",x-2,y-3,11,6)
	for j in [-1,1]:
		stamp(x+j*5,y-12,[".....DddD","...Ddoffd","..DdoppfD",".DdopfDD","DddfDD"],j)
	oval("D",x+2,y,10,8)
	oval("o",x+2,y,9,7)
	oval("d",x+2,y+2,9,5)
	stamp(x-5,y-11,[".o..oo..o","dfoofOooo.",".ooOfoOofo","..ffooofoo","...ofofoo",".....oo."])
	for j in [-1,1]:
		var u:int = x+2+j*5
		eye(u,y-2,2,3,"K","l")
		stamp(u+j*2,y-4,["..D","DDd","DD"],-j)
		stamp(u,y+1,["...w","...w","..Sw",".SSu","SSsu","ssu"],j)
	oval("U",x+3,y+4,5,3)
	oval("p",x+3,y+3,5,3)
	b("S",x,y+1,4)
	b("D",x+1,y+2,1,3)
	b("D",x+5,y+2,1,3)

func beetle() -> void:
	var x := reach
	var y := bounce
	for j in [-1,1]:
		for k in 3:
			var lift := (k%2)*step
			stamp(x+j*(6-k),y+1+k*2,["11tt1","...1tT","....TB"],j)
			b("B",x+j*(10-k),y+3+k*2+lift,1,3)
	oval("M",x-2,y,10,8)
	oval("T",x-2,y-1,10,8)
	oval("t",x-2,y-3,9,6)
	oval("a",x-2,y-5,7,4)
	oval("A",x-5,y-6,3,2)
	b("w",x-6,y-7,3)
	b("T",x-5,y-1,2,2)
	b("T",x-8,y-3,2)
	oval("B",x+3,y+2,7,6)
	oval("k",x+3,y+2,6,4)
	for j in [-1,1]:
		eye(x+2+j*3,y,2,3,"L","w")
		stamp(x+3+j*4,y+4,["ttA","aa","AaT",".at","..t"],-j)
	stamp(x+1,y-12,["H.....A","a....Aa","ta..At","tatat",".tat","..tat","..taa","..taa",".ttaat","..ttt"])

func fairy() -> void:
	var x := reach
	var y := bounce - 1
	for j in [-1,1]:
		var wy := y+flutter*2
		oval("n",x+j*9,wy-4,4,5)
		oval("Q",x+j*10,wy-5,3,4)
		oval("w",x+j*11,wy-6,2,3)
		oval("m",x+j*9,wy+2,4,3)
		oval("N",x+j*10,wy+2,3,2)
		oval("P",x+j*2,y+6,1,2)
		oval("q",x+j*2,y+5,1,2)
	oval("P",x,y+3,5,3)
	oval("q",x,y+2,5,3)
	gleam(x+1,y+4,"L")
	oval("M",x,y-2,7,5)
	oval("k",x+1,y-2,6,4)
	eye(x-2,y-3,2,3,"Q")
	eye(x+4,y-3,2,3,"Q")
	oval("P",x,y-6,10,3)
	oval("q",x,y-8,9,5)
	oval("q",x,y-10,6,4)
	oval("Q",x-1,y-11,5,3)
	oval("w",x-4,y-10,3,2)
	oval("w",x+5,y-9,2,2)
	b("N",x-2,y-7,2,2)
	b("S",x-8,y-6,16)

func rock(x:int,y:int,r:int) -> void:
	oval("0",x,y,r,r)
	oval("1",x,y-1,r,r-1)
	oval("2",x,y-2,r-1,r-2)
	b("3",x-r+2,y-r+1,r)
	b("3",x-r+1,y-r+2,2,2)
	b("1",x+1,y-1,2)
	b("1",x+2,y,2)

func golem() -> void:
	var x := reach
	var y := bounce
	for j in [-1,1]:
		rock(j*5,6+mini(j*step*2,0),4)
	rock(x,y+1,8)
	oval("T",x+1,y+4,4,2)
	gleam(x+1,y+4,"a")
	for j in [-1,1]:
		var hy:int = y+1+step*j-(5 if f==5 else 0)
		rock(x+j*10,hy,5)
		rock(x+j*10,hy+3,4)
		b("T",x+j*10-3,hy,7,2)
		b("a",x+j*10-2,hy,4)
		stamp(x+j*8,hy-8,["..A",".Aat","Attt","atTt","tTTB","TTB"],j)
	rock(x,y-5,7)
	b("k",x-4,y-5,11,5)
	eye(x-3,y-4,3,2,"a")
	eye(x+3,y-4,3,2,"a")
	stamp(x-4,y-16,["....A","A..Aat..A","at.Aat.at","atTaattaT","tTtattttT","tTTttTtTB",".TTTBTBB"])

func imp() -> void:
	var x := reach
	var y := bounce
	for j in [-1,1]:
		stamp(x+j*4,y-4+flutter,[".......R",".....RrR","...RrfrR","..RrffrR",".RrrfrRR","RrrrRR.K","RrRK..K.","RK"],j)
		stamp(x+j*2,y+4+step*j,["Rrr","KRr","KRRK","KKKK"],j)
	oval("R",x,y+3,5,4)
	oval("r",x,y+2,5,3)
	oval("o",x+1,y+3,2,2)
	oval("R",x,y-3,8,6)
	oval("r",x,y-4,8,5)
	oval("f",x,y-6,7,3)
	for j in [-1,1]:
		stamp(x+j*4,y-13,["...l","..yy",".yoY",".oYd","oYdD","YdD","dD"],j)
		eye(x+1+j*3,y-5,2,3,"L","w")
		b("K",x+1+j*3,y-6,2)
		b("K",x+1+j*2,y-5,2)
	stamp(x-1,y-1,["KwwKKw","KwKKKw",".KqqK"])
	stamp(x-4,y-11-flame,["....l","...yl",".ooy.","ofyfo","fofoof"])

func cultist() -> void:
	var x := reach
	var y := bounce
	oval("K",x+1,y+2,6,7)
	strip(x,y+2,[[-4,10,"M"],[-4,11,"m"],[-5,13,"m"],[-5,11,"M"],[-6,14,"m"],[-6,15,"m"],[-7,16,"Y"],[-7,15,"M"]])
	b("y",x+1,y+2,1,7)
	oval("P",x,y-5,8,7)
	oval("m",x,y-6,8,7)
	oval("n",x,y-8,7,5)
	stamp(x-4,y-16,[".nnnn","..nnnn","...nnnnn","..nnnnnnn"])
	oval("M",x+1,y-4,7,6)
	oval("K",x+1,y-3,6,4)
	oval("#",x+1,y-3,6,3)
	for j in [-1,1]:
		eye(x+j*3,y-5,2,3,"q","w")
		b("o",x+j*5,y,3)
	gleam(x+1,y-9,"l")
	b("y",x+1,y-7)
	oval("P",x-6,y+3,4,3)
	oval("q",x-6,y+2,3,2)
	oval("M",x+6,y+2,4,3)
	oval("q",x+9,y+1,2,2)
	gleam(x+9,y+1,"w")

func skeleton() -> void:
	var x := reach
	var y := bounce
	for j in [-1,1]:
		rock(j*4,7+mini(step*j*2,0),3)
		rock(x+j*8,y,5)
		b("Y",x+j*8-4,y,9,2)
		b("y",x+j*8-2,y,6)
	oval("0",x,y+3,7,5)
	oval("1",x,y+2,7,4)
	for j in 3:
		b("3",x-2,y+2+j*2,6)
	b("Y",x-5,y+6,12,2)
	b("l",x+1,y+6,2,2)
	stamp(x-4,y-16-flame,["....r","..r.fr","..rffry","..foofyr",".roffyyrr","rofofoffrr","rrfrrrfrR"])
	oval("0",x,y-6,9,7)
	oval("1",x,y-7,9,6)
	oval("2",x,y-8,8,5)
	oval("S",x+1,y-4,6,5)
	b("Y",x-7,y-9,16,2)
	b("y",x-5,y-9,12)
	b("l",x,y-9,3,2)
	for j in [-1,1]:
		oval("k",x+1+j*3,y-5,2,2)
		eye(x+j*3,y-5,2,2,"f")
		b("y",x+j*7,y-7,2,5)
	b("D",x+1,y-3)
	b("s",x-2,y-1,7,2)
	for j in [-1,1]:
		b("U",x+1+2*j,y-1,1,2)
	var hy := y-(5 if f==5 else 0)
	b("D",x+11,hy-6,2,15)
	b("y",x+12,hy-6,1,11)
	stamp(x+8,hy-11,[".y...y","y1y.y1y","1122221","1233331","1211111","111f111","0011100",".00000"])
	oval("1",x+11,hy+4,3,2)
	b("3",x+10,hy+3,3)

func gem(x:int,y:int,colors:String="Rrfp") -> void:
	oval("Y",x,y,4,4)
	oval("l",x,y-1,4,4)
	oval(colors[0],x,y-1,3,3)
	oval(colors[1],x,y-2,3,2)
	b(colors[2],x-2,y-3,4,2)
	b(colors[3],x-1,y-1,2)
	b("w",x-1,y-3,2)

func crown(x:int,y:int) -> void:
	for j in [-1,1]:
		stamp(x,y,[
			"y.......yy",
			"ly.....yly",
			"lly...yly",
			"ylly.ylly",
			"yyllyylly",
			"oyyyyyyyY",
			"llllyllll",
			"yyyyyyyyy",
			"YYYooYYYY"],j)
		oval("l",x+j*9,y,1,1)
		b("w",x+j*9,y)
		b("r",x+j*6,y+5)
	gem(x,y+6)
	gleam(x-1,y,"L")

func frog() -> void:
	var y := bounce*2
	var x := reach
	# Royal mantle and broad webbed feet frame the small round body.
	oval("K",x,y+6,24,12)
	oval("R",x,y+4,24,12)
	oval("r",x,y+2,23,11)
	for j in [-1,1]:
		var hx:int = x+j*(19+absi(step)*2)
		var hy:int = 10+mini(j*step*5,0)
		oval("G",hx,hy,8,7)
		oval("g",hx,hy-1,8,6)
		oval("h",hx-j,hy-3,6,4)
		b("H",hx-2,hy-5,3,2)
		for k in 3:
			var tx:int = hx+j*(2+3*k)
			var ty:int = hy+6+k%2
			oval("G",tx,ty,3,2)
			oval("h",tx,ty-1,3,2)
			b("H",tx,ty-2,2)
	oval("G",x+1,y+6,18,12)
	oval("g",x+1,y+5,18,12)
	oval("e",x+1,y+4,17,12)
	oval("S",x+3,y+8,12,9)
	oval("L",x+3,y+7,11,9)
	oval("w",x+3,y+5,9,7)
	for j in [-1,1]:
		var hx:int = x+13*j+1
		var hy:int = y+10+step*j-(2 if f==5 else 0)
		oval("G",hx,hy,5,7)
		oval("g",hx-j,hy-1,5,7)
		oval("h",hx-j*2,hy-2,4,6)
		for k in 3:
			oval("G",hx+j*(k*3-4),hy+6,2,3)
			oval("e",hx+j*(k*3-4),hy+5,2,3)
			b("H",hx+j*(k*3-4),hy+4)
		for k in 5:
			var fx:int = x+j*(3+k*4)
			var fy:int = y+8-k
			oval("U",fx,fy,4,3)
			oval("w",fx,fy-1,4,3)
			b("K",fx,fy,1,2)
	gem(x,y+11,"MmnN")
	oval("G",x,y-5,22,11)
	oval("g",x,y-6,22,11)
	oval("h",x,y-7,21,11)
	oval("e",x+2,y-7,19,10)
	oval("H",x+3,y-3,18,7)
	oval("L",x+3,y,15,4)
	for j in [-1,1]:
		var ex:int = x+11*j
		oval("G",ex,y-15,9,9)
		oval("h",ex,y-15,8,9)
		oval("H",ex,y-16,8,8)
		oval("w",ex,y-15,7,7)
		if !shut:
			oval("l",ex+1,y-14,5,5)
			oval("Y",ex+2,y-14,4,5)
			oval("#",ex+2,y-14,4,4)
			oval("w",ex+3,y-16,1,1)
			b("s",ex+1,y-11,2)
		else:
			oval("h",ex,y-15,7,7)
			b("G",ex-5,y-14,11,2)
		oval("p",x+2+j*15,y-5,3,1)
		b("G",x+3+j*3,y-8,1,2)
		b("g",ex-2,y-7,2)
		b("g",ex+2,y-6)
		b("g",ex,y-8)
		for k in 5:
			b("G",x+2+j*(k*2+4),y-2-k/2,3)
	if f==6:
		oval("K",x+2,y-1,10,5)
		oval("R",x+3,y+1,8,4)
		oval("q",x+6,y+3,6,3)
		b("Q",x+5,y+1,4)
	else:
		b("G",x-2,y-2,9)
	crown(x,y-30)

func mushroom() -> void:
	var y := bounce*2
	var x := reach
	# Scalloped twilight gown and flying ribbons.
	for j in [-1,1]:
		for k in 9:
			var u:int = x+j*(6+k*2)
			var v:int = y+roundi(sin(k*.72+flutter*.45)*3)
			oval("M",u,v,3,4)
			oval("n",u,v-1,3,3)
			b("Q",u,v-3,2)
			b("m",u,v+1,2)
	for i in range(-2,3):
		var u:int = x+i*5+flutter/2
		var v:int = y+12-absi(i)
		oval("P",u,v,5,8)
		oval("m",u,v-1,5,8)
		oval("n",u,v-1,3,7)
		gleam(u,v+4,"Q")
	oval("M",x,y+6,12,10)
	oval("m",x+1,y+5,11,10)
	oval("P",x+2,y+4,7,9)
	b("y",x+2,y+1,2,10)
	for i in 3:
		gleam(x+2,y+6+i*3,"l")
	for j in [-1,1]:
		for k in 4:
			oval("M",x+j*(5+k*2),y+4-k,3,3)
			oval("N",x+j*(5+k*2),y+3-k,3,3)
			oval("w",x+j*(5+k*2),y+3-k,2,2)
		var hy := y+7-flutter-(5 if f==5 else 0)
		var hx:int = x+j*17
		oval("M",hx,hy,5,5)
		oval("m",hx,hy-1,5,5)
		oval("q",hx,hy-3,4,3)
		oval("Q",hx,hy-4,3,3)
		gleam(hx,hy-5)
		b("y",hx-3,hy,7)
	gem(x+2,y+5,"TtaA")
	oval("M",x+1,y-6,14,10)
	oval("k",x+1,y-6,13,9)
	oval("#",x+2,y-6,11,8)
	for j in [-1,1]:
		var ex:int = x+j*6+1
		eye(ex,y-7,3,5,"Q","w")
		b("q",ex-1,y-6)
		b("q",ex+3,y-6)
		b("P",ex+j*2,y-1,3)
		oval("y",x+j*13,y-3,1,3)
		oval("a",x+j*13,y,2,2)
		b("w",x+j*13,y-1)
	gleam(x+2,y-8,"l")
	# Candy-spotted bell and glowing gills.
	oval("P",x,y-11,26,5)
	oval("N",x,y-12,26,5)
	for j in range(-24,25,4):
		var base:int = y-9-absi(j)/10
		b("q",x+j,base-3,2,4)
		b("w",x+j-1,base-2,1,3)
	oval("P",x,y-15,25,5)
	oval("P",x,y-17,22,11)
	oval("q",x,y-18,21,10)
	oval("q",x,y-15,24,4)
	oval("Q",x-1,y-21,17,7)
	oval("N",x-1,y-23,13,5)
	for el in [[-15,-18,4],[-5,-23,4],[9,-20,5],[16,-15,2],[-5,-14,2],[0,-17,1],[-20,-15,1]]:
		oval("S",x+el[0],y+el[1],el[2],maxi(1,el[2]-1))
		oval("w",x+el[0],y+el[1]-1,el[2],maxi(1,el[2]-2))
	b("P",x-13,y-11,26)
	for j in [-1,1]:
		stamp(x+j*5,y-34,[".....a",".a..Aa",".A.aAt","..Aat","..ATt",".taT",".tTT","TT"],j)
		gleam(x+j*10,y-34,"w")
	gem(x,y-29,"TtaA")
	gleam(x,y-35,"l")

func dragon() -> void:
	var y := bounce
	var x := reach
	# Wings flex at the elbow, with cutouts between the spines.
	for j in [-1,1]:
		var flap := flutter*2
		var wx:int = x+j*13
		var wy:int = y-26+flap
		for k in range(26):
			var u:int = wx+j*k
			var v:int
			var tip:int = 2-k/5 + (k%9-4)*(k%9-4)/3 + flap
			if k<12:
				v = wy+roundi((12-k)*1.8)
			else:
				v = wy+roundi((k-12)*0.42)+maxi(0,k-19)*2
			var bottom := maxi(tip,v+2)
			b("K",u,v,1,bottom-v)
			b("P",u,v,1,maxi(1,bottom-v-2))
			b("R",u,v,1,maxi(1,bottom-v-5))
			b("r",u,v,1,4)
			b("f",u,v,1,2)
		for k in [9,18,24]:
			for i in 22:
				var u:int = wx+j*(12+roundi((k-12)*i/21.))
				if k < 24 or i < 19:
					b("K",u,wy+3+i)
					b("r",u+j,wy+3+i)
		stamp(wx+j*11,wy-4,["..w",".lS","lyY","yYd","Ydr","dr"],j)
	for i in 28:
		var u := x-8-i
		var v := y+10+roundi(sin(i*0.15)*6)-maxi(0,i-21)*2
		var radius := 6-i/6
		oval("R",u,v,radius,radius)
		oval("r",u,v-2,radius,radius)
		b("o",u,v-radius-2,1,2)
	stamp(x-40,y-14-flame,["....y","....yl","..o.yly",".oooyllo.o",".foylllo.o","fooylllofo","foooyyyoof",".ffooooff","..rrffrr","...RrrR"])
	for j in [-1,1]:
		var hx:int = x+j*11
		var hy:int = y+14+mini(step*j*4,0)
		oval("R",hx,hy,8,6)
		oval("r",hx,hy-2,8,6)
		oval("f",hx+1,hy-3,6,4)
		for k in 3:
			stamp(hx-3+k*4,hy+2,[".ys",".ls","sSU","uU"])
	oval("R",x,y+4,18,15)
	oval("r",x,y+2,17,16)
	oval("o",x+3,y+5,12,13)
	for i in 4:
		oval("Y",x+3,y+13-i*4,9+i/2,4)
		oval("O",x+3,y+12-i*4,9+i/2,4)
		b("S",x+1,y+13-i*4,6)
	for j in [-1,1]:
		var hx:int = x+j*15
		var hy:int = y+3+step*j-(4 if f==5 else 0)
		oval("R",hx,hy,5,7)
		oval("r",hx,hy-1,5,6)
		b("f",hx-3,hy-4,4,2)
		for k in 3:
			stamp(hx-4+k*3,hy+2,["US",".s",".S"])
	var dx := x+3
	var dy := y-11+bounce
	for j in [-1,1]:
		stamp(dx+j*8,dy-18,["..........w",".........Sw","........SwS",".......SwSs","......SwSs",".....SlSsU","....SlssU","...SSuuU","..UssuU","..uuUU","..UUU"],j)
		stamp(dx+j*11,dy-8,["........rr","....rfffr","..rffoor",".rrooor","rrroorr","rrrorrr","rrrR.R","rrRR"],j)
	oval("K",dx,dy,16,13)
	oval("R",dx,dy-1,16,13)
	oval("r",dx,dy-2,16,12)
	oval("f",dx,dy-6,13,8)
	for j in [-1,1]:
		var ex:int = dx+j*7
		oval("R",ex,dy,5,5)
		oval("#",ex,dy-1,5,5)
		if !shut:
			oval("y",ex+1,dy-1,3,4)
			b("l",ex,dy-1,4,3)
			b("#",ex+1,dy-4,1,7)
			b("w",ex+2,dy-2,2)
		else:
			b("r",ex-4,dy-4,9,5)
		for k in 5:
			b("R",ex+j*(k*2-4)-1,dy-5-k,3,3)
			b("o",ex+j*(k*2-4)-1,dy-6-k,3,2)
	oval("K",dx+2,dy+7,11,5)
	oval("q",dx+2,dy+10,7,2)
	for j in [-1,1]:
		stamp(dx+2+j*7,dy+5,["SwwS","Sww",".Sw",".S."],j)
	oval("R",dx+2,dy+4,10,3)
	oval("o",dx+2,dy+3,10,3)
	oval("O",dx+2,dy+2,8,2)
	b("R",dx-2,dy+2,2,2)
	b("R",dx+5,dy+2,2,2)
	stamp(dx-5,dy-20-flame,[".....y",".....ly","....olly","..o.olly...",".oooylllo.y",".foylllooyy","fooylllooff","foyylllloof",".fooylllyof","..fooyyoof","...fffoof","....rffr"])

func crab() -> void:
	var x := reach/2
	var y := bounce
	for j in [-1,1]:
		for i in 3:
			var u:int = x+j*(5+3*i)
			var v:int = y+4-i+mini(step*j*2,0)
			stamp(u,v,[".ffo","rfffr","r..rr","....r","...R"],j)
	oval("K",x,y+1,10,6)
	oval("r",x,y,10,6)
	oval("f",x,y-1,9,5)
	oval("p",x+1,y+2,6,3)
	b("R",x-1,y+2,5)
	b("w",x,y+2,2)
	stamp(x-3,y-12,[".r.r..f",".f.rf.f","..ff.fp","...fpff","..fffr","...rr","..rrr"])
	for j in [-1,1]:
		var u:int = x+j*5
		b("R",u-1,y-6,3,6)
		oval("r",u,y-6,3,4)
		oval("w",u,y-6,2,3)
		eye(u,y-7)
		var hx:int = x+j*12 + (1 if f==6 else 0)
		var hy:int = y-3+step*j-(4 if f==5 else 0)
		oval("R",hx,hy+1,4,5)
		oval("r",hx,hy,4,5)
		oval("f",hx,hy-1,4,4)
		stamp(hx,hy-8,["...f","..pf","..fpr",".ffpr",".fffr","ffffr"],j)
		stamp(hx,hy-7+(2 if f==6 else 0),["...r","..fr",".fffr","ffffp","ffffp"],-j)
		b("p",hx-2,hy,2)
		b("w",hx-3,hy-1)

func wisp() -> void:
	# A little reading lamp jelly. Tendrils wave at different phases.
	var x := reach
	var y := bounce*2
	for j in range(-2,3):
		for i in range(10-abs(j)):
			var u := x+4*j+roundi(sin(i*0.59+flutter*0.73+j)*1.7)
			b("T",u-1,y+i,3)
			b("t",u,y+i,2)
			if i>3: b("a",u,y+i)
	oval("B",x,y-3,10,8)
	oval("T",x,y-4,10,7)
	oval("t",x,y-5,10,7)
	oval("a",x,y-6,9,6)
	oval("A",x-3,y-9,4,2)
	b("w",x-5,y-10,4)
	b("w",x-7,y-8)
	oval("t",x+1,y-3,7,5)
	oval("T",x+1,y-3,6,4)
	for j in [-1,1]:
		eye(x+j*3,y-5,2,3,"l")
		b("Q",x+j*4,y-2,2)
	for i in range(-2,3):
		oval("B",x+5*i,y+1,2,2)
		oval("C",x+5*i,y,2,2)
		oval("i",x+5*i,y-1,1,1)
	gleam(x+3,y+3+flame,"L")
	gleam(x-12,y-7-flame,"C")
	if f==6: gleam(x+12,y-4)

func sentinel() -> void:
	# The library's ancient brass diving suit.
	var x := reach/2
	var y := bounce
	for j in [-1,1]:
		stamp(j*5-3,6+mini(j*step*3,0),["Yyyyyo","YyYYyo","TTttTT","BBTTTBB","2223322","1111111"])
	oval("B",x,y+3,10,7)
	oval("T",x,y+3,9,6)
	oval("t",x,y+3,7,5)
	b("Y",x-8,y+5,17,2)
	b("y",x-8,y+5,17)
	stamp(x-2,y+3,[".yyy","ylLly","ylaly","yltly",".YYY"])
	for j in [-1,1]:
		var u:int = x+j*12
		var v:int = y+step*j*2-(6 if f==5 else 0)+(4 if f==6 else 0)
		oval("Y",u,v,4,6)
		oval("y",u,v-1,4,5)
		oval("l",u-1,v-3,2,2)
		b("w",u-2,v-4,2)
		oval("0",u,v+5,5,5)
		oval("1",u,v+4,5,4)
		b("2",u-4,v+2,9,4)
		b("C",u-4,v+2,9)
		for i in [-1,1]: b("0",u+i*2,v+4,1,4)
	b("Y",x-3,y-16,7,5)
	b("l",x-2,y-16,5)
	b("t",x-1,y-15,3,3)
	oval("D",x,y-5,10,9)
	oval("Y",x,y-6,10,8)
	oval("y",x,y-7,9,7)
	oval("l",x-2,y-9,6,4)
	b("L",x-4,y-12,5)
	oval("D",x+1,y-5,8,6)
	oval("y",x+1,y-5,7,6)
	oval("T",x+1,y-5,6,5)
	oval("B",x+1,y-4,6,4)
	for j in [-1,1]:
		eye(x+1+j*3,y-6,2,3,"p" if f==5 else "a")
		b("Y",x+1+j*8,y-5,2,2)
	b("i",x-2,y-9,3)

func comet() -> void:
	var x := reach
	var y := bounce
	# A tiny star with a superheated tail and two trailing cinders.
	for i in 14:
		var v := y-8+roundi(0.77*i+sin(i*0.5+flutter)*1.85)
		var u := x-15+i
		oval("r",u,v,2,2+i/4)
		oval("f",u+1,v,2,1+i/4)
		oval("y",u+1,v,1,i/4)
	var points := [Vector2i(0,-1), Vector2i(-1,-1), Vector2i(1,-1), Vector2i(1,1), Vector2i(-1,1)]
	for v:Vector2i in points:
		for i in 6:
			var px := x+v.x*(5+i)
			var py := y+v.y*(5+i if !v.x else (2+i if v.y==1 else 1+i/3))
			oval("o",px,py,5-i,5-i)
			oval("y",px,py,4-i if i<5 else 0,4-i if i<5 else 0)
	oval("l",x,y,8,8)
	oval("L",x,y-2,7,5)
	for j in [-1,1]:
		eye(x+1+j*3,y-2)
		b("p",x+j*5,y+1,3)
		b("Y",x+1+j*3,y-3,2)
		b("Y",x+1+j*4,y-4,2)
	b("Y",x,y+2,3)
	if f==6:
		oval("K",x+1,y+3,3,2)
		b("r",x,y+4,3)
	gleam(x-10,y-10-flame,"l")
	b("O",x-14,y+2+flame,2,2)

func oracle() -> void:
	var x := reach/2
	var y := bounce*2
	for j in [-1,1]:
		var wy := y-10+flutter
		stamp(x+j*6,wy,[".........i","........wi","......wwi4","...iwwii4","..iwwii4.i",".iwwwi4ii","iwwiiii44","wwiiii4.i","wiii4iii","iii44i4","ii4.i4","44.44"],j)
		stamp(x+j*3,y+2,["..n","..Nn",".mnn","mNn","mn","m","Mn",".m"],j)
	oval("M",x,y,8,7)
	oval("m",x,y-1,8,6)
	oval("y",x,y-1,7,6)
	oval("w",x,y-1,6,5)
	if shut:
		b("q",x-5,y-1,11)
	else:
		oval("P",x+1,y-1,4,5)
		oval("q",x+1,y-2,4,4)
		oval("#",x+1,y-1,2,4)
		b("w",x+2,y-3,2,2)
		b("Q",x,y+1)
	for j in [-1,1]:
		stamp(x,y-13,[".l....l","ll...yl","yy..yl","ly.yy","llyylY","YlyY"],j)
		gleam(x+j*8,y+5+flame,"Q")
	b("l",x,y+5,1,3)
	gleam(x,y+9,"l")

func titan() -> void:
	var x := reach/2
	var y := bounce
	for j in [-1,1]:
		var u:int = x+j*5
		stamp(u-4,4+mini(step*j*3,0),["..1M11M","..00mmM","..MMnmM",".mnnNnnm",".1100MMm","11111MMM","00M000MM","0000MMMM"])
	oval("k",x,y,10,9)
	oval("M",x,y-1,9,9)
	oval("0",x,y-2,9,8)
	for j in [-1,1]:
		var u:int = x+j*12
		var v:int = y+step*j*2-(6 if f==5 else 0)+(3 if f==6 else 0)
		stamp(u,v-10,["...m","..nm",".nmm","nmmM","nmmM","mMM"],j)
		oval("k",u,v-2,5,6)
		oval("1",u,v-3,5,5)
		oval("2",u,v-6,4,2)
		b("N",u-2,v-7,4)
		b("n",u-3,v+1,7,2)
		oval("k",u,v+6,5,5)
		oval("M",u,v+5,5,4)
		b("m",u-4,v+3,9,2)
		b("q",u-4,v+4,9)
		for k in [-1,1]:
			b("k",u+k*2,v+5,1,4)
			b("n",u+k*2,v+5)
		stamp(x+j*4,y-16,["....l","...ly","..lyy",".lyyY","lyyY","yyY"],j)
	oval("M",x,y-6,8,7)
	oval("1",x,y-7,8,6)
	oval("0",x,y-6,8,5)
	oval("#",x,y-5,7,4)
	for j in [-1,1]:
		eye(x+j*4,y-6,3,2,"l" if f==5 else "q")
		stamp(x+j,y-7,["...yyyl","yyyyyY","YY"],j)
	gem(x,y+4,"MmnN")

func leviathan() -> void:
	# Duke Inkwell. His eight arms guard the last surviving book of spells.
	var x := reach
	var y := bounce
	for j in [-1,1]:
		for arm in 3:
			var lift:int = (7 if f==5 else 3 if f==6 else 0)
			var length := 33-arm*5
			for i in length:
				var u := float(i)/(length-1)
				var angle:float = u*4.2+arm*1.27+flutter*0.18
				var px:int = x+j*(5+i+roundi(2.5*sin(angle)))
				var py:int = y+8+roundi(9.5*sin(angle)+u*(arm*14-14-lift))
				var r := 7-floori(5.0*u)
				oval("B",px,py,r,r)
				oval("T",px,py-1,r,r-1)
				oval("t",px,py-2,r-1,r-1)
				b("a",px,py-r-1,2)
				if i%4==1:
					oval("q",px,py+r-2,2,2)
					oval("Q",px,py+r-3,2,1)
				if i==length-1:
					b("A",px-1,py-3,2)
		var fx:int = x+j*17
		stamp(fx,y-19+flutter,[
			"...........CC",
			".......CCCCa",
			"....CCaaaat",
			".CCaaaaatt",
			"iaaaatttt",
			"aaaattTT...C",
			"aattTTTCCCa",
			"ttttaaaaat",
			"Taaaaaat",
			"ttaattt",
			"tttTT",
			"TTT"
		],j)
	oval("B",x,y,21,17)
	oval("T",x,y-5,22,21)
	oval("t",x,y-8,22,20)
	oval("a",x,y-11,21,17)
	oval("C",x,y-15,19,13)
	oval("i",x-2,y-19,14,8)
	oval("w",x-8,y-21,4,2)
	b("w",x-13,y-18,3)
	b("i",x+11,y-15,4,2)
	for j in [-1,1]:
		for i in 3:
			var dx:int = x+j*(18+i%2*2)
			var dy:int = y-7+i*4
			oval("t",dx,dy,2,2)
			oval("a",dx,dy+1,1,1)
		var ex:int = x+2+8*j
		var ey := y-6
		oval("T",ex,ey+1,8,8)
		oval("Y",ex,ey,8,8)
		oval("l",ex,ey,8,7)
		oval("B",ex,ey,7,6)
		oval("T",ex,ey+1,6,5)
		oval("#",ex,ey,5,5)
		if shut:
			b("l",ex-3,ey,7)
		else:
			oval("y",ex+1,ey,3,4)
			oval("l",ex+1,ey-1,2,3)
			b("#",ex+1,ey-2,1,6)
			b("w",ex+1,ey-2,2,2)
		b("i",ex-5,ey-3,2,2)
		b("w",ex-4,ey-4,2)
		for i in 5:
			b("T",ex+j*(2*i-3)-1,ey-7-i,3,2)
			b("w",ex+j*(2*i-3)-1,ey-8-i,3,2)
	b("y",x,y-7,5,2)
	b("L",x,y-7,4)
	oval("B",x+2,y+3,6,4)
	if f in [5,6]:
		oval("#",x+2,y+3,5,4)
		oval("q",x+2,y+5,3,2)
	for j in [-1,1]:
		# Twin curling moustaches.
		for i in range(20,0,-1):
			var py := y+roundi(4.0*sin(i*0.22)+flutter*0.19)-1
			var px:int = x+2+j*i
			var r := 4-i/6
			oval("B",px,py+1,r,r)
			oval("4",px,py,r,r)
			oval("w",px,py-1,r,r-1)
	# Top hat with a coral plume and pearl clasp.
	oval("B",x-4,y-25,14,4)
	oval("0",x-4,y-26,14,3)
	b("k",x-13,y-36,19,11)
	b("0",x-12,y-36,16,9)
	b("1",x-11,y-36,4,9)
	oval("1",x-4,y-36,10,3)
	oval("2",x-5,y-37,8,1)
	b("Y",x-13,y-32,19,4)
	b("l",x-13,y-32,19,2)
	stamp(x-18,y-40,["...p..p","..pr..r.f",".fpr.r..r",".r.r.rffr",".r.fffff","pf.rf","rf.rf","rffff","..rrr","...rr"])
	gem(x+1,y-29,"Ttaw")
	# A gilded, open tome hovering between two smaller arms.
	var book_y := y+10-(6 if f==5 else 0)
	for j in [-1,1]:
		for i in 15:
			var px:int = x+i*j
			var py := book_y-roundi(sin(i*0.20)*2)
			b("K",px,py,1,13)
			b("r",px,py+2,1,10)
			b("Y",px,py,1,10)
			b("s",px,py,1,8)
			b("S",px,py,1,7)
			b("w",px,py,1,3)
			if i in [3,4,5,7,8,9,10,11]:
				b("d",px,py+2)
				b("d",px,py+4)
		var u:int = x+j*16
		oval("T",u,book_y+8,5,6)
		oval("t",u,book_y+7,5,5)
		oval("a",u,book_y+6,4,3)
		b("A",u-3,book_y+5,3)
	b("Y",x,book_y,1,10)
	b("r",x+7,book_y+5,1,15)
	b("R",x+8,book_y+5,1,15)
	if f==5:
		for i in 3: gleam(x+i*9-9,book_y-3-i%2*2,"w")

func eclipse() -> void:
	# Star Eater. Huge patterned lunar moth wings flex during windup.
	var x := reach/2
	var y := bounce
	var flap := flutter
	for j in [-1,1]:
		var wx:int = x+17*j
		var wy := y+9+flap
		for i in 3:
			var tx:int = wx+(i+1)*6*j
			var ty:int = wy+10-i*5
			oval("M",tx,ty,4,6)
			oval("q",tx,ty-1,3,5)
			oval("l",tx,ty+2,2,2)
			oval("m",tx,ty-2,2,3)
		oval("P",wx+j*7,wy,15,12)
		oval("q",wx+j*7,wy-1,14,11)
		oval("M",wx+j*7,wy-2,13,10)
		oval("m",wx+j*7,wy-2,11,8)
		oval("N",wx+j*7,wy-2,8,6)
		oval("P",wx+j*7,wy-2,7,5)
		gleam(wx+j*7,wy-2,"l")
		# Scalloped upper wing with gold edging and an inlaid crescent.
		for i in 36:
			var px:int = x+j*(i+8)
			var py:int = y-9-roundi(sin(i*0.049)*(23.-flap))+maxi(0,i-30)*2
			var base:int = y+4-maxi(0,i-20)+roundi(1.4*sin(i*0.68))
			var h := maxi(2,base-py)
			b("M",px,py,1,h)
			b("q",px,py,1,mini(4,h))
			b("l",px,py,1,mini(2,h))
			if h>8:
				b("m",px,py+4,1,h-7)
				b("M",px,py+6,1,h-8)
			if h>15:
				b("0",px,py+9,1,h-14)
				b("n",px,base-5)
		var ex:int = wx+j*11
		var ey := y-13+flap
		oval("P",ex,ey,9,8)
		oval("q",ex,ey,8,7)
		oval("l",ex,ey,7,6)
		oval("M",ex+j*2,ey-2,6,6)
		gleam(ex+j*3,ey-2,"L")
		for i in 4:
			gleam(x+j*(19+i*5),y-12-i*4+flap,"Q")
		# Fanned antennae and tiny bells.
		for i in 17:
			var u:int = x+j*(5+roundi(pow(i*0.22,2.0)))
			var v:int = y-i-19
			b("Y",u-1,v,3)
			b("l",u,v)
		gem(x+j*17,y-35,"PqQw")
	oval("M",x,y+4,13,18)
	oval("m",x,y+4,12,17)
	oval("P",x,y+5,11,16)
	oval("q",x,y+7,10,13)
	for i in 3:
		var u := y+19-i*5
		oval("M",x,u,6+i*2,5)
		oval("m",x,u-1,6+i*2,5)
		b("N",x-4-i,u+2,8+2*i)
	for j in [-1,1]:
		for i in 3:
			var u:int = x+j*(12+i*3)
			var v:int = y+15-i*6+step*j-(5 if f==5 else 0)
			oval("M",u,v,4,5)
			oval("n",u,v-1,3,4)
			oval("N",u,v-2,2,3)
			gleam(u,v-3,"w")
	# A ruff of moon dust frames the shadow face.
	for i in 18:
		var angle := TAU*i/18.
		var u := x+roundi(16.*cos(angle))
		var v := y-8+roundi(14.*sin(angle))
		oval("m",u,v+2,5,6)
		oval("N",u,v+1,5,6)
		oval("Q",u,v-1,5,5)
		oval("w",u,v-2,4,4)
	oval("P",x,y-8,17,15)
	oval("q",x,y-9,16,14)
	oval("l",x,y-9,15,13)
	oval("M",x,y-9,14,12)
	oval("#",x,y-8,13,11)
	for j in [-1,1]:
		var ex:int = x+1+j*6
		if shut:
			b("q",ex-3,y-8,6)
		else:
			oval("P",ex,y-8,4,6)
			oval("q",ex,y-8,3,5)
			oval("l",ex,y-9,2,4)
			gleam(ex,y-9,"w")
		b("q",ex+j*2,y-3,3)
		b("w",ex+j*2,y-3)
		for i in 4:
			b("n",ex+j*(i*2-3)-1,y-13-i,3,2)
		gleam(x+j*9,y-18,"N")
	if f in [5,6]:
		oval("P",x+1,y-2,4,4)
		oval("#",x+1,y-2,3,3)
		gleam(x+1,y-1,"l")
	else:
		b("n",x,y-3,3)
	oval("y",x,y-24,7,7)
	oval("L",x,y-25,6,6)
	oval("M",x+1,y-27,6,6)
	gleam(x+1,y-28,"Q")
	gem(x,y+8,"PqQw")

# Equipment workshop. The same hilt designs are used in the hand poses
# and in the inventory, where the weapon is on display without the hand.
const Threads := [Color("a5aed1"),Color("8fd562"),Color("ac7bff"),Color("f68856"),
	Color("57e7ab"),Color("5ed9ff"),Color("a677e3"),Color("ff87b2"),
	Color("ffe475"),Color("a0eaff"),Color("9dde65"),Color("8884ce")]
const Enamel := "!@$%&*+="

func goods() -> int:
	var page := Image.create_empty(A.GOODS.x,A.GOODS.y,false,Image.FORMAT_RGBA8)
	var metals:Array = preload("res://combat/relics.gd").TINTS
	assert(metals.size()==A.FORMS)
	for i in A.HEROES.size():
		var id:String = A.HEROES[i]
		var tool:String = A.TOOLS[i]
		for form in A.FORMS:
			f=form
			dye(Threads[i] if form==0 else metals[form])
			for held in [false,true]:
				if held and form<A.METALS: continue
				cell=Image.create_empty(48,40,false,Image.FORMAT_RGBA8)
				origin=A.pivot(tool)
				weapon(tool,held)
				checked_outline()
				if held:
					page.blit_rect(cell,Rect2i(0,0,48,40),A.hand(id,form).position)
				else:
					var icon:=display_weapon(tool)
					page.blit_rect(icon,Rect2i(0,0,A.ITEM,A.ITEM),A.item(id,"weapon",form).position)
			cell=Image.create_empty(A.ITEM,A.ITEM,false,Image.FORMAT_RGBA8)
			origin=Vector2i(A.ITEM/2,A.ITEM/2)
			coat(id)
			checked_outline()
			page.blit_rect(cell,Rect2i(0,0,A.ITEM,A.ITEM),A.item(id,"armor",form).position)
	for supply in A.SUPPLIES:
		cell=Image.create_empty(A.ITEM,A.ITEM,false,Image.FORMAT_RGBA8)
		origin=Vector2i(A.ITEM/2,A.ITEM/2)
		sundry(supply)
		checked_outline()
		page.blit_rect(cell,Rect2i(0,0,A.ITEM,A.ITEM),A.item("",supply,0).position)
	return page.save_png("res://art/goods.png")

func checked_outline() -> void:
	assert(Rect2i(Vector2i.ONE,cell.get_size()-Vector2i(2,2)).encloses(cell.get_used_rect()))
	outline()

func dye(tone:Color) -> void:
	# Shift shadows toward indigo and highlights toward cream. The result
	# preserves value contrast even on the brightest gold and moon gear.
	var shadow := tone.darkened(0.4).lerp(Color("36134b"),0.37)
	var shine := tone.lightened(0.32)
	var shades := [Color("231736"),shadow.darkened(0.24),shadow,shadow.lerp(tone,0.53),
		tone,shine,shine.lerp(Color("fffbe3"),0.6),Color("fffdf4")]
	for i in shades.size(): palette[Enamel[i]]=shades[i]

func display_weapon(tool:String) -> Image:
	var atlas := Image.create_empty(A.ITEM,A.ITEM,false,Image.FORMAT_RGBA8)
	var angle := -PI/4.0
	if tool=="flask": angle=0.0
	if tool=="bow": angle=-PI/5.0
	var bounds := Rect2(cell.get_used_rect())
	var center := bounds.get_center()
	# Measure the rotated silhouette and center its visible pixels.
	var spin := Transform2D(angle,Vector2.ZERO)
	var extent := Rect2(Vector2.ZERO,Vector2.ZERO)
	for y in cell.get_height():
		for x in cell.get_width():
			if cell.get_pixel(x,y).a==0: continue
			extent=extent.expand(spin*(Vector2(x+0.5,y+0.5)-center))
	var zoom := 26./maxf(extent.size.x,extent.size.y)
	var middle := Vector2.ONE*A.ITEM*0.5
	var inverse := spin.inverse()
	for y in A.ITEM:
		for x in A.ITEM:
			var v := (Vector2(x+0.5,y+0.5)-middle)/zoom
			var point := Vector2i((center+inverse*(extent.get_center()+v)).floor())
			if bounds.has_point(point):
				atlas.set_pixel(x,y,cell.get_pixelv(point))
	return atlas

func enchant(tool:String) -> void:
	for y in cell.get_height():
		for x in cell.get_width():
			var pixel := cell.get_pixel(x,y)
			if pixel.a==0: continue
			var index := clampi(roundi(pixel.get_luminance()*7.),0,7)
			cell.set_pixel(x,y,palette[Enamel[index]])
	var i := A.TOOLS.find(tool)
	var pin:int = [5,3,12,11,12,10,3,5,12,12,5,12][i]
	var width:int = [3,4,3,7,4,2,2,4,7,4,4,3][i]
	for s in [-1,1]:
		var y:int = s*width
		match f:
			4: # Wind swept feathers
				for j in 3:
					b("%",pin-j*2-1,y+s*j,4)
					b("*",pin-j*2-2,y+s*j,3)
				b("=",pin-7,y+s*2,2)
			5: # Star pin
				gleam(pin,y+s*2,"+")
				b("=",pin,y+s*2)
				b("%",pin-1,y,3)
			6: # Climbing fire
				for j in 5:
					var x:int=pin-3+j
					b("r",x,y+s*(j%3),2)
					b("y",x,y+s*(j%3-1))
				b("f",pin+1,y+s*4)
				b("L",pin,y)
			7: # Scalloped wave tips
				for j in 6:
					b("$",pin-j,y+s*(j/2),2)
					b("&",pin-j,y+s*(j/2+1))
				gleam(pin-4,y+s,"+")
			8: # Paired leaves
				stamp(pin-2,y-2,["....&","..&*%","%&%$.","$$..."],s)
				b("h",pin-4,y)
			9: # Copper bell
				b("Y",pin-2,y,5)
				b("y",pin-1,y+s,3)
				b("O",pin,y+2*s)
				gleam(pin-1,y,"L")
			10: # Faceted crystal
				for j in 4:
					b("P",pin+j,y+s*j,2)
					b("*",pin+j,y+s*(j+1))
				b("=",pin+1,y+2*s)
			11: # Lunar blades
				b("2",pin-2,y,3)
				b("4",pin-4,y+s,4)
				b("i",pin-5,y+2*s,3)
				b("w",pin-6,y+2*s,2)
			12: # Night bat wings
				b("$",pin-1,y,3)
				for j in 5:
					b("%",pin-j,y+s*(j/2+1),2)
					b("&",pin-j,y+s*(j/2+2))
					if j%2==0: b("@",pin-j,y+s*(j/2))
			16: # Cherry blossoms
				stamp(pin-5,y-3,["..*..*.",".*+=*+*", "&+*l=+&", ".*lLl*.", "&+*y%+&",".*&.*&."])
				gleam(pin+2,y+2*s,"Q")
			17: # Violet constellations
				for j in 7:
					b("%",pin-j,y+s*(j/2),2)
				gleam(pin-6,y+s*3,"+")
				gleam(pin+1,y+s,"=")
	stamp(pin-2,-2,["..Y",".yly","ylLly",".yyY","..Y"])
	gleam(pin,0,"*")
	b("=",pin,0)

func coat(id:String) -> void:
	# The outside contour belongs to the hero. Metalwork, enamel,
	# shoulder fins and the embroidered chest seal belong to the find.
	var heavy:=id in ["knight","paladin","tempest","berserker"]
	var long:=id in ["mage","frost","druid","reaper","alchemist"]
	var half:=8 if heavy else 7
	b("!",-half,-9,half*2+1,14)
	b("$",-half+1,-9,half*2-1,13)
	for s in [-1,1]:
		stamp(s*5,-10,["&&&%", "*&%$@", "%&%$@"],s)
		for row in 9:
			var edge:=half-1-row/5
			b("%",s*edge,-6+row)
			b("&" if s==-1 else "%",s*(edge-1),-6+row)
		if heavy:
			stamp(s*7,-9,[".*++&","*&&&%%","&&%%$$@","%%%%$$@","$$@@@!","yllYY","$%@$","!@$$"],s)
			stamp(s*3,-6,["=*&","*&%","&%%","%$%","$$$","%%$","$%&","&&&","%%$","$@@"],s)
		else:
			stamp(s*6,-9,[".&&%","&&%%$","*%$$$@","&%$@@@","&%$$@@","%%$@@!","%$@@@!","%%$$@@","&%%$$@","yllyY"],s)
		if long:
			for j in 8:
				var width:=6+j/3
				b("!",-width,3+j,width*2+1)
				b("$",-width+1,3+j,width*2-1)
			for j in 7:
				var x:int=s*(4+j/3)
				b("&",x,3+j)
			b("y",-7,10,15)
			b("Y",-6,11,13)
		else:
			stamp(s*1,4,["%%&%$@","&%&%$@","$$%%$@","!@$%@","..@$"],s)
	b("D",-6,3,13,3)
	b("o",-5,3,11)
	b("Y",-2,3,5,3)
	b("l",-2,3,5)
	b("y",-2,4,4,2)
	b("L",-2,4,1,2)
	b("D",-1,4,3)
	# Neck seam and overlapping lapels.
	stamp(-4,-10,["%$@!!!@$%", "&%$!!!$%&", "*&%@@@%&*", "$*&%$%&*$", "@$*&%&*$@", "!@$*&*$@!"])
	match id:
		"knight":
			for s in [-1,1]:
				stamp(8*s,-9,["yLLy","lyYY"],s)
				stamp(7*s,0,["$%y","%&y","@$$"],s)
		"archer":
			stamp(-6,-13,["...%&&&%%", "..%&**&&&%","..&%$$%%$$@","@%%$!!!!!$$@","&%$@@@@@@@$%&","%$$@$%%&%%$%%","@$$@%%&**&%$@","!@@$&&&&%$@@!"])
			stamp(-11,-11,["H","eh","ghH","XheE","..ghE","...gh"])
			for j in 9: b("d",4-j,-6+j)
		"mage":
			for s in [-1,1]:
				stamp(2*s,-12,["...&&&","..&&*%","..%&%$","..&%$@",".&%$@","y%$@"],s)
				gleam(4*s,8,"L")
			b("Y",0,6,1,4)
		"berserker":
			for s in [-1,1]:
				stamp(3*s,-12,["...w..S", "..wSwwSs.",".wSSSSsSsw","SwwSSssSssu","sSSssusssuu","usssuuuUuUU","UuU.U..D.D."],s)
				stamp(s*4,4,[".YyY","....D","DdD..","oDddD","dDd.D","..D"],s)
		"druid":
			for s in [-1,1]:
				stamp(s*4,-11,[".......H",".....HHe","..eeHheg",".eHhehg","Xhhghg","ggXg...","Gg.."],s)
				stamp(s*2,7,["xegheg","hHhehH",".ghhG.","..gG.."],s)
			gleam(-7,-7,"L")
		"tempest":
			for s in [-1,1]:
				stamp(7*s,-13,["......i",".....iC","...iiCA","..iaat",".Caatt.","ityllY","aYlyYY","tYG.G"],s)
				stamp(s,5,["CCttt","taaTt","ttTT","..T"],s)
		"rogue":
			stamp(-7,-12,["....%%&&&&%%%","..$$&&&&&%%$@","%%&***&&%$@@!","$%&&&%%%$@@@!","!@@$$$$@@@!!","..!!!!!!"])
			for j in 9:
				b("D",4-j,-6+j,3)
				b("U" if j%2==0 else "d",4-j,-6+j)
			stamp(-11,1,[".YyyY","YlyyyD","dyDDdD","ddDDDD",".DDD."])
		"bard":
			for s in [-1,1]:
				stamp(1*s,-11,[".....ww","...wwSSw","wwwwwSSS","SSSSsSu","ssuus",".Uu"],s)
				b("l",s*4,6)
			stamp(6,-7,[".lly",".yy","..l","..Y","..l","..l",".yy","yly"])
		"paladin":
			for s in [-1,1]:
				stamp(s*7,-13,["......w",".....ww","...ww4w","..ww443",".ww44w.","w4413..","Yyyw...","ylly"],s)
				b("l",7*s,-3,1,6)
			stamp(-3,5,["yyyyyyy","YyLLlyY","YyylyyY",".YylyY.","..YlY..","...Y..."])
		"frost":
			for s in [-1,1]:
				stamp(s*2,-12,["...i....w","...wi..iC","..iwC.iiC","..iwiCiCb","iwiwiiiC.","CiCwCCC..","..CCC..."],s)
				stamp(s,7,["iCiiiiCC","iwCiwCii","CCiCCiCC","..C..iC.",".....C.."],s)
		"alchemist":
			b("S",-4,-5,9,13)
			b("u",-4,6,9,3)
			b("U",-5,9,11)
			b("D",-7,1,15,3)
			b("d",-7,1,15)
			for i in 3:
				var x := -5+4*i
				stamp(x,0,[".yd.",".i3.","iww3","4443","3332",".22."])
				b(["r","h","c"][i],x,3,4,2)
				b("i",x+1,3)
		"reaper":
			for s in [-1,1]:
				for j in 3:
					var top:int=8+j%2
					stamp(s*(j*3+1),top,["@$%","!@$","..$","..%"],s)
				stamp(6*s,-11,["....aa","...aA.","..aa..",".aa..",".t...","t...."],s)
				stamp(s*3,-5,["...1",".14",".4","1"],s)
	# A large gold winged collar marks relic gear at a glance.
	if f==3:
		for s in [-1,1]:
			stamp(s*5,-12,["........L",".......Ll",".....Lll.", "...LlllyL","..LlyyLly",".LlyLlyY","yLlyYY..","yyY....."],s)
			gleam(9*s,-9)
	badge()

func badge() -> void:
	match f:
		0: stamp(-2,-4,[".yyy","YyLyy","dylyY",".YYY"])
		1: stamp(-3,-5,["...+...","*..+..*",".*+w+*.","..=w=..",".*+w+*.","*..+..*","...+..."])
		2: stamp(-3,-5,[".**.**.","*=***=&","***w**&",".**&&%.","..&&%..","...%..."])
		3: stamp(-4,-6,["....L","...LlL","..LlAll",".LlaCalL","LlaCwCalL",".ylaCaly","..Ylaly","...Yly","....Y"])
		4: stamp(-3,-4,["....**.","*==**.*","...***.","******.","...%**."])
		5: stamp(-3,-5,["...*...","...*...","&**=**&",".*===*.","..&*&..",".&...&."])
		6: stamp(-3,-6,["...y...","...ly..","..yll.y",".yllyyy","ylLLylY","YlLLlyY",".YylyY."])
		7: stamp(-3,-4,["..=**..",".*%....","*%..=**","*%.*%..",".**%..*","...***."])
		8: stamp(-3,-4,["....***","..**==&",".**==&.","&*==%..","&==%...","=%....."])
		9: stamp(-3,-5,["...L...","..Lll..",".Lylyy.",".lyyYY.",".lyyYY.","Lllllly","...l..."])
		10: stamp(-3,-5,["...=...","..*=&..",".*==&%.","*===&%$",".*=&&%.","..*&%..","...&..."])
		11: stamp(-3,-5,["..***..",".**....","**.....","**.....","**....*",".****&.","..***.."])
		12: stamp(-3,-5,["*.....*","&*...*&","%**.**%","%&*=*&%","..&*&..","...%..."])
		13: stamp(-3,-5,[".*...*.","&=*.*=&","%+*.*+%","$%*=*%$",".%&*&%.","...%..."])
		14: stamp(-3,-6,["....L..","...Ll..",".y.yl.y",".lyLyyl","ylLLlyY","YlLLyYY",".YyyYY."])
		15: stamp(-4,-5,["=.......=","*+..L..+*","&*+LlL+*&",".&*lll*&.","..%&y&%..","...%Y%..."])
		16: stamp(-3,-5,["..*..*.",".*+=*+*","&+*l=+&",".*lLl*.","&+*y%+&",".*&.*&."])
		17: stamp(-3,-5,["..+++..",".*.$.*.","+.$%$.+","+=%w%=+","*.$%$.*",".&.$.&.","..&&&.."])

func sundry(slot:String) -> void:
	match slot:
		"potion":
			oval("2",0,3,9,9)
			oval("i",0,2,8,8)
			oval("C",0,3,8,7)
			b("4",-4,-8,9,6)
			b("w",-3,-8,2,6)
			b("3",3,-8,2,6)
			b("T",-6,-10,13,3)
			b("i",-6,-10,13,2)
			b("d",-4,-13,9,4)
			b("O",-4,-13,8,2)
			b("o",-2,-11,4,2)
			b("y",-4,-5,9,2)
			oval("R",0,4,7,6)
			oval("r",-1,3,6,6)
			oval("f",0,0,7,2)
			b("p",-4,-1,8)
			stamp(-3,1,["..SS..","..SS..","SSwwSS","SSwwSS","..SS..","..SS.."])
			gleam(-6,-1)
			b("p",5,4)
		"whetstone":
			for i in 9:
				b("1",i-12,4-i,17,8)
				b("2",i-12,4-i,16,6)
				b("4",i-12,4-i,15,3)
			for i in 10:
				b("3",i-12,4-i,14)
				b("i",i-12,3-i,13)
				b("A",i-12,2-i,12)
				b("4",i-12,1-i,11)
				b("w",i-12,1-i,2)
			b("t",-9,6,9,3)
			b("a",-8,6,7)
			for j in 3:
				b("1",3+j*2,5-j*2,2,3)
			gleam(-9,1)
			gleam(6,-8,"a")
			gleam(9,-11)
		"rivet":
			b("1",-5,-5,11,15)
			b("2",-4,-5,8,15)
			b("4",-3,-5,3,15)
			for i in 3:
				b("0",-5,2+i*3,11)
				b("3",-4,1+i*3,7)
			oval("Y",0,-4,10,6)
			oval("o",0,-6,10,5)
			oval("l",0,-7,9,5)
			oval("y",1,-7,8,4)
			stamp(-5,-10,["..OyyyyyO", ".OyyyyyyY", "OyyYYYLYYY","YyylyYyyyY","YyyyLYYYyY",".YyyyyyyY","..YyyyyY"])
			gleam(-6,-8)
			gleam(9,3,"h")
			gleam(11,-1,"a")

# Three alternative weapon families for each class. The grip is always
# at (0,0) and +X follows the direction of attack, even for left-handed art.
func shaft(tip:int,butt:int=-5) -> void:
	b("D",butt,-1,tip-butt,3)
	b("o",butt,-1,tip-butt)
	b("d",butt,0,tip-butt)
	for x in [butt,tip-2]:
		b("y",x,-2,2,5)
		b("L",x,-2,1,3)
		b("Y",x,1,1,2)

func blade(x:int,length:int,half:int,taper:int) -> void:
	for i in length:
		var width:=mini(half,(length-1-i)*half/taper)
		b("$",x+i,-width,1,width*2+1)
		b("*",x+i,-width,1,width)
		b("=",x+i,-width)
		if width>0: b("&",x+i,0)
		if width>1 and i<taper: b("%",x+i,1)
		if i==length-1: b("=",x+i,0)

func crystal(x:int,y:int,r:int) -> void:
	oval("!",x,y,r,r)
	oval("$",x,y-1,r-1,r-1)
	oval("%",x-1,y-1,r-2,r-2)
	oval("&",x-1,y-2,r-3,r-3)
	gleam(x-2,y-3,"=")
	b("+",x+2,y+2,2)
	b("*",x+3,y+1)

func chain(x:int,links:int) -> void:
	for i in links:
		if i%2==0:
			stamp(x+3*i,-1,["3443","2!!1","2232"])
		else:
			b("4",x+3*i,0,4)
			b("2",x+3*i,1,4)

func armory(tool:String) -> void:
	match tool:
		"sword":
			match f:
				13: # Short sword with a thick shoulder and jade hilt.
					shaft(5)
					blade(5,9,2,5)
					stamp(2,-4,["Ly",".ly","..L","..y",".yaA","..Y","..Y",".yy","ly"])
				14: # Two-handed blade with a central fuller.
					shaft(6,-9)
					blade(6,19,4,8)
					b("%",7,-1,11,2)
					b("$",7,0,10)
					for s in [-1,1]:
						for j in 7:
							b("Y",4-j/3,s*j,3)
							b("l",4-j/3,s*j)
						b("L",1,7*s,3)
					gem(6,0,"RrfL")
					gleam(14,-4)
				15: # Rapier with a cup guard and looped knuckle bow.
					shaft(5)
					blade(5,19,1,5)
					stamp(-5,-4,[".......Yly","........ylL","........Yyl", ".........yl",".........yy",".........yy","........Yyy","ly.....yyYl",".lyyyyyY...","..YYYY..."])
					b("c",4,-1,1,3)
		"bow":
			match f:
				13,15: # Longbow and a recurved short hunting bow.
					var span:=16 if f==13 else 9
					for s in [-1,1]:
						for j in range(0,span+1):
							var u:=float(j)/span
							var x:=3-roundi(9.*u*u)
							if f==15: x+=maxi(0,j-7)*3
							b("S",-8+j*4/span,j*s)
							b("$",x,j*s,3)
							b("&",x+2,j*s,2)
							if j==span or j==span-1 or j==4: b("y",x,j*s,4)
						b("L",-4,s*span,3)
					b("D",2,-2,3,5)
					b("l",4,0)
					if f==15:
						b("O",-6,0,19)
						stamp(10,-2,["l","lyy","llll","lyy","l"])
						for s in [-1,1]: b("r",-9,s,4)
				14: # Crossbow stock, tension cords and steel quarrel.
					shaft(11,-7)
					stamp(-7,1,["DDdddyY","DDddyY","DddY","DD"])
					for s in [-1,1]:
						for j in 10:
							var x:=8-j*j/15
							b("4",j/3,j*s)
							b("$",x,j*s,3)
							b("*",x+1,j*s)
						b("l",2,s*9,3)
					b("1",3,-1,13,3)
					b("w",3,-1,13)
					stamp(14,-2,["3","34","3iw","23","2"])
		"staff":
			match f:
				13: # Leather spellbook with twinkling runes.
					b("D",1,-8,13,17)
					b("S",1,-7,12,15)
					b("U",2,6,11)
					b("$",1,-8,12,14)
					b("&",2,-7,10,12)
					b("@",3,-6,8,10)
					b("%",2,-7,1,12)
					for x in [1,11]:
						for y in [-8,4]:b("l",x,y,2,2)
					stamp(4,-5,["...*","..*+*","..*+*",".*+=+*","**===**",".*+=+*","..*+*","...*"])
					b("r",9,7,2,4)
				14: # Gilded orb on a little fork.
					shaft(6)
					crystal(11,0,7)
					for s in [-1,1]:
						for i in 6:b("y",4+i/2,i*s,2)
						b("l",6,s*6,4)
						b("L",8,s*7,4)
					gleam(11,0,"L")
				15: # Seven-pointed wand.
					shaft(11,-4)
					b("*",4,0,10)
					stamp(9,-5,[".....L","....LlL","....Lll","lLllLllLlll",".LlLwwwllY","..llwlwly","...ylwly","..yllylly","..ylY.Yly",".ly.....yl"])
		"axe":
			match f:
				13: # Hand axe.
					shaft(12)
					stamp(5,-8,["..=+**+==+","..**&**++","..&&%&&*",".&%%$%&*",".&%$%&*","...$%&*","...yyl","..yLLlyy","..YlyyYY","..YyyyyY","..$%&&"])
				14: # Great axe.
					shaft(18,-9)
					for s in [-1,1]:
						for i in 11:
							var w:=4+i*i/16
							b("$",13-w,i*s,w*2+1)
							b("&",14-w,i*s,w)
							b("*",13-w,i*s,2)
							if i>8:b("+",13-w,i*s,w*2+1)
						b("=",3,11*s,4)
						b("=",20,11*s,4)
						b("Y",12,2*s,3)
					gem(13,0,"RrfL")
				15: # War pick.
					shaft(16,-7)
					for j in 12:
						var x:=10-j*j/19
						b("$",x,-j,maxi(2,7-j/2))
						b("+",x,-j,2)
					b("Y",10,-2,6,5)
					stamp(10,3,["%%%%&","&&&&&","**+++","++++++"])
					gleam(12,0,"L")
		"wand":
			match f:
				13: # Spiny flowering branch.
					shaft(13,-4)
					for j in 9:
						b("G",6+j,-j/2,4)
						b("&",6+j,-j/2,2)
						b("g",11+j,j/3)
					for j in 3:
						stamp(4+5*j,-5,["...H","..h",".gh","hgh","ggg","Gg"])
					stamp(8,1,["ghh..ghh",".hHh..ghh","..he....h","....E"])
					gleam(17,-5,"Q")
				14: # Sunflower.
					shaft(13)
					for i in 12:
						var v:=Vector2i((Vector2.from_angle(i*PI/6.)*6.).round())
						oval("o",12+v.x,v.y,2,2)
						oval("l",12+v.x,v.y-1,1,2)
					oval("D",12,0,5,5)
					oval("Y",12,-1,4,3)
					for i in 3: b("O",10+i*2,-2+i%2)
					stamp(1,2,[".ghhH","GhgH","hhH","h"])
				15: # Crystal sphere in a bed of leaves.
					crystal(8,0,7)
					stamp(2,-8,[".ehH","..gheHE","..GghhHhh","..GggGH"])
					stamp(1,3,["GghH...xgghhHE",".GghhhEhhehH","..GgGghhH","....ghH"])
					gem(9,0,"BGaw")
		"spear":
			match f:
				13: # A long, weighted javelin.
					shaft(14,-12)
					b("t",-10,0,22)
					for s in [-1,1]:
						for i in 4: b("*",-10-i,i*s,3)
					blade(13,12,2,10)
					b("$",13,-2,2,5)
					gleam(17,-1)
				14: # Halberd.
					shaft(18,-10)
					blade(15,10,1,7)
					for j in 9:
						var w:=4+j*j/16
						b("$",13-w,-j,w*2)
						b("&",13-w,-j,w)
						b("=",13-w,-j)
						if j>6:b("+",13-w,-j,w*2)
					for j in 8:
						b("*",11+j/2,j,maxi(2,6-j/2))
						b("=",11+j/2,j)
					gem(13,0,"RrfL")
				15: # Trident.
					shaft(12,-10)
					for s in [-1,1]:
						for j in 7:
							b("y",9+j/2,j*s,2)
							b("*",10+j/2,j*s)
						blade(13,9,1,4)
						stamp(12,6*s-1,["***+++","&&&**+=","%%%&&&"])
						b("y",16,4*s,2)
					blade(10,15,1,5)
					gleam(9,0,"L")
		"dagger":
			match f:
				13: # Stiletto with an open pommel ring.
					shaft(5,-4)
					blade(5,13,1,5)
					b("$",3,-4,1,9)
					for s in [-1,1]: b("*",2,4*s,3)
					stamp(-8,-2,[".*&&.","*&..&","&..$$","%...$",".%$$."])
				14: # Crooked kukri.
					shaft(4,-4)
					stamp(3,-5,["........+==+","......++****=","....+***&&&&+",".++****%&&&*","+*&%%%%$$%&","+*$@@@$$%", "ly..@@@","yY"])
					b("y",3,-2,1,5)
				15: # Four-pointed throwing star.
					for j in 8:
						var w:=mini(4,(8-j)/2)
						for s in [-1,1]:
							b("$",7-w,j*s,2*w+1)
							b("&",7-w,j*s,w+1)
							b("*",7-w,j*s)
							b("$",7+j*s,-w,1,2*w+1)
							b("+",7+j*s,-w,1,w+1)
					oval("Y",7,0,3,3)
					oval("l",7,0,2,2)
					oval("!",7,0,1,1)
		"lute":
			match f:
				13: # Flute.
					shaft(18)
					b("G",-3,0,20,3)
					b("&",-3,-1,19,2)
					b("+",-3,-2,19)
					for x in [4,7,10,13]:
						b("!",x,-1,2,2)
						b("%",x+1,-1)
					b("y",14,-2,1,5)
					stamp(14,3,["qYq","qQQ","PqP","q.q"])
				14: # Harp.
					for i in 5:
						b("L",4+i*2,-5,1,10-i)
					for j in 11:
						b("$",j+3,6-j/2,3)
						b("*",j+3,5-j/2,2)
					stamp(1,-9,["...........lLy","..ly.....ylyyy",".lylyyyyyyYYlL","ylYYYYYYY..YYl","yy.........yy.","yY.........ly","yl.........ly","yl.........ly","yl.........lY","yl.........Y.","yl","yl","yl","yl","yyl",".lyyy"])
					gleam(13,-7)
				15: # Golden horn.
					for j in 17:
						var w:=1+(j*j)/44
						b("$",j,-w,1,2*w+1)
						b("&",j,-w,1,w+1)
						b("=",j,-w)
					oval("y",16,0,3,8)
					oval("Y",17,0,2,6)
					b("D",17,-4,1,9)
					stamp(3,2,["y....ly","l....yY","ly..yy", ".lyly",".YYY"])
					b("Y",-3,-1,5,3)
					b("l",-3,-1,5)
		"hammer":
			match f:
				13: # Spiked morning star.
					shaft(13)
					for i in 8:
						var v:=Vector2i((Vector2.from_angle(i*PI/4.)*6.).round())
						gleam(12+v.x,v.y,"*")
					oval("$",12,0,5,5)
					oval("%",12,-1,4,4)
					gem(12,0,"GtaA")
					gleam(10,-3)
				14: # Slab maul.
					shaft(18,-9)
					b("$",8,-11,13,23)
					b("%",9,-11,10,19)
					for s in [-1,1]:
						var y:int=s*10
						b("$",7,y-2,15,5)
						b("*",7,y-2,15,2)
						b("=",8,y-2,12)
						b("Y",8,7*s,13)
						b("y",8,6*s,13)
					b("y",17,-7,2,15)
					b("y",9,-7,2,15)
					gem(14,0,"RrfL")
				15: # Flail on a chain.
					shaft(7)
					chain(6,4)
					for s in [-1,1]:
						gleam(22+6*s,0,"*")
						gleam(22,6*s,"*")
					oval("$",22,0,5,5)
					oval("&",22,-1,4,4)
					gleam(20,-2)
					b("Y",21,1,3)
		"scepter":
			match f:
				13: # Ice wand.
					shaft(11,-3)
					b("t",-3,0,14)
					stamp(8,-5,["...=..","...*+","..&**...+=","..%**&++*","..$&**&$$$$","%&&===++***==","..$&**&$$$$","..%**&++*","..&**...+=","...*+","...="])
					gleam(13,0)
				14: # Frozen orb.
					crystal(9,0,8)
					for i in 6:
						var dir:=Vector2.from_angle(PI/3.*i+PI/6.)
						for j in 8:
							var p:=Vector2i((dir*j).round())
							b("i",9+p.x,p.y,2)
						for s in [-1,1]:
							var end:=Vector2i((dir.rotated(s*0.29)*6.).round())
							b("C",9+end.x,end.y,2)
					gleam(9,0)
				15: # Ice spear.
					shaft(13,-10)
					b("C",-8,-1,19)
					blade(12,14,3,13)
					for s in [-1,1]:
						for j in 6:
							b("C",8+j,s*j,3)
							b("i",10+j,s*j)
					gleam(13,0)
		"flask":
			match f:
				13: # Stoppered vial.
					b("Y",3,-9,6,4)
					b("O",3,-9,5,2)
					b("3",2,-6,8,14)
					b("4",2,-6,7,13)
					b("i",1,-7,10,2)
					b("$",3,-2,6,9)
					b("&",3,-2,6,7)
					b("*",3,-2,6)
					b("w",3,-5,1,8)
					b("i",6,2,2)
					b("i",5,4)
				14: # Powder keg.
					oval("D",7,1,8,10)
					for i in 5:
						b("d",i*3,-7,2,16)
						b("o",i*3,-7,1,13)
					for s in [-1,1]:
						b("1",-1,s*5-1,16,3)
						b("4",0,s*5-1,14)
						b("3",2,s*5,1)
						b("3",11,s*5,1)
					b("Y",1,-9,12,2)
					b("O",2,-9,10)
					stamp(6,-13,["...o","..ld",".ly","ly"])
					gleam(10,-13,"l")
					gem(7,0,"RrfL")
				15: # Bent-neck retort.
					oval("3",7,2,7,7)
					oval("4",7,1,6,6)
					b("4",5,-8,5,6)
					for j in 11:
						b("C",8+j,-9+j/2,2,4)
						b("i",8+j,-9+j/2,2,2)
					b("w",6,-8,1,8)
					for j in 8:
						var w:=6-j*j/10
						b("$",7-w,j,2*w+1)
						b("&",7-w,j,2*w)
					gleam(4,0)
					b("L",9,3,2)
					b("y",18,0,2,3)
		"scythe":
			match f:
				13: # Sickle.
					shaft(10,-4)
					stamp(7,-3,["..**+++", ".&&**++=","y%$%&&*++","lY..$%&&*+","y....$%&&*","......$%&*","......$%&*","......%&*",".....%&*","....%&*","..+&**",".++"])
				14: # Great scythe.
					shaft(19,-11)
					for j in 17:
						var x:=14+j*(12-j)/9
						var w:=8-j/2
						b("$",x,-3+j,w)
						b("%",x+1,-3+j,w-1)
						b("+",x+w-1,-3+j)
					gem(15,0,"RrfL")
					for s in [-1,1]:gleam(17+s*3,-4,"=")
				15: # Chain hook.
					shaft(7,-4)
					chain(6,4)
					stamp(15,-4,["....*++=", "...*&&%*=","..*&$$%%*=",".*&$...%&*","y&$.....%*",".l......%*","....+...&*","....*+..&+","....&*&*&",".....%&&","......%"])
