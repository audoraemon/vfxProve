#!/usr/bin/env bash
# Helpers for .github/workflows/kak-checks.yml (KAK's test suite and headless references on GitHub's Linux runners).
#   kak_checks.sh suite N M    run part N of M of the suite; writes out/suite_N.{log,txt}
#   kak_checks.sh refs K N     run reference scenario shard K of N; writes out/refs_K.{log,txt}
#   kak_checks.sh gates S H    run half H (a: ruin death veil, b: passage decree dominion) of mission S's per-type gate (god_gate.sh for the
#                              Tier 1 missions and Tier 2's Omens, hunt_gate.sh for the Hunts), the three types side by side; writes out/gate_S_H.txt,
#                              out/gates/S.<type>.txt (the gate jobs run only when the workflow is started by hand with run_gates)
#   kak_checks.sh wishgate F   run the wish gate (tools/dev/wish_gate.sh) for home F (warning, tax_collector, spoiled_harvest, lost_lamb,
#                              first_prayers; three_omens, feud, mask, usurper, trial), seeds 1-3, three runs at once (WISH_JOBS=N changes that; WISH_ALL_TYPES=1 tries every god type, the SP-8 probe); writes out/wishgate_F.{log,txt}; fails on any pair not granted 3/3
#                              (the wish gate jobs run only when the workflow is started by hand with run_wish_gates)
# The report always builds the Gates table from the reference shards' per-row lines (every gate run is a reference row): the same god_gate.sh /
# hunt_gate.sh calls with --from-refs, which run nothing. When the gate jobs ran too, it builds their table the same way and says whether the two match.
#   kak_checks.sh report DIR   sum every out/*.txt under DIR into the run's summary; exits 1 on a blocking failure
# G is the Godot binary. Each .txt is "key=value" lines the report reads.
# Blocking: a suite FAIL that is not a frame-time check, a parse or compile error, a part that printed no result line.
# Gates are report only: a gate FAIL never fails the run (many pairs are known red); a type that printed no verdict line, or a run in it that
# printed no result (a crash or the 600 s run timeout), does.
# Report only: frame-time FAILs (load-sensitive on shared runners) and outcome FLIPs; reference MISMATCH too unless REFS_BLOCK=1.
set -u
G=${G:?G must name the Godot binary}
mkdir -p out
# A FAIL line that measures time: "1.2 ms", "300 us", "under 2 ms", "ms a frame", "(2000 calls in 812 us)" ...
PERF_RE='[0-9] ?(ms|us)\b|[0-9]+ ?(ms|us)\)|under [0-9.]+ ?ms|ms a (step|frame|draw)|ms to work out|own frame stays under|calls in [0-9]+ us'

# The gated missions and how each is judged: Tier 1 (god_gate.sh), Tier 2's Omens (god_gate.sh --tier=2), the Hunts (hunt_gate.sh, then --judge).
GATED="warning tax harvest lamb prayers omens hide_faithful silence_witness expel_inquisitor break_hunt face_halcyon"
TYPES="ruin death veil passage decree dominion"
kind_of() { case "$1" in warning|tax|harvest|lamb|prayers) echo t1;; omens) echo t2;; hide_faithful|silence_witness|expel_inquisitor|break_hunt|face_halcyon) echo hunt;; *) return 1;; esac; }
# run_pair <mission> <type> [args]: that pair's gate call, exactly as a person runs it (the none runs ride on ruin's pair)
run_pair() {
  local m=$1 t=$2; shift 2
  case "$(kind_of "$m")" in
    t1) bash tools/dev/god_gate.sh --only="$m" --type="$t" "$@";;
    t2) bash tools/dev/god_gate.sh --tier=2 --only="$m" --type="$t" "$@";;
    hunt) if [ "$t" = ruin ]; then bash tools/dev/hunt_gate.sh --only="$m" --type="$t" --with-none "$@"
          else bash tools/dev/hunt_gate.sh --only="$m" --type="$t" "$@"; fi;;
  esac
}
# gates_table <dir of <mission>.<type>.txt pair outputs>: the markdown table, the pass count and each mission's verdict line
gates_table() {
  local J=$1 m t l w md id nl v gp=0 gt=0 p n ok ex k tier
  echo "| mission | god type | wins | median | idle | none lost | verdict |"
  echo "|---|---|---|---|---|---|---|"
  for m in $GATED; do for t in $TYPES; do
    [ -f "$J/$m.$t.txt" ] || continue
    gt=$((gt + 1)); l=$(grep -a "^gate $m .*route=god:$t " "$J/$m.$t.txt" | tail -1)
    if [ -z "$l" ]; then echo "| $m | $t | - | - | - | - | **NO RESULT** |"; continue; fi
    w=$(echo "$l" | grep -o 'wins=[^ ]*' | cut -d= -f2); md=$(echo "$l" | grep -o 'median=[^ ]*' | cut -d= -f2)
    id=$(echo "$l" | grep -o 'idle_max=[^ ]*' | cut -d= -f2); nl=$(echo "$l" | grep -o 'none_lost=[^ ]*' | cut -d= -f2)
    v=$(echo "$l" | awk '{print $NF}'); [ "$v" = PASS ] && gp=$((gp + 1))
    echo "| $m | $t | $w | ${md}s | ${id}s | $nl | $v |"
  done; done
  echo; echo "**Gates: $gp/$gt pairs PASS (report only)**"
  echo; echo "Per mission (report only):"; echo '```'
  for m in $GATED; do
    ls "$J"/$m.*.txt > /dev/null 2>&1 || continue
    case "$(kind_of "$m")" in
      hunt)  # hunt_gate.sh's own judge over the six saved types
        ex=""; case $m in silence_witness|expel_inquisitor|break_hunt) ex=--except=decree;; esac
        bash tools/dev/hunt_gate.sh --only=$m --judge="$J" $ex 2>&1 | grep -a '^hunt_gate ' | tail -1;;
      *)  # god_gate.sh's rule over its six pairs: every pair PASS and the none check (on ruin's pair) 3/3
        p=0; n=0; ok=1
        for t in $TYPES; do
          n=$((n + 1)); case "$(grep -a "^gate $m .*route=god:$t " "$J/$m.$t.txt" 2>/dev/null | tail -1)" in *PASS) p=$((p + 1));; *) ok=0;; esac
        done
        nl=$(grep -a "^gate $m .*route=god:ruin " "$J/$m.ruin.txt" 2>/dev/null | tail -1 | grep -o 'none_lost=[0-9]*/3' | cut -d= -f2)
        k=0; if [ "$nl" = 3/3 ]; then k=1; else ok=0; fi
        v=PASS; [ "$ok" = 1 ] || v=FAIL
        tier=1; [ "$(kind_of "$m")" = t2 ] && tier=2
        echo "$m: god_gate tier=$tier pass=$p/$n none_lost=$k/1 $v";;
    esac
  done
  echo '```'
}

case "${1:-}" in
suite)
  n=$2; m=$3; log=out/suite_$n.log; txt=out/suite_$n.txt
  start=$(date +%s)
  timeout 2400 "$G" --headless --path . --script res://tests/run_part.gd -- --part="$n" --of="$m" > "$log" 2>&1; code=$?
  line=$(grep -a '^part=' "$log" | tail -1)
  grep -a 'FAIL:' "$log" > out/fails_$n || true
  grep -a -E -- "$PERF_RE" out/fails_$n > out/perf_$n || true
  grep -a -v -E -- "$PERF_RE" out/fails_$n > out/hard_$n || true
  grep -a -E 'Parse Error|Compile Error' "$log" > out/parse_$n || true
  {
    echo "kind=suite"; echo "part=$n/$m"; echo "exit=$code"; echo "secs=$(( $(date +%s) - start ))"
    echo "line=${line:-NO RESULT}"
    echo "hard=$(wc -l < out/hard_$n)"; echo "perf=$(wc -l < out/perf_$n)"; echo "parse=$(wc -l < out/parse_$n)"
    sed 's/^/hardfail: /' out/hard_$n | head -50
    sed 's/^/perffail: /' out/perf_$n | head -20
    sed 's/^/parseerr: /' out/parse_$n | head -20
  } > "$txt"
  cat "$txt"
  blocking=0
  [ -z "$line" ] && blocking=1
  [ -s out/hard_$n ] && blocking=1
  [ -s out/parse_$n ] && blocking=1
  exit $blocking
  ;;
refs)
  k=$2; n=$3; log=out/refs_$k.log; txt=out/refs_$k.txt
  start=$(date +%s)
  G="$G" bash tools/dev/refs_check.sh --shard="$k/$n" --jobs="$(nproc)" > "$log" 2>&1; code=$?
  last=$(grep -a '^refs ok=' "$log" | tail -1)
  {
    echo "kind=refs"; echo "shard=$k/$n"; echo "exit=$code"; echo "secs=$(( $(date +%s) - start ))"
    echo "line=${last:-NO RESULT}"
    grep -a ' MISMATCH(' "$log" | sed 's/^/mismatch: /'
    grep -a '^[^ ].* FLIP(' "$log" | sed 's/^/flip: /'
    grep -a -E 'Parse Error|Compile Error' "$log" | sort -u | head -20 | sed 's/^/parseerr: /'
  } > "$txt"
  head -20 "$txt"
  # the per-row results, so a later run can compare checksums row by row
  grep -a -E '^[a-z0-9_]+: ' "$log" > out/refs_rows_$k.txt || true
  blocking=0
  [ -z "$last" ] && blocking=1
  grep -q '^parseerr: ' "$txt" && blocking=1
  [ "${REFS_BLOCK:-0}" = 1 ] && grep -q '^mismatch: ' "$txt" && blocking=1
  exit $blocking
  ;;
gates)
  s=$2; h=$3; txt=out/gate_${s}_$h.txt; mkdir -p out/gates
  case "$h" in a) types="ruin death veil";; b) types="passage decree dominion";; *) echo "gates: half is a or b" >&2; exit 2;; esac
  kind_of "$s" > /dev/null || { echo "gates: $s is not a gated mission ($GATED)" >&2; exit 2; }
  start=$(date +%s)
  # three types at once, one run at a time each (ruin's pair carries the three none runs too, so it gets two); 4 cores, 4 runs at once
  for t in $types; do
    j=1; [ "$t" = ruin ] && j=2
    run_pair "$s" "$t" --jobs=$j > "out/gates/$s.$t.log" 2> "out/gates/$s.$t.err" &
  done
  wait
  {
    echo "kind=gate"; echo "shard=$s/$h"; echo "gate=$(kind_of "$s")"; echo "secs=$(( $(date +%s) - start ))"
    for t in $types; do
      line=$(grep -a "^gate $s .*route=god:$t " "out/gates/$s.$t.log" | tail -1)
      echo "pair: $s $t ${line:-NO RESULT}"
      cp "out/gates/$s.$t.log" "out/gates/$s.$t.txt"
    done
    grep -a -h 'printed no result line' out/gates/*.err | sed 's/^/crash: /'
    grep -a -h -E 'Parse Error|Compile Error' out/gates/*.log out/gates/*.err | sort -u | head -20 | sed 's/^/parseerr: /'
  } > "$txt"
  cat "$txt"
  blocking=0
  grep -q 'NO RESULT$' "$txt" && blocking=1
  grep -q '^crash: \|^parseerr: ' "$txt" && blocking=1
  exit $blocking
  ;;
wishgate)
  f=$2; log=out/wishgate_$f.log; txt=out/wishgate_$f.txt
  case "$f" in warning|tax_collector|spoiled_harvest|lost_lamb|first_prayers|three_omens|feud|mask|usurper|trial) ;; *) echo "wishgate: $f is not a wish home" >&2; exit 2;; esac
  start=$(date +%s)
  WISH_GATE_NOPOOL=1 bash tools/dev/wish_gate.sh --only="$f" --seeds=1,2,3 --jobs="${WISH_JOBS:-3}" ${WISH_ALL_TYPES:+--all-types} > "$log" 2>&1; code=$?
  last=$(grep -a '^wish_gate pass=' "$log" | tail -1)
  {
    echo "kind=wishgate"; echo "family=$f"; echo "exit=$code"; echo "secs=$(( $(date +%s) - start ))"
    echo "line=${last:-NO RESULT}"
    echo "pooled=$(grep -a '^wish_gate pooled=' "$log" | tail -1 | sed -n 's/^wish_gate pooled=\([0-9]*\/[0-9]*\).*/\1/p')"
    grep -a -E ' won=.* wish=' "$log" | grep -a -v 'won=true wish=granted' | sed 's/^/notgranted: /'
    grep -a -E 'Parse Error|Compile Error' "$log" | sort -u | head -20 | sed 's/^/parseerr: /'
  } > "$txt"
  cat "$log"; head -40 "$txt"
  blocking=$code
  [ -z "$last" ] && blocking=1
  grep -q '^parseerr: ' "$txt" && blocking=1
  exit $blocking
  ;;
report)
  dir=$2; S=${GITHUB_STEP_SUMMARY:-/dev/stdout}; bad=0
  {
    echo "## KAK checks"
    echo
    echo "### Suite"
    echo "| part | result | blocking FAILs | frame-time FAILs (report only) | parse errors | time |"
    echo "|---|---|---|---|---|---|"
  } >> "$S"
  checks=0; fails=0
  for f in $(ls "$dir"/*/suite_*.txt 2>/dev/null | sort -t_ -k2 -n); do
    get() { grep -m1 "^$1=" "$f" | cut -d= -f2-; }
    echo "| $(get part) | \`$(get line)\` | $(get hard) | $(get perf) | $(get parse) | $(( $(get secs) / 60 ))m$(( $(get secs) % 60 ))s |" >> "$S"
    c=$(get line | sed -n 's/.*checks=\([0-9]*\).*/\1/p'); checks=$((checks + ${c:-0}))
    x=$(get line | sed -n 's/.*failures=\([0-9]*\).*/\1/p'); fails=$((fails + ${x:-0}))
    case "$(get line)" in "NO RESULT") bad=1;; esac
    [ "$(get hard)" != 0 ] && bad=1; [ "$(get parse)" != 0 ] && bad=1
  done
  n_suite=$(ls "$dir"/*/suite_*.txt 2>/dev/null | wc -l)
  echo >> "$S"; echo "**Suite: $n_suite parts, checks=$checks failures=$fails**" >> "$S"
  if grep -h -q '^hardfail: \|^parseerr: ' "$dir"/*/suite_*.txt 2>/dev/null; then
    { echo; echo "Blocking FAIL / parse lines:"; echo '```'; grep -h '^hardfail: \|^parseerr: ' "$dir"/*/suite_*.txt | cut -d' ' -f2- | head -80; echo '```'; } >> "$S"
  fi
  if grep -h -q '^perffail: ' "$dir"/*/suite_*.txt 2>/dev/null; then
    { echo; echo "Frame-time FAILs (report only, shared runners are noisy):"; echo '```'; grep -h '^perffail: ' "$dir"/*/suite_*.txt | cut -d' ' -f2- | head -40; echo '```'; } >> "$S"
  fi
  {
    echo
    echo "### References (headless scenario rows; rendered rows are not run on CI)"
    echo "| shard | result | time |"
    echo "|---|---|---|"
  } >> "$S"
  ok=0; mm=0; fl=0
  for f in $(ls "$dir"/*/refs_*.txt 2>/dev/null | grep -v refs_rows | sort -t_ -k2 -n); do
    get() { grep -m1 "^$1=" "$f" | cut -d= -f2-; }
    echo "| $(get shard) | \`$(get line)\` | $(( $(get secs) / 60 ))m$(( $(get secs) % 60 ))s |" >> "$S"
    l=$(get line)
    a=$(echo "$l" | sed -n 's/.*ok=\([0-9]*\).*/\1/p'); ok=$((ok + ${a:-0}))
    b=$(echo "$l" | sed -n 's/.*bad=\([0-9]*\).*/\1/p'); mm=$((mm + ${b:-0}))
    c=$(echo "$l" | sed -n 's/.*flips=\([0-9]*\).*/\1/p'); fl=$((fl + ${c:-0}))
    [ "$l" = "NO RESULT" ] && bad=1
    grep -q '^parseerr: ' "$f" && bad=1
  done
  mode="report only"; [ "${REFS_BLOCK:-0}" = 1 ] && { mode="blocking"; [ "$mm" -gt 0 ] && bad=1; }
  echo >> "$S"; echo "**References: ok=$ok mismatch=$mm flips=$fl ($mode)**" >> "$S"
  if [ "$mm" -gt 0 ]; then
    { echo; echo "<details><summary>MISMATCH lines ($mm)</summary>"; echo; echo '```'; grep -h '^mismatch: ' "$dir"/*/refs_*.txt | cut -d' ' -f2- | head -700; echo '```'; echo "</details>"; } >> "$S"
  fi
  if [ "$fl" -gt 0 ]; then
    { echo; echo "FLIP lines ($fl):"; echo '```'; grep -h '^flip: ' "$dir"/*/refs_*.txt | cut -d' ' -f2- | head -100; echo '```'; } >> "$S"
  fi
  # --- gates (report only): judged from the references' per-row lines; the gate jobs' own table too when they ran (by hand)
  R=$(mktemp); cat "$dir"/*/refs_rows_*.txt > "$R" 2>/dev/null
  JD=$(mktemp -d); JJ=$(mktemp -d)
  for m in $GATED; do for t in $TYPES; do run_pair "$m" "$t" --from-refs="$R" > "$JD/$m.$t.txt" 2> /dev/null; done; done
  gates_table "$JD" > "$JD.md"
  echo "== Gates judged from the references"; cat "$JD.md"  # in the log too (the summary page is not in gh run view --log)
  {
    echo
    echo "### Gates (report only: a FAIL here never fails the run; many pairs are known red)"
    echo "Judged from the reference shards' runs: every gate run is a reference row with the same arguments (gate.sh --from-refs re-runs nothing)."
    echo "Tier 1 and Omens: god_gate.sh pairs (wins >= 2/3, 3/3 on a board and on Tier 2; idle <= 45 s or the mission's allowance; none must lose 3/3 on ruin's pair)."
    echo "Hunts: hunt_gate.sh per type, then --judge (pooled median printed, not judged; Decree left out on Hunts 2-4)."
    echo
    cat "$JD.md"
  } >> "$S"
  if ls "$dir"/*/gates/*.txt > /dev/null 2>&1; then
    cp "$dir"/*/gates/*.txt "$JJ"/
    gates_table "$JJ" > "$JJ.md"
    echo "== Gates from the gate jobs"; cat "$JJ.md"; echo "== diff (derived vs gate jobs)"; diff "$JD.md" "$JJ.md" && echo "identical"
    if diff -q "$JD.md" "$JJ.md" > /dev/null; then
      echo >> "$S"; echo "**The gate jobs (run by hand) give the same table, row for row: yes.**" >> "$S"
    else
      { echo; echo "**The gate jobs (run by hand) give a different table:**"; echo '```diff'; diff -u "$JD.md" "$JJ.md" | tail -n +3 | head -80; echo '```'; } >> "$S"
    fi
    if grep -h -q '^crash: \|^parseerr: ' "$dir"/*/gate_*.txt 2>/dev/null; then
      { echo; echo "Gate-job runs that printed no result (blocking):"; echo '```'; grep -h '^crash: \|^parseerr: ' "$dir"/*/gate_*.txt | head -40; echo '```'; } >> "$S"
    fi
    for f in $(ls "$dir"/*/gate_*.txt 2>/dev/null); do grep -q 'NO RESULT$\|^crash: \|^parseerr: ' "$f" && bad=1; done
    { echo; echo "| gate shard | time |"; echo "|---|---|"; } >> "$S"
    for f in $(ls "$dir"/*/gate_*.txt 2>/dev/null); do
      sec=$(grep -m1 '^secs=' "$f" | cut -d= -f2); echo "| $(grep -m1 '^shard=' "$f" | cut -d= -f2) | $(( sec / 60 ))m$(( sec % 60 ))s |" >> "$S"
    done
  fi
  # --- the wish gate (ruling P9b): the homes' pooled lines are summed; the verdict is the total at >= 80% (each home only fails on a 0/N pair)
  if ls "$dir"/*/wishgate_*.txt > /dev/null 2>&1; then
    wg=0; wn=0
    { echo; echo "### Wish gate (pooled across homes; a home fails on its own only for a 0/N pair)"; echo "| home | pooled | line |"; echo "|---|---|---|"; } >> "$S"
    for f in $(ls "$dir"/*/wishgate_*.txt | sort); do
      p=$(grep -m1 '^pooled=' "$f" | cut -d= -f2); fam=$(grep -m1 '^family=' "$f" | cut -d= -f2)
      echo "| $fam | ${p:-NO RESULT} | \`$(grep -m1 '^line=' "$f" | cut -d= -f2-)\` |" >> "$S"
      if [ -n "$p" ]; then wg=$((wg + ${p%/*})); wn=$((wn + ${p#*/})); else bad=1; fi
    done
    wp=0; [ "$wn" -gt 0 ] && wp=$(( wg * 100 / wn ))
    wv=PASS; { [ "$wn" -gt 0 ] && [ $((wg * 100)) -ge $((80 * wn)) ]; } || { wv=FAIL; bad=1; }
    wl="wish_gate total pooled=$wg/$wn (${wp}%) $wv"
    echo "$wl"; echo >> "$S"; echo "**$wl**" >> "$S"
  fi
  want_s=${SUITE_PARTS:-0}; want_r=${REFS_SHARDS:-0}; n_refs=$(ls "$dir"/*/refs_*.txt 2>/dev/null | grep -v refs_rows | wc -l)
  want_g=${GATE_SHARDS:-0}; n_gates=$(ls "$dir"/*/gate_*.txt 2>/dev/null | wc -l)
  if [ "$n_suite" -ne "$want_s" ] || [ "$n_refs" -ne "$want_r" ] || [ "$n_gates" -ne "$want_g" ]; then
    echo >> "$S"; echo "**Missing results: $n_suite of $want_s suite parts, $n_refs of $want_r reference shards, $n_gates of $want_g gate shards reported (a job timed out, crashed or was cancelled).**" >> "$S"; bad=1
  fi
  exit $bad
  ;;
*) echo "usage: kak_checks.sh suite N M | refs K N | gates S a|b | wishgate FAMILY | report DIR" >&2; exit 2;;
esac
