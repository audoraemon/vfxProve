#!/usr/bin/env bash
# The Tier 1 per-type gate over all 30 pairs (god T1R Task 7, rulings D5): each of the five Tier 1 missions x each of the six god types, the
# type playing only its own two Tier 1 powers at level 1 (gate.sh --god=<type>:1). Prints every pair's gate, a 6 x 5 table of wins/median/idle,
# and a last line `god_gate tier=1[ city=<id>] pass=K/N none_lost=M/P PASS|FAIL` (exit 1 on FAIL).
# usage: bash tools/dev/god_gate.sh [--tier=1] [--city=<id>] [--only=<scenario>] [--type=<type>] [--board] [--jobs=N]   (from the project root; G= overrides Godot)
#   --board            every pair plays the board version (gate.sh --board); The Warning always does
#   --only=<scenario>  one mission only (its six pairs: pass=6/6 none_lost=1/1 on a clean run); a full run is 5 calls of this, each under 10 minutes
#   --type=<type>      one god type only (CI runs the pairs side by side); the none check still rides on ruin's pair, so --type=ruin runs it and
#                      any other type prints none_lost=0/0; the last line then reads `god_gate tier=1 type=<type> ...`
#   --from-refs=FILE   passed to gate.sh: every run read from refs_check.sh's per-row lines, nothing run (CI derives the gates from its references)
#   --jobs=N           passed to gate.sh (its default is 6 runs at once; use 2 when another session runs Godot)
# Binding in Aldermere (D5, D10): wins >= 2/3 (3/3 on the board) and idle <= 45 s on every pair; the median is printed, never judged. The Capital (--city=capital)
# is reported: its table and line print, and the verdict is informational (Tier 1 in the Capital is dev-only), but PASS/FAIL is still honest.
# Markers (Tier 1 rework G3): each policy file tools/dev/routes/god_t1/<s>.gd may say `const BOARD := true` (that mission's pairs play the
# board version, judged at wins 3/3, the W-R5 bar, and the idle limit is the default 45) and `const IDLE_MAX := {"death": 60}` (a per-type
# idle allowance in seconds, read only off the board). The Warning always plays its board.
# Tier 2 (--tier=2, preflight S17): the missions are god_t2.gd's SCENARIOS (omens, feud, mask, usurper, trial), each pair plays `--god=<type>:2 --wins=3` (the Tier 1 + 2 keys; policies in
# routes/god_t2), and a pair passes when its gate passes (wins 3/3, idle <= 45 s). The median is printed, never judged (the user 2026-12-03:
# the fast pace is fine; the 180-240 s bar of preflight S17 is dropped). The line reads `god_gate tier=2 pass=K/N none_lost=M/P PASS|FAIL`.
#   --layout=<i>       (Tier 2 only) every gate.sh call plays the mission's LAYOUTS[i], not the seed's draw
#   --look=night       (Tier 2 only) every gate.sh call plays the night look; the last line then carries ` look=night`
#   --only=<scenario>  with no --tier, a Tier 2 scenario (omens, feud, mask, usurper, trial: god_t2.gd's SCENARIOS) implies --tier=2 (S4: stage.sh)
#   --one-power        (Tier 2 only, preflight B6) for each type and each key of GodTree.keys_for(type, 2), one gate with --only-power=<key> (the bot casts
#                      that key alone). A pair passes only when all three play runs printed a result line with won=false (a crash, a missing line or a
#                      refusal is a FAIL, not a loss; gate.sh's own verdict, its idle in particular, is ignored). Last line:
#                      `god_gate tier=2 one_power_lost=K/24 PASS|FAIL`.
# The none check (doing nothing must lose 3/3) runs once per mission, on the first god type's pair (--with-none), since a none run casts nothing.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
TIER=""; CITY=""; ONLY=""; JOBS=""; BOARD=""; ONEPOWER=""; TYPE=""; LAYOUT=""; LOOK=""; FROM=""
for a in "$@"; do case "$a" in
  --tier=*) TIER="${a#--tier=}";;
  --city=*) CITY="${a#--city=}";;
  --only=*) ONLY="${a#--only=}";;
  --jobs=*) JOBS="${a#--jobs=}";;
  --type=*) TYPE="${a#--type=}";;
  --layout=*) LAYOUT="${a#--layout=}";;
  --look=night) LOOK=night;;
  --from-refs=*) FROM="${a#--from-refs=}";;
  --board) BOARD=1;;
  --one-power) ONEPOWER=1;;
  *) echo "god_gate.sh: unknown option $a" >&2; exit 2;;
esac; done
# S4: stage.sh runs `god_gate.sh --only=<s>` with no --tier. A scenario named in god_t2.gd's SCENARIOS is a Tier 2 mission: --tier=2 is implied.
T2SCEN=$(tr '\n' ' ' < "$HERE/routes/god_t2.gd" | grep -a -o 'const SCENARIOS := \[[^]]*\]' | grep -a -o '"[a-z_0-9]*"' | tr -d '"' | tr '\n' ' ')
if [ -z "$TIER" ]; then
  TIER=1
  [ -n "$ONLY" ] && case " $T2SCEN " in *" $ONLY "*) TIER=2;; esac
fi
case "$TIER" in 1|2) ;; *) echo "god_gate.sh: only --tier=1 and --tier=2 are built" >&2; exit 2;; esac
[ -n "$ONEPOWER" ] && [ "$TIER" != 2 ] && { echo "god_gate.sh: --one-power is a --tier=2 mode" >&2; exit 2; }
SCENARIOS="warning tax harvest lamb prayers"
[ "$TIER" = 2 ] && SCENARIOS="${T2SCEN% }"
[ "$TIER" != 2 ] && [ -n "$LAYOUT$LOOK" ] && { echo "god_gate.sh: --layout and --look=night are --tier=2 options" >&2; exit 2; }
TYPES="ruin death veil passage decree dominion"
if [ -n "$ONLY" ]; then
  case " $SCENARIOS " in *" $ONLY "*) SCENARIOS="$ONLY";; *) echo "god_gate.sh: --only=$ONLY is not one of: $SCENARIOS" >&2; exit 2;; esac
fi
FIRST=${TYPES%% *}
if [ -n "$TYPE" ]; then
  case " $TYPES " in *" $TYPE "*) TYPES="$TYPE";; *) echo "god_gate.sh: --type=$TYPE is not one of: $TYPES" >&2; exit 2;; esac
fi
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
POL="$HERE/routes/god_t$TIER"
# marker_board <scenario>: the policy file says `const BOARD := true`. idle_of <scenario> <type>: its IDLE_MAX seconds for the type, or "".
marker_board() { grep -q '^const BOARD := true' "$POL/$1.gd" 2>/dev/null; }
idle_of() { grep -a '^const IDLE_MAX :=' "$POL/$1.gd" 2>/dev/null | grep -a -o "\"$2\": *[0-9]*" | grep -a -o '[0-9]*$' | head -1; }
if [ -n "$ONEPOWER" ]; then
  G=${G:-/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe}
  ( cd "$HERE/../.." && "$G" --headless --path . -s tools/dev/god_keys.gd -- --tier=2 2>&1 | grep -a '^GODKEYS ' ) > "$T/keys"
  lost=0; total=0; dead=""
  NEEDS_DEAD=$(grep -a '^const NEEDS_DEAD' "$HERE/routes/god_t2.gd" | grep -a -o '"[a-z]*"' | tr -d '"' | tr '\n' ' ')
  # Mission Cards §8: a family played at a tier (god_t2.gd AT_TIERS) has no one-power bot of its own; the check skips it.
  AT_T=$(tr '\n' ' ' < "$HERE/routes/god_t2.gd" | grep -a -o 'const AT_TIERS := {[^}]*}' | grep -a -o '"[a-z_0-9]*":' | tr -d '":' | tr '\n' ' ')
  OPS=""
  for s in $SCENARIOS; do case " $AT_T " in *" $s "*) ;; *) OPS="$OPS $s";; esac; done
  for s in $OPS; do
    while read -r _ type keys; do
      for key in $keys; do
        args=("$s" "--god=$type:2" "--only-power=$key")
        [ -n "$CITY" ] && args+=("--city=$CITY")
        [ -n "$JOBS" ] && args+=("--jobs=$JOBS")
        [ -n "$LAYOUT" ] && args+=("--layout=$LAYOUT")
        [ -n "$LOOK" ] && args+=("--look=night")
        bash "$HERE/gate.sh" "${args[@]}" > "$T/out" 2> "$T/err"
        cat "$T/out"; cat "$T/err" >&2
        # Lost = three play lines, every one with a printed result: won=false (a missing line prints won=?, a refusal prints none: both FAIL).
        nl=$(grep -a -c "^$s play seed=[0-9]* won=false " "$T/out")
        # Review I1: a bot that never cast loses trivially. Every key but the NEEDS_DEAD ones (no body to work on alone) must show casts>=1 in each run.
        nc=$(grep -a "^$s play seed=[0-9]* won=false " "$T/out" | grep -a -c ' casts=[1-9]')
        total=$((total + 1))
        case " $NEEDS_DEAD " in *" $key "*) nc=3; dead="$dead $key";; esac
        if [ "$nl" = 3 ] && [ "$nc" = 3 ] && ! grep -a -q "refused" "$T/err"; then lost=$((lost + 1)); echo "one_power $type $key lost 3/3"
        else echo "one_power $type $key NOT LOST ($nl/3 lost lines, $nc/3 with a cast)"; fi
      done
    done < "$T/keys"
  done
  verdict=PASS; want=$((24 * $(echo $OPS | wc -w)))
  { [ "$lost" = "$total" ] && [ "$total" = "$want" ]; } || verdict=FAIL
  echo "god_gate tier=2 one_power_lost=$lost/$total${LOOK:+ look=night}${dead:+ uncastable_alone=$(echo $dead | tr ' ' ',')} $verdict"
  [ "$verdict" = PASS ]
  exit
fi
pass=0; total=0; none_ok=0; none_total=0; allok=1
for s in $SCENARIOS; do
  for type in $TYPES; do
    args=("$s" "--god=$type:$TIER")
    onboard=""
    { [ "$s" = warning ] || [ -n "$BOARD" ] || marker_board "$s"; } && onboard=1
    [ -n "$onboard" ] && args+=("--board" "--wins=3")
    [ "$TIER" = 2 ] && args+=("--wins=3")
    [ -n "$CITY" ] && args+=("--city=$CITY")
    [ -n "$JOBS" ] && args+=("--jobs=$JOBS")
    [ -n "$LAYOUT" ] && args+=("--layout=$LAYOUT")
    [ -n "$LOOK" ] && args+=("--look=night")
    [ -n "$FROM" ] && args+=("--from-refs=$FROM")
    [ "$type" = "$FIRST" ] && args+=("--with-none")
    # A per-type idle allowance (the user's no-wait limit, 60 s at most) is the policy file's IDLE_MAX, off the board only: Prayers x Death (D34),
    # Prayers x Passage (D40) and Lamb x Death (D46). Every other pair, and every board pair, keeps the default 45 s.
    if [ -z "$onboard" ]; then idle=$(idle_of "$s" "$type"); [ -n "$idle" ] && args+=("--idle-max=$idle"); fi
    bash "$HERE/gate.sh" "${args[@]}" > "$T/out" 2> "$T/err"
    cat "$T/out"; cat "$T/err" >&2
    line=$(grep -a "^gate " "$T/out" | tail -1)
    wins=$(echo "$line" | grep -a -o 'wins=[0-9]*/3' | cut -d= -f2)
    med=$(echo "$line" | grep -a -o 'median=[^ ]*' | cut -d= -f2)
    idle=$(echo "$line" | grep -a -o 'idle_max=[^ ]*' | cut -d= -f2)
    verdict=$(echo "$line" | awk '{print $NF}')
    total=$((total + 1))
    if [ "$verdict" = PASS ]; then pass=$((pass + 1)); else allok=0; fi
    if [ "$type" = "$FIRST" ]; then
      none_total=$((none_total + 1))
      nl=$(echo "$line" | grep -a -o 'none_lost=[0-9]*/3' | cut -d= -f2)
      [ "$nl" = "3/3" ] && none_ok=$((none_ok + 1)) || allok=0
    fi
    echo "${wins:-?} ${med:-?}s ${idle:-?}s" > "$T/cell.$s.$type"
  done
done
echo
printf '%-17s' "wins/median/idle"
for s in $SCENARIOS; do printf ' | %-16s' "$s"; done; echo
for type in $TYPES; do
  printf '%-17s' "$type"
  for s in $SCENARIOS; do printf ' | %-16s' "$(cat "$T/cell.$s.$type")"; done; echo
done
verdict=PASS; [ "$allok" = 1 ] || verdict=FAIL
echo "god_gate tier=$TIER${CITY:+ city=$CITY}${TYPE:+ type=$TYPE}${BOARD:+ board}${LOOK:+ look=night} pass=$pass/$total none_lost=$none_ok/$none_total $verdict"
[ "$verdict" = PASS ]
