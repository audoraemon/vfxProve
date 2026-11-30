# KAK Death Mark adjustment (2026-11-28)

Source: the user in chat, 2026-11-28: "Cooldown is too long. At most I think it should be like 2 seconds because it kill
take time. And I want to decrease time to death also." Then: "Compare to Silent Doom that instantly kill with multi target
this ability is too useless right? I want to buff it like cooldown fix at 2 or 3 seconds and time to death for 4-5 seconds
and we'll have other level upgrade instead." Their answers: cooldown fixed at 2 s; time to death fixed at 4.5 s; levels 2-4
"The mark passes on". Branch `god/deathmark-adjust`, cut from `origin/feat/Develop-Main` 84b153ff. It lands on Develop-Main
through the landing queue (kak-tools/LANDING_QUEUE.md) on the user's word.

## Why

Death Mark (Death, Tier 1) kills one person after 10 s and waits 20 s. Silent Doom (Veil, Tier 1) kills everyone in reach at
once every 10 s. Death Mark reads as useless next to it.

## Numbers (every level)

- `cooldown`: 2.0 s at all five levels (was 20 down to 16).
- `MARK_TIME`: 4.5 s at all five levels (was 10 down to 8).
- `GAWKERS` and `LOOK_R` keep their level steps (8-12, 4.0-5.0): the gawkers are the chain's fuel.
- DP cost, the aim, PICK_R, SLOW, the frail status and the quiet cast are unchanged.

## Levels: the mark passes on (the user's choice)

- `LEAPS` per level: 0, 1, 2, 3, 3 (level 5 keeps The Wake on top).
- When a marked one dies of the mark, the mark leaps to one of the gawkers who has come to stare at his body: the nearest
  gawker standing at the body, ties by instance id (no luck). The new one grows frail and slow and dies after `MARK_TIME`,
  where he stands, as a mark death (an ordinary death: it counts, the alarm hears of it, soldiers come to look).
- If no gawker has come to the body within `LEAP_WAIT` (the builder's call, about the time the gawkers take to arrive), the
  mark leaps to the nearest living person in the open within `LOOK_R` of the body instead. If there is none, the chain ends.
- Each leap's body draws gawkers in its turn, as the first did (the same luring), so the chain walks through the crowd it
  draws. The builder caps the gawkers lured by one cast so the town is not stripped of its day.
- A leap never takes someone inside, someone guised (as Death's undead spare them), or someone already marked.
- A marked one who goes inside before his time, or dies of something else, ends the chain there (no leap from him).
- The mark shows on each new one as it does on the first; the leap itself is drawn (a thin pale wisp from the body to the
  next), draw only.
- **Level 5, The Wake:** the last body of the chain rises as the zombie (the controller's call: with leaps, the first
  body's gawkers become the next marked). The Wake's rule is otherwise unchanged (Raise's level-1 numbers, CHAIN - 1 more,
  quiet).
- Several casts may run at once (the 2 s cooldown); each runs its own chain. A person can carry only one mark.

## Text

- The blurb, shape and level rows say the new numbers and the leap ("the mark passes to one who comes to look").
- Level 2-4 rows: "+1 leap" style text the skill tree and the level-change line read; level 5 twist text unchanged unless
  it must name the last body.

## Checks

- Tests: cooldown 2.0 and MARK_TIME 4.5 at every level; level 1 never leaps; levels 2/3/4 leap 1/2/3 times and stop; the
  leap takes the nearest standing gawker (tie by instance id); no gawker within LEAP_WAIT: the nearest person in the open
  within LOOK_R; none: the chain ends; a marked one inside or killed otherwise ends the chain; nobody inside, guised or
  already marked is taken; the Wake raises the last body; two casts at once run apart; the gawker cap holds.
- Bots and references: Death Mark is cast by many routes and hunt bots, so their rows move. Re-run them (through
  kak-tools/heavy.sh), re-gate the moved nights (wins at least 2/3, idle at most 45 s), and re-record with reasons. No filler
  casts, no src/ change to make a night pass.
- The full gate (through heavy.sh), and crowd_check prints `-535548941` (it casts no Death Mark).

## Decisions after review (the user, 2026-11-29)

- **A cast on one already marked is refused at no cost** (no Might, no cooldown, nobody else marked), the way Mind Whisper's recast
  is refused: `DeathMarkFx.refusal()` ("marked"), asked by `Rules.cast()`; the HUD says ALREADY MARKED and the aim rings him red.
- **Known gate exceptions, accepted:**
  - Silence the Witness (Death): idle 50 s (> 45). The faster mark stops each witness before the bell tolls, so the Lantern never
    speeds the clock and the next witness comes on the night's own schedule; any cast in the gap would be filler.
  - Ringers B (median 144 s), Capital Ringers (148 s) and Panic B (80 s, was 213 s): under route B's 150 s median floor. "The power
    is meant to be stronger now."
- **Accepted (the user, 2026-11-30):** Relic B 1/3 (2/3 at the base). The losing seed's marked Faithful falls 5.5 s sooner and the second halt's watch never clears; two honest bot tactics changed nothing. Relic B gets its own look later.
