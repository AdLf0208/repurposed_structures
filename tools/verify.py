#!/usr/bin/env python3
"""Static checks on the carried Repurposed Structures content.

Proves the `content/` tree is a whole subset: every pool, template, processor
list, loot table and placed feature a carried structure reaches exists in the
tree, no 1.21.1-only shape survived, and (with `--resources`) every block id
the carried templates and processor lists name exists in the 26.3 registry.

Exit 0 = every check passed; 1 = at least one failed, printed as FAIL.
"""

from __future__ import annotations

import argparse
import gzip
import json
import os
import re
import struct
import sys
from collections import Counter

NS = "repurposed_structures"
CAMPAIGN = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_nbt(raw: bytes):
    import importlib.util
    spec = importlib.util.spec_from_file_location(
        "carry", os.path.join(ROOT, "tools", "carry.py"))
    carry = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(carry)
    return carry.read_nbt(raw)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--content", default=os.path.join(ROOT, "content"))
    ap.add_argument("--resources",
                    default=os.environ.get(
                        "RES",
                        "/home/adlf/Desktop/horizon/.local/horizon-client/26.3"))
    args = ap.parse_args()
    data = os.path.join(args.content, "data", NS)
    failures: list[str] = []

    def fail(text: str) -> None:
        failures.append(text)

    def load(kind: str, path: str):
        with open(os.path.join(data, "worldgen", kind, path + ".json")) as f:
            return json.load(f)

    structures = {}
    for base, _, files in os.walk(os.path.join(data, "worldgen", "structure")):
        for f in files:
            rel = os.path.relpath(os.path.join(base, f), os.path.join(data, "worldgen", "structure"))
            structures[f"{NS}:{rel[:-5]}"] = json.load(open(os.path.join(base, f)))
    sets = {}
    for base, _, files in os.walk(os.path.join(data, "worldgen", "structure_set")):
        for f in files:
            rel = os.path.relpath(os.path.join(base, f), os.path.join(data, "worldgen", "structure_set"))
            sets[f"{NS}:{rel[:-5]}"] = json.load(open(os.path.join(base, f)))
    pools = {}
    for base, _, files in os.walk(os.path.join(data, "worldgen", "template_pool")):
        for f in files:
            rel = os.path.relpath(os.path.join(base, f), os.path.join(data, "worldgen", "template_pool"))
            pools[f"{NS}:{rel[:-5]}"] = json.load(open(os.path.join(base, f)))
    processors = {}
    for base, _, files in os.walk(os.path.join(data, "worldgen", "processor_list")):
        for f in files:
            rel = os.path.relpath(os.path.join(base, f), os.path.join(data, "worldgen", "processor_list"))
            processors[f"{NS}:{rel[:-5]}"] = json.load(open(os.path.join(base, f)))
    placed = {}
    for base, _, files in os.walk(os.path.join(data, "worldgen", "placed_feature")):
        for f in files:
            rel = os.path.relpath(os.path.join(base, f), os.path.join(data, "worldgen", "placed_feature"))
            placed[f"{NS}:{rel[:-5]}"] = json.load(open(os.path.join(base, f)))
    templates = set()
    for base, _, files in os.walk(os.path.join(data, "structure")):
        for f in files:
            rel = os.path.relpath(os.path.join(base, f), os.path.join(data, "structure"))
            templates.add(f"{NS}:{rel[:-4]}")
    loot = set()
    for base, _, files in os.walk(os.path.join(data, "loot_table")):
        for f in files:
            rel = os.path.relpath(os.path.join(base, f), os.path.join(data, "loot_table"))
            loot.add(f"{NS}:{rel[:-5]}")
    biome_tags = set()
    for base, _, files in os.walk(os.path.join(data, "tags", "worldgen", "biome")):
        for f in files:
            rel = os.path.relpath(os.path.join(base, f), os.path.join(data, "tags", "worldgen", "biome"))
            biome_tags.add(f"{NS}:{rel[:-5]}")
    set_tags = set()
    for base, _, files in os.walk(os.path.join(data, "tags", "worldgen", "structure_set")):
        for f in files:
            rel = os.path.relpath(os.path.join(base, f), os.path.join(data, "tags", "worldgen", "structure_set"))
            set_tags.add(f"{NS}:{rel[:-5]}")

    # 1. Every structure is vanilla's jigsaw and its pool/biome tag exist.
    for sid, s in structures.items():
        short = sid.split(":", 1)[1]
        family = ("outpost" if short.startswith("outpost_")
                  else "witch_hut" if short.startswith("witch_hut_")
                  else "mineshaft" if short.startswith("mineshaft_")
                  else "ruins_land" if short.startswith("ruins_land_")
                  else "ruined_portal_end" if short == "ruined_portal_end"
                  else "ruins_nether" if short == "ruins_nether"
                  else "igloo" if short in ("igloo_mushroom", "igloo_stone")
                  else "pyramid" if short in ("pyramid_giant_tree_taiga",
                                             "pyramid_icy", "pyramid_snowy",
                                             "pyramid_badlands", "pyramid_end",
                                             "pyramid_nether")
                  else "shipwreck" if short == "shipwreck_end"
                  else "village" if short in (
                      "village_badlands", "village_bamboo", "village_birch",
                      "village_cherry", "village_crimson", "village_dark_forest",
                      "village_giant_taiga", "village_jungle", "village_mountains",
                      "village_oak", "village_warped")
                  else "temple" if short in (
                      "temple_nether_basalt", "temple_nether_crimson",
                      "temple_nether_soul", "temple_nether_warped",
                      "temple_nether_wasteland", "temple_taiga")
                  else None)
        if family is None:
            fail(f"{sid}: outside the carried families")
        if s.get("type") != "minecraft:jigsaw":
            fail(f"{sid}: type {s.get('type')!r} is not minecraft:jigsaw")
        layout = s.get("horizon:piece_limited", {}).get("layout")
        if family == "mineshaft":
            # The ten generic_mineshaft starts need the engines's post-layout
            # step; the five Nether jigsaw variants use the generic layout.
            if short.split("_", 1)[1] in {"birch", "dark_forest", "desert", "icy", "jungle",
                              "ocean", "savanna", "stone", "swamp", "taiga"}:
                if layout != "mineshaft":
                    fail(f"{sid}: generic_mineshaft is missing layout=mineshaft")
            elif layout is not None:
                fail(f"{sid}: Nether mineshaft has an unexpected layout {layout!r}")
        if s.get("start_pool") not in pools:
            fail(f"{sid}: start pool {s.get('start_pool')} is not carried")
        tag = s.get("biomes", "")
        if not tag.startswith("#") or tag[1:] not in biome_tags:
            fail(f"{sid}: biome tag {tag!r} is not carried")
        if "Name" in json.dumps(s) or "Properties" in json.dumps(s):
            fail(f"{sid}: 1.21.1 block-state shape survived")
    outposts = [s for s in structures if s.split(":", 1)[1].startswith("outpost_")]
    witch = [s for s in structures if s.split(":", 1)[1].startswith("witch_hut_")]
    mines = [s for s in structures if s.split(":", 1)[1].startswith("mineshaft_")]
    if len(outposts) != 18:
        fail(f"expected 18 outposts, carried {len(outposts)}")
    if len(witch) != 6:
        fail(f"expected 6 witch huts, carried {len(witch)}")
    if len(mines) != 15:
        fail(f"expected 15 mineshafts, carried {len(mines)}")
    ruins = [s for s in structures if s.split(":", 1)[1].startswith("ruins_land_")]
    portals = [s for s in structures if s.split(":", 1)[1] == "ruined_portal_end"]
    if len(ruins) != 4:
        fail(f"expected 4 ruins_land structures, carried {len(ruins)}")
    if len(portals) != 1:
        fail(f"expected 1 ruined_portal_end structure, carried {len(portals)}")
    nether_ruins = [s for s in structures if s.split(":", 1)[1] == "ruins_nether"]
    if len(nether_ruins) != 1:
        fail(f"expected 1 ruins_nether structure, carried {len(nether_ruins)}")
    igloos = [s for s in structures if s.split(":", 1)[1].startswith("igloo_")]
    if len(igloos) != 2:
        fail(f"expected 2 igloo structures (mushroom, stone), carried {len(igloos)}")
    for blocked_variant in ("igloo_grassy", "igloo_mangrove"):
        if f"{NS}:{blocked_variant}" in structures:
            fail(f"{blocked_variant}: carried but blocked(force_place_mushroom_blocks_processor)")
    for variant in ("igloo_mushroom", "igloo_stone"):
        if f"{NS}:{variant}" not in structures:
            fail(f"expected {variant} structure, carried none")
    pyramids = [s for s in structures if s.split(":", 1)[1].startswith("pyramid_")]
    if len(pyramids) != 6:
        fail(f"expected 6 pyramid structures (giant_tree_taiga, icy, snowy, "
             f"badlands, end, nether), carried {len(pyramids)}")
    for blocked_variant in ("pyramid_dark_forest", "pyramid_flower_forest",
                            "pyramid_jungle", "pyramid_mushroom", "pyramid_ocean"):
        if f"{NS}:{blocked_variant}" in structures:
            fail(f"{blocked_variant}: carried but blocked by its Java processor (gate-nextfamily.log)")
    for variant in ("pyramid_giant_tree_taiga", "pyramid_icy", "pyramid_snowy",
                    "pyramid_badlands", "pyramid_end", "pyramid_nether"):
        if f"{NS}:{variant}" not in structures:
            fail(f"expected {variant} structure, carried none")
    # pyramid_nether's search_for_highest_land flag has no pin handler
    # (gate-pyramids2.log): the carry drops it and land_search governs; the
    # jar key must not survive into the shipped minecraft:jigsaw JSON.
    for sid, s in structures.items():
        if "search_for_highest_land" in json.dumps(s):
            fail(f"{sid}: jar key search_for_highest_land survived the carry")
    shipwrecks = [s for s in structures if s.split(":", 1)[1].startswith("shipwreck_")]
    if len(shipwrecks) != 1:
        fail(f"expected 1 shipwreck structure (shipwreck_end), carried {len(shipwrecks)}")
    for blocked_variant in ("shipwreck_crimson", "shipwreck_nether_bricks",
                            "shipwreck_warped"):
        if f"{NS}:{blocked_variant}" in structures:
            fail(f"{blocked_variant}: carried but blocked(shipwreck_nether_structure)")
    if f"{NS}:shipwreck_end" not in structures:
        fail("expected shipwreck_end structure, carried none")
    villages = [s for s in structures if s.split(":", 1)[1].startswith("village_")]
    if len(villages) != 11:
        fail(f"expected 11 village structures (badlands, bamboo, birch, cherry, "
             f"crimson, dark_forest, giant_taiga, jungle, mountains, oak, warped), "
             f"carried {len(villages)}")
    for blocked_variant in ("village_mushroom", "village_ocean", "village_swamp"):
        if f"{NS}:{blocked_variant}" in structures:
            fail(f"{blocked_variant}: carried but blocked by its Java processor (gate-villages.log)")
    for variant in ("village_badlands", "village_bamboo", "village_birch",
                    "village_cherry", "village_crimson", "village_dark_forest",
                    "village_giant_taiga", "village_jungle", "village_mountains",
                    "village_oak", "village_warped"):
        if f"{NS}:{variant}" not in structures:
            fail(f"expected {variant} structure, carried none")
    temples = [s for s in structures if s.split(":", 1)[1].startswith("temple_")]
    if len(temples) != 6:
        fail(f"expected 6 temple structures (5 nether, taiga), carried {len(temples)}")
    if f"{NS}:temple_ocean" in structures:
        fail("temple_ocean: carried but blocked(structure_surface_processor) (gate-temples.log)")
    for variant in ("temple_nether_basalt", "temple_nether_crimson",
                    "temple_nether_soul", "temple_nether_warped",
                    "temple_nether_wasteland", "temple_taiga"):
        if f"{NS}:{variant}" not in structures:
            fail(f"expected {variant} structure, carried none")
    # The jar's ledge_spot_offset (-1) must reach the pin's data form
    # (horizon:piece_limited.ledge_offset_y), never survive as a jar key.
    for sid, s in structures.items():
        if "ledge_spot_offset" in json.dumps(s):
            fail(f"{sid}: jar key ledge_spot_offset survived the carry")
    rn = structures.get(f"{NS}:ruins_nether")
    if rn is not None:
        limited = rn.get("horizon:piece_limited", {})
        if limited.get("ledge_offset_y") != -1:
            fail(f"ruins_nether: piece_limited.ledge_offset_y is "
                 f"{limited.get('ledge_offset_y')!r}, expected -1 (jar ledge_spot_offset)")
        if limited.get("land_search") != "lowest_land":
            fail(f"ruins_nether: piece_limited.land_search is "
                 f"{limited.get('land_search')!r}, expected 'lowest_land'")

    # 2. Structure sets name carried structures only.
    for sid, s in sets.items():
        if s.get("placement", {}).get("type") != "minecraft:random_spread":
            fail(f"{sid}: placement {s['placement'].get('type')!r}")
        for entry in s.get("structures", []):
            if entry.get("structure") not in structures:
                fail(f"{sid}: names uncarried structure {entry.get('structure')}")
        spacing = s["placement"].get("spacing", 0)
        separation = s["placement"].get("separation", 0)
        if spacing <= separation:
            fail(f"{sid}: spacing {spacing} <= separation {separation}")

    # 3. Every pool element resolves: templates, pools, processors, features.
    for pid, pool in pools.items():
        fallback = pool.get("fallback")
        if isinstance(fallback, str) and fallback.startswith(f"{NS}:") and fallback not in pools:
            fail(f"{pid}: fallback {fallback} is not carried")
        for element in pool.get("elements", []):
            e = element.get("element") or {}
            kind = e.get("element_type", "")
            used = e.get("processors")
            for ref in ([used] if isinstance(used, str) else (used or [])):
                if isinstance(ref, str) and ref.startswith(f"{NS}:") and ref not in processors:
                    fail(f"{pid}: processor list {ref} is not carried")
            location = e.get("location")
            if kind.endswith("single_pool_element") or kind.endswith("legacy_single_pool_element"):
                # minecraft: locations are vanilla-bundle templates (the
                # villages' common animal pens), provided by 26.3 and
                # censused in gate-villages.log; only RS templates are carried.
                if location.startswith(f"{NS}:") and location not in templates:
                    fail(f"{pid}: template {location} is not carried")
            elif kind.endswith("list_pool_element"):
                for sub in location if isinstance(location, list) else [location]:
                    if sub.startswith(f"{NS}:") and sub not in pools:
                        fail(f"{pid}: list element pool {sub} is not carried")
            elif kind.endswith("feature_pool_element"):
                feature = e.get("feature")
                if feature.startswith(f"{NS}:") and feature not in placed:
                    fail(f"{pid}: placed feature {feature} is not carried")
            elif kind.endswith("empty_pool_element"):
                pass
            else:
                fail(f"{pid}: element type {kind} is not vanilla's")

    # 4. Every template's jigsaw blocks target a carried pool, and its blocks exist.
    blocks_used: Counter = Counter()
    loot_used = set()
    for tid in templates:
        raw = os.path.join(data, "structure", tid.split(":", 1)[1] + ".nbt")
        tag = read_nbt(open(raw, "rb").read())
        for block in tag.get("blocks", []):
            nbt = block.get("nbt")
            if not isinstance(nbt, dict):
                continue
            pool = nbt.get("pool")
            if isinstance(pool, str) and pool.startswith(f"{NS}:") and pool not in pools:
                fail(f"{tid}: jigsaw targets uncarried pool {pool}")
            table = nbt.get("LootTable")
            if isinstance(table, str):
                loot_used.add(table)
        palettes = tag.get("palettes") or [{"palette": tag.get("palette", [])}]
        for palette in palettes:
            for state in palette.get("palette", []):
                name = state.get("Name") or state.get("id")
                if name:
                    blocks_used[name] += 1
    # The mineshaft start pools are exactly one element: the room template,
    # processors a `mineshafts/*` list. The room's jigsaw blocks carry
    # final_state structure_void, which JigsawReplacement skips by itself
    # (processor.rs:1088-1106), and its rule processor WRITES structure_void
    # where the world holds air/rail/chain - so the room's processors must be a
    # carried mineshafts/ list, whose void form is checked in 5.
    for sid in mines:
        start = structures[sid].get("start_pool")
        pool = pools.get(start) or {}
        elements = pool.get("elements", [])
        if len(elements) != 1:
            fail(f"{sid}: start pool {start} has {len(elements)} elements, expected 1 (the room)")
            continue
        e = elements[0].get("element") or {}
        location = e.get("location", "")
        if not location.startswith(f"{NS}:mineshafts/") or not location.endswith("/room"):
            fail(f"{sid}: start element is {location!r}, expected a mineshafts/<v>/room")
            continue
        used = e.get("processors")
        refs = [used] if isinstance(used, str) else (used or [])
        if not any(isinstance(r, str) and r.startswith(f"{NS}:mineshafts/") for r in refs):
            fail(f"{sid}: start room processors {refs} are not a carried mineshafts/ list")
    for table in sorted(loot_used):
        if table.startswith(f"{NS}:") and table not in loot:
            # The End outpost's shulker box names a map table the mod builds in
            # code; a recorded gap, not a missing file.
            if table != f"{NS}:explorer_maps/ancient_city_end":
                fail(f"loot table {table} is named but not carried")

    # 5. No modded processor type, no 1.21.1 shape, no old chain id.
    for pid, value in processors.items():
        text = json.dumps(value)
        if "Name" in text or "Properties" in text:
            fail(f"{pid}: 1.21.1 block-state shape survived")
        if '"minecraft:chain"' in text:
            fail(f"{pid}: 1.21.1 chain id survived the 26.3 rename")
        if re.search(r'"repurposed_structures:[a-z_]*_rule_test"', text):
            fail(f"{pid}: a mod Java rule test survived; the game drops the pool with 'replacement rule type'")
        for match in re.findall(r'"processor_type": "([^"]+)"', text):
            if match.startswith(f"{NS}:"):
                fail(f"{pid}: Java processor {match} survived")
            if not (match.startswith("minecraft:") or match.startswith("horizon:")):
                fail(f"{pid}: unknown processor type {match}")
        # Pin 11cd443 decodes only these predicate types (rule_test.rs:149-194
        # plus the PosRule types in processor.rs); anything else makes the
        # game drop the pool with "replacement rule type".
        allowed_predicates = {
            "minecraft:always_true", "minecraft:block_match",
            "minecraft:blockstate_match", "minecraft:tag_match",
            "minecraft:random_block_match", "minecraft:random_blockstate_match",
            "minecraft:height_match", "minecraft:not", "minecraft:all_of",
            "minecraft:any_of", "horizon:matter_phase",
            "horizon:piece_origin_axis_aligned_linear_pos", "horizon:y_value",
        }
        for match in re.findall(r'"predicate_type": "([^"]+)"', text):
            if match not in allowed_predicates:
                fail(f"{pid}: predicate type {match} is not decodable at the pin")
        # A capped append_loot delegate names a loot table; it must be carried
        # or the suspicious blocks it creates brush empty.
        for table in re.findall(r'"loot_table": "([^"]+)"', text):
            if table.startswith(f"{NS}:") and table not in loot:
                fail(f"{pid}: processor loot table {table} is not carried")
    # The temples' spawner processors must ride the pin's horizon:spawner_mobs
    # form with the mod's rs_spawners lists written in (gate-temples.log;
    # pin horizon-port-pack processors.rs:351-361), not be dropped as the
    # mineshafts' were. Each nether temple list names exactly one mob.
    expected_spawner_mobs = {
        "temples/basalt_randomizer": [("minecraft:magma_cube", 10)],
        "temples/crimson_randomizer": [("minecraft:zoglin", 10)],
        "temples/soul_randomizer": [("minecraft:skeleton", 10)],
        "temples/warped_randomizer": [("minecraft:strider", 10)],
        "temples/wasteland_randomizer": [("minecraft:zombified_piglin", 10)],
        # Slice 10: the three spawner-blocked pyramids ride the same form
        # (gate-pyramids2.log). Their spawner BEs are lost at placement by
        # the pin bug (notes gap 8); the lists themselves must still carry
        # the written-in mobs exactly as the pin's mapping produces them.
        "pyramids/badlands": [("minecraft:husk", 10)],
        "pyramids/end": [("minecraft:endermite", 10)],
        "pyramids/nether": [("minecraft:zombified_piglin", 10)],
    }
    for path, want in expected_spawner_mobs.items():
        pid = f"{NS}:{path}"
        value = processors.get(pid)
        if value is None:
            fail(f"{pid}: temple processor list is not carried")
            continue
        forms = [p for p in value.get("processors", [])
                 if p.get("processor_type") == "horizon:spawner_mobs"]
        if len(forms) != 1:
            fail(f"{pid}: expected exactly one horizon:spawner_mobs, carried {len(forms)}")
            continue
        got = [(m.get("entity", {}).get("id"), m.get("weight"))
               for m in forms[0].get("mobs", [])]
        if got != want:
            fail(f"{pid}: horizon:spawner_mobs mobs {got} != rs_spawners list {want}")
        if "rs_spawner_resourcelocation" in json.dumps(forms[0]):
            fail(f"{pid}: the jar spawner field survived the carry")
    # pyramid_badlands' spawner carries valid_block_light_level {0,7} in the
    # jar; the pin form writes it as custom_spawn_rules.block_light_limit.
    badlands_list = processors.get(f"{NS}:pyramids/badlands")
    if badlands_list is not None:
        forms = [p for p in badlands_list.get("processors", [])
                 if p.get("processor_type") == "horizon:spawner_mobs"]
        want_rules = {"block_light_limit": {"min_inclusive": 0, "max_inclusive": 7}}
        if len(forms) == 1 and forms[0].get("custom_spawn_rules") != want_rules:
            fail(f"{NS}:pyramids/badlands: custom_spawn_rules "
                 f"{forms[0].get('custom_spawn_rules')} != {want_rules}")
    # temple_taiga's list is only the mapped structure void: it must ride
    # minecraft:block_ignore over structure_void (port-pack processors.rs:332-334).
    taiga = processors.get(f"{NS}:temples/taiga_randomizer")
    if taiga is None:
        fail(f"{NS}:temples/taiga_randomizer: processor list is not carried")
    else:
        forms = [p for p in taiga.get("processors", [])
                 if p.get("processor_type") == "minecraft:block_ignore"]
        if forms != [{"processor_type": "minecraft:block_ignore",
                      "blocks": ["minecraft:structure_void"]}]:
            fail(f"{NS}:temples/taiga_randomizer: structure void did not ride "
                 f"minecraft:block_ignore: {forms}")
    # Every carried mineshaft list names the jar's structure_void_processor
    # (69 of 69), so each must ride minecraft:block_ignore over structure_void
    # exactly once - the pin's mapping (horizon-port-pack processors.rs:332-334)
    # and the only processor that skips structure_void blocks
    # (processor.rs:753 decode, :1069 skip). The spawner_randomizing_processor
    # stays dropped on purpose: at this pin its form loses the spawner block
    # entity (notes gap 8), so riding it would regress working spawners.
    void_form = {"processor_type": "minecraft:block_ignore",
                 "blocks": ["minecraft:structure_void"]}
    for pid, value in processors.items():
        if not pid.startswith(f"{NS}:mineshafts/"):
            continue
        forms = [p for p in value.get("processors", [])
                 if p.get("processor_type") == "minecraft:block_ignore"]
        if forms != [void_form]:
            fail(f"{pid}: structure void did not ride minecraft:block_ignore: {forms}")

    # 6. Every biome tag a carried tag names is carried too.
    for tid in biome_tags:
        path = os.path.join(data, "tags", "worldgen", "biome", tid.split(":", 1)[1] + ".json")
        tag = json.load(open(path))
        for key in ("values", "remove", "fabric:remove", "neoforge:remove"):
            for value in tag.get(key, []) or []:
                entry = value if isinstance(value, str) else value.get("id", "")
                if not isinstance(entry, str) or not entry.startswith(f"#{NS}:"):
                    continue
                inner = entry[1:]
                if inner not in biome_tags:
                    fail(f"{tid}: names uncarried tag {entry} in {key}")

    # 7. Every block the carry names exists in 26.3 (when the registry is there).
    if os.path.isdir(args.resources):
        registry = json.load(open(os.path.join(args.resources, "registries.json")))
        known = set(registry["minecraft:block"]["entries"])
        for name in sorted(blocks_used):
            if name not in known:
                fail(f"block {name} is not in the 26.3 registry")

        def block_ids(value):
            """Every `minecraft:` id under a key that names a block."""
            out = set()
            if isinstance(value, list):
                for v in value:
                    out |= block_ids(v)
            elif isinstance(value, dict):
                for key, val in value.items():
                    # A spawner mob's entity compound names an ENTITY id
                    # (horizon:spawner_mobs mobs[].entity.id), not a block.
                    if key == "entity" and isinstance(val, dict):
                        continue
                    if key in ("id", "block", "Name") and isinstance(val, str) \
                       and val.startswith("minecraft:"):
                        out.add(val)
                    out |= block_ids(val)
            return out

        for pid, value in processors.items():
            for name in sorted(block_ids(value)):
                if name not in known:
                    fail(f"{pid}: block {name} is not in the 26.3 registry")

    print(f"structures {len(structures)} (18 outposts, 6 witch huts, 15 mineshafts, "
          f"{len(ruins)} ruins_land, {len(portals)} ruined_portal_end, "
          f"{len(nether_ruins)} ruins_nether, {len(igloos)} igloos, "
          f"{len(pyramids)} pyramids, {len(shipwrecks)} shipwrecks, "
          f"{len(villages)} villages, {len(temples)} temples)  sets {len(sets)}  "
          f"pools {len(pools)}  processor lists {len(processors)}  templates {len(templates)}  "
          f"placed features {len(placed)}  loot tables {len(loot)}  "
          f"biome tags {len(biome_tags)}  set tags {len(set_tags)}  "
          f"blocks used {len(blocks_used)}")
    if failures:
        for text in failures:
            print(f"FAIL: {text}", file=sys.stderr)
        return 1
    print("PASS: every reference resolves and every shape is 26.3")
    return 0


if __name__ == "__main__":
    sys.exit(main())
