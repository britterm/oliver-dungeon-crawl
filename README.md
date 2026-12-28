# Capes & Catacombs

**[Play in your browser](https://britterm.github.io/oliver-dungeon-crawl/)** · Desktop keyboard and mouse required.

![Oliver’s heroes at the dungeon entrance](assets/cover.png)

A five-floor fantasy adventure designed by Oliver. Start with a Knight, Archer or Mage. Hunt for three gate keys on each floor, challenge five bosses and recruit nine more heroes.

**[Practice any floor](https://britterm.github.io/oliver-dungeon-crawl/?debug=true)** — Pick Play, choose any of the twelve heroes, then select a floor. Practice starts with fresh equipment. All progress and settings in this mode disappear on reload. Your usual save stays untouched. Use [local practice](http://127.0.0.1:8731/?debug=true) while the launcher is running.

## Play on this Mac

**Double-click [Play.command](Play.command)** in Finder. Leave its Terminal window open. It opens [the game on this Mac](http://127.0.0.1:8731/) in your default browser. If the page was closed, double-click the launcher again. Press Control-C in the serving Terminal when done.

The local launcher needs Python 3, a keyboard and mouse, and a desktop browser with WebGL 2. The launcher uses this Mac’s existing Python installation. Keep the launcher, tools and web files together. A downloaded archive must be extracted first. The launcher serves only the local game on loopback. Opening index.html as a file will not start WebAssembly correctly.

**First adventure** — Choose Play, pick a hero and enter the dungeon. Press F at the sparkling chest. Watch the red warnings on the floor and dodge before they fill. Each region has a randomly chosen enemy carrying its gate key. Open the Copper, Jade and Boss gates in order with F. These keys last for one floor only. Look for dropped keys and remaining enemies on the map with M.

**Find a relic** — Defeat every ordinary foe while the boss is alive. A purple chest appears just outside the arena. Open it to claim your hero’s special weapon. Equip it in Tab. You can fight the boss without clearing the floor.

**Face the crown** — Fight King Ribbit in Mossbell Keep, Queen Morella in Glowcap Grotto, Emberwing in Cinder Citadel, Duke Inkwell in the Sunken Archives and the Star Eater in Starfall Spire. Each boss chooses attacks at random and changes tactics at half health. Collect the gold unlock key dropped by the boss and press F at the spinning portal. Each new floor restores full health.

**Hard mode** — Toggle it in Settings before starting a run. All enemies, including bosses, get 25% more HP. Enhanced monsters can have one, two or three distinct halos. The minimap disappears. M still opens the full floor map. Changing this setting mid-run affects the next run.

For a demonstration, choose **How to play → Watch a run** from the title screen. Shift speeds it up. Esc leaves. The demo uses a separate temporary inventory.

| Control | Action |
| --- | --- |
| WASD or arrows | Move in eight directions |
| Hold Shift | Sprint until stamina runs out. Rest or walk to recharge |
| Ctrl or Space while moving | Dodge with a short window of protection. Space avoids Mac and browser shortcuts |
| Right-click or R | Parry just before impact to prevent damage, recover stamina and counter a nearby attacker |
| Move mouse and left-click | Aim and attack. Hold to repeat |
| Hold E and left-click | Use the weapon’s second attack |
| Hold Q, then release | Charge the hero’s special. A full bar gives maximum power |
| F | Unlock a gate, open a chest, take loot or enter the portal |
| Tab | Pause for inventory, equip gear, improve the equipped piece or toggle auto-pickup |
| H | Drink a health potion |
| M | Show the map. The white diamond is you and the crown marks the boss |
| Esc or P | Pause or go back. Use the mouse or arrow keys and Enter in menus |

Arrows and other projectiles fade at the end of their range. Pushing or pulling a monster interrupts its attack. Bosses resist displacement. Red sword halos raise damage, green hearts raise health and blue arrows raise speed. Each boost is 50%. Heroes and ordinary enemies heal in battle. Bosses heal only outside the arena. Walk back across the dotted threshold to retreat.

## Treasure and progress

Coins and gold unlock keys belong to the whole party. The portal leaves the gold key in your wallet. A purchased key costs 100 coins. Unlocking a hero spends keys once. In **Shop** select a hero and sell one or five supplies at a time. Each rivet earns 6 coins, each whetstone 8 and each potion 5.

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

Each hero keeps their own armor, weapons, whetstones, rivets and potions, even after defeat. Auto-pickup only collects. Compare the gains in Tab and choose what to equip. A whetstone improves the equipped weapon and a rivet improves the equipped armor, up to two improvements per piece. Each class has a starter weapon, two named finds and a full-clear relic. All 36 named weapons have special effects shown in inventory. Duplicate gear becomes four coins, or 24 for a spare relic. Potions heal up to 45 HP and drop from 2% of regular loot rolls and 9% of ordinary chests. Permanent health, weapon and armor training costs 40, 85 and 160 coins per tier, for the selected hero only.

**Save scope** — Existing heroes, equipment slots and improvements carry over from the six-hero version. The old Moonlit and Royal weapons gain class-specific names and abilities. Transactions save locally as they happen. Reload returns to the menu with collected progress. The current floor, position, unclaimed drops and spent potions do not return. Use the same normal browser profile, hostname and port. Clearing site data erases progress. Private sessions and blocked storage may lose saves. Keep only one active game tab to avoid competing saves. Native Godot play uses a separate profile. There are no accounts or cloud saves.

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
```

Use `--quick` to skip the long demo or `--demo-only` for the five-floor playback. Screenshots go to output/playwright/. Use GAME_URL for another local test server. Adding `?seed=411` to the URL repeats a layout. Adding `inspect=1` publishes a read-only snapshot of game state for local test assertions. The game never sends it anywhere.

## Editing

- [release checklist](BACKLOG.md), [contributor guide](AGENTS.md) and [credits](assets/CREDITS.md).
- combat/roster.gd defines hero and enemy stats, abilities, regeneration, dodge and halo tuning. combat/bosses.gd defines attack choices and patterns. combat/relics.gd defines all the weapon effects.
- dungeon/settings.gd controls room counts, pack sizes, themes and routes. Regenerate art with Godot’s headless script option on dungeon/forge.gd and art/bake.gd, then reimport.
- core/economy.gd defines prices, gear, duplicates, potion healing and loot weights. core/profile.gd stores versioned JSON under user:// with a backup and an immediate localStorage mirror on Web.
- The [Godot notices](assets/engine-license.txt) and both font licenses ship with the export. Sound effects use short synthesized transients. The four original instrumental tracks and the cover are documented in the credits.

To create a portable copy after testing the export, run `python3 tools/package.py` in the Git checkout. Choose a reviewed revision with `--ref` when sharing. The ZIP includes the committed project files, the launcher and the web build. It excludes local saves, test output and Git history.
