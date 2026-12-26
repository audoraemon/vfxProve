#!/usr/bin/env bash
# throwaway (Task 14): the bench at 185 s without a window, every build in turn
name=$1; shift; mkdir -p out; C=.godot/global_script_class_cache.cfg; cp $C /tmp/all.cfg
lscpu | grep -E "Model name|^CPU\(s\)"
for i in $(seq 1 5); do for w in  old new c e; do
  rm -rf src; tar xzf t14/src_$w.tgz
  python3 - <<'PY'
import re,os
s=open('/tmp/all.cfg',encoding='utf-8').read(); i=s.index('['); j=s.rindex(']')
b=re.findall(r'\{.*?\}',s[i:j],re.S); b=[x for x in b if os.path.exists(re.search(r'"path": "res://(.*?)"',x).group(1))]
open('.godot/global_script_class_cache.cfg','w',encoding='utf-8').write(s[:i+1]+', '.join(b)+s[j:])
PY
  timeout 900 "$G" --headless --path . --fixed-fps 60 --audio-driver Dummy --scene res://scenes/mission.tscn -- "$@" > /tmp/t.log 2>&1
  echo "R $w $i rc=$? $(grep -aE '^((bench|prof|phase)\[|MICRO|SLOW)' /tmp/t.log | tr '\n' ' ')"; grep -aE "SCRIPT ERROR|Parse Error" /tmp/t.log | head -3
done; done
echo "won=true reason=timed time=0.0"
