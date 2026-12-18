#!/usr/bin/env python3
"""Carry the Repurposed Structures outpost, witch-hut and mineshaft families into a content `.hmod`.

Input:  ports/_shared/licence-cache/repurposed_structures-<version>.jar (1.21.1 NeoForge)
Output: content/data/repurposed_structures/**  (worldgen JSON, templates, tags, loot)

The carry is mechanical and deterministic: same jar in, same bytes out. It
rewrites only what the 26.3 target cannot read, and prints a report of every
rewrite so `notes.md` can record it:

  * structure `repurposed_structures:generic_jigsaw_structure` and
    `:generic_nether_jigsaw_structure` -> `minecraft:jigsaw`, with the mod's
    start rules under `horizon:start_checks` and its layout rules under
    `horizon:piece_limited` (docs/modpacks.md, `horizon-port-pack`'s
    `worldgen.rs` mapping);
  * structure set placement `repurposed_structures:advanced_random_spread` ->
    `minecraft:random_spread`, with the origin distance and the set-avoidance
    zone under `horizon:` keys;
  * processor lists: block states from 1.21.1's `{"Name","Properties"}` to
    26.3's `{"id","properties"}`, the mod's Java pillar and waterlogging
    processors to the game's `horizon:` types with the mod's fields, and the
    nested pillar list written inline;
  * templates: copied byte-identical (the game reads both state shapes).

Nothing else is touched: pools are vanilla element types already, loot tables
are 1.21.1 shape the game reads (`name`, float rolls), and every block the
carried templates use exists under the same id in 26.3 (`tools/verify.py`).
"""

from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import os
import shutil
import struct
import sys
import zipfile
from collections import Counter, defaultdict

NS = "repurposed_structures"
DEFAULT_JAR = (
    "ports/_shared/licence-cache/repurposed_structures-7.5.22+1.21.1-neoforge.jar"
)
FAMILIES = {"outposts", "witch_huts"}

# Structure types that are vanilla's jigsaw with the mod's start rules.
JIGSAWS = {
    f"{NS}:generic_jigsaw_structure": "repurposed",
    f"{NS}:generic_nether_jigsaw_structure": "repurposed",
    f"{NS}:generic_mineshaft": "repurposed",
}
# The engines's PieceLimitedJigsawManager postLayoutAdjustments: the ten
# Overworld mineshafts are moved under the terrain (`docs/modpacks.md`,
# `horizon-world/.../piece_limited.rs`).
MINESHAFT = f"{NS}:generic_mineshaft"
# The mod's jigsaw start rules and the `horizon:start_checks` key each becomes.
START_RULES = [
    ("valid_biome_radius_check", "biome_radius"),
    ("terrain_height_radius_check", "terrain_radius"),
    ("allowed_terrain_height_range", "terrain_range"),
]
# Fields the mod's own codec reads to lay pieces out; the game's piece-limited
# assembler takes them under `horizon:piece_limited`.
LAYOUT_RULES = ["y_allowance", "burying_type", "use_bounding_box_hack",
                "pools_that_ignore_boundaries", "land_search_direction",
                "ledge_offset_y", "ledge_spot_offset",
                "search_for_highest_land"]
# The mod's Java processors the game runs as data (`horizon-world`'s
# `structure::processor`), by type.
PROCESSORS = {
    f"{NS}:pillar_processor": "horizon:pillar",
    f"{NS}:bottom_pillar_processor": "horizon:bottom_pillar",
    f"{NS}:close_off_fluid_sources_processor": "horizon:close_off_fluid_sources",
    f"{NS}:close_off_air_sources_processor": "horizon:close_off_air_sources",
    f"{NS}:waterlogging_when_replacing_water_processor": "horizon:waterlog_in_world_water",
    f"{NS}:mineshaft_sky_view_processor": "horizon:mineshaft_sky_view",
}
# Placements that are vanilla's random spread with the mod's extra rules.
SPREADS = {f"{NS}:advanced_random_spread": "minecraft:random_spread"}


# --- a small NBT reader: only what a scan needs (gzip + big-endian tags) ----

class Nbt:
    def __init__(self, raw: bytes) -> None:
        self.raw, self.i = raw, 0

    def u1(self) -> int:
        v = self.raw[self.i]
        self.i += 1
        return v

    def take(self, n: int) -> bytes:
        v = self.raw[self.i:self.i + n]
        self.i += n
        return v

    def i2(self) -> int:
        return struct.unpack(">h", self.take(2))[0]

    def i4(self) -> int:
        return struct.unpack(">i", self.take(4))[0]

    def i8(self) -> int:
        return struct.unpack(">q", self.take(8))[0]

    def f4(self) -> float:
        return struct.unpack(">f", self.take(4))[0]

    def f8(self) -> float:
        return struct.unpack(">d", self.take(8))[0]

    def string(self) -> str:
        return self.take(self.i2()).decode("utf-8", "replace")

    def payload(self, tag: int):
        if tag == 0:
            return None
        if tag == 1:
            return struct.unpack(">b", self.take(1))[0]
        if tag == 2:
            return self.i2()
        if tag == 3:
            return self.i4()
        if tag == 4:
            return self.i8()
        if tag == 5:
            return self.f4()
        if tag == 6:
            return self.f8()
        if tag == 7:
            return self.take(self.i4())
        if tag == 8:
            return self.string()
        if tag == 9:
            inner = self.u1()
            return [self.payload(inner) for _ in range(self.i4())]
        if tag == 10:
            out = {}
            while True:
                inner = self.u1()
                if inner == 0:
                    return out
                name = self.string()
                out[name] = self.payload(inner)
        if tag == 11:
            return [self.i4() for _ in range(self.i4())]
        if tag == 12:
            return [self.i8() for _ in range(self.i4())]
        raise ValueError(f"nbt tag {tag}")


def rewrite_template(raw: bytes) -> bytes:
    """26.3 renamed 1.21.1 `minecraft:chain` to `minecraft:iron_chain`.

    The ruins_nether templates (large_1..3, one palette entry each) carry the
    old id; the 26.3 registry has no `minecraft:chain`, so the palette entry
    would not resolve. NBT strings are length-prefixed and sequential, so
    splicing the one string (and its length) in the decompressed stream and
    re-gzipping deterministically (mtime 0) preserves every other byte.
    Templates without the old id are copied byte-identical.
    """
    decompressed = gzip.decompress(raw)
    old = b"\x00\x0fminecraft:chain"
    if old not in decompressed:
        return raw
    import io
    patched = decompressed.replace(old, b"\x00\x14minecraft:iron_chain")
    out = io.BytesIO()
    with gzip.GzipFile(filename="", mode="wb", fileobj=out, mtime=0) as fh:
        fh.write(patched)
    return out.getvalue()


def read_nbt(raw: bytes) -> dict:
    r = Nbt(gzip.decompress(raw))
    tag = r.u1()
    r.string()
    return r.payload(tag)


def jigsaw_pools(tag: dict) -> set[str]:
    """The target pools of a template's jigsaw blocks."""
    pools = set()
    for block in tag.get("blocks", []):
        nbt = block.get("nbt")
        if isinstance(nbt, dict) and isinstance(nbt.get("pool"), str):
            pools.add(nbt["pool"])
    return pools


# --- the jar as two maps: JSON text and raw bytes ---------------------------

class Jar:
    def __init__(self, path: str) -> None:
        self.path = path
        self.files: dict[str, bytes] = {}
        with zipfile.ZipFile(path) as z:
            for info in z.infolist():
                if info.is_dir():
                    continue
                self.files[info.filename] = z.read(info)

    def json(self, name: str):
        return json.loads(self.files[name].decode("utf-8-sig"))

    def has(self, name: str) -> bool:
        return name in self.files


# --- the carry -------------------------------------------------------------

def worldgen(jar: Jar) -> dict[str, dict[str, str]]:
    """`kind -> id -> file` of the mod's worldgen JSON in the jar."""
    out: dict[str, dict[str, str]] = defaultdict(dict)
    prefix = f"data/{NS}/worldgen/"
    for name in jar.files:
        if not name.startswith(prefix) or not name.endswith(".json"):
            continue
        rest = name[len(prefix):-len(".json")]
        kind, path = rest.split("/", 1)
        out[kind][f"{NS}:{path}"] = name
    return out


def rewrite_states(value):
    """1.21.1 `{"Name","Properties"}` -> 26.3 `{"id","properties"}`, deeply."""
    if isinstance(value, list):
        return [rewrite_states(v) for v in value]
    if not isinstance(value, dict):
        return value
    if "Name" in value and isinstance(value["Name"], str):
        out = {"id": value["Name"]}
        if "Properties" in value:
            out["properties"] = value["Properties"]
        for key, val in value.items():
            if key not in ("Name", "Properties"):
                out[key] = rewrite_states(val)
        return out
    return {k: rewrite_states(v) for k, v in value.items()}


# 26.3 calls 1.21.1's `minecraft:chain` the `minecraft:iron_chain`; a worldgen
# file naming the old id fails to load (docs/modpacks.md:719-723). Apply to
# every string in every carried JSON (processor block predicates, states,
# loot entries, pool elements); templates themselves hold neither id.
# The game's rule-test decoder (horizon-world/worldgen/rule_test.rs:149-193,
# structure/processor.rs:114-144) names these two mod Java rule tests by their
# data forms; leaving the mod ids makes a pool "left out: invalid world
# generation field: replacement rule type" (measured in the game log).
ID_RENAMES = {
    "minecraft:chain": "minecraft:iron_chain",
    "repurposed_structures:matter_phase_rule_test": "horizon:matter_phase",
    "repurposed_structures:piece_origin_axis_aligned_linear_pos_rule_test":
        "horizon:piece_origin_axis_aligned_linear_pos",
    "repurposed_structures:y_value_rule_test": "horizon:y_value",
}


def rename_ids(value):
    if isinstance(value, str):
        return ID_RENAMES.get(value, value)
    if isinstance(value, list):
        return [rename_ids(v) for v in value]
    if isinstance(value, dict):
        return {k: rename_ids(v) for k, v in value.items()}
    return value


def carry_properties(value, states: list[str], mineshaft: bool = False) -> dict:
    """Rewrite a structure's mod layout fields into the game's keys."""
    obj = dict(value)
    checks: dict[str, object] = {}
    for src, dst in START_RULES:
        if src in obj:
            checks[dst] = obj.pop(src)
    if obj.pop("cannot_spawn_in_liquid", False) is True:
        checks["liquid"] = "lowest"
    allowed = obj.get("y_allowance")
    if isinstance(allowed, dict):
        for src, dst in (("min_y_allowed", "min_y"), ("max_y_allowed", "max_y")):
            if src in allowed:
                checks[dst] = allowed[src]
    limited: dict[str, object] = {"library": "repurposed"}
    if mineshaft:
        limited["layout"] = "mineshaft"
        states.append("structure: generic_mineshaft -> horizon:piece_limited layout=mineshaft")
    if isinstance(allowed, dict):
        if "min_y_allowed" in allowed:
            limited["min_y"] = allowed["min_y_allowed"]
        if "max_y_allowed" in allowed:
            limited["max_y"] = allowed["max_y_allowed"]
    burying = obj.get("burying_type")
    if isinstance(burying, str):
        limited["burying"] = burying.lower()
    if obj.get("cannot_spawn_in_liquid") is True:
        limited["no_liquid"] = True
    pools = obj.get("pools_that_ignore_boundaries")
    if isinstance(pools, list):
        limited["ignore_bounds_pools"] = pools
    if obj.get("use_bounding_box_hack") is True:
        limited["use_expansion_hack"] = True
    search = obj.get("land_search_direction")
    if isinstance(search, str):
        limited["land_search"] = search.lower()
    if "ledge_offset_y" in obj:
        limited["ledge_offset_y"] = obj["ledge_offset_y"]
    # The jar's ruins_nether names the same ledge offset ledge_spot_offset;
    # the pin's data form is piece_limited.ledge_offset_y (piece_limited.rs).
    if "ledge_spot_offset" in obj:
        limited["ledge_offset_y"] = obj["ledge_spot_offset"]
    # pyramid_nether's search_for_highest_land has no pin handler
    # (horizon-port-pack worldgen.rs piece_limited :649-682); the flag is
    # dropped and land_search from land_search_direction governs, recorded
    # in notes.md (gate-pyramids2.log).
    if "search_for_highest_land" in obj:
        states.append("structure: search_for_highest_land dropped "
                      "(no pin handler; land_search governs)")
    for key in LAYOUT_RULES:
        obj.pop(key, None)
    if checks:
        obj["horizon:start_checks"] = checks
        states.append(f"structure: start rules -> horizon:start_checks {sorted(checks)}")
    obj["horizon:piece_limited"] = limited
    states.append("structure: layout rules -> horizon:piece_limited")
    if limited.get("use_expansion_hack"):
        obj["use_expansion_hack"] = True
    obj["type"] = "minecraft:jigsaw"
    states.append("structure type -> minecraft:jigsaw")
    return obj


def expand_tag(jar: Jar, path: str, seen: set[str] | None = None) -> list[str]:
    """The ids a `tags/worldgen/structure_set` tag names, nested tags expanded."""
    seen = seen or set()
    tag = f"{NS}:{path}"
    if tag in seen:
        return []
    seen.add(tag)
    name = f"data/{NS}/tags/worldgen/structure_set/{path}.json"
    if not jar.has(name):
        return []
    out: list[str] = []
    for value in jar.json(name).get("values", []):
        entry = value if isinstance(value, str) else value.get("id", "")
        if entry.startswith("#"):
            inner = entry[1:]
            if inner.startswith(f"{NS}:"):
                out.extend(expand_tag(jar, inner.split(":", 1)[1], seen))
            else:
                out.append(entry)
        elif entry:
            out.append(entry)
    return out


def rewrite_placement(jar: Jar, value: dict, states: list[str]) -> dict:
    placement = dict(value)
    kind = placement.get("type")
    if kind not in SPREADS:
        return placement
    distance = placement.pop("min_distance_from_world_origin", None)
    if distance is not None:
        placement["horizon:min_distance_from_world_origin"] = distance
        states.append("structure_set: min_distance_from_world_origin -> horizon: key")
    for key in ("super_exclusion_zone", "enhanced_exclusion_zone"):
        zone = placement.pop(key, None)
        if not isinstance(zone, dict):
            continue
        other = zone.get("other_set")
        if isinstance(other, str) and other.startswith("#"):
            sets = [s for s in expand_tag(jar, other[1:].split(":", 1)[1])]
        elif isinstance(other, str):
            sets = [other]
        else:
            sets = [s for s in zone.get("other_set", []) if isinstance(s, str)]
        placement["horizon:exclusion_zone"] = {
            "other_sets": sets,
            "chunk_count": zone.get("chunk_count", 0),
        }
        states.append(f"structure_set: {key} -> horizon:exclusion_zone ({len(sets)} sets)")
    placement["type"] = SPREADS[kind]
    states.append(f"structure_set placement -> {SPREADS[kind]}")
    return placement


# The pin's spawner form (horizon-port-pack processors.rs:553-575) copies
# these fields of the mod's spawner processor when they are integers.
SPAWNER_FIELDS = ("delay", "min_spawn_delay", "max_spawn_delay", "spawn_count",
                  "max_nearby_entities", "required_player_range", "spawn_range")


def _light_range(processor: dict, key: str):
    """One Repurposed light range as (present, (lo, hi)).

    Mirrors repurposed_light (processors.rs:580-590): absent is fine, a
    number is its own range, an object reads min/max_inclusive, anything
    else fails (the pin then leaves the processor out).
    """
    if key not in processor:
        return False, None
    value = processor[key]
    if type(value) is int:
        return True, (value, value)
    if isinstance(value, dict) and type(value.get("min_inclusive")) is int \
            and type(value.get("max_inclusive")) is int:
        return True, (value["min_inclusive"], value["max_inclusive"])
    raise ValueError(key)


def spawner_mobs_form(processor: dict, spawners: dict):
    """`spawner_randomizing_processor` -> `horizon:spawner_mobs`, or None.

    Exactly the pin's as_data arm (processors.rs:351-361): the mob list is
    the mod's rs_spawners list the processor names, written in.
    """
    loc = processor.get("rs_spawner_resourcelocation")
    if not isinstance(loc, str) or loc not in spawners:
        return None
    try:
        block_present, block = _light_range(processor, "valid_block_light_level")
        sky_present, sky = _light_range(processor, "valid_sky_light_level")
    except ValueError:
        return None
    out = {"processor_type": "horizon:spawner_mobs",
           "mobs": [{"entity": {"id": mob_id}, "weight": weight}
                    for mob_id, weight in spawners[loc]]}
    for key in SPAWNER_FIELDS:
        if type(processor.get(key)) is int:
            out[key] = processor[key]
    if block_present or sky_present:
        rules = {}
        if block_present:
            rules["block_light_limit"] = {"min_inclusive": block[0],
                                            "max_inclusive": block[1]}
        if sky_present:
            # The sky light's upper bound is max_exclusive, as the mod does.
            rules["sky_light_limit"] = {"min_inclusive": sky[0],
                                         "max_exclusive": sky[1]}
        out["custom_spawn_rules"] = rules
    if "spawner_replacement_block" in processor:
        out["replacement"] = rewrite_states(processor["spawner_replacement_block"])
    return out


def rewrite_processors(list_json: dict, report: Counter, dropped: Counter,
                       spawners: dict | None = None,
                       pin_forms: bool = False) -> dict:
    """Rewrite one processor list: states, Java types, then nested copies.

    `structure_void_processor` always rides `minecraft:block_ignore` over
    `structure_void` (the pin's mapping, processors.rs:332-334; the game
    skips listed blocks at processor.rs:753,1069). Every carried list that
    names it is a mineshaft list (69) plus temple_taiga, so this is the
    mineshaft widening recorded as a separate slice in notes.md.

    `pin_forms` additionally applies the pin's spawner form
    (spawner_randomizing_processor -> horizon:spawner_mobs with its
    rs_spawners list written in, processors.rs:351) to the temples and
    pyramids lists only (slices 9-10). The mineshaft lists keep their
    spawner drops: at this pin the form writes no `id` into the spawner
    block entity (processor.rs:656-676, save.rs:1179), so riding it would
    trade the templates' working spawner BEs for empty ones (notes gap 8).
    """
    processors = []
    for processor in list_json.get("processors", []):
        kind = processor.get("processor_type", "")
        if pin_forms and kind == f"{NS}:spawner_randomizing_processor":
            form = spawner_mobs_form(processor, spawners or {})
            if form is None:
                dropped[kind] += 1
                continue
            report[kind] += 1
            processors.append(form)
        elif kind == f"{NS}:structure_void_processor":
            report[kind] += 1
            processors.append({"processor_type": "minecraft:block_ignore",
                               "blocks": ["minecraft:structure_void"]})
        elif kind in PROCESSORS:
            target = PROCESSORS[kind]
            report[kind] += 1
            out = rewrite_states(processor)
            out["processor_type"] = target
            nested = out.pop("pillar_processor_list", None)
            if isinstance(nested, str) and nested != "minecraft:empty":
                # The list it names is carried next to it; write it in place.
                out["pillar_processor_list"] = {"__nested__": nested}
            processors.append(out)
        elif kind.startswith(f"{NS}:"):
            dropped[kind] += 1
            continue
        else:
            processors.append(rewrite_states(processor))
    return {"processors": processors}


def main() -> int:
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    campaign = os.path.dirname(os.path.dirname(root))
    ap = argparse.ArgumentParser()
    ap.add_argument("--jar", default=os.path.join(campaign, DEFAULT_JAR))
    ap.add_argument("--out", default=os.path.join(root, "content"))
    ap.add_argument("--check", action="store_true",
                    help="carry into a temp dir and fail if it differs from --out")
    args = ap.parse_args()
    out_dir = args.out
    if args.check:
        import tempfile
        tmp = tempfile.mkdtemp(prefix="rs-carry-check.")
        out_dir = tmp
    jar = Jar(args.jar)
    wg = worldgen(jar)
    states: list[str] = []
    report: Counter = Counter()
    dropped: Counter = Counter()

    # 1. the carried structures and their structure sets
    def family(sid: str) -> str:
        short = sid.split(":", 1)[1]
        if short.startswith("ruins_land_"):
            return "ruins_land"
        if short == "ruined_portal_end":
            return "ruined_portal_end"
        if short == "ruins_nether":
            return "ruins_nether"
        if short in ("igloo_mushroom", "igloo_stone"):
            # Gate-green variants: minecraft:rule processor lists only
            # (gate-igloos.log). grassy/mangrove name
            # force_place_mushroom_blocks_processor, which has no pin
            # data form, so they stay blocked and are not carried.
            return "igloo"
        if short in ("igloo_grassy", "igloo_mangrove"):
            return ""
        if short in ("pyramid_giant_tree_taiga", "pyramid_icy", "pyramid_snowy",
                     "pyramid_badlands", "pyramid_end", "pyramid_nether"):
            # Slice-6 gate-green variants (gate-nextfamily.log):
            # minecraft:rule / pillar_processor closures only. Slice-10
            # re-gate (gate-pyramids2.log): badlands/end/nether close over
            # rule/pillar plus spawner_randomizing_processor, which rides
            # horizon:spawner_mobs with its rs_spawners list written in
            # (the spawner BE itself is lost at placement by the pin bug
            # in notes.md gap 8); pyramid_nether's
            # search_for_highest_land flag is dropped (no pin handler).
            # The other five pyramid variants stay blocked by their Java
            # processors (noise_replace, tick_blocks, air, random_replace,
            # force_place_mushroom).
            return "pyramid"
        if short.startswith("pyramid_"):
            return ""
        if short == "shipwreck_end":
            # Gate-green (gate-shipwreckend.log): generic_jigsaw_structure
            # (shipwrecks/end.json:2 in the jar's structure file; the def
            # itself is worldgen/structure/shipwreck_end.json:2), 1 pool,
            # 18 weight-1 templates, processors all minecraft:empty.
            # The other three shipwrecks are shipwreck_nether_structure
            # (Java type) and stay blocked.
            return "shipwreck"
        if short.startswith("shipwreck_"):
            return ""
        if short in ("village_badlands", "village_bamboo", "village_birch",
                     "village_cherry", "village_crimson", "village_dark_forest",
                     "village_giant_taiga", "village_jungle", "village_mountains",
                     "village_oak", "village_warped"):
            # Gate-census decodable (gate-villages.log): processor closure is
            # minecraft:rule / minecraft:block_ignore (:753) plus the mapped
            # pillar/bottom_pillar/waterlogging forms; minecraft:village/*
            # pools (common animals/cats/golem, plains trees) and their
            # templates/features are vanilla-bundle external (26.3), never
            # carried into this namespace. The other three villages stay
            # blocked: mushroom (force_place_mushroom_blocks_processor,
            # villages/mushroom/general_randomizer.json:143), ocean
            # (noise_replace_with_properties_processor, :4 in crop_randomizer),
            # swamp (structure_void_processor, villages/swamp/zombify.json:415).
            return "village"
        if short.startswith("village_"):
            return ""
        if short in ("temple_nether_basalt", "temple_nether_crimson",
                     "temple_nether_soul", "temple_nether_warped",
                     "temple_nether_wasteland", "temple_taiga"):
            # Gate-census decodable (gate-temples.log): the five nether
            # temples close over minecraft:rule plus
            # spawner_randomizing_processor, which rides the pin's
            # horizon:spawner_mobs form with the rs_spawners list written
            # in (pin horizon-port-pack processors.rs:351-361); temple_taiga
            # closes over structure_void_processor only, which rides
            # minecraft:block_ignore (processors.rs:332-334). temple_ocean
            # stays blocked(structure_surface_processor) (ocean_randomizer
            # :4; also noise_replace_with_properties_processor :146).
            return "temple"
        if short.startswith("temple_"):
            return ""
        if short.startswith("mineshaft_"):
            # `mineshaft_end` is a Java structure type (`min_island_thickness_allowed`
            # and End-specific placement); the other 15 are carryable.
            return "mineshaft" if jar.json(wg["structure"][sid]).get("type") != f"{NS}:mineshaft_end" else ""
        return short.split("_")[0]

    carried_structures = {
        sid: name for sid, name in wg["structure"].items()
        if family(sid) in {"outpost", "witch", "mineshaft", "ruins_land",
                            "ruined_portal_end", "ruins_nether", "igloo", "pyramid",
                            "shipwreck", "village", "temple"}
    }
    if not carried_structures:
        print("no carried structure found", file=sys.stderr)
        return 1
    carried_sets = {
        sid: name for sid, name in wg["structure_set"].items()
        if any(f'"{structure}"' in jar.files[name].decode("utf-8")
               for structure in carried_structures)
    }

    # 2. the closure: pools, templates, processors, loot, features
    pools: dict[str, str] = {}
    templates: set[str] = set()
    processors: set[str] = set()
    features: set[str] = set()
    missing: set[str] = set()
    queue: list[str] = []
    for sid, name in carried_structures.items():
        queue.append(jar.json(name)["start_pool"])
    while queue:
        pid = queue.pop()
        if pid in pools or pid == "minecraft:empty":
            continue
        if pid.startswith("minecraft:"):
            # Vanilla-bundle pool (villages: minecraft:village/common/*,
            # minecraft:village/plains/trees): provided by 26.3, and its
            # templates' jigsaws target only minecraft:empty
            # (gate-villages.log), so nothing RS is reachable through it.
            continue
        name = wg["template_pool"].get(pid)
        if name is None:
            missing.add(pid)
            continue
        pools[pid] = name
        pool = jar.json(name)
        for element in pool.get("elements", []):
            element = element.get("element") or {}
            used = element.get("processors")
            for ref in ([used] if isinstance(used, str) else (used or [])):
                if isinstance(ref, str):
                    processors.add(ref)
            location = element.get("location")
            kind = element.get("element_type", "")
            if kind.endswith("list_pool_element"):
                queue.extend(location if isinstance(location, list) else [location])
            elif kind.endswith("single_pool_element") or kind.endswith(
                    "legacy_single_pool_element"):
                templates.add(location)
            elif kind.endswith("feature_pool_element"):
                features.add(element.get("feature"))
        fallback = pool.get("fallback")
        if isinstance(fallback, str) and fallback != "minecraft:empty":
            queue.append(fallback)
    # Templates name further pools through their jigsaw blocks.
    seen_templates: set[str] = set()
    pending = list(templates)
    while pending:
        tid = pending.pop()
        if tid in seen_templates:
            continue
        if not tid.startswith(f"{NS}:"):
            # Vanilla-bundle template (minecraft:village/common/* animal
            # pens): provided by 26.3, its jigsaws target minecraft:empty.
            continue
        seen_templates.add(tid)
        raw = jar.files.get(f"data/{NS}/structure/{tid.split(':', 1)[1]}.nbt")
        if raw is None:
            missing.add(tid)
            continue
        queue.extend(jigsaw_pools(read_nbt(raw)))
        while queue:
            pid = queue.pop()
            if pid in pools or pid == "minecraft:empty":
                continue
            if pid.startswith("minecraft:"):
                # Vanilla-bundle pool, as in the first walk above.
                continue
            name = wg["template_pool"].get(pid)
            if name is None:
                missing.add(pid)
                continue
            pools[pid] = name
            pool = jar.json(name)
            for element in pool.get("elements", []):
                element = element.get("element") or {}
                used = element.get("processors")
                for ref in ([used] if isinstance(used, str) else (used or [])):
                    if isinstance(ref, str):
                        processors.add(ref)
                location = element.get("location")
                kind = element.get("element_type", "")
                if kind.endswith("list_pool_element"):
                    queue.extend(location if isinstance(location, list) else [location])
                elif kind.endswith("single_pool_element") or kind.endswith(
                        "legacy_single_pool_element"):
                    if location not in seen_templates:
                        pending.append(location)
                elif kind.endswith("feature_pool_element"):
                    features.add(element.get("feature"))
            fallback = pool.get("fallback")
            if isinstance(fallback, str) and fallback != "minecraft:empty":
                queue.append(fallback)
    templates = seen_templates

    # The mod's own processor lists, and the ones they name.
    needed = {p for p in processors if p in wg["processor_list"]}
    resolved: dict[str, str] = {}
    while needed:
        pid = needed.pop()
        if pid in resolved or pid not in wg["processor_list"]:
            continue
        resolved[pid] = wg["processor_list"][pid]
        for processor in jar.json(resolved[pid]).get("processors", []):
            nested = processor.get("pillar_processor_list")
            if isinstance(nested, str) and nested in wg["processor_list"]:
                needed.add(nested)

    if missing:
        print("carry would leave dangling references: " + ", ".join(sorted(missing)),
              file=sys.stderr)
        return 1

    # 3. write the content
    if not args.check:
        shutil.rmtree(os.path.join(out_dir, "data"), ignore_errors=True)
    os.makedirs(out_dir, exist_ok=True)

    def write(rel: str, data: bytes) -> None:
        path = os.path.join(out_dir, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as f:
            f.write(data)

    def write_json(rel: str, value) -> None:
        write(rel, (json.dumps(rename_ids(value), indent=2, ensure_ascii=False) + "\n").encode())

    n_structures = n_sets = n_pools = n_processors = n_templates = 0
    n_loot = n_tags = n_features = 0
    for sid, name in sorted(carried_structures.items()):
        value = jar.json(name)
        kind = value.get("type")
        if kind not in JIGSAWS:
            print(f"{sid}: unsupported structure type {kind}", file=sys.stderr)
            return 1
        write_json(f"data/{NS}/worldgen/structure/{sid.split(':', 1)[1]}.json",
                   carry_properties(value, states, mineshaft=(kind == MINESHAFT)))
        n_structures += 1
    for sid, name in sorted(carried_sets.items()):
        value = jar.json(name)
        # A set naming only-carried structures is unchanged; the igloos
        # set also names the two blocked variants, which are pruned so
        # the carried set never references an uncarried structure.
        kept = [e for e in value.get("structures", [])
                if e.get("structure") in carried_structures]
        if len(kept) != len(value.get("structures", [])):
            states.append(f"structure_set {sid}: pruned uncarried structures "
                          f"({len(value.get('structures', [])) - len(kept)} entries)")
            value["structures"] = kept
        value["placement"] = rewrite_placement(jar, value["placement"], states)
        write_json(f"data/{NS}/worldgen/structure_set/{sid.split(':', 1)[1]}.json", value)
        n_sets += 1
    for pid, name in sorted(pools.items()):
        write_json(f"data/{NS}/worldgen/template_pool/{pid.split(':', 1)[1]}.json",
                   jar.json(name))
        n_pools += 1
    # The mod's rs_spawners lists by id, as the pin reads them
    # (processors.rs:82-90): each entry's name and weight, weight-0 removed.
    spawners: dict[str, list] = {}
    for name in sorted(jar.files):
        if name.startswith(f"data/{NS}/rs_spawners/") and name.endswith(".json"):
            path = name[len(f"data/{NS}/rs_spawners/"):-len(".json")]
            kept = []
            for mob in jar.json(name).get("mobs", []):
                weight = mob.get("weight")
                if isinstance(mob.get("name"), str) \
                        and isinstance(weight, (int, float)) \
                        and not isinstance(weight, bool) and weight != 0:
                    kept.append((mob["name"], float(weight)))
            spawners[f"{NS}:{path}"] = kept
    rewritten: dict[str, dict] = {}
    for pid, name in sorted(resolved.items()):
        before = Counter(dropped)
        rewritten[pid] = rewrite_processors(
            jar.json(name), report, dropped, spawners,
            pin_forms=pid.startswith((f"{NS}:temples/", f"{NS}:pyramids/")))
        delta = dropped - before
        if delta:
            print(f"{pid}: dropped processors {dict(delta)}", file=sys.stderr)
    # A pillar's nested list is written into the pillar, as the game's
    # `horizon:pillar` reads an inline list.
    def inline(value, depth: int = 0):
        """Write a pillar's nested list in place; one level in, drop it."""
        if isinstance(value, list):
            return [inline(v, depth) for v in value]
        if not isinstance(value, dict):
            return value
        nested = value.get("__nested__")
        if isinstance(nested, str):
            if depth > 0:
                return None
            if nested not in rewritten:
                print(f"nested processor list not carried: {nested}", file=sys.stderr)
                raise SystemExit(1)
            return {
                "processors": [
                    inline(p, depth + 1) for p in rewritten[nested]["processors"]
                ]
            }
        out = {}
        for key, val in value.items():
            inner = inline(val, depth)
            if inner is not None:
                out[key] = inner
        return out

    for pid, value in sorted(rewritten.items()):
        write_json(f"data/{NS}/worldgen/processor_list/{pid.split(':', 1)[1]}.json",
                   inline(value))
        n_processors += 1
    for tid in sorted(templates):
        write(f"data/{NS}/structure/{tid.split(':', 1)[1]}.nbt",
              rewrite_template(jar.files[f"data/{NS}/structure/{tid.split(':', 1)[1]}.nbt"]))
        n_templates += 1
    # The placed feature the End outpost's chorus pool names.
    for fid in sorted(f for f in features if f):
        if fid.startswith("minecraft:"):
            # Vanilla-bundle placed feature (26.3 checked in gate-villages.log).
            continue
        name = wg["placed_feature"].get(fid)
        if name is None:
            print(f"missing placed feature {fid}", file=sys.stderr)
            return 1
        write_json(f"data/{NS}/worldgen/placed_feature/{fid.split(':', 1)[1]}.json",
                   jar.json(name))
        n_features += 1
    # Biome tags of the carried structures, and the tags those name.
    pending_tags: list[str] = []
    for sid in carried_structures:
        tag = jar.json(carried_structures[sid]).get("biomes", "")
        if not tag.startswith("#"):
            continue
        path = tag[1:].split(":", 1)[1]
        if f"data/{NS}/tags/worldgen/biome/{path}.json" not in jar.files:
            print(f"{sid}: missing biome tag {tag}", file=sys.stderr)
            return 1
        pending_tags.append(path)
    written_tags: set[str] = set()
    while pending_tags:
        path = pending_tags.pop()
        if path in written_tags:
            continue
        written_tags.add(path)
        name = f"data/{NS}/tags/worldgen/biome/{path}.json"
        if name not in jar.files:
            continue
        write(f"data/{NS}/tags/worldgen/biome/{path}.json", jar.files[name])
        n_tags += 1
        tag = jar.json(name)
        for value in tag.get("values", []):
            entry = value if isinstance(value, str) else value.get("id", "")
            if isinstance(entry, str) and entry.startswith(f"#{NS}:"):
                pending_tags.append(entry[1:].split(":", 1)[1])
        # `remove` subtracts another tag; in this mod it always names
        # `collections/oceans`, which no carried collection contains, so the
        # game ignoring the key changes nothing (`notes.md` records it).
        for key in ("remove", "fabric:remove", "neoforge:remove"):
            for entry in tag.get(key, []) or []:
                if isinstance(entry, str) and entry.startswith(f"#{NS}:"):
                    pending_tags.append(entry[1:].split(":", 1)[1])
    for name in sorted(jar.files):
        if not name.startswith(f"data/{NS}/tags/worldgen/structure_set/"):
            continue
        carried = os.path.basename(name)[:-5]
        tag = f"#{NS}:{carried}"
        referenced = any(
            tag in jar.files[carried_sets[s]].decode("utf-8") for s in carried_sets
        )
        if referenced:
            write(f"data/{NS}/tags/worldgen/structure_set/{carried}.json", jar.files[name])
            n_tags += 1
    # Loot tables the carried templates name, and the ones those name.
    loot: set[str] = set()
    # Loot tables a capped processor's append_loot delegate names (the ruins'
    # archaeology tables): without them the suspicious blocks brush empty.
    def processor_loot(value) -> None:
        if isinstance(value, dict):
            table = value.get("loot_table")
            if isinstance(table, str):
                loot.add(table)
            for inner in value.values():
                processor_loot(inner)
        elif isinstance(value, list):
            for inner in value:
                processor_loot(inner)

    for pid in sorted(resolved):
        processor_loot(jar.json(resolved[pid]))
    for tid in sorted(templates):
        tag = read_nbt(jar.files[f"data/{NS}/structure/{tid.split(':', 1)[1]}.nbt"])
        for block in tag.get("blocks", []):
            nbt = block.get("nbt")
            if isinstance(nbt, dict):
                table = nbt.get("LootTable")
                if isinstance(table, str):
                    loot.add(table)
    pending_loot = list(loot)
    while pending_loot:
        lid = pending_loot.pop()
        name = f"data/{lid.split(':', 1)[0]}/loot_table/{lid.split(':', 1)[1]}.json"
        if not jar.has(name):
            # The End outpost's shulker box names a map table the mod builds in
            # code; recorded as a gap, not carried.
            print(f"loot table not in the jar: {lid}", file=sys.stderr)
            continue
        write(f"data/{lid.split(':', 1)[0]}/loot_table/{lid.split(':', 1)[1]}.json",
              jar.files[name])
        n_loot += 1
        for ref in json.loads(jar.files[name]).get("pools", []):
            for entry in ref.get("entries", []):
                if entry.get("type") == "minecraft:loot_table":
                    inner = entry.get("value")
                    if isinstance(inner, str) and inner not in loot:
                        loot.add(inner)
                        pending_loot.append(inner)

    report_lines = sorted(set(states))
    # The licence texts travel inside the package (the format packs `data/`
    # only, so they sit under the mod's namespace) and at the port root.
    for src, dst in (("LICENSE", "license.txt"),
                     ("LICENSE-NOTICE.md", "license-notice.md")):
        path = os.path.join(root, src)
        if not os.path.exists(path):
            print(f"missing {src}", file=sys.stderr)
            return 1
        with open(path, "rb") as f:
            write(f"data/{NS}/{dst}", f.read())
    n_mineshafts = sum(
        family(sid) == "mineshaft" for sid in carried_structures
    )
    n_ruins = sum(
        family(sid) in {"ruins_land", "ruined_portal_end"}
        for sid in carried_structures
    )
    n_nether = sum(
        family(sid) == "ruins_nether" for sid in carried_structures
    )
    n_igloos = sum(
        family(sid) == "igloo" for sid in carried_structures
    )
    n_pyramids = sum(
        family(sid) == "pyramid" for sid in carried_structures
    )
    n_shipwrecks = sum(
        family(sid) == "shipwreck" for sid in carried_structures
    )
    n_villages = sum(
        family(sid) == "village" for sid in carried_structures
    )
    n_temples = sum(
        family(sid) == "temple" for sid in carried_structures
    )
    print(f"structures {n_structures} (of which mineshafts {n_mineshafts}, "
          f"ruins/portal {n_ruins}, ruins_nether {n_nether}, igloos {n_igloos}, "
          f"pyramids {n_pyramids}, shipwrecks {n_shipwrecks}, villages {n_villages}, "
          f"temples {n_temples})  "
          f"sets {n_sets}  pools {n_pools}  "
          f"processor lists {n_processors}  templates {n_templates}  "
          f"placed features {n_features}  loot tables {n_loot}  tags {n_tags}")
    for line in report_lines:
        print("  " + line)

    if args.check:
        diff = []
        for base, _, files in os.walk(out_dir):
            for f in files:
                rel = os.path.relpath(os.path.join(base, f), out_dir)
                with open(os.path.join(base, f), "rb") as fh:
                    mine = fh.read()
                other = os.path.join(args.out, rel)
                if not os.path.exists(other):
                    diff.append(rel)
                    continue
                with open(other, "rb") as fh:
                    if fh.read() != mine:
                        diff.append(rel)
        shutil.rmtree(out_dir, ignore_errors=True)
        if diff:
            print("carry --check: differs: " + ", ".join(sorted(diff)), file=sys.stderr)
            return 1
        print("carry --check: content/ matches the jar")
    return 0


if __name__ == "__main__":
    sys.exit(main())
