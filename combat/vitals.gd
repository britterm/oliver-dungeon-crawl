extends RefCounted
## Damage and healing are accrued during one simulation step. The order in
## which spells, attacks and passive healing run cannot change survival.

static func resolve(hp: float, maximum: float, damage: float, healing: float) -> float:
	if hp <= 0.0:
		return 0.0
	return clampf(hp + healing - damage, 0.0, maximum)
