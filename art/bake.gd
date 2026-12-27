extends SceneTree
## The ink workshop. Run godot --headless --script art/bake.gd to repaint cast.png.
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
	for key in PAINT:
		palette[key] = Color(PAINT[key])
	book = Image.create_empty(A.SHEET.x, A.SHEET.y, false, Image.FORMAT_RGBA8)
	for kind in A.ROWS:
		for frame in range(A.FRAMES if !A.TOOLS.has(kind) else 1):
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
			outline()
			book.blit_rect(cell, Rect2i(Vector2i.ZERO,r.size),r.position)
	var err := book.save_png("res://art/cast.png")
	if err:
		push_error("Cannot write cast.png")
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
	elif kind in ["druid","tempest"]:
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

func weapon(kind:String) -> void:
	if kind != "bow":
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
	# Mitten over hilt.
	stamp(-1,-2,["#DD#","Dssu#","DuuD#","DudD#",".DD#"])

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
