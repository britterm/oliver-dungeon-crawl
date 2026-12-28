## Sparse, view-culled pixel terrain. All layers of a floor batch against
## one nearest-filtered atlas, and effects are purely a function of time.
extends RefCounted

const Map := preload("res://dungeon/map.gd")
const TILE := Map.TILE
const STEPS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const VOID := [Color("100f24"), Color("0c1025"), Color("160e20"), Color("06172a"), Color("090720")]
const DUST := [Color("ffdc8c"), Color("9bfff2"), Color("ff8e56"), Color("96f9ff"), Color("ffe3ac")]
const LOCKS := [Color("ffa46c"), Color("80ffcb"), Color("ffe491")]
# The first eight atlas rows have sixteen 32px cells each.
const FACADE := 32
const RIM := 48
const SHADE := 64
const DECOR := 80
const LAMP := 92
const SCATTER := 96
const TRIM := 112
const GATES := 140
const LARGE := Vector2(128, 128)
const UNIT := Vector2.ONE * TILE

var _sheet: Texture2D
var _theme: int
var _cells := {} # floor/wall, bevel, detail, offset
var _lights := {}
var _centers := {}
var _regions: Array[Rect2] = []
var _doors: Array[Dictionary] = []

func setup(map, level: int, seed_value: int) -> void:
	_sheet = load("res://dungeon/terrain%d.png" % level)
	_theme = level - 1
	_cells.clear()
	_lights.clear()
	_centers.clear()
	_doors = map.doors
	_regions.clear()
	for i in 128:
		_regions.append(Rect2(Vector2(i % 16, i / 16) * TILE, UNIT))
	# Four seals, four lights, four abyss backgrounds, eight gate views.
	for i in 20:
		_regions.append(Rect2(Vector2(i % 4, 2 + i / 4) * LARGE, LARGE))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, level, "banners"])
	var walls := {}
	var reserved := {}
	for p in map.chests:
		reserved[Map.cell_at(p)] = true
	reserved[Map.cell_at(map.reward_pos)] = true
	for door in _doors:
		for cell in door.cells:
			reserved[cell] = true
	for i in map.rooms.size():
		var pos: Vector2 = map.rooms[i].get_center()
		if i == 0:
			_centers[pos] = 128
		elif i == map.rooms.size() - 1:
			_centers[pos] = 129
		elif rng.randf() < 0.68:
			_centers[pos] = rng.randi_range(130, 131)
	for cell in map.tiles:
		var room: int = map.tiles[cell]
		var mask := 0
		for side in 4:
			var other: Vector2i = cell + STEPS[side]
			if not map.tiles.has(other):
				mask |= 1 << side
				walls[other] = walls.get(other, 0) | (1 << ((side + 2) % 4))
		var base := rng.randi_range(0, 23) if room >= 0 else rng.randi_range(24, 31)
		var data := Vector4i(base, SHADE + mask if mask else 0, 0, 0)
		if room == 0 or room == map.rooms.size() - 1:
			data.z = TRIM + mask if mask else 0
		elif mask and not reserved.has(cell) and rng.randf() < 0.31:
			data.z = SCATTER + rng.randi_range(4, 11)
			data.w = mask
		elif not reserved.has(cell) and rng.randf() < 0.05:
			data.z = SCATTER + rng.randi_range(0, 3)
		_cells[cell] = data
	for cell in walls:
		var mask: int = walls[cell]
		var data := Vector4i(RIM + mask, 0, 0, 0)
		var p := Map.center(cell)
		var cadence: int = (cell.x + cell.y) % 5
		if mask & 4:
			data.x = FACADE + rng.randi_range(0, 15)
			if cadence == 1:
				_lights[p] = 0
			elif rng.randf() < 0.72:
				data.z = DECOR + rng.randi_range(0, 11)
				if level in [2, 5] and data.z >= DECOR + 4:
					_lights[p] = 1
		elif mask & 10:
			var sign_x := 1 if mask & 2 else -1
			p.x += sign_x * 10
			if cadence == 1:
				_lights[p] = 0
			elif rng.randf() < 0.47:
				data.z = SCATTER + rng.randi_range(4, 11)
				data.w = mask
		_cells[cell] = data

func paint(c: CanvasItem, view: Rect2, time: float) -> void:
	_draw_terrain(c, view, time)
	if _theme >= 3:
		_motes(c, view, time)
	_draw_gates(c, view.grow(72), time)

func _draw_gates(c: CanvasItem, view: Rect2, time: float) -> void:
	for door in _doors:
		var pos: Vector2 = door.pos
		if not view.has_point(pos):
			continue
		var frame: int = GATES + 4 * door.axis + (3 if door.open else door.id)
		c.draw_texture_rect_region(_sheet, Rect2(pos - LARGE / 2, LARGE), _regions[frame])
		if door.open:
			continue
		var tint: Color = LOCKS[door.id]
		tint.a = 0.48 + 0.25 * sin(time * 3.0)
		var size := Vector2.ONE * 64
		c.draw_texture_rect_region(_sheet, Rect2(pos - size / 2, size), _regions[134], tint)
		for i in 3:
			var t := fposmod(time * 0.34 + i / 3.0, 1.0)
			tint.a = sin(t * PI)
			var spark := pos + Vector2(10 * sin(time * 2 + i * 2.0), -10 - 19 * t).round()
			c.draw_rect(Rect2(spark, Vector2(1, 2)), tint)

func _motes(c: CanvasItem, view: Rect2, time: float) -> void:
	# One slow-moving accent per patch of world space, always beneath
	# actors and effects. Pearly bubbles give way to twinkling stars.
	var from := Vector2i((view.position / LARGE).floor())
	var to := Vector2i((view.end / LARGE).ceil())
	for y in range(from.y, to.y):
		for x in range(from.x, to.x):
			var seed_value := hash(Vector2i(x, y))
			var t := fposmod(time * 0.13 + seed_value % 199 / 199.0, 1.0)
			var tint: Color = DUST[_theme]
			var p := Vector2(x, y) * LARGE + Vector2(12 + seed_value % 104, 12 + seed_value % 101)
			if _theme == 3:
				p.x += roundf(sin(time + x + y) * 7.0)
				p.y = y * LARGE.y + 120 - roundf(t * 112)
				tint.a = 0.26 * sin(t * PI)
				c.draw_rect(Rect2(p - Vector2.ONE * 2, Vector2.ONE * 5), tint, false, 1.0)
				tint.a *= 2
				c.draw_rect(Rect2(p - Vector2.ONE, Vector2(2, 1)), tint)
			else:
				tint.a = 0.48 * pow(sin(t * PI), 8)
				c.draw_rect(Rect2(p - Vector2(1, 0), Vector2(3, 1)), tint)
				c.draw_rect(Rect2(p - Vector2(0, 2), Vector2(1, 5)), tint)

func _draw_terrain(c, view: Rect2, time: float) -> void:
	c.draw_rect(view.grow(2), VOID[_theme])
	var from := Vector2i((view.position / LARGE).floor())
	var to := Vector2i((view.end / LARGE).ceil())
	for y in range(from.y, to.y):
		for x in range(from.x, to.x):
			var back := Rect2(Vector2(x, y) * LARGE, LARGE)
			var id := 136 + hash(Vector2i(x, y)) % 4
			c.draw_texture_rect_region(_sheet, back, _regions[id])
	var a := Map.cell_at(view.position) - Vector2i.ONE
	var b := Map.cell_at(view.end) + Vector2i.ONE
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var key := Vector2i(x, y)
			if not _cells.has(key):
				continue
			var tile: Vector4i = _cells[key]
			var target := Rect2(Vector2(key * TILE), UNIT)
			c.draw_texture_rect_region(_sheet, target, _regions[tile.x])
			if tile.y:
				c.draw_texture_rect_region(_sheet, target, _regions[tile.y])
			if tile.z:
				if tile.w:
					if tile.w & 1:
						target.position.y -= 11
					elif tile.w & 4:
						target.position.y += 11
					if tile.w & 2:
						target.position.x += 11
					elif tile.w & 8:
						target.position.x -= 11
				c.draw_texture_rect_region(_sheet, target, _regions[tile.z])
	var extended := view.grow(96)
	for p in _centers:
		if extended.has_point(p):
			c.draw_texture_rect_region(_sheet, Rect2(p - LARGE / 2, LARGE), _regions[_centers[p]])
	for p in _lights:
		if not extended.has_point(p):
			continue
		var kind: int = _lights[p]
		var t: float = time + p.x * 0.023 + p.y * 0.031
		if kind == 0:
			var frame := int(t * 8) % 4
			c.draw_texture_rect_region(_sheet, Rect2(p - UNIT / 2, UNIT), _regions[LAMP + frame])
		var width := roundf(80.0 if kind == 1 else 154.0 + 7.0 * sin(t * 9) + 5.0 * sin(t * 16))
		var glow := Rect2(Vector2(p - Vector2.ONE * width / 2).round(), Vector2.ONE * width)
		c.draw_texture_rect_region(_sheet, glow, _regions[132 + kind])
		for i in 3:
			var rise := fposmod(t * 0.45 + i * 0.33, 1.0)
			var offset := Vector2(sin(t * 3 + i) * (6 + i), -4 - rise * 27).round()
			var color: Color = DUST[_theme]
			color.a = 0.85 * sin(rise * PI)
			c.draw_rect(Rect2(p + offset, Vector2.ONE), color)
