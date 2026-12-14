#!/usr/bin/env bash
# In-game check for the Repurposed Structures ruins slice (0.1.2):
# ruins_land (cold/hot/icy/warm) and ruined_portal_end place in a real world
# and read back as their own signature blocks, counted as a delta around the
# player at a fresh site so natural terrain cannot fake it.
#
# Thresholds are the template census minima (gate-ruins.log): the processors
# never target the signature ids, and every start template of a variant has
# at least the threshold count.
#   ruins_land_cold/icy/warm  minecraft:stone_brick_stairs >= 2
#   ruins_land_hot            minecraft:sandstone_stairs   >= 7
#   ruined_portal_end         minecraft:purpur_block       >= 20
#
# Bounded prior legs in the same run: one mineshaft (mineshaft_birch, rails)
# and one outpost (outpost_oak located, oak planks) - one placement each,
# proving the earlier families still place from the 0.1.2 package.
#
# NO_CONTENT=1 launches without --dev-mod and runs the SAME assertions: the
# first /place must refuse the id, ending FAIL + EXIT:1 (unmodded control).
# The default run also probes an unknown id in-game and requires the
# "no structure with type" refusal.
#
# SELFTEST=1 additionally expects minecraft:purpur_block at the cold ruins
# site, which has none: the assertion MUST fail, ending FAIL + EXIT:1.
set -euo pipefail
trap 'echo "FAIL: line $LINENO: $BASH_COMMAND" >&2' ERR

CLONE=/home/adlf/Desktop/all_the_mods_10_rust_rewrite
PORT=$CLONE/ports/repurposed_structures
CTL=${CTL:-$PORT/target/horizon-cargo/fast/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/repurposed_structures-ruins.sock}
SELFTEST=${SELFTEST:-0}
NO_CONTENT=${NO_CONTENT:-0}
EVIDENCE=${EVIDENCE:-$CLONE/ports/_shared/evidence/repurposed_structures}

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/content/horizon-mod.toml" ] || { echo "missing content mod: $PORT/content" >&2; exit 1; }

mkdir -p /tmp/opencode
SCRATCH=$(mktemp -d "${E2E_TMP:-/tmp/opencode}/rs-ruins-e2e.XXXXXX")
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

cleanup() {
    status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    cp -f "$SCRATCH/game/logs/latest.log" "$EVIDENCE/ruins-game-latest.log" 2>/dev/null || true
    rm -rf "$SCRATCH" || true
    echo "EXIT:$status"
}
trap cleanup EXIT

say "launch (offscreen, creative, Overworld)"
launch_args=(--game "$GAME" --world RepurposedRuinsE2E --seed 20261214 --creative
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

    say "unknown-id control: an uncarried ruins id must be refused"
    reply=$(ctl command "place structure repurposed_structures:ruins_land_nope 0 80 0" 2>&1 || true)
    echo "place unknown id reply: $reply"
    case "$reply" in
        *"no structure with type"*|*"There is no structure"*) ;;
        *) fail "unknown structure id was not refused: $reply" ;;
    esac
    echo "unknown id refused as required"
fi

# place_sig STRUCT SIGBLOCK THRESHOLD BASE_X BASE_Z LABEL
# Fresh sites 256 apart per attempt (start checks may refuse a site); the
# placement must answer "Generated structure" and the world must gain at
# least THRESHOLD signature blocks (delta around the player). Sets the
# globals PLACE_DELTA/PLACE_X/PLACE_Z on success (return 0). Returns 2 when
# the game says the structure id does not exist, 1 when every site missed
# the threshold. Called directly (never in $()) so fail() exits the script.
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

say "place the five slice-3 structures at fresh sites, signature thresholds from the gate census"
cold_x=2048; cold_z=2048
must_place repurposed_structures:ruins_land_cold minecraft:stone_brick_stairs 2 2048 2048 ruins_land_cold
must_place repurposed_structures:ruins_land_hot minecraft:sandstone_stairs 7 2560 2048 ruins_land_hot
must_place repurposed_structures:ruins_land_icy minecraft:stone_brick_stairs 2 3072 2048 ruins_land_icy
must_place repurposed_structures:ruins_land_warm minecraft:stone_brick_stairs 2 3584 2048 ruins_land_warm
must_place repurposed_structures:ruined_portal_end minecraft:purpur_block 20 4096 2048 ruined_portal_end

say "bounded prior leg: one mineshaft still places (mineshaft_birch, rails)"
must_place repurposed_structures:mineshaft_birch minecraft:rail 1 4608 2048 prior-mineshaft_birch

say "bounded prior leg: one outpost still places (outpost_oak located, oak planks)"
locate_start() {
    local reply
    reply=$(ctl command "locate structure $1" 2>&1) || fail "locate structure failed: $reply"
    echo "locate: $reply" >&2
    jq -r '.chat[0] // ""' <<<"$reply" | python3 -c '
import re, sys
line = sys.stdin.read()
m = re.search(r"nearest ([a-z0-9_:]+) is at \[(-?\d+), ([^,]+), (-?\d+)\]", line)
if not m:
    sys.exit(1)
ident, x, y, z = m.groups()
y = y if re.fullmatch(r"-?\d+", y) else "80"
print(ident, x, y, z)
'
}
located=$(locate_start repurposed_structures:outpost_oak)
[ -n "$located" ] || fail "could not locate a carried outpost"
read -r oid ox oy oz <<<"$located"
[ -n "$oid" ] || fail "the locate reply named no structure: $located"
echo "nearest outpost: $oid at $ox $oy $oz"
prior_ok=0
for dxc in "64 0" "-64 0" "0 64" "0 -64" "64 64" "-64 64"; do
    read -r dx dz <<<"$dxc"
    rc=0
    place_sig "$oid" minecraft:oak_planks 20 $((ox + dx)) $((oz + dz)) prior-outpost_oak || rc=$?
    if [ "$rc" = 2 ]; then
        fail "prior outpost structure is not carried (see above)"
    fi
    if [ "$rc" = 0 ]; then prior_ok=1; break; fi
done
[ "$prior_ok" = 1 ] || fail "the prior outpost leg added fewer than 20 oak planks at every tried spot"

if [ "$SELFTEST" = 1 ]; then
    say "SELFTEST: the cold ruins site must not contain purpur, so this assertion fails as designed"
    ctl tp "$cold_x.5" 100 "$cold_z.5" >/dev/null
    ctl wait 20 >/dev/null
    purpur=$(count minecraft:purpur_block 48)
    [ "$purpur" -ge 1 ] || fail "selftest: the cold ruins has no purpur block, so this assertion fails as designed"
fi

echo "PASS: 4 ruins_land + ruined_portal_end placed with census signature blocks; unknown id refused; prior mineshaft and outpost legs green"
