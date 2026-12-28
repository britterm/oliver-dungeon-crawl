# Capes & Catacombs release verification

Tested on Apple silicon with Godot 4.6.1, GDScript, Compatibility and a single-threaded Web export. All playthrough times below come from automated runs on seed 411. No human timing study has been conducted.

## Game logic and integration

- `SEEDS=1024 ./tools/test.sh --all` covers 5,120 distinct floor layouts. The dungeon suite checks reproducibility, collision, line of sight, room separation, navigation, chest spacing, difficulty consistency, key reachability and lock order. Each locked gate cuts off the next region. Opening the gates restores a route through the arena to the exit. Mean route lengths were 220, 239, 240, 258 and 259 tiles.
- 1,700 combat assertions exercise the twelve kits, named weapon moves, attack interruption, shot expiry, parry timing and counters, sprint exhaustion, halo multipliers, hard mode HP and all five bosses. Tests check repeatability, varied transitions, retreat healing and warnings at arena boundaries.
- Transactions use memory or temporary files. Regression cases include legacy six-hero saves, worn gear, permanent training, retained improvements, new unlocks, consumables, rejected sales, shared wallet and backup recovery.
- The fast session test places every hero at encounters and arranges final hits. It checks each gate, all 60 hero and floor combinations, single full-clear rewards, local and persistent key separation, victory, defeat and replay. The separate pilot suite traverses maps using real movement, combat and interaction commands.
- The screen harness draws menus, inventory, maps, arenas and normal and stacked halos. Browser automation uses disposable Chrome contexts. The debug picker and watchable demo have independent memory-only profiles.

## Balance measurements

The pilot sees warnings and knows the route to the key carriers. Its only purchases are hero unlocks with pre-funded test keys. In normal mode it uses starter gear and no potions. The full-clear route defeats every ordinary monster and collects a relic. The direct route follows the keys, so fast players can finish a floor sooner. Times are in simulated minutes.

| Full clear | Mossbell Keep | Glowcap Grotto | Cinder Citadel | Sunken Archives | Starfall Spire |
| --- | --- | --- | --- | --- | --- |
| Knight | 5.5 | 5.8 | 5.9 | 7.8 | 7.9 |
| Archer | 6.1 | 6.9 | 7.6 | 9.5 | 9.2 |
| Mage | 5.7 | 6.4 | 7.2 | 8.9 | 8.4 |

| Direct route | Mossbell Keep | Glowcap Grotto | Cinder Citadel | Sunken Archives | Starfall Spire |
| --- | --- | --- | --- | --- | --- |
| Knight | 3.7 | 3.8 | 4.0 | 5.0 | 5.1 |
| Archer | 4.3 | 4.4 | 5.6 | 6.3 | 6.9 |
| Mage | 4.3 | 4.3 | 5.1 | 6.0 | 5.6 |

The three starters completed normal runs at both 30 and 60 simulation steps per second. All nine unlockable characters also finished at 30 Hz. Disabling sprint, dodge and parry led to first-floor defeats for all three starters. In the hard-mode run the pilot can drink available potions below 45% health. A Knight without potions fell on floor five in an earlier hard-mode trial. The Knight used two potions to finish that floor in the follow-up.

Results vary by seed, player skill and upgrades. Layout checks cover many more seeds than combat playthroughs.

## Browser checks

`node tests/web.cjs` drives the release WebAssembly game in Chrome. Engine logs identify WebGL 2 and single-threaded Emscripten. Playwright checks the following.

- Web Audio output after a gesture, mute, settings persistence, input focus, viewport resizing and the displayed game title.
- Movement, Shift stamina cost, both Ctrl and Space, left-click, E + click, full Q charge and release, right-click parry input, F, Tab, map, pause and blur.
- Chest interaction, manual pickup and inventory pause. A simulated legacy save funds training and a key purchase, a Berserker unlock, equipment improvements and all three supply sales. Reloads verify both gear and wallet.
- Hard mode hides the minimap and keeps the full map. A mid-run change takes effect next run. Enemy hits, healing, potion consumption, defeat and retained gear are checked in the first area.
- Direct practice on each of the five floors, switching heroes, casting spells and selling a practice potion without changing the real profile.
- A complete Knight demonstration goes through fifteen gates and five boss encounters to victory. The first floor also exercises the clear reward. Holding Shift accelerates playback. The same combat and loot rules apply, with all demo progress discarded.
- Screenshots are written under output/playwright for visual review.

## Limits

Chrome on this Mac is the verified browser. Safari, Firefox, touch devices and gamepads were not tested. Gameplay requires a keyboard and mouse. Browser or OS shortcuts can intercept Ctrl combinations. Use Space when that happens. Use the same browser and port to keep progress. Reloading ends the current expedition. A local save can be cleared or overwritten by another tab. The Mac launcher uses Python 3 and a Terminal window. It is a local launcher, with no code-signing or notarization.
