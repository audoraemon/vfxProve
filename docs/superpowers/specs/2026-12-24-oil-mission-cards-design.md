# Oil Mission Cards: design

Date: 2026-12-24. Replaces the paintings of the Tarot Mission Cards (`2026-12-23-tarot-mission-cards-design.md`). The card's layout, phrases,
flip, lettering and controls stay.

## Why

The user: the painted images look AI-generated; they should be more unique, not necessarily pixel art, "high detail fantasy almost realistic".
What makes the first set look generated: every part is equally sharp, one recipe repeats (moon, church on a hill, lit windows, flowers in a
corner), each scene is staged like a play, and nothing says that the player is a god.

## Approaches

| | Look | Trade-off |
|---|---|---|
| **A, picked by the user** | Near-realistic dark oil, one close object, torn gold leaf for the god | Needs a different object and accent per card, or a hand turns brown |
| B | Gilded altarpiece | Cards look alike; day and night are hard to show |
| C | Misty fantasy realism | Could be any fantasy game |

## Rules for every painting

1. One hero object and one gesture, seen close. The picture tells the same riddle as the card's phrase.
2. Order of detail: the hero object is finished, the second thing is half finished, the rest is loose paint.
3. The unseen god is real gold leaf: one torn ring, flat, never glowing, broad enough to read in a five-card hand.
4. Faces are hidden. People are weathered and specific.
5. At most four colours; each card has its own accent.
6. Night is one candle in the dark; day is cold window light on a pale ground. This is the only sign of day or night.
7. Everything that matters, the gold too, lies inside the window the card leaves open: 10-90 % of the width, 27-76 % of the height. The banner,
   the plate and the frame cover the rest (found in the pilot: the first bell's falling star was hidden).
8. Never: a moon, a church on a hill, rows of lit windows, corner flowers, barrels, posed crowds, bloom, blue and orange film colours.

## The cards

| Card | Phrase | Hero object and gesture | Accent |
|---|---|---|---|
| warning | A star falls / The bell sleeps | A bell's clapper bound in linen; a hand stops short of the rope | verdigris |
| tax_collector | Rich eat / Poor feed | A ringed hand closes on the last coins; an empty bowl | deep red |
| spoiled_harvest | Golden grain / Black by dawn | A hand opens; its wheat turns to black dust as it runs out | wheat yellow |
| lost_lamb | A lamb hides / Wolves pray | A lamb under a cloak's hem; gloved praying hands close round it | lamb white |
| first_prayers | The poor kneel / Let none see | Cracked hands cupped round a candle stub to hide its light | candle orange |
| three_omens | Priests talk / Skies answer | A priest's finger points up; three black feathers fall past it | slate blue |
| feud | Ink dries / Blood boils | A treaty pinned to the table by a dagger; two fists on it | ink and one wax red |
| mask | Twelve walk / Two watch | A cracked white mask held behind a back | bone white |
| usurper | Two fall / One rises | Two crowns on a stair, one hand reaching for the third | tarnished gold and purple |
| trial | Four knots / Cut two | Bound hands, a rope with four knots, tilted scales | rope and dark red |
| hide_faithful | They knock / We are gone | A door bolt half drawn; warm cups left on a table | ember |
| silence_witness | Four saw / None speak | Four candles, three snuffed, fingers at the last wick | smoke grey |
| crusade | The sun comes / Make it set | A sun shield half sunk in mud; a mailed hand on its rim | crimson |
| miras_house | Mira is gone / Her ink is not | An open journal, a dry quill, a wet drop of ink | ink blue |
| broken_lanterns | Six lights see / Blind them | A broken lantern in a wrapped fist, oil running down | oil yellow |
| bell_ringers | Three bells / No hands | Three ropes swing; the empty gloves still grip one | rope and iron green |
| market_panic | They dance / Soon they run | A dancer's dropped shoe and ribbon under a stamping boot | ribbon red |
| informer | One knows all / Four know him | A coin passed behind a back; an ear in the dark | copper |
| unknown | The fog knows / It never tells | A shape under a pale cloth, a finger on the lips | fog grey |

## Frame, sizes, game changes (Claude's calls)

- Frame, banner, medallion and plate are repainted as real aged metal; the six tier metals are still recoloured from one silver master.
- The fitting step keeps full colour and soft edges for this set (the first set was cut to 128 colours with hard edges).
- Paintings are stored at 768 x 1152, drawn smooth with mipmaps.
- The living touches (`CardLore.LIFE`) are re-read off the new paintings; the gold ring gets a slow glint.
- The old paintings stay in git history under a tag, so the first set can come back.

## Order of work

1. Pilot: warning, tax_collector, trial, crusade, day and night, and the new frame, in the real game. The user judges it.
2. After the user's yes: the other 15 cards, a contact sheet for the user, then landing on feat/staging with the usual checks.
