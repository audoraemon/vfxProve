#!/bin/bash
# Crusade War Task 8: the powers' audit, one process a key (so a Champion a power killed does not carry over). Prints the CRUSADEPROBE lines of every key
# of the type up to the tier, grouped by key, to <outdir>/<type>.txt.
# Crusade War 2 Task 6: the tools audit is the same call with the extra arg "--crusade-level=7 --probe-spots=tools" (Halcyon's level 7 muster; the spots are the tower rolling and docked, its load,
# the catapult and its crew, a rider and the captain, an unlit and a lit pot, the barricade and the stakes).
# usage: bash tools/dev/crusade_probe.sh <type> <tier> <outdir> [jobs=3] [level] [extra arg, e.g. --look=night]     (from the project root; G= overrides the Godot path)
G=${G:-/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe}
TYPE=$1; TIER=$2; OUT=$3; JOBS=${4:-3}; LEVEL=${5:-}; EXTRA=${6:-}
mkdir -p "$OUT/logs"
KEYS=$(python - "$TYPE" "$TIER" <<'PY'
import re, sys
t, tier = sys.argv[1], int(sys.argv[2])
src = open('src/game/god/god_tree.gd', encoding='utf-8').read()
m = re.search(r'"%s": \[(.*?)\]\],?\n' % t, src, re.S)
tiers = re.findall(r'\[([^\]]*)\]', m.group(1) + ']')
out = []
for row in tiers[:tier]:
    out += re.findall(r'"([a-z]+)"', row)
print(' '.join(out))
PY
)
run_key() {
  k=$1
  lv=""; [ -n "$LEVEL" ] && lv="--level=$LEVEL"
  timeout 600 "$G" --headless --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/behaviour_check.gd -- --scenario=crusade --case=probe \
    --god=$TYPE:$TIER --dev-tree --probe-keys=$k $lv $EXTRA > "$OUT/logs/$TYPE-$k.log" 2>&1
}
export -f run_key; export G TYPE TIER OUT LEVEL EXTRA
echo $KEYS | tr ' ' '\n' | xargs -P "$JOBS" -I{} bash -c 'run_key {}'
: > "$OUT/$TYPE.txt"
for k in $KEYS; do
  grep -a "CRUSADEPROBE key=$k \|SCRIPT ERROR" "$OUT/logs/$TYPE-$k.log" >> "$OUT/$TYPE.txt"
done
echo "crusade_probe $TYPE:$TIER keys=$(echo $KEYS | wc -w) lines=$(grep -c CRUSADEPROBE "$OUT/$TYPE.txt") errors=$(grep -c 'SCRIPT ERROR' "$OUT/$TYPE.txt")"
