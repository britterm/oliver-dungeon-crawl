## Repaint three pixel terrain atlases with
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
	for index in 3:
		level = index + 1
		var theme: Dictionary = THEMES[index]
		rng.seed = 6514 * level
		wall = theme.wall
		stone = theme.floor
		plant = theme.plant
		gem = theme.gem
		rug = theme.rug
		fire = theme.lamp
		atlas = Image.create_empty(512, 640, false, Image.FORMAT_RGBA8)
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
	var rays := [[8, 6, 4][level - 1], 12, 6, 4][variant] as int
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
			"..##.#.##..", "...#####...", "...#.#.#...", "....###...."]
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
			color.a *= [0.23, 0.13, 0.14][level - 1]
			paper.set_pixel(x, y, color)
