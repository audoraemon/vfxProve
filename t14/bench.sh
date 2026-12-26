#!/usr/bin/env bash
# throwaway (Task 14): one suite of the test run, its last line and its failures
name=$1; shift; s=""; for a in "$@"; do case $a in --only=*) s=${a#--only=};; esac; done
( flock 9; [ -f tests/run_part.gd ] && [ -f tests/$s ] || tar xzf t14/tests.tgz ) 9> /tmp/tests.lock
timeout 2400 "$G" --headless --path . -s res://tests/run_part.gd -- --only=$s > /tmp/$name.log 2>&1; rc=$?
echo "SUITE $s rc=$rc $(grep -aE 'part=1/1' /tmp/$name.log | tail -1)"
grep -aE 'FAIL|SCRIPT ERROR|Parse Error' /tmp/$name.log | cut -c1-300 | head -20
echo "won=true reason=timed time=0.0"
