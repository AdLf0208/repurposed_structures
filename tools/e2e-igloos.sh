#!/usr/bin/env bash
# In-game check for the Repurposed Structures igloos slice (0.1.4):
# igloo_mushroom and igloo_stone place in a real world and read back as
# their signature blocks, counted as a delta around the player at a
# fresh site so natural terrain cannot fake it.
#
# Thresholds are the template census minima (gate-igloos.log): the two
# start templates (top, top_trapdoor) of each variant each hold
# minecraft:red_mushroom_block x49 (mushroom) / minecraft:cobblestone
# x48 (stone); both top pools use minecraft:empty processors, so those
# counts are exact for the placed top piece. igloo_grassy and
# igloo_mangrove are blocked(force_place_mushroom_blocks_processor)
# and must be refused as not carried.
#
# Bounded prior leg in the same run: one ruins_nether placement
# (chiseled_polished_blackstone >= 32), proving the slice-4 family
# still places from the 0.1.4 package.
#
# NO_CONTENT=1 launches without --dev-mod and runs the SAME assertion: the
# /place must refuse the id, ending FAIL + EXIT:1 (unmodded control).
# The default run also probes an unknown id in-game and requires the
# exact refusal: There is no structure with type "...".
#
# SELFTEST=1 additionally expects minecraft:purpur_block at the
# igloo_mushroom site, which has none: the assertion MUST fail, ending
# FAIL + EXIT:1.
set -euo pipefail
trap 'echo "FAIL: line $LINENO: $BASH_COMMAND" >&2' ERR

CLONE=/home/adlf/Desktop/all_the_mods_10_rust_rewrite
PORT=$CLONE/ports/repurposed_structures
CTL=${CTL:-$PORT/target/horizon-cargo/fast/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/repurposed_structures-igloos.sock}
SELFTEST=${SELFTEST:-0}
NO_CONTENT=${NO_CONTENT:-0}
EVIDENCE=${EVIDENCE:-$CLONE/ports/_shared/evidence/repurposed_structures}

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/content/horizon-mod.toml" ] || { echo "missing content mod: $PORT/content" >&2; exit 1; }

mkdir -p /tmp/opencode
SCRATCH=$(mktemp -d "${E2E_TMP:-/tmp/opencode}/rs-igloos-e2e.XXXXXX")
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
    cp -f "$SCRATCH/game/logs/latest.log" "$EVIDENCE/igloos-game-latest.log" 2>/dev/null || true
    rm -rf "$SCRATCH" || true
    echo "EXIT:$status"
}
trap cleanup EXIT

say "launch (offscreen, creative, Overworld)"
launch_args=(--game "$GAME" --world RepurposedIgloosE2E --seed 20261214 --creative
             --offscreen --wait --game-dir "$SCRATCH/game" --resources "$RES")
if [ "$NO_CONTENT" = 1 ]; then
    echo "launching WITHOUT the content mod (the unmodded control)"
else
    launch_args+=(--dev-mod "$PORT/content")
fi
"$CTL" --socket "$SOCK" launch "${launch_args[@]}" >/dev/null
ctl wait-ready 180 >/dev/null

if [ "$NO_CONTENT" != 1 ]; then
    # wait-ready can return before the render-thread content line is
    # flushed to latest.log (observed 2026-12-14: both content legs
    # failed this grep in seconds while the nocontent leg launched
    # cleanly). Retry briefly, then show the log tail so a real
    # load failure is diagnosable from the evidence log alone.
    # Count-agnostic: --dev-mod content also picks up the built
    # .hmod under content/target/, so the pin binary reports
    # "content from 2 mod(s)" here (observed 2026-12-14 in both
    # content legs). >=1 still fails the unmodded launch.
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

    say "unknown-id control: an uncarried igloo id must be refused with the exact text"
    refuse_exact repurposed_structures:igloo_nope

    say "blocked variants: grassy/mangrove must be refused (blocked force_place processor)"
    refuse_exact repurposed_structures:igloo_grassy
    refuse_exact repurposed_structures:igloo_mangrove
fi

# place_sig STRUCT SIGBLOCK THRESHOLD BASE_X BASE_Z LABEL
# Fresh sites 256 apart per attempt; the placement must answer
# "Generated structure" and the world must gain at least THRESHOLD
# signature blocks (delta around the player). Sets PLACE_DELTA/
# PLACE_X/PLACE_Z on success. Returns 2 when the game says the
# structure id does not exist, 1 when every site missed the threshold.
place_sig() {
    local struct=$1 sig=$2 thr=$3 bx=$4 bz=$5 label=$6
    local attempt x z reply before after delta tries generated
    PLACE_DELTA=0; PLACE_X=$bx; PLACE_Z=$bz
    for attempt in 0 1 2; do
        x=$((bx + attempt * 256)); z=$bz
        ctl tp "$x.5" 100 "$z.5" >/dev/null
        ctl wait 100 >/dev/null
        before=$(count "$sig" 48)
        echo "$label attempt $attempt at $x,$z: $sig before=$before"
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
        ctl wait 100 >/dev/null
        after=$(count "$sig" 48)
        delta=$((after - before))
        if [ "$delta" -le 0 ]; then
            ctl wait 100 >/dev/null
            after=$(count "$sig" 48)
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
    place_sig "$@" || rc=$?
    if [ "$rc" = 2 ]; then
        fail "$label is not carried (see above)"
    fi
    [ "$rc" = 0 ] || fail "$label did not reach its signature threshold (see above)"
    echo "$label OK: added $PLACE_DELTA at $PLACE_X,$PLACE_Z"
}

say "place igloo_mushroom at a fresh site, signature threshold 49 from the gate census"
must_place repurposed_structures:igloo_mushroom minecraft:red_mushroom_block 49 2048 2048 igloo_mushroom
mushroom_x=$PLACE_X; mushroom_z=$PLACE_Z

say "place igloo_stone at a fresh site, signature threshold 48 from the gate census"
must_place repurposed_structures:igloo_stone minecraft:cobblestone 48 4096 2048 igloo_stone

say "bounded prior leg: slice-4 ruins_nether still places (chiseled_polished_blackstone >= 32)"
must_place repurposed_structures:ruins_nether minecraft:chiseled_polished_blackstone 32 6144 2048 prior-ruins_nether

if [ "$SELFTEST" = 1 ]; then
    say "SELFTEST: the igloo_mushroom site must not contain purpur, so this assertion fails as designed"
    ctl tp "$mushroom_x.5" 100 "$mushroom_z.5" >/dev/null
    ctl wait 20 >/dev/null
    purpur=$(count minecraft:purpur_block 48)
    [ "$purpur" -ge 1 ] || fail "selftest: the igloo_mushroom has no purpur block, so this assertion fails as designed"
fi

echo "PASS: igloo_mushroom (>=49 red_mushroom_block) and igloo_stone (>=48 cobblestone) placed at fresh sites; unknown and blocked-variant ids refused with exact text; bounded ruins_nether prior leg green"
