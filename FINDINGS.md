# Repurposed Structures — findings from the 1.21.1 NeoForge jar

Ported from **Repurposed Structures 7.5.22+1.21.1-neoforge**
(`TelepathicGrunt/RepurposedStructures`), the 1.21.1 NeoForge build ATM10 ships,
for Minecraft Java 26.3 on Horizon `1d63e0a5a37a7a708eb0b32b49bf0dfeb28ed8a9`.

- Jar: `ports/_shared/licence-cache/repurposed_structures-7.5.22+1.21.1-neoforge.jar`
  (8,246,760 B, sha256 `64e64109acf7673b969aca9b3cca0bb555777cd7038aa16aa32a1548d753f257`,
  sha1 `a64f6b2d331d5c3a5feefcd18d23f4585a42b097` = Modrinth's, project
  `QDNS5oAT` version `8duZuWci`).
- Licence: `META-INF/neoforge.mods.toml` `license="https://github.com/TelepathicGrunt/RepurposedStructures/blob/latest-released/LICENSE"`
  → **LGPL-3.0-only** (rank 1, copyleft; see `notes.md` and `LICENSE-NOTICE.md`).
- Class + tier (source map row 399, `atm10-sources.csv`): **content / data**.

## 1. What the jar contains

| Kind | Files | Notes |
|---|---:|---|
| `worldgen/structure` | 107 | all of them a mod type, none `minecraft:` |
| `worldgen/structure_set` | 37 | placement `repurposed_structures:advanced_random_spread` |
| `worldgen/template_pool` | 1,099 | vanilla element types only |
| `worldgen/processor_list` | 327 | mod `pillar`/`bottom_pillar`/`void`/`spawner`/… plus vanilla `rule` |
| `worldgen/configured_feature` | 136 | |
| `worldgen/placed_feature` | 157 | |
| `structure/*.nbt` (templates) | 3,162 | gzipped, 1.21.1 palettes |
| `tags/worldgen/biome` | 165 | `has_structure/**` plus the `collections/**` they name |
| `tags/worldgen/structure_set` | 15 | the sets each structure keeps away from |
| `tags/worldgen/structure` | 49 | collections and explorer maps |
| `loot_table` | 179 | chests, shulker boxes, entity tables |
| `rs_spawners` | 56 | mob lists the spawner processors read |
| `rs_pieces_spawn_counts` | 22 | piece caps for the piece-limited families |
| `advancement` | 19 | |
| `assets/` | 13 | logo, lang (`en_us` + 12) |

Structure types in the jar, by count (this is what decides what is carryable):

| Type | n | Carryable as data? |
|---|---:|---|
| `repurposed_structures:generic_jigsaw_structure` | 65 | **yes** → `minecraft:jigsaw` + `horizon:start_checks` + `horizon:piece_limited` |
| `repurposed_structures:generic_nether_jigsaw_structure` | 14 | **yes**, same mapping |
| `repurposed_structures:generic_mineshaft` | 10 | **carried in slice 2** → `minecraft:jigsaw` + `horizon:piece_limited` with `"layout": "mineshaft"` (the engine's `PieceLimitedJigsawManager::postLayoutAdjustments`, `piece_limited.rs:373,459`) |
| five Nether mineshaft jigsaws (`basalt`, `crimson`, `nether`, `soul`, `warped`) | 5 | **carried in slice 2** as `generic_jigsaw_structure` with the generic layout (their `y_allowance`/land search is already expressible); the engine port-pack note at `docs/modpacks.md:722` measured 47 of these starting in a 128×128-chunk square at seed 1234 |
| `repurposed_structures:mineshaft_end` | 1 | **not carried**: a Java End structure type with `min_island_thickness_allowed`, not a data form (the 16 mineshaft files split into 15 carryable + this one) |
| `repurposed_structures:mansion_structure` | 8 | **no data at all**: no template pools; the mansion is generated in Java |
| `repurposed_structures:monument_structure` | 4 | **no data at all**, generated in Java |
| `repurposed_structures:shipwreck_nether_structure` | 3 | Java type |
| `repurposed_structures:city_nether_structure`, `stronghold_end`, `mineshaft_end` | 3 | Java types |

## 2. The subset this slice carries: outposts and witch huts

**24 structures** — the whole outpost family (18: 11 overworld, 5 nether,
ocean and end) and the whole witch-hut family (6). It is the largest family in
the jar whose processor set the target can express as data:

| Piece | Carried | Why this family |
|---|---:|---|
| structures | 24 | all `generic_jigsaw_structure` / `generic_nether_jigsaw_structure` |
| structure sets | 5 | `outposts_{overworld,nether,ocean,end}`, `witch_huts_overworld` |
| template pools | 80 | vanilla `single`/`list`/`feature`/`empty` elements only |
| processor lists | 21 | `minecraft:rule` + `minecraft:block_ignore`, and the mod's `bottom_pillar`/`pillar`/`waterlogging_when_replacing_water` — all three have a `horizon:` data form |
| templates | 211 | byte-identical |
| placed features | 2 | `chorus_plant_checked` (→ `minecraft:chorus_plant`) and `mobs/shulker_mob` (see the gap) |
| loot tables | 19 | `chests/outposts/*`, `shulker_boxes/outposts/end`, `chests/lucky_pool` |
| biome tags | 45 | the 24 `has_structure/*` tags and the `collections/*` they name |
| structure-set tags | 3 | the three avoidance tags the carried sets name |
| distinct block ids | 219 | **every one exists under the same id in 26.3** (checked against the prepared `registries.json`), so no block was renamed |

Nothing in this family reaches for a Java processor: the closure over the
211 templates' jigsaw blocks never leaves the family's own pools, and no pool
element names a mod `element_type`.

## 3. The rewrites (recorded one by one in `notes.md`)

1. Structure `type` → `minecraft:jigsaw`.
2. `valid_biome_radius_check` → `horizon:start_checks.biome_radius`;
   `terrain_height_radius_check` → `.terrain_radius`;
   `allowed_terrain_height_range` → `.terrain_range`;
   `cannot_spawn_in_liquid` → `.liquid = "lowest"`;
   `y_allowance.{min_y_allowed,max_y_allowed}` → `.min_y`/`.max_y`.
3. The mod's layout rules → `horizon:piece_limited` (`library: "repurposed"`,
   `min_y`, `max_y`, `burying`, `no_liquid`, `ignore_bounds_pools`,
   `land_search`, `ledge_offset_y`), and `use_bounding_box_hack` also sets
   vanilla's `use_expansion_hack`.
4. Structure set `placement.type` → `minecraft:random_spread`;
   `min_distance_from_world_origin` → `horizon:min_distance_from_world_origin`;
   `super_exclusion_zone` → `horizon:exclusion_zone` with the tag expanded.
5. Processor lists: 1.21.1 `{"Name","Properties"}` → 26.3 `{"id","properties"}`;
   `repurposed_structures:pillar_processor` → `horizon:pillar`,
   `bottom_pillar_processor` → `horizon:bottom_pillar`,
   `waterlogging_when_replacing_water_processor` →
   `horizon:waterlog_in_world_water`; the pillar's
   `pillar_processor_list` written inline (one level, as the game reads it).
6. Templates: byte-identical. 26.3 reads both palette shapes and every block id
   is unchanged, so nothing in the NBT needed rewriting.

No block, item, entity or template was dropped except the shulker feature (see
below), and no structure in the subset is half-carried: every pool a template
names, every template a pool names and every processor list either names is in
the package (`tools/verify.py` proves it).

## 4. What is not carried, and why

| Family | n | Why not in this slice |
|---|---:|---|
| mansions, monuments | 12 | **no data**: Java structure types that build their pieces in code; the jar has no pools or templates for them |
| mineshafts | 15 carried + 1 Java type | **slice 2**: 10 `generic_mineshaft` (with `layout=mineshaft`) and 5 Nether jigsaws carried; `mineshaft_end` stays not-ported (Java End type). The carry writes 15 structures, 8 sets, 221 pools, 90 processor lists, 422 templates, 68 placed features, 67 biome tags. |
| villages | 14 | `coral_alive_dead`, `noise_replace_with_properties`, `post_process_list`, `force_place_mushroom_blocks`, `super_gravity` have no data form |
| pyramids | 11 | `tick_blocks`, `random_replace_with_properties`, `air_processor`, `noise_replace_with_properties`, `force_place_mushroom_blocks` have no data form |
| temples | 7 | `structure_surface`, `noise_replace_with_properties` have no data form (their `structure_void` and `spawner_randomizing` parts do) |
| ancient cities | 3 | `tick_blocks`, `block_removal_post`, `end_gateway`, `noise_replace_with_properties` |
| igloos, ruins, ruined portal, shipwrecks, cities, fortress, bastion, strongholds | 15 | Java structure types (`shipwreck_nether`, `city_nether`, `stronghold_end`) and/or processors with no data form (`flood_with_water`, `remove_floating_blocks`, `fill_end_portal_frame`, `structure_surface`) |
| Advancements, `structure_map_trades`, `loot_modifiers`, `rs_spawners`, `rs_pieces_spawn_counts` | — | read by the mod's Java code; the outpost/witch-hut families reference none of the first four, and have no piece-count files |

The next slice should start from **ruins_land** and **ruined_portal_end**
(vanilla `rule`/`capped` processors only); the mineshafts were carried in
slice 2.

## 6. Slice 2 — the mineshaft family

The gate (`ports/_shared/evidence/repurposed_structures/gate-mineshaft.log`)
was green before any edit:

- `horizon:piece_limited` decodes `"layout": "mineshaft"` in the engine:
  `crates/horizon-world/src/worldgen/structure/piece_limited.rs:17,169,373`
  (`Some("mineshaft") => Layout::Mineshaft`, followed by
  `MineshaftStructure.postLayoutAdjustments`, which moves the top 15 blocks
  under the terrain). Present in every engine checkout from `41f822b` through
  `1d63e0a`, so it is stable at the working pin `0a875da`.
- The engine's own port-pack maps `repurposed_structures:generic_mineshaft`
  to `minecraft:jigsaw` and writes `limited["layout"] = "mineshaft"`
  (`horizon-port-pack/src/worldgen.rs:52,268,271,286`, test at `:1200-1210`).
- The three data forms its processors need are in the engine's processor
  decoder: `horizon:mineshaft_sky_view`, `horizon:close_off_fluid_sources`
  and `horizon:close_off_air_sources` (`processor.rs:858,861,875`).
- The 15 carryable structures' pool elements are all vanilla
  (`single` 270, `feature` 10, `empty` 15; 0 mod element types, 0 dangling
  pools). The templates hold no `minecraft:chain` palette entry, but 74
  carried worldgen JSON files name it 115 times (processor block
  predicates); `docs/modpacks.md:719-723` requires `chain` → `iron_chain`
  or those files fail to load at 26.3. The carry renames every occurrence.

The first green attempt was red for a real reason: the game log dropped all
ten Overworld start pools with `invalid world generation field: replacement
rule type`. The engine's `rule_test.rs:149-193` and `processor.rs:114-144`
only accept `horizon:matter_phase` and
`horizon:piece_origin_axis_aligned_linear_pos`, not the mod's
`repurposed_structures:*_rule_test` ids (102 + 101 predicates). The carry now
renames them, `verify.py` fails on any surviving mod rule test, and the next
game leg placed all 15 structures. The harness itself also had a defect: a
13×13-chunk `forceload` per structure stalled the server thread with 39
structures in worldgen; a teleport + `wait 200` loads the target chunk enough
for `/place structure` to answer `Generated structure`.

Dropped as Java-only processors (recorded as gaps, not defects):
`structure_void_processor` (69) and `spawner_randomizing_processor` (15).
The ten `decor/*` placed features name mod Java configured-feature types, so
their jigsaw `feature_pool_element`s place nothing (same shape as the End
outpost's shulker feature), while the structures and their rails place.

## 5. The one behaviour gap inside the carried subset

`outposts/end/shulker_pool` names the placed feature `repurposed_structures:mobs/shulker_mob`,
whose configured feature is the mod's Java type `repurposed_structures:shulker_mob`.
The configured feature is not carried, so the End outpost spawns **no shulkers**;
its chorus plants do place (`chorus_plant_checked` → `minecraft:chorus_plant`).
This is recorded in `notes.md`; nothing else in the subset depends on Java code.
