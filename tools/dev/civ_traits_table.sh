#!/usr/bin/env bash
# Civilization Traits step 1 (Task 10, spec §7): plays the trait rows of tools/dev/refs/civ_traits.tsv and their twins -- the same rows
# minus --traits -- and writes the win table that compares them (docs/KAK_Civilization_Traits_Rulings.md, "The win table").
# usage: bash tools/dev/civ_traits_table.sh --out=DIR [--jobs=N] [--only=REGEX] [--timeout=S] [--table]   (from the project root; G= overrides Godot)
#   --out=DIR      where the runs and the table go (made if missing). A run already there with a result is not played again, so a batch
#                  cut short, or split with --only, picks up where it stopped; delete DIR for a fresh batch.
#   --jobs=N       parallel headless runs (default 4, for heavy.sh --slots=4)
#   --only=REGEX   only the trait rows whose name matches, and their twins
#   --timeout=S    seconds a run may take (default 600, refs_check.sh's); a run that times out has no result and is played again next time
#   --table        play nothing: write the table from the runs already in DIR
# A twin is played once for each mission and seed: the traits that share one share the same run (a headless fixed-fps run repeats
# itself exactly, as every reference row does), so the 36 rows take 21 twins.
# Writes, from every run in DIR:
#   DIR/rows.txt     the trait rows in refs_check.sh's line format: tools/dev/refs_record.sh DIR/rows.txt --checksums --only='^civ_traits_'
#                    writes their checksums and outcomes back into tools/dev/refs/civ_traits.tsv
#   DIR/twins.txt    the twins in the same format (no expected checksum: never a reference)
#   DIR/table.tsv    trait, scenario, seed, outcome with the trait, outcome without, change (same | won->lost | lost->won | ?), the trait's
#                    gain and cost (BEHAVIOUR trait=... in the run's output)
#   DIR/table.md     the same as a Markdown table, then wins with and without for each trait and mission
#   DIR/summary.txt  wins with / without for each trait, and a FLAG line for a trait that turns every row it won without into a loss
#                    (spec §7: a finding for the user, never tuned away)
set -u
G=${G:-/c/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe}
OUT=""; JOBS=4; ONLY=""; TABLE=0; LIMIT=600
for a in "$@"; do case "$a" in --out=*) OUT="${a#--out=}";; --jobs=*) JOBS="${a#--jobs=}";; --only=*) ONLY="${a#--only=}";;
  --timeout=*) LIMIT="${a#--timeout=}";; --table) TABLE=1;; *) echo "civ_traits_table.sh: unknown argument $a" >&2; exit 2;; esac; done
[ -n "$OUT" ] || { echo "civ_traits_table.sh: --out=DIR is needed" >&2; exit 2; }
TSV=tools/dev/refs/civ_traits.tsv
[ -f "$TSV" ] || { echo "civ_traits_table.sh: run from the project root ($TSV not found)" >&2; exit 2; }
mkdir -p "$OUT/runs"
# name <TAB> how <TAB> expected <TAB> recorded outcome, in the file's order.
tr -d '\r' < "$TSV" | grep -v '^#' | awk -F'\t' 'NF>=3' > "$OUT/all.tsv"
if [ -n "$ONLY" ]; then awk -F'\t' -v re="$ONLY" '$1 ~ re' "$OUT/all.tsv" > "$OUT/sel.tsv"; else cp "$OUT/all.tsv" "$OUT/sel.tsv"; fi

# The twin of a row: its name twin_<scenario>_play_<seed>, its command the row's without --traits.
twin_of() { # how -> "name<TAB>how"
  local how="$1" scen seed
  scen=$(echo "$how" | grep -o -- '--scenario=[^ ]*' | cut -d= -f2)
  seed=$(echo "$how" | grep -o -- '--seed=[^ ]*' | cut -d= -f2)
  printf 'twin_%s_play_%s\t%s\n' "$scen" "$seed" "$(echo "$how" | sed -E 's/ ?--traits=[^ ]*//; s/  +/ /g')"
}

run_one() { # key how expected recorded-outcome dir ("-" for an empty expected or outcome: read splits on runs of tabs)
  local key="$1" how="$2" want="$3" was="$4" dir="$5" o got res st="" flip="" w0 w1
  [ "$want" = "-" ] && want=""
  [ "$was" = "-" ] && was=""
  if [ -s "$dir/runs/$key.out" ] && grep -q ' won=' "$dir/runs/$key.out"; then return 0; fi
  o=$(timeout "$LIMIT" "$G" --headless --path . --fixed-fps 60 --audio-driver Dummy -s tools/dev/behaviour_check.gd -- $how 2>&1)
  got=$(echo "$o" | grep -a -o 'checksum=-\?[0-9]*' | tail -1 | cut -d= -f2)
  res=$(echo "$o" | grep -a -o 'won=[a-z]* reason=[a-z_]* time=[0-9.]*' | tail -1)
  if [ -n "$want" ]; then
    st=" OK"; [ "$got" != "$want" ] && st=" MISMATCH(want $want)"
  fi
  if [ -n "$was" ] && [ -n "$res" ]; then
    w0=$(echo "$was" | grep -o 'won=[a-z]*'); w1=$(echo "$res" | grep -o 'won=[a-z]*')
    [ -n "$w0" ] && [ "$w0" != "$w1" ] && flip=" FLIP(was $was)"
  fi
  echo "$o" | grep -a '^BEHAVIOUR trait=' > "$dir/runs/$key.traits"
  echo "$key: ${got:-?} $res$st$flip" > "$dir/runs/$key.out"
}
export -f run_one; export G LIMIT

if [ "$TABLE" -eq 0 ]; then
  : > "$OUT/jobs.tsv"
  while IFS=$'\t' read -r name how want was; do
    printf '%s\t%s\t%s\t%s\n' "$name" "$how" "${want:--}" "${was:--}" >> "$OUT/jobs.tsv"
  done < "$OUT/sel.tsv"
  while IFS=$'\t' read -r name how want was; do twin_of "$how"; done < "$OUT/sel.tsv" | sort -u | \
    awk -F'\t' '{ printf "%s\t%s\t-\t-\n", $1, $2 }' >> "$OUT/jobs.tsv"
  echo "civ_traits_table.sh: $(wc -l < "$OUT/jobs.tsv") runs ($(wc -l < "$OUT/sel.tsv") rows and their twins), $JOBS at a time, into $OUT"
  awk -F'\t' -v d="$OUT" '{ printf "%s\t%s\t%s\t%s\t%s\n", $1, $2, $3, $4, d }' "$OUT/jobs.tsv" | \
    xargs -P "$JOBS" -d '\n' -n 1 bash -c 'IFS=$'"'"'\t'"'"' read -r k h w was d <<< "$0"; run_one "$k" "$h" "$w" "$was" "$d"'
fi

# The table, from every row of the file whose run is in DIR (all of them, not only --only's).
: > "$OUT/rows.txt"; : > "$OUT/twins.txt"; : > "$OUT/pairs.tsv"; : > "$OUT/summary.txt"
while IFS=$'\t' read -r name how want was; do
  [ -s "$OUT/runs/$name.out" ] || continue
  cat "$OUT/runs/$name.out" >> "$OUT/rows.txt"
  tw=$(twin_of "$how" | cut -f1)
  id=$(echo "$how" | grep -o -- '--traits=[^ ]*' | cut -d= -f2)
  gc=$(grep -a "^BEHAVIOUR trait=$id " "$OUT/runs/$name.traits" 2>/dev/null | tail -1 | grep -o 'gain=[0-9]* cost=[0-9]*')
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$id" "$tw" "$(grep -o 'won=[a-z]* reason=[a-z_]*' "$OUT/runs/$name.out")" \
    "$(grep -o 'won=[a-z]* reason=[a-z_]*' "$OUT/runs/$tw.out" 2>/dev/null)" "${gc:-}" >> "$OUT/pairs.tsv"
done < "$OUT/all.tsv"
for f in $(ls "$OUT"/runs/twin_*.out 2>/dev/null | sort); do cat "$f" >> "$OUT/twins.txt"; done
awk -F'\t' -v tsv="$OUT/table.tsv" -v md="$OUT/table.md" -v sum="$OUT/summary.txt" '
  function won(s) { return s ~ /won=true/ ? 1 : (s ~ /won=false/ ? 0 : -1) }
  BEGIN { print "trait\tscenario\tseed\twith\twithout\tchange\tgain\tcost" > tsv
          print "| Trait | Mission | Seed | With the trait | Without | Change | Gain | Cost |" > md
          print "|---|---|---|---|---|---|---|---|" > md }
  { name = $1; id = $2; twin = $3; with = $4; without = $5; gc = $6
    scen = twin; sub(/^twin_/, "", scen); sub(/_play_[0-9]+$/, "", scen)
    seed = name; sub(/^.*_play_/, "", seed)
    a = won(with); b = won(without)
    change = (a < 0 || b < 0) ? "?" : (a == b ? "same" : (b == 1 ? "won->lost" : "lost->won"))
    gain = gc; sub(/^gain=/, "", gain); sub(/ .*$/, "", gain); cost = gc; sub(/^.*cost=/, "", cost)
    if (gc == "") { gain = "?"; cost = "?" }
    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", id, scen, seed, with, without, change, gain, cost > tsv
    printf "| %s | %s | %s | %s | %s | %s | %s | %s |\n", id, scen, seed, (with == "" ? "?" : with), (without == "" ? "?" : without), change, gain, cost > md
    if (!(id in rows)) order[++n] = id
    key = id SUBSEP scen
    if (!(key in mrows)) { morder[++mn] = key }
    rows[id]++; mrows[key]++
    if (a == 1) { wins[id]++; mwins[key]++ }
    if (b == 1) { base[id]++; mbase[key]++ }
    if (change == "won->lost") lost[id]++
    if (change == "lost->won") gained[id]++
    if (change == "?") unplayed[id]++ }
  END {
    print "" > md
    print "| Trait | Mission | Wins with | Wins without |" > md
    print "|---|---|---|---|" > md
    for (i = 1; i <= mn; i++) { split(morder[i], k, SUBSEP)
      printf "| %s | %s | %d of %d | %d of %d |\n", k[1], k[2], mwins[morder[i]], mrows[morder[i]], mbase[morder[i]], mrows[morder[i]] > md }
    for (i = 1; i <= n; i++) { id = order[i]
      printf "%s: rows %d, wins with %d, wins without %d, won->lost %d, lost->won %d, unplayed %d\n", id, rows[id], wins[id], base[id],
        lost[id], gained[id], unplayed[id] > sum
      if (base[id] > 0 && lost[id] == base[id] && unplayed[id] == 0)
        printf "FLAG %s: every row it won without (%d of %d) is lost with it -- for the user (spec 7), not tuned away\n", id, base[id], rows[id] > sum }
  }' "$OUT/pairs.tsv"
echo "civ_traits_table.sh: $(wc -l < "$OUT/rows.txt") rows and $(wc -l < "$OUT/twins.txt") twins played; table in $OUT/table.tsv, $OUT/table.md"
cat "$OUT/summary.txt"
grep -q ' MISMATCH(' "$OUT/rows.txt" && echo "civ_traits_table.sh: rows to record: bash tools/dev/refs_record.sh $OUT/rows.txt --checksums --only='^civ_traits_'"
exit 0
