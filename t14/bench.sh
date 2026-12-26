#!/usr/bin/env bash
# throwaway (Task 14): the same moments of the same battle photographed in every build, on a machine without a screen (a software renderer)
name=$1; shift; mkdir -p out; C=.godot/global_script_class_cache.cfg; cp $C /tmp/all.cfg
(sudo apt-get update -qq; sudo apt-get install -y -qq xvfb mesa-vulkan-drivers libgl1-mesa-dri libegl1 libxcursor1 libxinerama1 libxi6 libxrandr2 libxkbcommon0 libxkbcommon-x11-0) > out/apt.log 2>&1
python3 - <<'PY'
p='tools/dev/cw4_shots.gd'; s=open(p,encoding='utf-8',newline='').read()
a='''	while _live() and _dir.elapsed < limit:
		if when.call():
			return true
		await _tick()
	return false
'''; assert s.count(a)==1
s=s.replace(a,'''	RenderingServer.render_loop_enabled = false
	while _live() and _dir.elapsed < limit:
		if when.call():
			RenderingServer.render_loop_enabled = true
			return true
		await _tick()
	RenderingServer.render_loop_enabled = true
	return false
''')
a='''		if theirs.any(func(g: Vector2) -> bool: return g.x > 0.0):  # (from'''; assert s.count(a)==1
s=s.replace(a,'''		var fo := _fit(ours, 9.0)
		var ft := _fit(theirs, 9.0)
		if not fo.is_empty() and not ft.is_empty():
			var fb := _fit(both, 1.0)
			await _shoot("%s_tags" % name, fb.at, fb.zoom, true)
			await _shoot("%s_tags_near" % name, fo.at, 2.0, true)
			await _shoot("%s_front" % name, fo.at, 3.0)
			for i in 9:
				await _shoot("%s_pan%d" % [name, i], (ft.at as Vector2).lerp(fo.at, float(i) / 8.0), 2.0)
			for i in 4:
				await _shoot("%s_after%d" % [name, i], ft.at, 2.5)
			for sq in _dir.halcyon:
				if sq.ranks != null and sq.ranks.count_alive() > 0 and not sq.offstage:
					await _shoot("%s_h%d" % [name, sq.index], sq.lead(), 3.0)
			for i in 60:
				await _tick()
			await _shoot("%s_late" % name, ft.at, 2.5)
'''+a)
open(p,'w',encoding='utf-8',newline='').write(s)
PY
for w in  new g; do
  rm -rf src; tar xzf t14/src_$w.tgz
  python3 - <<'PY'
import re,os
s=open('/tmp/all.cfg',encoding='utf-8').read(); i=s.index('['); j=s.rindex(']')
b=re.findall(r'\{.*?\}',s[i:j],re.S); b=[x for x in b if os.path.exists(re.search(r'"path": "res://(.*?)"',x).group(1))]
open('.godot/global_script_class_cache.cfg','w',encoding='utf-8').write(s[:i+1]+', '.join(b)+s[j:])
PY
  for drv in "--rendering-driver vulkan" "--rendering-method gl_compatibility --rendering-driver opengl3"; do
    mkdir -p out/$w; timeout 1200 xvfb-run -a -s "-screen 0 1280x720x24" "$G" --path . $drv --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --windowed -s tools/dev/cw4_shots.gd -- --scenario=crusade --case=host --at=130,185 --seed=1 --muster=capital --crusade-level=7 --look=day --out=$PWD/out/$w > out/$w.log 2>&1
    echo "R $w $drv rc=$? pictures=$(ls out/$w/*.png 2>/dev/null | wc -l)"; [ "$(ls out/$w/*.png 2>/dev/null | wc -l)" -gt 0 ] && break
  done
  grep -aE "SCRIPT ERROR|Parse Error|Vulkan|OpenGL" out/$w.log | head -4
done
echo "won=true reason=timed time=0.0"
