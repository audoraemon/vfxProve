#!/usr/bin/env bash
# Writes a refs_check.sh run back into tools/dev/refs/*.tsv (2026-12-01): every row the run lists gets its outcome column
# ("won=true reason=believers", the 4th column refs_check.sh reads to report FLIPs), and with --checksums every MISMATCH row also
# gets the checksum the run saw. Rows the run does not list, and "outcome:" rows' 3rd column, are left as they are.
# usage: bash tools/dev/refs_record.sh <refs_check output file> [--checksums] [--only=REGEX]     (from the project root)
#   Re-record only after the run's mismatches and flips were looked at (each moved row's reason goes in the commit body).
set -u
IN=${1:?refs_check output file first}
shift
SUMS=0; ONLY=""
for a in "$@"; do case "$a" in --checksums) SUMS=1;; --only=*) ONLY="${a#--only=}";; esac; done
T=$(mktemp -d)
# name <TAB> checksum seen <TAB> outcome <TAB> mismatch(1/0)
tr -d '\r' < "$IN" | grep -E '^[A-Za-z0-9_]+: ' | awk -v re="$ONLY" '
  { name = $1; sub(/:$/, "", name); if (re != "" && name !~ re) next
    won = ""; reason = ""; mis = 0
    # stop at FLIP(was won=... reason=...): those are the OLD outcome, and taking them wrote the old one back with a ")"
    for (i = 2; i <= NF; i++) { if ($i ~ /^FLIP\(/) break; if ($i ~ /^won=/) won = $i; else if ($i ~ /^reason=/) reason = $i; else if ($i ~ /^MISMATCH\(/) mis = 1 }
    out = (won != "" ? won " " reason : "")
    printf "%s\t%s\t%s\t%s\n", name, $2, out, mis }' > "$T/seen"
n=0
for f in tools/dev/refs/*.tsv; do
  awk -F'\t' -v OFS='\t' -v sums="$SUMS" -v seen="$T/seen" '
    BEGIN { while ((getline l < seen) > 0) { split(l, a, "\t"); got[a[1]] = a[2]; res[a[1]] = a[3]; mis[a[1]] = a[4] } }
    { sub(/\r$/, "") }
    /^#/ || NF < 3 || !($1 in got) { print; next }
    { if (sums == 1 && mis[$1] == 1 && $3 !~ /^outcome:/ && got[$1] != "?") $3 = got[$1]
      if (res[$1] != "") $4 = res[$1]
      print }' "$f" > "$T/new"
  if ! cmp -s "$f" "$T/new"; then cp "$T/new" "$f"; n=$((n+1)); echo "refs_record.sh: updated $f"; fi
done
echo "refs_record.sh: $(wc -l < "$T/seen") rows read, $n files changed"
rm -rf "$T"
