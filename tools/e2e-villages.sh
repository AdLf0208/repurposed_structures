#!/usr/bin/env bash
# In-game check for the Repurposed Structures villages slice (0.1.7):
# the 11 gate-decodable villages place in a real world and read back as
# their signature block, counted as a delta around the player at a fresh
# site so natural terrain cannot fake it.
#
# Thresholds are the template census from gate-villages.log: for each
# village the signature block is present in every start-pool (town_centers)
# template and is never an input of a rule (nor block_ignore-listed) in any
# processor applied to a start element, so the placed start piece alone
# contributes at least the minimum count over the start elements.
#   village_badlands     bell >= 2 (census min over center_1 and its zombie
#                        copy; orange_terracotta's census min is 62 but the
#                        block is terrain-ubiquitous in the badlands biome,
#                        so its delta cannot prove placement)
#   village_bamboo       bell >= 1
#   village_birch        bell >= 1
#   village_cherry       bell >= 1 over the two weight-50 start elements;
#                        the weight-1 zombie meeting_point_2 template holds
#                        no bell (gate log), and the proven chunk below
#                        deterministically picks a bell template in each
#                        fresh same-seed world
#   village_crimson      bell >= 1 (placed in the Nether: its biome_radius
#                        check only passes in crimson_forest)
#   village_dark_forest  bell >= 1
#   village_giant_taiga  bell >= 1
#   village_jungle       bell >= 1
#   village_mountains    bell >= 1, counted from y=200 (jagged_peaks
#                        surface is ~200-250; counted at y=200 radius 96)
#   village_oak          bell >= 1
#   village_warped       bell >= 1 (placed in the Nether: warped_forest)
# Sites are chunks that pass each structure's horizon:start_checks
# (biome_radius 1 and, for nine of them, terrain_range 22) in the
# seed-20261214 world, found by located-biome search probes
# (diag-villages5/6/7/10 logs); generation is chunk-seeded, so the same
# chunk reproduces the same layout in every fresh same-seed world.
# /place at an arbitrary chunk is refused by those checks with
# "Failed to place structure" (diag-villages3/4 logs: stripping the
# checks in a scratch copy places, the shipped checks do not at
# arbitrary sites). The other three villages are blocked by Java
# processors with no pin data form (village_mushroom
# force_place_mushroom_blocks_processor, village_ocean
# noise_replace_with_properties_processor, village_swamp
# structure_void_processor) and must be refused as not carried.
#
# Bounded prior legs in the same run: shipwreck_end (purpur_block >= 129),
# pyramid_snowy (snow_block >= 2606) and igloo_mushroom
# (red_mushroom_block >= 49) still place from 0.1.7.
#
# NO_CONTENT=1 launches without --dev-mod and runs the SAME assertion:
# the /place must refuse the id, ending FAIL + EXIT:1 (unmodded
# control). The default run also probes an unknown id in-game and
# requires the exact refusal: There is no structure with type "...".
#
# SELFTEST=1 additionally expects minecraft:purpur_block at the badlands
# site; no village template holds purpur_block, so the assertion MUST
# fail, ending FAIL + EXIT:1.
set -euo pipefail
trap 'echo "FAIL: line $LINENO: $BASH_COMMAND" >&2' ERR

CLONE=/home/adlf/Desktop/all_the_mods_10_rust_rewrite
PORT=$CLONE/ports/repurposed_structures
CTL=${CTL:-$PORT/target/horizon-cargo/fast/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/repurposed_structures-villages.sock}
SELFTEST=${SELFTEST:-0}
NO_CONTENT=${NO_CONTENT:-0}
EVIDENCE=${EVIDENCE:-$CLONE/ports/_shared/evidence/repurposed_structures}

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/content/horizon-mod.toml" ] || { echo "missing content mod: $PORT/content" >&2; exit 1; }

mkdir -p /tmp/opencode
SCRATCH=$(mktemp -d "${E2E_TMP:-/tmp/opencode}/rs-villages-e2e.XXXXXX")
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")" "$EVIDENCE"
rm -f "$SOCK"
cd "$SCRATCH"

ctl() { "$CTL" --socket "$SOCK" "$@"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
say() { echo "== $* =="; }
count() {
    local out
    out=$(ctl find-block "$1" "$2") || {
        echo "FAIL: find-block $1 $2 failed: $out" >&2
        return 1
    }
    jq -r '.count // 0' <<<"$out"
}
refuse_exact() {
    local id=$1 reply chat_text
    reply=$(ctl command "place structure $id 0 80 0" 2>&1 || true)
    echo "place $id reply: $reply"
    chat_text=$(jq -r '.chat[0] // ""' <<<"$reply" 2>/dev/null || true)
    echo "place $id chat: $chat_text"
    [ "$chat_text" = "There is no structure with type \"$id\"" ] \
        || fail "structure id $id was not refused with the exact text: $chat_text"
    echo "$id refused with exact text as required"
}

cleanup() {
    status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    cp -f "$SCRATCH/game/logs/latest.log" "$EVIDENCE/villages-game-latest.log" 2>/dev/null || true
    rm -rf "$SCRATCH" || true
    echo "EXIT:$status"
}
trap cleanup EXIT

say "launch (offscreen, creative, Overworld)"
launch_args=(--game "$GAME" --world RepurposedVillagesE2E --seed 20261214 --creative
             --offscreen --wait --game-dir "$SCRATCH/game" --resources "$RES")
if [ "$NO_CONTENT" = 1 ]; then
    echo "launching WITHOUT the content mod (the unmodded control)"
else
    launch_args+=(--dev-mod "$PORT/content")
fi
"$CTL" --socket "$SOCK" launch "${launch_args[@]}" >/dev/null
ctl wait-ready 180 >/dev/null

if [ "$NO_CONTENT" != 1 ]; then
    # Count-agnostic: --dev-mod content also picks up the built
    # .hmod under content/target/, so the pin binary may report
    # "content from 2 mod(s)" (igloos slice lesson). >=1 still
    # fails the unmodded launch. Retry briefly, then show the log
    # tail so a real load failure is diagnosable from the log alone.
    loaded=0
    for _ in $(seq 1 30); do
        if grep -Eq "content from [1-9][0-9]* mod\(s\)" "$SCRATCH/game/logs/latest.log" 2>/dev/null; then
            loaded=1; break
        fi
        sleep 2
    done
    if [ "$loaded" != 1 ]; then
        echo "--- latest.log tail (content-load check failed) ---" >&2
        tail -30 "$SCRATCH/game/logs/latest.log" >&2 2>/dev/null || true
        fail "the content mod did not load (no 'content from >=1 mod(s)' in the log)"
    fi

    say "unknown-id control: an uncarried village id must be refused with the exact text"
    refuse_exact repurposed_structures:village_nope

    say "blocked variants: the three Java-processor villages must be refused"
    refuse_exact repurposed_structures:village_mushroom
    refuse_exact repurposed_structures:village_ocean
    refuse_exact repurposed_structures:village_swamp
fi

# place_at STRUCT SIG THR X Z LABEL COUNTY RADIUS DIM [WAITTP]
# X/Z is the proven start-check-passing chunk corner for this seed;
# attempts 1-2 retry 512 east as chunk-load fallbacks. Sets PLACE_DELTA.
place_at() {
    local struct=$1 sig=$2 thr=$3 bx=$4 bz=$5 label=$6 county=$7 radius=$8 dim=$9 waittp=${10:-100}
    local attempt x z reply before after delta tries generated
    PLACE_DELTA=0; PLACE_X=$bx; PLACE_Z=$bz
    for attempt in 0 1 2; do
        x=$((bx + attempt * 512)); z=$bz
        if [ "$dim" = "the_nether" ]; then
            ctl command "execute in minecraft:the_nether run tp @s $x $county $z" >/dev/null
        else
            ctl tp "$x.5" "$county" "$z.5" >/dev/null
        fi
        ctl wait "$waittp" >/dev/null
        before=$(count "$sig" "$radius")
        echo "$label attempt $attempt at $x,$z (${dim}, count y=$county r=$radius): $sig before=$before"
        generated=0; tries=0
        while :; do
            reply=$(ctl command "place structure $struct $x 80 $z" 2>&1)
            echo "place structure $struct $x 80 $z: $reply"
            case "$reply" in
                *"no structure with type"*|*"There is no structure"*)
                    echo "$label is not carried: $reply"
                    return 2 ;;
                *"Generated structure"*) generated=1; break ;;
                *"not loaded"*)
                    tries=$((tries + 1))
                    if [ "$tries" -gt 3 ]; then
                        echo "$label: chunk still not loaded after 3 waits: $reply"
                        break
                    fi
                    ctl wait 100 >/dev/null
                    continue ;;
                *) break ;;
            esac
        done
        [ "$generated" = 1 ] || continue
        ctl wait "$waittp" >/dev/null
        after=$(count "$sig" "$radius")
        delta=$((after - before))
        if [ "$delta" -le 0 ]; then
            ctl wait "$waittp" >/dev/null
            after=$(count "$sig" "$radius")
            delta=$((after - before))
        fi
        echo "$label at $x,$z: added $delta $sig (threshold $thr)"
        PLACE_DELTA=$delta; PLACE_X=$x; PLACE_Z=$z
        if [ "$delta" -ge "$thr" ]; then
            return 0
        fi
    done
    echo "$label added fewer than $thr $sig at every tried site (last delta $PLACE_DELTA)"
    return 1
}

must_place() {
    local label=$6 rc=0
    place_at "$@" || rc=$?
    if [ "$rc" = 2 ]; then
        fail "$label is not carried (see above)"
    fi
    [ "$rc" = 0 ] || fail "$label did not reach its signature threshold (see above)"
    echo "$label OK: added $PLACE_DELTA at $PLACE_X,$PLACE_Z"
}

say "place the 9 overworld decodable villages at proven sites, census thresholds from gate-villages.log"
must_place repurposed_structures:village_oak minecraft:bell 1 485 64 village_oak 110 48 overworld
must_place repurposed_structures:village_badlands minecraft:bell 2 1988 -1248 village_badlands 110 48 overworld
badlands_x=1988; badlands_z=-1248
must_place repurposed_structures:village_birch minecraft:bell 1 896 -544 village_birch 110 48 overworld
must_place repurposed_structures:village_cherry minecraft:bell 1 1476 1182 village_cherry 110 48 overworld
must_place repurposed_structures:village_dark_forest minecraft:bell 1 -2844 -1473 village_dark_forest 110 48 overworld
must_place repurposed_structures:village_giant_taiga minecraft:bell 1 -188 766 village_giant_taiga 110 48 overworld
must_place repurposed_structures:village_jungle minecraft:bell 1 3168 309 village_jungle 110 48 overworld
must_place repurposed_structures:village_bamboo minecraft:bell 1 -3585 -1760 village_bamboo 110 48 overworld
must_place repurposed_structures:village_mountains minecraft:bell 1 -548 -2331 village_mountains 200 96 overworld 20

say "bounded prior leg: slice-7 shipwreck_end still places (purpur_block >= 129)"
must_place repurposed_structures:shipwreck_end minecraft:purpur_block 129 2048 2048 prior-shipwreck_end 110 48 overworld
say "bounded prior leg: slice-6 pyramid_snowy still places (snow_block >= 2606)"
must_place repurposed_structures:pyramid_snowy minecraft:snow_block 2606 6144 2048 prior-pyramid_snowy 110 48 overworld
say "bounded prior leg: slice-5 igloo_mushroom still places (red_mushroom_block >= 49)"
must_place repurposed_structures:igloo_mushroom minecraft:red_mushroom_block 49 8192 2048 prior-igloo_mushroom 110 48 overworld

say "place the 2 nether decodable villages in the Nether at proven sites"
must_place repurposed_structures:village_crimson minecraft:bell 1 992 1416 village_crimson 110 48 the_nether 60
must_place repurposed_structures:village_warped minecraft:bell 1 1024 1216 village_warped 110 48 the_nether 60

if [ "$SELFTEST" = 1 ]; then
    say "SELFTEST: the badlands site must not contain purpur_block, so this assertion fails as designed"
    ctl command "execute in minecraft:overworld run tp @s $badlands_x 110 $badlands_z" >/dev/null
    ctl wait 40 >/dev/null
    purpur=$(count minecraft:purpur_block 48)
    [ "$purpur" -ge 1 ] || fail "selftest: the village_badlands has no purpur_block, so this assertion fails as designed"
fi

echo "PASS: all 11 villages placed at proven sites (badlands >=2 bell, the other ten >=1 bell); unknown and blocked-variant ids refused with exact text; bounded shipwreck_end, pyramid_snowy and igloo_mushroom prior legs green"
