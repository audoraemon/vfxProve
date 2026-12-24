#!/usr/bin/env bash
# Runs the whole test suite in P parts (default 5 x N), N Godot processes at once (default 8), and sums them.
# usage: bash tools/dev/run_suite_parallel.sh [N] [P]      (from the project root; G= overrides the Godot path)
# More parts than processes (2026-12-21): many suites leave their town in memory, and 69 suites in one process reached 6 GB; a
# short part gives it back, and no slow part holds up the end.
# Prints each part's line, then "checks=C failures=F"; exits 1 on any failure. Logs: a fresh $TMPDIR/kak_suite.XXXX/part_N.log per run (parallel worktrees never share one; removed when all pass)
set -u
N=${1:-8}
P=${2:-$((N * 5))}
G=${G:-/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe}
LOG=$(mktemp -d "${TMPDIR:-/tmp}/kak_suite.XXXX")
for i in $(seq 1 "$P"); do
  while [ "$(jobs -rp | wc -l)" -ge "$N" ]; do wait -n; done
  ( timeout 3600 "$G" --headless --path . --script res://tests/run_part.gd -- --part=$i --of=$P > "$LOG/part_$i.log" 2>&1 ) &
done
wait
total=0; fails=0; bad=0
for i in $(seq 1 "$P"); do
  line=$(grep -a "^part=" "$LOG/part_$i.log" | tail -1)
  if [ -z "$line" ]; then echo "part $i: NO RESULT (see $LOG/part_$i.log)"; bad=1; continue; fi
  echo "$line"
  c=$(echo "$line" | sed 's/.*checks=\([0-9]*\).*/\1/'); f=$(echo "$line" | sed 's/.*failures=\([0-9]*\).*/\1/')
  total=$((total + c)); fails=$((fails + f))
done
grep -a -h "FAIL:\|SCRIPT ERROR\|Parse Error" "$LOG"/part_*.log | head -20
# A script that fails to parse or compile drops its suite silently (fewer checks, no FAIL): count it as a failure.
if grep -a -q "Parse Error\|Compile Error" "$LOG"/part_*.log; then echo "a script failed to parse or compile (see above)"; bad=1; fi
echo "checks=$total failures=$fails"
if [ "$fails" -eq 0 ] && [ "$bad" -eq 0 ]; then rm -rf "$LOG"; exit 0; fi
exit 1
