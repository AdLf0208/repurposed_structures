# Repurposed Structures (Horizon port) — outposts and witch huts

A **content** `.hmod` for Minecraft Java 26.3 on Horizon: Repurposed
Structures' **outposts** (18: 11 overworld, 5 nether, 1 ocean, 1 end) and
**witch huts** (6), carried as worldgen data — structures, structure sets,
template pools, processor lists, 211 structure templates, biome tags and chest
loot.

- Original mod: **Repurposed Structures 7.5.22** by **TelepathicGrunt**
  (<https://github.com/TelepathicGrunt/RepurposedStructures>).
- Licence: **LGPL-3.0-only**, the original mod's licence (see `LICENSE` and
  `LICENSE-NOTICE.md`). This port is an alteration of that mod's data for
  Horizon; its complete source is this repository.
- Package: `repurposed_structures.hmod` (644,576 B, sha256
  `7391044b6574e3b932d515ccb3145aec2c2f5349d1f6314787e253e801eec3de`),
  manifest `api = "0.2"`, `side = "both"`, `capabilities = ["registries"]`.
- Built and verified against Horizon `1d63e0a5a37a7a708eb0b32b49bf0dfeb28ed8a9`.

## What it does

The 24 structures join their biome tags' biomes (forests, taigas, savannas,
badlands, deserts, jungles, icy, mangrove, mushroom fields, the Nether's
crimson/warped/soul/basalt, the ocean floor and the End's outer islands), with
the mod's own start rules (a biome radius check, terrain height band, no start
in liquid) and its layout rules (burying, height allowance, land search for the
Nether variants) carried as the game's `horizon:start_checks` and
`horizon:piece_limited` data. Their pillar processors become the game's own
`horizon:pillar`/`horizon:bottom_pillar`, and the waterlogging one becomes
`horizon:waterlog_in_world_water`, so the outposts stand on pillars and the
witch huts' trigger blocks become log columns. Chests use the mod's own loot
tables.

## What it does not

The rest of Repurposed Structures is not carried yet: mansions, monuments,
mineshafts, villages, pyramids, temples, ancient cities, igloos, ruins, ruined
portals, shipwrecks, cities, the jungle fortress, the underground bastion and
the strongholds. Their Java structure types and processors have no data form at
this Horizon pin (mineshafts do and are the next slice). Inside the carried
subset, three platform limits are recorded in `notes.md`: structure
`spawn_overrides` are not read for a mod's structures, the End outpost's
shulker feature is Java-only, and `remove` keys in biome tags are ignored.

## Rebuilding

```sh
python3 tools/carry.py          # jar -> content/, deterministic
python3 tools/carry.py --check  # fails if content/ differs from the jar
python3 tools/verify.py         # every reference resolves, 26.3 shapes only
cd content && cargo horizon-mod build && cargo horizon-mod check ../repurposed_structures.hmod
```

The jar is kept as licence evidence at
`ports/_shared/licence-cache/repurposed_structures-7.5.22+1.21.1-neoforge.jar`.
