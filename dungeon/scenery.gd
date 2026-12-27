## Sparse, view-culled pixel terrain. All layers of a floor batch against
## one nearest-filtered atlas, and effects are purely a function of time.
extends RefCounted

const Map := preload("res://dungeon/map.gd")
const TILE := Map.TILE
const STEPS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const VOID := [Color("100f24"), Color("0c1025"), Color("160e20")]
const DUST := [Color("ffdc8c"), Color("9bfff2"), Color("ff8e56")]
# The first eight atlas rows have sixteen 32px cells each.
const FACADE := 32
const RIM := 48
const SHADE := 64
const DECOR := 80
const LAMP := 92
const SCATTER := 96
const TRIM := 112
const LARGE := Vector2(128, 128)
const UNIT := Vector2.ONE * TILE

var _sheet: Texture2D
var _theme: int
var _cells := {} # floor/wall, bevel, detail, offset
var _lights := {}
var _centers := {}
var _regions: Array[Rect2] = []

func setup(map, level: int, seed_value: int) -> void:
	_sheet = load("res://dungeon/terrain%d.png" % level)
	_theme = level - 1
	_cells.clear()
	_lights.clear()
	_centers.clear()
	_regions.clear()
	for i in 128:
		_regions.append(Rect2(Vector2(i % 16, i / 16) * TILE, UNIT))
	# Four mosaic seals, four light masks and four abyss backgrounds.
	for i in 12:
		_regions.append(Rect2(Vector2(i % 4, 2 + i / 4) * LARGE, LARGE))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, level, "banners"])
	var walls := {}
	var reserved := {}
	for p in map.chests:
		reserved[Map.cell_at(p)] = true
	for i in map.rooms.size():
		var pos: Vector2 = map.rooms[i].get_center()
		if i == 0:
			_centers[pos] = 128
		elif i == map.rooms.size() - 1:
			_centers[pos] = 129
		elif rng.randf() < 0.5:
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
				if level == 2 and data.z >= DECOR + 4:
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
