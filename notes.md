# Repurposed Structures — port notes

Ported from **Repurposed Structures 7.5.22+1.21.1-neoforge** (TelepathicGrunt),
the 1.21.1 NeoForge jar ATM10 ships, for Minecraft Java 26.3 on Horizon
**`1d63e0a5a37a7a708eb0b32b49bf0dfeb28ed8a9`** with horizon-mixins
**`5a64af938ec86b00d53d16a408aabc0038fb3e57`** (schema 6).

**Class + tier:** `content` / `data` (source map row `repurposed_structures`,
`ports/_shared/source-map/atm10-sources.csv:399`).
**Approach:** carry-over, as `docs/modpacks.md` §4 describes for a data-tier
structure mod — a **content** `.hmod` (API 0.2, `capabilities = ["registries"]`),
no code, no `.hnmod`, no mixins, no `horizon-native.json`. The worldgen types
the target cannot read are rewritten into the game's own data keys
(`horizon:start_checks`, `horizon:piece_limited`, `horizon:pillar`,
`horizon:bottom_pillar`, `horizon:waterlog_in_world_water`) by
`tools/carry.py`, exactly as `horizon-port-pack` does for a whole pack.

**Status:** `ported-partial` — slice 1 (the outpost and witch-hut families,
24 structures), slice 2 (the mineshaft family, 15 carryable structures),
slice 3 (ruins_land cold/hot/icy/warm plus ruined_portal_end, 5 structures),
slice 4 (ruins_nether, 1 structure), slice 5 (igloo_mushroom and
igloo_stone, 2 structures; igloo_grassy and igloo_mangrove are
`blocked(force_place_mushroom_blocks_processor)`), slice 6 (3 of 11
pyramids: giant_tree_taiga, icy, snowy; the other eight are blocked by
named Java processors, see the census below) and slice 7 (shipwreck_end,
1 structure; the three nether shipwrecks stay
`blocked(shipwreck_nether_structure)`) are carried; the mod's other
families are listed as gaps below. The package
is a content `.hmod` and the in-game leg uses the shared unmodded 26.3 game;
no native pin field exists in the shipped manifest (the root
`horizon-mod.toml` carries the campaign pin as a port record only, the
`underground_villages` precedent). Slices 1–2 were built at the retired
`0a875da`/`1d63e0a` pins; slices 3 (0.1.2), 4 (0.1.3), 5 (0.1.4) and 6 (0.1.5) were built, checked
and proven at
pin **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** with the shared
`horizon-11cd443` game/ctl pair (which now carry `block-tags.json` in the
prepared 26.3 resources). Slice 7 re-cut the 0.1.5 package at the new pin
**`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`** (content bytes unchanged,
sha256 identical) and re-proved the pyramid and igloo legs on the re-cut
bytes with the shared `horizon-7ec3f5b` game/ctl pair before carrying
shipwreck_end as 0.1.6 at that pin. Slice 8 (0.1.7, same pin) carries
the 11 broad-decodable villages after a fresh `minecraft:village/*`
pool-closure census; village_mushroom, village_ocean and village_swamp
stay blocked by their Java processors. Slice 9 (0.1.8, same pin) carries
6 temples (the five `temple_nether_*` and `temple_taiga`);
`temple_ocean` stays `blocked(structure_surface_processor)`. Slice 10
(0.1.9, same pin) re-gates the three spawner-blocked pyramids
(`pyramid_badlands`, `pyramid_end`, `pyramid_nether`) via the slice-9
spawner ride, carrying all three; the other five pyramids stay blocked.

## Licence — read from the artefact, rank 1 (copyleft)

- The jar's `META-INF/neoforge.mods.toml` says
  `license="https://github.com/TelepathicGrunt/RepurposedStructures/blob/latest-released/LICENSE"`;
  the jar ships **no** `LICENSE` file of its own (checked: no `LICEN*`/`NOTICE*`
  entry anywhere in 8.2 MB), and the source-map row records `LGPL-3.0-only`.
  That URL is the repository's licence file, the **GNU Lesser General Public
  License v3.0**.
- The port therefore ships the **LGPL-3.0 text** (`LICENSE`, 42,098 B,
  sha256 `996af0513df21f7496288951c41428a03c174e9e4a9d63665c57d670f845ccb1`)
  and `LICENSE-NOTICE.md` naming the authors and what was taken. The package
  cannot carry non-content files (the format packs `assets/` and `data/` only),
  so both texts are also inside it as `data/repurposed_structures/license.txt`
  and `data/repurposed_structures/license-notice.md`, written by `carry.py`
  from the port-root copies.
- Rank 1: publishable under the same licence with the complete corresponding
  source (this directory); publishing still needs the maintainer's approval
  (ARCHITECTURE.md §8). Nothing here is ARR.

## What is carried — slice 1 (outposts and witch huts)

| Piece | Count |
|---|---:|
| structures | 24 (18 outposts: 11 overworld, 5 nether, ocean, end; 6 witch huts) |
| structure sets | 5 (`outposts_overworld`, `outposts_nether`, `outposts_ocean`, `outposts_end`, `witch_huts_overworld`) |
| template pools | 80 |
| processor lists | 21 |
| structure templates (`.nbt`) | 211, byte-identical |
| placed features | 2 (`chorus_plant_checked`, `mobs/shulker_mob`) |
| loot tables | 19 (`chests/outposts/*`, `shulker_boxes/outposts/end`, `chests/lucky_pool`) |
| biome tags | 45 (24 `has_structure/*` + 21 `collections/*` they name) |
| structure-set tags | 3 (the avoidance tags the carried sets name) |
| distinct block ids in the templates | 219, **all present under the same id in 26.3** |
| files in the slice-1 package | 413 (superseded by the 0.1.1 package below) |
| slice-1 package | `repurposed_structures.hmod`, 644,576 B, sha256 `7391044b6574e3b932d515ccb3145aec2c2f5349d1f6314787e253e801eec3de` |

### Slice 2 adds the mineshaft family

| Piece | Slice-2 count | Combined total in `content/` |
|---|---:|---:|
| structures | 15 (10 `generic_mineshaft` + 5 Nether jigsaws) | 39 |
| structure sets | 3 | 8 |
| template pools | 141 | 221 |
| processor lists | 69 | 90 |
| structure templates (`.nbt`) | 211 | 422 |
| placed features | 66 | 68 |
| loot tables | 0 new | 19 |
| biome tags | 22 | 67 |
| distinct block ids in templates | +15 (234 total), all in 26.3 | 234 |

### Slice 3 adds ruins_land and ruined_portal_end

| Piece | Slice-3 count | Combined total in `content/` |
|---|---:|---:|
| structures | 5 (`ruins_land_{cold,hot,icy,warm}`, `ruined_portal_end`) | 44 |
| structure sets | 2 (`ruins_overworld`, `ruined_portals_end`) | 10 |
| template pools | 17 (16 ruins + 1 portal) | 238 |
| processor lists | 4 (the four `*_randomize` rule/capped lists) | 94 |
| structure templates (`.nbt`) | 54 (52 ruins + 2 portal), byte-identical | 476 |
| placed features | 4 (`dense_dead_bush`, `dense_large_fern`, `dense_tall_grass`, `decor/icy_ruins_powder_snow`) | 72 |
| loot tables | 10 chest + 4 archaeology (capped `append_loot`) | 33 |
| biome tags | 6 | 73 |
| distinct block ids named (verify palette count) | +20 (254 total), all in 26.3 | 254 |

### Slice 4 adds ruins_nether

| Piece | Slice-4 count | Combined total in `content/` |
|---|---:|---:|
| structures | 1 (`ruins_nether`) | 45 |
| structure sets | 1 (`ruins_nether`) | 11 |
| template pools | 2 (start + side) | 240 |
| processor lists | 1 (`ruins/nether_randomize`: rule + pillars) | 95 |
| structure templates (`.nbt`) | 5 (`ruins/nether/large_1..5`) | 481 |
| placed features | 0 | 72 |
| loot tables | 1 (`chests/ruins/nether`) | 34 |
| biome tags | 1 (`has_structure/ruins/nether`; `collections/nether` already carried) | 74 |
| distinct block ids named (verify palette count) | +16 (270 total), all in 26.3 | 270 |

### Slice 5 adds igloo_mushroom and igloo_stone

| Piece | Slice-5 count | Combined total in `content/` |
|---|---:|---:|
| structures | 2 (`igloo_mushroom`, `igloo_stone`) | 47 |
| structure sets | 1 (`igloos_overworld`, pruned to the 2 carried variants) | 12 |
| template pools | 6 (top/middle/bottom per variant) | 246 |
| processor lists | 2 (`igloos/mushroom`, `igloos/stone`: minecraft:rule only) | 97 |
| structure templates (`.nbt`) | 12 (top, top_trapdoor, ladder_short/medium/long, basement per variant), byte-identical | 493 |
| placed features | 0 | 72 |
| loot tables | 2 (`chests/igloos/mushroom`, `chests/igloos/stone`; `chests/lucky_pool` already carried) | 36 |
| biome tags | 3 (`has_structure/igloos/mushroom`, `has_structure/igloos/stone`, new `collections/mushrooms`; giant_taigas/rocky_mountains already carried) | 77 |
| distinct block ids named (verify palette count) | +28 (298 total), all in 26.3 | 298 |

### Slice 6 adds three pyramids (giant_tree_taiga, icy, snowy)

| Piece | Slice-6 count | Combined total in `content/` |
|---|---:|---:|
| structures | 3 (`pyramid_giant_tree_taiga`, `pyramid_icy`, `pyramid_snowy`) | 50 |
| structure sets | 1 (`pyramids_overworld`, pruned to the 3 carried variants) | 13 |
| template pools | 6 (body + pit per variant) | 252 |
| processor lists | 5 (`giant_tree_taiga`, `snowy`, `icy`, `icy_pillar`, `icy_pit`: minecraft:rule / pillar only) | 102 |
| structure templates (`.nbt`) | 6 (3 bodies, 3 pits), byte-identical | 499 |
| placed features | 0 | 72 |
| loot tables | 3 (`chests/pyramids/{giant_tree_taiga,icy,snowy}`) | 39 |
| biome tags | 3 (`has_structure/pyramids/{giant_tree_taiga,icy,snowy}` + collections closure) | 80 biome tags |
| distinct block ids named (verify palette count) | +21 (319 total), all in 26.3 | 319 |

### Slice 7 adds shipwreck_end (and re-cuts 0.1.5 at pin 7ec3f5b)

| Piece | Slice-7 count | Combined total in `content/` |
|---|---:|---:|
| structures | 1 (`shipwreck_end`) | 51 |
| structure sets | 1 (`shipwrecks_end`) | 14 |
| template pools | 1 (`shipwrecks/end`) | 253 |
| processor lists | 0 (every pool element names `minecraft:empty`) | 102 |
| structure templates (`.nbt`) | 18, byte-identical | 517 |
| placed features | 0 | 72 |
| loot tables | 3 (the templates' chest tables) | 42 |
| biome tags | 1 (`has_structure/shipwrecks/end`; `collections/end` closure) | 81 biome tags |
| distinct block ids named (verify palette count) | +1 (320 total), all in 26.3 | 320 |

### Slice 8 adds the 11 decodable villages

| Piece | Slice-8 count | Combined total in `content/` |
|---|---:|---:|
| structures | 11 (`village_badlands`, `village_bamboo`, `village_birch`, `village_cherry`, `village_crimson`, `village_dark_forest`, `village_giant_taiga`, `village_jungle`, `village_mountains`, `village_oak`, `village_warped`) | 62 |
| structure sets | 2 (`villages_overworld` pruned to the 9 carried overworld variants, `villages_nether`) | 16 |
| template pools | 142 | 395 |
| processor lists | 96 (`minecraft:rule` / `minecraft:block_ignore` plus pillar, bottom-pillar and waterlogging forms) | 198 |
| structure templates (`.nbt`) | 1098, byte-identical (the vanilla `minecraft:village/common/*` animal templates their jigsaws name are not carried; the game bundle provides them) | 1615 |
| placed features | 17 | 89 |
| loot tables | 19 | 61 |
| biome tags | 13 (`has_structure/villages/*` + collections closure) | 94 biome tags, 5 set tags |
| distinct block ids named (verify palette count) | +152 (472 total), all in 26.3 | 472 |

### Slice 9 adds the 6 decodable temples

| Piece | Slice-9 count | Combined total in `content/` |
|---|---:|---:|
| structures | 6 (`temple_nether_basalt`, `temple_nether_crimson`, `temple_nether_soul`, `temple_nether_warped`, `temple_nether_wasteland`, `temple_taiga`) | 68 |
| structure sets | 2 (`temples_nether`, `temples_overworld` pruned to `temple_taiga`) | 18 |
| template pools | 6 (one per temple) | 401 |
| processor lists | 6 (`temples/*_randomizer`: minecraft:rule plus the mapped spawner form, and taiga's mapped structure void) | 204 |
| structure templates (`.nbt`) | 6 (one per temple), byte-identical | 1621 |
| placed features | 0 | 89 |
| loot tables | 14 | 75 |
| biome tags | 7 (`has_structure/temples/*` + collections closure) | 101 biome tags, 5 set tags |
| distinct block ids named (verify palette count) | +13 (485 total), all in 26.3 | 485 |

### Slice 10 re-gates three pyramids (badlands, end, nether)

| Piece | Slice-10 count | Combined total in `content/` |
|---|---:|---:|
| structures | 3 (`pyramid_badlands`, `pyramid_end`, `pyramid_nether`) | 71 |
| structure sets | 2 new (`pyramids_nether`, `pyramids_end`; `pyramids_overworld` gains badlands) | 20 |
| template pools | 5 (body + pit per badlands/end, nether alone) | 406 |
| processor lists | 3 (`pyramids/badlands`, `pyramids/end`, `pyramids/nether`: pillar/rule plus the mapped spawner form) | 207 |
| structure templates (`.nbt`) | 5 (2 bodies, 2 pits, nether), byte-identical | 1626 |
| placed features | 0 | 89 |
| loot tables | 4 | 79 |
| biome tags | 3 (`has_structure/pyramids/{badlands,end,nether}`; collections already carried) | 104 biome tags, 5 set tags |
| distinct block ids named (verify palette count) | +4 (489 total), all in 26.3 | 489 |

Recut first: the root port-record manifest now names pin
`7ec3f5b46c2cd06bff377e8080bffef3e7edff19` (the shipped content manifest
carries no pin field, kind `mod` with no `[native]` section, so the re-cut
package bytes are unchanged: 1,295,821 B, sha256
`b4ec7386d957a80815036765de30b94a81102329c3d1f641b95cb617e63cd0e1`).
`verify.py` PASS and `carry.py --check` on the re-cut tree, then the
pyramids e2e legs re-proved on the re-cut bytes at `7ec3f5b` before any
shipwreck work (`e2e-recut-pass.log`): giant_tree_taiga +9916 spruce_wood,
icy +7487 packed_ice, snowy +7940 snow_block, igloo_mushroom +49 and
ruins_nether +405 priors, unknown and eight blocked pyramid ids refused
with exact text.
`blocked(force_place_mushroom_blocks_processor)` re-checked at `7ec3f5b`:
`processor.rs` is byte-identical between the pins (empty diff, 2358 lines
both) and its decode match (`:752-876`, unknown refused `:876`) still has
no mushroom/force-place arm, so igloo_grassy, igloo_mangrove and
pyramid_mushroom rows stand blocked; nothing is carried on that processor
and kind stays `mod`.

Gate first (`gate-shipwreckend.log`): `shipwreck_end` is
`repurposed_structures:generic_jigsaw_structure` (jar
`worldgen/structure/shipwreck_end.json:2`), start pool
`repurposed_structures:shipwrecks/end` with 18 elements, all weight 1,
`minecraft:single_pool_element`, projection rigid, processors
`minecraft:empty` on every element — processor closure empty, no feature
elements, no nested pools. Per-template placed purpur_block counts run
129..329, so the signature threshold (minimum over elements for the
processor-untouched purpur_block) is **129**. Gate green; kind stays
`mod` (content-only), no native code needed. Version 0.1.6 was unused
(previous package 0.1.5). Changelog 0.1.6: re-cut at pin 7ec3f5b and carry
shipwreck_end as worldgen data (generic jigsaw, minecraft:empty
processors, 18 templates), while shipwreck_crimson, shipwreck_nether_bricks
and shipwreck_warped stay blocked by their Java shipwreck_nether_structure
type.

Gate first (`gate-villages.log`): fresh census of all 14 villages at pin
`7ec3f5b`, following the full pool closure including the vanilla
`minecraft:village/*` pools (common animals/butcher_animals/cats/
iron_golem/sheep, and plains/trees for badlands; weights, per-template
placed counts, features and processor types per variant). The 11
decodable variants close over only pin-decodable forms: `minecraft:rule`,
`minecraft:block_ignore` (pin `processor.rs:753`), the mapped
`repurposed_structures:pillar_processor` / `bottom_pillar_processor`
(`horizon:pillar` :846, `horizon:bottom_pillar` :849) and
`waterlogging_when_replacing_water_processor`
(`horizon:waterlog_in_world_water` :868, carry `PROCESSORS`); predicates
are all in the pin set (`rule_test.rs:150-193`, PosRule :105-140), every
RS template block id exists in 26.3, and no structure key survives the
carry mapping unhandled. The vanilla pools' templates target only
`minecraft:empty` and their features exist in 26.3, so they stay
vanilla-bundle external and are never written into this namespace (the
carry and verify walks skip `minecraft:` pools, templates and features
for exactly that reason). The other three stay blocked with citations:
`village_mushroom` `blocked(force_place_mushroom_blocks_processor)`
(`villages/mushroom/general_randomizer.json:143`), `village_ocean`
`blocked(noise_replace_with_properties_processor)`
(`villages/ocean/crop_randomizer.json:4`; also coral_alive_dead :203,
super_gravity `path_randomizer.json:47`, structure_void :200),
`village_swamp` `blocked(structure_void_processor)`
(`villages/swamp/zombify.json:415`; also post_process_list_processor
`path_randomizer.json:210`). `blocked(force_place_mushroom_blocks_processor)`
was re-checked at `7ec3f5b` for the census header row: `processor.rs` is
byte-identical to `11cd443` (2358 lines both, decode :752-876, unknown
refused :876, no mushroom arm), so the igloo_grassy / igloo_mangrove /
pyramid_mushroom / village_mushroom rows stand. Signature thresholds
(minimum over start-pool elements for a processor-untouched block, gate
log): bell ≥1 for bamboo, birch, cherry, crimson, dark_forest,
giant_taiga, jungle, mountains, oak and warped, and bell ≥2 for badlands
(both its start templates hold 2 bells; its higher census candidate
orange_terracotta ≥62 is terrain-ubiquitous in the badlands biome, so
its delta cannot prove placement). Cherry and mountains are the
exception that proves the method: over all four start elements (two
weight-50, two weight-1 zombie) their only common blocks are
dirt/grass_block/dirt_path/jigsaw, the first three rule inputs, so the
bell ≥1 threshold is taken over the two weight-50 elements — the proven
chunks below deterministically pick a bell template in each fresh
same-seed world. Kind stays `mod` (content-only); no native code was
needed. Version 0.1.7 was unused (previous package 0.1.6). Changelog
0.1.7: carry the 11 decodable villages as worldgen data (generic and
generic-nether jigsaws with rule, block_ignore, pillar, bottom-pillar
and waterlogging processors; the vanilla village common pools they
attach to stay game-provided), prune the villages_overworld set to the
carried variants, and record village_mushroom, village_ocean and
village_swamp blocked by their Java processors.

Gate first (`gate-temples.log`, raw dump `gate-temples-census-raw.log`):
all 7 temples are single-pool, single-template jigsaws. The five nether
temples close over `minecraft:rule` plus
`spawner_randomizing_processor` whose only field is
`rs_spawner_resourcelocation`, and each named `rs_spawners/temples/*.json`
exists in the jar with one nonzero mob (basalt magma_cube, crimson zoglin,
soul skeleton, warped strider, wasteland zombified_piglin). That processor
RIDES the pin form: `horizon-port-pack` `processors.rs:351-361` maps it to
`horizon:spawner_mobs` with the `rs_spawners` list written in (parse
`:82-90`, fields/light `:553-605`; `docs/modpacks.md:638-643`), and the game
decodes it (`processor.rs:814`). Ours writes exactly that form in the five
nether lists (verified mob-for-mob in `verify.py`); the mineshaft lists
keep their recorded drops, so the forms are scoped to `temples/*` lists.
`temple_taiga` closes over `structure_void_processor` only, which rides
`minecraft:block_ignore` over `structure_void` (pin `processors.rs:332-334`,
game decode `processor.rs:753`; its template places 0 voids, so the mapped
processor is a no-op there). `temple_ocean` stays
`blocked(structure_surface_processor)` (`temples/ocean_randomizer.json:4`;
also `noise_replace_with_properties_processor` at `:146`, `:154`, `:162`,
`:170` - zero pin hits for either name). Signature thresholds (minimum over
the sole start element, processor-untouched): basalt blackstone_stairs ≥39
(lava ≥62 is terrain-ubiquitous in basalt_deltas), crimson
stripped_crimson_stem ≥48, soul gray_terracotta ≥25, warped
stripped_warped_stem ≥46, wasteland nether_brick_stairs ≥24, taiga
spruce_wood ≥971. Kind stays `mod`. Version 0.1.8 was unused (previous
package 0.1.7). Changelog 0.1.8: carry the five nether temples with their
rule processors and spawner_randomizing_processor written in as
horizon:spawner_mobs (rs_spawners lists inlined), and temple_taiga with its
structure_void_processor as minecraft:block_ignore; temple_ocean stays
blocked(structure_surface_processor). One pin gap rides along: the temple
spawner block entities are lost at placement (gap 8 below), so the carried
spawners place as empty blocks at this pin even though the lists decode.

Gate first (`gate-pyramids2.log`, raw dump `gate-pyramids2-census-raw.log`):
re-verification of the slice-6 spots (`pyramids/badlands.json:19`,
`pyramids/end.json:4`, `pyramids/nether.json:131`) plus every other
processor in each closure. `pyramid_badlands` closes over its self-list
pillar (`badlands.json:4`, red_stained_glass → red_sandstone) and the
spawner processor with `valid_block_light_level {0,7}` — `rs_spawners/
pyramids/badlands.json` is husk ×10, and the light range rides as
`custom_spawn_rules.block_light_limit {0,7}`. `pyramid_end` closes over
the spawner processor alone (endermite ×10) plus `terrain_height_radius_check`
1 and `y_allowance {min_y_allowed 50}`, which carry to
`horizon:start_checks {terrain_radius 1, min_y 50}` (at the pin the
terrain block then only requires the lowest 3×3-chunk surface ≥ 50,
`start_checks.rs:168-192`). `pyramid_nether` closes over a rule
(blackstone/weeping_vines inputs), six self-list pillars (stained-glass
triggers → blackstone) and the spawner processor (zombified_piglin ×10);
its `search_for_highest_land` key (`pyramid_nether.json:5`) has no pin
handler (port-pack `piece_limited` mapping `worldgen.rs:649-682` handles
`land_search_direction` only, and the game's jigsaw decode ignores
unknown keys, `start.rs:397-416`), so the carry drops the flag and
`land_search: lowest_land` governs — a recorded deviation, the pin's own
carry behavior for this structure. No other Java processors sit in any
of the three closures. Signature thresholds (minimum over the sole
start-pool body element, processor-untouched): badlands
cut_red_sandstone ≥93 (its red_sandstone 2598 is pillar-added and
terrain-ubiquitous in badlands; the pit piece adds more cut red
sandstone, delta read 278), end obsidian ≥3018 (pit adds more, delta
read 3471 on an outer island), nether polished_blackstone ≥93 (delta
read exactly 93). All three spawner lists ride `horizon:spawner_mobs`
as in slice 9, with the same gap-8 caveat: their spawner block entities
are lost at placement by the pin bug, so the spawner cells place empty
(badlands dump: 2 spawner blocks placed, `e2e-pyramids2-pass.log`).
Kind stays `mod`. Version 0.1.9 was unused (previous package 0.1.8).
Changelog 0.1.9: carry pyramid_badlands, pyramid_end and pyramid_nether
with rule/pillar processors and spawner_randomizing_processor written
in as horizon:spawner_mobs (rs_spawners lists inlined, badlands light
range as custom_spawn_rules); drop pyramid_nether search_for_highest_land
(no pin handler, land_search governs).

Placement needs the villages' own start checks to pass, which is a
harness fact, not a carry defect: `/place structure` at an arbitrary
chunk answers `Failed to place structure` for every village (and for
outpost_oak) because `horizon:start_checks` (biome_radius 1 for all
eleven; terrain_range 22 for nine of them) still run under `/place`
against the structure's own biome set — stripped in a scratch copy,
oak, cherry and badlands place at arbitrary sites, with the shipped
checks birch does not (`diag-villages3.log`, `diag-villages4.log`).
Every village in the slice-8 e2e therefore places at a located,
start-check-passing chunk found by search probes in the seed-20261214
world (`diag-villages5.log` through `diag-villages11.log`); generation
is chunk-seeded, so those chunks reproduce in each fresh same-seed
world. Crimson and warped only pass in their nether biomes and are
placed in the Nether; mountains is counted from y=200 (jagged_peaks
surface ~200-250). Two counting lessons from the probes: count promptly
at the tp height (a tp above the nether build height unloads and
regenerates the placed chunks), and terrain-ubiquitous candidates
(dirt, orange_terracotta in badlands, warped_stem in warped forest)
prove nothing — bell is the signature throughout.

Gate first (`gate-nextfamily.log`): full census of the 60 remaining jar
structures (107 total minus 47 carried) by structure type and processor
closure, with file+line citations per variant. Strict gate per the brief:
closure consists only of `minecraft:rule` / `minecraft:capped` /
`pillar_processor` / `bottom_pillar_processor` forms (pin
`processor.rs` capped :783, rule :795, pillar :846, bottom_pillar :849),
structure type in the carry `JIGSAWS` set, decodable predicates and
handled structure keys only. Villages have no strict-green variant
(11 are broad-decodable only via `minecraft:block_ignore` +
`waterlogging_when_replacing_water_processor`, recorded
NOT-CARRIED(strict-gate extra forms) in the gate log); pyramids are the
first strict-green family (3 of 11). The other eight pyramids are
`blocked(spawner_randomizing_processor)` (badlands `pyramids/badlands.json:19`,
end `pyramids/end.json:4`, nether `pyramids/nether.json:131`),
`blocked(noise_replace_with_properties_processor)` (dark_forest
`pyramids/dark_forest.json:4`),
`blocked(air_processor)` (flower_forest `pyramids/flower_forest_pit.json:52`),
`blocked(random_replace_with_properties_processor)` (jungle
`pyramids/jungle_hidden_room.json:264`),
`blocked(force_place_mushroom_blocks_processor)` (mushroom
`pyramids/mushroom.json:49`) and
`blocked(tick_blocks_processor)` (ocean `pyramids/ocean.json:18`).
`blocked(force_place_mushroom_blocks_processor)` was re-checked at the
same pin 11cd443: still no pin data form, stands for igloo_grassy /
igloo_mangrove. `shipwreck_end` is census-GREEN with an empty processor
closure but deferred (first-family-only; pyramids precede shipwrecks in
Gaps order). Census thresholds from the single weight-1 body template
per variant: spruce_wood 2598 (giant_tree_taiga, rule input is
cobblestone only), packed_ice 1475 (icy, rule input is blue_ice only),
snow_block 2606 (snowy, pillar only) — each signature block is only
added to by its pillar processor, never removed. Version 0.1.5 was
unused (previous package 0.1.4). Changelog 0.1.5: carry
pyramid_giant_tree_taiga, pyramid_icy and pyramid_snowy as worldgen
data with their rule and pillar processors, prune the pyramids set to
the carried variants, and record the other eight pyramids and every
other remaining variant blocked per processor in the gate census.
Kind stays `mod` (content-only); no native code was needed.

Gate first (`gate-igloos.log`), per variant: all four igloos are
`generic_jigsaw_structure` in the jar (`worldgen/structure/igloo_<v>.json:2`).
`igloo_grassy` (processor list `igloos/grassy.json:105`) and
`igloo_mangrove` (`igloos/mangrove.json:35`) name
`repurposed_structures:force_place_mushroom_blocks_processor` on every pool,
and that processor has no pin data form: it writes any template block whose
block is a huge `MushroomBlock` directly into the chunk and returns null
(jar class `ForcePlaceMushroomBlocksProcessor`, source lines 23–29 in its
LineNumberTable; upstream source, MC-213695 fix, cross-checked at clone
`6a45914` lines 15,19,24–30), while the pin's processor decoder
(`processor.rs:751-876`, unknown type refused at `:876`; `pillars.rs:1-18`;
`horizon-port-pack/processors.rs:212-223`) has no mushroom arm. Those two
variants are `blocked(force_place_mushroom_blocks_processor)` and are not
carried; `igloo_mushroom` and `igloo_stone` name only `minecraft:rule`
lists (`random_block_match`/`always_true`, decodable at `processor.rs:795`,
`rule_test.rs:150,162`) with `minecraft:empty` on their top pools, so they
gate green. No native code was needed for the carried subset, so kind stays
`mod` (content-only); the blocked variants would need native code and are
never a kind change. Version 0.1.4 was unused (previous package 0.1.3, just
published PR #2112). Changelog 0.1.4: carry igloo_mushroom and igloo_stone
as worldgen data with their rule processors, prune the igloos set to the
carried variants, and record igloo_grassy/igloo_mangrove as
blocked(force_place_mushroom_blocks_processor).

Gate first (`gate-ruinsnether.log`): `ruins_nether` is a
`generic_nether_jigsaw_structure` (jar `worldgen/structure/ruins_nether.json:2`)
whose processor closure is one `minecraft:rule` list (18 rules,
`random_block_match`/`always_true` only) plus 11 `pillar_processor`s, ten of
which name the very list they sit in as their `pillar_processor_list` — the
self-referencing list the pin's `horizon:pillar` carries by inlining one
level (`crates/horizon-world/.../processor/pillars.rs:313,195` nested decode;
`horizon-port-pack/src/processors.rs:225` precedent), which the existing
carry inlining already does. The jar's one nonstandard definition key,
`ledge_spot_offset: -1` (:5), is expressible at the pin as
`horizon:piece_limited.ledge_offset_y` (`piece_limited.rs:170` decode,
consumed for Repurposed lowest-land at `:583`); the carry now maps it
explicitly instead of leaving it for the decoder to ignore. No Java-only
processor sits on the family, so kind stays `mod` (content-only); no native
code was needed, and `blocked(ledge_spot_offset)` was not needed. One
template defect against 26.3 was found by verify and fixed in the carry:
`large_1..3` each carry one `minecraft:chain` palette entry, an id 26.3
renamed to `minecraft:iron_chain` (the campaign rename slice 2 applied to
JSON; these are the first carried templates that hold the id) — the carry
splices that one NBT string (length prefix included) and re-gzips
deterministically, every other template byte unchanged. Version 0.1.3 was
unused (previous package 0.1.2, just published as PR #2112; no 0.1.3 record
in the tree). Changelog 0.1.3: carry ruins_nether as worldgen data with its
rule and pillar processors (self-list inlined one level) and its ledge
offset mapped to `horizon:piece_limited.ledge_offset_y`, prove its
placement in game against the census signature threshold, and rename the
old `minecraft:chain` palette entry in three templates to `iron_chain`.

Gate first (`gate-ruins.log`): both families are
`repurposed_structures:generic_jigsaw_structure` in the jar (five
definitions cited file+line there), their processor closures are only
`minecraft:rule` and `minecraft:capped` (the portal uses `minecraft:empty`),
and pin 11cd443 decodes both
(`crates/horizon-world/src/worldgen/structure/processor.rs:783,795`;
predicates at `rule_test.rs:150,151,162`). No Java-only processor sits on
either family's processors, so kind stays `mod` (content-only); no native
code was needed. Version 0.1.2 was unused (publish tree tops at 0.1.0, the
port's previous package was 0.1.1, and no 0.1.2 record exists in the tree).
Changelog 0.1.2: carry ruins_land (cold, hot, icy, warm) and
ruined_portal_end as worldgen data with their vanilla rule and capped
processors, archaeology loot for their suspicious blocks, and prove all
five placements in game against census signature thresholds.

The 15 carried structures are `mineshaft_{birch,dark_forest,desert,icy,jungle,
ocean,savanna,stone,swamp,taiga}` (the ten `generic_mineshaft` starts, which
get `"layout": "mineshaft"`) and `mineshaft_{basalt,crimson,nether,soul,warped}`
(the five Nether jigsaw variants, generic layout with their `y_allowance` and
land search). `mineshaft_end` is a Java End structure type and stays
**not ported**. The 26.3 `chain` → `iron_chain` rename is applied to all 115
references in 74 carried worldgen files; no `minecraft:chain` survives in the
package.

`tools/carry.py --check` proves the tree is reproducible from the jar;
`tools/verify.py` proves it is whole (every pool, template, processor list,
placed feature, loot table and tag a carried structure reaches is present, each
jigsaw block's target pool resolves, every block id exists in 26.3, and no
1.21.1 shape or mod processor type survived).

## The rewrites, one by one (every one is in `tools/carry.py`)

| From (1.21.1, the mod) | To (26.3, the game) | Files |
|---|---|---|
| `type: repurposed_structures:generic_jigsaw_structure` / `…generic_nether_jigsaw_structure` | `minecraft:jigsaw` | 24 |
| `valid_biome_radius_check` | `horizon:start_checks.biome_radius` | 13 |
| `terrain_height_radius_check` / `allowed_terrain_height_range` | `horizon:start_checks.terrain_radius` / `.terrain_range` | 1 |
| `cannot_spawn_in_liquid: true` | `horizon:start_checks.liquid: "lowest"` | 0 in this subset |
| `y_allowance.{min_y_allowed,max_y_allowed}` | `horizon:start_checks.{min_y,max_y}` and `horizon:piece_limited.{min_y,max_y}` | 2 |
| `burying_type`, `use_bounding_box_hack`, `land_search_direction` | `horizon:piece_limited.{burying,use_expansion_hack,land_search}` (and `use_expansion_hack` on the structure) | 24 get `horizon:piece_limited`; 18 had `use_bounding_box_hack`, 5 a land search, 1 a burying type |
| `placement.type: repurposed_structures:advanced_random_spread` | `minecraft:random_spread` | 5 |
| `placement.min_distance_from_world_origin` | `horizon:min_distance_from_world_origin` | 1 (outposts_end) |
| `placement.super_exclusion_zone` (a set tag) | `horizon:exclusion_zone` with the tag expanded to set ids | 3 |
| `{"Name","Properties"}` block states in processor lists | `{"id","properties"}` | all 21 lists that hold states |
| `repurposed_structures:pillar_processor` | `horizon:pillar` | 9 |
| `repurposed_structures:bottom_pillar_processor` | `horizon:bottom_pillar` | 13 |
| `repurposed_structures:waterlogging_when_replacing_water_processor` | `horizon:waterlog_in_world_water` | 15 |
| `pillar_processor_list: "…:outposts/bottom_pillar_overworld"` | the list written inline (one level, as the game reads it) | 13 |
| `type: repurposed_structures:generic_mineshaft` | `minecraft:jigsaw` + `horizon:piece_limited.library="repurposed"`, `"layout": "mineshaft"` | 10 |
| `repurposed_structures:mineshaft_sky_view_processor` | `horizon:mineshaft_sky_view` | 69 |
| `minecraft:chain` in worldgen JSON (1.21.1 id) | `minecraft:iron_chain` (26.3 id) | 115 references in 74 files |
| `repurposed_structures:matter_phase_rule_test` / `…piece_origin_axis_aligned_linear_pos_rule_test` | `horizon:matter_phase` / `horizon:piece_origin_axis_aligned_linear_pos` (the engine's data forms, same fields) | 102 + 101 predicates |
| `minecraft:rule` / `minecraft:capped` processor lists (ruins, slice 3) | unchanged except the `{Name,Properties}` → `{id,properties}` state rewrite; `limit: 5` is the pin's int-provider form | 4 lists (rule + capped append_loot each) |
| `cannot_spawn_in_liquid: true` (the four ruins_land starts) | `horizon:start_checks.liquid: "lowest"` | 4 |
| capped delegate `append_loot` archaeology tables | carried as loot tables so the suspicious gravel/sand the delegate creates brushes non-empty | 4 (`archaeology/ruins_land_*`) |
| `ledge_spot_offset: -1` (ruins_nether, slice 4; the jar's only ledge key) | `horizon:piece_limited.ledge_offset_y: -1` (the pin's ledge data form; `land_search_direction: LOWEST_LAND` rides along as `land_search`) | 1 |
| `minecraft:chain` palette entry in templates `ruins/nether/large_1..3` (slice 4) | `minecraft:iron_chain` (26.3 id), spliced in the NBT string with its length prefix; every other template byte unchanged | 3 templates |
| `structure_void_processor`, `spawner_randomizing_processor` | **dropped in the mineshaft lists** (recorded gaps, slices 1-2); in the temples lists only (slice 9) they ride the pin forms in the next two rows | 69 and 15 dropped |
| `repurposed_structures:spawner_randomizing_processor` (temples + pyramids lists, slices 9-10) | `horizon:spawner_mobs` with the mod's `rs_spawners/<path>` mob list written in ({entity:{id}, weight} per mob, weight-0 removed; the processor's integer fields and light ranges copied as the pin does, `processors.rs:351-361,553-605`) | 8 |
| `search_for_highest_land` structure key (pyramid_nether, slice 10) | **dropped** (no pin handler in port-pack's `piece_limited` mapping; the game's jigsaw decode ignores unknown keys) — `land_search` from `land_search_direction` governs; recorded deviation | 1 |
| `repurposed_structures:structure_void_processor` (temples/taiga_randomizer only, slice 9) | `minecraft:block_ignore` with `blocks: ["minecraft:structure_void"]` (pin `processors.rs:332-334`) | 1 |

Templates are copied **byte-identical**: 26.3's template reader accepts both
`Name`/`Properties` and `id`/`properties`, and none of the 219 block ids the
subset uses was renamed between 1.21.1 and 26.3 (checked against the prepared
`registries.json`), so no NBT was touched.

## Parity coverage (jar family → in-game proof, or the honest reason)

| Family (jar) | Status | Proof / reason |
|---|---|---|
| outposts (18) | tested | `e2e-pass.log`: place + oak-plank/fence/chest delta + loot read-back; vanilla end-city differential |
| witch huts (6) | tested | `e2e-pass.log`: place + oak-plank delta |
| `generic_mineshaft` (10) | tested | `e2e-mineshaft-pass.log`: each places with a rail delta; nearest rail y ≤ 62 proves `layout=mineshaft` buried it |
| Nether mineshaft jigsaws (5) | tested | `e2e-mineshaft-pass.log`: each places with a rail delta (generic land-search layout) |
| mansions (8), monuments (4) | not ported | Java structure types; the jar has **no** pools or templates for them |
| `mineshaft_end` (1) | not ported | Java End structure type (`min_island_thickness_allowed`), no data form |
| ruins_land (4: cold, hot, icy, warm) | tested | `e2e-ruins-pass.log`: fresh-site deltas of stone_brick_stairs (cold +29, icy +4, warm +40; census min 2) and sandstone_stairs (hot +38; census min 7); unknown-id refusal in the same run, `SELFTEST=1` and `NO_CONTENT=1` legs exit 1 |
| ruined_portal_end (1) | tested | `e2e-ruins-pass.log`: fresh-site delta of +20 purpur_block (census min 20 over end_1/end_2) |
| ruins_nether (1) | tested | `e2e-ruinsnether-pass.log`: fresh-site delta of +1220 chiseled_polished_blackstone (≥32, census min over large_1..5 = 78,61,114,34,32); unknown-id refusal with the exact text in the same run; `SELFTEST=1` and `NO_CONTENT=1` legs exit 1; bounded `ruins_land_cold` prior leg +37 stone_brick_stairs (≥2) in the same run |
| igloo_mushroom (1) | tested | `e2e-igloos-pass.log`: fresh-site delta of +49 red_mushroom_block (≥49, exact census minimum over top/top_trapdoor); unknown-id refusal in same run, `SELFTEST=1` and `NO_CONTENT=1` legs exit 1 |
| igloo_stone (1) | tested | `e2e-igloos-pass.log`: fresh-site delta of +48 cobblestone (≥48, census minimum); bounded `ruins_nether` prior leg +896 chiseled_polished_blackstone (≥32) in same run |
| igloo_grassy, igloo_mangrove (2) | blocked(`force_place_mushroom_blocks_processor`) | gate-igloos.log: their processor lists name the Java processor with no pin data form (`processor.rs:876` refuses unknown types); in-game both ids refused with exact text in `e2e-igloos-pass.log`; not carried, kind unchanged |
| pyramid_giant_tree_taiga (1) | tested | `e2e-pyramids-pass.log`: fresh-site delta of +9916 spruce_wood (≥2598 exact body census, pillar adds more); unknown-id refusal in same run, `SELFTEST=1` and `NO_CONTENT=1` legs exit 1 |
| pyramid_icy (1) | tested | `e2e-pyramids-pass.log`: fresh-site delta of +7487 packed_ice (≥1475 exact body census) |
| pyramid_snowy (1) | tested | `e2e-pyramids-pass.log`: fresh-site delta of +7940 snow_block (≥2606 exact body census); bounded `igloo_mushroom` +49 (≥49) and `ruins_nether` +405 (≥32) prior legs in same run |
| pyramid_badlands (1) | tested | `e2e-pyramids2-pass.log`: fresh-site delta of +278 cut_red_sandstone (≥93 body census; the pit piece adds the rest, the pillar adds red_sandstone which is terrain-ubiquitous in badlands and so not the signature); unknown-id refusal in the same run, `SELFTEST=1` and `NO_CONTENT=1` legs exit 1. Its spawner processor rides `horizon:spawner_mobs` (husk, light limit 0-7 written in) with the gap-8 caveat: the 2 placed spawner blocks carry no block entity at this pin |
| pyramid_end (1) | tested | `e2e-pyramids2-pass.log`: fresh-site delta of +3471 obsidian (≥3018 body census; pit adds more) on an outer End island at before=0 (the main-island site counts 33,555 pillar obsidian before, `diag-pyramids2.log`). Spawner rides (endermite) with the gap-8 caveat |
| pyramid_nether (1) | tested | `e2e-pyramids2-pass.log`: fresh-site delta of +93 polished_blackstone (≥93 exact census) in the nether. Spawner rides (zombified_piglin) with the gap-8 caveat; its `search_for_highest_land` flag is dropped (no pin handler - deviation recorded in the slice-10 gate paragraph) |
| pyramid_dark_forest (1) | blocked(`noise_replace_with_properties_processor`) | gate-nextfamily.log: pyramids/dark_forest.json:4 (also tick_blocks_processor :26) |
| pyramid_flower_forest (1) | blocked(`air_processor`) | gate-nextfamily.log: pyramids/flower_forest_pit.json:52 |
| pyramid_jungle (1) | blocked(`random_replace_with_properties_processor`) | gate-nextfamily.log: pyramids/jungle_hidden_room.json:264 (also structure_void_processor :267) |
| pyramid_mushroom (1) | blocked(`force_place_mushroom_blocks_processor`) | gate-nextfamily.log: pyramids/mushroom.json:49 |
| pyramid_ocean (1) | blocked(`tick_blocks_processor`) | gate-nextfamily.log: pyramids/ocean.json:18 |
| villages (11 decodable: badlands, bamboo, birch, cherry, crimson, dark_forest, giant_taiga, jungle, mountains, oak, warped) | tested | `e2e-villages-pass.log`: each answered `Generated structure "…"` at a proven start-check-passing chunk (overworld, or the Nether for crimson/warped) at the census bell threshold (badlands +3 bell ≥2; the other ten +1 or +2 bell ≥1, mountains counted from y=200); unknown-id refusal in the same run, `SELFTEST=1` and `NO_CONTENT=1` legs exit 1; bounded `shipwreck_end` +141 purpur_block (≥129), `pyramid_snowy` +7940 (≥2606) and `igloo_mushroom` +49 (≥49) prior legs in the same run. Arbitrary chunks are refused by the villages' own `horizon:start_checks` (`Failed to place structure`, diag-villages3/4 logs) |
| village_mushroom (1) | blocked(`force_place_mushroom_blocks_processor`) | gate-villages.log: `villages/mushroom/general_randomizer.json:143`; id refused with exact text in `e2e-villages-pass.log`; not carried, kind unchanged |
| village_ocean (1) | blocked(`noise_replace_with_properties_processor`) | gate-villages.log: `villages/ocean/crop_randomizer.json:4` (also coral_alive_dead :203, super_gravity `path_randomizer.json:47`, structure_void :200, and the Java-only `legacy_ocean_bottom_single_pool_element` element type); id refused in same run |
| village_swamp (1) | blocked(`structure_void_processor`) | gate-villages.log: `villages/swamp/zombify.json:415` (also post_process_list_processor `path_randomizer.json:210`); id refused in same run |
| temple_nether_basalt, temple_nether_crimson, temple_nether_soul, temple_nether_warped, temple_nether_wasteland (5) | tested | `e2e-temples-pass.log`: each answered `Generated structure "…"` in its own nether biome at a proven chunk and added its census signature (basalt +39 blackstone_stairs ≥39, crimson +48 stripped_crimson_stem ≥48, soul +25 gray_terracotta ≥25, warped +46 stripped_warped_stem ≥46, wasteland +24 nether_brick_stairs ≥24); unknown-id refusal in the same run, `SELFTEST=1` and `NO_CONTENT=1` legs exit 1; bounded `village_oak` +1 bell (≥1), `shipwreck_end` +141 purpur_block (≥129) and `pyramid_snowy` +7940 snow_block (≥2606) prior legs in the same run. Their spawner block entities are lost at placement by a pin bug (gap 8), so the spawners place empty at this pin; the processor lists themselves decode as written (the structures generate with exact signatures) |
| temple_taiga (1) | tested | `e2e-temples-pass.log`: fresh-site delta of +971 spruce_wood (≥971, exact census count) in the taiga; its structure-void list rides `minecraft:block_ignore` |
| temple_ocean (1) | blocked(`structure_surface_processor`) | gate-temples.log: `temples/ocean_randomizer.json:4` (also `noise_replace_with_properties_processor` at `:146`); id refused with exact text in `e2e-temples-pass.log`; not carried, kind unchanged |
| ancient cities (3), city_overworld (1), fortress_jungle (1), bastion_underground (1), stronghold_nether (1) | not ported | per-variant verdicts in gate-nextfamily.log census table: Java processors with no data form (`noise_replace_with_properties`, `structure_surface`, `tick_blocks`, `flood_with_water`, `end_gateway`, `coral_alive_dead`, convex-list items, …); re-gate per family per variant before any carry |
| shipwreck_end (1) | tested | `e2e-shipwreckend-pass.log`: fresh-site delta of +141 purpur_block (≥129, census minimum over the 18 weight-1 templates); unknown-id and the three blocked shipwreck ids refused with exact text in the same run, `SELFTEST=1` and `NO_CONTENT=1` legs exit 1; bounded `pyramid_snowy` +7940 snow_block (≥2606), `igloo_mushroom` +49 (≥49) and `ruins_nether` +405 (≥32) prior legs in same run. Recut re-proof at pin 7ec3f5b first (`e2e-recut-pass.log`) |
| shipwreck_crimson, shipwreck_nether_bricks, shipwreck_warped (3) | blocked(`shipwreck_nether_structure`) | gate-nextfamily.log and gate-shipwreckend.log: Java structure type, no data form; all three ids refused with exact text in `e2e-shipwreckend-pass.log`; not carried, kind unchanged. city_nether blocked(`city_nether_structure`), stronghold_end blocked(`stronghold_end`) |
| `decor/*` placed features (10) + ruins feature elements (4) | not ported (elements) | mod Java configured-feature types (`decor/*`, and the ruins' `decor/icy_ruins_powder_snow` whose configured type is `repurposed_structures:structure_powder_snow`); the ruins' `dense_tall_grass`/`dense_large_fern` point at vanilla `minecraft:random_patch` configured features the carry does not write, so those pool elements place nothing (same shape as the End shulker gap); `dense_dead_bush` points at the vanilla configured feature and can work |
| `structure_void_processor` (69 in mineshaft lists), `spawner_randomizing_processor` (15 in mineshaft lists) | not ported (mineshaft lists) | pin data forms exist and the temples/pyramids lists ride them (slices 9-10, rows above); the mineshaft lists keep the recorded drops from slices 1-2 - widening the forms to them is a separate slice (and for the spawner form would trade the templates' working spawner BEs for gap-8-empty ones). The temple/pyramid spawners' block entities are lost at placement by the pin bug in gap 8 |
| advancements, `structure_map_trades`, `loot_modifiers`, `structure` tags, `rs_pieces_spawn_counts` | not ported | read by the mod's Java code; neither carried family references them. The temples' `rs_spawners` lists ARE carried, written into `horizon:spawner_mobs` (slice 9); other families' lists stay uncarried with their processors |

Every in-game assertion is fail-capable: the unmodded control (`EXIT:1`) and
the `SELFTEST=1` leg (`EXIT:1`) invert the same reads, and their verdict lines
stay in the logs (see Verification).

## Gaps (honest slice boundary)

1. **The rest of the mod is not carried.** Mansions and monuments (12) have no
   pools or templates at all — they are built by Java structure types.
   Mineshafts (15 of 16) were carried in slice 2; `mineshaft_end` is a Java End
   type and stays `not ported`. Ruins_land and ruined_portal_end were carried
   in slice 3 (vanilla `rule`/`capped` processors only, gate-green).
   Villages, pyramids, ancient cities, the other igloos, shipwrecks, cities,
   the jungle fortress, the underground bastion and the strongholds each need
   at least one Java processor with no data form (`noise_replace_with_properties`,
   `structure_surface`, `tick_blocks`, `force_place_mushroom_blocks`,
   `random_replace_with_properties`, `remove_floating_blocks`,
   `flood_with_water`, `fill_end_portal_frame`, `block_removal_post`,
   `coral_alive_dead`, `post_process_list`, `super_gravity`, `air_processor`,
   `end_gateway`) or a Java structure type (`shipwreck_nether_structure`,
   `city_nether_structure`, `stronghold_end`, `mineshaft_end`), re-measured
   per family in slice 3 (igloos, for example, were reported blocked by
   `force_place_mushroom_blocks_processor` alone; re-gated per variant in
   slice 5, that processor sits only on `igloo_grassy`/`igloo_mangrove`,
   which stay `blocked(force_place_mushroom_blocks_processor)`, while
   `igloo_mushroom`/`igloo_stone` are rule-only and were carried). The one measured
   exception, `ruins_nether` (1 structure, `generic_nether_jigsaw_structure`:
   only `minecraft:rule` plus pillar processors, 2 pools, 5 templates), was
   carried in slice 4 — its `ledge_spot_offset` gated green as
   `horizon:piece_limited.ledge_offset_y` (see slice 4 above).
   Slice 6 (pyramids) re-measured the whole remainder per variant
   (`gate-nextfamily.log`): 3 of 11 pyramids are strict rule/pillar-only
   and carried; the other eight and every other remaining variant carry
   the blocked/not-carried verdict cited there, including 11 villages
   whose only strict-gate extras are the pin-decodable
   `minecraft:block_ignore` and
   `waterlogging_when_replacing_water_processor` forms.
   Slice 7 (shipwreck_end, 0.1.6 at pin `7ec3f5b`) carried the one
   GREEN-deferred row from that census after re-cutting 0.1.5 at the new
   pin and re-proving the pyramid/igloo legs; the three nether shipwrecks
   stay `blocked(shipwreck_nether_structure)`.
   Slice 8 (villages, 0.1.7) carried the 11 broad-decodable villages
after the fresh `minecraft:village/*` pool-closure census in
`gate-villages.log` (the vanilla common pools stay game-provided);
village_mushroom, village_ocean and village_swamp stay blocked per
processor there. The villages feature elements keep the mineshaft
decor shape: placed features pointing at vanilla configured
features work from the carried placed-feature files, while the
RS-configured ones (`azalea_bees_05`/`cherry_bees_05` trees,
`lily_of_the_valley`, `pile_cobblestone`) are not carried and place
nothing. Slice 9 (temples, 0.1.8) carried 6 of 7 temples after the
fresh census in `gate-temples.log`: the five nether temples ride
`horizon:spawner_mobs` with their `rs_spawners` lists written in and
`temple_taiga` rides `minecraft:block_ignore` for its structure void;
`temple_ocean` stays `blocked(structure_surface_processor)`. Unlike
the villages, the temples carry no `horizon:start_checks`, so located
biome chunks place at attempt 0 (`diag-temples.log`,
`diag-temples2.log`); only the basalt site needed one 256 offset
because some chunks' counted delta is 0 (the piece lands past the
count radius there). Slice 10 (pyramids2, 0.1.9) re-gated the three
spawner-blocked pyramids via the same ride and carried all three
(`gate-pyramids2.log`); the other five pyramids stay blocked per
processor there. Site lesson: count pyramid_end on an outer island
(before=0) - at (0,0) the obsidian gateway pillars put 33,555 obsidian
in the before-count (`diag-pyramids2.log` vs `diag-pyramids2b.log`).
Two gaps inside the carried mineshafts are recorded too:
   `structure_void_processor` (69) and `spawner_randomizing_processor` (15)
   are dropped in the mineshaft lists (the pin forms exist and the temples
   lists ride them since slice 9; widening them to the mineshafts is a
   separate slice); the ten `decor/*` placed features are
   mod Java configured features, so their jigsaw feature elements place
   nothing (the rails, planks and fences do place). The ruins' feature
   elements have the same shape (see the parity table): the icy powder-snow
   element's configured type is Java-only, and the tall-grass/large-fern
   patches' configured features are not written by the carry.
2. **Structure `spawn_overrides` are not read for a mod's structures.** The
   game loads them from `data/minecraft/worldgen/structure` in the resource
   root (`mobs/spawn_selection.rs:635`), not from a mod's bundle, so the
   outposts' pillager/piglin and the witch huts' witch/cat overrides do
   nothing at this pin. The structures themselves place; only their
   structure-defined mob spawns are missing.
3. **The End outpost spawns no shulkers.** `outposts/end/shulker_pool` names
   the placed feature `repurposed_structures:mobs/shulker_mob`, whose
   configured feature is the mod's Java type `repurposed_structures:shulker_mob`;
   the configured feature is not carried, so the element places nothing. The
   same pool's chorus plants work (`chorus_plant_checked` →
   `minecraft:chorus_plant`).
4. **`remove` keys in biome tags are ignored** by the content loader (it merges
   `values` and honours `replace`; `docs/mods.md`). Every `remove` the carried
   tags hold subtracts `#repurposed_structures:collections/oceans`, which none
   of the carried `collections/*` contains, so the effective biome sets are
   unchanged. Recorded in case a later family's tag relies on it.
5. **`y_allowance` no longer clips pieces.** The game keeps `min_y`/`max_y` as
   start/layout rules in `horizon:piece_limited` but does not clip a piece that
   reaches past them; the two structures with a `y_allowance` (end/backed
   outposts) could place one piece outside the band the mod would clip.
6. **No `horizon:piece_limited.pieces`.** The outpost and witch-hut families
   ship no `rs_pieces_spawn_counts` file, so the piece caps list is empty (the
   mod has none for them either).
7. **Advancements, `structure_map_trades`, `loot_modifiers`,
   `structure` tags (`explorer_maps`)** are read by the mod's Java code and are
   not used by these two families; the End outpost's shulker box names
   `repurposed_structures:explorer_maps/ancient_city_end`, which the mod builds
   in code, so that one chest entry is empty. (The temples' `rs_spawners`
   lists are carried since slice 9, written into `horizon:spawner_mobs`.)
8. **Temple/pyramid spawner block entities are lost at placement (pin bug).** The
   carried nether temples' and re-gated pyramids' `horizon:spawner_mobs` lists decode and the
   structures generate with exact signature deltas, and each template's
   spawner block places - but `data get block` on the placed basalt temple
   spawner answers "The target block is not a block entity"
   (`diag-temples5.log`, where the two natural fortress spawners in the
   same chunk read back full `mob_spawner` data; the pyramid spawner
   blocks place the same way, `e2e-pyramids2-pass.log` dump). Root cause at the pin:
   `SpawnerMobs::nbt()` writes the seven fields, `SpawnPotentials` and
   `SpawnData` but no `id` (`processor.rs:656-676`), and
   `decode_block_entity` returns None without an `id` (`save.rs:1179`), so
   `load_block_entity` inserts nothing. The temple spawners therefore
   place as empty blocks and spawn nothing at this pin; no content-side
   form can repair it (the decoder reads only `mobs`/fields/`replacement`).
   Worth an upstream report; the structures themselves are unaffected.

## Upstream defects fixed

**None found in this subset.** Checked and found consistent: every pool
element's `location` is a template the jar ships; every jigsaw block's `pool`
is a pool in the jar; every `processor_type` in the 21 carried lists is
`minecraft:` or one of the three the target runs; every `spawn_overrides`
entity id exists; every loot entry's item id exists; the 219 template block
ids all exist in 26.3 (the 1.21.1 `chain` → 26.3 `iron_chain` rename the
campaign records elsewhere does not occur in these templates). One deviation,
not a defect: the four avoidance tags name RS sets this slice does not carry
(`villages_overworld`, `villages_mushroom`, `pyramids_overworld`,
`ancient_cities_*`); the game skips names nobody defines, so the carried
outposts still keep away from vanilla's `villages`, `pillager_outposts`,
`ocean_monuments` and `end_cities`, and would from the RS villages too if they
were carried.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Verification (fresh evidence in `ports/_shared/evidence/repurposed_structures/`)

1. `python3 tools/carry.py --check` → `carry --check: content/ matches the jar`
   (exit 0): the 413 content files are exactly what the jar produces.
2. `python3 tools/verify.py` → `PASS: every reference resolves and every shape
   is 26.3` (exit 0): 24 structures (18 + 6), 5 sets, 80 pools, 21 processor
   lists, 211 templates, 2 placed features, 19 loot tables, 45 biome tags,
   3 set tags, 219 blocks, all in the 26.3 registry.
3. `cargo horizon-mod build` (in a build slot, `BUILD_LOCAL=1`: the far box has
   no `cargo-horizon-mod`) twice → the same sha256 both times:
   `7391044b6574e3b932d515ccb3145aec2c2f5349d1f6314787e253e801eec3de`
   (644,576 B, 413 files).
4. `cargo horizon-mod check repurposed_structures.hmod` → `no code: content
   only, nothing to run`, the manifest parsed, 0 code checks.
5. In game (`tools/e2e.sh`, run inside a build-slot lease on the shared
   `1d63e0a` binaries):
   - `e2e-pass.log` — `PASS` + `EXIT:0`: the content loads
     (`content from 1 mod(s)`), `/place structure
     repurposed_structures:outpost_oak` at `896,80,-1536` added **351 oak
     planks, 191 oak fences, 1 chest**, and the chest held the mod's loot (iron
     ingot, apple, wheat, experience bottle, oak log); `/place structure
     repurposed_structures:witch_hut_oak` at `1072,80,-2144` added **84 oak
     planks**; the vanilla control `minecraft:end_city` at `3064,80,-89`
     added **1,933 purpur and 0 oak planks / 0 cobblestone**.
   - `e2e-selftest.log` — `SELFTEST=1`: the same read-back expects
     `minecraft:purpur_block` among the outpost's added blocks and fails:
     `FAIL: selftest: the outpost has no purpur block…` with `EXIT:1`. The
     assertions can fail.
   - `e2e-nocontent.log` — `NO_CONTENT=1` (launched without `--dev-mod`): the
     same `/place` answers `There is no structure with type
     "repurposed_structures:outpost_oak"`, `PASS` + `EXIT:0`. The ids come from
     the pack.
6. `python3 ports/tools/check-e2e-logs.py repurposed_structures --strict` →
   `logs=3 ok=3 missing-exit=0 bad-exit=0` (exit 0).

The e2e is a **content** port's, so it runs under
`build-slot.sh run --step e2e` (there is no `tools/horizon.py` to rebuild) and
uses the pin's shared game and control binaries: `env CTL=… GAME=… tools/e2e.sh`.

### Slice 2 verification (mineshafts)

- `tools/gate` evidence `gate-mineshaft.log`: green before any edit (`layout`
  key, port-pack mapping, three processor data forms, 15 carryable structures).
- `tools/carry.py --check` → `carry --check: content/ matches the jar` (exit 0),
  `carry-mineshaft.log`.
- `tools/verify.py --resources <pin-matched 26.3>` → `PASS: every reference
  resolves and every shape is 26.3` (exit 0), `verify-mineshaft.log`: 39
  structures (18 outposts + 6 witch huts + 15 mineshafts), 8 sets, 221 pools,
  90 processor lists, 422 templates, 68 placed features, 19 loot tables, 67
  biome tags, 3 set tags, 234 block ids all in 26.3. It also fails on any
  surviving `repurposed_structures:*_rule_test` id (the defect that dropped
  every Overworld pool on the first attempt).
- `tools/e2e-mineshaft.sh`, all four legs through `build-slot.sh run
  --step e2e`, blocking to the last `EXIT:` line:
  - `e2e-mineshaft-red.log` — against the slice-1 package: `FAIL: mineshaft_birch
    added 0 rails, expected at least 1` + `EXIT:1`.
  - `e2e-mineshaft-pass.log` — `PASS` + `EXIT:0`: all 15 structures answered
    `Generated structure "…"` and added rails (15–834 each), and all 10
    `generic_mineshaft` starts read back with their nearest rail at y 9–42,
    below the surface — the parsed proof that `layout=mineshaft` ran.
  - `e2e-mineshaft-nocontent.log` — unmodded control: `FAIL: mineshaft_birch is
    not carried: There is no structure with type …` + `EXIT:1`.
  - `e2e-mineshaft-selftest.log` — `FAIL: selftest: the birch mineshaft has no
    purpur block, so this assertion fails as designed` + `EXIT:1`.
- Final package (0.1.1): `repurposed_structures.hmod`, **1,096,139 B**, sha256
  `5d6f8898b1b8b4ae08880166545801dbdcc55a272e90ad2f31798882236a786f`,
  **940 entries**, rebuilt from the final tree after the rule-test fix;
  `cargo horizon-mod check` → `no code: content only, nothing to run`.
  `fits` answers "doesn't apply" for a content mod (`sdk-fits.log`): the
  content-only marker, not a missing gate.
- `check-e2e-logs.py repurposed_structures --strict` → `logs=7 ok=7
  missing-exit=0 bad-exit=0` (exit 0); `verify-sdk-package.py
  repurposed_structures` → `1/1 package(s) verified` (exit 0, `sdk-gate.log`).

### Slice 3 verification (ruins_land + ruined_portal_end, pin 11cd443)

- Gate log `gate-ruins.log` (also in `repin-11cd443/`): jar definitions,
  pools, processor lists and templates cited file+line for both families;
  pin `minecraft:rule`/`capped` decode and predicate forms re-derived;
  template census thresholds (stone_brick_stairs ≥2, sandstone_stairs ≥7,
  purpur_block ≥20); the one Java-only item in either closure is the icy
  ruins' powder-snow placed-feature element, recorded as a gap, not a
  processor blocker. Duplicate check at the top of the gate log: this file's
  slice list ended at slice 2 and Gaps item 1 named these two families as
  the next slice — not previously shipped.
- TDD red first: `tools/verify.py` was extended to require the 4
  ruins_land + 1 ruined_portal_end structures, pin-decodable predicate
  types only, and carried `append_loot` tables; against the slice-2 tree it
  failed for exactly that reason (`verify-ruins-red.log`, EXIT:1). Then
  `tools/carry.py` was extended (families + processor-loot closure).
- `tools/carry.py --check` → `carry --check: content/ matches the jar`
  (exit 0): 44 structures (of which mineshafts 15, ruins/portal 5), 10 sets,
  238 pools, 94 processor lists, 476 templates, 72 placed features, 33 loot
  tables, 76 tags.
- `tools/verify.py --resources <prepared 26.3>` → `PASS: every reference
  resolves and every shape is 26.3` (exit 0): 44 structures, 10 sets, 238
  pools, 94 processor lists, 476 templates, 72 placed features, 33 loot
  tables, 73 biome tags, 3 set tags, 254 block ids all in 26.3.
- Build through the slot runner with BUILD_LOCAL unset (forwarded; exit 0
  first try, `build-ruins.log`): `cargo horizon-mod build` in `content/`,
  copied to the port root. Final package (0.1.2):
  `repurposed_structures.hmod`, **1,212,040 B**, sha256
  `f9a60693cd0a5e917fbd66cd09acc9edd4c0fbf4d6adefdd6e141c0c1536b16c`,
  **1046 entries**.
- `cargo horizon-mod check repurposed_structures.hmod` (forwarded, exit 0)
  → `repurposed_structures 0.1.2 (mod, API 0.2, both)`, `no code: content
  only, nothing to run`. `fits` answers "doesn't apply" for a content mod
  (exit 2 from the tool, the recorded n/a marker, `sdk-fits-ruins.log`).
- `tools/e2e-ruins.sh` through `build-slot.sh run --step e2e` on the shared
  `horizon-11cd443` pair, BUILD_LOCAL unset. The runner kept these legs
  local (its offscreen/shared-binary guard, printed in each log); that is
  the scoped-local exception for this offscreen e2e, after the forwarded
  attempt. Blocking to the last `EXIT:` line:
  - `e2e-ruins-pass.log` — `PASS` + `EXIT:0`: the unknown id
    `repurposed_structures:ruins_land_nope` was refused with `There is no
    structure with type …` in the same run; all five structures answered
    `Generated structure "…"` at fresh sites and added signature blocks
    over their census thresholds (cold +29 stone_brick_stairs ≥2, hot +38
    sandstone_stairs ≥7, icy +4 stone_brick_stairs ≥2, warm +40 ≥2,
    ruined_portal_end +20 purpur_block ≥20). Bounded prior legs in the
    same run: `mineshaft_birch` +36 rails (second site; the first site
    added 0) and the located `outpost_oak` +353 oak planks (≥20) — the
    earlier families still place from the 0.1.2 package. No village family
    is carried by this port, so the bounded prior legs are one mineshaft
    and one outpost, one placement each, not the full slice-1/2 runs.
  - `e2e-ruins-selftest.log` — `SELFTEST=1`: `FAIL: selftest: the cold
    ruins has no purpur block, so this assertion fails as designed` +
    `EXIT:1`.
  - `e2e-ruins-nocontent.log` — `NO_CONTENT=1`: `FAIL: ruins_land_cold is
    not carried: There is no structure with type
    "repurposed_structures:ruins_land_cold"` + `EXIT:1`.
- `check-e2e-logs.py repurposed_structures --strict` → `logs=10 ok=10
  missing-exit=0 bad-exit=0` (exit 0); `verify-sdk-package.py
  repurposed_structures` → `1/1 package(s) verified` (exit 0,
  `sdk-gate-ruins.log`); `check-slice.py repurposed_structures --strict`
  green after the root-manifest pin record and the `repin-11cd443/`
  evidence copies. No publishing in this slice: the orchestrator appends
  the 0.1.2 Update record.

### Slice 4 verification (ruins_nether, pin 11cd443)

- Gate log `gate-ruinsnether.log`: jar definition/pools/templates/processors
  cited file+line; `ledge_spot_offset` gated against the pin
  (`piece_limited.rs:170` data form, `horizon-port-pack` nether fixture, and
  the self-referencing pillar list against `pillars.rs:313` nested decode);
  census thresholds pinned (chiseled_polished_blackstone 78, 61, 114, 34, 32;
  min 32). Duplicate check at the top of the gate log: the slice list ended
  at slice 3 (0.1.2, just published PR #2112) and Gaps item 1 named
  ruins_nether as the next slice — not previously shipped; 0.1.3 unused.
- TDD red first: `tools/verify.py` was extended to require the 1
  `ruins_nether` structure, the mapped `ledge_offset_y: -1` with
  `land_search: lowest_land`, and no surviving `ledge_spot_offset` key;
  against the slice-3 tree it failed for exactly that reason
  (`verify-ruinsnether-red.log`, EXIT:1). Then `tools/carry.py` was extended
  (family, ledge mapping). Verify then caught one more real defect — the
  `minecraft:chain` palette entries in `large_1..3` — fixed by the template
  string splice in the carry (see slice 4 above).
- `tools/carry.py --check` → `carry --check: content/ matches the jar`
  (exit 0): 45 structures (of which ruins_nether 1), 11 sets, 240 pools,
  95 processor lists, 481 templates, 72 placed features, 34 loot tables,
  77 tags (74 biome + 3 set).
- `tools/verify.py --resources <prepared 26.3>` → `PASS: every reference
  resolves and every shape is 26.3` (exit 0): 45 structures, 11 sets,
  240 pools, 95 processor lists, 481 templates, 72 placed features,
  34 loot tables, 74 biome tags, 3 set tags, 270 block ids all in 26.3.
- Build through the slot runner with BUILD_LOCAL unset (forwarded; exit 0
  first try, `build-ruinsnether.log`): `cargo horizon-mod build` in
  `content/`, copied to the port root. Final package (0.1.3):
  `repurposed_structures.hmod`, **1,232,037 B**, sha256
  `60e62d564d21bfb419eeb8ecf033ac3a5992d9754cce76fafabf702739adc61f`,
  **1058 entries**.
- `cargo horizon-mod check repurposed_structures.hmod` (forwarded, exit 0)
  → `repurposed_structures 0.1.3 (mod, API 0.2, both)`, `no code: content
  only, nothing to run`. `fits` answers "doesn't apply" for a content mod
  (exit 2 from the tool, the recorded n/a marker, `sdk-fits-ruinsnether.log`).
- `tools/e2e-ruinsnether.sh` through `build-slot.sh run --step e2e` on the
  shared `horizon-11cd443` pair, BUILD_LOCAL unset, all three legs in one
  lease (`runner-ruinsnether.log`). The runner kept the legs local (its
  offscreen/shared-binary guard, printed in the runner log); that is the
  scoped-local exception for this offscreen e2e, after the forwarded
  attempt, the ruins-slice precedent. Blocking to the last `EXIT:` line:
  - `e2e-ruinsnether-pass.log` — `PASS` + `EXIT:0`: the unknown id
    `repurposed_structures:ruins_nether_nope` was refused in the same run
    with the exact parsed chat text `There is no structure with type
    "repurposed_structures:ruins_nether_nope"`; `ruins_nether` answered
    `Generated structure "…"` at a fresh site and added **+1220
    `minecraft:chiseled_polished_blackstone`** (≥32 census threshold,
    first attempt). Bounded prior leg in the same run: `ruins_land_cold`
    +37 stone_brick_stairs (≥2) — the slice-3 family still places from the
    0.1.3 package.
  - `e2e-ruinsnether-selftest.log` — `SELFTEST=1`: `FAIL: selftest: the
    ruins_nether has no purpur block, so this assertion fails as designed`
    + `EXIT:1`.
  - `e2e-ruinsnether-nocontent.log` — `NO_CONTENT=1`: `FAIL: ruins_nether
    is not carried: There is no structure with type
    "repurposed_structures:ruins_nether"` + `EXIT:1`.
- `check-e2e-logs.py repurposed_structures --strict` → `logs=16 ok=16
  missing-exit=0 bad-exit=0` (exit 0); `verify-sdk-package.py
  repurposed_structures` → `1/1 package(s) verified` (exit 0,
  `sdk-gate-ruinsnether.log`); `check-slice.py repurposed_structures
  --strict` green. No publishing in this slice: the orchestrator appends
  the 0.1.3 Update record to the retained PR.

### Slice 5 verification (igloos, pin 11cd443)

- Gate log `gate-igloos.log`: jar definitions, pools, processor lists and
  templates cited file+line for all four variants; the
  `force_place_mushroom_blocks_processor` semantics derived from the jar
  class (LineNumberTable) and cross-checked against upstream source
  (MC-213695 fix: a huge `MushroomBlock` template block is written
  directly to the chunk and null returned); pin search over
  `processor.rs` (unknown type refused at `:876`) and `pillars.rs`
  (no mushroom/force-place arm) re-derived. Verdict per variant:
  `igloo_mushroom` and `igloo_stone` GREEN (only `minecraft:rule` lists,
  top pools `minecraft:empty`); `igloo_grassy` and `igloo_mangrove`
  `blocked(force_place_mushroom_blocks_processor)` — that processor is
  named only by their lists, and expressing it as `minecraft:rule` would
  change its semantics. Census thresholds pinned at the gate from the
  start templates: red_mushroom_block ≥49 (both start templates hold 49),
  cobblestone ≥48 (both hold 48). Duplicate check at the top of the gate
  log: the slice list ended at slice 4 (0.1.3, just published) and Gaps
  item 1 named igloos as the next slice; 0.1.4 was unused.
- TDD red first: `tools/verify.py` was extended to require the 2 carried
  igloo structures; against the slice-4 tree it failed for exactly that
  reason (`verify-igloos-red.log`, EXIT:1). Then `tools/carry.py` was
  extended (igloos family, set pruned to carried variants).
- `tools/carry.py --check` → `carry --check: content/ matches the jar`
  (exit 0, `carry-igloos-check.log`): 47 structures (of which igloos 2),
  12 sets, 246 pools, 97 processor lists, 493 templates, 72 placed
  features, 36 loot tables, 80 tags.
- `tools/verify.py --resources <prepared 26.3>` → `PASS: every reference
  resolves and every shape is 26.3` (exit 0, `verify-igloos.log`): 47
  structures, 12 sets, 246 pools, 97 processor lists, 493 templates, 72
  placed features, 36 loot tables, 77 biome tags, 3 set tags, 298 block
  ids all in 26.3.
- Build through the slot runner with BUILD_LOCAL unset (forwarded; exit 0
  first try, `build-igloos.log`): `cargo horizon-mod build` in `content/`,
  copied to the port root. Final package (0.1.4):
  `repurposed_structures.hmod`, **1,257,216 B**, sha256
  `9814d57793e1ced9d8d3f9e0829acafe8460a7fc8ce3d585363ab882932d276d`,
  **1086 entries**.
- `cargo horizon-mod check repurposed_structures.hmod` (forwarded, exit 0)
  → `repurposed_structures 0.1.4 (mod, API 0.2, both)`, `no code: content
  only, nothing to run`. `fits` answers "doesn't apply" for a content mod
  (exit 2 from the tool, the recorded content-only n/a marker,
  `sdk-fits-igloos.log`).
- `tools/e2e-igloos.sh` through `build-slot.sh run --step e2e` on the
  shared `horizon-11cd443` pair, BUILD_LOCAL unset, blocking to the last
  `EXIT:` line. The runner kept the legs local (its offscreen guard,
  printed in `runner-igloos.log`); that is the scoped-local exception
  for this offscreen e2e, after the forwarded attempt, the
  ruins/ruinsnether precedents. Harness defect found and fixed in this
  slice: the pin binary reports `content from 2 mod(s)` (the dev-mod
  scan also picks up the built `.hmod` under `content/target/`), and the
  first two content legs failed the load grep for exactly that count;
  the check is now count-agnostic (≥1) with a flush retry and a log tail
  on failure. Legs:
  - `e2e-igloos-pass.log` — `PASS` + `EXIT:0`: unknown id
    `repurposed_structures:igloo_nope` and both blocked variants
    (`igloo_grassy`, `igloo_mangrove`) refused in the same run with the
    exact parsed chat text `There is no structure with type "…"`;
    `igloo_mushroom` answered `Generated structure "…"` at a fresh site
    and added **+49 `minecraft:red_mushroom_block`** (≥49, exact census
    minimum); `igloo_stone` added **+48 `minecraft:cobblestone`** (≥48).
    Bounded prior leg in the same run: `ruins_nether` +896
    chiseled_polished_blackstone (≥32) — the slice-4 family still places
    from the 0.1.4 package.
  - `e2e-igloos-selftest.log` — `SELFTEST=1`: `FAIL: selftest: the
    igloo_mushroom has no purpur block, so this assertion fails as
    designed` + `EXIT:1` (after the same placements, so the inversion
    is on the assertion, not the launch).
  - `e2e-igloos-nocontent.log` — `NO_CONTENT=1`: `FAIL: igloo_mushroom
    is not carried: There is no structure with type
    "repurposed_structures:igloo_mushroom"` + `EXIT:1`.
- `check-e2e-logs.py repurposed_structures --strict` and
  `check-slice.py repurposed_structures --strict`: run fresh after this
  section was written; see the slice report
  `var/migration/slice-repurposed_structures-igloos.md` for the recorded
  exits. No publishing in this slice: the orchestrator appends the 0.1.4
  Update record via the publisher.

### Slice 6 verification (pyramids, pin 11cd443)

- Gate log `gate-nextfamily.log`: census of all 60 remaining structures
  by structure type, processor closure (pools, templates, nested pillar
  lists), predicates and structure keys, with file+line citations;
  strict rule/capped/pillar gate defined from pin `processor.rs`
  (capped :783, rule :795, pillar :846); pyramids named first
  strict-green family (giant_tree_taiga, icy, snowy), every other
  variant blocked/not-carried per processor; thresholds pinned from
  the body templates (spruce_wood 2598, packed_ice 1475, snow_block
  2606); `blocked(force_place_mushroom_blocks_processor)` re-checked at
  the same pin and stands. Slot status first: no orphan
  `repurposed_structures` lease. Version 0.1.5 verified unused.
- TDD red first: `tools/verify.py` extended to require the 3 pyramid
  structures and refuse the 8 blocked variants; against the 0.1.4 tree
  it failed for exactly that reason (`verify-pyramids-red.log`, EXIT:1).
  Then `tools/carry.py` extended (pyramid family, green variants only).
- `tools/carry.py --check` → `carry --check: content/ matches the jar`
  (exit 0, `carry-pyramids-check.log`): 50 structures (of which pyramids
  3), 13 sets, 252 pools, 102 processor lists, 499 templates, 72 placed
  features, 39 loot tables, 83 tags.
- `tools/verify.py --resources <prepared 26.3>` → `PASS: every reference
  resolves and every shape is 26.3` (exit 0, `verify-pyramids.log`): 50
  structures, 13 sets, 252 pools, 102 processor lists, 499 templates, 72
  placed features, 39 loot tables, 80 biome tags, 3 set tags, 319 block
  ids all in 26.3.
- Build through the slot runner with BUILD_LOCAL unset (forwarded; exit 0
  first try, `build-pyramids.log`): `cargo horizon-mod build` in
  `content/`, copied to the port root. Final package (0.1.5):
  `repurposed_structures.hmod`, **1,295,821 B**, sha256
  `b4ec7386d957a80815036765de30b94a81102329c3d1f641b95cb617e63cd0e1`,
  **1113 entries**.
- `cargo horizon-mod check repurposed_structures.hmod` (forwarded, exit 0)
  → `repurposed_structures 0.1.5 (mod, API 0.2, both)`, `no code: content
  only, nothing to run` (`sdk-check-pyramids.log`). `fits` answers
  "doesn't apply" for a content mod (exit 2 from the tool, the recorded
  content-only n/a marker, `sdk-fits-pyramids.log`).
- `tools/e2e-pyramids.sh` through `build-slot.sh run --step e2e` on the
  shared `horizon-11cd443` pair, BUILD_LOCAL unset, all three legs in one
  lease (`runner-pyramids.log`); the runner took a local slot under its
  offscreen guard for this e2e step (build/check/fits forwarded remote;
  e2e is the scoped-local step, as in slices 3-5). Blocking to the last
  `EXIT:` line. The harness grep is count-agnostic (>=1 mod, igloos
  lesson). No screenshot was taken (offscreen headless run; proof is the
  parsed `ctl find-block` deltas):
  - `e2e-pyramids-pass.log` — `PASS` + `EXIT:0`: unknown id
    `pyramid_nope` and all eight blocked pyramid variants refused in the
    same run with the exact parsed chat text
    `There is no structure with type "…"`; `pyramid_giant_tree_taiga`
    added **+9916 spruce_wood** (≥2598), `pyramid_icy` **+7487
    packed_ice** (≥1475), `pyramid_snowy` **+7940 snow_block** (≥2606),
    each answering `Generated structure "…"` at a fresh site (attempt 0).
    Bounded prior legs in the same run: `igloo_mushroom` +49
    red_mushroom_block (≥49) and `ruins_nether` +405
    chiseled_polished_blackstone (≥32).
  - `e2e-pyramids-selftest.log` — `SELFTEST=1`: `FAIL: selftest: the
    pyramid_giant_tree_taiga has no purpur block, so this assertion
    fails as designed` + `EXIT:1` (after the same placements).
  - `e2e-pyramids-nocontent.log` — `NO_CONTENT=1`: `FAIL:
    pyramid_giant_tree_taiga is not carried: There is no structure
    with type "repurposed_structures:pyramid_giant_tree_taiga"` +
    `EXIT:1`.
- `check-e2e-logs.py repurposed_structures --strict` →
  `logs=22 ok=22 missing-exit=0 bad-exit=0` (exit 0);
  `verify-sdk-package.py repurposed_structures` → `1/1 package(s)
  verified` (exit 0, `sdk-gate-pyramids.log`); `check-slice.py
  repurposed_structures --strict` run fresh after this section; see the
  slice report `var/migration/slice-repurposed_structures-nextfamily.md`
  for the recorded exits. No publishing in this slice: the orchestrator
  appends the 0.1.5 Update record via the publisher.

### Slice 7 verification (recut at 7ec3f5b + shipwreck_end, pin 7ec3f5b)

- Slot status first: no orphan `repurposed_structures` lease. Repin state
  recorded in `gate-shipwreckend.log`: `repin-execution-7ec3f5b.md` absent
  at dispatch (adoption in flight; not a stop condition), local pin
  checkout, SDK `7ec3f5b` (`sdk.json` build commit, package_format 6,
  content_api 0.2) and launcher 0.2.109 verified; the shared pair was
  published by the queued `repin-7ec3f5b-sharedbin` ensure job mid-slice
  (BUILD-INFO horizon_revision `7ec3f5b46c…`). First recut e2e attempt
  failed at launch on stale slot-cache binaries through the runner shim
  (`runner-recut.log`); diagnosed with a manual launch against the
  published pair (`launch-diag.log`, LAUNCH_EXIT:0), then re-run with
  explicit shared CTL/GAME.
- Recut: root port-record pin `11cd443…` → `7ec3f5b…`; `verify.py` PASS
  (`verify-recut.log`): 50 structures, 319 blocks; `carry.py --check`
  matches the jar (`carry-recut-check.log`). Rebuild forwarded (BUILD_LOCAL
  unset, remote slot, `build-recut.log`): package 0.1.5 re-cut bytes
  identical — 1,295,821 B, sha256
  `b4ec7386d957a80815036765de30b94a81102329c3d1f641b95cb617e63cd0e1`
  (content manifest carries no pin field). Pyramids legs green on the
  re-cut bytes BEFORE shipwreck work (`e2e-recut-pass.log`, runner kept
  the offscreen e2e local under its guard — the scoped-local step of
  slices 3-6 precedent; build/check forwarded): giant_tree_taiga +9916
  spruce_wood (≥2598), icy +7487 packed_ice (≥1475), snowy +7940
  snow_block (≥2606), priors igloo_mushroom +49 (≥49) and ruins_nether
  +405 (≥32); unknown + eight blocked pyramid ids refused with exact
  text; SELFTEST and NO_CONTENT legs `EXIT:1` (`e2e-recut-selftest.log`,
  `e2e-recut-nocontent.log`).
- force_place re-check at `7ec3f5b`: `processor.rs` byte-identical to
  `11cd443` (empty diff); decode match `:752-876` has no mushroom arm.
  igloo_grassy, igloo_mangrove, pyramid_mushroom rows stand
  `blocked(force_place_mushroom_blocks_processor)`; kind stays `mod`.
- Gate log `gate-shipwreckend.log` (+ raw census): type
  `generic_jigsaw_structure` at jar `shipwreck_end.json:2`; pool census
  18 weight-1 single templates, all `minecraft:empty` processors (empty
  closure); purpur_block counts 129..329, threshold = minimum = **129**.
- TDD red first: `verify.py` extended to require exactly shipwreck_end
  and refuse the three blocked shipwrecks; against the re-cut 0.1.5 tree
  it failed for exactly that reason (`verify-shipwreckend-red.log`,
  EXIT:1). Then `carry.py` extended (shipwreck family).
  `carry.py --check` → matches the jar (`carry-shipwreckend-check.log`):
  51 structures, 14 sets, 253 pools, 102 processor lists, 517 templates,
  72 placed features, 42 loot tables, 84 tags. `verify.py` → PASS
  (`verify-shipwreckend.log`): 51 structures (…1 shipwrecks), 81 biome
  tags, 320 block ids all in 26.3.
- Build forwarded (BUILD_LOCAL unset, `build-shipwreckend.log`): final
  package 0.1.6, **1,347,581 B**, sha256
  `2f6ddfdbcf72ca175cfddb0412c30d2574f5b6cc07eb040f03c65b683cd109bd`,
  **1138 entries**. `cargo horizon-mod check` forwarded →
  `repurposed_structures 0.1.6 (mod, API 0.2, both)`, `no code: content
  only, nothing to run` (`sdk-check-shipwreckend.log`). `fits` forwarded
  → "doesn't apply" for a content mod (exit 2, the recorded n/a marker,
  `sdk-fits-shipwreckend.log`). Version 0.1.6 verified unused.
- `tools/e2e-shipwreckend.sh` through `build-slot.sh run --step e2e`
  (BUILD_LOCAL unset forwarded attempt; the runner kept the offscreen
  legs local under its e2e guard — scoped-local, slices 3-6 precedent),
  all three legs in one lease (`runner-shipwreckend.log`), count-agnostic
  content grep (≥1 mod). No screenshot was taken (offscreen run; proof is
  the parsed `ctl find-block` deltas):
  - `e2e-shipwreckend-pass.log` — `PASS` + `EXIT:0`: unknown id
    `shipwreck_nope` and the three blocked shipwrecks refused with the
    exact parsed chat text `There is no structure with type "…"`;
    `shipwreck_end` answered `Generated structure "…"` at a fresh site
    and added **+141 purpur_block** (≥129 census minimum). Bounded prior
    legs in the same run: `pyramid_snowy` +7940 snow_block (≥2606),
    `igloo_mushroom` +49 (≥49), `ruins_nether` +405 (≥32).
  - `e2e-shipwreckend-selftest.log` — `SELFTEST=1`: `FAIL: selftest: the
    shipwreck_end has no end_stone block, so this assertion fails as
    designed` + `EXIT:1`.
  - `e2e-shipwreckend-nocontent.log` — `NO_CONTENT=1`: `FAIL:
    shipwreck_end is not carried …` + `EXIT:1`.
- `check-e2e-logs.py repurposed_structures --strict` and
  `check-slice.py repurposed_structures --strict`: run fresh after this
  section; see the slice report
  `var/migration/slice-repurposed_structures-shipwreckend.md` for the
  recorded exits. No publishing in this slice: the orchestrator appends
  the 0.1.6 Update record (the re-cut 0.1.5 was published at `11cd443`;
  this slice ships only 0.1.6 bytes).

### Slice 8 verification (villages, pin 7ec3f5b)

- Slot status first: 5/5 running with a deep waiting list and no orphan
  `repurposed_structures` lease. Gate census ran FIRST and was logged to
  `gate-villages.log` before any edit (full pool closure per variant
  including `minecraft:village/*`, processors with file+line, weights,
  per-template placed counts and signature thresholds; the
  `force_place_mushroom_blocks_processor` row re-checked at `7ec3f5b`
  and standing, `processor.rs` byte-identical to `11cd443`). Duplicate
  check: the slice list ended at slice 7 (0.1.6) and its Next slice
  named this villages gate; 0.1.7 was unused (previous package 0.1.6).
- TDD red first: `tools/verify.py` extended to require the 11 decodable
  villages and refuse village_mushroom/ocean/swamp; against the 0.1.6
  tree it failed for exactly that reason (`verify-villages-red.log`,
  EXIT:1). Then `tools/carry.py` extended (village family plus skipping
  vanilla-bundle `minecraft:` pools/templates/features, which the
  census proved target only `minecraft:empty`). `verify.py` then caught
  its own checker gap — MC template locations are external, not
  uncarried RS templates — fixed in the checker, not the content.
- `tools/carry.py --check` → `carry --check: content/ matches the jar`
  (exit 0, `carry-villages-check.log`): 62 structures (of which villages
  11), 16 sets, 395 pools, 198 processor lists, 1615 templates, 89
  placed features, 61 loot tables, 99 tags. The carry log also records
  the vanilla-namespace loot tables the village house templates name
  (`minecraft:chests/village/*`, provided by the 26.3 bundle, not in
  the RS jar).
- `tools/verify.py --resources <prepared 26.3>` → `PASS: every reference
  resolves and every shape is 26.3` (exit 0, `verify-villages.log`): 62
  structures, 16 sets, 395 pools, 198 processor lists, 1615 templates,
  89 placed features, 61 loot tables, 94 biome tags, 5 set tags, 472
  block ids all in 26.3.
- Build through the slot runner with BUILD_LOCAL unset (forwarded,
  queue 5/5 running and 9 waiting, so compile steps forwarded per the
  2026-12-14 queue ruling; `build-villages.log` exit 0 first try):
  `cargo horizon-mod build` in `content/`, copied to the port root.
  Final package (0.1.7): `repurposed_structures.hmod`, **3,110,501 B**,
  sha256 `168a3e06277d1db7a869f13f04fff5e707bd7b668c5ae29185cd3548d8132f1b`,
  **2538 entries** (re-measured from disk after the pull-back).
- `cargo horizon-mod check repurposed_structures.hmod` (forwarded,
  exit 0, `sdk-check-villages.log`) → `repurposed_structures 0.1.7
  (mod, API 0.2, both)`, `no code: content only, nothing to run`.
  `fits` (forwarded) answers "doesn't apply" for a content mod (exit 2
  from the tool, the recorded n/a marker, `sdk-fits-villages.log`).
- Placement diagnosis, before the harness was trusted: the first
  villages e2e run failed at arbitrary sites with `Failed to place
  structure` (`runner-villages.log`); vanilla `minecraft:village_plains`
  placed at the same site, located-biome sites still failed, and a
  scratch copy with `horizon:start_checks` stripped placed oak, cherry
  and badlands at arbitrary sites while unstripped birch (and
  outpost_oak) still failed (`diag-villages3.log`,
  `diag-villages4.log`) — the villages' own biome/terrain start checks
  refuse arbitrary chunks under `/place`. Site-search probes in the
  seed-20261214 world (`diag-villages5.log` through
  `diag-villages11.log`) then found one passing chunk per village:
  oak 485,64; badlands 1988,-1248; birch 896,-544; cherry 1476,1182;
  dark_forest -2844,-1473; giant_taiga -188,766; jungle 3168,309;
  bamboo -3585,-1760; mountains -548,-2331 (counted from y=200);
  crimson 992,1416 and warped 1024,1216 in the Nether. Warped counting
  notes from the probes: bells count at tp110 after a 60-tick wait
  (3 bells at radius 48), and a tp above the nether build height
  unloads and regenerates the placed chunks, so the harness never
  counts from above the roof.
- `tools/e2e-villages.sh` through `build-slot.sh run --step e2e`
  (BUILD_LOCAL unset forwarded attempt; queue 5/5 running, 10 waiting;
  the runner kept the offscreen legs local under its e2e guard — the
  scoped-local step, stated here per step, slices 3-7 precedent in
  form, with the queue state named as above), all three legs in one
  lease (`runner-villages2.log`), count-agnostic content grep (≥1 mod).
  No screenshot was taken (offscreen run; proof is the parsed
  `ctl find-block` deltas):
  - `e2e-villages-pass.log` — `PASS` + `EXIT:0`: unknown id
    `village_nope` and the three blocked villages refused in the same
    run with the exact parsed chat text `There is no structure with
    type "…"`; all 11 villages answered `Generated structure "…"` at
    their proven chunks and added bells over their census thresholds
    (badlands +3 bell ≥2; bamboo, birch, cherry, dark_forest,
    giant_taiga, jungle, mountains, oak and warped +1 bell ≥1;
    crimson +2 bell ≥1 in the Nether). Bounded prior legs in the same
    run: `shipwreck_end` +141 purpur_block (≥129), `pyramid_snowy`
    +7940 snow_block (≥2606), `igloo_mushroom` +49 red_mushroom_block
    (≥49).
  - `e2e-villages-selftest.log` — `SELFTEST=1`: `FAIL: selftest: the
    village_badlands has no purpur_block, so this assertion fails as
    designed` + `EXIT:1` (after the same placements).
  - `e2e-villages-nocontent.log` — `NO_CONTENT=1`: `FAIL: village_oak
    is not carried: There is no structure with type
    "repurposed_structures:village_oak"` + `EXIT:1`.
- `check-e2e-logs.py repurposed_structures --strict`,
  `verify-sdk-package.py repurposed_structures` and
  `check-slice.py repurposed_structures --strict`: run fresh after this
  section; see the slice report
  `var/migration/slice-repurposed_structures-villages.md` for the
  recorded exits. No publishing in this slice: the orchestrator appends
  the 0.1.7 Update record via the publisher.

### Slice 9 verification (temples, pin 7ec3f5b)

- Slot status first (resumed session): 1/5 running, 0 waiting, no orphan
  `repurposed_structures` lease (the pre-stop diag waiter died with the
  stop; adoption recorded in `STOPPED.md`). The slice was stopped by owner
  order mid-diag on 2026-12-14 and resumed under the capacity-tier ruling;
  gate/carry/build/check/fits evidence below the stop line is the pre-stop
  run, re-measured identical after resume (`carry-temples-check2.log`,
  `verify-temples2.log`).
- Gate census FIRST (`gate-temples.log`, raw dump
  `gate-temples-census-raw.log`): `force_place` row re-measured standing
  (`processor.rs` byte-identical `11cd443`..`7ec3f5b`, sha256 `45b813a9…`,
  decode `:751-876`); per-variant closures with file+line; the
  spawner-randomizing verdict per variant (rides `horizon:spawner_mobs`
  with `rs_spawners` written in for the five nether temples, n/a for
  taiga/ocean); taiga's structure void rides `minecraft:block_ignore`;
  ocean `blocked(structure_surface_processor)`; thresholds as in the
  census paragraph above. Package re-measured 0.1.7 (3,110,501 B,
  `168a3e06…`); 0.1.8 verified unused.
- TDD red first: `verify.py` extended (require the 6 temples, refuse
  temple_ocean, require the written-in spawner mobs and taiga's
  block_ignore); against the 0.1.7 tree it failed for exactly that reason
  (`verify-temples-red.log`, EXIT:1). Then `carry.py` extended (temple
  family; spawner + structure-void forms scoped to `temples/*` lists).
  Verify then caught its own checker gap — spawner mob entity ids flagged
  as unknown blocks — fixed in `verify.py` to skip `entity` compounds,
  not in the content.
- `carry.py --check` → `carry --check: content/ matches the jar`
  (exit 0, `carry-temples-check.log`): 68 structures (of which temples 6),
  18 sets, 401 pools, 204 processor lists, 1621 templates, 89 placed
  features, 75 loot tables, 106 tags.
- `verify.py --resources <prepared 26.3>` → `PASS: every reference
  resolves and every shape is 26.3` (exit 0, `verify-temples.log`): 68
  structures, 485 block ids all in 26.3.
- Build through the slot runner with BUILD_LOCAL unset (forwarded,
  `build-temples.log` exit 0): `cargo horizon-mod build` in `content/`,
  copied to the port root. Final package (0.1.8): `repurposed_structures.hmod`,
  **3,166,280 B**, sha256
  `668716b186cae09c081df41f37d33702b7214a482828047d25bf6695ac384175`,
  **2585 entries** (re-measured from disk after the pull-back and again
  after resume; identical).
- `cargo horizon-mod check repurposed_structures.hmod` (forwarded,
  exit 0, `sdk-check-temples.log`) → `repurposed_structures 0.1.8 (mod, API
  0.2, both)`, `no code: content only, nothing to run`. `fits` (forwarded)
  answers "doesn't apply" for a content mod (exit 2, the recorded n/a
  marker, `sdk-fits-temples.log`).
- Site-search probes in the seed-20261214 world (`diag-temples.log`,
  `diag-temples2.log`): locate-biome bases basalt_deltas [-96,160],
  crimson_forest [-288,-512], soul_sand_valley [-480,-1344], warped_forest
  [-320,-1824], nether_wastes [-448,-2464], taiga [192,160]. First
  census-meeting chunks: basalt -352,160 (+39 blackstone_stairs; the base
  chunk and two others counted 0 - the piece lands past the count radius
  there, recorded in `diag-temples.log`), crimson -32,-512 (+48), soul
  -480,-1344 (+25), warped -320,-1824 (+46), wasteland -192,-2464 (+24),
  taiga 192,160 (+971 spruce_wood, before=0). The temples carry no
  `horizon:start_checks`, so located chunks place at attempt 0.
- Spawner probe (`diag-temples5.log`): at the basalt site the placed
  spawner block (-354,63,163) answers `data get block` with "The target
  block is not a block entity" while the two natural fortress spawners in
  the same chunks read back full `mob_spawner` data (SpawnData blaze).
  Root cause at the pin: `SpawnerMobs::nbt()` writes no `id`
  (`processor.rs:656-676`) and `decode_block_entity` requires one
  (`save.rs:1179`), so `load_block_entity` inserts nothing. Recorded as
  gap 8; the signature deltas are the assertions, and the final harness
  dumps the same readback as a diagnostic line.
- `tools/e2e-temples.sh` through `build-slot.sh run --step e2e`
  (BUILD_LOCAL unset forwarded attempt; queue 4/5 running, 0 waiting at
  launch; the runner kept the offscreen legs local under its e2e guard —
  the scoped-local step, slices 3-8 precedent), all three legs in one
  lease (`runner-temples.log`), count-agnostic content grep (≥1 mod).
  No screenshot was taken (offscreen run; proof is the parsed
  `ctl find-block` deltas):
  - `e2e-temples-pass.log` — `PASS` + `EXIT:0`: unknown `temple_nope`,
    blocked `temple_ocean` and the three blocked villages refused in the
    same run with the exact parsed chat text `There is no structure with
    type "…"`; all 6 temples answered `Generated structure "…"` at their
    proven chunks at attempt 0 and added exactly their census thresholds
    (taiga +971 spruce_wood ≥971; basalt +39 blackstone_stairs ≥39;
    crimson +48 stripped_crimson_stem ≥48; soul +25 gray_terracotta ≥25;
    warped +46 stripped_warped_stem ≥46; wasteland +24
    nether_brick_stairs ≥24). Bounded prior legs in the same run:
    `village_oak` +1 bell (≥1), `shipwreck_end` +141 purpur_block (≥129),
    `pyramid_snowy` +7940 snow_block (≥2606). The basalt spawner dump
    line reads "The target block is not a block entity" (gap 8).
  - `e2e-temples-selftest.log` — `SELFTEST=1`: `FAIL: selftest: the
    temple_taiga has no purpur_block, so this assertion fails as
    designed` + `EXIT:1` (after the same placements).
  - `e2e-temples-nocontent.log` — `NO_CONTENT=1`: `FAIL: temple_taiga is
    not carried: There is no structure with type
    "repurposed_structures:temple_taiga"` + `EXIT:1`.
- `check-e2e-logs.py repurposed_structures --strict`,
  `verify-sdk-package.py repurposed_structures` and
  `check-slice.py repurposed_structures --strict`: run fresh after this
  section; see the slice report
  `var/migration/slice-repurposed_structures-temples.md` for the
  recorded exits. No publishing in this slice: the orchestrator appends
  the 0.1.8 Update record via the publisher.

### Slice 10 verification (pyramids2 re-gate, pin 7ec3f5b)

- Slot status first: 5/5 running, 0 waiting, no orphan
  `repurposed_structures` lease. Gate census ran FIRST and was logged to
  `gate-pyramids2.log` before any edit (force_place row re-measured
  standing; slice-6 spawner spots re-verified with every other processor
  in each closure stated; `search_for_highest_land` gated against the
  pin's `piece_limited` mapping and the game's named-key jigsaw decode).
  Duplicate check: the slice list ended at slice 9 (0.1.8) and its Next
  slice named this re-gate; 0.1.9 was unused (previous package 0.1.8).
- TDD red first: `verify.py` extended to require the 3 re-gated pyramids
  (6 pyramids total), refuse the remaining 5 blocked, require the
  written-in spawner mobs (husk/endermite/zombified_piglin ×10) with
  badlands' `custom_spawn_rules {block_light_limit 0-7}`, and refuse a
  surviving `search_for_highest_land` key; against the 0.1.8 tree it
  failed for exactly that reason (`verify-pyramids2-red.log`, EXIT:1).
  Then `carry.py` extended (pyramid family gains the three; pin spawner
  forms widened from `temples/*` to `temples/` + `pyramids/*` lists -
  the slice-6 pyramid lists hold neither processor, bytes unchanged;
  `search_for_highest_land` dropped with a recorded state line).
- `carry.py --check` → `carry --check: content/ matches the jar`
  (exit 0, `carry-pyramids2-check.log`): 71 structures (pyramids 6), 20
  sets, 406 pools, 207 processor lists, 1626 templates, 89 placed
  features, 79 loot tables, 109 tags.
- `verify.py --resources <prepared 26.3>` → `PASS: every reference
  resolves and every shape is 26.3` (exit 0, `verify-pyramids2.log`): 71
  structures, 489 block ids all in 26.3.
- Build through the slot runner with BUILD_LOCAL unset (forwarded,
  queue 3/5 running at launch, `build-pyramids2.log` exit 0):
  `cargo horizon-mod build` in `content/`, copied to the port root.
  Final package (0.1.9): `repurposed_structures.hmod`, **3,204,828 B**,
  sha256 `e070a54bc81a9eff685815fd96b1fe358e5a3d1b2ea99771a627e62faa1b0169`,
  **2610 entries** (re-measured from disk after the pull-back).
- `cargo horizon-mod check repurposed_structures.hmod` (forwarded,
  exit 0, `sdk-check-pyramids2.log`) → `repurposed_structures 0.1.9
  (mod, API 0.2, both)`, `no code: content only, nothing to run`.
  `fits` (forwarded) answers "doesn't apply" for a content mod (exit 2
  from the tool, the recorded n/a marker, `sdk-fits-pyramids2.log`).
- Site-search probes in the seed-20261214 world (`diag-pyramids2.log`,
  `diag-pyramids2b.log`): locate-biome bases badlands [2112,-1248],
  the_end [0,0], end_highlands [-736,768], nether_wastes [-32,-32]. All
  three placed at attempt 0 at their base chunks: badlands +278
  cut_red_sandstone (≥93; body 93 + pit), end +3905 obsidian at (0,0)
  with a 33,555 before-count from the gateway pillars - reproved clean
  on the outer island at -736,768 (+3471, before=0), nether +93
  polished_blackstone (≥93 exact). The badlands spawner find-block dump
  shows its 2 spawner blocks placed (gap 8: no block entity).
- `tools/e2e-pyramids2.sh` through `build-slot.sh run --step e2e`
  (BUILD_LOCAL unset forwarded attempt; queue 2/5 running, 0 waiting at
  launch; the runner kept the offscreen legs local under its e2e guard —
  the scoped-local step, slices 3-9 precedent), all three legs in one
  lease (`runner-pyramids2.log`), count-agnostic content grep (≥1 mod).
  No screenshot was taken (offscreen run; proof is the parsed
  `ctl find-block` deltas):
  - `e2e-pyramids2-pass.log` — `PASS` + `EXIT:0`: unknown `temple_nope`
    and `pyramid_nope`, blocked `temple_ocean` and the three blocked
    villages refused in the same run with the exact parsed chat text
    `There is no structure with type "…"`; all three pyramids answered
    `Generated structure "…"` at their proven chunks at attempt 0 and
    added over their census thresholds (badlands +278
    cut_red_sandstone ≥93, end +3471 obsidian ≥3018, nether +93
    polished_blackstone ≥93). Bounded prior legs in the same run:
    `temple_taiga` +971 spruce_wood (≥971), `village_oak` +1 bell (≥1),
    `shipwreck_end` +141 purpur_block (≥129).
  - `e2e-pyramids2-selftest.log` — `SELFTEST=1`: `FAIL: selftest: the
    pyramid_badlands has no purpur_block, so this assertion fails as
    designed` + `EXIT:1` (after the same placements).
  - `e2e-pyramids2-nocontent.log` — `NO_CONTENT=1`: `FAIL:
    pyramid_badlands is not carried: There is no structure with type
    "repurposed_structures:pyramid_badlands"` + `EXIT:1`.
- `check-e2e-logs.py repurposed_structures --strict`,
  `verify-sdk-package.py repurposed_structures` and
  `check-slice.py repurposed_structures --strict`: run fresh after this
  section; see the slice report
  `var/migration/slice-repurposed_structures-pyramids2.md` for the
  recorded exits. No publishing in this slice: the orchestrator appends
  the 0.1.9 Update record via the publisher.

## Next slice

Gate `stronghold_nether` first (census row `gate-nextfamily.log:56`):
its closure is `minecraft:rule` + `close_off_fluid_sources_processor`
(mapped since slice 1) + `fill_end_portal_frame_processor` +
`spawner_randomizing_processor` - and slices 9-10 proved the spawner
processor now rides `horizon:spawner_mobs` with its `rs_spawners` list
written in, so `fill_end_portal_frame_processor` is the single deciding
processor: census it file+line at the then-pin (search the pin's
`horizon-port-pack` `as_data` arms and the game's `processor.rs` decode
switch; if no data form exists it stays
`blocked(fill_end_portal_frame_processor)` and the slice closes as a
census audit with 0.1.9 legs re-proved, no bump). If it gates green,
carry only that variant (kind stays `mod`), census a
processor-untouched signature threshold (minimum over start-pool
elements), and prove fresh-site `/place structure
repurposed_structures:stronghold_nether` in the Nether at a
located-biome chunk whose parsed `ctl find-block` delta meets it, plus
unknown-id and blocked-variant refusals exact, `SELFTEST=1` inversion,
`NO_CONTENT=1` control, and bounded priors `temple_taiga` spruce_wood
≥971, `pyramid_nether` polished_blackstone ≥93 and `village_oak` bell
≥1 in the same run. Bump 0.1.10 only if it lands. After this gate, the
ancient cities (3 variants, slice-6 census: `end_gateway_processor`,
`noise_replace_with_properties_processor`, `block_removal_post_processor`
+ `tick_blocks_processor`) are the next census audit. Re-check
`blocked(force_place_mushroom_blocks_processor)` at every new pin
before other work.
