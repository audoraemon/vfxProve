#!/usr/bin/env bash
# Helpers for .github/workflows/kak-checks.yml (KAK's test suite and headless references on GitHub's Linux runners).
#   kak_checks.sh suite N M    run part N of M of the suite; writes out/suite_N.{log,txt}
#   kak_checks.sh refs K N     run reference scenario shard K of N; writes out/refs_K.{log,txt}
#   kak_checks.sh gates S H    run half H (a: ruin death veil, b: passage decree dominion) of mission S's per-type gate (god_gate.sh for the
#                              Tier 1 missions, hunt_gate.sh for the Hunts), the three types side by side; writes out/gate_S_H.txt, out/gates/S.<type>.txt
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
  T1="warning tax harvest lamb prayers"; HUNTS="hide_faithful silence_witness expel_inquisitor break_hunt face_halcyon"
  kind=""; case " $T1 " in *" $s "*) kind=god;; esac; case " $HUNTS " in *" $s "*) kind=hunt;; esac
  [ -n "$kind" ] || { echo "gates: $s is neither a Tier 1 mission nor a Hunt" >&2; exit 2; }
  start=$(date +%s)
  # three types at once, one run at a time each (ruin's pair carries the three none runs too, so it gets two); 4 cores, 4 runs at once
  for t in $types; do
    j=1; [ "$t" = ruin ] && j=2
    if [ "$kind" = god ]; then
      bash tools/dev/god_gate.sh --only="$s" --type="$t" --jobs=$j > "out/gates/$s.$t.log" 2> "out/gates/$s.$t.err" &
    else
      wn=""; [ "$t" = ruin ] && wn=--with-none
      bash tools/dev/hunt_gate.sh --only="$s" --type="$t" $wn --jobs=$j > "out/gates/$s.$t.log" 2> "out/gates/$s.$t.err" &
    fi
  done
  wait
  {
    echo "kind=gate"; echo "shard=$s/$h"; echo "gate=$kind"; echo "secs=$(( $(date +%s) - start ))"
    for t in $types; do
      line=$(grep -a "^gate $s .*route=god:$t " "out/gates/$s.$t.log" | tail -1)
      echo "pair: $kind $s $t ${line:-NO RESULT}"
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
  # --- gates (report only)
  {
    echo
    echo "### Gates (report only: a FAIL here never fails the run; many pairs are known red)"
    echo "Tier 1 missions: god_gate.sh pairs (wins >= 2/3, 3/3 on a board; idle <= 45 s or the mission's allowance; none must lose 3/3 on ruin's pair)."
    echo "Hunts: hunt_gate.sh, one type per call, then judged as a whole (pooled median in the Hunt's band; Decree excepted on Hunts 2-4)."
    echo
    echo "| mission | god type | wins | median | idle | none lost | verdict |"
    echo "|---|---|---|---|---|---|---|"
  } >> "$S"
  gp=0; gt=0
  for m in warning tax harvest lamb prayers hide_faithful silence_witness expel_inquisitor break_hunt face_halcyon; do
    for t in ruin death veil passage decree dominion; do
      l=$(grep -h "^pair: [a-z]* $m $t " "$dir"/*/gate_*.txt 2>/dev/null | head -1 | cut -d' ' -f5-)
      [ -z "$l" ] && continue
      gt=$((gt + 1))
      if [ "$l" = "NO RESULT" ]; then echo "| $m | $t | - | - | - | - | **NO RESULT** |" >> "$S"; continue; fi
      w=$(echo "$l" | grep -o 'wins=[^ ]*' | cut -d= -f2); md=$(echo "$l" | grep -o 'median=[^ ]*' | cut -d= -f2)
      id=$(echo "$l" | grep -o 'idle_max=[^ ]*' | cut -d= -f2); nl=$(echo "$l" | grep -o 'none_lost=[^ ]*' | cut -d= -f2)
      v=$(echo "$l" | awk '{print $NF}'); [ "$v" = PASS ] && gp=$((gp + 1))
      echo "| $m | $t | $w | ${md}s | ${id}s | $nl | $v |" >> "$S"
    done
  done
  echo >> "$S"; echo "**Gates: $gp/$gt pairs PASS (report only)**" >> "$S"
  J=$(mktemp -d); cp "$dir"/*/gates/*.txt "$J"/ 2>/dev/null
  hl=""
  for m in hide_faithful silence_witness expel_inquisitor break_hunt face_halcyon; do
    ls "$J"/$m.*.txt >/dev/null 2>&1 || continue
    ex=""; case $m in silence_witness|expel_inquisitor|break_hunt) ex=--except=decree;; esac
    hl="$hl$(bash tools/dev/hunt_gate.sh --only=$m --judge="$J" $ex 2>&1 | grep -a '^hunt_gate ' | tail -1)"$'\n'
  done
  ml=""
  for m in warning tax harvest lamb prayers; do
    ls "$J"/$m.*.txt >/dev/null 2>&1 || continue
    p=0; n=0; ok=1
    for t in ruin death veil passage decree dominion; do
      f="$J/$m.$t.txt"; l=$(grep -a "^gate $m .*route=god:$t " "$f" 2>/dev/null | tail -1); n=$((n + 1))
      case "$l" in *PASS) p=$((p + 1));; *) ok=0;; esac
    done
    nl=$(grep -a "^gate $m .*route=god:ruin " "$J/$m.ruin.txt" 2>/dev/null | grep -o 'none_lost=[^ ]*' | cut -d= -f2)
    [ "$nl" = 3/3 ] || ok=0
    v=PASS; [ "$ok" = 1 ] || v=FAIL
    ml="${ml}god_gate tier=1 only=$m pass=$p/$n none_lost=${nl:-?} $v"$'\n'
  done
  if [ -n "$ml$hl" ]; then { echo; echo "Per mission (report only):"; echo '```'; printf '%s%s' "$ml" "$hl"; echo '```'; } >> "$S"; fi
  if grep -h -q '^crash: \|^parseerr: ' "$dir"/*/gate_*.txt 2>/dev/null; then
    { echo; echo "Gate runs that printed no result (blocking):"; echo '```'; grep -h -A0 '^crash: \|^parseerr: ' "$dir"/*/gate_*.txt | head -40; echo '```'; } >> "$S"
  fi
  for f in $(ls "$dir"/*/gate_*.txt 2>/dev/null); do
    grep -q 'NO RESULT$\|^crash: \|^parseerr: ' "$f" && bad=1
  done
  { echo; echo "| gate shard | time |"; echo "|---|---|"; } >> "$S"
  for f in $(ls "$dir"/*/gate_*.txt 2>/dev/null); do
    sec=$(grep -m1 '^secs=' "$f" | cut -d= -f2); echo "| $(grep -m1 '^shard=' "$f" | cut -d= -f2) | $(( sec / 60 ))m$(( sec % 60 ))s |" >> "$S"
  done
  want_s=${SUITE_PARTS:-0}; want_r=${REFS_SHARDS:-0}; n_refs=$(ls "$dir"/*/refs_*.txt 2>/dev/null | grep -v refs_rows | wc -l)
  want_g=${GATE_SHARDS:-0}; n_gates=$(ls "$dir"/*/gate_*.txt 2>/dev/null | wc -l)
  if [ "$n_suite" -ne "$want_s" ] || [ "$n_refs" -ne "$want_r" ] || [ "$n_gates" -ne "$want_g" ]; then
    echo >> "$S"; echo "**Missing results: $n_suite of $want_s suite parts, $n_refs of $want_r reference shards, $n_gates of $want_g gate shards reported (a job timed out, crashed or was cancelled).**" >> "$S"; bad=1
  fi
  exit $bad
  ;;
*) echo "usage: kak_checks.sh suite N M | refs K N | gates S a|b | report DIR" >&2; exit 2;;
esac
