## Repaint the five pixel terrain atlases with
## godot --headless -s dungeon/forge.gd
## Coordinates are 1:1 game pixels. Atlas rows are documented in scenery.gd.
extends SceneTree

const THEMES := [
	{ # Mossbell Keep
		"floor": ["36374f","41415c","474764","4b4c69","50516f","595977","666582"],
		"wall": ["15132b","231e3a","322d4c","433b60","5b5175","746781","978397"],
		"plant": ["1c3041","20454a","276053","478352","7ba54f","bfd467"],
		"gem": ["723457","cc5075","ff8862","ffda79"],
		"lamp": ["a43f31","f06b31","ffb740","fff0ac"],
		"rug": ["242541","314061","315571","4c8890","8ab796","c89f69","ffe097"],
		"glow": "ff9535"
	},
	{ # Glowcap Grotto
		"floor": ["193447","214153","29495b","304e60","355466","405f6e","4d7281"],
		"wall": ["0e1228","181d39","252c4b","303c62","46537c","556d91","7194a8"],
		"plant": ["20234c","3f336b","563e94","7154bd","9a79df","d5aafa"],
		"gem": ["105b73","0ca0a6","52dfcc","affad5"],
		"lamp": ["06768f","11c3bf","50eed0","d5ffdb"],
		"rug": ["182447","273359","333769","7764a3","989be1","63c6bf","abf9df"],
		"glow": "24e8e5"
	},
	{ # Cinder Citadel
		"floor": ["3e3043","4a384a","533e51","584255","5e485a","6a5160","80626b"],
		"wall": ["1a1126","291831","3c253e","513148","714252","915660","b27571"],
		"plant": ["32182f","581d37","82253d","b53543","e65b47","ffac50"],
		"gem": ["731837","dc3a2e","ff8138","fff38c"],
		"lamp": ["b22233","fc562d","ff9e36","fff891"],
		"rug": ["391735","57203a","762338","a63238","d45c3b","dd8840","ffc063"],
		"glow": "ff511e"
	},
	{ # Sunken Archives
		"floor": ["153748","1a4552","204e5a","235560","2e6069","39767c","549795"],
		"wall": ["09182e","102840","184256","216172","33818b","53a5a4","76c6be"],
		"plant": ["402035","73314d","aa4750","dc6654","ff9971","ffd18b"],
		"gem": ["19687b","1bbfaf","73ffdc","effee4"],
		"lamp": ["106281","20adc7","6bf7fc","eeffdf"],
		"rug": ["092b48","0f425b","135275","207499","4cacc5","c59b5a","ffd689"],
		"glow": "39efed"
	},
	{ # Starfall Spire
		"floor": ["211c45","30255d","382e67","403571","4b407e","60528f","7868af"],
		"wall": ["110f2b","211641","342164","503987","7259a7","937bc9","b6a3e4"],
		"plant": ["322060","473796","554ab9","7070e6","9ea0ff","ece9ff"],
		"gem": ["954ed7","dc6feb","ffb9fc","fff9f2"],
		"lamp": ["834fbe","ec8fd6","ffda8d","fffbdc"],
		"rug": ["211c4a","30205a","3e2764","63398f","aa66b0","cf9758","ffd27e"],
		"glow": "f993fa"
	}
]
const GOLD := ["4d2b37","895037","d18443","f6bc58","ffeb97"]
const BOUNDS := Rect2i(0, 0, 32, 32)
var rng := RandomNumberGenerator.new()
var paper: Image
var atlas: Image
var level: int
var wall: Array
var stone: Array
var plant: Array
var gem: Array
var rug: Array
var fire: Array

func _initialize() -> void:
	for index in THEMES.size():
		level = index + 1
		var theme: Dictionary = THEMES[index]
		rng.seed = 6514 * level
		wall = theme.wall
		stone = theme.floor
		plant = theme.plant
		gem = theme.gem
		rug = theme.rug
		fire = theme.lamp
		atlas = Image.create_empty(512, 896, false, Image.FORMAT_RGBA8)
		for row in 8:
			for i in 16:
				paper = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
				match row:
					0, 1: _floor(i + row * 16)
					2: _facade(i)
					3: _rim(i)
					4: _occlusion(i)
					5: _hangings(i)
					6: _scatter(i)
					7: _inlay(i)
				atlas.blit_rect(paper, BOUNDS, Vector2i(i, row) * 32)
		for i in 4:
			paper = Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
			_seal(i)
			atlas.blit_rect(paper, Rect2i(0, 0, 128, 128), Vector2i(i * 128, 256))
			paper = Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
			_abyss(i)
			atlas.blit_rect(paper, Rect2i(0, 0, 128, 128), Vector2i(i * 128, 512))
			for axis in 2:
				paper = Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
				_gate(i, axis)
				atlas.blit_rect(paper, Rect2i(0, 0, 128, 128), Vector2i(i * 128, 640 + axis * 128))
		for i in 4:
			var tint := Color([theme.glow, theme.gem[2], theme.rug[5], "06051c"][i])
			for y in 128:
				for x in 128:
					var d := Vector2(x - 64, y - 64).length() / 64.0
					tint.a = pow(maxf(0, 1.0 - d), 2.3) * [0.63, 0.36, 0.29, 0.55][i]
					atlas.set_pixel(x + i * 128, 384 + y, tint)
		var err := atlas.save_png("res://dungeon/terrain%d.png" % level)
		if err:
			quit(err)
			return
	quit()

func r(lo: int, hi: int) -> int:
	return rng.randi_range(lo, hi)

func rect(x: int, y: int, w: int, h: int, ink: String) -> void:
	paper.fill_rect(Rect2i(x, y, w, h), Color(ink))

func dot(x: int, y: int, ink: String) -> void:
	if x >= 0 and x < paper.get_width() and y >= 0 and y < paper.get_height():
		paper.set_pixel(x, y, Color(ink))

func round_box(x: int, y: int, w: int, h: int, n: int, ink: String) -> void:
	for j in h:
		var clip := maxi(0, n - mini(j, h - 1 - j))
		rect(x + clip, y + j, w - 2 * clip, 1, ink)

func line(x: int, y: int, u: int, v: int, ink: String) -> void:
	var steps := maxi(absi(u - x), absi(v - y))
	for j in steps + 1:
		var t := float(j) / maxi(steps, 1)
		dot(roundi(lerpf(x, u, t)), roundi(lerpf(y, v, t)), ink)

func _gate(id: int, axis: int) -> void:
	# Paint the grating across a north-south passage. Turn it sideways
	# for east-west passages, then add upright pillars and an escutcheon.
	var metal: Array = [
		["522333", "983b34", "e36b3d", "ff995c", "ffd5a0"],
		["0b3542", "0d685b", "2cc393", "70edaf", "c5ffec"],
		GOLD, wall
	][id]
	var ink := "100d26"
	round_box(14, 51, 100, 29, 2, "0b081a8a")
	for y in [52, 74]:
		rect(16, y, 96, 2, wall[1])
		rect(16, y, 96, 1, wall[4])
	if id < 3:
		for x in range(20, 109, 8):
			round_box(x - 3, 48, 7, 31, 3, ink)
			rect(x - 2, 52, 4, 24, wall[3])
			rect(x - 2, 52, 1, 24, wall[5])
			round_box(x - 2, 49, 5, 7, 2, metal[2])
			round_box(x - 1, 49, 2, 4, 1, metal[4])
		for y in [56, 68]:
			rect(16, y - 1, 96, 7, ink)
			rect(16, y, 96, 4, metal[1])
			rect(16, y, 96, 1, metal[3])
			for x in range(19, 109, 8):
				rect(x, y + 1, 2, 2, metal[0])
				rect(x, y + 1, 2, 1, metal[4])
	if axis == 0:
		paper.rotate_90(CLOCKWISE)
	for side in [-53, 53]:
		var x: int = 64 + side * axis
		var y: int = 64 + side * (1 - axis)
		round_box(x - 10, y - 17, 20, 34, 4, ink)
		round_box(x - 8, y - 15, 16, 30, 3, wall[2])
		for h in [-9, 0, 9]:
			round_box(x - 8, y + h - 5, 16, 8, 2, wall[4])
			rect(x - 6, y + h - 5, 12, 1, wall[6])
		round_box(x - 9, y - 12, 18, 18, 4, ink)
		round_box(x - 7, y - 11, 14, 14, 3, metal[2])
		round_box(x - 5, y - 9, 10, 10, 3, metal[0])
		round_box(x - 4, y - 9, 8, 8, 2, metal[3])
		rect(x - 2, y - 8, 3, 2, metal[4])
	if id == 3:
		return
	for x in [46, 82]:
		for j in [0, 4, 8]:
			var h: int = (19 - j) if id == 2 else (9 - j)
			var u: int = x + signi(x - 64) * j
			line(u, 64 - h, u, 64 + h, metal[4])
			line(u + 1, 64 - h, u + 1, 64 + h, metal[1])
	var corner := [5, 12, 9][id] as int
	round_box(47, 45, 34, 36, corner + 3, ink)
	round_box(49, 47, 30, 31, corner, metal[1])
	round_box(49, 46, 30, 29, corner, metal[4])
	round_box(50, 48, 28, 27, corner, metal[2])
	round_box(52, 50, 24, 24, corner - 2, metal[0])
	round_box(54, 51, 20, 21, corner - 2, metal[1])
	round_box(59, 54, 10, 10, 3, ink)
	rect(61, 60, 6, 10, ink)
	round_box(60, 55, 8, 7, 2, metal[4])
	rect(62, 60, 4, 8, metal[4])
	rect(62, 56, 4, 4, "fffdf0")

func _slab(x: int, y: int, w: int, h: int, shade: int) -> void:
	var bevel := r(1, 4) if level == 2 else r(1, 2)
	round_box(x, y, w - 1, h - 1, bevel, stone[1])
	round_box(x, y, w - 2, h - 2, bevel, stone[shade])
	var lip := r(2, w / 2)
	rect(x + bevel, y, lip, 1, stone[shade + 1])
	rect(x, y + bevel, 1, r(1, h / 2), stone[shade + 1])
	if r(0, 2):
		var chip := r(3, w - 6)
		rect(x + chip, y + h - 3, 3, 2, stone[1])
		dot(x + chip + 1, y + h - 2, stone[0])
		dot(x + chip, y + h - 4, stone[shade + 1])
	for j in r(1, 4):
		var u := x + r(3, w - 7)
		var v := y + r(2, h - 4)
		rect(u, v, r(1, 4), 1, stone[shade - 1])
		dot(u + 1, v + 1, stone[shade + 1])

func _floor(id: int) -> void:
	paper.fill(Color(stone[0]))
	if id < 16:
		_slab(0, 0, 32, 32, r(2, 3))
	elif id < 24:
		_slab(0, 0, 32, 16, r(2, 3))
		_slab(0, 16, 32, 16, r(2, 3))
	else:
		for x in [0, 16]:
			for y in [0, 16]:
				_slab(x, y, 16, 16, r(2, 3))
	if id % 5 == 1:
		var x := r(9, 23)
		for y in r(6, 16):
			var s := r(-1, 1)
			dot(x, y, stone[0])
			dot(x + 1, y, stone[4])
			x += s
	if id in [6, 17, 29]:
		for i in 5:
			var x := r(4, 24)
			var y := r(6, 23)
			rect(x, y, r(2, 5), 2, stone[1])
			dot(x, y + 2, stone[5])
	# Small narrative details, lower contrast than pickups and enemies.
	if id == 4 or id == 9:
		var motif: Array = [
			["....#....","...###...","#..###..#","##..#..##","###.#.###",".###.###.","....#...."],
			["...###...","..##.##..",".#.###.#.","#########","...###...","...###...","..#####.."],
			["..#..#...","....##...","..#.###..","..####.#.",".###.###.",".##...##.","..##.##.."],
			["..#####..",".#..#..#.","#.#.#.#.#","..#.#.#..","...###...","....#....","...###..."],
			["....#....","...###...","..#.#.#..","#########","..#.#.#..","...###...","....#...."]
		][level - 1]
		for y in motif.size():
			for x in motif[y].length():
				if motif[y][x] == "#":
					rect(7 + x * 2, 10 + y * 2, 2, 2, stone[4])
					rect(7 + x * 2, 9 + y * 2, 2, 2, stone[1])
	if level == 1 and id in [1, 18, 25]:
		for k in 13:
			var x := r(1, 18)
			var y := r(1, 8)
			rect(x, y, r(1, 3), 2, plant[1] + "90")
			dot(x, y, plant[3] + "bd")
	elif level == 3 and id in [1, 11, 16]:
		for k in 3:
			line(8 + k * 4, 3, 3 + k * 4, 11, stone[0])
			line(9 + k * 4, 4, 4 + k * 4, 11, stone[4])
	elif level == 4 and id % 3 == 0:
		for k in 4:
			var x := r(2, 21)
			var y := r(6, 26)
			rect(x, y, r(5, 9), 1, stone[4])
			rect(x + 3, y + 2, 3, 1, stone[5])
	elif level == 5 and id % 4 == 0:
		for k in 4:
			var x := r(2, 28)
			var y := r(3, 27)
			if k == 0:
				rect(x - 1, y, 3, 1, stone[4])
				rect(x, y - 2, 1, 5, stone[4])
			dot(x, y, stone[6])

func _brick(x: int, y: int, w: int, h: int, shade: int) -> void:
	var bevel := r(1, 3) if level == 2 else 1
	round_box(x, y, w - 1, h - 1, bevel, wall[shade - 1])
	round_box(x, y, w - 2, h - 3, bevel, wall[shade])
	rect(x + bevel, y, r(3, w - bevel - 2), 1, wall[shade + 1])
	for j in r(1, 4):
		var u := r(1, w - 5)
		var v := r(2, h - 3)
		rect(x + u, y + v, r(1, 3), 1, wall[shade - 1])
		dot(x + u, y + v + 1, wall[shade])

func _facade(id: int) -> void:
	paper.fill(Color(wall[0]))
	_brick(0, 10, 16, 10, r(2, 3))
	_brick(16, 10, 16, 10, r(2, 3))
	for x in [-8, 8, 24]:
		_brick(x, 20, 16, 10, r(2, 3))
	rect(0, 27, 32, 1, wall[1])
	rect(0, 28, 32, 1, wall[3])
	rect(1, 29, 30, 1, wall[2])
	for x in [0, 16]:
		_brick(x, 1, 16, 9, 4)
		rect(x + 2, 6, 12, 1, wall[3])
	if level == 2:
		for j in 6:
			var x := r(0, 30)
			var n := r(2, 9)
			line(x - 1, 8, x + 1, 8 + n, wall[1])
			for y in n:
				rect(x, 8 + y, maxi(1, (n - y) / 2), 1, wall[3])
				dot(x, 8 + y, wall[4])
	elif level == 3:
		for x in [3, 27]:
			dot(x, 4, wall[6])
			dot(x, 5, wall[1])
	elif level >= 4:
		rect(0, 7, 32, 1, GOLD[2])
		rect(0, 8, 32, 1, GOLD[0])
		for x in [7, 23]:
			round_box(x - 3, 3, 7, 7, 3, GOLD[1])
			round_box(x - 2, 3, 5, 5, 2, GOLD[3])
			dot(x, 5, gem[0])
	if id in [2, 11]:
		for x in [1, 23]:
			_brick(x, 10, 9, 18, 4)

func _rim(mask: int) -> void:
	# North/east/west ledges. Bit 4 (a floor south of here) uses the facade.
	for i in [0, 1, 3]:
		if not mask & (1 << i):
			continue
		for y in range(32):
			var shade := r(3, 4)
			for x in 12:
				var ix := y if i == 0 else (31 - x if i == 1 else x)
				var iy := x if i == 0 else y
				var value := [0, 2, 2, 5, 4, 4, 4, 3, 3, 2, 1, 0][x] as int
				if y % 16 == 0:
					value = mini(value, 1)
				if x > 3 and x < 8 and r(0, 9) == 0:
					value = shade
				dot(ix, iy, wall[value])
			if level == 3 and y % 16 == 8:
				dot(y if i == 0 else (25 if i == 1 else 6), 6 if i == 0 else y, wall[6])

func _occlusion(mask: int) -> void:
	for y in 32:
		for x in 32:
			var d := 1.0
			if mask & 1:
				d = minf(d, y / 12.0)
			if mask & 2:
				d = minf(d, (31 - x) / 5.0)
			if mask & 4:
				d = minf(d, (31 - y) / 5.0)
			if mask & 8:
				d = minf(d, x / 8.0)
			if d < 1.0:
				paper.set_pixel(x, y, Color(0.03, 0.02, 0.10, 0.58 * (1.0 - d)))

func _moss(x: int, y: int, width: int, height: int) -> void:
	for i in width / 2:
		var u := x + r(0, width - 4)
		var v := y + r(0, height)
		var w := r(4, 7)
		round_box(u - 1, v - 2, w + 2, 7, 2, plant[0])
		round_box(u, v - 2, w, 5, 1, plant[2])
		rect(u + 1, v - 1, w - 2, 2, plant[r(3, 4)])
		dot(u + 2, v - 2, plant[4])

func _vine(x: int, y: int, h: int) -> void:
	var facing := 1
	for i in h:
		if i % 4 == 0:
			facing *= -1
			x += r(-1, 1)
			round_box(x + facing * 2 - 2, y + i - 1, 5, 5, 1, plant[0])
			round_box(x + facing * 2 - 1, y + i - 1, 3, 4, 1, plant[r(2, 3)])
			dot(x + facing * 2, y + i, plant[4])
		rect(x - 1, y + i, 2, 1, plant[1])
		dot(x, y + i, plant[3])
	if r(0, 2) == 1:
		round_box(x - 2, y + h, 5, 4, 1, gem[0])
		rect(x - 1, y + h, 3, 3, gem[1])
		dot(x, y + h + 1, gem[3])

func _crystal(x: int, y: int, h: int, tilt: int) -> void:
	var w := h / 4
	for j in range(h):
		var u := x + j * tilt / h
		var d := mini(w, h - j - 1)
		rect(u - d - 1, y - j, d * 2 + 3, 1, wall[0])
		rect(u - d, y - j, d * 2 + 1, 1, plant[2 if j < h / 3 else 3])
		rect(u - d, y - j, d + 1, 1, plant[3 if j < h / 3 else 4])
		if j > h / 2:
			dot(u, y - j, plant[5])
	dot(x + tilt, y - h, "ffdfee")

func _cap(x: int, y: int, h: int) -> void:
	var w := h / 2
	round_box(x - 3, y - h + 1, 7, h, 2, wall[0])
	rect(x - 1, y - h, 3, h, plant[4])
	rect(x - 1, y - h, 1, h - 1, plant[5])
	round_box(x - w - 1, y - h - w / 2 - 1, 2 * w + 3, w + 3, w / 2, wall[0])
	round_box(x - w, y - h - w / 2, 2 * w + 1, w + 1, w / 2, gem[0])
	round_box(x - w, y - h - w / 2, 2 * w + 1, w, w / 2, gem[1])
	rect(x - w + 1, y - h + w / 2 - 1, 2 * w - 1, 1, gem[2])
	for j in w / 2:
		dot(x + r(1 - w, w - 1), y - h, gem[3])
	rect(x - 2, y - h - w / 2, 3, 1, gem[2])

func _pennant(x: int, y: int) -> void:
	var cloth := plant if level == 3 else rug
	for i in 15:
		var h := 22 - absi(i - 7)
		rect(x + i, y, 2, h + 2, wall[0])
		rect(x + i, y, 1, h, cloth[[1, 2, 3, 1, 2][i % 5]])
		dot(x + i, y + h - 2, GOLD[2])
		dot(x + i, y + h - 3, GOLD[1])
	rect(x - 3, y - 1, 21, 3, GOLD[0])
	rect(x - 2, y, 19, 1, GOLD[2])
	for i in [-3, 17]:
		rect(x + i, y - 1, 2, 3, GOLD[3])
	for j in 9:
		var d := mini(j, 8 - j)
		dot(x + 7 - d, y + 5 + j, GOLD[2])
		dot(x + 7 + d, y + 5 + j, GOLD[3])
	rect(x + 7, y + 8, 1, 3, GOLD[4])

func _shelf() -> void:
	# Salt-stained gilt volumes beneath a double cornice.
	round_box(0, 1, 32, 30, 3, wall[0])
	for y in [2, 14, 26]:
		rect(0, y, 32, 3, GOLD[0])
		rect(1, y, 30, 1, GOLD[2])
		rect(1, y + 1, 30, 1, GOLD[1])
		if y == 26:
			break
		var x := 2
		while x < 28:
			var w := r(2, 4)
			var h := r(5, 9)
			var cover: Array = [plant, wall, rug, GOLD][r(0, 3)]
			rect(x, y + 12 - h, w, h, cover[1])
			rect(x, y + 12 - h, w - 1, h, cover[3])
			rect(x, y + 13 - h, w - 1, 1, GOLD[3])
			dot(x, y + 10, cover[4])
			x += w + r(0, 1)
	for x in [0, 30]:
		rect(x, 4, 2, 22, GOLD[1])
		rect(x, 4, 1, 22, GOLD[2])

func _coral(x: int, y: int) -> void:
	round_box(x - 8, y - 4, 16, 6, 2, wall[1])
	for k in range(-2, 3):
		var h := r(10, 18) - 2 * absi(k)
		var tip := x + k * 4
		for j in h:
			var lx := x + roundi(4.0 * k * minf(1, 1.5 * j / h))
			rect(lx - 2, y - j, 5, 2, plant[0])
			rect(lx - 1, y - j, 3, 1, plant[3])
			dot(lx - 1, y - j, plant[4])
		round_box(tip - 2, y - h - 1, 5, 4, 1, plant[2])
		rect(tip - 1, y - h - 1, 3, 2, plant[4])
		dot(tip, y - h - 1, plant[5])
	for k in 4:
		var u := x + r(-6, 7)
		round_box(u - 2, y - 2, 5, 4, 1, wall[2])
		rect(u - 1, y - 2, 3, 1, wall[5])

func _orrery(x: int, y: int, phase: int) -> void:
	round_box(x - 12, y - 11, 25, 24, 8, wall[0])
	round_box(x - 10, y - 10, 21, 21, 6, wall[1])
	for j in 96:
		var orbit := Vector2.from_angle(TAU * j / 96)
		dot(x + roundi(orbit.x * 10), y + roundi(orbit.y * 10), GOLD[2])
		var ring := Vector2(orbit.x * 13, orbit.y * 5).rotated(-0.6)
		dot(x + roundi(ring.x), y + roundi(ring.y), GOLD[3])
	for j in 6:
		var planet := Vector2.from_angle(TAU * j / 6 + phase) * 10
		round_box(x + roundi(planet.x) - 1, y + roundi(planet.y) - 1, 3, 3, 1, gem[2])
	round_box(x - 5, y - 5, 11, 11, 3, plant[2])
	round_box(x - 5, y - 5, 9, 9, 3, plant[3])
	round_box(x - 3, y - 4, 5, 5, 2, plant[4])
	rect(x - 3, y - 3, 2, 2, plant[5])
	rect(x - 6, y + 10, 13, 2, GOLD[2])
	rect(x - 3, y + 12, 7, 2, GOLD[1])

func _lamp(i: int) -> void:
	var h := [4, 7, 5, 6][i] as int
	round_box(11, 12, 10, 16, 3, wall[0])
	round_box(12, 13, 8, 13, 2, wall[3])
	rect(14, 14, 4, 11, GOLD[0])
	rect(15, 14, 2, 10, GOLD[2])
	round_box(9, 13, 14, 7, 2, wall[0])
	rect(10, 15, 12, 2, GOLD[1])
	rect(10, 15, 12, 1, GOLD[3])
	rect(12, 17, 8, 1, GOLD[2])
	if level == 2:
		_cap(16, 15, 9 + i % 2)
		_cap(10, 15, 5)
		_cap(21, 15, 5)
	elif level == 4:
		# A pearl nestled inside a scallop shell.
		for k in range(-3, 4):
			var tip := 16 + k * 3
			var y := 4 + absi(k)
			line(16, 14, tip, y + 1, plant[2])
			round_box(tip - 2, y, 5, 5, 1, plant[3])
			line(16, 14, tip, y, plant[4])
			dot(tip, y, plant[5])
		round_box(11, 7, 11, 9, 3, fire[0])
		round_box(12, 7, 9, 8, 3, fire[2])
		round_box(13 + i % 2, 8, 5, 4, 1, fire[3])
	elif level == 5:
		round_box(9, 1, 15, 14, 5, fire[1])
		round_box(9, 1, 14, 13, 5, fire[2])
		round_box(13, 0, 12, 11, 4, wall[1])
		rect(19, 5 - i % 2, 1, 5, fire[3])
		rect(18, 7 - i % 2, 3, 1, fire[3])
		dot(24, 4 - i, gem[3])
	else:
		round_box(10, 8, 12, 7, 2, fire[0])
		for j in 9:
			var d := mini(4, 8 - j)
			var u := 16 + (i - 2) * j / 5
			var y := 14 - h * j / 5
			rect(u - d, y - 1, 2 * d + 1, 2, fire[1])
		round_box(13, 8, 6, 7, 2, fire[2])
		rect(15, 10 + i % 2, 2, 5, fire[3])
		rect(14, 13, 4, 2, fire[3])
		dot(10 + i, 6 - i, fire[2])
		dot(21, i + 3, fire[3])

func _hangings(i: int) -> void:
	if i >= 12:
		_lamp(i - 12)
	elif i <= 1:
		_pennant(9, 4)
	elif i <= 3:
		# Alcove with barred window or peeking pair of eyes.
		round_box(4, 2, 24, 25, 7, wall[1])
		round_box(5, 2, 22, 23, 6, wall[4])
		round_box(7, 4, 18, 21, 6, wall[2])
		round_box(8, 6, 16, 19, 5, wall[0])
		if i == 2:
			for x in [11, 16, 21]:
				rect(x, 7, 2, 18, wall[3])
				rect(x, 7, 1, 14, wall[4])
		else:
			for x in [12, 18]:
				rect(x, 17, 2, 3, gem[2])
		rect(4, 23, 24, 4, wall[2])
		rect(4, 23, 24, 1, wall[5])
		rect(14, 2, 4, 5, wall[5])
	elif level == 1:
		_moss(0, 3, 30, 3)
		for j in r(1, 4):
			_vine(r(3, 27), 6, r(5, 18))
	elif level == 2:
		_crystal(15, 24, r(14, 20), r(-3, 3))
		_crystal(20, 24, 10, 5)
		_crystal(12, 24, 12, -6)
		_crystal(17, 26, 8, 0)
		if i % 2:
			_cap(9, 28, 7)
	elif level == 4:
		_shelf()
		if i % 3 == 0:
			_coral(20, 30)
	elif level == 5:
		if i % 2:
			_orrery(16, 15, i)
		else:
			_pennant(8, 4)
			_crystal(9, 28, 9, -4)
			_crystal(23, 28, 7, 4)
	elif i % 2:
		_pennant(r(5, 12), 4)
	else:
		for j in 6:
			var x := 13 + roundi(3 * sin(0.7 * j))
			round_box(x, j * 4, 6, 7, 2, wall[0])
			round_box(x + 1, j * 4, 4, 6, 1, wall[4])
			rect(x + 2, j * 4 + 1, 2, 3, wall[1])
			dot(x + 1, j * 4 + 1, wall[6])

func _scatter(i: int) -> void:
	if i < 4:
		for j in r(2, 6):
			var x := r(4, 25)
			var y := r(6, 25)
			var w := r(2, 5)
			rect(x, y + 1, w + 1, 2, stone[0])
			rect(x, y, w, 2, stone[5])
			dot(x + 1, y - 1, stone[6])
	elif level == 1:
		_moss(r(2, 5), 14, r(12, 21), 4)
		for j in 7:
			var x := r(6, 22)
			var y := r(11, 18)
			line(x, y, x + r(-3, 3), y - r(2, 5), plant[r(3, 4)])
			if j < 2:
				rect(x - 1, y - 4, 3, 2, gem[1])
				dot(x, y - 4, gem[3])
	elif level == 2:
		if i % 2:
			_cap(16, 23, r(9, 14))
			_cap(9, 24, 7)
			_cap(23, 24, 5)
		else:
			_crystal(14, 20, 12, -3)
			_crystal(18, 21, 9, 4)
	elif level == 4:
		_coral(16, 23)
	elif level == 5:
		if i % 2:
			_crystal(13, 23, 10, -4)
			_crystal(18, 22, 16, 3)
			_crystal(21, 24, 7, 4)
		else:
			_orrery(16, 16, i)
	else:
		for k in range(r(2, 5)):
			var x := r(5, 24)
			var y := r(14, 23)
			var h := r(4, 10)
			rect(x - 1, y - h, 6, h + 1, wall[0])
			rect(x, y - h, 4, h, GOLD[2])
			rect(x, y - h, 2, h, GOLD[3])
			rect(x, y - h, 4, 2, GOLD[4])
			rect(x + 1, y - h - 2, 1, 2, wall[0])
			rect(x, y - h - 5, 3, 3, gem[2])
			rect(x + 1, y - h - 6, 1, 4, gem[3])

func _inlay(mask: int) -> void:
	for i in 4:
		if mask & (1 << i):
			for j in 32:
				for k in [2, 3, 6, 7]:
					var u: int = j if i % 2 == 0 else (31 - k if i == 1 else k)
					var v: int = j if i % 2 == 1 else (31 - k if i == 2 else k)
					dot(u, v, rug[2] if k % 2 else rug[5])
				if j % 8 == 4:
					dot(j if i % 2 == 0 else (26 if i == 1 else 5),
						j if i % 2 == 1 else (26 if i == 2 else 5), rug[6])

func _seal(variant: int) -> void:
	var colors := stone if variant > 1 else rug
	var rays := [[8, 6, 4, 10, 5][level - 1], 12, 6, 4][variant] as int
	for y in 128:
		for x in 128:
			var p := Vector2(x - 63.5, y - 63.5)
			var d := p.length()
			var a := absf(wrapf(p.angle() * rays + PI, 0, TAU) - PI)
			var shade := -1
			if d < 60:
				shade = 1 if variant < 2 else -1
			if d >= 57 and d < 59:
				shade = 5
			elif d > 55 and d <= 57:
				shade = 3
			elif d > 45 and d <= 55:
				shade = 2
				if a < 1.0 - absf(d - 50) / 4.0:
					shade = 5
			elif d > 43 and d <= 45:
				shade = 4
			elif d <= 43 and d > 14:
				if d < lerpf(42, 21, sqrt(a / PI)):
					shade = 3 if a < 0.6 else 2
				if absf(d - lerpf(42, 21, sqrt(a / PI))) < 1.0:
					shade = 5
			elif d <= 14:
				shade = 5 if d > 12 else 3
			if variant == 1 and d >= 59 and d + 7.0 * a < 66:
				shade = 5
			if shade >= 0:
				var tint := Color(colors[shade])
				tint.a = [0.82, 0.52, 0.58, 0.48][variant]
				paper.set_pixel(x, y, tint)
	if variant <= 1:
		# Tiny heraldic emblems hint at the guardian on this floor.
		var crest: Array = [
			[".###...###.", "#...#.#...#", "#.#.###.#.#", "#...###...#", ".#########.",
			"###########", "##.#####.##", ".##.....##.", "..#######.."],
			["...#####...", "..##..###..", ".###..##.#.", "#..######.#", "###########",
			"....###....", "...#####...", "...#.#.#...", "...#####..."],
			["#.........#", "##..###..##", ".#########.", "..#######..", "..#.###.#..",
			"..##.#.##..", "...#####...", "...#.#.#...", "....###...."],
			["...#####...", "..#######..", "..#.###.#..", "..#######..", ".##.#.#.##.",
			".#..#.#..#.", "#..##.##..#", "#..#...#..#", ".##.....##."],
			[".....#.....", "#...###...#", ".###...###.", "..#.....#..", "###.....###",
			"..#.....#..", ".###...###.", "#...###...#", ".....#....."]
		][level - 1]
		for y in crest.size():
			for x in crest[y].length():
				if crest[y][x] == "#":
					rect(53 + 2 * x, 55 + 2 * y, 2, 2, rug[5] + "bf")

func _abyss(variant: int) -> void:
	# A second, distant architectural layer below the play plane. Keep
	# contrast low and silhouettes strictly darker than any walking tile.
	if level == 1:
		for y in range(0, 128, 16):
			for x in range(0, 128, 32):
				var u: int = x + 16 if y % 32 else x
				round_box(u, y, 31, 15, 2, wall[2])
				round_box(u, y + 1, 31, 14, 2, wall[r(0, 1)])
				if u >= 128 - 16:
					round_box(u - 128, y, 31, 15, 2, wall[2])
					round_box(u - 128, y + 1, 31, 14, 2, wall[1])
		for x in [15, 79]:
			round_box(x, 18, 36, 69, 16, wall[3])
			round_box(x + 4, 22, 28, 65, 12, wall[0])
			for bar in [10, 18, 26]:
				rect(x + bar, 25, 2, 60, wall[2])
			rect(x - 5, 84, 46, 5, wall[3])
			rect(x - 5, 89, 46, 4, wall[1])
			if variant == 1:
				rect(x + 12, 64, 3, 4, GOLD[2])
				rect(x + 21, 64, 3, 4, GOLD[2])
			_vine(x + 2, 21, r(12, 36))
	elif level == 2:
		for j in 32:
			var x := r(14, 114)
			var y := r(10, 118)
			var w := r(8, 22)
			round_box(x - w / 2, y - w / 2, w, w, w / 3, wall[2])
			round_box(x - w / 2, y - w / 2 + 1, w, w - 2, w / 3, wall[1])
		if variant < 2:
			var x := r(32, 96)
			_crystal(x - 9, 98, 42, -16)
			_crystal(x + 2, 96, 68, -4)
			_crystal(x + 16, 97, 51, 13)
			_crystal(x + 6, 101, 27, -9)
		elif variant == 2:
			_cap(68, 91, 40)
			_cap(48, 94, 25)
			_cap(84, 103, 17)
	elif level == 4:
		# Schools of little lantern fish crossing the submerged stacks.
		for j in 38:
			var x := r(6, 104)
			var y := r(1, 124)
			rect(x, y, r(6, 19), 1, wall[3])
			rect(x - 2, y + 2, 7, 1, wall[4])
		for j in (5 if variant % 2 else 2):
			var x := r(18, 107)
			var y := r(24, 96)
			for i in 8:
				line(x - 12, y + i - 4, x, y, wall[4])
			round_box(x - 7, y - 4, 17, 9, 4, wall[5])
			round_box(x - 6, y, 15, 5, 2, wall[3])
			dot(x + 5, y - 1, gem[3])
			dot(x + 6, y - 1, gem[3])
			line(x + 2, y - 5, x + 6, y - 11, wall[5])
			round_box(x + 5, y - 12, 3, 3, 1, gem[2])
		if variant == 1:
			_coral(32, 113)
			_coral(53, 115)
	elif level == 5:
		# Distant constellations and the rings of an unseen planet.
		for j in 120:
			var x := r(2, 125)
			var y := r(2, 125)
			if j % 20 == 0:
				rect(x - 1, y, 3, 1, plant[4])
				rect(x, y - 2, 1, 5, plant[4])
			dot(x, y, plant[r(1, 5)])
		if variant == 0:
			var previous := Vector2i(14, 78)
			for star in [Vector2i(25, 64), Vector2i(54, 80), Vector2i(63, 54), Vector2i(103, 39)]:
				line(previous.x, previous.y, star.x, star.y, plant[2])
				round_box(previous.x - 2, previous.y - 2, 5, 5, 2, gem[2])
				previous = star
			round_box(previous.x - 2, previous.y - 2, 5, 5, 2, gem[2])
		elif variant == 1:
			round_box(30, 31, 64, 64, 21, plant[2])
			round_box(37, 34, 57, 61, 21, wall[1])
			for i in range(-54, 55):
				var y := 63 - roundi(i * 0.39)
				rect(64 + i, y, 1, 4, plant[3])
				dot(64 + i, y + 5, plant[4])
	else:
		# Strata and faint orange seams in a deep basalt chasm.
		for j in 14:
			var u := r(3, 124)
			var v := r(3, 124)
			var h := r(8, 23)
			round_box(u - h, v - h, 2 * h, h, 4, wall[2])
			round_box(u - h, v - h + 1, 2 * h, h, 4, wall[1])
		for j in variant:
			var u := r(24, 96)
			var v := r(24, 96)
			for k in 12:
				var x := u + r(-17, 17)
				var y := v + r(-12, 12)
				var w := r(4, 15)
				round_box(x, y, w, w - 1, 1, gem[0])
				round_box(x + 1, y, w - 2, w - 2, 1, gem[1])
				round_box(x, y, w - 2, w - 3, 1, wall[2])
				dot(x + 1, y + w - 2, gem[2])
	for y in 128:
		for x in 128:
			var color := paper.get_pixel(x, y)
			color.a *= [0.23, 0.13, 0.14, 0.20, 0.35][level - 1]
			paper.set_pixel(x, y, color)
