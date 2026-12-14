#!/usr/bin/env bash
# In-game check for the Repurposed Structures temples slice (0.1.8):
# the 6 gate-decodable temples place in a real world and read back as
# their signature block, counted as a delta around the player at a fresh
# site so natural terrain cannot fake it.
#
# Thresholds are the template census from gate-temples.log: each temple's
# start pool holds exactly one weight-1 element, and the signature block
# is in that template and is never an input of a rule in the template's
# processor list (nor the spawner/structure-void cell), so the placed
# start piece alone contributes at least the threshold:
#   temple_nether_basalt     blackstone_stairs      >= 39 (lava 62 is
#                            terrain-ubiquitous in basalt_deltas)
#   temple_nether_crimson    stripped_crimson_stem  >= 48
#   temple_nether_soul       gray_terracotta        >= 25
#   temple_nether_warped     stripped_warped_stem   >= 46
#   temple_nether_wasteland  nether_brick_stairs    >= 24
#   temple_taiga             spruce_wood            >= 971
# Sites are chunks in each variant's own biome in the seed-20261214
# world, found by located-biome search probes (diag-temples.log,
# diag-temples2.log); generation is chunk-seeded, so the same chunk
# reproduces the same layout in every fresh same-seed world. The five
# nether temples' spawner_randomizing_processor rides the pin's
# horizon:spawner_mobs form with its rs_spawners list written in
# (gate-temples.log); temple_taiga's structure_void_processor rides
# minecraft:block_ignore. temple_ocean stays
# blocked(structure_surface_processor) and must be refused as not
# carried, as must the three blocked villages.
#
# Bounded prior legs in the same run: village_oak (bell >= 1),
# shipwreck_end (purpur_block >= 129) and pyramid_snowy
# (snow_block >= 2606) still place from 0.1.8.
#
# Spawner readback (diagnostic dump, not an assertion): after the basalt
# placement the nearest spawner block's data is dumped. At this pin it
# reads "not a block entity" - the pin's SpawnerMobs::nbt writes no
# block-entity id and the placement decode requires one
# (diag-temples5.log: fortress spawners read back full data, the temple
# spawner does not). Recorded as a pin gap in notes.md; the signature
# deltas above are the fail-capable assertions for this slice.
#
# NO_CONTENT=1 launches without --dev-mod and runs the SAME assertion:
# the /place must refuse the id, ending FAIL + EXIT:1 (unmodded
# control). The default run also probes unknown and blocked ids in-game
# and requires the exact refusal: There is no structure with type "...".
#
# SELFTEST=1 additionally expects minecraft:purpur_block at the taiga
# site; no temple template holds purpur_block, so the assertion MUST
# fail, ending FAIL + EXIT:1.
set -euo pipefail
trap 'echo "FAIL: line $LINENO: $BASH_COMMAND" >&2' ERR

CLONE=/home/adlf/Desktop/all_the_mods_10_rust_rewrite
PORT=$CLONE/ports/repurposed_structures
CTL=${CTL:-$PORT/target/horizon-cargo/fast/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/repurposed_structures-temples.sock}
SELFTEST=${SELFTEST:-0}
NO_CONTENT=${NO_CONTENT:-0}
EVIDENCE=${EVIDENCE:-$CLONE/ports/_shared/evidence/repurposed_structures}

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/content/horizon-mod.toml" ] || { echo "missing content mod: $PORT/content" >&2; exit 1; }

mkdir -p /tmp/opencode
SCRATCH=$(mktemp -d "${E2E_TMP:-/tmp/opencode}/rs-temples-e2e.XXXXXX")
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
    cp -f "$SCRATCH/game/logs/latest.log" "$EVIDENCE/temples-game-latest.log" 2>/dev/null || true
    rm -rf "$SCRATCH" || true
    echo "EXIT:$status"
}
trap cleanup EXIT

say "launch (offscreen, creative, Overworld)"
launch_args=(--game "$GAME" --world RepurposedTemplesE2E --seed 20261214 --creative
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

    say "unknown-id control: an uncarried temple id must be refused with the exact text"
    refuse_exact repurposed_structures:temple_nope

    say "blocked variants: temple_ocean and the three Java-processor villages must be refused"
    refuse_exact repurposed_structures:temple_ocean
    refuse_exact repurposed_structures:village_mushroom
    refuse_exact repurposed_structures:village_ocean
    refuse_exact repurposed_structures:village_swamp
fi

# place_at STRUCT SIG THR X Z LABEL COUNTY RADIUS DIM [WAITTP]
# X/Z is the proven located-biome chunk for this seed (diag-temples logs);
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

say "place temple_taiga in the overworld taiga at its proven chunk (spruce_wood >= 971)"
must_place repurposed_structures:temple_taiga minecraft:spruce_wood 971 192 160 temple_taiga 110 48 overworld
taiga_x=192; taiga_z=160

say "bounded prior legs: village_oak (bell >= 1), shipwreck_end (purpur_block >= 129), pyramid_snowy (snow_block >= 2606)"
must_place repurposed_structures:village_oak minecraft:bell 1 485 64 prior-village_oak 110 48 overworld
must_place repurposed_structures:shipwreck_end minecraft:purpur_block 129 2048 2048 prior-shipwreck_end 110 48 overworld
must_place repurposed_structures:pyramid_snowy minecraft:snow_block 2606 6144 2048 prior-pyramid_snowy 110 48 overworld

say "place the five nether temples in the Nether at proven biome chunks, census thresholds from gate-temples.log"
must_place repurposed_structures:temple_nether_basalt minecraft:blackstone_stairs 39 -352 160 temple_nether_basalt 110 48 the_nether 60
say "spawner readback dump (diagnostic; pin gap recorded in notes.md): $(ctl command 'execute in minecraft:the_nether run data get block -354 63 163' 2>&1)"
must_place repurposed_structures:temple_nether_crimson minecraft:stripped_crimson_stem 48 -32 -512 temple_nether_crimson 110 48 the_nether 60
must_place repurposed_structures:temple_nether_soul minecraft:gray_terracotta 25 -480 -1344 temple_nether_soul 110 48 the_nether 60
must_place repurposed_structures:temple_nether_warped minecraft:stripped_warped_stem 46 -320 -1824 temple_nether_warped 110 48 the_nether 60
must_place repurposed_structures:temple_nether_wasteland minecraft:nether_brick_stairs 24 -192 -2464 temple_nether_wasteland 110 48 the_nether 60

if [ "$SELFTEST" = 1 ]; then
    say "SELFTEST: the taiga site must not contain purpur_block, so this assertion fails as designed"
    ctl command "execute in minecraft:overworld run tp @s $taiga_x 110 $taiga_z" >/dev/null
    ctl wait 40 >/dev/null
    purpur=$(count minecraft:purpur_block 48)
    [ "$purpur" -ge 1 ] || fail "selftest: the temple_taiga has no purpur_block, so this assertion fails as designed"
fi

echo "PASS: all 6 temples placed at proven biome chunks over their census thresholds (taiga spruce_wood >= 971; nether blackstone_stairs >= 39, stripped_crimson_stem >= 48, gray_terracotta >= 25, stripped_warped_stem >= 46, nether_brick_stairs >= 24); unknown, temple_ocean and blocked-village ids refused with exact text; bounded village_oak, shipwreck_end and pyramid_snowy prior legs green"
