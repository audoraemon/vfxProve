# Card art kit (Tarot Mission Cards)

Codex CLI paints full images only (no alpha), so kit pieces are painted on flat #FF00FF and keyed in the fit step.
Paths below are from the repo root; raw output lives outside every repo in `C:/BURIN_NITRO/Godot/card_art_raw/`.

**The scenes are oil paintings since 2026-12-25** (`docs/superpowers/specs/2026-12-24-oil-mission-cards-design.md`; raw art in `card_art_raw/oil/`):
`python tools/dev/card_art/oil_prompts.py <raw dir>` writes a prompt per card, `bash tools/dev/card_art/oil_paint.sh <raw dir> <first>:<twin> ...`
paints them four at a time (the twin is the finished first painting in the other light), then steps 4 to 6 below. Four cards (warning,
tax_collector, trial, crusade) and the metal pieces were painted by hand-written prompts, kept as `prompt.txt` beside each raw picture.
A new mission: add its brief to `oil_prompts.CARDS`, its phrase and living touches to `CardLore`, its twin to `MissionCardArt.TWINS`.
To see chosen cards in the game: `--show=cards-fan-five --fan-ids=<id>,<id>`.

Steps 1 to 3 made the first, pixel set (tag `kak-pixel-cards`); they still make the seal, gem, symbols and back.

1. Prompts: edit the briefs in `make_prompts.py`, run it; it writes `prompts/<name>.txt` (19 scenes, frame, banner, medallion, plate, seal_gem, symbols, back).
2. Paint: `bash tools/dev/card_art/paint.sh <raw dir> <name>...` (3 at once; give at most 6 names per call, ~2-3 min each).
   Existing `<raw>/<name>/<name>.png` is skipped.
3. Re-roll one piece: `bash tools/dev/card_art/paint.sh --again <raw dir> <name>` (replaces its png; the old one is gone, copy it first to keep it).
   seal, seal_cracked and gem come from the one `seal_gem` sheet; symbol_* from `symbols`; laurel from `marks` (its sun and moon are not used).
   Day and night: `<id>_day` / `<id>_night` are the finished `<id>` repainted by the other light (paint.sh hands the finished painting over as
   the reference), so paint `<id>` first. Every mission needs both, unless it always plays by day; list it in `MissionCardArt.TWINS`.
   `market_panic.png` itself is the `market_panic_night` repaint: its first painting had a dusk sky.
4. Fit: `python tools/dev/card_art/fit_cards.py <raw dir> <raw dir>/fitted` writes scenes (768x1152 WebP), `kit/` pieces
   (6 metals via `METAL_STOPS`, medallion capped at 192 px) and prints `FRAME_SLICE_PX`.
5. Contact sheet: `python tools/dev/card_art/contact_sheet.py <raw dir>/fitted <raw dir>/contact_sheet.png`.
6. Gallery of every card as the game draws it: `godot --path . --script res://tools/dev/card_art/gallery.gd -- --out=<file.png> --look=night|day` (a window opens).

Python needs PIL, numpy, scipy; read/write text files with encoding='utf-8'. Codex's `-o last.txt` is written inside each name's raw folder.
Keying reuses `is_key`/`key_mask`/`despill` from `tools/dev/descend_art/fit_layers.py`.

Source overrides: `<raw dir>/overrides/gem/seal_gem.png`, if present, replaces the gem only (seal and seal_cracked still come from
`seal_gem/seal_gem.png`). Currently it holds the first-round sheet (crisp white diamond). Delete the file to use the new sheet's gem.
