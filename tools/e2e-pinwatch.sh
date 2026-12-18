# Pin-watch sweep confirmation for the Repurposed Structures port
# (slice 16): re-gate of slices 11-15 deciding processors at pin
# 7ec3f5b landed nothing (gate-pinwatch.log: zero handler matches for
# every deciding processor), so the package stays 0.1.9 unchanged. This
# run proves, on that unchanged package: every blocked family (plus the
# mansion_oak / monument_desert Java-type probes) is refused with the
# exact text, and the brief's prior legs still place (pyramid_end,
# temple_taiga, village_oak at their proven seed-20261214 chunks, census
# thresholds from gate-pyramids2/gate-temples/gate-villages).
set -euo pipefail
trap 'echo "FAIL: line $LINENO: $BASH_COMMAND" >&2' ERR

CLONE=${CLONE:-$PWD}
PORT=${PORT:-$CLONE}
CTL=${CTL:-$PORT/target/horizon-cargo/fast/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/repurposed_structures-pinwatch.sock}
EVIDENCE=${EVIDENCE:-$CLONE/ports/_shared/evidence/repurposed_structures}

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/content/horizon-mod.toml" ] || { echo "missing content mod: $PORT/content" >&2; exit 1; }

mkdir -p /tmp/opencode
SCRATCH=$(mktemp -d "${E2E_TMP:-/tmp/opencode}/rs-pinwatch-e2e.XXXXXX")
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
    cp -f "$SCRATCH/game/logs/latest.log" "$EVIDENCE/strongholdnether-game-latest.log" 2>/dev/null || true
    rm -rf "$SCRATCH" || true
    echo "EXIT:$status"
}
trap cleanup EXIT

say "launch (offscreen, creative, Overworld, content mod loaded)"
"$CTL" --socket "$SOCK" launch --game "$GAME" --world RepurposedPinwatchAudit \
    --seed 20261214 --creative --offscreen --wait --game-dir "$SCRATCH/game" \
    --resources "$RES" --dev-mod "$PORT/content" >/dev/null
ctl wait-ready 180 >/dev/null
# Count-agnostic >=1 (igloos lesson); retry briefly with a log tail.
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

say "blocked variant + unknown + blocked ids must be refused with the exact text"
refuse_exact repurposed_structures:bastion_underground
refuse_exact repurposed_structures:stronghold_nope
refuse_exact repurposed_structures:mansion_oak
refuse_exact repurposed_structures:monument_desert
refuse_exact repurposed_structures:fortress_jungle
refuse_exact repurposed_structures:city_overworld
refuse_exact repurposed_structures:ancient_city_end
refuse_exact repurposed_structures:ancient_city_nether
refuse_exact repurposed_structures:ancient_city_ocean
refuse_exact repurposed_structures:temple_ocean
refuse_exact repurposed_structures:stronghold_nether
refuse_exact repurposed_structures:village_mushroom
refuse_exact repurposed_structures:village_ocean
refuse_exact repurposed_structures:village_swamp

# place_at STRUCT SIG THR X Z LABEL COUNTY DIM [WAITTP] - proven chunks
# from diag-pyramids2b.log (end), diag-temples2.log (taiga), diag-villages5.log (oak).
place_at() {
    local struct=$1 sig=$2 thr=$3 bx=$4 bz=$5 label=$6 county=$7 dim=$8 waittp=${9:-100}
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
        before=$(count "$sig" 48)
        echo "$label attempt $attempt at $x,$z (${dim}, count y=$county r=48): $sig before=$before"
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
        after=$(count "$sig" 48)
        delta=$((after - before))
        if [ "$delta" -le 0 ]; then
            ctl wait "$waittp" >/dev/null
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
    place_at "$@" || rc=$?
    if [ "$rc" = 2 ]; then
        fail "$label is not carried (see above)"
    fi
    [ "$rc" = 0 ] || fail "$label did not reach its signature threshold (see above)"
    echo "$label OK: added $PLACE_DELTA at $PLACE_X,$PLACE_Z"
}

say "0.1.9 prior legs still green on the unchanged package"
must_place repurposed_structures:temple_taiga minecraft:spruce_wood 971 192 160 prior-temple_taiga 110 overworld
must_place repurposed_structures:village_oak minecraft:bell 1 485 64 prior-village_oak 110 overworld
must_place repurposed_structures:pyramid_end minecraft:obsidian 3018 -736 768 prior-pyramid_end 100 the_end 60

echo "PASS: pin-watch sweep audit close at pin 7ec3f5b (no deciding processor landed; package unchanged at 0.1.9); stronghold_nether, ancient cities, city_overworld, fortress_jungle, bastion_underground, temple_ocean, blocked villages, unknown and mansion/monument probe refusals exact; pyramid_end, temple_taiga and village_oak prior legs green on the unchanged package"
