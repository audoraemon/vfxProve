# KAK Mission Info Panel -- design

Date: 2026-12-06. Discord #ideas post "Mission Info Panel - everything about the mission, with pictures" (1579067297103089735).
Ledger idea `i-you-mission-info-panel`, task `mission-info-panel`.

## 1. Intent

Players get lost **during** a night: they do not know what the mission is about, what to do next, or why something failed. The facts
exist but are scattered in short lines (board card, Prepare briefing, the one-time intro tour, the HUD's how-to-win line and task
step, TAB objectives, map tags, why-not banners), and none of it has pictures. The new Tier 2 missions (The Mask's two signs, The
Feud's blame, The Trial's carpenters) are too rich for one line.

The user wants one clear panel, opened during the night, that holds **everything about the mission** -- including its **purpose**
(why this night matters) -- illustrated with **pictures captured in the game**.

Success: a player who is stuck opens the panel, understands the mission's story, goal, loss, the people and places that matter and
the mission's own rules, sees where they are, and closes it knowing what to try -- without the panel naming a power.

## 2. Goals, non-goals, anti-goals

Goals
- One panel per mission, opened mid-night, holding: purpose, goal, how you lose, who and where (with pictures), the mission's own
  rules, live progress, this night's wishes.
- Pictures that always match **this** night (NightVariety moves spots every night).
- First content: the reworked Tier 1 board missions and the five Tier 2 missions (section 6).
- Any mission works with the panel from day one (a fallback panel), and gets a full one by adding a data entry.

Non-goals
- Not a tutorial for powers, not a power encyclopedia.
- Not a replacement for the intro tour, the HUD step line or the why-not banners; it gathers and explains them.
- No new text for missions outside section 6 in this round (they get the fallback panel).
- No Prepare-screen or board entry point in this round (the user chose "during the mission").

Anti-goals (a failure even if it works)
- **Naming a power or a power key** ("Skylift the far bystander"). Binding rule from Mission Clarity (memory kak-mission-clarity,
  user 2026-11-26): hints and steps stay verbs only; the player works out which power fits. The panel says *what* matters and
  *why*, never *which power*.
- Showing something the player could not know: the panel never reveals hidden state (which suspect is an Eye, which spot a varied
  role holds before the game shows it). It explains what is visible or already discovered.
- A picture that disagrees with the town on screen.
- Time passing while the player reads.

## 3. Decided with the user (2026-12-06)

1. Opened **during the night**.
2. The night is **paused** while the panel is open (the same freeze the pause menu uses: the mission is switched off, a frozen
   subtree still draws).
3. It holds **everything** about the mission, the purpose included.
4. Layout **C, header + picture cards** (mockup in the brainstorm session, The Mask):
   - Header, always visible: mission name; purpose (2-3 lines); Goal; Lose (red); the live "Now" step top-right.
   - Below: a row of 3-4 picture cards that walk through the mission in order (the people, the signs, the place, the clock);
     arrows / Left-Right for more cards when a mission has more than fit.
   - Footer: wishes (n of m granted) and the keys.
5. Pictures are **live**: taken from the night in play when the panel opens, framed on the real person or place, with a ring in
   the map tag's colour.
6. Scope: the reworked Tier 1 and Tier 2 missions (section 6); built so every future mission is supported.
7. Approach A (section 5): a per-mission info book plus live spots answered by each mission's director, with a fallback.

## 4. What the player sees

Opening and closing
- Key **I** (H is the map legend's key, mission.gd:1607) and a small HUD button "?" near the objectives stack. Both toggle.
- Esc closes it (back to the night, not to the pause menu). The pause menu gets a "Mission info" row that opens it too.
- Not during the intro tour (the tour already shows the spots); available from the first playable second to the night's end.
- On open: the mission freezes, the town dims behind the panel, PAUSED shows at the top.

Header
- Name (MissionDef.name).
- Purpose: the info book's `purpose` (2-3 lines). Fallback: the board brief (MissionDef.brief).
- Goal: MissionDef.goal. Lose: MissionDef.lose.
- Now: the HUD task step's current label and counter (MissionSteps, the same text the HUD shows), and under it the last why-not
  banner of this night, if one fired (e.g. "NOT ALL OF THEM SAW IT").

Cards (3-6 per mission)
- Each card: a live picture (about 4:3), a short title, one or two lines of text.
- A card's picture is framed on a **spot** (section 5.2): one or more people or a ground point. The ring is drawn around them in
  the spot's tag colour; a spot with several people (a group) gets a ring around the group.
- A spot that has nothing to show right now (the person is dead, inside, gone) shows the card's text with a plain town picture of
  where it was, or no picture, never a stale ring on the wrong person.
- Text describes visible facts and rules, verbs only. Example, The Mask:
  1. "The suspects" -- "Twelve people in four groups of three, marked ?. Two of them are Eyes of the Inquisition."
  2. "A loud sign" -- "Ordinary folk run home. Who runs the wrong way?"
  3. "A staring sign" -- "Ordinary folk stop and stare. Who walks on? A test counts only when the whole group sees it."
  4. "The Temple" -- "At 3:00 every suspect walks here. An Eye who reaches the door reports you."

Rules
- The mission's own rules live in the cards' text (one rule per card where it belongs), not in a separate wall of text.

Footer
- Wishes: "Wishes: n of m granted" and each open wish's how-line (WishDef.how), as the HUD shows them.
- Keys: Left/Right more cards, I or Esc close.

## 5. How it is built (approach A)

### 5.1 The info book (data, apart from logic)
A data-only script, like MissionHints / MissionSteps / CampaignText, keyed by mission id (and by act id where a mission has acts):

    {"purpose": "two or three lines",
     "cards": [{"title": "The suspects", "text": "...", "spot": "suspects"}, ...]}

Writing changes never touch logic. A test checks every entry: 3-6 cards, title and text lengths fit the card, every `spot` is one the
mission's director answers, and no text names a power (checked against PowerBook's names and keys).

### 5.2 Spots (live, per night)
A virtual on MissionDirector, beside `tour()` and `why_not()`:

    func info_spot(key: String) -> Dictionary
    # {"people": Array[Person], "at": Vector2 ground point, "tag": the map tag colour key}; {} when nothing to show now

Each mission in section 6 answers its own keys from its live state (this night's varied places, groups, posts). It never answers
with hidden truth (no "the Eyes" spot until they are unmasked).

### 5.3 Pictures
On open, for each card in view: a SubViewport sharing the main world, a camera framed on the spot (the people's bounds, or a fixed
radius around `at`), rendered once into a texture; the ring is drawn over it. The mission is frozen, so one render per card is
enough. Cards beyond the first row render when scrolled to. Target: opening the panel takes well under a second.

### 5.4 The fallback (every other mission, now and future)
A mission with no info book entry still gets a panel: header from MissionDef (brief as purpose, goal, lose), the Now line, wishes, and
one card per intro tour stop (`tour()`: ground point + caption) when it has a tour. A mission with neither shows the header only.
A new mission therefore works on day one and improves by adding a book entry and its spots.

## 6. First content

Tier 1 board (TierBook.MISSIONS[0]): The Warning (`warning`), The King's Tribute (`tax_collector`), The Broken Harvest
(`spoiled_harvest`), The Lost Lamb (`lost_lamb`), First Prayers (`first_prayers`).

Tier 2 board: The Three Omens (`three_omens`), The Feud (`feud`), The Mask (`mask`), The Usurper (`usurper`), The Trial (`trial`).

Each gets a purpose, 3-6 cards with spots, and its director's `info_spot()` answers. Source of truth for each mission's facts: its
design doc (Tier 1 rework designs, docs/superpowers/specs/2026-12-01-kak-tier2-missions-design.md) and its rulings
(docs/KAK_Tier2_Plan2_Rulings.md: e.g. Mask R27/R30 "the whole group must see it").

## 7. Constraints

- Godot 4.7.2 GDScript; the existing HUD look (fonts, panel colours, tag colours); any resolution (memory kak-ui-resolution: full-rect
  anchors, verify with real screen captures).
- Verbs only (section 2). No hidden state.
- No change to any mission's rules or timing: opening the panel freezes exactly as the pause menu does; closing resumes exactly.
  Reference rows and gates must not move.
- FLOW gets a step: open the panel in a Tier 1 and a Tier 2 night, the clock does not move while it is open, it closes back to play.
- Missions vary per night (NightVariety): a spot always reads the live night.

## 7a. Calls made after the builder check (Claude's, for the user to check)

- **Cards do not change with discovery.** A card explains a rule or a place; its text is fixed. Its ring shows only what the map
  already tags (suspects "?", cleared grey, posts, the Temple), read live. No spot ever answers with something the map does not show.
  So `info_spot()` is stateless per call: it reads the live night, it keeps no record of its own.
- **A spot may be a place, not a person.** A card whose subject is a place (the Temple, a gate, a granary) rings a ground point. Not
  every card has to ring a living person; Tier 1 directors answer from the state they already hold, and no director gains state that
  changes play.
- **Where Esc returns.** Opened with I or the "?" button: closing returns to play. Opened from the pause menu's row: closing returns to
  the pause menu (the night stays paused).
- **The last why-not.** The night keeps the text of the last why-not banner it showed (a new field; showing it changes nothing); it is
  cleared when the task step moves on, so the panel never shows a stale reason.
- **Acts and campaign nights** (The Long Night's acts) get the fallback panel this round; an act id can have its own entry later.
- **Pictures** render from the world view's shared `world_2d` with a second camera (the world already lives in WorldView's
  SubViewport). Map tags drawn in the world are wanted in the picture; the panel's own ring is drawn over it, so a tagged person may
  show both -- acceptable (the ring marks the card's subject, the tag is the map's).

## 8. Left to the builder

- Exact panel size, card size and spacing inside layout C; the dim level; the "?" button's place.
- Card count per mission within 3-6, and each card's wording (within the rules above), from the mission's design doc.
- The SubViewport / camera mechanics and the ring's look.
- How the fallback turns tour captions into card titles and text.
- Whether a not-yet-visible spot shows a plain picture or no picture.

## 9. Approaches considered

- **A. Info book + live spots from each director, with a fallback (chosen).** Covers Tier 2 properly (Tier 2 has no tours), keeps
  text apart from logic, future missions get a panel for free. Cost: text plus a small spot list per mission.
- B. Cards built only from the intro tour stops. Least work for Tier 1, but Tier 2 has no tours and tour captions are too thin to
  explain rules.
- C. Each director builds its own panel. Full freedom, but ten different panels and drifting wording.
- Fixed shipped screenshots instead of live pictures: rejected -- they show the wrong spot on varied nights and every new mission
  needs a capture pass.
