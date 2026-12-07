#!/usr/bin/env bash
# Shared wish pool SP-0 (spec 7.3): the probe audit behind the clash tags. Runs every Aldermere --board row of tools/dev/refs/*.tsv
# (capital_* skipped, '#' skipped) with --wish-probe, keeps the won runs (the probe line prints at the main win only), and prints per
# mission id: rows run, won, and how many won runs had a toll / the alarm at Local Emergency or above / the temple harmed / a soldier dead,
# with `suggest=<tags>` by the 7.3 rule: a condition broken on EVERY won row of a mission, with at least MIN_ROWS (3) won rows, gives the tag
# (toll or alarm -> wakes_town, temple harmed -> burns_temple, soldier dead -> kills_soldiers); broken on two thirds or more is listed in
# `near=` (for the user, untagged). seen_goal cannot be probed: it is read from the goals.
# SP-4 additions: rows of the five Tier 2 scenarios (god_t2, no --board) join the audit; --won-only keeps rows whose expected outcome is won=true
#   (a lost row prints no probe line); --skip=RAW1,RAW2 drops rows already in those raw files (a long audit resumes).
# usage: bash tools/dev/wish_clash_audit.sh [--only=REGEX] [--slots=N] [--out=FILE] [--raw=FILE] [--from=RAW1,RAW2]
#   --raw=FILE appends each row result (name TAB probe line or -) to FILE so a long audit runs in chunks of under 10 minutes; --from= aggregates raw files without running
#   --only=REGEX  only rows whose name matches      --slots=N  parallel headless runs (default 3)      --out=FILE  where to write (default stdout)
# Output columns (tab separated, sorted by mission id): mission won toll le_or_more temple_harmed soldier_dead suggest near
set -u
G=${G:-/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe}
OUT=""; ONLY=""; RAW=""; FROM=""; WONLY=""; SKIP=""; SLOTS=3; MIN_ROWS=${MIN_ROWS:-3}
for a in "$@"; do case "$a" in --out=*) OUT="${a#--out=}";; --only=*) ONLY="${a#--only=}";; --slots=*) SLOTS="${a#--slots=}";; --raw=*) RAW="${a#--raw=}";; --from=*) FROM="${a#--from=}";; --won-only) WONLY=1;; --skip=*) SKIP="${a#--skip=}";; esac; done
T=$(mktemp -d)
if [ -z "$FROM" ]; then
for f in tools/dev/refs/*.tsv; do case "$(basename "$f")" in capital_*) continue;; esac; cat "$f"; echo; done | tr -d '\r' | grep -v '^#' \
  | awk -F'\t' 'BEGIN{OFS="\t"} NF>=3 && (($2 ~ /--board/ && $2 !~ /--city=capital/) || $2 ~ /--scenario=(omens|feud|mask|usurper|trial)( |$)/) { if ($2 !~ /--board/) $2 = $2 " --board"; print }' > "$T/rows"
[ -n "$WONLY" ] && { awk -F'	' '$4 ~ /won=true/ || NF < 4' "$T/rows" > "$T/r2"; mv "$T/r2" "$T/rows"; }
[ -n "$SKIP" ] && { awk -F'	' -v f="${SKIP//,/ }" 'BEGIN{n=split(f,a," "); for(i=1;i<=n;i++){ while((getline l < a[i])>0){split(l,b,"	"); d[b[1]]=1}}} !($1 in d)' "$T/rows" > "$T/r2"; mv "$T/r2" "$T/rows"; }
[ -n "$ONLY" ] && { awk -F'\t' -v re="$ONLY" '$1 ~ re' "$T/rows" > "$T/r2"; mv "$T/r2" "$T/rows"; }
probe_row() { # name how outfile -> `name<TAB>probe line or -`
  local name="$1" how="$2" out="$3" o line
  o=$(timeout 600 "$G" --headless --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/behaviour_check.gd -- $how --wish-probe 2>&1)
  line=$(echo "$o" | grep -a 'BEHAVIOUR probe ' | head -1 | tr -d '\r')
  printf '%s\t%s\n' "$name" "${line:--}" > "$out"
}
export -f probe_row; export G
awk -F'\t' -v d="$T" '{printf "%s\t%s\t%s/%d.out\n", $1, $2, d, NR}' "$T/rows" | \
  xargs -P "$SLOTS" -d '\n' -n 1 bash -c 'IFS=$'"'"'\t'"'"' read -r n h f <<< "$0"; probe_row "$n" "$h" "$f"'
cat "$T"/*.out 2>/dev/null > "$T/results"
[ -n "$RAW" ] && cat "$T/results" >> "$RAW"
else
  for f in ${FROM//,/ }; do cat "$f"; done > "$T/results"
fi
# per row: mission, won(0/1), toll, le_or_more, temple_harmed, soldier_dead
awk -F'\t' '{
  m="?"; won=0; toll=0; le=0; th=0; sd=0
  if ($2 != "-") {
    won=1; l=$2
    if (match(l,/mission=[^ ]*/)) m=substr(l,RSTART+8,RLENGTH-8)
    if (l ~ /toll=1/) toll=1
    if (l ~ /alarm=(Local_Emergency|City_Emergency|Evacuation|Collapse)/) le=1
    if (l ~ /temple=harmed/) th=1
    if (match(l,/soldiers_dead=[0-9]+/) && substr(l,RSTART+14,RLENGTH-14)+0 > 0) sd=1
  }
  print m"\t"won"\t"toll"\t"le"\t"th"\t"sd
}' "$T/results" > "$T/per_row"
res=$(awk -F'\t' -v minrows="$MIN_ROWS" '$1 != "?" {
    n[$1]++; w[$1]+=$2; t[$1]+=$3; a[$1]+=$4; h[$1]+=$5; d[$1]+=$6; ids[$1]=1
  }
  { total["all"]++; if ($1 == "?") lost++ }
  END {
    for (m in ids) {
      sg=""; nr=""
      if (w[m] >= minrows) {
        if (t[m]==w[m] || a[m]==w[m]) sg=sg"wakes_town,"
        if (h[m]==w[m]) sg=sg"burns_temple,"
        if (d[m]==w[m]) sg=sg"kills_soldiers,"
      }
      if (w[m] > 0) {
        if (t[m]*3>=w[m]*2 && t[m]<w[m]) nr=nr"toll "t[m]"/"w[m]","
        if (a[m]*3>=w[m]*2 && a[m]<w[m]) nr=nr"alarm "a[m]"/"w[m]","
        if (h[m]*3>=w[m]*2 && h[m]<w[m]) nr=nr"temple "h[m]"/"w[m]","
        if (d[m]*3>=w[m]*2 && d[m]<w[m]) nr=nr"soldier "d[m]"/"w[m]","
      }
      sub(/,$/,"",sg); sub(/,$/,"",nr)
      printf "%s\t%d\t%d\t%d\t%d\t%d\tsuggest=%s\tnear=%s\n", m, w[m], t[m], a[m], h[m], d[m], (sg==""?"-":sg), (nr==""?"-":nr)
    }
    printf "# unwon or unprobed rows: %d of %d (their mission id is unknown; see the scenario list)\n", lost, total["all"]
  }' "$T/per_row" | LC_ALL=C sort)
rm -rf "$T"
hdr=$'# mission\twon\ttoll\tle_or_more\ttemple_harmed\tsoldier_dead\tsuggest\tnear'
if [ -n "$OUT" ]; then printf '%s\n%s\n' "$hdr" "$res" > "$OUT"; else printf '%s\n%s\n' "$hdr" "$res"; fi
