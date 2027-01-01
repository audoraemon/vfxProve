# Passage: the sound of its ten powers

2027-01-02. Follows `2026-12-31-power-sounds.md` and `2027-01-01-holy-power-sounds.md`, whose bar, tools and rules hold here too.
The pictures these sounds follow: `2027-01-01-power-visuals-passage.md`.

## The style

**Chosen while the user slept, for the user to confirm or change.** The user's own choice for the pictures was "an opening onto the other place, with
wind as its breath", and a beam for Skylift. The sound says the same thing in the same order:

1. **The paving gives way**: joints tick open, slabs crack and grind, loose stones fall.
2. **The other side breathes through**: a hollow wind, the same in every power.
3. **What lives there comes**: sky, water, fire, cold, or the light of heaven.

Two other styles were weighed. *Only wind* (every power a different wind) is close to Ruin's Tornado and says nothing about doors. *Magic* (chimes,
shimmering tones, portals from a game library) is what the powers had; it does not fit pictures this real.

What marks the god: a singing bowl on D and A, for runes, glass and stars, and a choir that sings open fifths only. A chord without a third is a door that
stands open. Dominion has glass and a church organ, Decree a chisel and one great bell, so the three stay easy to tell apart.

Free recordings only (CC0 or public domain), all from the library on disk; nothing was downloaded. Sound only: no rule, number, light, camera shake or
random draw changes.

## What was wrong

Measured on 2027-01-02, before any change:

- No cue had an echo from the walls or the god's voice under it. Ruin, Dominion and Decree have both.
- Skylift's jump, its great moment, was 12 dB softer than its warm-up.
- Three powers fell silent while their picture stood there: the Folded Ward (25 s), Doors of the Dead (45 s, but for the dead themselves), and the
  ends of Mirrorfold, the Ward and All Roads.
- The Hellmouth's two loops were 4 and 6 s long, so the ear finds the repeat.
- A teleport effect, a portal effect and a "cure" chime from game sound packs stood in for stone, glass and air.

## The powers

| Power | What is heard, and when |
|---|---|
| Skylift | Eight runes are written, each a stroke on a bowl and a tap in the stone; grit and wind climb; a choir is drawn up with them and cut off at 1.4 s. There the air claps shut, and a ring bursts where they stand now |
| Windfall | The sky rips; what it drops howls down for 0.7 s; then crates, beams, pots and iron hit the street at once. Oil: jars, then fire. The meteor roars for a second and strikes |
| Hound Gate | Slabs heave up, the gate is pushed through the street and lands. Chains run, hinges groan, and at 1.2 s two iron leaves stand wide with a furnace behind them |
| Hellmouth Spark | Stone tears for 0.6 s, then fire comes up the hole all at once; 12 s of furnace without a repeat; the ground shuts over it like a lid |
| Door to the Deep | The street breaks over water that is already climbing (0.8 s), the water bursts out, runs thin over the stones and turns; at the end it runs back down and the stones fall to |
| Mirrorfold Passage | A sheet of glass slides over the paving, settles and rings; its twin answers. A step through it: one drop, one ring. **New:** it lifts, the same run backwards |
| All Roads Lead Here | Wheels and stones, as if a hundred years of carts went by at once, close on the click at 0.8 s. No footsteps and no marching. **New:** at the end dust settles |
| The Folded Ward | Cloth, glass and pressure fold up on four sides and lock at 0.8 s. **New:** wind leaning on thick glass while it stands; the folds fall open at the end; the Pocket Square folds shut with a sound of its own, not the mirror's |
| Doors of the Dead | The warmth goes out of the street and frost runs along the joints, tick by tick; the first door bursts. **New:** the cold comes up the street in breaths while the doors stand open. Then the dead are called back and the doors fall to, one after another |
| Heaven's Door | Something the size of a church falls for 1.2 s and lands; bronze leaves part over 2.6 s and light sings behind them; the whole sky goes in at the door; it slams; it goes back up |
| The Far Gate (All Roads at level 5) | A door of stars: stone, night wind, bowls far inside. Three takes instead of one |

The hounds, demons and ghosts keep their voices: their pictures stayed too, and the user has heard and kept them. So do Skylift's falling goods, the
looting, the plague and the small stones of Windfall.

## Over the town

- Echoes from the walls for the great blows, from the echoes that already exist: stone, blast, fire, water, wind, bell.
- A new voice, `voice_passage`, at least 12 dB under the blow and at most one every 4 s, as the other gods' are.

## Levels

A cue keeps the loudness it had, as the game plays it, within 0.2 dB. Exceptions, measured on 2027-01-02: Skylift's jump +9 dB (it stands over its warm-up now),
the meteor's strike +2 dB, the Hound Gate's landing +1 dB; Skylift's warm-up, Heaven's Door's swell and a step through the mirror -1 dB, a person taken by
Heaven's Door -2 dB (many are taken at once). Filmed in the game with the old and the new sound: no sample reaches full scale.

## What borrowed the old sounds

The Cube's rite used the Hound Gate's sinking for its stones and Heaven's Door's swell for its light. It keeps the old sounds as `cube_sink` and
`cube_swell`.

## How it is checked

`python tools/audio/passage_powers.py --check`: a blow is at full within 0.12 s and has weight (under 120 Hz) and an edge (over 2 kHz); a loop is 8 s or
longer without a seam; a blow that comes later in its cue falls on its frame; a cue that leads up to another's blow has got out of its way (7 dB down)
when that blow falls. Then the sound suites, and the old and the new sound side by side on a page for the user.

What cannot be measured is whether it is beautiful: that is the user's to judge.
