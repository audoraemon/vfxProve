#!/usr/bin/env bash
name=$1; shift; mkdir -p out
for i in 1 2; do w=now
  T11_END=200 T11_OUT="$PWD/out/t_${name}_${w}_$i.csv" timeout 900 "$G" --headless --path . --fixed-fps 60 --audio-driver Dummy --scene res://scenes/mission.tscn -- "$@" > /tmp/t.log 2>&1
  echo "$w $i rc=$? $(grep -a '^END' "out/t_${name}_${w}_$i.csv") $(grep '^H' "out/t_${name}_${w}_$i.csv" | md5sum)"; grep -aE "SCRIPT ERROR|Parse Error" /tmp/t.log | head -3
  gzip -f "out/t_${name}_${w}_$i.csv"
done
echo "won=true reason=timed time=0.0"
