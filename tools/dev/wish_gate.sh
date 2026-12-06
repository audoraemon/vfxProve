#!/usr/bin/env bash
# The wish gate (Wish Rework WR-4, Shared Wish Pool SP-6): for each pool wish and each god type its `routes` claim, plays the wish's home mission
# (Tier 1 or Tier 2, spec §8) on the board, forced past its min_tier, with that type's own policy at the home's tier (--god=<type>:<tier>), the wish forced and pursued (--wishes=<id> --wish-route), the god ascending up to 60 s after the win
# (--ascend-after=60), on seeds 1-3. A pair passes when the main objective is won and the wish is granted on every seed. Prints one line per
# run, a table of candidates x types (K/3 granted), and a last line `wish_gate pass=K/N PASS|FAIL` (exit 1 on FAIL).
# usage: bash tools/dev/wish_gate.sh [--only=<home>] [--wish=<id>] [--god=<type>] [--seeds=1,2,3] [--jobs=N] [--all-types]   (from the project root; G= overrides Godot)
#   --only=<home>     one home: warning, tax_collector, spoiled_harvest, lost_lamb, first_prayers (Tier 1) or three_omens, feud, mask,
#                     usurper, trial (Tier 2)
#   --wish=<id>       one candidate
#   --god=<type>      one god type (it must be one the candidate claims)
#   --seeds=1,2,3     the seeds played (default 1,2,3)
#   --jobs=N          runs at once (default 3)
#   --all-types       claim all six god types for every wish whatever its routes (the probe run)
# A home with no wishes has nothing to play: with --only=<that home> alone the gate says so and passes (pass=0/0);
# any other run that finds nothing to play fails.
set -u
G=${G:-/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe}
ONLY=""; WISH=""; GOD=""; SEEDS="1 2 3"; JOBS=3; ALL=""
for a in "$@"; do case "$a" in
  --only=*) ONLY="${a#--only=}";;
  --wish=*) WISH="${a#--wish=}";;
  --god=*) GOD="${a#--god=}";;
  --seeds=*) SEEDS=$(echo "${a#--seeds=}" | tr ',' ' ');;
  --jobs=*) JOBS="${a#--jobs=}";;
  --all-types) ALL="-- --all-types";;
  *) echo "wish_gate.sh: unknown option $a" >&2; exit 2;;
esac; done
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
"$G" --headless --path . -s tools/dev/wish_claims.gd $ALL 2>&1 | grep -a '^WISH' | tr -d '\r' > "$T/all"
grep -a '^WISHCLAIM ' "$T/all" > "$T/claims"
: > "$T/pairs"
while read -r _ mission scenario tier wish types; do
  [ -n "$ONLY" ] && [ "$mission" != "$ONLY" ] && continue
  [ -n "$WISH" ] && [ "$wish" != "$WISH" ] && continue
  for type in $types; do
    [ -n "$GOD" ] && [ "$type" != "$GOD" ] && continue
    for n in $SEEDS; do echo "$scenario $wish $type $n $tier" >> "$T/pairs"; done
  done
done < "$T/claims"
if [ ! -s "$T/pairs" ]; then
  # Nothing to play passes only when --only names a family whose pool is empty (its task has not written the wishes yet); anything else
  # (no claims at all, a wish or a god that matches none, an unknown mission) is a mistake and fails.
  if [ -n "$ONLY" ] && [ -z "$WISH" ] && [ -z "$GOD" ] && grep -a -q "^WISHPOOL $ONLY 0$" "$T/all"; then
    echo "wish_gate: $ONLY has no candidates yet"
    echo "wish_gate pass=0/0 PASS"
    exit 0
  fi
  echo "wish_gate: nothing to play${ONLY:+ for $ONLY}${WISH:+ (wish $WISH)}${GOD:+ (god $GOD)}: no claim matched" >&2
  echo "wish_gate pass=0/0 FAIL"
  exit 1
fi
export G T
run_one() { # scenario wish type seed tier
  local o
  o=$(timeout 600 "$G" --headless --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/behaviour_check.gd -- \
    --scenario="$1" --case=play --seed="$4" --board --god="$3:$5" --wishes="$2" --wish-route --ascend-after=60 2>&1)
  local line
  line=$(echo "$o" | grep -a "BEHAVIOUR" | grep -a -E " result .*won=" | tail -1 | tr -d '\r')
  local won state
  won=$(echo "$line" | grep -a -o 'won=[a-z]*' | cut -d= -f2)
  state=$(echo "$line" | grep -a -o 'wishes=.*' | cut -d= -f2- | tr ',' '\n' | grep -a "^$2:" | head -1 | cut -d: -f2)  # the id exactly
  echo "$1 $2 $3 $4 won=${won:-?} wish=${state:-?}" > "$T/run.$1.$2.$3.$4"
}
export -f run_one
xargs -P "$JOBS" -L 1 bash -c 'run_one "$0" "$1" "$2" "$3" "$4"' < "$T/pairs"
cat "$T"/run.* | sort
pass=0; total=0
echo
printf '%-14s %-22s %-10s %s\n' scenario wish type granted
while read -r s w t _ _; do echo "$s $w $t"; done < "$T/pairs" | sort -u | while read -r s w t; do
  n=$(cat "$T"/run.$s.$w.$t.* | grep -a -c 'won=true wish=granted')
  runs=$(ls "$T"/run.$s.$w.$t.* | wc -l)
  printf '%-14s %-22s %-10s %s/%s\n' "$s" "$w" "$t" "$n" "$runs"
  echo "$n $runs" >> "$T/tally"
done
while read -r n runs; do total=$((total + 1)); [ "$n" = "$runs" ] && pass=$((pass + 1)); done < "$T/tally"
verdict=PASS; [ "$pass" = "$total" ] || verdict=FAIL
echo "wish_gate pass=$pass/$total $verdict"
[ "$verdict" = PASS ]
