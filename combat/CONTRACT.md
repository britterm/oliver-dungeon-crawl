# Combat, input and rendering

Actor positions are centers. Distances are world pixels, times are seconds, positions and directions are Vector2 values, colors are Color values. The simulation publishes fresh events and warnings per tick. Draw the current arrays after the tick.

## Input and equipment

- `battle.setup(map, level, hero, stats, hard)` creates the actors. `stats.weapon` is an integer form, defaulting to 0. The base attacks live in `roster.gd`. Forms 1–3 patch those attacks via `relics.gd`. Form 3 comes from the full-clear chest and always enhances Q.
- Pass a direction vector for `move` and a unit vector for `aim`. Hold `attack` to repeat a weapon attack. Set `alt` to choose its second move. Hold `charge` and release it to use the special.
- Hold `sprint` to increase speed. The player has `stamina` from 0 to 100. Movement while sprinting consumes 24 per second. Recovery starts after 0.58 seconds at 31 per second. At zero, `exhausted` prevents another sprint until 30 stamina. Dodges remain available.
- Send `dodge` and `parry` on the press edge only. Player `parry` counts down the 0.22 second window and `parry_cd` counts down the 1.08 second cooldown. A successful parry grants brief protection, restores up to 32 stamina and emits a `parry` event. An attacker within 220 pixels and clear sight also takes a counterstrike.
- A push or pull interrupts a regular enemy's pending attack. Bosses resist displacement and slow. Movement, hits and counters respect walls and locked gates.

## Actors

- All actors have `kind`, `hero`, `moving`, `aim`, `flash`, `swing`, `mode`, `charge`, `dodge`, `slow` and `tint`. Flash, swing and dodge count down from 1 to 0. Charge counts up to 1 and represents a telegraph on an enemy. Slow gives seconds remaining. Modes 0, 1 and 2 correspond to primary, alternate and special for heroes.
- An enemy's `halos` array contains all visible effects. `halo` contains the first, or an empty string. Each color multiplies its own stat by 1.5. Hard mode also multiplies all enemy max HP by 1.25, including bosses.
- The `death` event contains the defeated `actor` and `gate` ID. A gate of −1 means no key. The run handles drops, particles and rewards. Boss attack choices use a local generator seeded from the floor number, start and arena coordinates.

## Draw order

- Draw `battle.warnings` on the ground. Each warning has `type`, `pos`, `dir`, `length`, `radius`, `progress` and `color`. A line marks a shot path or strike from pos to pos + dir × length, with half-width radius. A circle marks a danger centered at pos. Progress counts up to 1 at impact.
- Draw `battle.shots` and `battle.effects` above the actors. Both carry `pos`, `dir`, `radius`, `color`, `hero`, `kind`, `weapon` and `mode`. The source identity is captured at launch. A later gear change leaves the visible projectile unchanged.
- Shots use type `arrow` or `orb`. Multiply opacity by `fade`, which decreases from 1 to 0 over the final quarter of the flight.
- Effects add `length`, `angle` and `progress`. A line is a beam with the same geometry as a warning line. An arc sweeps the full angle in radians centered on dir, with reach radius. A ring pulses from pos out to radius. Progress reaches 1 at expiry. Mode −2 marks the parry ring and counterstrike.
