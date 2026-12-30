# Capes & Catacombs

Read README.md for the release choices, controls, tests and limitations. Update BACKLOG.md as work lands. Oliver’s expansion in BACKLOG.md supersedes the original roster, combat and floor counts. This existing repository is the project root.

- Use Godot 4.6.1, GDScript, Compatibility and the Web preset with threads disabled. Prefer explicit preloads and typed local values. Never infer a Variant with `:=`.
- main.gd owns input dispatch, fixed ticks and screen transitions. core/run.gd coordinates one seeded adventure. Only core/profile.gd writes durable state. Use in-memory profiles in tests and a temporary file for persistence checks. Never load a player's browser profile for automation.
- Keep gear form IDs stable across saves, the illustrated item atlas and combat. Form 0 is a permanent starter. Form 3 is exclusive to the full-clear chest. Count owned pieces toward the carry limit, including the starter. A portal visit retains the current run and pauses its clock.
- dungeon/map.gd creates walkable 32 px tiles, navigation, spawns, three keyed gates and an arena for levels 1–5. Coordinates are world pixels. Keep floor keys in the run, separate from saved gold unlock keys. Combat uses dictionaries and publishes events, with no rendering or direct storage access. Keep attack warnings consistent with the hit geometry. Combine damage and healing before resolving death.
- art/sprites.gd and dungeon/scenery.gd draw the 640×360 world beneath a 960×540 interface. Keep the hand-authored atlas generators and their PNG outputs together. Use assets/CREDITS.md for provenance. See combat/CONTRACT.md for actor and warning fields.
- Keep unrelated changes separate when working in parallel. Agree on ownership of combat/, dungeon/, art/, core/, ui/ and tests/ first. Integration owns the project file, presets and commits.
- Run ./tools/test.sh, then ./tools/export.sh. Exercise tests/web.cjs after changes to controls, storage, rendering or HTML. Run tests/portal.cjs to check an interactive boss fight and portal round trip. Rerun the full suite for release. Never commit .godot/, output/, private Sound source data, node_modules/ or generated web binaries.
