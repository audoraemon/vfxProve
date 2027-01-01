# Dominion and Decree: the sound of their twenty powers

2027-01-01. Follows `2026-12-31-power-sounds.md` (the twelve powers redrawn first), whose bar, tools and rules hold here too.
The pictures these sounds follow: `2026-12-31-power-visuals-dominion.md` and `2026-12-31-power-visuals-decree.md`.

## What the user chose

- Style: **church and stone**. Dominion: ringing glass, church organ, a high clear choir. Decree: a chisel on stone, iron, one great
  bronze bell, deep men's voices on a single note. The two gods are easy to tell apart with closed eyes.
- Free recordings only (CC0 or public domain); every one used is listed in `assets/audio/CREDITS.md`.
- All twenty powers of the skill tree. Sound only: no rule, number, light, camera shake or random draw changes.

## What was wrong

Measured on 2027-01-01, before any change:

- Every cue was dry of the town: no echo from the walls, no god's voice under the great blows. The twelve redrawn powers have both.
- The pictures are glass, stone, iron and bronze; the sounds were singing bowls, electronic drones, small percussion and whispers.
  No law had the sound of a chisel, though every law is now cut into the paving.
- Five held loops were 4 to 6 s long, so the ear finds the repeat.
- Clear Mind (30 s) and Sacred Sanctuary (40 s) were silent after the cast, while their windows of light lie there all that time.
- The three takes of many cues were the same sound at the same loudness.
- Some blows came off their frame. The Voice's peak was 2.08 s after the strike; Disorder's bell rang 0.3 s before the picture tolls it.

## The two palettes

| | Dominion | Decree |
|---|---|---|
| Carries the sound | single rings of glass, tuned to D; stained glass breaking | taps of a chisel on stone, one by one; stone ground on stone |
| Weight | the organ's pedal, a soft drum | one great bell brought down to D, a charge going off far down |
| Voice | high women's voices | men, all on one note |
| Air | long breaths | dust, grit running off, chains on a winch |
| Key | D major; in the dark, the same church a half tone apart | D, nothing else |

Organ and choirs are rendered from sampled instruments (`tools/audio/music/church_*.score.json`, `voice_dominion_*`, `voice_decree_*`).
Everything else is a recording, put together by `tools/audio/holy_powers.py`.

## The powers

| Power | What is heard, and when |
|---|---|
| Mind Whisper | Almost nothing, on purpose: a breath, one ring of glass |
| Discord | An eddy of dust and scraps, two glasses a half tone apart, people talking across each other |
| Madness Bloom | Paving splits, roots creak up, a breath of dust, a heart |
| Will-o'-Wisp | A flame's flutter without its weight, glass, high voices; a 12 s loop |
| Clear Mind | Round low panes open one by one (0 to 0.9 s), the calm spreads; **new:** a quiet held chord for as long as the trance |
| Saint or Sinner | Saint: the organ opens, far bells. Sinner: the same church in the dark, one low bell |
| Sacred Sanctuary | The cloister's panes, then at 1.0 s the guards' staffs strike the ground; **new:** a held chord while the wall stands |
| Anathema | Cursed: panes die one by one, lower and lower, ash on the wind. Hallowed: the gold window and a feast day's bells |
| Voice of God | The rose lights in four rings of glass, a breath held, then at 1.6 s the whole organ and choir |
| Divine Schism | A chord pulled a half tone apart, lead and glass complaining, two cracks, then at 1.8 s a great window comes down |
| the end of Clear Mind, Saint or Sinner and Sanctuary | **new:** a cloud draws over the window: the organ lets go of its breath |
| Leaving Is Prohibited | Four strokes of the chisel, then at 0.6 s the amber dome closes with the bell; it rings where someone is turned back; at the end it cracks and falls in lumps |
| Breathing Is Prohibited | The air runs out and at 0.5 s there is none: a heart, pressure on the ears; then it all comes back with the dust |
| Redefine | A pen, parchment, the seal in the wax at 0.35 s |
| Bound in Law | A chain runs out of the ground, two shackles shut at 0.45 s; links run as a fate passes along |
| Erasing Distance | Two seams tear, the ground folds like heavy cloth, crashes, and heals with one low note |
| Disorder | The cut, slabs knocked out of place at 0.6 s, the bell at 0.85 s coming out of its own echo; at the end every stone drops |
| Eminent Domain | Two long cuts and the stakes torn out; **new cue** at 0.8 s for the shove itself |
| The Fenced Rule | Six bars driven in one after another (0.2 to 0.8 s), then the notices nailed on |
| The Closing Cage | Bronze walls rise and stand at 0.8 s, their letters catch fire; feet plough the paving; at the end walls, bell, and light |
| The Sealed Verdict | The cut, a page, the bell let down on its chain; one soft toll for each of the last ten seconds; the seal and the one great bell |

## Over the town

- Two new echoes: `echo_church` (a church's answer) and `echo_bell` (the bell from the far walls); stone for the blows on the ground.
- Two new voices: `voice_dominion`, `voice_decree`, at least 12 dB under the blow, at most one every 4 s, as the other gods' are.
- The music and the town step back for the great blows: the Voice, the Schism's break, the crash, the shove, the Cage shutting, the seal.
  Those that step back 5 dB or more and have an echo also rattle the town, by the rule that already holds (`Sfx.SHAKES`).

## Levels

A cue keeps the loudness it had, so a power is as loud as it was. Only what leads up to three great blows is softer (the Voice by 2.8 dB, the Schism
by 3.1, Eminent Domain by 1.6): in the first films the build-up was as loud as the blow. The new held chords are quiet: about as loud as the hum of a law.

## What borrowed the old sounds

The Crusade battle used the Cage's clang for its winches and its shutting for the gate; the Cube's rite used the Cage's rise for its gate stones and
the Wisp's hum for its tree. They keep the old sounds, as cues of their own (`war_ratchet`, `war_unbar`, `cube_rise`, `cube_hum`).

## How it is checked

`python tools/audio/holy_powers.py --check`: a blow is at full within 0.12 s, stands 12 dB over its own average, has weight (under 120 Hz)
and an edge (over 2 kHz); a loop is 8 s or longer without a seam; a blow that comes later in its cue is the loudest thing in it, on its
frame. Then the sound suites, and the old and the new sound side by side on a page for the user.

What cannot be measured is whether it is beautiful: that is the user's to judge.
