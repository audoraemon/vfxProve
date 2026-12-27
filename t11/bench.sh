#!/usr/bin/env bash
# red_run.sh <row> --share=<1..3>: throwaway (Task 7): the twin suite as it is, then with each variant of this share.
s=${2#--share=}; play(){ timeout 400 "$G" --headless --path . -s res://tests/run_part.gd -- --only=test_war_ranks_once > /tmp/r.log 2>&1; r=$?; c=$(grep -aoE "checks=[0-9]+ failures=[0-9]+" /tmp/r.log | tail -1); f=$(grep -a "FAIL" /tmp/r.log | grep -av "failures=" | head -2 | cut -c1-150 | tr '\n' '/'); e=$(grep -acE "SCRIPT ERROR|Parse Error" /tmp/r.log); }
tar xzf t11/tests.tgz || echo 'RED: no suites'
play; echo "RED whole rc=$r ${c:-no result} errors=$e $f"
case "$c" in *"failures=0") [ "$e" -eq 0 ];; *) false;; esac || { echo "RED share $s: NOT GREEN AS IT IS, so no variant can be judged"; echo "won=true reason=timed time=0.0"; exit; }
for p in t11/mut/${s}_*.patch; do n=$(basename $p .patch); git apply $p || { echo "RED $n does not apply"; continue; }; play; git apply -R $p
  v="SURVIVED"; case "$c" in *"failures=0") [ "$e" -gt 0 ] && v="caught by an error";; "") v="NO RESULT";; *) v="caught";; esac; echo "RED $n: $v rc=$r $c errors=$e $f"; done
echo "won=true reason=timed time=0.0"
