extends SceneTree
## Clock advances at 30 Hz without waiting for real time. The pilot knows
## the route and sees incoming attacks. No health, item or actor edits.
## -- explore visits all side rooms. -- reckless skips sprint and dodge.
## -- native-step uses 60 Hz. Default exercises the main path at 30 Hz.
## -- hard uses normal potion supplies for the three starter builds.
## -- unlocked buys each locked character from a pre-funded test wallet.

const Profile := preload("res://core/profile.gd")
const Run := preload("res://core/run.gd")
const Pilot := preload("res://core/pilot.gd")
const SEED := 411

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var dt := 1.0 / (60.0 if args.has("native-step") else 30.0)
	var reckless := args.has("reckless")
	var failures := 0
	var heroes := Profile.Heroes.keys().slice(3) if args.has("unlocked") else ["knight","archer","mage"]
	for hero in heroes:
		var profile := Profile.new()
		profile.prefs.hard = args.has("hard")
		if args.has("unlocked"):
			profile.keys = profile.Eco.price(hero)
			if not profile.unlock(hero) or profile.keys != 0:
				failures += 1
				continue
		var stats: Dictionary = profile.stats(hero)
		var run := Run.new(profile, hero, SEED)
		var pilot := Pilot.new()
		pilot.evasive = not reckless
		for level in range(1,Run.FLOORS.size()+1):
			var map = run.map
			var sim = run.battle
			pilot.setup(run, args.has("explore"))
			var elapsed := 0.0
			var injury := 0.0
			var drinks := 0
			var floor_stats: Dictionary = run.floor_stats
			var saw_wave := false
			var command := {}
			var p: Dictionary = sim.player
			while elapsed < 660.0 and run.result.is_empty() and run.level == level:
				var can_drink:=not reckless and (run.hard or args.has("unlocked") or args.has("native-step"))
				if can_drink and p.hp<0.45*p.max_hp and profile.drink(hero,p)>0: drinks += 1
				command = pilot.command(sim)
				run.tick(dt, command)
				elapsed += dt
				for event in sim.events:
					if event.type == "hit" and event.hero:
						injury += event.amount
				if run.escaping and not saw_wave:
					saw_wave = sim.enemies.any(func(m):return m.get("pursuer",false))

			var advanced: bool = run.level == level + 1 if level < Run.FLOORS.size() else run.result == "victory"
			var ok: bool = map.doors.all(func(d):return d.open) and advanced and p.hp > 0.0 and sim.boss.hp <= 0.0 and profile.keys == level
			ok = ok and run.bosses == level and stats == profile.stats(hero)
			if args.has("explore"):
				ok = ok and sim.enemies.all(func(m):return m.get("pursuer",false))
				ok = ok and profile.heroes[hero].gear.weapon[3]>=0 and profile.heroes[hero].gear.armor[3]>=0
			if level==Run.FLOORS.size():
				ok = ok and run.escaping and saw_wave and p.pos.distance_to(map.start)<=54
				ok = ok and floor_stats.escape_time>0.0 and run.has_key
				print("%s escape %.1fs"%[hero,floor_stats.escape_time])
			var label := "pass" if ok else "FAIL"
			if reckless and run.result == "defeat":
				label = "expected defeat"
			elif not ok:
				failures += 1
				print("Failed at ",p.pos," next ",pilot.destination," command ",command," boss hp ",sim.boss.hp)
			if drinks: print("Potions used: ",drinks)
			print("%s L%d %s  %.1fs (boss %.1fs), %d kills, %d dodges, %.0f lost, %.0f HP" % [
				hero, level, label, elapsed,
				floor_stats.boss_time, floor_stats.kills, pilot.dodges, injury, p.hp])
			if not ok:
				break
		if reckless:
			if run.result != "defeat":
				failures += 1
		elif run.result != "victory" or profile.wins != 1:
			failures += 1
	quit(int(failures != 0))
