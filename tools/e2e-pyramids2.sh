#!/usr/bin/env bash
# In-game check for the Repurposed Structures pyramids2 slice (0.1.9):
# the three spawner-blocked pyramids re-gated in slice 10 place in a real
# world and read back as their signature block, counted as a delta around
# the player at a fresh site so natural terrain cannot fake it.
#
# Thresholds are the template census from gate-pyramids2.log: for each
# pyramid the signature block is present in the sole start-pool (body)
# template at the threshold count and no carried processor removes it
# (the pit piece and, for badlands, the pillar only add more), so the
# placed body alone contributes at least the threshold:
#   pyramid_badlands  cut_red_sandstone   >= 93  (body census 93; the
#                     pillar adds red_sandstone, the pit adds more cut
#                     red sandstone - delta read 278 in diag; the body's
#                     red_sandstone 2598 is terrain-ubiquitous in
#                     badlands, so it cannot prove placement)
#   pyramid_end       obsidian            >= 3018 (body census, sole
#                     processor is the spawner form; pit adds more)
#   pyramid_nether    polished_blackstone >= 93  (rule inputs are
#                     blackstone/weeping_vines, pillar triggers are
#                     stained glass - neither touches it)
# Sites are chunks in each variant's own biome in the seed-20261214
# world, found by located-biome search probes (diag-pyramids2.log,
# diag-pyramids2b.log); generation is chunk-seeded, so the same chunk
# reproduces the same layout in every fresh same-seed world. The three
# spawner_randomizing_processors ride the pin's horizon:spawner_mobs
# form with their rs_spawners lists written in (gate-pyramids2.log);
# pyramid_nether's search_for_highest_land flag is dropped (no pin
# handler, recorded deviation). temple_ocean and the three blocked
# villages stay blocked and must be refused as not carried.
#
# Spawner readback (diagnostic dump, not an assertion): after the
# badlands placement the spawner find-block reply is dumped. At this
# pin the placed spawners carry no block entity (SpawnerMobs::nbt
# writes no id - notes.md gap 8, diag-temples5.log); the signature
# deltas above are the fail-capable assertions for this slice.
#
# Bounded prior legs in the same run: temple_taiga (spruce_wood >= 971),
# village_oak (bell >= 1) and shipwreck_end (purpur_block >= 129) still
# place from 0.1.9.
#
# NO_CONTENT=1 launches without --dev-mod and runs the SAME assertion:
# the /place must refuse the id, ending FAIL + EXIT:1 (unmodded
# control). The default run also probes unknown and blocked ids in-game
# and requires the exact refusal: There is no structure with type "...".
#
# SELFTEST=1 additionally expects minecraft:purpur_block at the badlands
# site; no pyramid template holds purpur_block there, so the assertion
# MUST fail, ending FAIL + EXIT:1.
set -euo pipefail
trap 'echo "FAIL: line $LINENO: $BASH_COMMAND" >&2' ERR

CLONE=/home/adlf/Desktop/all_the_mods_10_rust_rewrite
PORT=$CLONE/ports/repurposed_structures
CTL=${CTL:-$PORT/target/horizon-cargo/fast/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/repurposed_structures-pyramids2.sock}
SELFTEST=${SELFTEST:-0}
NO_CONTENT=${NO_CONTENT:-0}
EVIDENCE=${EVIDENCE:-$CLONE/ports/_shared/evidence/repurposed_structures}

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/content/horizon-mod.toml" ] || { echo "missing content mod: $PORT/content" >&2; exit 1; }

mkdir -p /tmp/opencode
SCRATCH=$(mktemp -d "${E2E_TMP:-/tmp/opencode}/rs-pyramids2-e2e.XXXXXX")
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
    cp -f "$SCRATCH/game/logs/latest.log" "$EVIDENCE/pyramids2-game-latest.log" 2>/dev/null || true
    rm -rf "$SCRATCH" || true
    echo "EXIT:$status"
}
trap cleanup EXIT

say "launch (offscreen, creative, Overworld)"
launch_args=(--game "$GAME" --world RepurposedPyramids2E2E --seed 20261214 --creative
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

    say "unknown-id controls: uncarried ids must be refused with the exact text"
    refuse_exact repurposed_structures:temple_nope
    refuse_exact repurposed_structures:pyramid_nope

    say "blocked variants: temple_ocean and the three Java-processor villages must be refused"
    refuse_exact repurposed_structures:temple_ocean
    refuse_exact repurposed_structures:village_mushroom
    refuse_exact repurposed_structures:village_ocean
    refuse_exact repurposed_structures:village_swamp
fi

# place_at STRUCT SIG THR X Z LABEL COUNTY RADIUS DIM [WAITTP]
# X/Z is the proven located-biome chunk for this seed (diag-pyramids2
# logs); attempts 1-2 retry 512 east as chunk-load fallbacks. Sets PLACE_DELTA.
place_at() {
    local struct=$1 sig=$2 thr=$3 bx=$4 bz=$5 label=$6 county=$7 radius=$8 dim=$9 waittp=${10:-100}
    local attempt x z reply before after delta tries generated
    PLACE_DELTA=0; PLACE_X=$bx; PLACE_Z=$bz
    for attempt in 0 1 2; do
        x=$((bx + attempt * 512)); z=$bz
        if [ "$dim" = "overworld" ]; then
            ctl tp "$x.5" "$county" "$z.5" >/dev/null
        else
            ctl command "execute in minecraft:$dim run tp @s $x $county $z" >/dev/null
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

say "place pyramid_badlands in the overworld badlands at its proven chunk (cut_red_sandstone >= 93)"
must_place repurposed_structures:pyramid_badlands minecraft:cut_red_sandstone 93 2112 -1248 pyramid_badlands 110 48 overworld
badlands_x=2112; badlands_z=-1248
say "spawner find-block dump (diagnostic; pin gap 8 in notes.md): $(ctl find-block minecraft:spawner 48 2>&1)"

say "bounded prior legs: temple_taiga (spruce_wood >= 971), village_oak (bell >= 1), shipwreck_end (purpur_block >= 129)"
must_place repurposed_structures:temple_taiga minecraft:spruce_wood 971 192 160 prior-temple_taiga 110 48 overworld
must_place repurposed_structures:village_oak minecraft:bell 1 485 64 prior-village_oak 110 48 overworld
must_place repurposed_structures:shipwreck_end minecraft:purpur_block 129 2048 2048 prior-shipwreck_end 110 48 overworld

say "place pyramid_end in the End (outer island) and pyramid_nether in the Nether at proven chunks, census thresholds from gate-pyramids2.log"
must_place repurposed_structures:pyramid_end minecraft:obsidian 3018 -736 768 pyramid_end 100 48 the_end 60
must_place repurposed_structures:pyramid_nether minecraft:polished_blackstone 93 -32 -32 pyramid_nether 110 48 the_nether 60

if [ "$SELFTEST" = 1 ]; then
    say "SELFTEST: the badlands site must not contain purpur_block, so this assertion fails as designed"
    ctl command "execute in minecraft:overworld run tp @s $badlands_x 110 $badlands_z" >/dev/null
    ctl wait 40 >/dev/null
    purpur=$(count minecraft:purpur_block 48)
    [ "$purpur" -ge 1 ] || fail "selftest: the pyramid_badlands has no purpur_block, so this assertion fails as designed"
fi

echo "PASS: all 3 re-gated pyramids placed at proven biome chunks over their census thresholds (badlands cut_red_sandstone >= 93, end obsidian >= 3018, nether polished_blackstone >= 93); unknown, temple_ocean and blocked-village ids refused with exact text; bounded temple_taiga, village_oak and shipwreck_end prior legs green"
