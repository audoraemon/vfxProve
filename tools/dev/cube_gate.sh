#!/usr/bin/env bash
# The Cube's per-type gate (Cube Awaken Task 12, spec §7.4, §12; hunt_gate.sh's shape): one chamber (the Sapling, cube_t1, by default), one god type at a time, then the six judged from the
# saved lines. The Cube's 21 runs (3 none + 6 types x 3 play seeds) do not fit one foreground command, so a call runs ONE type and a second call judges; each foreground
# command stays under 10 minutes.
# usage: bash tools/dev/cube_gate.sh --type=<type> [--with-none] [--save=<dir>] [--jobs=N] [--from-refs=FILE]    run one type's gate
#        bash tools/dev/cube_gate.sh --judge=<dir>                                                              judge the six saved types
#        (either form takes --chamber=<id>: cube_t1 (default), cube_t2, cube_t3 or cube_t4; any other is refused, exit 2)
#   --chamber=<id>    the chamber played: its tier N is the number in the id, its runs `--god=<type>:N`, its files <id>.<type>.txt
#   (from the project root; G= overrides Godot)
#   --type=<type>     ruin, death, veil, passage, decree or dominion: runs `gate.sh <chamber> --god=<type>:N --extra='--dev-tree'` -- that type's three play seeds;
#                     with --with-none the three none runs too (give it to one type only: a none run casts nothing)
#   --save=<dir>      with --type: writes the type's gate lines (the per-run lines and the `gate ...` line) to <dir>/<chamber>.<type>.txt
#   --judge=<dir>     runs nothing: reads <dir>/<chamber>.<type>.txt for the six types and prints the 6-row table wins/median/idle and
#                     `cube_gate tier=N pass=K/6 none_lost=K/3 median=S PASS|FAIL`. PASS iff every type's gate PASSed (wins at least 2/3, idle at most 45 s) and none_lost is
#                     3/3 (some saved type ran --with-none). The pooled median of every winning play run is printed and never judged (the Sapling cannot ripen before 3:30,
#                     spec §5.3, rulings R0), as a type's own median is. A missing type file, or one whose gate line is not `route=god:<that type>`, is FAIL.
#   --from-refs=FILE  with --type: passed to gate.sh, which reads the runs from refs_check.sh's per-row lines and runs nothing (CI)
#   --jobs=N          passed to gate.sh (its default is 6 runs at once; 3 here, or 2 while another session runs Godot)
# A call with neither --type nor --judge is refused (exit 2). Exit 1 on FAIL.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
TYPES="ruin death veil passage decree dominion"
SCEN=cube_t1
TYPE=""; WITHNONE=0; SAVE=""; JUDGE=""; JOBS=""; FROM=""
for a in "$@"; do case "$a" in
  --chamber=*) SCEN="${a#--chamber=}";;
  --type=*) TYPE="${a#--type=}";;
  --with-none) WITHNONE=1;;
  --save=*) SAVE="${a#--save=}";;
  --judge=*) JUDGE="${a#--judge=}";;
  --jobs=*) JOBS="${a#--jobs=}";;
  --from-refs=*) FROM="${a#--from-refs=}";;
  *) echo "cube_gate.sh: unknown option $a" >&2; exit 2;;
esac; done
case "$SCEN" in cube_t1|cube_t2|cube_t3|cube_t4) :;; *) echo "cube_gate.sh: --chamber=$SCEN is not one of: cube_t1 cube_t2 cube_t3 cube_t4" >&2; exit 2;; esac
TIER=${SCEN#cube_t}
if [ -z "$TYPE" ] && [ -z "$JUDGE" ]; then
  echo "cube_gate.sh: needs --type=<type> or --judge=<dir>; the Cube's 21 runs are one type per call, then --judge (got neither)" >&2; exit 2
fi
if [ -n "$TYPE" ] && [ -n "$JUDGE" ]; then echo "cube_gate.sh: --type and --judge are separate calls" >&2; exit 2; fi
if [ -n "$TYPE" ]; then
  case " $TYPES " in *" $TYPE "*) :;; *) echo "cube_gate.sh: --type=$TYPE is not one of: $TYPES" >&2; exit 2;; esac
fi
if [ -n "$SAVE" ] && [ -z "$TYPE" ]; then echo "cube_gate.sh: --save only goes with --type" >&2; exit 2; fi
if [ "$WITHNONE" = 1 ] && [ -z "$TYPE" ]; then echo "cube_gate.sh: --with-none only goes with --type" >&2; exit 2; fi

if [ -n "$TYPE" ]; then
  # --- run one type: its gate.sh call (the only one in this script), nothing around it
  args=("$SCEN" "--god=$TYPE:$TIER" "--extra=--dev-tree")
  [ "$WITHNONE" = 1 ] && args+=("--with-none")
  [ -n "$JOBS" ] && args+=("--jobs=$JOBS")
  [ -n "$FROM" ] && args+=("--from-refs=$FROM")
  OUT=$(mktemp)
  trap 'rm -f "$OUT"' EXIT
  bash "$HERE/gate.sh" "${args[@]}" > "$OUT"
  rc=$?
  cat "$OUT"
  if [ -n "$SAVE" ]; then
    mkdir -p "$SAVE" && cp "$OUT" "$SAVE/$SCEN.$TYPE.txt" || { echo "cube_gate.sh: could not write $SAVE/$SCEN.$TYPE.txt" >&2; exit 2; }
  fi
  exit $rc
fi

# --- judge: runs nothing, reads the saved files
[ -d "$JUDGE" ] || { echo "cube_gate.sh: --judge=$JUDGE is not a directory" >&2; exit 2; }
pass=0; none_lost=""; times=""; allok=1
rows=""
for jt in $TYPES; do
  f="$JUDGE/$SCEN.$jt.txt"
  # the gate line must say route=god:<this type>: a file saved under the wrong name is not judged as another type
  line=$(grep -a "^gate $SCEN .*route=god:$jt " "$f" 2>/dev/null | tail -1)
  if [ -z "$line" ]; then
    allok=0
    rows="$rows$(printf '%-9s %s' "$jt" "missing ($SCEN.$jt.txt has no gate line with route=god:$jt) FAIL")"$'\n'
    continue
  fi
  wins=$(echo "$line" | grep -a -o 'wins=[0-9]*/3' | cut -d= -f2)
  med=$(echo "$line" | grep -a -o 'median=[^ ]*' | cut -d= -f2)
  idle=$(echo "$line" | grep -a -o 'idle_max=[^ ]*' | cut -d= -f2)
  verdict=$(echo "$line" | awk '{print $NF}')
  nl=$(echo "$line" | grep -a -o 'none_lost=[0-9]*/3' | cut -d= -f2)
  [ -n "$nl" ] && none_lost="$nl"
  if [ "$verdict" = PASS ]; then pass=$((pass + 1)); else allok=0; fi
  t=$(grep -a "^$SCEN play seed=" "$f" | grep -a 'won=true' | grep -a -o 'time=[0-9.]*' | cut -d= -f2)
  times="$times $t"
  case "$med" in ""|*[!0-9]*) medshow="${med:--}";; *) medshow="${med}s";; esac
  rows="$rows$(printf '%-9s %s %s %ss %s' "$jt" "${wins:-?}" "$medshow" "${idle:-?}" "$verdict")"$'\n'
done
median="-"
if [ -n "$(echo $times)" ]; then
  median=$(echo $times | tr ' ' '\n' | sort -g | awk '{v[NR]=$1} END{ if (NR%2) printf "%.0f", v[(NR+1)/2]; else printf "%.0f", (v[NR/2]+v[NR/2+1])/2 }')
fi
echo "wins/median/idle   ($SCEN, tier $TIER)"
printf '%s' "$rows"
[ "$none_lost" = "3/3" ] || allok=0
verdict=PASS; [ "$allok" = 1 ] || verdict=FAIL
echo "cube_gate tier=$TIER pass=$pass/6 none_lost=${none_lost:-?/3} median=$median $verdict"
[ "$verdict" = PASS ]
