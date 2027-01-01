# Capes & Catacombs release checklist

## Sharing the game

- [x] Use the game title for the repository, Pages links and accessible game label. Keep the designer’s signature in the hidden room and omit the name from the title screen and public guides. Preserve existing saves.

## Practice destinations and attack warnings

| Milestone | Depends on | Acceptance | Status |
|---|---|---|---|
| Jump to any encounter | Run, map, temporary profile | Start the enemy run with live rifts, all rooms across five floors, each gate, relic, secret, both boss phases, reports and endings. Preserve genuine interactions and protect saved games. | Passed |
| Practice menu | Jump to any encounter | Show the selected seed's connected rooms, treasure and shortcuts. Return or retry on the keyboard. Start the camera on the hero. Support live waves in all 19 fifth-floor rooms. | Passed |
| Attack forecasts | Combat geometry | Show precise, animated danger boundaries, timing, direction and elemental cues, including overlapping patterns and round lane caps. | Passed |
| Verify and ship | All above | Exercise starts and retries, seed coverage, live encounters, user save isolation and rendered warnings in the Web build. Review the files for the Mac launcher and Pages. | Passed |

## Escape to the surface

These changes supersede the previous final portal, elemental attacks and catalog size.

| Milestone | Depends on | Acceptance | Status |
|---|---|---|---|
| Combat | Boss patterns | Only selected boss moves on floors 2–5 carry a matching elemental warning and effect. Ordinary attacks stay physical. | Passed |
| Controls | Input buffer | Dodge north with W held on a keyboard that cannot send a third simultaneous key. Keep normal bindings and handle focus loss. | Passed |
| Heroes | Animated actors | The secret room supports walking and idle motion. Q stays grounded while stationary and moving. | Passed |
| Collection | Armory | Each hero gets 18 designs per slot, including three alternate weapon types. Carry ten, preserve old saves, improve supply odds and show every item. | Passed |
| Escape | Fifth floor and portal | Survive waves, collect the final key and use the surface gate at the entrance. Test defeat, practice, report and victory. | Passed |
| Release | All above | Verify generated paths, pilots, actual Web build, launcher, public files and save migration. | Passed |

## The armory and portal update

This update supersedes the earlier gear counts and hard-mode map rules.

| Milestone | Depends on | Acceptance | Status |
|---|---|---|---|
| Armory | Existing saves | Preserve carried gear and upgrades, support ten of each type per hero, roll varied class kits and award two different relics on a clear | Passed |
| Trade and inventory | Armory | Per-item art, compare, equip, improve, sell spare items, buy potions and expensive gear with correct prices and limits | Passed |
| Encounters | Combat | Reduce HP, alert nearby packs, pursue through doors, show elemental attacks on floors 2–5, mix hard halos, disable all hard maps | Passed |
| Portal | Encounters and trade | Show floor stats after every boss, shop, train, resume same room or advance exactly once. No access after defeat | Passed |
| Discoveries | Dungeon | Hidden author room with a safe way back. Debug menu starts each of five bosses with an isolated profile | Passed |
| Upward sprint dodge | Controls | Buffer a quick press once, preserve direction and allow a late movement key. Test both north bindings, Ctrl, Space, X and middle mouse in Chrome | Passed |
| Release | All above | Verify pilots, migration, generation, portal and boss practice in the exported game, update the guide and review the public files | Passed |

## Dungeon expansion

| Milestone | Depends on | Acceptance | Status |
|---|---|---|---|
| Save and economy | Original release | Preserve old equipment, add six unlocks, four weapon slots per class, reduced potion odds and validated sales | Passed |
| Dungeon | Generator | Five themes, two route gates and an arena lock. Every carrier reachable before its lock over many seeds, reward outside arena | Passed |
| Battle | Roster and economy | Twelve kits, 36 weapon effects, finite projectiles, parry, stamina, displacement interrupts, unpredictable bosses, hard HP and halos | Passed |
| Adventure | Dungeon and battle | Three local keys, no currency crossover, one clear chest and fifth-floor ending | Passed |
| Presentation | Roster and dungeon | Name, portraits and sprites, attack effects, compact halos, richer scenery and maps, readable HUD | Passed |
| Menus | Adventure and economy | Sell supplies, toggle hard, inspect equipment effects and launch isolated debug floors from URL | Passed |
| QA and release | Integrated game | Headless suite, complete five-floor pilots, exported browser interaction, save migration, debug isolation, docs and source prepared for Pages | Passed |

## Original release milestones

The entries below record the initial three-floor release. The expansion above supersedes its counts and gate rules.

Items are marked complete after integration checks. Dependencies appear in parentheses. All work stays at this repository root.

## 1. Foundation

- [x] A1 Capture all sections of the v0.3 design, review comments and resolve open decisions. Preserve the confirmed controls and progression.
- [x] A2 (A1) Establish project, module contracts, test ownership and renderer. Godot 4.6.1 and Web no-threads templates available locally.
- [x] A3 (A2) Configure InputMap, camera and fixed simulation. WASD and arrows normalize, pointer aims in world coordinates, focus loss pauses, inventory cannot leak clicks.

## 2. Adventure

- [x] B1 (A2) Configure six heroes. Verify different attributes, primary and alternate, Q hold and release, sprint and directional invulnerable dodge with recovery.
- [x] B2 (B1) Resolve combined HP deltas. Verify simultaneous hit and regen, clamps, no resurrection, ordinary enemies healing during combat, bosses healing only after retreat.
- [x] B3 (A2) Generate three deterministic floor themes with side rooms, loot, corridors and arenas. Flood test across hundreds of seeds, check walkability, spacing and reproducibility.
- [x] B4 (B2,B3) Integrate nine enemy types and three different bosses. Verify pursuit, attack warnings, halo icons and stat multipliers, readable health bars and retreat.
- [x] B5 (B4) Enforce boss gate. One key per kill, including manual pickup. Advance in order, preserve inventory, show final summary, restart after victory or defeat.
- [x] B6 (B5) Tune base-gear completion for each starter. Measure routes, survival and timing, compare against 5–10 minutes per floor.

## 3. Collections

- [x] C1 (B1) Roll class-specific chests once. Kills yield optional coins, potions, gear or improvements. Test manual and auto-pickup, uncollected loot left behind.
- [x] C2 (C1) Compare and switch weapons and armor, apply upgrades to individual items, drink capped potions in paused inventory. Collection never equips or consumes.
- [x] C3 (B1) Add shared wallet, key exchange, permanent tiers and three differently priced unlocks. Reject duplicate, locked, capped and unaffordable transactions.
- [x] C4 (C2,C3) Save each transaction and carry equipment, potions, upgrades, settings and unlocks independently across defeat, victory, hero switch and reload. Test corrupt data recovery.

## 4. Presentation

- [x] D1 (A3,C3) Title, selection, unlock and training screens. Show costs, wallet and ability previews. Support keyboard and mouse.
- [x] D2 (B4,C2) Gameplay HUD, navigation, pause and controls, legible charge and boss feedback, clear interactions. Check visual bounds after resizing.
- [x] D3 (B4) Animate distinct characters, attack arcs, charging, hits, deaths, loot and chest effects. Check against themed terrain.
- [x] D4 (A2) Integrate original score and sound effects, settings and mute. Confirm browser audio after user input.

## 5. Delivery

- [x] E1 (B6,C4,D1–4) Run fast headless unit and full loop suites. Record coverage, balance observations and remaining limitations.
- [x] E2 (E1) Export Web single-thread Compatibility. Exercise exported build using Playwright, including actual reload and keyboard/mouse, inspect screenshots and errors.
- [x] E3 (E2) Provide and verify loopback-only double-click Mac launcher, build instructions, credits, tuning notes, Git history and clean status.

## Original release record

All release items passed. See QA.md for measured timings, fixtures and test boundaries. The first version shipped with Mossbell Keep, Glowcap Grotto and Cinder Citadel. Original unlock prices were 3, 5 and 7 keys. Extra decisions include class-specific inventories, a collection-only auto-pickup toggle, a safe starter chest, a map and a watchable save-isolated run. The main balance uncertainty is how quickly new human players will progress.
