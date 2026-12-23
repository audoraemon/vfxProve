#!/bin/bash
# usage: bash tools/dev/card_art/paint.sh [--again] <raw dir> <name>...   (at most 3 Codex runs at once)
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd -W)"
AGAIN=0
if [ "${1:-}" = "--again" ]; then AGAIN=1; shift; fi
RAW="$1"; shift
mkdir -p "$RAW/_refs"
cp -f "$ROOT/docs/superpowers/specs/assets/tarot-cards/concept_warning_front.png" "$RAW/_refs/ref_concept_warning.png"
cp -f "$ROOT/docs/superpowers/specs/assets/tarot-cards/concept_trial_front.png" "$RAW/_refs/ref_concept_trial.png"
if [ ! -f "$RAW/_refs/ref_map.png" ]; then
  "${PY:-python}" -c "
from PIL import Image; im=Image.open(r'$ROOT/assets/chamber/map.png').convert('RGB'); h=round(im.height*1024/im.width); im.resize((1024,h),Image.LANCZOS).save(r'$RAW/_refs/ref_map.png')"
fi
paint_one() {
  local n="$1" dir="$RAW/$1"
  if [ -f "$dir/$n.png" ] && [ "$AGAIN" = 0 ]; then echo "skip $n (exists)"; return; fi
  [ "$AGAIN" = 1 ] && rm -f "$dir/$n.png"
  mkdir -p "$dir"; cp -f "$RAW"/_refs/ref_*.png "$dir/"
  local refs=(-i ref_concept_warning.png -i ref_concept_trial.png -i ref_map.png) base="${n%_day}"; base="${base%_night}"
  if [ "$base" != "$n" ]; then  # a scene by the other light is painted over the finished scene
    [ -f "$RAW/$base/$base.png" ] || { echo "MISSING $n (paint $base first)"; return; }
    rm -f "$dir"/ref_*.png; cp -f "$RAW/$base/$base.png" "$dir/ref_scene.png"; refs=(-i ref_scene.png)
  fi
  echo "paint $n"
  codex exec --skip-git-repo-check -s workspace-write -C "$dir" "${refs[@]}" -o "$dir/last.txt" - < "$HERE/prompts/$n.txt" > "$dir/codex.log" 2>&1
  if [ -f "$dir/$n.png" ]; then echo "done $n"; else echo "MISSING $n (see $dir/codex.log, $dir/last.txt)"; fi
}
for n in "$@"; do
  while [ "$(jobs -rp | wc -l)" -ge 3 ]; do sleep 2; done
  paint_one "$n" &
done
wait
