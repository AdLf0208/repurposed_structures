#!/usr/bin/env bash
# In-game check for the Repurposed Structures mineshaft family.
#
# Default run (offscreen, creative):
#   * the content pack loads;
#   * every carryable mineshaft structure (15: 10 `generic_mineshaft` laid out
#     with `horizon:piece_limited` `"layout": "mineshaft"`, 5 Nether jigsaw
#     variants) places through `/place structure` and adds rails, counted as a
#     delta around the player so naturally generated shafts cannot fake it;
#   * the 10 `generic_mineshaft` starts are BURIED (their rails sit below the
#     terrain surface), which is the parsed proof that the `mineshaft` layout
#     ran rather than the generic centred jigsaw layout.
#
# NO_CONTENT=1 launches without `--dev-mod` and runs the SAME assertions: the
# `/place` command must then refuse the ids, so the leg ends FAIL + EXIT:1 (the
# unmodded control).
#
# SELFTEST=1 additionally expects `minecraft:purpur_block` next to a mineshaft:
# the assertion MUST fail and the script MUST exit non-zero with a FAIL: line.
set -euo pipefail
trap 'echo "FAIL: line $LINENO: $BASH_COMMAND" >&2' ERR

CLONE=/home/adlf/Desktop/all_the_mods_10_rust_rewrite
PORT=$CLONE/ports/repurposed_structures
CTL=${CTL:-$PORT/target/horizon-cargo/fast/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/.cache/horizon-e2e/stale-tags/native-0a875da-8e290337a94e/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/repurposed_structures-mineshaft.sock}
SELFTEST=${SELFTEST:-0}
NO_CONTENT=${NO_CONTENT:-0}
EVIDENCE=${EVIDENCE:-$CLONE/ports/_shared/evidence/repurposed_structures}

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/content/horizon-mod.toml" ] || { echo "missing content mod: $PORT/content" >&2; exit 1; }

SCRATCH=$(mktemp -d "${SCRATCH_BASE:-/home/adlf/.cache/rs-mineshaft-e2e}.XXXXXX")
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
rail_y() { ctl find-block minecraft:rail 72 | jq -r '.nearest[0].pos[1] // empty'; }

cleanup() {
    status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    cp -f "$SCRATCH/game/logs/latest.log" "$EVIDENCE/mineshaft-game-latest.log" 2>/dev/null || true
    rm -rf "$SCRATCH" || true
    echo "EXIT:$status"
}
trap cleanup EXIT

say "launch (offscreen, creative, Overworld)"
launch_args=(--game "$GAME" --world RepurposedMineshaftE2E --seed 20261125 --creative
             --offscreen --wait --game-dir "$SCRATCH/game" --resources "$RES")
if [ "$NO_CONTENT" = 1 ]; then
    echo "launching WITHOUT the content mod (the unmodded control)"
else
    launch_args+=(--dev-mod "$PORT/content")
fi
"$CTL" --socket "$SOCK" launch "${launch_args[@]}" >/dev/null
ctl wait-ready 180 >/dev/null

if [ "$NO_CONTENT" != 1 ]; then
    grep -q "content from 1 mod(s)" "$SCRATCH/game/logs/latest.log" \
        || fail "the content mod did not load (no 'content from 1 mod(s)' in the log)"
fi

# The 15 carryable mineshafts. The first 10 are `generic_mineshaft` and must be
# laid out under the terrain; the last 5 are Nether jigsaw variants that get
# the land-search layout, so they only need to place and add rails.
buried=(birch dark_forest desert icy jungle ocean savanna stone swamp taiga)
nether=(basalt crimson nether soul warped)

base_x=2048
base_z=2048
placed=0
buried_checked=0

place_one() {
    local ident=$1 x=$2 z=$3 reply before after delta
    say "place_one $ident: tp $x,$z"
    ctl tp "$((x)).5" 80 "$((z)).5" >/dev/null
    say "place_one $ident: wait for the chunks around the player"
    ctl wait 200 >/dev/null
    say "place_one $ident: count rails before"
    before=$(count minecraft:rail 72)
    echo "place_one $ident: rail count before=$before"
    local tries=0
    while :; do
        reply=$(ctl command "place structure repurposed_structures:mineshaft_$ident $x 80 $z" 2>&1)
        echo "place structure repurposed_structures:mineshaft_$ident $x 80 $z: $reply"
        case "$reply" in
            *"no structure with type"*|*"There is no structure"*)
                fail "mineshaft_$ident is not carried: $reply" ;;
            *"Generated structure"*) break ;;
            *"not loaded"*)
                # Transient: the target chunk had not finished generating.
                # Retry with more ticks; every attempt still has to answer
                # "Generated structure" before the rail delta is believed.
                tries=$((tries + 1))
                [ "$tries" -le 3 ] \
                    || fail "mineshaft_$ident: chunk still not loaded after 3 waits: $reply"
                say "place_one $ident: chunk not loaded, waiting and retrying ($tries)"
                ctl wait 100 >/dev/null
                continue ;;
            *) fail "mineshaft_$ident did not generate: $reply" ;;
        esac
    done
    ctl wait 100 >/dev/null
    after=$(count minecraft:rail 72)
    delta=$((after - before))
    if [ "$delta" -le 0 ]; then
        ctl wait 100 >/dev/null
        after=$(count minecraft:rail 72)
        delta=$((after - before))
    fi
    echo "at $x,$z: added $delta rail(s)"
    [ "$delta" -ge 1 ] || fail "mineshaft_$ident added $delta rails, expected at least 1"
    placed=$((placed + 1))
    echo "$delta $after"
}

say "place all 15 carryable mineshafts and count the rails each one adds"
i=0
for ident in "${buried[@]}" "${nether[@]}"; do
    x=$((base_x + i * 512))
    z=$base_z
    place_one "$ident" "$x" "$z"
    i=$((i + 1))
done
[ "$placed" -eq 15 ] || fail "only $placed of 15 mineshafts placed"

say "the generic_mineshaft family is laid out BELOW the terrain (layout=mineshaft)"
i=0
for ident in "${buried[@]}"; do
    x=$((base_x + i * 512))
    z=$base_z
    ctl tp "$((x)).5" 80 "$((z)).5" >/dev/null
    ctl wait 20 >/dev/null
    ry=$(rail_y)
    echo "mineshaft_$ident at $x,$z: nearest rail y=$ry"
    [ -n "$ry" ] || fail "mineshaft_$ident has no rail to read back"
    [ "$ry" -ge 0 ] && [ "$ry" -le 62 ] \
        || fail "mineshaft_$ident's nearest rail is at y=$ry, above the terrain: the mineshaft layout did not run"
    buried_checked=$((buried_checked + 1))
    i=$((i + 1))
done
[ "$buried_checked" -eq 10 ] || fail "only $buried_checked of 10 generic_mineshafts were read back underground"

if [ "$SELFTEST" = 1 ]; then
    say "SELFTEST: a mineshaft must not contain purpur, so this assertion fails"
    ctl tp "$((base_x)).5" 80 "$((base_z)).5" >/dev/null
    purpur=$(count minecraft:purpur_block 72)
    [ "$purpur" -ge 1 ] || fail "selftest: the birch mineshaft has no purpur block, so this assertion fails as designed"
fi

echo "PASS: 15 mineshafts placed with rails, 10 generic_mineshaft starts buried below terrain"
