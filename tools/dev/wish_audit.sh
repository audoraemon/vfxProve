#!/usr/bin/env bash
# Lists the wishes heard on every board night of the references (WR-0): for each --board row of tools/dev/refs/*.tsv it runs the
# row's args plus --wishes-only and writes `name<TAB>tier<TAB>wishes` (sorted by name).
# usage: bash tools/dev/wish_audit.sh [--out=FILE] [--only=REGEX] [--slots=N] [--no-dedup]   (from the project root; G= overrides the Godot path)
#   --out=FILE    where to write (default: stdout)
#   --only=REGEX  only rows whose name matches
#   --slots=N     parallel headless runs (default 6, as refs_check's --jobs)
#   --no-dedup    run every row (default: one run per group)
# Dedup rule (WR-0, controller-approved): rows whose args are equal once --case=... and --route=... are removed form one group; the
# wishes of a night do not depend on how it is played (proved on three groups, task-0-report.md). One row per group runs (the first
# by name) and its result is written for every row name of the group.
set -u
G=${G:-/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe}
OUT=""; ONLY=""; SLOTS=6; DEDUP=1
for a in "$@"; do case "$a" in --out=*) OUT="${a#--out=}";; --only=*) ONLY="${a#--only=}";; --slots=*) SLOTS="${a#--slots=}";; --no-dedup) DEDUP=0;; esac; done
T=$(mktemp -d)
for f in tools/dev/refs/*.tsv; do cat "$f"; echo; done | tr -d '\r' | grep -v '^#' | awk -F'\t' 'NF>=3 && $2 ~ /--board/' > "$T/rows"
[ -n "$ONLY" ] && { awk -F'\t' -v re="$ONLY" '$1 ~ re' "$T/rows" > "$T/r2"; mv "$T/r2" "$T/rows"; }
audit_row() { # name how outfile
  local name="$1" how="$2" out="$3" o line tier wishes
  o=$(timeout 600 "$G" --headless --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/behaviour_check.gd -- $how --wishes-only 2>&1)
  line=$(echo "$o" | grep -a 'BEHAVIOUR board tier=' | tail -1)
  tier=$(echo "$line" | grep -a -o 'tier=[0-9]*' | cut -d= -f2)
  wishes=$(echo "$line" | grep -a -o 'wishes=.*' | cut -d= -f2- | tr -d '\r')
  printf '%s\t%s\t%s\n' "$name" "${tier:-?}" "${wishes:-}" > "$out"
}
export -f audit_row; export G
# keyed: group key (args without --case= and --route=), name, args; sorted by key then name, so a group's first line is its run
awk -F'\t' '{k=$2; gsub(/(^| )--(case|route)=[^ ]*/,"",k); print k"\t"$1"\t"$2}' "$T/rows" | LC_ALL=C sort -t$'\t' -k1,1 -k2,2 > "$T/keyed"
if [ "$DEDUP" = 1 ]; then awk -F'\t' '!seen[$1]++{print $2"\t"$3}' "$T/keyed" > "$T/reps"
else awk -F'\t' '{print $2"\t"$3}' "$T/keyed" > "$T/reps"; fi
awk -F'\t' -v d="$T" '{printf "%s\t%s\t%s/%d.out\n", $1, $2, d, NR}' "$T/reps" | \
  xargs -P "$SLOTS" -d '\n' -n 1 bash -c 'IFS=$'"'"'\t'"'"' read -r n h f <<< "$0"; audit_row "$n" "$h" "$f"'
# results by run name, then expanded to every row of its group
cat "$T"/*.out 2>/dev/null | awk -F'\t' '{print $1"\t"$2"\t"$3}' > "$T/results"
if [ "$DEDUP" = 1 ]; then
  awk -F'\t' '!seen[$1]++{rep[$1]=$2} {g[NR]=$1; n[NR]=$2} END{for(i=1;i<=NR;i++) print n[i]"\t"rep[g[i]]}' "$T/keyed" > "$T/map"   # row name -> its group's run name
  awk -F'\t' 'NR==FNR{t[$1]=$2; w[$1]=$3; next} {print $1"\t"t[$2]"\t"w[$2]}' "$T/results" "$T/map" > "$T/final"
else cp "$T/results" "$T/final"; fi
res=$(LC_ALL=C sort -t$'\t' -k1,1 "$T/final")
rm -rf "$T"
if [ -n "$OUT" ]; then printf '%s\n' "$res" > "$OUT"; else printf '%s\n' "$res"; fi
