#!/usr/bin/env bash
# oil_paint.sh <raw folder> <first>[:<twin>] ...: paints the prompts oil_prompts.py wrote with the Codex CLI, four cards at a time. A twin is painted
# after its first painting, from it. A picture that is already there is kept: move it away to paint it again.
RAW=$1; shift
one() { # <name> <reference picture>
  local n=$1; [ -f "$RAW/$n/$n.png" ] && return 0
  cp "$2" "$RAW/$n/ref_a.png" || return 1
  for try in 1 2; do
    timeout 420 codex exec --skip-git-repo-check -s workspace-write -C "$(cygpath -m "$RAW")/$n" -i ref_a.png -o last.txt - < "$RAW/$n/prompt.txt" > "$RAW/$n/codex.log" 2>&1
    [ -f "$RAW/$n/$n.png" ] && { echo "$(date +%H:%M) done $n"; return 0; }
  done
  echo "MISSING $n"; return 1
}
card() { local a=${1%%:*} b=""; [[ "$1" == *:* ]] && b=${1#*:}; one "$a" "$RAW/tax_collector/tax_collector.png" && [ -n "$b" ] && one "$b" "$RAW/$a/$a.png"; }
for c in "$@"; do
  while [ "$(jobs -rp | wc -l)" -ge 4 ]; do sleep 2; done
  card "$c" &
done
wait
