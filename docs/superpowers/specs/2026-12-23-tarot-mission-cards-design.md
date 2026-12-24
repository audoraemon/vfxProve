# Tarot Mission Cards: design

Date: 2026-12-23. Discord #ideas post 1585202586578067516 ("Tarot Mission Cards - Remake the Mission Card as an Art Card").
Worktree `vfxProve-tarot`, branch `feat/tarot-cards`, cut from `origin/feat/staging` f7d143cd. Lands through `stage.sh` on
feat/staging.

Lines marked **[user]** are the user's decisions. **[call]** marks a call Claude made that the user has not ruled on. Everything else
is the builder's to settle.

## 1. Intent

The mission cards that fan over the World Map at a descent are mostly text today:
- a 46 px strip of placeholder sky (the descend clouds, tinted by mission type), then type, tier, name, goal, tier lines, an empty
  trait band, pay and DESCEND;
- they read like a form (`assets/tarot-cards/before_cards_fan.png`).

**[user]** The user wants each card to be an art card, like a Tarot card:
- the mission's name is the card's name, on top;
- a highly detailed painting of the night's situation fills the card, so the picture tells you what the mission is.

A Tarot card is a titled, numbered scene whose symbols carry its meaning (The Tower: lightning, a falling tower, people falling = sudden
ruin). Each mission card works the same way:
- *The Warning*: a falling star, three lantern runners in the streets, the Temple's bell glowing;
- *The Trial*: a judge raising the scales, a kneeling prisoner, the gallows, the crowd.

Approved concepts, painted with Codex in the World Map's style:
- `assets/tarot-cards/concept_warning_front.png`
- `assets/tarot-cards/concept_trial_front.png`
- `assets/tarot-cards/concept_back.png`

The user approved their look (2026-12-23: "looks good").

## 2. Goals

1. **[user] A flip card.**
   - The front is the art side: Tarot frame, name banner on top, tier numeral, painted scene, type symbol, fate line.
   - The back is the details side: everything the card shows today, plus DESCEND.
2. **[user] A hover animation that tells the player the card can be flipped.**
3. **[user] Highly detailed paintings**, made with Codex CLI (the approved route) or drawn by hand, one per mission.
4. **[user] Picked extras.** The user took all of Claude's recommendations 1-7:
   1. The chosen card becomes the descent (§6).
   2. A fate line on the front (§3.1).
   3. The frame's metal shows the played tier (§3.1).
   4. A living card: small motion in the painting, plus foil shine on the frame (§5).
   5. The god's mark: the back's watermark and the frame's gem take the god's colour (§3.2).
   6. A never-played seal on the front (§3.1).
   7. Sounds: deal, flip, choose (§7).

## 3. The card

### 3.1 Front (art side) [user, concepts approved]
- An ornate frame:
  - **[user] its metal follows the played tier** (`MissionCard.tier`, not `own_tier`): I bronze, II silver, III gold, IV gilded with
    gems, V radiant;
  - Hunt and Crusade cards (`hunt`, `crusade`) wear a dark, Major-Arcana frame (blackened iron and gold);
  - a gem at the bottom centre takes the god's colour (`god_color()`).
- The top:
  - a banner holding the mission's display name;
  - above it, a medallion with the tier's roman numeral (`_roman(tier)`);
  - the "raised from I" fact moves to the back; the front shows only the played tier.
- The painting fills about 80 % of the card.
- Bottom-left corner: a small engraved symbol for the mission type (`TierBook.TYPES`: Intercept, Cult, Kill, Destroy, Protect, Omens,
  Feud, Mask, Usurper, Trial, ...), one symbol per type, plus one for Hunts and one for the Crusade.
- **[user] The fate line.**
  - One short Tarot-style line under the painting, e.g. "A star falls. Three voices run to wake the Temple.", "The town will judge.
    Will you let it?".
  - One per mission, at most two lines at TEXT_S.
  - **[call]** Claude drafts them; the user reviews the list with the paintings.
- **[user] The never-played seal.**
  - An unbroken red wax seal on the painting's lower right while the mission has never been played by this god.
  - The fact is `GodSlot.bests`. `GodNight._keep_bests` writes `bests[id]` for every settled night, won or lost, so "never played"
    means `not slot.bests.has(card.id)`.
  - It is not the shuffle bag's "played" list, because that list clears at the end of each round.
  - The same rule covers every card: Hunts, the Crusade, retired hosted missions and raised cards. A raised card shows the seal only
    if its id was never played at any tier.
  - **[call]** It shows a small crack when the card is first flipped, and stays until the mission is played.
- **[user, the approach]** No text is baked into any painting. The game draws the name, numeral, fate line and every word on the back
  in its own fonts (UiTheme rules: TEXT_S 11 u minimum, no hairlines, both linted). Codex's lettering in the concepts is a mock-up only.

### 3.2 Back (details side) [user, concept approved]
- Aged parchment in the same tier frame.
- **[user] The god's emblem** as a large faint watermark in the god's colour. Source art: `assets/pixellab/god_select/emblem_<god>_*`.
- Content, the same data `card_text()` gives today:
  - type and tier badge;
  - name;
  - "▲ raised from I" when raised;
  - goal;
  - the "+" tier lines;
  - the trait band (same height on every card, empty until traits reach god nights);
  - pay lines;
  - DESCEND.
- No line of today's card is lost. Text wraps and clips with ".." as today (`_body`, `_para`, `_clip`).
- At every card count 1-5, the flipped card's text must fit without clipping a line that fits today. A test proves it.

### 3.3 Size and layout [call]
- **Shape.** Tarot proportions, about 1 : 1.7.
- **Size.** As large as fits the 640x360 design frame for the card count:
  - wider and taller when fewer cards are dealt;
  - up to 5 side by side, centred over the lower map.
- **Flipped card.** It lifts forward (drawn above its neighbours) and grows, so the back's text fits even at 5 cards. Today's card is
  112x300; the flipped card needs about that much text room. The builder settles the exact numbers with real captures.
- **Draw layer.** Cards draw through the full-resolution UI layer, at integer UiScale like the rest of the UI (memory kak-ui-resolution).
- **Paintings.** Fitted to the same pixel grid as the World Map's painting, so the cards and the map read as one art style. The builder
  checks the map's source grid.

## 4. Interaction [user]

- **Hover (mouse) or focus (keyboard):** the card lifts, tilts slightly toward the pointer, a glint sweeps across the frame, and one
  corner curls a little with a small "↻" mark and settles back. The curl repeats gently while hovered, so it reads as "this flips".
  *(2026-12-24: the tilt is dropped. Narrowing the painting alone slid it out from under the lettering; the lifted card also keeps
  its resting wrap, so hover never re-wraps the name or the fate line.)*
- **Flip:**
  - Click, or Space on the focused card, turns it over in about 0.35 s (a fake-3D turn, scale x through 0), with a paper sound.
  - Click again or Space turns it back.
  - Only one card is flipped at a time: flipping another turns the first one back.
- **Descend:**
  - The back's DESCEND button, or Enter on the focused card from either side, descends at once.
  - Enter never waits for an animation.
- **Keys:** arrows move focus as today, and Esc folds the fan as today.
- **Hint line:** it gains "Space: flip" (FAN_HINT).
- **Deal:**
  - When the fan opens, cards are dealt face down (god emblem showing) from the bottom of the screen, then turn face up one by one.
  - The deal takes at most about 1.2 s, and any input skips it.
- **[call] Short transitions** (`Settings.short_transitions`): no deal flight and no card rise. Cards appear face up, and flips take
  0.1 s.
- **No animation ever blocks input.** The fan works by keyboard alone, as today.

## 5. Living card [user]

- **Per-mission overlays.** Each painting carries a small list of animated touches, drawn over it by the game:
  - kinds: a glint at a point (the falling star, the scales), a flicker at points (lanterns, candles, torches), a slow drift over a
    region (cloud, smoke, banners);
  - data: one entry per mission id, with the points in painting coordinates.
- **Foil shine.** A soft band of light runs over the frame's metal as the card tilts, strongest on the hovered card.
- **Keep it subtle.** A card must never look busy, and the text on the back never moves.
- **Cost.**
  - Face-up cards animate. Cards hidden behind the dim sheet or the flipped card do not.
  - Nothing is created per frame (no Controls, no RandomNumberGenerator), the lesson of the descend transition review.

## 6. The chosen card becomes the descent [user picked; the shape is a call]

**Finding.** A card's DESCEND does not start the night. It opens the **Prepare** screen (`world:descend` maps to `Screen.PREPARE` in
game.gd). The Descend transition (Chamber cut, vortex, clouds, dive) starts later, at Prepare's DESCEND/MANIFEST.

**[call] So the pick plays in two beats:**
1. **On the map.** When a card is chosen:
   - the other cards slide down and fade;
   - the chosen card turns face up if flipped, rises to the centre, glows once, and the screen moves on to Prepare.
   - **[call] Timing and input.**
     - The choice commits at once: `picked` and `selected` are set and the fan stops taking card input.
     - The rise lasts about 0.5 s. Then `action.emit("descend")` fires.
     - Any key or click during the rise skips straight to the emit, so a second Enter never waits.
     - Short transitions skip the rise and emit at once.
     - `pick_card(i)` keeps its contract for tests and FLOW. The builder adds an instant path or lets the tests skip the rise.
   - **Hand-off.** Prepare does not need the `MissionCard` object. game.gd already keeps `mission_id` and `night_tier` after the world
     map is freed, so Prepare and the Descend transition ask `MissionCardArt` for the painting and frame by id and tier.
2. **On Prepare.** The card's front sits as the mission's portrait. The builder fits it into Prepare's layout without losing any of
   Prepare's content.

**[call] At Prepare's DESCEND/MANIFEST**, the Descend transition's Chamber cut shows the card at the centre of the vortex, and the
vortex pulls the card in first. This changes only the pull-up's picture. The transition's timing, its rulings (memory
kak-descend-transition) and the short path stay as they are.

If the Prepare portrait cannot fit cleanly, the builder raises it; dropping beat 2's portrait is an acceptable fallback, the vortex
beat is not.

## 7. Sound [user]

Three new cues:
- a soft swish as each card is dealt;
- a paper flip;
- a low chime on choosing.

Rules:
- They are made in the repo the way the descend sounds were: seeded procedural scripts under `tools/audio/procedural/`, with the
  `test_sfx_catalog` provenance rule and `loudness.py --check`.
- **Never** library audio: no Sonniss, Stable Audio, ElevenLabs or C:/BURIN_NITRO/SoundLibrary. The repo is public.
- Hover gets at most a very quiet tick, or nothing (builder's ear).

## 8. Art production

**Scope [call].**
- Paint every card that can be dealt today:
  - the Tier 1 five: `warning`, `tax_collector`, `spoiled_harvest`, `lost_lamb`, `first_prayers`;
  - the Tier 2 five: `three_omens`, `feud`, `mask`, `usurper`, `trial`;
  - the Hunts of Tiers 1-2 (`HuntBook.at_tier(1..2)`);
  - the Crusade card (`CrusadeBook.ID`);
  - the retired missions a Capital god night can host (`GodNight.retired_hosted`).
- The builder lists them from `MissionCards.cards()`'s deal paths. The Tutorial night keeps wearing *The Warning*.
- Every other mission (the hidden Tier 3-5 ones, campaign and DEV board use) gets one shared fallback painting, "The Unknown Night",
  in the same frame. No card ever shows the old cloud strip. Their own paintings come when those tiers return (ENDLESS_TOP).

**Pieces to paint.**
- One scene per mission: art only, no frame, no text, portrait.
- The 5 tier frames, the dark Hunt/Crusade frame, the parchment back, the type symbols and the wax seal.
- **[call] Frames: one master frame**, not six separate paintings.
  - Codex paints one master frame. Re-rolls rarely keep the same corners, gem seat and inner border, and six different geometries
    would break the shared nine-slice margins.
  - The fit script makes the tiers by swapping the metal's palette: bronze, silver, gold.
  - Tier IV adds a gem overlay. Tier V adds a radiant glow overlay.
  - The dark Hunt/Crusade frame is the same master in blackened iron with gold accents. It is painted separately only if the
    palette swap does not read as dark.
- Frames are cut into nine-slice pieces so one frame fits every card size.

**Route [user].**
- Codex CLI with the $imagegen recipe (memory codex-cli-imagegen).
- The approved concepts are style references.
- A fit script, like `tools/dev/descend_art/fit_layers.py`, box-downscales to the grid and quantizes with no dither (the builder picks
  a colour count that keeps the detail).
- Codex cannot paint true alpha: frames and symbols are painted on flat #FF00FF and keyed, as the descend cover walls were.

**Quality bar** (memory art-director-quality):
- review every painting at game size;
- re-roll weak ones;
- one light direction (upper left) and one palette family per look (night or day);
- the goal's symbols must read at card size.

**Night or Day.** Each painting is lit for the mission's usual look (`MissionCardArt.DAY` lists the day missions). One painting per
mission.

**Show the user before committing:** a contact sheet of all paintings and the frames, plus real in-game captures of the fan, a flipped
card and the deal.

## 9. Code shape

**Files and pieces:**
- `MissionCardArt`:
  - it keeps `texture(id)`, now returning the scene painting (`assets/cards/<id>.png`) or the shared fallback;
  - it gains frame, back, symbol and seal lookups and the per-mission overlay data.
- The fan's drawing in `world_map.gd` (`_draw_fan`, `card_rect`, `band_rect`, `_body`) moves into its own card-drawing unit:
  - one card's front, back, hover and flip state;
  - so world_map.gd does not grow;
  - `world_map.gd` keeps the fan's input and its hooks: `press_descend`, `open_fan`, `picked`, `selected_card`.
- **[call] Text source.** `card_text()` stays the single source of every word on the back. The fate lines join MissionInfo or a small
  `CardLore` table, keyed by mission id.

**Unchanged:**
- The card dealing (`MissionCards`) and every gameplay fact: the cards are still a pure function of the save.
- No reference row, gate or route moves. This is render, input and sound only.
- The `cards-fan` and `cards-fan-raised` show hooks keep working.
- Add hooks for:
  - a flipped card;
  - the deal at a given time;
  - a 5-card Tier 5 fan, for captures.

## 10. Testing

**Unit tests:**
- The frame per played tier, and the dark frame for Hunt and Crusade.
- Painting or fallback per id, and every dealt id has a painting.
- The fate line exists for every painted id.
- Flip state: one flipped at a time, Space and click.
- Enter descends from either side and never waits.
- Short transitions skip the deal and the rise.
- The seal shows only on unplayed missions.
- The back's text is not clipped at card counts 1-5 (`_body_clipped`).
- The new sounds are in the catalog with procedural provenance.

**Lints:**
- `test_ui_scale` (text ≥ 11 u, no hairlines, literal or UPPER_CASE widths).
- `test_mission_cards` stays green.

**Real-path captures** (memory kak-ui-resolution: verify through the real path, maximized):
- title, hub, World Map, Descend, the fan;
- hover, flip, choose, Prepare, the vortex pull-up.

**Also:**
- A `Play - Tarot Mission Cards.bat` in `Desktop\KAK Test Builds`.
- FLOW alone at landing (it walks the World Map and the fan).

## 11. Non-goals

- **[user] The card book** (a collection of won cards with victory seals): its own feature, later.
- Paintings for the hidden Tier 3-5 missions (fallback for now).
- Other card-like screens: campaign, interlude, threat alert, Mission Info Panel and DEV mission board keep their looks.
- Any change to which cards are dealt, the Faith Altar floor, the pay or the traits.

## 12. Anti-goals (a failure even if it works)

- Text baked into a painting, or AI lettering on screen.
- A fan slower to use than today: an animation that blocks a key, or a flip needed before you can descend.
- Pixel mush: a painting dropped in without fitting to the grid, or paintings in visibly different styles.
- Lost information: anything today's card says that the flipped card does not.
- A busy card: living-card motion that draws the eye away from choosing.

## 13. Approaches considered

1. **Layout of information**, chosen by the user from three sketched options:
   - **(C) Flip card: chosen [user].**
   - (A) A full-art card with a details panel beside the fan: the most Tarot-like, but it splits the card from its facts.
   - (B) Art on top with a text plate below: everything visible, but the art shrinks back toward today's strip.
2. **How the art is built**, Claude's recommendation, approved by the user with the concepts:
   - **Layers: chosen.** Tier frames painted once, one scene per mission, parchment back, game-drawn text.
   - One fully baked image per card. Rejected: a card plays at a raised tier, so each mission would need five metal versions, and any
     text change would mean repainting.

## 14. Left to the builder

- Exact card sizes per count, timings, tilt angles and the glint's look, tuned with real captures.
- The type symbols' designs.
- The per-mission overlay points.
- The colour count of the fit.
- How Prepare shows the portrait.
- The fallback painting's subject.

## Addendum 2026-12-24: full-card art, margins, tonight's sky, the laurel [user]

The user: the painting looked cut out and pasted on the middle of the card. Mockups of three treatments were shown; the user picked B.

- **Approaches:** A, set in (arched window, metal rim, inner shadow, parchment kept); **B, full card (picked)**: no rectangle is left to look
  pasted, and the art grows; C, printed on the paper (worn edges, faded ink; loses colour and detail).
- **Full card:** the painting covers the whole front, 1 u inside a dark rim. It is warmed a little (`WARM`) and darkened toward the frame,
  under the medallion and banner and round the plate (`_edges`); a Hunt's or a crusade's edges are ember red. The metal frame is drawn at
  `FRAME_K`, its corner leaves over the painting. The parchment stays on the back. Flickers and drifts are soft lights, not discs.
- **Margins:** every name and fate line stands `TEXT_PAD` (2 u) clear of the painted ends, in every fan, at rest and lit.
- **Tonight's sky:** the painting itself shows it, day or night, by the night's own roll (`GodNight.look_for`; a crusade's is rolled for the
  town the card is dealt in). A sun and moon badge did this until every mission had both paintings; it was removed on 2026-12-24.
- **The record:** a conquered mission wears a gold laurel in the seal's corner, with this god's fastest clear on a ribbon. A lost one has
  neither seal nor laurel. The Descend vortex shows the same card.
- **No stretched pieces:** the banner is one line in every fan, as wide as the plate, always in the art's own proportions (`BANNER_ASPECT`).
  Before, a name that needed two lines at the 5-card width made it 2.7 times too tall. A fan is lettered at the largest size at which each
  of its names stands on one line, all its cards alike. The plate's riveted ends keep their proportions too (`_ends_kept`).
- **The phrase:** two short beats, one to a row ("Rich eat... / Poor feed..."). The first is a scene, the second turns it and hints at what
  the mission asks, without saying it. The table is `CardLore.FATE`; it replaces the fate lines of the plan.
- **Metal that serves the art (art review, 2026-12-24):** the silver is aged and darker, so the painting is the brightest thing on the card.
  The Hunt and crusade metal is near-black iron with pale ink. The mission symbol sits on dark enamel (`SYMBOL_ENAMEL`).
  The Hunts' titles have capitals like every other mission's ("Hide the Faithful").
- **Painted by both lights:** every mission that can play by day and by night has two paintings, the second painted over the first with only the
  light changed (`<id>_day.png`, `<id>_night.png`; `MissionCardArt.TWINS`), so the picture always shows the night that is played. The Three
  Omens, the Feud and the Mask always play by day and have one. By day only the fires painted burning flicker (`"by_day"` in `CardLore.LIFE`).
- **One image at a glance:** The Warning (a great bell, a hand reaching for its rope, the falling star) and Silence the Witness (four
  frightened faces) were painted again: both were wide night towns with a white runner, alike on a small card.
- **Lettering (the user, 2026-12-24: the pixel font does not go with the paintings):** both sides of the card are lettered in Almendra (OFL,
  `assets/fonts/Almendra-*.ttf`): bold for names, numerals, phrases and times, regular for the back's text. It is smooth, while the pages round
  the cards keep the pixel font. The user chose it from four candidates drawn on the real cards.
