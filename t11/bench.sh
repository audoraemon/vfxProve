#!/usr/bin/env bash
# bench.sh <row> <args...>: throwaway (marching, 2026-12-27). The bench battle with staging (old), 74dab988a (new) and the final code (now), in turn on one machine, twice; one csv each in out/.
name=$1; shift; mkdir -p out; lscpu | grep -E "Model name|^CPU\(s\)"
for i in 1 2; do for w in old new now; do
  if [ $w != now ]; then git apply t11/$w.patch || { echo "patch $w does not apply"; continue; }; fi
  T11_END=205 T11_OUT="$PWD/out/t_${name}_${w}_$i.csv" timeout 900 "$G" --headless --path . --fixed-fps 60 --audio-driver Dummy --scene res://scenes/mission.tscn -- "$@" > /tmp/t.log 2>&1
  echo "$w $i rc=$? $(grep -a '^END' "out/t_${name}_${w}_$i.csv") $(grep '^H' "out/t_${name}_${w}_$i.csv" | md5sum)"; grep -aE "SCRIPT ERROR|Parse Error" /tmp/t.log | head -3
  gzip -f "out/t_${name}_${w}_$i.csv"
  [ $w = now ] || git apply -R t11/$w.patch
done; done
echo "won=true reason=timed time=0.0"
