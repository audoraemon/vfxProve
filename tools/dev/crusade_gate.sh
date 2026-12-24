#!/usr/bin/env bash
# The Crusade's gate (Crusade War Task 9, spec 7.2, CW25; Crusade War 2 Task 10, spec 15, CW2-22; cube_gate.sh's shape): the War Field (scenario crusade), one god type at a
# time, then the types judged from the saved lines. A call runs ONE type and ONE set; each foreground command stays under 10 minutes (go through kak-tools/heavy.sh --slots=3).
# usage: bash tools/dev/crusade_gate.sh --type=<type> [--with-none] [--save=<dir>] [--jobs=N] [--look=day|night] [--level=N] [--commander=<id>]   run one type's set
#        bash tools/dev/crusade_gate.sh --type=ruin --haz [--save=<dir>] [--jobs=N]                                                             run the haz set (Z1)
#        bash tools/dev/crusade_gate.sh --judge=<dir> [--set=base|lv|cmd|cap|haz|all]                                                           judge the saved files
#   (from the project root; G= overrides Godot)
#   --type=<type>     ruin, death, veil, passage, decree or dominion: runs `gate.sh crusade --god=<type>:1 --extra='--dev-tree ...'`
#   Sets (a call is one of them):
#     base   (default: --level=1)  the type's three play seeds in DAY and in NIGHT (two gate.sh calls); with --with-none the three none runs of each look too.
#     lv     --level=N (2-7)       Halcyon's level N; DAY odd / NIGHT even; none = the same level with nothing cast.
#   (Crusade War 4, D1: no Deploy panel, no works bought and no position set: the pos, works and wall sets and --deploy / --works / --case=none_works are gone; the captains choose, D2.)
#   --look=<look>     base only: one look (the other look is a second call, saved beside it)
#   --muster=capital  with the base set: the Capital's host printed and never judged (saved under crusade.<type>.<look>.capital.txt); with --level=7 (Crusade War 4, Z1) the cap set:
#                     the Capital's great host at level 7, DAY odd / NIGHT even, with none, judged (saved as crusade.<type>.alt.cap.lv7.txt)
#   --haz             (Crusade War 4, Z1; --type=ruin only) the haz set: Ruin with its keys up to Tier 3 over a pit on the ford, DAY odd / NIGHT even: the play runs (act_ruin_haz) must
#                     win 3/3 and the three --case=solaris_once runs (one Solaris on the ford, then nothing) must lose 3/3 (saved together as crusade.ruin.haz.txt)
#   --save=<dir>      writes the gate lines to <dir>/crusade.<type>.<key>.txt, <key> = <look> (base) or alt[.cmd-<id>][.lv<N>] (alt = day odd / night even);
#   --judge=<dir>     runs nothing: reads the saved files and prints one line per set (--set, default all):
#                       crusade_gate set=base pass=K/6 none_lost=K/6 median=S drift=S PASS|FAIL   (both looks; PASS iff every type PASSes in each look, every none run lost, each look's saved, and the
#                                                                                              pooled median of the winning runs is 184 +-37: 147-221 s)
#                       crusade_gate set=lv:N pass=K/6 none_lost=K/3 median=S drift=S idle=S PASS|FAIL      (N = 2..7)
#                       crusade_gate set=cap pass=K/6 none_lost=K/3 median=S drift=S idle=S PASS|FAIL       (the Capital's great host at level 7)
#                         (lv, cap and cmd: the median and its distance from 184 s are printed, never judged: a level has no bound of its own)
#                       crusade_gate set=haz pass=K/3 once_lost=K/3 PASS|FAIL                        (Ruin over a pit: act_ruin_haz's wins, solaris_once's losses)
#                       crusade_gate set=all PASS|FAIL
#                     Every type's gate line must say route=god:<that type> (a file under another type's name is not judged); a missing file is FAIL.
#   --from-refs=FILE  with --type: passed to gate.sh, which reads the runs from refs_check.sh's per-row lines and runs nothing (CI)
#   --jobs=N          passed to gate.sh (its default is 6 runs at once; 3 here, or 2 while another session runs Godot)
#   --commander=<marshal|zealot|siege|hunter>  (CW3, default marshal) Halcyon's commander for the run (a run with a commander is the cmd set: saved as alt.cmd-<id>.lv<N>)
#   --veterans=N --named=K  (CW3) the muster brings N veterans, K of them named (the hunter set: --level=4 --commander=hunter --veterans=6 --named=3)
#   --bar=2|3         the wins a type needs per set (CW3 default 3; --bar=2 reproduces CW2's judge); passed to gate.sh --wins= and used again by --judge
#   --judge --set=cmd   the CW3 sets: cmd:zealot (level 1), cmd:siege (level 5), cmd:hunter (level 4); every set prints drift=<median-184>, and only the base set FAILs past
#                     +-MEDIAN_DRIFT (37): its pooled median must lie in 147-221 s (Crusade War 4, Z1)
# A call with neither --type nor --judge is refused (exit 2). Exit 1 on FAIL.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
TYPES="ruin death veil passage decree dominion"
LOOKS="day night"
SCEN=crusade
LVS="2 3 4 5 6 7"
MEDIAN_DRIFT=37; BASE_MEDIAN=184
CMD=""; VETS=""; NAMED=""; BAR=3
TYPE=""; WITHNONE=0; SAVE=""; JUDGE=""; JOBS=""; FROM=""; ONELOOK=""; MUSTER=""; LEVEL=1; SET=all; HAZ=0
for a in "$@"; do case "$a" in
  --type=*) TYPE="${a#--type=}";;
  --with-none) WITHNONE=1;;
  --haz) HAZ=1;;
  --save=*) SAVE="${a#--save=}";;
  --judge=*) JUDGE="${a#--judge=}";;
  --set=*) SET="${a#--set=}";;
  --jobs=*) JOBS="${a#--jobs=}";;
  --look=*) ONELOOK="${a#--look=}";;
  --muster=*) MUSTER="${a#--muster=}";;
  --level=*) LEVEL="${a#--level=}";;
  --commander=*) CMD="${a#--commander=}";;
  --veterans=*) VETS="${a#--veterans=}";;
  --named=*) NAMED="${a#--named=}";;
  --bar=*) BAR="${a#--bar=}";;
  --from-refs=*) FROM="${a#--from-refs=}";;
  *) echo "crusade_gate.sh: unknown option $a" >&2; exit 2;;
esac; done
if [ -z "$TYPE" ] && [ -z "$JUDGE" ]; then
  echo "crusade_gate.sh: needs --type=<type> or --judge=<dir>; one type and one set per call, then --judge (got none)" >&2; exit 2
fi
if [ -n "$TYPE" ] && [ -n "$JUDGE" ]; then echo "crusade_gate.sh: a run and --judge are separate calls" >&2; exit 2; fi
if [ -n "$TYPE" ]; then
  case " $TYPES " in *" $TYPE "*) :;; *) echo "crusade_gate.sh: --type=$TYPE is not one of: $TYPES" >&2; exit 2;; esac
fi
case "$LEVEL" in ""|*[!0-9]*) echo "crusade_gate.sh: --level=$LEVEL is not a number" >&2; exit 2;; esac
if [ "$LEVEL" -lt 1 ] || [ "$LEVEL" -gt 13 ]; then echo "crusade_gate.sh: --level=$LEVEL is not 1-13" >&2; exit 2; fi
if [ -n "$ONELOOK" ]; then
  case " $LOOKS " in *" $ONELOOK "*) :;; *) echo "crusade_gate.sh: --look=$ONELOOK is not one of: $LOOKS" >&2; exit 2;; esac
fi
if [ -n "$MUSTER" ] && [ "$MUSTER" != capital ]; then echo "crusade_gate.sh: --muster=$MUSTER is not capital" >&2; exit 2; fi
if [ -n "$MUSTER" ] && [ "$LEVEL" != 1 ] && [ "$LEVEL" != 7 ]; then echo "crusade_gate.sh: --muster=capital goes with the base set (level 1) or the cap set (--level=7), not --level=$LEVEL" >&2; exit 2; fi
if [ -n "$SAVE" ] && [ -z "$TYPE" ]; then echo "crusade_gate.sh: --save only goes with a run" >&2; exit 2; fi
if [ "$WITHNONE" = 1 ] && [ -z "$TYPE" ]; then echo "crusade_gate.sh: --with-none only goes with --type" >&2; exit 2; fi
case "$BAR" in 2|3) :;; *) echo "crusade_gate.sh: --bar=$BAR is not 2 or 3" >&2; exit 2;; esac
case "$CMD" in ""|marshal|zealot|siege|hunter) :;; *) echo "crusade_gate.sh: --commander=$CMD is not marshal, zealot, siege or hunter" >&2; exit 2;; esac
[ "$CMD" = marshal ] && CMD=""
case "$SET" in base|lv|cmd|cap|haz|all) :;; *) echo "crusade_gate.sh: --set=$SET is not base, lv, cmd, cap, haz or all" >&2; exit 2;; esac
if [ "$HAZ" = 1 ]; then
  [ "$TYPE" = ruin ] || { echo "crusade_gate.sh: --haz goes with --type=ruin" >&2; exit 2; }
  { [ "$LEVEL" = 1 ] && [ -z "$CMD" ] && [ -z "$MUSTER" ] && [ -z "$ONELOOK" ] && [ "$WITHNONE" = 0 ]; } || { echo "crusade_gate.sh: --haz takes no --level, --commander, --muster, --look or --with-none" >&2; exit 2; }
  # --- the haz set: the play runs with Ruin's keys up to Tier 3 (act_ruin_haz), then the three solaris_once runs; one file
  rc_all=0
  OUT=$(mktemp)
  for hc in play solaris_once; do
    args=("$SCEN" "--god=ruin:3" "--extra=--dev-tree" "--wins=3" "--look-alt")  # (the haz set is judged at 3/3 whatever --bar says)
    [ "$hc" = solaris_once ] && args+=("--case=solaris_once")
    [ -n "$JOBS" ] && args+=("--jobs=$JOBS")
    [ -n "$FROM" ] && args+=("--from-refs=$FROM")
    bash "$HERE/gate.sh" "${args[@]}" >> "$OUT" || rc_all=1
  done
  echo "== ruin haz"
  cat "$OUT"
  if [ -n "$SAVE" ]; then
    mkdir -p "$SAVE" && cp "$OUT" "$SAVE/$SCEN.ruin.haz.txt" || { echo "crusade_gate.sh: could not write the saved lines" >&2; rm -f "$OUT"; exit 2; }
  fi
  rm -f "$OUT"
  exit $rc_all
fi

if [ -n "$TYPE" ]; then
  # --- run one type: its gate.sh call per look (base) or one alt-look call (a position or a level), nothing around them
  rc_all=0
  if [ "$LEVEL" = 1 ] && [ -z "$CMD" ]; then
    runs="${ONELOOK:-$LOOKS}"
  else
    [ -n "$ONELOOK" ] && { echo "crusade_gate.sh: --look is for the base set (a level set plays day odd / night even)" >&2; exit 2; }
    [ -n "$MUSTER" ] && [ -n "$CMD" ] && { echo "crusade_gate.sh: --muster=capital goes with the base set or --level=7 (no --commander)" >&2; exit 2; }
    runs="alt"
    key="alt"
    [ -n "$MUSTER" ] && key="$key.cap"
    [ -n "$CMD" ] && key="$key.cmd-$CMD"
    { [ "$LEVEL" -gt 1 ] || [ -n "$CMD" ]; } && key="$key.lv$LEVEL"
  fi
  for look in $runs; do
    extra="--dev-tree"
    if [ "$look" = alt ]; then
      [ "$LEVEL" -gt 1 ] && extra="$extra --crusade-level=$LEVEL"
      [ -n "$CMD" ] && extra="$extra --commander=$CMD"
      [ -n "$VETS" ] && extra="$extra --veterans=$VETS"
      [ -n "$NAMED" ] && extra="$extra --named=$NAMED"
    else
      extra="$extra --look=$look"
    fi
    [ -n "$MUSTER" ] && extra="$extra --muster=$MUSTER"
    args=("$SCEN" "--god=$TYPE:1" "--extra=$extra" "--wins=$BAR")
    [ "$look" = alt ] && args+=("--look-alt")
    [ "$WITHNONE" = 1 ] && args+=("--with-none")
    [ -n "$JOBS" ] && args+=("--jobs=$JOBS")
    [ -n "$FROM" ] && args+=("--from-refs=$FROM")
    OUT=$(mktemp)
    bash "$HERE/gate.sh" "${args[@]}" > "$OUT"
    rc=$?
    [ "$rc" -ne 0 ] && rc_all=1
    echo "== $TYPE ${key:-$look}${MUSTER:+ ($MUSTER muster, report only)}"
    cat "$OUT"
    if [ -n "$SAVE" ]; then
      mkdir -p "$SAVE" || { echo "crusade_gate.sh: could not make $SAVE" >&2; rm -f "$OUT"; exit 2; }
      sfx=""; [ -n "$MUSTER" ] && [ -z "${key:-}" ] && sfx=".$MUSTER"  # (a base capital run keeps its .capital name; the cap set's key says it)
      cp "$OUT" "$SAVE/$SCEN.$TYPE.${key:-$look}$sfx.txt" || { echo "crusade_gate.sh: could not write the saved lines" >&2; rm -f "$OUT"; exit 2; }
    fi
    rm -f "$OUT"
  done
  [ -n "$MUSTER" ] && [ "$runs" != alt ] && exit 0  # a base capital run is printed, never judged (the cap set's is)
  exit $rc_all
fi

# --- judge: runs nothing, reads the saved files
[ -d "$JUDGE" ] || { echo "crusade_gate.sh: --judge=$JUDGE is not a directory" >&2; exit 2; }

# judge_set <label> <keys> <none_per_set> <judge_median 0|1>: the six types' files crusade.<type>.<key>.txt for each key; prints the table and the set's line; sets SET_OK (1/0)
judge_set() {
  local label="$1" keys="$2" judge_median="$3"
  local pass=0 none_lost=0 none_files=0 none_keys=" " times="" allok=1 rows="" idle_all=0
  local jt key f line wins med idle verdict nl t medshow type_ok
  for jt in $TYPES; do
    type_ok=1
    for key in $keys; do
      f="$JUDGE/$SCEN.$jt.$key.txt"
      # the gate line must say route=god:<this type>: a file saved under the wrong name is not judged as another type
      line=$(grep -a "^gate $SCEN .*route=god:$jt " "$f" 2>/dev/null | tail -1)
      if [ -z "$line" ]; then
        allok=0; type_ok=0
        rows="$rows$(printf '%-9s %-14s %s' "$jt" "$key" "missing ($SCEN.$jt.$key.txt has no gate line with route=god:$jt) FAIL")"$'\n'
        continue
      fi
      wins=$(echo "$line" | grep -a -o 'wins=[0-9]*/3' | cut -d= -f2)
      med=$(echo "$line" | grep -a -o 'median=[^ ]*' | cut -d= -f2)
      idle=$(echo "$line" | grep -a -o 'idle_max=[^ ]*' | cut -d= -f2)
      verdict=$(echo "$line" | awk '{print $NF}')
      nl=$(echo "$line" | grep -a -o 'none_lost=[0-9]*/3' | cut -d= -f2)
      if [ -n "$nl" ]; then none_lost=$((none_lost + ${nl%%/*})); none_files=$((none_files + 1)); none_keys="$none_keys$key "; fi
      # the bar is the judge's: a saved line that failed only for its 2/3 passes at --bar=2 (idle and the rest still judged)
      if [ "$verdict" != PASS ] && [ "$BAR" = 2 ] && [ "${wins%%/*}" = 2 ] && [ -n "$idle" ] && ! awk -v a="$idle" 'BEGIN{exit !(a>45)}'; then verdict=PASS; fi
      if [ "${wins%%/*}" -lt "$BAR" ] 2>/dev/null; then verdict=FAIL; fi
      if [ "$verdict" != PASS ]; then allok=0; type_ok=0; fi
      case "$idle" in ""|*[!0-9.]*) :;; *) idle_all=$(awk -v a="$idle_all" -v b="$idle" 'BEGIN{print (b>a)?b:a}');; esac
      t=$(grep -a "^$SCEN play seed=" "$f" | grep -a 'won=true' | grep -a -o 'time=[0-9.]*' | cut -d= -f2)
      times="$times $t"
      case "$med" in ""|*[!0-9]*) medshow="${med:--}";; *) medshow="${med}s";; esac
      rows="$rows$(printf '%-9s %-14s %s %s %ss %s' "$jt" "$key" "${wins:-?}" "$medshow" "${idle:-?}" "$verdict")"$'\n'
    done
    [ "$type_ok" = 1 ] && pass=$((pass + 1))
  done
  local median="-"
  if [ -n "$(echo $times)" ]; then
    median=$(echo $times | tr ' ' '\n' | sort -g | awk '{v[NR]=$1} END{ if (NR%2) printf "%.0f", v[(NR+1)/2]; else printf "%.0f", (v[NR/2]+v[NR/2+1])/2 }')
  fi
  echo "wins/median/idle   ($label)"
  printf '%s' "$rows"
  # none_lost: every none run saved lost, and each of the set's keys (base: both looks; others: one) has a file with none runs (Crusade War 4, Z2: two DAY files do not prove NIGHT)
  [ "$none_files" -gt 0 ] && [ "$none_lost" -eq $((none_files * 3)) ] || allok=0
  for key in $keys; do
    case "$none_keys" in *" $key "*) :;; *) allok=0; echo "no none runs saved for $key: doing nothing is not proven there";; esac
  done
  # the median's distance from BASE_MEDIAN: printed for every set, judged for the base set alone (judge_median)
  local drift="-"
  case "$median" in ""|-|*[!0-9]*) [ "$judge_median" = 1 ] && allok=0;; *)
    drift=$((median - BASE_MEDIAN))
    [ "$judge_median" = 1 ] && { [ "$drift" -gt "$MEDIAN_DRIFT" ] || [ "$drift" -lt "-$MEDIAN_DRIFT" ]; } && allok=0;;
  esac
  SET_OK=$allok
  local v=PASS; [ "$allok" = 1 ] || v=FAIL
  if [ "$label" = base ]; then
    echo "crusade_gate set=base pass=$pass/6 none_lost=$none_lost/$((none_files * 3)) median=$median drift=$drift $v"
  else
    echo "crusade_gate set=$label pass=$pass/6 none_lost=$none_lost/$((none_files * 3)) median=$median drift=$drift idle=$idle_all $v"
  fi
}

all_ok=1
run_set() { # a judged set; SET_OK comes back
  "$@"
  [ "$SET_OK" = 1 ] || all_ok=0
}
SET_OK=1
case "$SET" in base|all) run_set judge_set base "$LOOKS" 1;; esac
case "$SET" in lv|all) for n in $LVS; do run_set judge_set "lv:$n" "alt.lv$n" 0; done;; esac
case "$SET" in cmd|all)
  run_set judge_set cmd:zealot "alt.cmd-zealot.lv1" 0
  run_set judge_set cmd:siege "alt.cmd-siege.lv5" 0
  run_set judge_set cmd:hunter "alt.cmd-hunter.lv4" 0;;
esac
case "$SET" in cap|all) run_set judge_set cap "alt.cap.lv7" 0;; esac
# judge_haz: crusade.ruin.haz.txt holds act_ruin_haz's gate line (route=god:ruin, wins) and solaris_once's (case=solaris_once lost=K/3); sets SET_OK
judge_haz() {
  local f="$JUDGE/$SCEN.ruin.haz.txt" pl ol wins lost ok=1
  pl=$(grep -a "^gate $SCEN .*route=god:ruin " "$f" 2>/dev/null | tail -1)
  ol=$(grep -a "^gate $SCEN case=solaris_once " "$f" 2>/dev/null | tail -1)
  wins=$(echo "$pl" | grep -a -o 'wins=[0-9]*/3' | cut -d= -f2)
  lost=$(echo "$ol" | grep -a -o 'lost=[0-9]*/3' | cut -d= -f2)
  echo "haz      play ${wins:-missing} $(echo "$pl" | grep -a -o 'median=[^ ]*') $(echo "$pl" | grep -a -o 'idle_max=[^ ]*') ${pl##* }; solaris_once lost ${lost:-missing}"
  { [ -n "$wins" ] && [ "${wins%%/*}" = 3 ] && [ "${pl##* }" = PASS ]; } || ok=0  # (3/3 whatever --bar says: act_ruin_haz must win every seed)
  { [ -n "$lost" ] && [ "${lost%%/*}" = 3 ]; } || ok=0
  SET_OK=$ok
  local v=PASS; [ "$ok" = 1 ] || v=FAIL
  echo "crusade_gate set=haz pass=${wins:-0/3} once_lost=${lost:-0/3} $v"
}
case "$SET" in haz|all) run_set judge_haz;; esac
if [ "$SET" = all ]; then
  if [ "$all_ok" = 1 ]; then echo "crusade_gate set=all PASS"; else echo "crusade_gate set=all FAIL"; fi
fi
[ "$all_ok" = 1 ]
