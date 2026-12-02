#!/usr/bin/env bash
# Helpers for .github/workflows/kak-checks.yml (KAK's test suite and headless references on GitHub's Linux runners).
#   kak_checks.sh suite N M    run part N of M of the suite; writes out/suite_N.{log,txt}
#   kak_checks.sh refs K N     run reference scenario shard K of N; writes out/refs_K.{log,txt}
#   kak_checks.sh report DIR   sum every out/*.txt under DIR into the run's summary; exits 1 on a blocking failure
# G is the Godot binary. Each .txt is "key=value" lines the report reads.
# Blocking: a suite FAIL that is not a frame-time check, a parse or compile error, a part that printed no result line.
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
  want_s=${SUITE_PARTS:-0}; want_r=${REFS_SHARDS:-0}; n_refs=$(ls "$dir"/*/refs_*.txt 2>/dev/null | grep -v refs_rows | wc -l)
  if [ "$n_suite" -ne "$want_s" ] || [ "$n_refs" -ne "$want_r" ]; then
    echo >> "$S"; echo "**Missing results: $n_suite of $want_s suite parts, $n_refs of $want_r reference shards reported (a job timed out, crashed or was cancelled).**" >> "$S"; bad=1
  fi
  exit $bad
  ;;
*) echo "usage: kak_checks.sh suite N M | refs K N | report DIR" >&2; exit 2;;
esac
