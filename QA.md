# Capes & Catacombs release verification

Tested on Apple silicon with Godot 4.6.1, GDScript, Compatibility and a single-threaded Web export. All playthrough times below come from automated runs on seed 411. No human timing study has been conducted.

## Game logic and integration

- `SEEDS=1024 ./tools/test.sh --all` covers 5,120 distinct floor layouts. The dungeon suite checks reproducibility, collision, line of sight, room separation, navigation, chest spacing, difficulty consistency, key reachability and lock order. Each locked gate cuts off the next region. Opening the gates restores a route through the arena to the exit. Mean route lengths were 220, 239, 240, 258 and 259 tiles.
- 2,268 combat checks exercise the twelve kits, named weapon moves, attack interruption, shot expiry, parry timing and counters, sprint exhaustion, halo combinations, hard mode HP and all five bosses. They cover group alerts, pursuit, floor-specific elements, varied boss patterns, retreat healing and warnings at arena boundaries.
- 5,701 gear checks cover form IDs, weapon and armor bonuses, relics, shop purchases, sales, full bags, duplicates, randomized pools and gear swaps. The run tests put a key and an armor relic at the same spot with a full bag, collect the key, sell a spare and recover the relic.
- The art harness checks 435 distinct icons and 1,080 render combinations, including walking in the secret room, moving through a charged cast and keeping the body anchored at release. It checks the round ends and sides of each warning lane against the combat distance rule and draws overlapping circles and 15-way volleys at four points in the countdown.
- Input tests cover the 160 ms dodge buffer, late movement, the direction held at the press, cooldown expiry, single activation and clearing pending presses on pause. They also simulate the keyboard losing W immediately before a dodge and Ctrl appearing on a repeating W event.
- Transactions use memory or temporary files. Regression cases include legacy six-hero saves, worn gear, permanent training, retained improvements, new unlocks, consumables, rejected sales, shared wallet and backup recovery.
- The fast session test places every hero at encounters and arranges final hits. It checks each gate, all 60 hero and floor combinations, single full-clear rewards, local and persistent key separation, victory, defeat and replay. The separate pilot suite traverses maps using real movement, combat and interaction commands.
- On 1,024 fifth-floor seeds the escape test follows the actual guide around walls to the starting room. It checks wave warnings, the cap of 16 pursuing reinforcements, continued waves after kills, no loot farming, death before the portal and the separate practice rules. It also checks that standing still can be fatal. The initial group has up to five monsters. Later waves arrive every 5.4 seconds, accelerating to 3.4 seconds.
- The practice suite checks every generated room, all three gate approaches and their carriers, relics, half-health fights, active escape waves, each portal, the secret and both outcomes. An additional 96-seed run exercised 8,160 room jumps, 1,440 gates and 1,824 mid-escape starts. The screen test checks camera placement, clickable areas, retry shortcuts and the normal-mode guard.
- The screen harness draws menus, inventory, maps, arenas and normal and stacked halos. Browser automation uses disposable Chrome contexts. The debug picker and watchable demo have independent memory-only profiles.

## Balance measurements

The pilot sees warnings and knows the route to the key carriers. Its only purchases are hero unlocks with pre-funded test keys. The two tables use starter gear and no potions at 30 Hz on normal difficulty. The full-clear route defeats every ordinary monster and collects both relics. The direct route follows the keys, so fast players can finish sooner. Times are in simulated minutes and include the fifth-floor escape.

| Full clear | Mossbell Keep | Glowcap Grotto | Cinder Citadel | Sunken Archives | Starfall Spire |
| --- | --- | --- | --- | --- | --- |
| Knight | 4.8 | 5.1 | 5.4 | 6.3 | 7.5 |
| Archer | 6.0 | 6.3 | 7.1 | 8.9 | 9.4 |
| Mage | 5.2 | 5.9 | 6.2 | 7.4 | 8.2 |

| Direct route | Mossbell Keep | Glowcap Grotto | Cinder Citadel | Sunken Archives | Starfall Spire |
| --- | --- | --- | --- | --- | --- |
| Knight | 3.3 | 3.2 | 4.0 | 4.2 | 6.0 |
| Archer | 4.3 | 4.3 | 5.1 | 6.7 | 7.8 |
| Mage | 3.6 | 4.0 | 4.5 | 5.1 | 6.4 |

The full suite completed 21 five-floor runs. In the two tables above, the escape alone took between 60.0 and 68.5 seconds. The 60 Hz starters, nine unlockable heroes and three hard-mode starters could drink potions from their own bags below 45% HP. Disabling sprint, dodge and parry led to first-floor defeats for all three starters.

Results vary by seed, player skill and upgrades. Layout checks cover many more seeds than combat playthroughs.

## Browser checks

`node tests/web.cjs` drives the release WebAssembly game in Chrome. Engine logs identify WebGL 2 and single-threaded Emscripten. Playwright checks the following.

- Web Audio output after a gesture, mute, settings persistence, input focus, viewport resizing and the displayed game title.
- Movement, sprint stamina, upward dodges with W and Up Arrow while holding Shift, Ctrl, Space, X, a late movement input and middle click. A separate test holds W continuously and re-presses Shift after 65 ms without a third key. Also left-click, E + click, full Q charge and release, right-click parry, F, Tab, map, pause and blur.
- Chest interaction, manual pickup and inventory pause. A simulated legacy save funds training, a key purchase, a Berserker unlock, equipment improvements and all three supply sales. The shop tests purchase a short sword and new armor, use both attacks, inspect the equipped moves after reload and sell the pieces. Reloads verify both gear and wallet.
- Hard mode hides the minimap and blocks M and the pause menu map. A mid-run change takes effect next run. Enemy hits, healing, potion consumption, defeat and retained gear are checked in the first area.
- Direct practice on each of five floors and in all five boss arenas, switching heroes, casting spells, entering and leaving the secret room, and selling a practice potion without changing the real profile.
- A complete Knight demonstration goes through fifteen gates, five boss encounters and five floor reports to victory. The first floor exercises both relic drops. On the last floor the test verifies rifts, reinforcements, a return to the starting coordinates before victory and a nonzero escape time. Holding Shift accelerates playback. The same combat and loot rules apply, with all demo progress discarded.
- `node tests/practice.cjs` clicks the rendered practice buttons. It verifies the first reinforcements, a same-layout retry, mid-route escapes, the secret, room counts on all five maps, gates, relics, phase two on all bosses, both endings and a fresh profile after reload. It captures the first second-phase warning during windup for each boss. The optional `--elements` check verifies the 15-way spore volley on seed 10 and flame, tide and star attacks on seed 1. The secret-room walk also covers fading footstep sparks, which disappear before they can shrink into invalid polygons.
- `node tests/portal.cjs` drives the Berserker through a King Ribbit duel using mouse and keyboard input. It checks the key, kill total, report, shop, upgrades, return to the cleared room and practice completion.
- Screenshots are written under output/playwright for visual review.

## Limits

Chrome on this Mac is the verified browser. A supplementary Chrome check passed 16 upward dodges across both W key cases, both orders of pressing W and Shift, and four inputs (Ctrl, Space, re-pressing Shift and a simulated W release just before Space). There was no physical Chromebook available for the keyboard test. Safari, Firefox, touch devices and gamepads were not tested. Gameplay requires a keyboard and mouse. The exact cause of the reported upward dodge failure is unconfirmed. Standard held sprint chords worked in the previous build under automation. The game remembers the sprint direction for 75 ms in case a chord drops the direction key. Holding W and re-pressing Shift within 260 ms avoids any need for a third simultaneous key. The game cannot detect a keystroke that the keyboard or OS never sends. Use the same browser and port to keep progress. Reloading ends the current expedition. A local save can be cleared or overwritten by another tab. The Mac launcher uses Python 3 and a Terminal window without code-signing or notarization.
