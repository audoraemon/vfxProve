#!/usr/bin/env bash
# Checks KAK's exact references against every tools/dev/refs/*.tsv (references.tsv and, from v0.11.1, one routes_t<N>.tsv per tier).
# usage: bash tools/dev/refs_check.sh [--only=REGEX] [--jobs=N]     (from the project root; G= overrides the Godot path)
#   --only=REGEX   check only references whose name matches (e.g. --only='^(bread|hunt)_' for the missions a task touched)
#   --jobs=N       parallel headless scenario runs (default 6; fixed-fps headless runs are deterministic under load)
#   --shard=K/N    only every Nth scenario row from the Kth (K=1..N) and none of the rendered rows (CI: .github/workflows/kak-checks.yml)
# The digest, crowd_check and the global behaviour rows run one at a time, rendered, as they were recorded (casts there
# use hit-stop, which is wall-clock). Board-mission scenario rows (<scenario>_<none|play|toll|once>_<seed>; v0.11.2: the toll case of a
# Lantern night; once: the crusade's solaris_once, Crusade War 4) run in parallel, headless, and so does any row whose arguments say --board (2026-12-23: the 20 wish rows of
# wishes_t1.tsv are named <wish>_<god>_<seed>, so they ran here rendered, CI's shards skipped them, and none was checked from
# 2026-12-04 to 2026-12-23; a board night is fixed-fps, and headless gave the same checksums as the rendered runs).
# Prints one line per reference with OK or MISMATCH(want ...) (`<name>: <checksum> won=.. reason=.. time=.. [idle=..] OK`; idle= since
# 2026-12-04, a behaviour run's longest idle stretch, so CI judges the mission gates from these lines: gate.sh --from-refs); last line "refs ok=K bad=B flips=F"; exits 1 if any is bad.
# A row's optional 4th column is the outcome it was recorded with ("won=true reason=believers", 2026-12-01). When a run ends the
# other way (won flips) its line also says FLIP(was ...) and the lines before the last list every flip, so a landing sees which
# runs went from lost to won or back without re-running the base. tools/dev/refs_record.sh writes checksums and outcomes.
set -u
G=${G:-/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe}
ONLY=""; JOBS=6; SHARD_K=0; SHARD_N=0
for a in "$@"; do case "$a" in --only=*) ONLY="${a#--only=}";; --jobs=*) JOBS="${a#--jobs=}";;
  --shard=*/*) SHARD_K="${a#--shard=}"; SHARD_K="${SHARD_K%/*}"; SHARD_N="${a##*/}";; esac; done
T=$(mktemp -d)
for f in tools/dev/refs/*.tsv; do cat "$f"; echo; done | tr -d '\r' | grep -v '^#' | awk -F'\t' 'NF>=3' > "$T/rows"
dups=$(cut -f1 "$T/rows" | sort | uniq -d)
[ -n "$dups" ] && { echo "refs_check.sh: duplicate reference names across tools/dev/refs/*.tsv: $dups" >&2; rm -rf "$T"; exit 2; }
[ -n "$ONLY" ] && { awk -F'	' -v re="$ONLY" '$1 ~ re' "$T/rows" > "$T/r2"; mv "$T/r2" "$T/rows"; }
run_row() { # name how expected outfile mode [recorded outcome]
  local name="$1" how="$2" want="$3" out="$4" mode="$5" was="${6:-}" o got
  case "$how" in
    state_digest) o=$(timeout 600 "$G" --headless --path . -s tools/dev/state_digest.gd 2>&1); got=$(echo "$o" | grep -a '^digest=' | tail -1 | cut -d= -f2);;
    crowd_check) o=$(timeout 600 "$G" --headless --path . --fixed-fps 60 -s tools/dev/crowd_check.gd 2>&1); got=$(echo "$o" | grep -a -o 'checksum=-\?[0-9]*' | tail -1 | cut -d= -f2);;
    *) if [ "$mode" = par ]; then o=$(timeout 600 "$G" --headless --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/behaviour_check.gd -- $how 2>&1)
       else o=$(timeout 600 "$G" --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/behaviour_check.gd -- $how 2>&1); fi
       got=$(echo "$o" | grep -a -o 'checksum=-\?[0-9]*' | tail -1 | cut -d= -f2);;
  esac
  local res; res=$(echo "$o" | grep -a -o 'won=[a-z]* reason=[a-z_]* time=[0-9.]*' | tail -1)
  # the run's longest idle stretch, read the way gate.sh reads it (its BEHAVIOUR result line), so CI can judge the gates from these lines
  local idle; idle=$(echo "$o" | grep -a "BEHAVIOUR" | grep -a -E " (result|end) .*won=" | tail -1 | grep -a -o 'idle=[0-9.]*' | tail -1)
  [ -n "$res" ] && [ -n "$idle" ] && res="$res $idle"
  local st=OK
  if [ "${want#outcome:}" != "$want" ]; then echo "$o" | grep -a -q -- "${want#outcome:}" || st="MISMATCH(want ${want#outcome:})"
  elif [ "$got" != "$want" ]; then st="MISMATCH(want $want)"; fi
  local flip="" w0 w1
  if [ -n "$was" ] && [ -n "$res" ]; then
    w0=$(echo "$was" | grep -o 'won=[a-z]*'); w1=$(echo "$res" | grep -o 'won=[a-z]*')
    [ -n "$w0" ] && [ "$w0" != "$w1" ] && flip=" FLIP(was $was)"
  fi
  local sc; sc=$(echo "$o" | grep -a -o "scenes=[0-9]*" | tail -1); local er; er=$(echo "$o" | grep -a -c "SCRIPT ERROR\|previously freed")
  echo "$name: ${got:-?} $res $st$flip ${sc:-scenes=?} errs=$er" > "$out"
}
export -f run_row; export G
i=0; s=0
while IFS=$'\t' read -r name how want was; do
  i=$((i+1)); if echo "$name" | grep -q -E '_(none|play|toll|once)_[0-9]+$' || case " $how " in *" --board "*) true;; *) false;; esac; then
    s=$((s+1)); [ "$SHARD_N" -gt 0 ] && [ $(( (s-1) % SHARD_N )) -ne $((SHARD_K-1)) ] && continue
    printf '%s\t%s\t%s\t%s\t%s\n' "$i" "$name" "$how" "$want" "$was" >> "$T/par"
  elif [ "$SHARD_N" -gt 0 ]; then continue; else run_row "$name" "$how" "$want" "$T/$i.out" seq "$was"; fi
done < "$T/rows"
if [ -f "$T/par" ]; then
  awk -F'\t' -v d="$T" '{printf "%s\t%s\t%s\t%s/%s.out\t%s\n", $2, $3, $4, d, $1, $5}' "$T/par" | \
    xargs -P "$JOBS" -d '\n' -n 1 bash -c 'IFS=$'"'"'\t'"'"' read -r n h w f was <<< "$0"; run_row "$n" "$h" "$w" "$f" par "$was"'
fi
ok=0; bad=0; flips=0
for f in $(ls -v "$T"/*.out 2>/dev/null); do
  cat "$f"
  if grep -q ' MISMATCH(' "$f"; then bad=$((bad+1)); else ok=$((ok+1)); fi
  grep -q ' FLIP(' "$f" && flips=$((flips+1))
done
if [ "$flips" -gt 0 ]; then echo "outcome flips ($flips):"; for f in $(ls -v "$T"/*.out); do grep ' FLIP(' "$f" | sed 's/^/  /'; done; fi
echo "refs ok=$ok bad=$bad flips=$flips"
rm -rf "$T"
[ "$bad" -eq 0 ]
