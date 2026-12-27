## All distances here are in tiles. The route count includes entry & boss.
extends RefCounted

const TILE := 32
const STRIDE := Vector2i(26, 22)
const ENTRY_SIZE := Vector2i(13, 9)
const ARENA_SIZE := Vector2i(18, 12)
const ROOM_WIDTHS := [15, 17, 19]
const ROOM_HEIGHTS := [11, 13, 15]
const HALOS := ["red", "green", "blue"]
const FLOORS := [
	{
		"name": "Mossbell Keep", "rooms": 15, "route": 12, "chests": 5,
		"pack": [5, 7], "halo_rate": 0.23, "heavy_rate": 0.16, "shooter_rate": 0.24,
		"mobs": ["slime", "pea", "boar"], "boss": "frog", "shooter_interval": 1
	},
	{
		"name": "Glowcap Grotto", "rooms": 16, "route": 13, "chests": 6,
		"pack": [5, 7], "halo_rate": 0.28, "heavy_rate": 0.21, "shooter_rate": 0.26,
		"mobs": ["beetle", "fairy", "golem"], "boss": "mushroom", "shooter_interval": 3
	},
	{
		"name": "Cinder Citadel", "rooms": 17, "route": 13, "chests": 7,
		"pack": [5, 7], "halo_rate": 0.34, "heavy_rate": 0.24, "shooter_rate": 0.30,
		"mobs": ["imp", "cultist", "skeleton"], "boss": "dragon", "shooter_interval": 0
	}
]
