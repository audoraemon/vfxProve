#!/usr/bin/env bash
# pic.sh <row> <args...>: throwaway (Task 7). The battle with the commit before (new) and the final code (now), every frame's picture hashed; one csv each in out/, and whether they are the same.
name=$1; shift; mkdir -p out; BEFORE=new
if [ "${@: -1}" = --red ]; then set -- "${@:1:$#-1}"; BEFORE=red; fi  # (the control: the build before is the final code with one man left on his old pixel now and then; the proof must say DIFFERS)
for w in new now; do
  if [ $w != now ]; then git apply t11/$( [ $w = new ] && echo $BEFORE || echo $w ).patch || { echo "patch $w does not apply"; continue; }; fi
  o="$PWD/out/p_${name}_$w.csv"
  case " $* " in *" --bench "*) T11_END=205 T11_PIC="$o" timeout 1500 "$G" --headless --path . --fixed-fps 60 --audio-driver Dummy --scene res://scenes/mission.tscn -- "$@" > /tmp/p.log 2>&1;;
    *) T11_PIC="$o" timeout 1500 "$G" --headless --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/behaviour_check.gd -- "$@" > /tmp/p.log 2>&1;; esac
  echo "$w rc=$? frames=$(grep -vc END "$o") $(grep -a '^END' "$o") $(md5sum < "$o")"; grep -aE "SCRIPT ERROR|Parse Error" /tmp/p.log | sort | uniq -c | head -5
  [ $w = now ] || git apply -R t11/$( [ $w = new ] && echo $BEFORE || echo $w ).patch
done
A="out/p_${name}_new.csv"; B="out/p_${name}_now.csv"
F=$(grep -vc END "$B"); L=$(grep -a '^END' "$B" | grep -oE 'layers=[0-9]+' | cut -d= -f2); C=$(grep -a '^END' "$B" | grep -oE 'calls=[0-9]+' | cut -d= -f2)
G0=$(grep -vc END "$A" 2>/dev/null)  # (the build before must have played as long)
if [ "${G0:-0}" -lt 3000 ]; then echo "EMPTY PROOF $name: the build before has ${G0:-0} frames"
elif [ "${F:-0}" -lt 3000 ] || [ "${L:-0}" -lt 4 ] || [ "${C:-0}" -lt 100000 ]; then echo "EMPTY PROOF $name: ${F:-0} frames, ${L:-0} layers, ${C:-0} draw calls"  # (two files with nothing in them are the same too)
elif cmp "$A" "$B"; then echo "PICTURE $name the same: $F frames, $L layers, $C draw calls"
else echo "PICTURE DIFFERS $name: $(diff "$A" "$B" | grep -c '^>') of $F frames, the first at $(diff "$A" "$B" | grep -m1 '^>' | cut -c3- | cut -d, -f1) s"; fi; gzip -f out/p_${name}_*.csv
echo "won=true reason=timed time=0.0"
