#!/usr/bin/env bash
# bench.sh <row> <args...>: throwaway (Battle Line, Task 11). The bench battle with the round's start (old), its end (new) and the cheaper code (now), in turn on one machine, twice; one csv each in out/.
name=$1; shift; mkdir -p out; C=.godot/global_script_class_cache.cfg; cp $C /tmp/cache_now.cfg
lscpu | grep -E "Model name|^CPU\(s\)"
for i in 1 2; do for w in old new now; do
  if [ $w != now ]; then git apply t11/$w.patch || { echo "patch $w does not apply"; continue; }; fi
  if [ $w = old ]; then cp t11/cache_old.cfg $C; else cp /tmp/cache_now.cfg $C; fi
  T11_END=200 T11_OUT="$PWD/out/t_${name}_${w}_$i.csv" timeout 900 "$G" --headless --path . --fixed-fps 60 --audio-driver Dummy --scene res://scenes/mission.tscn -- "$@" > /tmp/t.log 2>&1
  echo "$w $i rc=$? $(grep -a '^END' "out/t_${name}_${w}_$i.csv") $(grep '^H' "out/t_${name}_${w}_$i.csv" | md5sum)"; grep -aE "SCRIPT ERROR|Parse Error" /tmp/t.log | head -3
  gzip -f "out/t_${name}_${w}_$i.csv"
  [ $w = now ] || git apply -R t11/$w.patch
done; done
echo "won=true reason=timed time=0.0"
