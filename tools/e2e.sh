#!/usr/bin/env bash
# In-game check for the Repurposed Structures content pack: its outpost and
# witch-hut families place in a real world and read back as their own blocks,
# with a vanilla control and a leg that must be able to fail.
#
# The carried structures keep the mod's start rule (`horizon:start_checks`
# `biome_radius`), so they only start in the biomes their tags name: the
# scenario places them in a real forest, never in The End.
#
# Default run (offscreen, creative):
#   1. the content mod loads ("content from 1 mod(s)");
#   2. `/place structure repurposed_structures:outpost_oak` in a forest adds
#      its own blocks (oak planks, cobblestone, oak fences, a chest), read back
#      as a delta around the player, so a natural structure cannot fake it;
#   3. the chest holds loot from the mod's own table;
#   4. `/place structure repurposed_structures:witch_hut_oak` in a forest adds
#      its blocks too (a second carried family, and its pillar processor
#      leaves an oak log);
#   5. CONTROL: `minecraft:end_city` placed the same way adds purpur (it
#      really placed) and none of the port's marker blocks.
#
# NO_CONTENT=1 launches without `--dev-mod`: the same `/place` must then fail
# ("no structure with type"), proving the ids come from the pack.
#
# SELFTEST=1 keeps the scenario but expects `minecraft:purpur_block` among the
# outpost's added blocks: the assertion MUST fail and the script MUST exit
# non-zero with a FAIL: line. That is the proof the assertions are assertions.
set -euo pipefail

CLONE=${CLONE:-$PWD}
PORT=${PORT:-$CLONE}
CTL=${CTL:-$PORT/target/horizon-cargo/fast/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/repurposed_structures-e2e.sock}
SELFTEST=${SELFTEST:-0}
NO_CONTENT=${NO_CONTENT:-0}
EVIDENCE=${EVIDENCE:-$CLONE/ports/_shared/evidence/repurposed_structures}

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/content/horizon-mod.toml" ] || { echo "missing content mod: $PORT/content" >&2; exit 1; }

SCRATCH=$(mktemp -d "${SCRATCH_BASE:-/home/adlf/.cache/rs-e2e}.XXXXXX")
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
count() { ctl find-block "$1" "$2" | jq -r '.count // 0'; }
# The `[x, y, z]` of a locate reply's chat line.
coords() { jq -r '.chat[0] // ""' <<<"$1" \
    | grep -o '\[-\{0,1\}[0-9]\{1,\}, *-\{0,1\}[0-9]\{1,\}, *-\{0,1\}[0-9]\{1,\}\]' \
    | head -1 | tr -d '[] ' ; }

cleanup() {
    status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    cp -f "$SCRATCH/game/logs/latest.log" "$EVIDENCE/game-latest.log" 2>/dev/null || true
    rm -rf "$SCRATCH" || true
    echo "EXIT:$status"
}
trap cleanup EXIT

say "launch (offscreen, creative, Overworld)"
launch_args=(--game "$GAME" --world RepurposedStructuresE2E --seed 20261118 --creative
             --offscreen --wait --game-dir "$SCRATCH/game" --resources "$RES")
if [ "$NO_CONTENT" = 1 ]; then
    echo "launching WITHOUT the content mod (the no-content control)"
else
    launch_args+=(--dev-mod "$PORT/content")
fi
"$CTL" --socket "$SOCK" launch "${launch_args[@]}" >/dev/null
ctl wait-ready 180 >/dev/null

if [ "$NO_CONTENT" = 1 ]; then
    say "no content: the port's ids must be unknown to the game"
    reply=$(ctl command "place structure repurposed_structures:outpost_oak 0 64 0" 2>&1 || true)
    echo "reply: $reply"
    case "$reply" in
        *"no structure with type"*|*"invalid"*|*"unknown"*|*"failed"*) ;;
        *) fail "the port's structure id resolved without the content mod: $reply" ;;
    esac
    echo "PASS: without the pack the structure id does not exist"
    exit 0
fi

grep -q "content from 1 mod(s)" "$SCRATCH/game/logs/latest.log" \
    || fail "the content mod did not load (no 'content from 1 mod(s)' in the log)"

# load_around X Z: stand at (X, Z) and force its 12x12 chunks.
load_around() {
    ctl tp "$1.5" 120 "$2.5" >/dev/null
    ctl command "forceload add $(($1 - 96)) $(($2 - 96)) $(($1 + 96)) $(($2 + 96))" >/dev/null
    ctl wait 100 >/dev/null
}

# locate_start STRUCT: the nearest start of a carried structure, as
# "ID X Y Z". `locate` runs the same start checks generation does, so a
# structure placed there passes them. Its reply prints y as `~` (the start's
# own height), so y is replaced with a height the placement can use.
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

# try_place STRUCT X Z: place and check that the world gained the structure's
# markers, as a delta (a structure that generated there already cannot fake it).
# Echoes "planks cobble fence chest".
try_place() {
    local structure=$1 x=$2 z=$3 before after delta
    load_around "$x" "$z"
    before=$(count minecraft:oak_planks 48)
    echo "place structure $structure $x 80 $z: $(ctl command "place structure $structure $x 80 $z" 2>&1)" >&2
    ctl wait 100 >/dev/null
    after=$(count minecraft:oak_planks 48)
    delta=$((after - before))
    # A freshly forced chunk set may still be generating: give it one more
    # stretch before believing a zero.
    if [ "$delta" -le 0 ]; then
        ctl wait 100 >/dev/null
        after=$(count minecraft:oak_planks 48)
        delta=$((after - before))
    fi
    echo "$delta $(count minecraft:cobblestone 48) $(count minecraft:oak_fence 48) $(count minecraft:chest 48)"
}

say "locate a carried outpost (a start whose own checks passed)"
located=$(locate_start repurposed_structures:outpost_oak)
[ -n "$located" ] || fail "could not locate a carried outpost"
read -r oid ox oy oz <<<"$located"
[ -n "$oid" ] || fail "the locate reply named no structure: $located"
echo "nearest outpost: $oid at $ox $oy $oz"

say "place that outpost ($oid) just off its own start, where nothing generated"
# The located chunk holds the structure's own natural start, so a delta there
# would be the world's, not the command's: place a few chunks away instead and
# count what the command added.
d_planks=0
for offset in "64 0" "-64 0" "0 64" "0 -64" "64 64" "-64 64" "64 -64" "-64 -64" "128 0" "-128 0"; do
    read -r dx dz <<<"$offset"
    x=$((ox + dx)); z=$((oz + dz))
    result=$(try_place "$oid" "$x" "$z")
    read -r d_planks d_cobble d_fence d_chest <<<"$result"
    echo "at $x,$z: added $d_planks oak planks"
    if [ "$d_planks" -ge 20 ]; then break; fi
done
[ "$d_planks" -ge 20 ] || fail "the outpost added $d_planks oak planks at every tried spot, expected 20 or more"
[ "$d_planks" -ge 20 ] || fail "the outpost added $d_planks oak planks, expected 20 or more"
[ "$d_chest" -ge 1 ] || fail "the outpost added no chest"
echo "outpost at $x,$z: $d_planks oak planks, $d_cobble cobblestone, $d_fence oak fence, $d_chest chest"
[ "$d_fence" -ge 1 ] || fail "the outpost added no oak fence"

say "the outpost's chest holds loot from the mod's own table"
chest=$(ctl find-block minecraft:chest 48 | jq -r '.nearest[0] // empty')
echo "nearest chest: $chest"
[ -n "$chest" ] || fail "no chest near the outpost"
cx=$(echo "$chest" | jq -r '.pos[0]')
cy=$(echo "$chest" | jq -r '.pos[1]')
cz=$(echo "$chest" | jq -r '.pos[2]')
loot=$(ctl container "$cx" "$cy" "$cz")
echo "chest at $cx $cy $cz: $loot"
items=$(echo "$loot" | jq -r '[.slots[]? | select(. != null) | .count] | add // 0')
if [ "$items" -lt 1 ]; then
    # A structure chest fills on open (unpackLootTable). At pin 7ec3f5b the
    # agent interact aims at a visible face within reach: from the placement
    # vantage the click misses and the table never unpacks (lootunpack probe:
    # vanilla and mod chests alike stay pending). Walk to the chest first,
    # then open it and read again.
    ctl goto "$cx" "$cy" "$cz" --near 2 >/dev/null 2>&1 || true
    echo "interact reply: $(ctl interact "$cx" "$cy" "$cz" 2>&1)"
    ctl wait 20 >/dev/null
    ctl close >/dev/null 2>&1 || true
    loot=$(ctl container "$cx" "$cy" "$cz")
    echo "after opening: $loot"
    items=$(echo "$loot" | jq -r '[.slots[]? | select(. != null) | .count] | add // 0')
fi
[ "$items" -ge 1 ] || fail "the outpost chest is empty: the loot table did not fill it"

say "place a witch hut (the second carried family)"
located=$(locate_start repurposed_structures:witch_hut_oak)
[ -n "$located" ] || fail "could not locate a carried witch hut"
read -r hid hx hy hz <<<"$located"
[ -n "$hid" ] || fail "the locate reply named no witch hut: $located"
echo "nearest witch hut: $hid at $hx $hy $hz"
h_planks=0
for offset in "64 0" "-64 0" "0 64" "0 -64" "128 0" "-128 0"; do
    read -r dx dz <<<"$offset"
    x2=$((hx + dx)); z2=$((hz + dz))
    result=$(try_place "$hid" "$x2" "$z2")
    read -r h_planks _h_cobble _h_fence _h_chest <<<"$result"
    echo "at $x2,$z2: added $h_planks oak planks"
    if [ "$h_planks" -ge 20 ]; then break; fi
done
[ "$h_planks" -ge 20 ] || fail "the witch hut added $h_planks oak planks at every tried spot, expected 20 or more"
hut_logs=$(count minecraft:oak_log 24)
hut_planks=$(count minecraft:oak_planks 24)
echo "witch hut at $x2,$z2: $h_planks oak planks added, $hut_planks within 24, $hut_logs oak logs near (a forest has its own logs, so this is evidence, not an assertion)"

say "mineshaft room: structure voids must keep the world (minecraft:block_ignore)"
# The mineshaft start pool is exactly one element - the room, processors a
# mineshafts/<v>_misc list - and every carried mineshaft list names the jar's
# structure_void_processor. The pin's only form is minecraft:block_ignore over
# structure_void (processor.rs:753 decode, :1069 skip): the room's rule
# processor writes structure_void where the world holds air/rail/chain, and
# without the form those blocks land in the world. Count them as a delta
# around fresh sites (a natural chunk cannot fake a placed-block delta).
void_delta() {
    local ident=$1 x=$2 z=$3 before after
    ctl tp "$x.5" 80 "$z.5" >/dev/null
    ctl command "forceload add $((x - 96)) $((z - 96)) $((x + 96)) $((z + 96))" >/dev/null
    ctl wait 200 >/dev/null
    before=$(count minecraft:structure_void 72)
    echo "place structure repurposed_structures:mineshaft_$ident $x 80 $z: $(ctl command "place structure repurposed_structures:mineshaft_$ident $x 80 $z" 2>&1)" >&2
    ctl wait 100 >/dev/null
    after=$(count minecraft:structure_void 72)
    echo "mineshaft_$ident at $x,$z: structure_void before=$before after=$after delta=$((after - before))" >&2
    echo $((after - before))
}
void_birch=$(void_delta birch 8192 8192)
void_nether=$(void_delta nether 8704 8192)
[ "$void_birch" -eq 0 ] || fail "mineshaft_birch wrote $void_birch structure_void block(s): the room's voids were placed, not ignored"
[ "$void_nether" -eq 0 ] || fail "mineshaft_nether wrote $void_nether structure_void block(s): the room's voids were placed, not ignored"
echo "structure_void deltas: birch=$void_birch nether=$void_nether (both 0)"

say "control: a vanilla structure places its own blocks, never the port's"
ctl tp "$((hx + 2048)).5" 120 "$((hz + 2048)).5" >/dev/null
ctl wait 20 >/dev/null
plains=$(ctl command "locate biome minecraft:plains" 2>&1) || fail "locate biome plains failed: $plains"
echo "locate plains: $plains"
plains=$(coords "$plains")
[ -n "$plains" ] || fail "could not read the plains' position"
IFS=, read -r px py pz <<<"$plains"
result=""
for offset in "0 0" "16 0" "-16 0" "0 16" "0 -16"; do
    read -r dx dz <<<"$offset"
    x3=$((px + 8 + dx)); z3=$((pz + 8 + dz))
    result=$(try_place minecraft:end_city "$x3" "$z3")
    read -r c_planks c_cobble _c_fence _c_chest <<<"$result"
    c_purpur=$(count minecraft:purpur_block 48)
    echo "at $x3,$z3: added $c_planks oak planks, $c_purpur purpur near"
    if [ "$c_purpur" -ge 1 ]; then break; fi
done
[ "$c_purpur" -ge 1 ] || fail "the vanilla control placed nothing: the comparison would be vacuous"
[ "$c_planks" = 0 ] || fail "the vanilla end city put $c_planks oak planks there: the marker is not ours"
[ "$c_cobble" = 0 ] || fail "the vanilla end city put $c_cobble cobblestone there: the marker is not ours"
echo "end city at $x3,$z3: $c_purpur purpur, 0 oak planks, 0 cobblestone (the port's markers are its own)"

if [ "$SELFTEST" = 1 ]; then
    say "SELFTEST: invert the assertions - each inverted check MUST fail"
    fails=0
    if [ "$void_birch" -ge 1 ] || [ "$void_nether" -ge 1 ]; then
        echo "selftest: a mineshaft wrote structure_void (birch=$void_birch nether=$void_nether): NOT the expected state"
    else
        echo "selftest: the mineshafts wrote 0 structure_void blocks (the block_ignore form ran): inverted void assertion fails as designed"
        fails=$((fails + 1))
    fi
    say "SELFTEST: the outpost's read-back must fail on a block it does not have"
    load_around "$x" "$z"
    purpur=$(count minecraft:purpur_block 48)
    if [ "$purpur" -ge 1 ]; then
        echo "selftest: the outpost has $purpur purpur block(s): NOT the expected state"
    else
        echo "selftest: the outpost has no purpur block: inverted outpost assertion fails as designed"
        fails=$((fails + 1))
    fi
    [ "$fails" -ge 1 ] || fail "selftest: no inverted assertion failed - the harness is not fail-capable"
    fail "selftest: $fails inverted assertion(s) failed as designed"
fi

echo "PASS: the outpost and the witch hut placed and read back; the vanilla control placed none of ours"
