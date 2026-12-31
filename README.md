# Capes & Catacombs

**[Play in your browser](https://britterm.github.io/oliver-dungeon-crawl/)** · Desktop keyboard and mouse required.

![Oliver’s heroes at the dungeon entrance](assets/cover.png)

A five-floor fantasy adventure designed by Oliver. Start with a Knight, Archer or Mage. Hunt for three gate keys on each floor, challenge five bosses and recruit nine more heroes.

## Practice without saving

[Open the practice version](https://britterm.github.io/oliver-dungeon-crawl/?debug=true) or [practice on this Mac](http://127.0.0.1:8731/?debug=true) while the launcher is running. Choose **Play**, pick any of the twelve heroes, then open **Practice menu**.

- **Enemy run** starts in the Star Eater’s lair with the boss defeated, the key collected and the first wave arriving. Follow the arrows to the entrance. To rehearse one stretch, open **Rooms** on floor 5, turn **Enemy run** on, then select any room. Each start begins a fresh wave there.
- Pick a **floor name** for a full crawl. **Rooms** shows the connections, treasure, key carriers and gates for that layout. Choose a room to start inside it with earlier gates open. A gate shortcut gives you the right key to test F. **Relic chest** sets up a full clear with the boss alive.
- Choose a **boss name** for a sealed duel or **Half HP** for its second phase. A duel ends in the arena. To continue the crawl after a boss, pick the **Boss** tile on the room diagram instead.
- Jump straight to the **Secret room**, any portal report, either ending, the shop or upgrades. **+1000 coins** funds purchases in practice. Reports count only what happened during the shortcut and subsequent play.
- During practice press **J** to leave the current run for the menu or **T** to retry your last start on the same layout. **New layout** rolls a fresh seed. Set a specific starting seed with [debug=true&seed=411](https://britterm.github.io/oliver-dungeon-crawl/?debug=true&seed=411).

Your practice wallet, gear, upgrades and settings last until you reload the page. The regular save stays untouched. Hard mode still hides the maps while playing.

## Play on this Mac

**Double-click [Play.command](Play.command)** in Finder. Leave its Terminal window open. It opens [the game on this Mac](http://127.0.0.1:8731/) in your default browser. If the page was closed, double-click the launcher again. Press Control-C in the serving Terminal when done.

The local launcher needs Python 3, a keyboard and mouse, and a desktop browser with WebGL 2. The launcher uses this Mac’s existing Python installation. Keep the launcher, tools and web files together. A downloaded archive must be extracted first. The launcher serves only the local game on loopback. Opening index.html as a file will not start WebAssembly correctly.

**First adventure** — Choose Play, pick a hero and enter the dungeon. Press F at the sparkling chest. Watch the red warnings on the floor and dodge before they fill. Each region has a randomly chosen enemy carrying its gate key. Open the Copper, Jade and Boss gates in order with F. These keys last for one floor only. Look for dropped keys and remaining enemies on the map with M.

**Find two relics** — Defeat every ordinary foe while the boss is alive. A purple chest appears just outside the arena with your hero’s relic weapon and armor. Leave room for one of each, then open Tab to equip them. You can fight the boss without clearing the floor.

**Face the crown** — Fight King Ribbit in Mossbell Keep, Queen Morella in Glowcap Grotto, Emberwing in Cinder Citadel, Duke Inkwell in the Sunken Archives and the Star Eater in Starfall Spire. Each boss chooses attacks at random and changes tactics at half health. Collect the gold unlock key dropped by the boss and press F at the spinning portal. Each new floor restores full health.

**Visit the portal** — On floors 1–4, use the portal in the cleared arena to see your kills, damage taken, parries, treasure and time. Visit the Lantern Shop or Upgrades, then return to the same arena for anything you missed. Enter the portal again with F when ready, or go straight to the next floor from the report. Defeat ends the crawl.

**Escape to the surface** — When the Star Eater falls, enemies pour out of pink rifts. Grab the gold key and follow the gold arrows back to the **starting room of floor 5**. The arrows follow the corridors even in hard mode. New pursuers drop no loot. You can sprint past them. Press F at the golden portal for your report and escape time, then choose **To the surface** to win. Visiting the shop here pauses the swarm. Going back into the dungeon resumes it.

**Hard mode** — Toggle it in Settings before starting a run. All enemies, including bosses, get 25% more HP. Enhanced monsters can have one, two or three distinct halos, with pairs the most common. Both maps are disabled, including M and the pause menu map. Changing this setting mid-run affects the next run.

**A tiny secret** — Look for a glint in Mossbell Keep. F investigates it. Use F or Esc to return.

**Chromebook dodge** — Keep W held as you sprint upward. Quickly release and press Shift again to roll without a third key. You can keep holding Shift after the roll to continue sprinting. This works in all directions.

For a demonstration, choose **How to play → Watch a run** from the title screen. Shift speeds it up. Esc leaves. The demo uses a separate temporary inventory.

| Control | Action |
| --- | --- |
| WASD or arrows | Move in eight directions |
| Hold Shift | Sprint until stamina runs out. Rest or walk to recharge |
| Release and re-press Shift while moving | Dodge with only two keys. Press Shift again within a quarter second |
| Space, Ctrl, X or middle mouse while moving | Dodge in your movement direction, including during a sprint. Try X or the mouse if your keyboard misses a combination |
| Right-click or R | Parry just before impact to prevent damage, recover stamina and counter a nearby attacker |
| Move mouse and left-click | Aim and attack. Hold to repeat |
| Hold E and left-click | Use the weapon’s second attack |
| Hold Q, then release | Charge the hero’s special. A full bar gives maximum power |
| F | Unlock a gate, open a chest, take loot or enter the portal |
| Tab | Pause for inventory, equip gear, improve the equipped piece or toggle auto-pickup |
| H | Drink a health potion |
| M | Show the map in normal dungeon play. The white diamond is you and the crown marks the boss |
| Esc or P | Pause or go back. Use the mouse or arrow keys and Enter in menus |

Arrows and other projectiles fade at the end of their range. Pushing or pulling a monster interrupts its attack. Bosses resist displacement. Red sword halos raise damage, green hearts raise health and blue arrows raise speed. Each boost is 50%. Heroes and ordinary enemies heal in battle. Bosses heal only outside the arena. Walk back across the dotted threshold to retreat.

Look for an **!** when a monster spots you and calls nearby allies. They can follow you through open doors and around corners. Only certain boss attacks carry elements. Ordinary enemies, reinforcements and King Ribbit use physical attacks. A red outline marks each attack’s footprint. On circles, the spark travels around the rim as the inner ring expands. In lanes, chevrons show the direction and the bright trail fills toward the tip. Dodge before the sweep finishes. Colored symbols warn of these elemental moves.

| Boss move | Element | On hit |
| --- | --- | --- |
| Queen Morella’s radial volley | Spores | Reduce regeneration for 3 seconds |
| Emberwing’s three breath lanes | Fire | Burn twice for 2 HP each |
| Duke Inkwell’s wave and diving splash | Tide | Slow movement for about 1.5 seconds |
| The Star Eater’s radial volley and constellation | Starlight | Drain 21 stamina and delay recovery |

## Treasure and progress

Coins and gold unlock keys belong to the whole party. The portal leaves the gold key in your wallet. A purchased key costs 100 coins. Unlocking a hero spends keys once.

In **Shop**, choose a hero and buy potions for 18 coins, gear for 140 or rare gear for 230. Each rivet sells for 6 coins, each whetstone for 8 and each potion for 5. Spare gear sells for 18, 32 or 48 coins by rarity, plus 7 per improvement. Starter and equipped pieces are protected. Relics come only from the full-clear chest.

| Hero | Cost | Special |
| --- | --- | --- |
| Knight | Starter | Sunwheel knocks enemies away |
| Archer | Starter | Starfall fires piercing arrows |
| Mage | Starter | Starfire sweeps a wide beam |
| Berserker | 3 keys | Blood Moon steals health |
| Druid | 5 keys | Rebloom heals and blasts nearby enemies |
| Tempest | 7 keys | Thunderstep dashes through enemies |
| Rogue | 4 keys | Shadow Waltz dashes and spins a ring of knives |
| Bard | 5 keys | Encore chains a chord and restores stamina |
| Paladin | 6 keys | Sanctuary smites, heals and grants protection |
| Frost | 7 keys | Whiteout freezes a swath of enemies |
| Alchemist | 8 keys | Fireworks launches five bursting rockets |
| Reaper | 9 keys | Midnight sweeps in a circle and steals health |

Each hero keeps up to **10 weapons and 10 armor pieces**, including starters, plus their own whetstones, rivets and potions. Defeat preserves carried gear. Each hero has 18 weapon designs and 18 armor designs. Each set includes a starter, 16 randomized finds and one full-clear relic. Rare designs appear more often on deeper floors. Designs have individual names and icons, with some enchantments shared across classes.

Three alternate weapon types per hero change both click attacks and keep the same Q special. Try a short sword, greatsword or rapier with the Knight, or a longbow, crossbow or shortbow with the Archer. Select a piece in Tab to see what it does. The character picker shows the equipped moves.

Auto-pickup only collects. In Tab, compare gear and equip your favorite pieces. Use whetstones on equipped weapons and rivets on equipped armor, up to two improvements per piece. Duplicate gear becomes four coins, or 24 for a spare relic. When a bag fills, new gear stays on the floor. Sell a spare directly from Tab to make space. Whetstones and rivets each appear on 5% of regular enemy loot rolls and 20% of ordinary chest rolls. Potions heal up to 45 HP and drop from 2% of regular loot rolls and 9% of ordinary chests. Permanent health, weapon and armor training costs 40, 85 and 160 coins per tier, for the selected hero only.

**Save scope** — Existing heroes, equipment slots and improvements carry over from the six-hero version and the 13-design armory. The old Moonlit and Royal weapons gain class-specific names and abilities. Transactions save locally as they happen. Reload returns to the menu with collected progress. The current floor, position, unclaimed drops and spent potions do not return. Use the same normal browser profile, hostname and port. Clearing site data erases progress. Private sessions and blocked storage may lose saves. Keep only one active game tab to avoid competing saves. Native Godot play uses a separate profile. There are no accounts or cloud saves.

## GitHub Pages

Pushes to the GitHub main branch run the [Pages workflow](.github/workflows/pages.yml). It verifies the official Godot 4.6.1 downloads, runs the headless tests, exports the game and deploys the web folder. A failed build leaves the last successful deployment online. The hosted game has its own browser save, separate from the Mac launcher.

## Build and serve

This folder is the Godot project. Open project.godot in **Godot 4.6.1** with matching export templates. Run with F6 from main.tscn or F5 from the project. The [Web preset](export_presets.cfg) uses the Compatibility renderer and single-threaded WebAssembly. The game and fonts are self-contained.

```sh
./tools/export.sh
./Play.command --no-browser
```

Scripts use the Godot app in /Applications, then godot4 or godot on PATH. Set GODOT_BIN to override. The prebuilt web folder is local and excluded from Git. A fresh clone builds on first launch if the editor and templates are installed. Rebuild after edits. For static hosting, copy every index.* file from web together and serve .wasm as application/wasm. A different origin has its own progress.

## Verification

```sh
./tools/test.sh
SEEDS=1024 ./tools/test.sh --all
```

The first command includes combat, profile, inventory, screens, floor gates, 640 generated layouts and three complete starter runs. The extended suite covers all rooms, 60 Hz, unlocked heroes, hard mode and the effect of disabling sprint, dodge and parry. Test logs go to output/. The integration scenarios and measured times are in [QA.md](QA.md).

For browser regression tests, run the local server and use a separate terminal with Node, Playwright and Chrome. Playwright uses a disposable browser context. A pre-funded test wallet exercises the store without touching a personal save.

```sh
npm install --no-save --package-lock=false playwright@1.51.1
node tests/web.cjs
node tests/practice.cjs --elements
node tests/portal.cjs
```

For web.cjs use `--quick` to skip the long demo or `--demo-only` for the five-floor playback. The practice test checks room choices, enemy waves, retries, reports and isolated progress. The optional `--elements` flag captures all four elemental warnings. The separate portal test plays a real-time duel with King Ribbit and tries the post-fight options. Screenshots go to output/playwright/. Use GAME_URL for another game server. Adding `?seed=411` to the URL repeats a layout. Adding `inspect=1` publishes a read-only snapshot of game state for local test assertions. The game never sends it anywhere.

## Editing

- [release checklist](BACKLOG.md), [contributor guide](AGENTS.md) and [credits](assets/CREDITS.md).
- combat/roster.gd defines hero and enemy stats, abilities, regeneration, dodge and halo tuning. combat/bosses.gd defines attack choices and patterns. combat/relics.gd defines all the weapon effects.
- dungeon/settings.gd controls room counts, pack sizes, themes and routes. Regenerate art with Godot’s headless script option on dungeon/forge.gd and art/bake.gd, then reimport.
- core/practice.gd sets up a fresh, temporary run for each choice in ui/practice.gd. art/sprites.gd draws the combat warnings.
- core/economy.gd defines prices, gear, duplicates, potion healing and loot weights. core/armor.gd defines armor bonuses. core/profile.gd stores versioned JSON under user:// with a backup and an immediate localStorage mirror on Web.
- The [Godot notices](assets/engine-license.txt) and both font licenses ship with the export. Sound effects use short synthesized transients. The four original instrumental tracks and the cover are documented in the credits.

To create a portable copy after testing the export, run `python3 tools/package.py` in the Git checkout. Choose a reviewed revision with `--ref` when sharing. The ZIP includes the committed project files, the launcher and the web build. It excludes local saves, test output and Git history.
