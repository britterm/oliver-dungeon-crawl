# Release verification

Tested on 27 December 2026 on Apple silicon with Godot 4.6.1, GDScript, the Compatibility renderer and a release Web export. This is a record of automated playtests and visual inspection. No human timing study has been conducted.

## Game logic and integration

- `SEEDS=1024 ./tools/test.sh --all` checks 3,072 seeded layouts across three themes. The generator suite flood-fills walkable tiles, checks room separation, minimum route length, exit access, boss retreat, chest and enemy spacing, path traversal, wall collisions and deterministic reproduction. Shortest routes averaged 219, 239 and 239 tiles respectively.
- 180 combat checks cover normalized movement, sprint, dodge grace, damage, healing, the full halo multiplier matrix, all 18 hero attacks, projectile collisions, enemies and boss attack and retreat behavior. An arrow fired at point-blank range now sweeps the whole segment. Regression coverage includes that case and a wall blocking a projectile.
- Profile tests cover class-local equipment, improvements, potions, each permanent tier and cap, affordability, shared coins and keys, irreversible unlocks and backup recovery. The fast run test places heroes at encounters and sets up final hits to isolate transitions and duplicate reward checks. It is separate from the full simulations.
- The integrated pilot chooses movement, aim, dodge, sprint, weapon, charge and interaction commands. It sees geometry and attack warnings. All three starters and all three purchased heroes won from floor 1 through floor 3 on seed 411 without drinking a potion, equipping loot or buying a stat upgrade. Test wallets fund the three unlock purchases. Starter runs passed at 30 and 60 simulation steps per second. With sprint and dodge both disabled, the three starters fell on floor 1 on this seed.
- The screen harness exercises all six heroes, menus, inventory, map, floor palettes, all three halos, arena rendering and end states. Automated tests use isolated browser contexts, temporary saves or memory-only profiles.

## Balance measurements

Elapsed simulated minutes, including combat, rounded to one decimal. The pilot sprints and knows the route. The first table uses side trips through every room. The second heads straight to the boss.

| Exploring | Mossbell Keep | Glowcap Grotto | Cinder Citadel |
| --- | --- | --- | --- |
| Knight | 5.9 | 6.6 | 7.0 |
| Archer | 6.5 | 7.5 | 8.6 |
| Mage | 6.0 | 6.8 | 8.0 |

| Direct route | Mossbell Keep | Glowcap Grotto | Cinder Citadel |
| --- | --- | --- | --- |
| Knight | 3.2 | 3.8 | 4.2 |
| Archer | 3.8 | 4.7 | 5.3 |
| Mage | 3.4 | 4.1 | 4.7 |

The 5–10 minute goal holds for the exploration trials. Direct paths and experienced players using upgraded or unlocked heroes can finish sooner. Survival and times on other seeds depend on execution, starting equipment and the encounters rolled. Generation coverage is much broader than full playthrough coverage.

## Browser checks

`node tests/web.cjs` drives the exported WebAssembly game in Chrome using Playwright. Engine logs identify WebGL 2 and single-threaded Emscripten. The run checks the following.

- Web Audio output after a gesture and silence after mute, settings persistence and viewport resizing.
- Keyboard and mouse movement, Shift, both Ctrl and Space, left-click, E + click, full Q charge and release, F, Tab, map, pause and focus loss. A direct window blur hook covers cases Godot’s original notification missed.
- Actual chest opening, manual pickup, bag pause and reload. A separate pre-funded fixture covers buying training and a key, rejecting another purchase, unlocking and starting Berserker, equipping and improving a weapon, and preserving the result across reloads.
- Enemy hits in the first room, potion consumption, death, restart and a further reload.
- A complete Knight demonstration against the release game, including all three boss fights, key pickups, exits, victory, three total keys, and no change to the spectator’s saved progress. The demo speeds up the simulation while Shift is held. It uses the same combat, damage and loot rules. This portion is driven by the pilot, while the other browser checks use Playwright mouse and keyboard input.
- Screenshot review of the title, roster, shop, inventory, map, halo indicators, boss attacks, defeat and victory. Text weight, entrance directions and halo overlap were adjusted after review.

## Limits

Chrome on this Mac is the verified browser. Safari, Firefox, touch devices and gamepads were not tested. Gameplay requires a keyboard and mouse. Browser or OS shortcuts can intercept Ctrl combinations. Use Space when that happens. Use the same browser and port to keep progress. Reloading ends the current expedition. A local save can be cleared or overwritten by another tab. The Mac launcher uses Python 3 and a Terminal window. It is a local launcher, with no code-signing or notarization.
