#!/usr/bin/env bash
# The Crusade's per-type gate (Crusade War Task 9, spec 7.2, CW25; cube_gate.sh's shape): the War Field (scenario crusade), one god type at a time in BOTH looks (DAY and
# NIGHT, Q6), then the six judged from the saved lines. A call runs ONE type and a second call judges; each foreground command stays under 10 minutes.
# usage: bash tools/dev/crusade_gate.sh --type=<type> [--with-none] [--save=<dir>] [--jobs=N] [--look=day|night] [--muster=capital] [--from-refs=FILE]    run one type's gate
#        bash tools/dev/crusade_gate.sh --judge=<dir>                                                                                          judge the six saved types
#   (from the project root; G= overrides Godot)
#   --type=<type>     ruin, death, veil, passage, decree or dominion: runs `gate.sh crusade --god=<type>:1 --extra='--dev-tree --look=<look>'` for each look -- that type's
#                     three play seeds in DAY and in NIGHT; with --with-none the three none runs of each look too (give it to one type only: a none run casts nothing)
#   --look=<look>     one look only (a call would pass 10 minutes with both under a load); the other look is a second call, saved beside it
#   --muster=capital  the Capital's capped host (50 v 150, CW25): printed and never judged (the lines are saved under crusade.<type>.<look>.capital.txt)
#   --save=<dir>      with --type: writes each look's gate lines to <dir>/crusade.<type>.<look>.txt
#   --judge=<dir>     runs nothing: reads <dir>/crusade.<type>.<look>.txt for the six types and both looks and prints the table wins/median/idle per type and look and
#                     `crusade_gate tier=1 pass=K/6 none_lost=K/6 median=S PASS|FAIL` (K: the types that PASSed in both looks). PASS iff every type's gate PASSed in each look (wins at least 2/3, idle at most 45 s),
#                     none_lost is 6/6 (3 seeds x 2 looks, some saved type ran --with-none in both looks) and the pooled median of every winning play run is 150-240 s (CW-P19, widened)
#                     (CW25). A missing file, or one whose gate line is not `route=god:<that type>`, is FAIL.
#   --from-refs=FILE  with --type: passed to gate.sh, which reads the runs from refs_check.sh's per-row lines and runs nothing (CI)
#   --jobs=N          passed to gate.sh (its default is 6 runs at once; 3 here, or 2 while another session runs Godot)
# A call with neither --type nor --judge is refused (exit 2). Exit 1 on FAIL.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
TYPES="ruin death veil passage decree dominion"
LOOKS="day night"
SCEN=crusade
TYPE=""; WITHNONE=0; SAVE=""; JUDGE=""; JOBS=""; FROM=""; ONELOOK=""; MUSTER=""
for a in "$@"; do case "$a" in
  --type=*) TYPE="${a#--type=}";;
  --with-none) WITHNONE=1;;
  --save=*) SAVE="${a#--save=}";;
  --judge=*) JUDGE="${a#--judge=}";;
  --jobs=*) JOBS="${a#--jobs=}";;
  --look=*) ONELOOK="${a#--look=}";;
  --muster=*) MUSTER="${a#--muster=}";;
  --from-refs=*) FROM="${a#--from-refs=}";;
  *) echo "crusade_gate.sh: unknown option $a" >&2; exit 2;;
esac; done
if [ -z "$TYPE" ] && [ -z "$JUDGE" ]; then
  echo "crusade_gate.sh: needs --type=<type> or --judge=<dir>; one type per call (both looks), then --judge (got neither)" >&2; exit 2
fi
if [ -n "$TYPE" ] && [ -n "$JUDGE" ]; then echo "crusade_gate.sh: --type and --judge are separate calls" >&2; exit 2; fi
if [ -n "$TYPE" ]; then
  case " $TYPES " in *" $TYPE "*) :;; *) echo "crusade_gate.sh: --type=$TYPE is not one of: $TYPES" >&2; exit 2;; esac
fi
if [ -n "$ONELOOK" ]; then
  case " $LOOKS " in *" $ONELOOK "*) :;; *) echo "crusade_gate.sh: --look=$ONELOOK is not one of: $LOOKS" >&2; exit 2;; esac
fi
if [ -n "$MUSTER" ] && [ "$MUSTER" != capital ]; then echo "crusade_gate.sh: --muster=$MUSTER is not capital" >&2; exit 2; fi
if [ -n "$SAVE" ] && [ -z "$TYPE" ]; then echo "crusade_gate.sh: --save only goes with --type" >&2; exit 2; fi
if [ "$WITHNONE" = 1 ] && [ -z "$TYPE" ]; then echo "crusade_gate.sh: --with-none only goes with --type" >&2; exit 2; fi

if [ -n "$TYPE" ]; then
  # --- run one type: its gate.sh call per look (the only ones in this script), nothing around them
  rc_all=0
  for look in ${ONELOOK:-$LOOKS}; do
    extra="--dev-tree --look=$look"
    [ -n "$MUSTER" ] && extra="$extra --muster=$MUSTER"
    args=("$SCEN" "--god=$TYPE:1" "--extra=$extra")
    [ "$WITHNONE" = 1 ] && args+=("--with-none")
    [ -n "$JOBS" ] && args+=("--jobs=$JOBS")
    [ -n "$FROM" ] && args+=("--from-refs=$FROM")
    OUT=$(mktemp)
    bash "$HERE/gate.sh" "${args[@]}" > "$OUT"
    rc=$?
    [ "$rc" -ne 0 ] && rc_all=1
    echo "== $TYPE $look${MUSTER:+ ($MUSTER muster, report only)}"
    cat "$OUT"
    if [ -n "$SAVE" ]; then
      mkdir -p "$SAVE" || { echo "crusade_gate.sh: could not make $SAVE" >&2; rm -f "$OUT"; exit 2; }
      cp "$OUT" "$SAVE/$SCEN.$TYPE.$look${MUSTER:+.$MUSTER}.txt" || { echo "crusade_gate.sh: could not write the saved lines" >&2; rm -f "$OUT"; exit 2; }
    fi
    rm -f "$OUT"
  done
  [ -n "$MUSTER" ] && exit 0  # a capital run is printed, never judged
  exit $rc_all
fi

# --- judge: runs nothing, reads the saved files
[ -d "$JUDGE" ] || { echo "crusade_gate.sh: --judge=$JUDGE is not a directory" >&2; exit 2; }
pass=0; none_lost=0; none_looks=0; times=""; allok=1
rows=""
for jt in $TYPES; do
  type_ok=1
  for look in $LOOKS; do
    f="$JUDGE/$SCEN.$jt.$look.txt"
    # the gate line must say route=god:<this type>: a file saved under the wrong name is not judged as another type
    line=$(grep -a "^gate $SCEN .*route=god:$jt " "$f" 2>/dev/null | tail -1)
    if [ -z "$line" ]; then
      allok=0; type_ok=0
      rows="$rows$(printf '%-9s %-6s %s' "$jt" "$look" "missing ($SCEN.$jt.$look.txt has no gate line with route=god:$jt) FAIL")"$'\n'
      continue
    fi
    wins=$(echo "$line" | grep -a -o 'wins=[0-9]*/3' | cut -d= -f2)
    med=$(echo "$line" | grep -a -o 'median=[^ ]*' | cut -d= -f2)
    idle=$(echo "$line" | grep -a -o 'idle_max=[^ ]*' | cut -d= -f2)
    verdict=$(echo "$line" | awk '{print $NF}')
    nl=$(echo "$line" | grep -a -o 'none_lost=[0-9]*/3' | cut -d= -f2)
    if [ -n "$nl" ]; then none_lost=$((none_lost + ${nl%%/*})); none_looks=$((none_looks + 1)); fi
    if [ "$verdict" != PASS ]; then allok=0; type_ok=0; fi
    t=$(grep -a "^$SCEN play seed=" "$f" | grep -a 'won=true' | grep -a -o 'time=[0-9.]*' | cut -d= -f2)
    times="$times $t"
    case "$med" in ""|*[!0-9]*) medshow="${med:--}";; *) medshow="${med}s";; esac
    rows="$rows$(printf '%-9s %-6s %s %s %ss %s' "$jt" "$look" "${wins:-?}" "$medshow" "${idle:-?}" "$verdict")"$'\n'
  done
  [ "$type_ok" = 1 ] && pass=$((pass + 1))
done
median="-"
if [ -n "$(echo $times)" ]; then
  median=$(echo $times | tr ' ' '\n' | sort -g | awk '{v[NR]=$1} END{ if (NR%2) printf "%.0f", v[(NR+1)/2]; else printf "%.0f", (v[NR/2]+v[NR/2+1])/2 }')
fi
echo "wins/median/idle   (crusade, tier 1, six types x DAY and NIGHT)"
printf '%s' "$rows"
# none_lost: every none run of both looks (3 seeds x 2 looks) lost; a look with no none run saved is not proven
[ "$none_looks" -ge 2 ] && [ "$none_lost" -eq $((none_looks * 3)) ] || allok=0
case "$median" in ""|-|*[!0-9]*) allok=0;; *) { [ "$median" -lt 150 ] || [ "$median" -gt 240 ]; } && allok=0;; esac
verdict=PASS; [ "$allok" = 1 ] || verdict=FAIL
echo "crusade_gate tier=1 pass=$pass/6 none_lost=$none_lost/$((none_looks * 3)) median=$median $verdict"
[ "$verdict" = PASS ]
