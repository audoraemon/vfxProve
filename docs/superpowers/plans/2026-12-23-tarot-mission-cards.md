# Tarot Mission Cards Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remake the World Map's mission cards as Tarot flip cards: a painted scene in a tier-metal frame on the front, the card's facts on the back, with hover, flip, deal, choose and living-card motion, three procedural sounds, the card on Prepare and in the Descend vortex.

**Architecture:**
- **Data.** `CardLore` holds the fate lines and living-overlay points. `MissionCardArt` looks up paintings, kit pieces, metals, symbols and emblems.
- **Drawing.** `TarotCard` is static and stateless: face geometry, front and back drawing, text layout. It draws on any CanvasItem, so the fan, Prepare and the vortex share it.
- **Views.** `TarotCardView` is one card in the fan, a Control with its own animation state. It has two child canvases: art (linear filter with mipmaps) and ink (nearest).
- **WorldMap** keeps the fan: layout, input, flip, pick, deal and choose clocks, tips.
- **Art.** Painted with Codex CLI, fitted by `tools/dev/card_art/fit_cards.py`, committed only after the user approves the contact sheet.

**Tech Stack:** Godot 4.7.2 GDScript, the headless test runner (`tests/run_part.gd`), Python 3.12 (PIL, numpy, scipy) for art and sound, Codex CLI 0.172.0 (`$imagegen`).

**Spec:** `docs/superpowers/specs/2026-12-23-tarot-mission-cards-design.md` (approved by the user 2026-12-23). Concepts are in `docs/superpowers/specs/assets/tarot-cards/`.

## Global Constraints

**Text and art**
- No text baked into any painting. The game draws the name, numeral, fate line and every word on the back in its own fonts.
- UiTheme rules: text is never under 11 u (`UiTheme.TEXT_S` / `SIZE_SMALL` = 11) and never uses hairline outlines. `tests/test_ui_scale.gd` lints both, plus literal or UPPER_CASE widths.
- No line of today's card is lost: type, tier badge, name, "▲ raised from I", goal, the "+" tier lines, the trait band, pay, DESCEND. Text wraps and clips with ".." as today.
- Cards draw in the 640x360 design frame (`UiScale.design_frame`), at integer UiScale.

**Input and motion**
- Enter never waits for an animation. No animation blocks input, and the fan works by keyboard alone.
- Deal: at most about 1.2 s, and any input skips it.
- Flip: about 0.35 s. Short transitions (`Settings.short_transitions`): no deal flight, no card rise, cards appear face up, flips take 0.1 s.
- Living-card motion is subtle. The text on the back never moves.
- Nothing is created per frame: no Controls, no RandomNumberGenerator.
- Hidden or covered cards do not animate.

**Gameplay**
- Card dealing (`MissionCards`), pay, traits and the Faith Altar floor are unchanged.
- No reference row, gate or route moves. This is render, input and sound only.

**Sound**
- Sounds are procedural scripts under `tools/audio/procedural/`.
- Never library audio: no Sonniss, Stable Audio, ElevenLabs or `C:/BURIN_NITRO/SoundLibrary`. The repo is public.

**Running and committing**
- Godot: `C:/BURIN_NITRO/Godot/Godot_v4.7.2-stable_win64_console.exe` (headless) and `..._win64.exe` (windowed).
  - Run `--headless --path . --import` after adding a `class_name`.
  - Light runs (one or two focused suites, an import, a capture) run directly.
  - The whole suite, many reference rows, FLOW and land go through `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/heavy.sh "Tarot: <what>" -- <cmd>`.
- Focused suite: `$G --headless --path . --audio-driver Dummy --script res://tests/run_part.gd -- --part=1 --of=1 --only=<file substring>`. It passes with "failures=0" and no "SCRIPT ERROR".
- New test files are registered in `tests/run_all.gd` SUITES.
- Scripted windowed runs use `user://test_*` files, never `kak_save.cfg` or `kak_settings.cfg`.
- Stage files by name, never `git commit -a`. Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Generated art is shown to the user (contact sheet and in-game captures) before it is committed.

## Review Focus

1. **Rapid clicks mid-flip.** Clicking card A, then B, then B again must leave no card flipped, never two. Pinned in Task 4 (`_flip_one_at_a_time`).
2. **Enter or DESCEND during the deal or the choose rise.** Exactly one "descend" is emitted. Pinned in Task 5 (`_enter_during_motion_emits_once`).
3. **The mouse is on card A while the arrows focus card B.** Exactly one card is lit (the focus), and Space flips the focused card, not the hovered one. Pinned in Task 4 (`_space_flips_focus`).
4. **A card id with no painting.** Hidden Tier 3-5 missions, campaign/DEV ids, an unknown id and the guided night all get a painting, symbol and fate line, never null. Pinned in Task 1 (`_fallbacks`) and Task 9 (`_every_dealt_card_painted`).
5. **A window that is not 16:9, or a resize while the fan is open.** Cards stay inside the design frame and crisp. Pinned in Task 8 (real-path captures at 1280x720, 1920x1080 and 2560x1080).

---

## File map

| File | Responsibility |
|---|---|
| `src/game/ui/card_lore.gd` (new) | `CardLore`: fate line and living-overlay points per mission id |
| `src/game/ui/mission_card_art.gd` | `MissionCardArt`: scene painting and fallback chain, kit pieces, metal per tier, symbol slug, god emblem, day list |
| `src/game/ui/tarot_card.gd` (new) | `TarotCard`: static face data, front and back geometry, front and back drawing (art and ink parts), text layout and fit measuring |
| `src/game/ui/tarot_card_view.gd` (new) | `TarotCardView`: one fan card, a Control with flip, lift, deal, choose, curl, glint and shine state and two child canvases |
| `src/game/ui/world_map.gd` | The fan: tarot layout statics, views, flip, input, pick with rise, deal clock, seal state, tip rects, `--fan-demo` |
| `src/game/tips/tip_book.gd` | `wm_card` text and `wm_wishes` trigger (`card_flipped`) |
| `src/game/ui/prepare_screen.gd` | `portrait_rect()` and the art-only card portrait in the briefing panel |
| `src/game/ui/descend_transition.gd` | The card at the centre of the Chamber picture (`chamber_card_rect()`, `_chamber_card`) |
| `src/game/game.gd` | Passes `short_transitions` to WorldMap; `descend_info()["card"]`; new `--show` hooks |
| `src/audio/sfx.gd`, `tools/audio/procedural/cards/*.py`, `assets/audio/cards/*.wav`, `tools/audio/loudness.tsv` | The `card_deal`, `card_flip` and `card_choose` cues |
| `tools/dev/card_art/` (new) | Prompts, `paint.sh`, `fit_cards.py`, `contact_sheet.py` |
| `assets/cards/*.png`, `assets/cards/kit/*.png` | Fitted art (Task 9, after the user approves it) |
| `tests/test_tarot_card.gd` (new); `tests/test_world_map.gd`, `test_tip_rects.gd`, `test_tip_book.gd`, `test_sfx_catalog.gd`, `test_descend_transition.gd`, `test_descend_game.gd`, `test_descend_screens.gd`, `test_guided_night.gd` | Tests |

## Painted set (spec §8)

**Scene paintings, 18 + the fallback**
- Tier 1: `warning`, `tax_collector`, `spoiled_harvest`, `lost_lamb`, `first_prayers`.
- Tier 2: `three_omens`, `feud`, `mask`, `usurper`, `trial`.
- Hunts: `hide_faithful`, `silence_witness`.
- `crusade`.
- Retired missions the Capital can host: `miras_house`, `broken_lanterns`, `bell_ringers`, `market_panic`, `informer`.
- The fallback: `unknown`.

**Kit pieces** (all metal pieces painted once in silver, then recoloured):
- `frame_<metal>`, `banner_<metal>`, `medallion_<metal>`, `plate_<metal>`, for metal in `bronze`, `silver`, `gold`, `gilded`, `radiant`, `dark`;
- `gem`, `seal`, `seal_cracked`, `back`;
- `symbol_<slug>` for intercept, kill, destroy, protect, cult, omens, feud, mask, usurper, trial, anchors, break, three_acts, hunt, crusade.

**Fate lines** (Claude's drafts per spec §3.1; the user reviews them with the paintings). Each is at most 42 characters so it fits two lines at the 5-card width.

| id | fate line |
|---|---|
| warning | A star falls. Who will wake the bell? |
| tax_collector | The crown counts its coin tonight. |
| spoiled_harvest | Bread for the crown, or rot for all? |
| lost_lamb | One lamb strays from the Temple's fold. |
| first_prayers | The poor kneel where no one watches. |
| three_omens | Three crowds wait for a sign. |
| feud | One spark, and the truce burns. |
| mask | Two Eyes hide among twelve faces. |
| usurper | A captain falls. Who takes his chair? |
| trial | The town will judge. Will you let it? |
| hide_faithful | The Inquisition knocks at every door. |
| silence_witness | Four mouths carry your name. |
| crusade | Halcyon's host is at the gate. |
| miras_house | Her journal waits for the grieving. |
| broken_lanterns | Six flames watch the night. Break them. |
| bell_ringers | Three bells, three ringers, one night. |
| market_panic | The fair is full. Let it run. |
| informer | One man holds the names. Find him. |
| unknown | No one has seen this night yet. |

**Scene briefs** (Task 2's prompts; the goal's symbols must read at card size and sit in the middle 80 % of the height):

| id | look | subject and symbols |
|---|---|---|
| warning | night | Walled town from high above; a bright falling star; three small lantern runners in the streets heading for the Temple, whose bell tower glows |
| tax_collector | night | A tax collector in a fine coat and two deputies at a poor debtor's door; a strongbox of coins on a cart; the Citadel above, its treasury window lit |
| spoiled_harvest | night | Three granaries by a road under a harvest moon; crows and a sickly green mist over the grain sacks; carts hauling grain uphill to the Citadel |
| lost_lamb | night | A young acolyte in a pale robe hiding in an alley; Temple men with torches searching; the open west gate far off under the moon |
| first_prayers | night | Three poor figures kneeling at an old stone well shrine by one candle in a backstreet; a Temple patrol lantern passing at the far end |
| three_omens | day | A square in the morning; three separate crowds, each round a robed priest with a sun emblem; strange signs in the sky (birds wheeling in a ring, a halo round the sun) |
| feud | day | A narrow street where a Town Watch patrol (blue) and Temple wardens (white and gold) square up, a fist raised; behind, two captains at a table with an unsigned parchment |
| mask | day | A crowd of twelve townsfolk walking toward the Temple; two of them hooded, eyes glinting; a pale mask lying on the cobbles |
| usurper | day | The town hall steps; a captain's empty chair and a fallen helmet; a lieutenant kneeling in prayer; a rival sergeant's long shadow; council banners |
| trial | day | Sunlit square; a robed judge raising golden scales; a bound prisoner kneeling between guards; the gallows behind; a crowd (repaint of the approved concept, art only) |
| hide_faithful | night | Inquisitors with red lanterns going house to house; believers slipping out of a small door in the town wall |
| silence_witness | night | Four small witnesses running on roads and a bridge toward a Temple lantern tower; a vast shadow over the town |
| crusade | night | A crusader host with sun banners and a battering ram before the town gate; torches, ladders, defenders on the walls |
| miras_house | night | A small candlelit house; a woman's journal open on a table by the window; grieving figures in black coming down the lane |
| broken_lanterns | night | Six shrine lanterns with holy flames across the rooftops, one shattered and dark; Vigil keepers with tapers |
| bell_ringers | night | Three watch posts, each with a bell; ringers climbing ladders to ring them; the town asleep below |
| market_panic | dusk | A crowded fair with lantern-lit stalls; people scattering in panic, a stall overturned; guards closing the market gate |
| informer | night | A hooded informer in a tavern corner passing a list of names; four contacts in the shadows; the Temple seen through the window |
| unknown | night | A town hidden under thick cloud, one unknown light glowing through; a mysterious unopened night |

---

### Task 1: Card lore and art lookups

**Files:**
- Create: `src/game/ui/card_lore.gd`, `tests/test_tarot_card.gd`
- Modify: `src/game/ui/mission_card_art.gd`, `tests/run_all.gd` (register `res://tests/test_tarot_card.gd`)

**Interfaces:**

`CardLore` (`class_name CardLore extends RefCounted`):
- `FATE: Dictionary` (id -> String): the 19 rows of the fate table above.
- `UNKNOWN := "unknown"`.
- `LIFE: Dictionary` (id -> Array of Dictionary): each entry is `{"kind": "glint" | "flicker" | "drift", "at": Vector2 (0..1 of the art window), "size": float (fraction of the art width), "period": float (s)}`, at most 4 per id.
  - In this task only `"unknown"` has entries: one `"drift"` over the cloud, one `"glint"` on the light.
  - The other ids get their points in Task 9, after the paintings exist.
- `static func fate(id: String) -> String`: the guided night (`TutorialNight.is_id`) gives `warning`'s line; an id not in `FATE` gives `FATE["unknown"]`.
- `static func life(id: String) -> Array`: the same fallbacks; never null.

`MissionCardArt` additions (`texture(id)`, `clear()` and `DAY` keep their contract):
- `PAINTED: PackedStringArray`: the 18 ids of the painted set.
- `UNKNOWN := "unknown"`.
- `METALS := ["bronze", "silver", "gold", "gilded", "radiant"]`, `DARK := "dark"`.
- `KIT := "res://assets/cards/kit/%s.png"`.
- `FRAME_SLICE_PX := 96`: the nine-slice corner in frame texture pixels. Task 9 sets the real value from the fit script.
- `static func texture(id: String) -> Texture2D`: `assets/cards/<id>.png`, else `assets/cards/unknown.png`, else today's tinted placeholder. Guided night maps to `warning` as today. Never null.
- `static func metal(tier: int, dark: bool) -> String`: `DARK` when dark; else `METALS[clampi(tier, 1, 5) - 1]`.
- `static func piece(name: String) -> Texture2D`: `KIT % name`, or null when the file is missing. A miss is cached too.
- `static func symbol_slug(card_type: String) -> String`:
  - lowercase, spaces to `_`;
  - `"Lantern Hunt"` to `"hunt"`, `"Crusade"` to `"crusade"`, `"Guided night"` to `"intercept"`, `""` to `"hunt"`.
- `static func emblem(god_type: String) -> Texture2D`: `res://assets/pixellab/god_select/emblem_<god_type>_1.png`, or null.
- `static func is_day(id: String) -> bool`: `DAY.has(id)`.

- [ ] **Step 1: Write the failing tests in `tests/test_tarot_card.gd`**

`static func run(t)` calls `_lore(t)`, `_fallbacks(t)` and `_art_lookups(t)`:

```gdscript
static func _lore(t) -> void:
	for id: String in MissionCardArt.PAINTED:
		t.check(CardLore.FATE.has(id) and CardLore.fate(id).length() <= 42, "fate line for %s (%s)" % [id, CardLore.fate(id)])
	t.check(MissionCardArt.PAINTED.size() == 18, "eighteen painted missions (%d)" % MissionCardArt.PAINTED.size())
	for id: String in CardLore.LIFE:
		var items: Array = CardLore.LIFE[id]
		t.check(items.size() <= 4, "%s: at most 4 living touches" % id)
		for it: Dictionary in items:
			t.check(["glint", "flicker", "drift"].has(it.kind) and Rect2(0, 0, 1, 1).has_point(it.at) and float(it.size) > 0.0 and float(it.period) > 0.0, "%s: a living touch in range (%s)" % [id, it])

static func _fallbacks(t) -> void:
	t.check(CardLore.fate(TutorialNight.ID) == CardLore.fate("warning"), "the guided night has the Warning's fate line")
	t.check(CardLore.fate("long_night") == CardLore.FATE["unknown"] and CardLore.fate("no_such_id") == CardLore.FATE["unknown"], "an unpainted mission has the unknown fate")
	t.check(CardLore.life("no_such_id") == CardLore.LIFE["unknown"], "an unpainted mission has the unknown living touches")
	for id in ["long_night", "no_such_id", TutorialNight.ID, "crusade", "hide_faithful"]:
		t.check(MissionCardArt.texture(id) != null, "%s has a picture" % id)

static func _art_lookups(t) -> void:
	t.check(MissionCardArt.metal(1, false) == "bronze" and MissionCardArt.metal(2, false) == "silver" and MissionCardArt.metal(5, false) == "radiant", "metal per tier")
	t.check(MissionCardArt.metal(9, false) == "radiant" and MissionCardArt.metal(0, false) == "bronze" and MissionCardArt.metal(2, true) == "dark", "metal clamps; dark for Hunt/Crusade")
	t.check(MissionCardArt.symbol_slug("Three acts") == "three_acts" and MissionCardArt.symbol_slug("Lantern Hunt") == "hunt" and MissionCardArt.symbol_slug("Crusade") == "crusade" and MissionCardArt.symbol_slug("Guided night") == "intercept", "symbol slugs")
	for type: String in TierBook.TYPES.values():
		t.check(MissionCardArt.symbol_slug(type) != "", "a slug for %s" % type)
	t.check(MissionCardArt.piece("no_such_piece") == null and MissionCardArt.piece("no_such_piece") == null, "a missing kit piece is null, twice")
	t.check(MissionCardArt.emblem("ruin") != null and MissionCardArt.emblem("no_god") == null, "god emblem lookup")
	t.check(MissionCardArt.is_day("trial") and not MissionCardArt.is_day("warning"), "day list")
```

- [ ] **Step 2: Import, then run the tests and see them fail.** Run `$G --headless --path . --import`, then the focused suite with `--only=test_tarot_card`. Expected: SCRIPT ERROR or failures, because `CardLore` does not exist yet.
- [ ] **Step 3: Implement `CardLore` and the `MissionCardArt` additions** with the interfaces above and the fate table verbatim.
- [ ] **Step 4: Run the tests and see them pass.**
  - `--only=test_tarot_card`: failures=0.
  - `--only=test_guided_night` and `--only=test_world_map`: still failures=0, because `texture()` keeps its contract.
- [ ] **Step 5: Commit**

```bash
git add src/game/ui/card_lore.gd src/game/ui/card_lore.gd.uid src/game/ui/mission_card_art.gd tests/test_tarot_card.gd tests/test_tarot_card.gd.uid tests/run_all.gd
git commit -m "feat(cards): card lore (fate lines, living touches) and tarot art lookups"
```

---

### Task 2: Art kit: prompts, paintings, fit script, contact sheet (not committed)

This is a parallel track: the code tasks never wait for it.
- It writes only `tools/dev/card_art/` and the raw folder `C:/BURIN_NITRO/Godot/card_art_raw/` (outside every repo).
- It **does not commit**. The fitted art and these tools are committed in Task 9, after the user approves the contact sheet.
- No PixelLab.

**Files:**
- Create: `tools/dev/card_art/prompts/<name>.txt`:
  - 19 scenes;
  - `frame`, `banner`, `medallion`, `plate`, `seal_gem`, `symbols`, `back`.
- Create: `tools/dev/card_art/paint.sh`, `tools/dev/card_art/fit_cards.py`, `tools/dev/card_art/contact_sheet.py`, `tools/dev/card_art/README.md`.

**Interfaces:**
- `bash tools/dev/card_art/paint.sh <raw dir> <name>...`:
  - for each name, makes `<raw>/<name>/` and copies the style refs in;
  - runs `codex exec --skip-git-repo-check -s workspace-write -C <raw>/<name> -i ref_concept_warning.png -i ref_concept_trial.png -i ref_map.png -o last.txt - < prompts/<name>.txt`, at most 3 at once;
  - skips a name whose `<name>.png` already exists, unless `--again` is given.
- Style refs:
  - `docs/superpowers/specs/assets/tarot-cards/concept_warning_front.png`;
  - `docs/superpowers/specs/assets/tarot-cards/concept_trial_front.png`;
  - `assets/chamber/map.png`, downscaled to 1024 wide.
- `python tools/dev/card_art/fit_cards.py <raw dir> <out dir>`. It writes `<out>/<id>.png` and `<out>/kit/<piece>.png` and prints `FRAME_SLICE_PX=<n>`.
  - **Scenes:** box-downscale to 512x768 and quantize to `COLOURS = 128` with no dither.
  - **Metal pieces** (`frame`, `banner`, `medallion`, `plate`):
    - cut the #FF00FF key to alpha with a hard edge, using `is_key` from `tools/dev/descend_art/fit_layers.py`;
    - for each of the 6 metals, recolour the silver master by a luminance gradient map (`METAL_STOPS`, three stops each; dark has gold highlights);
    - the frame is 512x768.
  - **`seal_gem`:** split into `seal`, `seal_cracked` and `gem` by connected components, left to right.
  - **`symbols`:** cut a 4x4 grid into the 15 `symbol_<slug>` pieces, row by row in the slug order of the painted set; the 16th cell is unused.
  - **`back`:** a 512x768 parchment.
- `python tools/dev/card_art/contact_sheet.py <out dir> <png>` writes one sheet:
  - every scene at game size (116x197 u at 3 px/u) and at 2x;
  - every metal's frame, banner, medallion and plate;
  - symbols, seal, gem and back.

- [ ] **Step 1: Write the prompts.**
  - Every prompt starts: "Use the $imagegen skill to generate ONE image and save it in the current directory as <name>.png (portrait, 1024x1536). Do not write code, do not edit any other file."
  - The `symbols` and `seal_gem` sheets are square 1024x1024.
  - **Scenes:** "a Tarot card's painted scene ONLY: no frame, no border, no text, no letters, no banner; the painting fills the image edge to edge". Then the style sentence from the concepts ("highly detailed pixel-art painting in exactly the style of the attached references; dark-fantasy medieval kingdom; light from the upper left"), the scene brief's look, and its subject row verbatim.
  - **Metal pieces:** "on a flat pure #FF00FF background, nothing else on it; polished engraved SILVER; no text, no letters, no numerals, no gem".
    - The frame adds: "an ornate Tarot card frame border only; the whole inside of the frame is flat #FF00FF; ornate corners; between the corners the four edges are plain straight engraved bands that repeat, so the frame can be stretched".
    - The banner, medallion and plate are blank (they hold game text).
  - **`seal_gem`:** "three objects side by side on flat #FF00FF: an unbroken red wax seal, the same seal cracked across, a small clear white faceted gem".
  - **`symbols`:** "a 4x4 grid of 15 small engraved silver emblems on flat #FF00FF, one per cell, the last cell empty". Name them in slug order:
    - intercept: a hand stopping an arrow;
    - kill: a dagger;
    - destroy: a torch over a broken sheaf;
    - protect: a shield;
    - cult: a candle;
    - omens: an eye in a sun;
    - feud: two crossed fists;
    - mask: a mask;
    - usurper: a cracked crown;
    - trial: scales;
    - anchors: a shrine lantern;
    - break: a broken chain;
    - three_acts: three moons;
    - hunt: a lantern with an eye;
    - crusade: a sword over a sun cross.
  - **`back`:** "aged parchment, plain, edge to edge, no text, no symbol".
- [ ] **Step 2: Write `paint.sh`, `fit_cards.py` and `contact_sheet.py`.**
- [ ] **Step 3: Paint.** Run `bash tools/dev/card_art/paint.sh C:/BURIN_NITRO/Godot/card_art_raw <all 26 names>` (about 2-3 min per image, 3 at once). Then check that every `<name>.png` exists.
- [ ] **Step 4: Fit and build the contact sheet.** Run `python tools/dev/card_art/fit_cards.py C:/BURIN_NITRO/Godot/card_art_raw C:/BURIN_NITRO/Godot/card_art_raw/fitted`, then `python tools/dev/card_art/contact_sheet.py C:/BURIN_NITRO/Godot/card_art_raw/fitted C:/BURIN_NITRO/Godot/card_art_raw/contact_sheet.png`.
- [ ] **Step 5: Report** the contact sheet path, `FRAME_SLICE_PX`, and any image that failed or broke the brief (text painted in, frame in a scene, wrong light). **Do not commit.** The controller reviews it as art director, re-rolls weak ones with `paint.sh --again <name>`, and shows the user.

---

### Task 3: TarotCard: face geometry, drawing, text

**Files:**
- Create: `src/game/ui/tarot_card.gd`
- Modify: `tests/test_tarot_card.gd` (add `_front_layout`, `_names_fit`, `_back_fits`, `_draw_smoke`)

**Interfaces:**

`TarotCard` (`class_name TarotCard extends RefCounted`, all static):
- `const TAROT := 1.7`: height divided by width.
- `static func face(card: MissionCard, name: String, tx: Dictionary, god_type: String, unplayed: bool, cracked: bool) -> Dictionary`. It returns:
  - `{"id", "name", "tier", "own_tier", "dark" (card.hunt or card.crusade), "metal" (MissionCardArt.metal), "symbol" (symbol_slug(tx.type)), "fate" (CardLore.fate), "god", "unplayed", "cracked", "tx"}`;
  - `tx` is `WorldMap.card_text()`'s dictionary.
- `static func front_layout(r: Rect2, name: String) -> Dictionary`. It returns:
  - `{"border": float, "medallion": Rect2, "banner": Rect2, "name_lines": PackedStringArray, "art": Rect2, "plate": Rect2, "symbol": Rect2, "seal": Rect2, "gem": Rect2}`.
  - The name is in `WorldMap.bold()` at `WorldMap.NAME_SIZE`, at most 2 lines. The banner grows to 2 lines; the art window shrinks.
  - The fate plate holds 2 lines at `SIZE_SMALL`.
  - Starting values (builder tunes): border `round(w * 0.07)`; medallion diameter `round(w * 0.17)`, centred on the top border; symbol 14x14 at the art's bottom-left; seal 20x22 at the art's bottom-right; gem 10x10 on the bottom border's centre.
- `static func back_layout(r: Rect2) -> Dictionary`. It returns `{"text": Rect2, "band": Rect2, "pay": Rect2, "descend": Rect2}`:
  - `text`: the room for type and badge, name, raised tag, goal and tier lines (the same order and line budgets as today's `_body`);
  - `band`: the trait band, the same height on every card;
  - `pay`: the two pay lines;
  - `descend`: the DESCEND button.
- `static func draw_front_art(on: CanvasItem, r: Rect2, f: Dictionary, fx: Dictionary) -> void`:
  - draws the painting cover-cropped into `art`, the `frame_<metal>` nine-slice using `FRAME_SLICE_PX`, banner, medallion and plate pieces, the gem tinted `WorldMap.GOD_COL[god]`, and the symbol;
  - the seal when `unplayed` (`seal_cracked` when `cracked`);
  - `gilded` adds gems at the 4 corners; `radiant` adds a soft pulse glow;
  - the living touches (`CardLore.life`) at `fx.t`, the foil shine band at `fx.shine` (skipped when -1), the glint at `fx.glint` (skipped when -1), the corner curl at `fx.curl` (0..1) with a small "↻" drawn by the ink part;
  - **a missing kit piece falls back** to a drawn metal border in the metal's mid colour, so this works before the art lands.
- `static func draw_front_ink(on: CanvasItem, r: Rect2, f: Dictionary, fx: Dictionary) -> void`: the name lines centred on the banner, the roman numeral (`WorldMap._roman(tier)`) on the medallion, the fate line on the plate, and the curl's "↻" when `fx.curl > 0`.
- `static func draw_back_art(on: CanvasItem, r: Rect2, f: Dictionary, fx: Dictionary) -> void`:
  - the `back` parchment (or `WorldMap.CARD` when missing);
  - the god emblem watermark (`MissionCardArt.emblem(god)`, modulated by the god's colour at alpha 0.14, large and centred);
  - the frame; the band's ground and chips; the DESCEND plate (`WorldMap.WAX`, lit when `fx.lit > 0.5`).
- `static func draw_back_ink(on: CanvasItem, r: Rect2, f: Dictionary, fx: Dictionary) -> void`: every line of today's card from `f.tx`, in today's order. Dark cards use `HUNT_GOLD` ink.
- **Text helpers**, moved from `WorldMap._body`, `_para`, `_wrap` and `_width`, with the canvas as the first parameter:
  - `static func wrap(s: String, room: float, size: int, face: Font) -> PackedStringArray`;
  - `static func back_text_fits(r: Rect2, tx: Dictionary) -> bool`: measures without drawing and is true when nothing is clipped.
  - Delete `WorldMap._body`, `_body_clipped`, `band_rect`, `ART_H`, `BAND_H` and `SEAL_H` once nothing uses them. Keep `WorldMap._clip`, `_wrap` and `_width` while the plate uses them.

- [ ] **Step 1: Write the failing tests**

```gdscript
static func _front_layout(t) -> void:
	for w in [116.0, 150.0]:
		var r := Rect2(100.0, 50.0, w, roundf(w * TarotCard.TAROT))
		var L := TarotCard.front_layout(r, "The Broken Harvest")
		for key in ["medallion", "banner", "art", "plate", "symbol", "seal", "gem"]:
			t.check(r.grow(2.0).encloses(L[key]), "%d wide: %s inside the card (%s)" % [w, key, L[key]])
		t.check(not L.banner.intersects(L.art) and not L.art.intersects(L.plate) and L.art.size.y > r.size.y * 0.45, "%d wide: banner, art, plate stacked; art is the card's bulk" % w)
		t.check(L.art.encloses(L.symbol) and L.art.encloses(L.seal), "%d wide: symbol and seal sit on the art" % w)

static func _names_fit(t) -> void:
	var r := Rect2(0.0, 0.0, 116.0, roundf(116.0 * TarotCard.TAROT))
	for id: String in MissionCardArt.PAINTED:
		var name := MissionBook.get_mission(id).name
		var L := TarotCard.front_layout(r, name)
		t.check(L.name_lines.size() >= 1 and L.name_lines.size() <= 2, "%s: name in 1-2 lines at the 5-card width (%s)" % [id, L.name_lines])
		t.check(TarotCard.wrap(CardLore.fate(id), L.plate.size.x - 6.0, UiTheme.SIZE_SMALL, null).size() <= 2, "%s: fate line in 2 lines" % id)

static func _back_fits(t) -> void:
	# Every Tier 1-2 card at its own tier and every ScaleBook row, on the back at its fixed size (WorldMap.BACK_SIZE): nothing clipped.
	var map := WorldMap.new()
	map.setup(_slot(2))
	var r := Rect2(Vector2(240.0, 26.0), WorldMap.BACK_SIZE)
	var bad := PackedStringArray()
	for job in _all_card_jobs():  # [id, own_tier, tier] for MissionCardArt.PAINTED plus every ScaleBook.card_lines row, as test_world_map._text_above_band builds them
		if not TarotCard.back_text_fits(r, map.card_text(MissionCard.make(job[0], job[1], job[2]))):
			bad.append("%s@%d" % [job[0], job[2]])
	t.check(bad.is_empty(), "the back fits every card's text (%s)" % [bad])
	map.free()

static func _draw_smoke(t) -> void:  # async: run() awaits it, as test_tip_rects' run awaits its helpers
	# All four draw calls run on a plain canvas, with or without kit art, for a plain, a dark, a raised and an unknown card.
	# A script error in them fails the run (the runner's ScriptErrorLog); the counter proves they ran to the end.
	var map := WorldMap.new()
	t.root.add_child(map)
	map.setup(_slot(2))
	var faces := []
	for c: MissionCard in [MissionCard.make("warning", 1, 1), MissionCard.make("hide_faithful", 1, 1, true), MissionCard.make("warning", 1, 2), MissionCard.make("long_night", 3, 3)]:
		faces.append(TarotCard.face(c, "A Name", map.card_text(c), "ruin", true, c.id == "warning"))
	var canvas := Control.new()
	t.root.add_child(canvas)
	var drawn := [0]
	var fx := {"t": 1.0, "lit": 1.0, "shine": 0.4, "curl": 0.5, "glint": 0.5}
	canvas.draw.connect(func() -> void:
		for f: Dictionary in faces:
			TarotCard.draw_front_art(canvas, Rect2(0, 0, 116, 197), f, fx)
			TarotCard.draw_front_ink(canvas, Rect2(0, 0, 116, 197), f, fx)
			TarotCard.draw_back_art(canvas, Rect2(Vector2.ZERO, WorldMap.BACK_SIZE), f, fx)
			TarotCard.draw_back_ink(canvas, Rect2(Vector2.ZERO, WorldMap.BACK_SIZE), f, fx)
			drawn[0] += 1)
	canvas.queue_redraw()
	await t.root.get_tree().process_frame
	t.check(drawn[0] == 4, "all four faces drew front and back (%d)" % drawn[0])
	canvas.free()
	map.free()
```

- [ ] **Step 2: Run `--only=test_tarot_card` and see it fail.** Expected: `TarotCard` not found.
- [ ] **Step 3: Implement `TarotCard`.** `WorldMap.BACK_SIZE := Vector2(156.0, 300.0)` lands in this task, because the test needs it. Move `_text_above_band`'s job builder from `test_world_map.gd` into `_all_card_jobs()` in this file.
- [ ] **Step 4: Run and see it pass.**
  - `--only=test_tarot_card`: failures=0.
  - `--only=test_ui_scale`: failures=0. The lints cover the new file.
- [ ] **Step 5: Commit**

```bash
git add src/game/ui/tarot_card.gd src/game/ui/tarot_card.gd.uid src/game/ui/world_map.gd tests/test_tarot_card.gd
git commit -m "feat(cards): TarotCard face geometry, front and back drawing, back text fitting"
```

---

### Task 4: The fan: tarot layout, views, flip, input, descend, seal, tips

**Files:**
- Create: `src/game/ui/tarot_card_view.gd`
- Modify:
  - `src/game/ui/world_map.gd`: fan constants, `open_fan`, `close_fan`, `pick_card`, `card_at`, hover, click, `_unhandled_input`, `tip_rect`, `_draw_fan` (now the dim sheet only);
  - `src/game/game.gd:1176`: `world.setup(god, dev, settings != null and settings.short_transitions)`;
  - `src/game/tips/tip_book.gd`;
  - `tests/test_world_map.gd`, `tests/test_tip_rects.gd`, `tests/test_tip_book.gd`.

**Interfaces:**

`TarotCardView` (`class_name TarotCardView extends Control`):
- `func setup(p_face: Dictionary, i: int) -> TarotCardView`:
  - makes two children, `_art` (`texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`) and `_ink` (`TEXTURE_FILTER_NEAREST`);
  - all mouse filters are IGNORE.
- `var face: Dictionary`, `var index: int`.
- `var flip_k := 0.0`, `var flip_to := 0.0`: 0 front, 1 back.
- `var lit := 0.0`, `var pointer_x := -1.0`.
- `var deal_fly := 1.0`, `var deal_turn := 1.0`: 1 = done. These are written by Task 5.
- `var choose_k := 0.0`, `var leaving := false`: Task 5.
- `func place(front: Rect2, back: Rect2) -> void`: stores the two rects.
- `func drawn_rect() -> Rect2`: interpolates front to back by `smoothstep(0, 1, flip_k)`, then applies the deal and choose offsets (Task 5).
- `func showing_back() -> bool`: `flip_k >= 0.5`.
- `func advance(delta: float, flip_seconds: float) -> void`:
  - moves `flip_k` toward `flip_to`; `flip_seconds <= 0` jumps;
  - sets `position`, `size`, `pivot_offset` (centre) and `scale.x = maxf(0.02, absf(cos(PI * flip_k)))` from `drawn_rect()`;
  - redraws its children only when something changed, or while face up with living touches.
- The children's draw callbacks call `TarotCard.draw_front_art/ink` or `draw_back_art/ink` with `Rect2(Vector2.ZERO, size)`.

`WorldMap`:
- `func setup(slot: GodSlot, p_dev := false, p_short := false) -> WorldMap`: stores `short`.
- Constants:
  - `FRONT_MAX_W := 150.0`, `FAN_GAP := 8.0`, `FAN_CY := 176.0`, `BACK_SIZE := Vector2(156.0, 300.0)` (from Task 3);
  - `FLIP_SECONDS := 0.35`, `FLIP_SHORT := 0.1`;
  - `FAN_HINT := "Arrows: choose   Space: flip   Enter: Descend   Esc: Fold"`;
  - remove `CARD_W`, `CARD_H` and `CARD_Y`.
- `static func card_rect(i: int, n: int) -> Rect2`: the front.
  - `w = minf(FRONT_MAX_W, (640 - 2 * CARD_MARGIN - FAN_GAP * (n - 1)) / n)`, `h = roundf(w * TarotCard.TAROT)`;
  - centred row, vertical centre `FAN_CY`, whole units.
- `static func card_back_rect(i: int, n: int) -> Rect2`: `BACK_SIZE` centred on `card_rect(i, n).get_center()`, x clamped into `[CARD_MARGIN, 640 - CARD_MARGIN]`, whole units.
- `static func card_pay_rect(i: int, n: int) -> Rect2`: `TarotCard.back_layout(card_back_rect(i, n)).pay`.
- `static func card_descend_rect(i: int, n: int) -> Rect2`: `.descend` of the same.
- `func card_badge_rect(i: int, n: int) -> Rect2`: `TarotCard.front_layout(card_rect(i, n), _fan_names[i]).medallion`.
- `var flipped := -1`, `var views: Array[TarotCardView] = []`.
- `open_fan()`: builds one view per card, as children of `_ui` added after `_top`. `close_fan()` frees them. `_exit_tree` too.
- `func flip(i: int) -> void`:
  - turns card `i` over, or back when it is the flipped one;
  - another flipped card turns back first;
  - sets `focus = i`; plays `&"card_flip"` (Task 6 adds the cue);
  - the first flip on this map calls `Tips.event(&"card_flipped")`;
  - a flip cracks the seal: `_cracked["%d:%s" % [_slot.index, id]] = true`. This is a session-only `static var`.
- `func seal_state(i: int) -> int`: 0 when `_slot.bests.has(cards[i].id)`; 1 intact; 2 cracked.
- `func card_at(point: Vector2) -> int`: the flipped card's back rect first, then the fronts.
- `_flip_time() -> float`: 0.0 when not `moving`, `FLIP_SHORT` when `short`, else `FLIP_SECONDS`.

Fan input:

| Input | Effect |
|---|---|
| Space | `flip(focus)` |
| Left / Right | Moves focus. A flipped card turns back first. |
| Enter / KP Enter | `pick_card(focus)` from either side |
| Esc | `close_fan()` |
| Mouse move | Focus follows the card under the pointer, as today; `views[i].pointer_x` = the pointer's x across that card (0..1) |
| Click on the flipped card's `card_descend_rect` | `pick_card(i)` |
| Click on another part of a card | `flip(i)` |
| Click outside every card | `close_fan()` |

Tips:
- `tip_rect(&"card_pay")`: the flipped card's `card_pay_rect`, or `Rect2()` when none is flipped.
- `&"first_card"`: `card_rect(0, n)`.
- `&"tier_mark"`: the first Tier 2+ card's `card_badge_rect`.
- `tip_book.gd`:
  - `wm_card` text becomes "Each card is a night in a town. Turn it over (click or Space) to read its goal, its tier and its pay.";
  - `wm_wishes` gets `"trigger": &"card_flipped"` (it keeps `"after": &"wm_card"`).

- [ ] **Step 1: Write the failing tests in `tests/test_world_map.gd`.** Update `_cards_fan` and the click tests at lines 144-150: a click on a card now flips it; a click on the back's DESCEND descends. Add:

```gdscript
static func _tarot_layout(t) -> void:
	for n in range(1, 6):
		for i in n:
			var r := WorldMap.card_rect(i, n)
			t.check(Rect2(0, 0, 640, 360).encloses(r) and is_equal_approx(r.size.y, roundf(r.size.x * TarotCard.TAROT)), "%d/%d: a tarot front on the page (%s)" % [i, n, r])
			t.check(Rect2(0, 0, 640, 360).encloses(WorldMap.card_back_rect(i, n)) and WorldMap.card_back_rect(i, n).size == WorldMap.BACK_SIZE, "%d/%d: the back on the page" % [i, n])
	t.check(WorldMap.card_rect(0, 1).size.x == WorldMap.FRONT_MAX_W and WorldMap.card_rect(0, 5).size.x < WorldMap.FRONT_MAX_W, "fewer cards are larger")

static func _flip_one_at_a_time(t) -> void:  # Review Focus 1
	var map := _fan(2)  # a tier-2 god's map, fan open; helper in this file
	map.flip(0)
	t.check(map.flipped == 0 and map.views[0].flip_to == 1.0 and map.views[0].showing_back(), "flip(0) turns card 0 over (instant headless)")
	map.flip(1)
	t.check(map.flipped == 1 and map.views[0].flip_to == 0.0 and map.views[1].flip_to == 1.0, "flipping card 1 turns card 0 back")
	map.flip(1)
	t.check(map.flipped == -1 and map.views[1].flip_to == 0.0, "flipping the flipped card turns it back")

static func _space_flips_focus(t) -> void:  # Review Focus 3
	var map := _fan(2)
	map.hover(WorldMap.card_rect(0, 2).get_center())
	map._unhandled_input(_key(KEY_RIGHT))
	t.check(map.focus == 1, "arrows move the focus off the hovered card")
	map._unhandled_input(_key(KEY_SPACE))
	t.check(map.flipped == 1, "Space flips the focused card, not the hovered one")

static func _descend_from_either_side(t) -> void:
	var got := []
	var map := _fan(2, got)
	map._unhandled_input(_key(KEY_ENTER))
	t.check(got == ["descend"] and map.picked.id == map.cards[1].id, "Enter descends from the front")
	var got2 := []
	var m2 := _fan(2, got2)
	m2._on_gui_input(_click(WorldMap.card_rect(0, 2).get_center()))
	t.check(got2.is_empty() and m2.flipped == 0, "a click on a card flips it, no descend")
	m2._on_gui_input(_click(WorldMap.card_descend_rect(0, 2).get_center()))
	t.check(got2 == ["descend"] and m2.picked.id == m2.cards[0].id, "the back's DESCEND descends")

static func _seal(t) -> void:
	var map := _fan(2)
	t.check(map.seal_state(0) == 1, "a never-played mission wears an intact seal")
	map.flip(0)
	t.check(map.seal_state(0) == 2, "flipping cracks it")
	map._slot.bests[map.cards[1].id] = {"cleared": false, "fastest": 0.0, "most_wishes": 0}
	t.check(map.seal_state(1) == 0, "a played mission (lost counts) has no seal")
```

  In `test_tip_rects.gd`:
  - `card_pay` is `Rect2()` until a flip, then `== WorldMap.card_pay_rect(0, n)` after `map.flip(0)`;
  - `seen` after `fan_open` is `[&"wm_card", &"wm_tier"]`, and `[&"wm_wishes"]` after the flip;
  - `card_back_rect(0, n).encloses(card_pay_rect(0, n))` and `card_rect(tier2, n).encloses(card_badge_rect(tier2, n))`.

  In `test_tip_book.gd`: `TipBook.card(&"wm_wishes").trigger == &"card_flipped"`.
- [ ] **Step 2: Run the three suites (`--only=test_world_map`, `test_tip_rects`, `test_tip_book`) and see them fail.**
- [ ] **Step 3: Implement** `TarotCardView` and the WorldMap and TipBook changes. `_draw_fan` keeps only the dim sheet. `_process` calls `view.advance(delta, _flip_time())` for each view.
- [ ] **Step 4: Run and see them pass.** Also run `test_capital_god_night`, `test_crusade_ui`, `test_guided_night` and `test_ui_scale`, because they call `pick_card` and `press_descend` directly. All failures=0.
- [ ] **Step 5: Commit**

```bash
git add src/game/ui/tarot_card_view.gd src/game/ui/tarot_card_view.gd.uid src/game/ui/world_map.gd src/game/game.gd src/game/tips/tip_book.gd tests/test_world_map.gd tests/test_tip_rects.gd tests/test_tip_book.gd
git commit -m "feat(cards): tarot fan: flip cards, Space/click flip, Enter from either side, seal, tips"
```

---

### Task 5: Fan motion: deal, hover, choose rise, living card, short transitions

**Files:**
- Modify: `src/game/ui/world_map.gd`, `src/game/ui/tarot_card_view.gd`, `src/game/ui/tarot_card.gd`, `tests/test_world_map.gd`

**Interfaces** (pure timing functions on WorldMap, so tests pin them):
- Constants: `DEAL_STAGGER := 0.12`, `DEAL_FLY := 0.30`, `DEAL_TURN := 0.25`, `CHOOSE_SECONDS := 0.5`, `HOVER_IN := 0.12`, `CURL_EVERY := 2.4`, `CURL_SECONDS := 0.6`, `GLINT_SECONDS := 0.5`, `TILT_MAX := 0.03`.
- `static func deal_seconds(n: int) -> float`: `(n - 1) * DEAL_STAGGER + DEAL_FLY + DEAL_TURN`.
- `static func deal_state(t: float, i: int) -> Vector2`: x = fly 0..1, y = turn 0..1 for card `i` at deal clock `t`.
- `static func curl_at(ht: float) -> float`: 0..1 corner curl at hover time `ht`. It is 0 at `ht = 0`, a bump of `CURL_SECONDS` starting at `ht = 0.15`, repeating every `CURL_EVERY`.
- `static func glint_at(ht: float) -> float`: the glint's sweep position 0..1 during its `GLINT_SECONDS`, else -1. It is in step with the curl.
- `var choosing := false`.
- `func skip_motion() -> void`: ends the deal at once; when choosing, emits "descend" at once (only once).

Behaviour:
- **Deal.**
  - `open_fan()` starts the deal clock when `moving and not short`.
  - Card `i` flies up face down from below the page: drawn rect offset `(1 - ease(fly)) * 240` u down, back face showing the god emblem side.
  - Then it turns face up (flip_k from 1 to 0 over `DEAL_TURN`).
  - `card_deal` plays as each card's flight starts. The turns are silent.
  - Any key or click while dealing calls `skip_motion()`, then is handled as usual.
- **Hover / focus.**
  - The focused card eases `lit` to 1 over `HOVER_IN`: it lifts 5 u and grows 4 %.
  - `curl` and `glint` come from the focus time. `shine` = `pointer_x` when the mouse is on it, else `glint`.
  - Tilt: `scale.x *= 1 - TILT_MAX * absf(pointer_x - 0.5) * 2` with the pivot on the side away from the pointer. Keyboard focus never tilts.
  - Other cards ease to 0.
- **Choose** (`pick_card(i)` when `moving and not short`):
  - `picked` is set, `choosing = true`, and card input stops;
  - the chosen card turns face up (fast), rises to the page centre `(320, FAN_CY)` at `card_rect(0, 1)`'s size, and its rim glows once;
  - the others slide 60 u down and fade out over `CHOOSE_SECONDS`;
  - then "descend" is emitted. Any key or click during the rise calls `skip_motion()`.
  - When not moving, or short: emits at once, as Task 4.
  - `card_choose` plays at the pick (Task 6 adds it; `ui_click` until then).
- **Living card.**
  - `fx.t` advances only while `moving`.
  - Face-up, visible cards animate their `CardLore.life` touches.
  - Cards under the flipped card's back rect, and cards leaving, do not.
- **Short** (`short == true`): no deal (cards appear face up), no rise, flips take `FLIP_SHORT`.

- [ ] **Step 1: Write the failing tests**

```gdscript
static func _motion_timing(t) -> void:
	t.check(WorldMap.deal_seconds(5) <= 1.2 and WorldMap.deal_seconds(1) == WorldMap.DEAL_FLY + WorldMap.DEAL_TURN, "the deal ends by 1.2 s with five cards (%.2f)" % WorldMap.deal_seconds(5))
	t.check(WorldMap.deal_state(0.0, 0) == Vector2.ZERO and WorldMap.deal_state(WorldMap.deal_seconds(5), 4) == Vector2.ONE, "the deal starts down and ends up")
	t.check(WorldMap.deal_state(0.1, 1).x == 0.0, "card 1 waits its stagger")
	t.check(WorldMap.curl_at(0.0) == 0.0 and WorldMap.curl_at(0.15 + WorldMap.CURL_SECONDS * 0.5) > 0.5 and WorldMap.curl_at(0.15 + WorldMap.CURL_EVERY + WorldMap.CURL_SECONDS * 0.5) > 0.5, "the corner curl comes and repeats")
	t.check(WorldMap.glint_at(1.5) == -1.0, "no glint between sweeps")

static func _enter_during_motion_emits_once(t) -> void:  # Review Focus 2
	WorldMap.moving = true
	var got := []
	var map := _fan(2, got)  # moving: the deal runs
	map._unhandled_input(_key(KEY_ENTER))  # during the deal
	t.check(map.choosing and got.is_empty(), "Enter during the deal picks at once and the rise begins")
	map._unhandled_input(_key(KEY_ENTER))  # during the rise: skips it
	map._unhandled_input(_key(KEY_ENTER))
	t.check(got == ["descend"], "one descend, however many Enters (%s)" % [got])
	WorldMap.moving = false

static func _short_skips_motion(t) -> void:
	WorldMap.moving = true
	var got := []
	var map := _fan(2, got, true)  # short transitions
	t.check(map.views[0].deal_fly == 1.0 and map.views[0].flip_k == 0.0, "short: cards appear face up, no deal")
	map.pick_card(0)
	t.check(got == ["descend"] and not map.choosing, "short: the pick descends at once")
	WorldMap.moving = false
```

- [ ] **Step 2: Run `--only=test_world_map` and see it fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run and see it pass.** Also run `test_tip_rects`, `test_guided_night` and `test_ui_scale`.
- [ ] **Step 5: Commit**

```bash
git add src/game/ui/world_map.gd src/game/ui/tarot_card_view.gd src/game/ui/tarot_card.gd tests/test_world_map.gd
git commit -m "feat(cards): deal, hover lift/curl/glint/tilt, choose rise, living card, short transitions"
```

---

### Task 6: Sounds: card_deal, card_flip, card_choose

**Files:**
- Create: `tools/audio/procedural/cards/card_deal.py`, `card_flip.py`, `card_choose.py`; `assets/audio/cards/card_deal.wav`, `card_flip.wav`, `card_choose.wav` (written by the scripts, with their `.import` files).
- Modify: `src/audio/sfx.gd` (three CATALOG rows), `tools/audio/loudness.tsv` (three rows), `tests/test_sfx_catalog.gd` (counts), `src/game/ui/world_map.gd` (the pick plays `&"card_choose"`).

**Sound designs** (noise and oscillators only, using `tools/audio/procedural/procedural.py`; each script seeds from its own cue with `rng_for("<cue>")`):
- `card_deal`, about 0.25 s: a short soft swish of band-passed pink noise sweeping up (about 1.5 to 4 kHz), soft attack, quick decay, slightly wide stereo.
- `card_flip`, about 0.3 s: a paper flip. Two close noise snaps (about 30 ms apart, band 2-6 kHz) and a soft low air puff under them.
- `card_choose`, about 1.6 s: a low warm chime. Two sines a fifth apart (about 196 and 294 Hz) with soft inharmonic partials, a slow bell decay and a faint air swell.

Catalog levels (builder's ear, then `loudness.py`): `card_deal` -20, `card_flip` -16, `card_choose` -14 dB, path `res://assets/audio/cards/<cue>.wav`.

- [ ] **Step 1: Update the counts** in `tests/test_sfx_catalog.gd`:
  - `sourced.size() == 1082` and `from["procedural"] == 6`;
  - the message "all 1082 sounds have a source: 2 GodotSfxr, 1051 recipes of recordings, 23 music, 6 procedural".
- [ ] **Step 2: Run `--only=test_sfx_catalog` and see it fail** (1079 / 3).
- [ ] **Step 3: Write the three scripts.** Run each (`python tools/audio/procedural/cards/<cue>.py`), add the catalog rows, run `python tools/audio/loudness.py` to add the rows, then `$G --headless --path . --import`.
- [ ] **Step 4: Run and see it pass.**
  - `--only=test_sfx_catalog` and `--only=test_power_sounds`: failures=0.
  - `python tools/audio/loudness.py --check`: clean.
- [ ] **Step 5: Commit**

```bash
git add tools/audio/procedural/cards/card_deal.py tools/audio/procedural/cards/card_flip.py tools/audio/procedural/cards/card_choose.py assets/audio/cards/card_deal.wav assets/audio/cards/card_deal.wav.import assets/audio/cards/card_flip.wav assets/audio/cards/card_flip.wav.import assets/audio/cards/card_choose.wav assets/audio/cards/card_choose.wav.import src/audio/sfx.gd tools/audio/loudness.tsv tests/test_sfx_catalog.gd src/game/ui/world_map.gd
git commit -m "feat(cards): procedural deal, flip and choose sounds"
```

---

### Task 7: The card on Prepare and in the Descend vortex

**Files:**
- Modify: `src/game/ui/prepare_screen.gd`, `src/game/ui/descend_transition.gd`, `src/game/game.gd` (`descend_info`), `tests/test_descend_screens.gd`, `tests/test_descend_transition.gd`, `tests/test_descend_game.gd`

**Interfaces:**
- `PrepareScreen.portrait_rect() -> Rect2`:
  - the free room inside `PANEL` under the last row of `_brief_layout()`;
  - height `minf(free - 6.0, 126.0)`, width `roundf(height / TarotCard.TAROT)`, centred, whole units;
  - `Rect2()` when the height would be under 72, or `god == null` (not a god night).
- Prepare draws an **art-only** face (frame, painting, medallion numeral, gem, symbol, no name and no fate line) into `portrait_rect()`:
  - on a child Control with `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` for the art, the numeral on `_ui`;
  - hidden while a power card is shown in the panel (`_hover_key()` is a power).
  - The face comes from `TarotCard.face(MissionCard.make(mission.id, mission.tier, mission.tier, HuntBook.has(mission.id), CrusadeBook.is_crusade(mission.id)), mission.name, {}, god.type, false, false)`.
  - The front draw functions take `fx.no_text := true` to skip the banner and plate text.
- `game.descend_info()` adds `"card": {"id": mission_id, "tier": night_tier, "dark": HuntBook.has(mission_id) or CrusadeBook.is_crusade(mission_id), "god": god.type, "name": title}` when `_in_endless and god != null and mission_id != ""`.
- `DescendTransition`:
  - `static func chamber_card_rect(area: Vector2) -> Rect2`: the 1-card front size (`WorldMap.card_rect(0, 1).size`) times `UiScale.frame_scale_for(area)`, centred on `area * CENTRE_CHAMBER`, whole device pixels.
  - `var _chamber_card: Control` (`TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`) is added to `_chamber_vp` after `_chamber_pic`. Its draw function draws the front (art + ink) of `_info.card` into `chamber_card_rect(_area())`, only when `_info.has("card")`.
  - It is redrawn wherever `_chamber_pic` is. The vortex then swirls it with the room, centre first.

- [ ] **Step 1: Write the failing tests**
  - `test_descend_screens.gd`:
    - `prepare-endless` (Warning, god night): `portrait_rect()` is non-empty, inside `PANEL`, and does not intersect any `_brief_layout()` row's text box;
    - a Prepare with `god == null` has `portrait_rect() == Rect2()`.
  - `test_descend_transition.gd`:

```gdscript
	for area in [Vector2(1920, 1080), Vector2(1280, 720), Vector2(2560, 1080)]:
		var cr := DescendTransition.chamber_card_rect(area)
		t.check(Rect2(Vector2.ZERO, area).encloses(cr) and cr.get_center().distance_to(area * DescendTransition.CENTRE_CHAMBER) < 1.0, "the card sits at the vortex centre in %s (%s)" % [area, cr])
```

  - `test_descend_game.gd`: in the endless show path, `descend_info().card.id == mission_id` and `.tier == night_tier`; on a board or campaign path, `not descend_info().has("card")`.
- [ ] **Step 2: Run the three suites and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run and see them pass.** Also run `test_descend_hud`, `test_options` and `test_ui_scale`.
- [ ] **Step 5: Commit**

```bash
git add src/game/ui/prepare_screen.gd src/game/ui/descend_transition.gd src/game/game.gd tests/test_descend_screens.gd tests/test_descend_transition.gd tests/test_descend_game.gd
git commit -m "feat(cards): the chosen card on Prepare and at the centre of the Descend vortex"
```

---

### Task 8: Show hooks, fan demo, captures, video, play-test launcher

**Files:**
- Modify: `src/game/game.gd` (show hooks), `src/game/ui/world_map.gd` (`--fan-demo`)
- Create: `<Desktop>/KAK Test Builds/Play - Tarot Mission Cards.bat` (outside the repo)

**Interfaces:**
- New `--show=` names, routed with `cards-fan` in both `match` lists in game.gd:
  - `cards-fan-flipped`: a tier 2 god; `flip(1)`, then `skip_motion()`.
  - `cards-fan-five`: a tier 5 god in Aldermere (5 cards).
  - `cards-fan-hunt`: a due Hunt, one dark card. Use the `hub-hunt` show's way of making a Hunt due.
- `--fan-demo` (dev only; read in `WorldMap.setup` with `OS.get_cmdline_user_args()`): when the fan is open, a scripted timeline runs on the map clock:
  - 0.0 s the deal;
  - 1.6 s focus card 0 (pointer at 0.7);
  - 3.0 s `flip(0)`;
  - 5.0 s `flip(0)`;
  - 5.6 s focus card 1;
  - 6.2 s `flip(1)`;
  - 8.5 s `pick_card(1)`.
  - It is inert without the arg.

- [ ] **Step 1: Add the hooks and the demo.** Check them with `--only=test_world_map`, which must still pass. `--fan-demo` is off in tests.
- [ ] **Step 2: Captures.** For each of `cards-fan`, `cards-fan-flipped`, `cards-fan-five`, `cards-fan-hunt` and `prepare-endless`, at 1920x1080, 1280x720 and 2560x1080 (Review Focus 5), run:
  ```
  $GW --path . --audio-driver Dummy --resolution WxH res://scenes/game.tscn -- --window=WxH --show=<name> --capture
  ```
  Read every `captures/screen_<name>.png`. Check:
  - cards are inside the frame and crisp;
  - text is unclipped, the back is readable, and the seal and symbol are visible.
- [ ] **Step 3: Video.** Record:
  ```
  $GW --path . --fixed-fps 60 --resolution 1280x720 --write-movie <scratch>/tarot_fan.avi res://scenes/game.tscn -- --window=1280x720 --show=cards-fan --fan-demo
  ```
  The movie runs into Prepare after the pick. Quit with a 12 s timeout. Then record the vortex with the card: `--show=prepare-endless --descend-real=night`. Sample frames with `scratchpad/descend_video/peek.py`.
- [ ] **Step 4: Write the launcher.**

```bat
@echo off
rem Tarot Mission Cards play test (worktree vfxProve-tarot, branch feat/tarot-cards). Show save files only; your real save is never touched.
rem 1) a Tier 2 god's fan: hover, flip (click or Space), Enter or the back's DESCEND, then Prepare and the descent.
rem 2) a Tier 5 god's fan of five cards.
cd /d C:\BURIN_NITRO\Godot\GIT\vfxProve-tarot
"C:\BURIN_NITRO\Godot\Godot_v4.7.2-stable_win64.exe" --path . res://scenes/game.tscn -- --show=cards-fan
"C:\BURIN_NITRO\Godot\Godot_v4.7.2-stable_win64.exe" --path . res://scenes/game.tscn -- --show=cards-fan-five
```

- [ ] **Step 5: Commit** the code only (captures and videos stay out of the repo):

```bash
git add src/game/game.gd src/game/ui/world_map.gd
git commit -m "feat(cards): show hooks (flipped, five, hunt) and a scripted fan demo for videos"
```

---

### Task 9: Land the approved art (after the user's yes on the contact sheet)

**Files:**
- Create: `assets/cards/<18 ids + unknown>.png`, `assets/cards/kit/*.png` (with `.import` files, mipmaps on), and `tools/dev/card_art/*` from Task 2.
- Modify: `src/game/ui/mission_card_art.gd` (`FRAME_SLICE_PX` from the fit script), `src/game/ui/card_lore.gd` (the `LIFE` points per painted id, 1-4 each, read off the fitted paintings), `tests/test_tarot_card.gd` (`_every_dealt_card_painted`).

- [ ] **Step 1: Write the failing test**

```gdscript
static func _every_dealt_card_painted(t) -> void:  # Review Focus 4
	for id: String in MissionCardArt.PAINTED + PackedStringArray([MissionCardArt.UNKNOWN]):
		t.check(ResourceLoader.exists(MissionCardArt.DIR % id), "%s has its painting" % id)
	for metal: String in MissionCardArt.METALS + [MissionCardArt.DARK]:
		for part in ["frame", "banner", "medallion", "plate"]:
			t.check(MissionCardArt.piece("%s_%s" % [part, metal]) != null, "kit: %s_%s" % [part, metal])
	for p in ["gem", "seal", "seal_cracked", "back"]:
		t.check(MissionCardArt.piece(p) != null, "kit: %s" % p)
	for type: String in TierBook.TYPES.values() + ["Lantern Hunt", "Crusade"]:
		t.check(MissionCardArt.piece("symbol_" + MissionCardArt.symbol_slug(type)) != null, "kit: symbol for %s" % type)
	# every card the deal can make today has its own painting
	var ids := {}
	for k in [1, 2]:
		for id: String in TierBook.missions(k): ids[id] = true  # the tier's live missions, as MissionCards.pick() draws them
	for id: String in TierBook.RETIRED: ids[id] = true
	for k in [1, 2]: ids[String(HuntBook.at_tier(k).id)] = true
	ids[CrusadeBook.ID] = true
	for id: String in ids:
		t.check(MissionCardArt.PAINTED.has(id), "%s is dealt and painted" % id)
	for id: String in MissionCardArt.PAINTED:
		t.check(not CardLore.life(id).is_empty() and CardLore.life(id) != CardLore.LIFE["unknown"], "%s has its own living touches" % id)
```

- [ ] **Step 2: Run `--only=test_tarot_card` and see it fail** (no files yet).
- [ ] **Step 3: Land the art.**
  1. Copy `C:/BURIN_NITRO/Godot/card_art_raw/fitted/*` into `assets/cards/`.
  2. Run `$G --headless --path . --import`, then set `mipmaps/generate=true` in each card `.import` and re-import.
  3. Set `FRAME_SLICE_PX` and the `LIFE` points.
- [ ] **Step 4: Run and see it pass.**
  - Run `test_tarot_card`, `test_world_map` and `test_guided_night`.
  - Re-take Task 8's captures and video, read them, and send the user the fan, flipped, five and Prepare captures and the video.
- [ ] **Step 5: Commit** (stage by name):

```bash
git add assets/cards tools/dev/card_art src/game/ui/mission_card_art.gd src/game/ui/card_lore.gd tests/test_tarot_card.gd
git commit -m "art(cards): tarot paintings for the dealt missions, tier-metal kit, living touches"
```

---

## Landing (after the final whole-branch review)

1. Claim a seat for gates and refs: `bash /c/BURIN_NITRO/Godot/GIT/kak-tools/seat.sh claim "Tarot: land"`.
2. Run:
   ```
   bash /c/BURIN_NITRO/Godot/GIT/kak-tools/stage.sh "Tarot: Tarot Mission Cards" --tests=test_tarot_card,test_world_map,test_tip_rects,test_tip_book,test_sfx_catalog,test_power_sounds,test_descend,test_guided_night,test_capital_god_night,test_crusade_ui,test_ui_scale,test_options,test_menu,test_endless_flow --refs=<none: render only>
   ```
   Then run FLOW alone (exclusive), because it walks the fan.
3. Release the seat.
4. Bookkeeping:
   - Ledger: the task done, plus an idea row for the card book (spec §11).
   - Refresh #board.
   - Post in #visual-changelog and #sound-changelog.
   - Set the #ideas post 1585202586578067516 to DONE and close it.
   - Write the memory.
