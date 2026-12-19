#!/usr/bin/env bash
# The Crusade's gate (Crusade War Task 9, spec 7.2, CW25; Crusade War 2 Task 10, spec 15, CW2-22; cube_gate.sh's shape): the War Field (scenario crusade), one god type at a
# time, then the types judged from the saved lines. A call runs ONE type and ONE set; each foreground command stays under 10 minutes (go through kak-tools/heavy.sh --slots=3).
# usage: bash tools/dev/crusade_gate.sh --type=<type> [--with-none] [--save=<dir>] [--jobs=N] [--look=day|night] [--deploy=<gate|ford|hill|auto>] [--level=N]   run one type's set
#        bash tools/dev/crusade_gate.sh --case=none_works --deploy=<gate|ford|hill> [--save=<dir>] [--jobs=N]                                                       run the anti-goal at a position
#        bash tools/dev/crusade_gate.sh --judge=<dir> [--set=base|pos|works|lv|all]                                                                                  judge the saved files
#   (from the project root; G= overrides Godot)
#   --type=<type>     ruin, death, veil, passage, decree or dominion: runs `gate.sh crusade --god=<type>:1 --extra='--dev-tree ...'`
#   Sets (a call is one of them):
#     base   (default: --deploy=gate, --level=1)  the type's three play seeds in DAY and in NIGHT (two gate.sh calls) on the default deploy; with --with-none the three none runs of each look too.
#     pos    --deploy=ford | hill                 level 1, the position forced and the type's own works (deploy_for) bought; DAY on odd seeds, NIGHT on even (CW2-22); none = that position, no works.
#     lv     --deploy=auto --level=N (2-7)        the type's whole scripted deploy (position and works) at Halcyon's level N; DAY odd / NIGHT even; none = the default deploy at level N.
#     works  --case=none_works --deploy=<position>  the none_works anti-goal (every work bought, nothing cast) at one position, three seeds; they must all lose.
#   --look=<look>     base only: one look (the other look is a second call, saved beside it)
#   --muster=capital  base only: the Capital's capped host (50 v 150, CW25): printed and never judged (saved under crusade.<type>.<look>.capital.txt)
#   --save=<dir>      writes the gate lines to <dir>/crusade.<type>.<key>.txt, <key> = <look> (base) or alt[.<deploy>][.lv<N>] (alt = day odd / night even);
#                     none_works: <dir>/crusade.noneworks.<deploy>.txt
#   --judge=<dir>     runs nothing: reads the saved files and prints one line per set (--set, default all):
#                       crusade_gate set=base pass=K/6 none_lost=K/6 median=S PASS|FAIL        (both looks; PASS iff every type PASSes in each look, none lost 6/6, pooled median of the winning runs 150-240 s)
#                       (CW3 fix wave: also pos:ford:lv5, pos:hill:lv5, pos:ford:siege, pos:hill:siege = --deploy=ford|hill --level=5 [--commander=siege], one with --with-none)
#                       crusade_gate set=pos:ford pass=K/6 none_lost=K/3 median=S idle=S PASS|FAIL   (also pos:hill; wins >= 2/3 per type, one type's none runs lost 3/3; median only reported)
#                       crusade_gate set=works lost=K/9 PASS|FAIL                              (none_works at gate, ford and hill, all nine lost)
#                       crusade_gate set=lv:N pass=K/6 none_lost=K/3 median=S idle=S PASS|FAIL      (N = 2..7)
#                       crusade_gate set=all PASS|FAIL
#                     Every type's gate line must say route=god:<that type> (a file under another type's name is not judged); a missing file is FAIL.
#   --from-refs=FILE  with --type: passed to gate.sh, which reads the runs from refs_check.sh's per-row lines and runs nothing (CI)
#   --jobs=N          passed to gate.sh (its default is 6 runs at once; 3 here, or 2 while another session runs Godot)
#   --commander=<marshal|zealot|siege|hunter>  (CW3, default marshal) Halcyon's commander for the run (a run with a commander is the cmd set: saved as alt.<deploy>.cmd-<id>.lv<N>)
#   --veterans=N --named=K  (CW3) the muster brings N veterans, K of them named (the hunter set: --deploy=auto --level=4 --commander=hunter --veterans=6 --named=3)
#   --deploy=gate --works=auto  (CW3 wall set) the gate with the type's own works bought, at --level=N (2 = the tower, 3 = the catapult on the wall); saved as alt.gate.wall.lv<N>
#   --bar=2|3         the wins a type needs per set (CW3 default 3; --bar=2 reproduces CW2's judge); passed to gate.sh --wins= and used again by --judge
#   --judge --set=cmd | wall   the CW3 sets: cmd:zealot (level 1), cmd:siege (level 5), cmd:hunter (level 4), wall:2, wall:3; the base set also prints drift=<median-177> and FAILs past +-MEDIAN_DRIFT (15)
# A call with neither --type, --case nor --judge is refused (exit 2). Exit 1 on FAIL.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
TYPES="ruin death veil passage decree dominion"
LOOKS="day night"
SCEN=crusade
LVS="2 3 4 5 6 7"
MEDIAN_DRIFT=15; BASE_MEDIAN=177
CMD=""; VETS=""; NAMED=""; WORKS=""; BAR=3
TYPE=""; WITHNONE=0; SAVE=""; JUDGE=""; JOBS=""; FROM=""; ONELOOK=""; MUSTER=""; DEPLOY=gate; LEVEL=1; CASE=""; SET=all
for a in "$@"; do case "$a" in
  --type=*) TYPE="${a#--type=}";;
  --with-none) WITHNONE=1;;
  --save=*) SAVE="${a#--save=}";;
  --judge=*) JUDGE="${a#--judge=}";;
  --set=*) SET="${a#--set=}";;
  --jobs=*) JOBS="${a#--jobs=}";;
  --look=*) ONELOOK="${a#--look=}";;
  --muster=*) MUSTER="${a#--muster=}";;
  --deploy=*) DEPLOY="${a#--deploy=}";;
  --level=*) LEVEL="${a#--level=}";;
  --case=*) CASE="${a#--case=}";;
  --commander=*) CMD="${a#--commander=}";;
  --veterans=*) VETS="${a#--veterans=}";;
  --named=*) NAMED="${a#--named=}";;
  --works=*) WORKS="${a#--works=}";;
  --bar=*) BAR="${a#--bar=}";;
  --from-refs=*) FROM="${a#--from-refs=}";;
  *) echo "crusade_gate.sh: unknown option $a" >&2; exit 2;;
esac; done
if [ -z "$TYPE" ] && [ -z "$JUDGE" ] && [ -z "$CASE" ]; then
  echo "crusade_gate.sh: needs --type=<type>, --case=none_works or --judge=<dir>; one type and one set per call, then --judge (got none)" >&2; exit 2
fi
if { [ -n "$TYPE" ] || [ -n "$CASE" ]; } && [ -n "$JUDGE" ]; then echo "crusade_gate.sh: a run and --judge are separate calls" >&2; exit 2; fi
if [ -n "$TYPE" ]; then
  case " $TYPES " in *" $TYPE "*) :;; *) echo "crusade_gate.sh: --type=$TYPE is not one of: $TYPES" >&2; exit 2;; esac
fi
if [ -n "$CASE" ] && [ "$CASE" != none_works ]; then echo "crusade_gate.sh: --case=$CASE is not none_works" >&2; exit 2; fi
if [ -n "$CASE" ] && [ -n "$TYPE" ]; then echo "crusade_gate.sh: --case=none_works casts nothing: no --type" >&2; exit 2; fi
case "$DEPLOY" in gate|ford|hill|auto) :;; *) echo "crusade_gate.sh: --deploy=$DEPLOY is not gate, ford, hill or auto" >&2; exit 2;; esac
case "$LEVEL" in ""|*[!0-9]*) echo "crusade_gate.sh: --level=$LEVEL is not a number" >&2; exit 2;; esac
if [ "$LEVEL" -lt 1 ] || [ "$LEVEL" -gt 13 ]; then echo "crusade_gate.sh: --level=$LEVEL is not 1-13" >&2; exit 2; fi
if [ -n "$ONELOOK" ]; then
  case " $LOOKS " in *" $ONELOOK "*) :;; *) echo "crusade_gate.sh: --look=$ONELOOK is not one of: $LOOKS" >&2; exit 2;; esac
fi
if [ -n "$MUSTER" ] && [ "$MUSTER" != capital ]; then echo "crusade_gate.sh: --muster=$MUSTER is not capital" >&2; exit 2; fi
if [ -n "$SAVE" ] && [ -z "$TYPE" ] && [ -z "$CASE" ]; then echo "crusade_gate.sh: --save only goes with a run" >&2; exit 2; fi
if [ "$WITHNONE" = 1 ] && [ -z "$TYPE" ]; then echo "crusade_gate.sh: --with-none only goes with --type" >&2; exit 2; fi
case "$BAR" in 2|3) :;; *) echo "crusade_gate.sh: --bar=$BAR is not 2 or 3" >&2; exit 2;; esac
case "$CMD" in ""|marshal|zealot|siege|hunter) :;; *) echo "crusade_gate.sh: --commander=$CMD is not marshal, zealot, siege or hunter" >&2; exit 2;; esac
[ -z "$WORKS" ] || [ "$WORKS" = auto ] || { echo "crusade_gate.sh: --works=$WORKS is not auto" >&2; exit 2; }
[ "$CMD" = marshal ] && CMD=""
case "$SET" in base|pos|works|lv|cmd|wall|all) :;; *) echo "crusade_gate.sh: --set=$SET is not base, pos, works, lv, cmd, wall or all" >&2; exit 2;; esac

if [ -n "$CASE" ]; then
  # --- none_works: every work bought at the position, nothing cast; day odd / night even
  [ "$DEPLOY" = auto ] && { echo "crusade_gate.sh: --case=none_works needs --deploy=gate|ford|hill" >&2; exit 2; }
  args=("$SCEN" "--case=none_works" "--look-alt" "--extra=--dev-tree --deploy=$DEPLOY")
  [ -n "$JOBS" ] && args+=("--jobs=$JOBS")
  [ -n "$FROM" ] && args+=("--from-refs=$FROM")
  OUT=$(mktemp)
  bash "$HERE/gate.sh" "${args[@]}" > "$OUT"
  rc=$?
  echo "== none_works $DEPLOY"
  cat "$OUT"
  if [ -n "$SAVE" ]; then
    mkdir -p "$SAVE" || { echo "crusade_gate.sh: could not make $SAVE" >&2; rm -f "$OUT"; exit 2; }
    cp "$OUT" "$SAVE/$SCEN.noneworks.$DEPLOY.txt" || { echo "crusade_gate.sh: could not write the saved lines" >&2; rm -f "$OUT"; exit 2; }
  fi
  rm -f "$OUT"
  exit $rc
fi

if [ -n "$TYPE" ]; then
  # --- run one type: its gate.sh call per look (base) or one alt-look call (a position or a level), nothing around them
  rc_all=0
  if [ "$DEPLOY" = gate ] && [ "$LEVEL" = 1 ] && [ -z "$CMD" ] && [ -z "$WORKS" ]; then
    runs="${ONELOOK:-$LOOKS}"
  else
    [ -n "$ONELOOK" ] && { echo "crusade_gate.sh: --look is for the base set (a position or level set plays day odd / night even)" >&2; exit 2; }
    [ -n "$MUSTER" ] && { echo "crusade_gate.sh: --muster is for the base set" >&2; exit 2; }
    runs="alt"
    key="alt"; [ "$DEPLOY" != gate ] && key="$key.$DEPLOY"
    [ -n "$CMD" ] && key="$key.cmd-$CMD"
    [ -n "$WORKS" ] && [ "$DEPLOY" = gate ] && key="$key.gate.wall"
    { [ "$LEVEL" -gt 1 ] || [ -n "$CMD" ]; } && key="$key.lv$LEVEL"
  fi
  for look in $runs; do
    extra="--dev-tree"
    if [ "$look" = alt ]; then
      [ "$LEVEL" -gt 1 ] && extra="$extra --crusade-level=$LEVEL"
      case "$DEPLOY" in
        ford|hill) extra="$extra --deploy=$DEPLOY --works=auto";;
        auto) extra="$extra --deploy=auto --works=auto";;
        gate) [ -n "$WORKS" ] && extra="$extra --deploy=gate --works=auto";;
      esac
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
      cp "$OUT" "$SAVE/$SCEN.$TYPE.${key:-$look}${MUSTER:+.$MUSTER}.txt" || { echo "crusade_gate.sh: could not write the saved lines" >&2; rm -f "$OUT"; exit 2; }
    fi
    rm -f "$OUT"
  done
  [ -n "$MUSTER" ] && exit 0  # a capital run is printed, never judged
  exit $rc_all
fi

# --- judge: runs nothing, reads the saved files
[ -d "$JUDGE" ] || { echo "crusade_gate.sh: --judge=$JUDGE is not a directory" >&2; exit 2; }

# judge_set <label> <keys> <none_per_set> <judge_median 0|1>: the six types' files crusade.<type>.<key>.txt for each key; prints the table and the set's line; sets SET_OK (1/0)
judge_set() {
  local label="$1" keys="$2" judge_median="$3"
  local pass=0 none_lost=0 none_files=0 times="" allok=1 rows="" idle_all=0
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
      if [ -n "$nl" ]; then none_lost=$((none_lost + ${nl%%/*})); none_files=$((none_files + 1)); fi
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
  # none_lost: every none run saved lost; a set with none runs in each of its keys (base: both looks; others: one file) is proven
  local nkeys; nkeys=$(echo $keys | wc -w)
  [ "$none_files" -ge "$nkeys" ] && [ "$none_lost" -eq $((none_files * 3)) ] || allok=0
  if [ "$judge_median" = 1 ]; then
    case "$median" in ""|-|*[!0-9]*) allok=0;; *) { [ "$median" -lt 150 ] || [ "$median" -gt 240 ]; } && allok=0;; esac
  fi
  local drift="-"
  if [ "$label" = base ]; then
    case "$median" in ""|-|*[!0-9]*) allok=0;; *)
      drift=$((median - BASE_MEDIAN))
      { [ "$drift" -gt "$MEDIAN_DRIFT" ] || [ "$drift" -lt "-$MEDIAN_DRIFT" ]; } && allok=0;;
    esac
  fi
  SET_OK=$allok
  local v=PASS; [ "$allok" = 1 ] || v=FAIL
  if [ "$label" = base ]; then
    echo "crusade_gate set=base pass=$pass/6 none_lost=$none_lost/$((none_files * 3)) median=$median drift=$drift $v"
  else
    echo "crusade_gate set=$label pass=$pass/6 none_lost=$none_lost/$((none_files * 3)) median=$median idle=$idle_all $v"
  fi
}

# judge_works: the nine none_works runs (gate, ford, hill x three seeds) all lost
judge_works() {
  local lost=0 files=0 allok=1 pos f line nl v
  for pos in gate ford hill; do
    f="$JUDGE/$SCEN.noneworks.$pos.txt"
    line=$(grep -a "^gate $SCEN case=none_works " "$f" 2>/dev/null | tail -1)
    if [ -z "$line" ]; then allok=0; echo "none_works $pos: missing ($SCEN.noneworks.$pos.txt has no gate line) FAIL"; continue; fi
    nl=$(echo "$line" | grep -a -o 'lost=[0-9]*/3' | cut -d= -f2)
    echo "none_works $pos: lost=${nl:-?} $(echo "$line" | awk '{print $NF}')"
    lost=$((lost + ${nl%%/*})); files=$((files + 1))
  done
  [ "$files" -eq 3 ] && [ "$lost" -eq 9 ] || allok=0
  SET_OK=$allok
  v=PASS; [ "$allok" = 1 ] || v=FAIL
  echo "crusade_gate set=works lost=$lost/9 $v"
}

all_ok=1
run_set() { # a judged set; SET_OK comes back
  "$@"
  [ "$SET_OK" = 1 ] || all_ok=0
}
SET_OK=1
case "$SET" in base|all) run_set judge_set base "$LOOKS" 1;; esac
case "$SET" in pos|all)
  run_set judge_set pos:ford "alt.ford" 0
  run_set judge_set pos:hill "alt.hill" 0
  # CW3 fix wave: the position held at level 5 and against the Siege-master (level 5), so the hill and the ford are proven above level 1 for every type
  run_set judge_set pos:ford:lv5 "alt.ford.lv5" 0
  run_set judge_set pos:hill:lv5 "alt.hill.lv5" 0
  run_set judge_set pos:ford:siege "alt.ford.cmd-siege.lv5" 0
  run_set judge_set pos:hill:siege "alt.hill.cmd-siege.lv5" 0;;
esac
case "$SET" in works|all) run_set judge_works;; esac
case "$SET" in lv|all) for n in $LVS; do run_set judge_set "lv:$n" "alt.auto.lv$n" 0; done;; esac
case "$SET" in cmd|all)
  run_set judge_set cmd:zealot "alt.auto.cmd-zealot.lv1" 0
  run_set judge_set cmd:siege "alt.auto.cmd-siege.lv5" 0
  run_set judge_set cmd:hunter "alt.auto.cmd-hunter.lv4" 0;;
esac
case "$SET" in wall|all) for n in 2 3; do run_set judge_set "wall:$n" "alt.gate.wall.lv$n" 0; done;; esac
if [ "$SET" = all ]; then
  if [ "$all_ok" = 1 ]; then echo "crusade_gate set=all PASS"; else echo "crusade_gate set=all FAIL"; fi
fi
[ "$all_ok" = 1 ]
