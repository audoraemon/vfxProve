# The Crusade war in a man's ears

2027-01-02. Sound only. Second round after `2027-01-01-battle-sound.md`. The user asked for a more dramatic and more real war: weapons, men, the feeling of a man who stands in it, and every sound as clear as possible. They chose the way "In a man's ears", pain
"real but held", and allowed the downloads listed below.

## Why

Measured in a near film, a far film and every file of the landed battle:

- **The men are muffled.** 95 % of what a voice has lies under 1.0 to 1.65 kHz. The recipes cut the voices off at 2.2 to 4.6 kHz. What makes a voice a voice, 2 to 5 kHz, is 16 to 31 dB down.
- **Single blows drown.** 25 to 35 a second land near the camera. 1.5 to 2.4 a second stand out, by 7 dB. The loudest part of the whole is mud, 120 to 400 Hz.
- **There is no story.** From the clash to the end the far view stays between -24 and -26 dB. Nothing is heard of fear before the fight or of the wounded after it.

## What one hears

The war is told in six parts. The battle itself decides which part it is; nothing is timed by a script.

1. **Waiting.** The host stands or comes on, nobody has met yet. Wind and banners, mail that shifts, a cough, a murmured prayer, a horse that snorts or calls, a sword drawn, one wordless call along the line. Near the camera a man breathes. The closer the host, the faster.
2. **Arrows.** Strings, the hiss overhead, then what they strike: a shield, the ground, a man.
3. **The clash.** One held breath of quiet when the lines are about to touch, then the shout of both hosts and boards and steel in one wall.
4. **The grind.** Blow by blow: the swing, then what it meets. Men strain, gasp, curse without words, cry out when hit. Waves: it swells when men join and sinks when they fall.
5. **Breaking.** A squad gives way: panic, running, arms thrown down, a long cry going away.
6. **Silence.** When nobody is at the blade for a while, and after the end: the roar dies, wind, ravens, a groan, someone who sobs, a loose horse. Our cheer comes first, the quiet after it.

**A man's ears.** When the camera is near (zoom 1.0 and closer, the battle's own view), one is beside a man. His breath and his heart rise with what is near him: blades, falling men, arrows. They are felt more than heard and lie at the lower edge. When a stone
lands or a gate breaks close by, the ears go dull for about three seconds: everything sinks behind a wall, a soft high tone stands in the head, then the noise comes back. Not more often than every 20 seconds.

**Two hosts.** Ours are townspeople: higher, rough, each for himself. Halcyon's are soldiers: lower, short, together. One hears who strikes, who is hit and who breaks.

**Weapons.** Every blow is two sounds: the air it cuts, and what it meets.

| Met | Heard |
|---|---|
| Steel on steel | a hard, bright stroke with its own ring, now and then the slide of edge on edge |
| Mail or armour | a dull blow with a rattle of rings |
| A shield | wood, and the iron rim |
| A shaft | a dry crack |
| A body | cloth, weight, the breath knocked out of him; nothing wet |
| A knight's or the Champion's blow | heavy plate, more weight under it |

**Horses.** Snorts and calls before the charge, a scream now and then when a rider is struck, a call from a loose one in the silence.

## Clarity

What is near must be understood at once, so the mix makes room instead of getting louder:

- The beds (roar, fray, host, wind) go through a bus of their own that gives way under every near blow and voice, for as long as it lasts (a compressor listening to the near bus). They also leave a gap at 1.5 to 5 kHz, where voices and steel live.
- Fewer at once: at most one blow every 0.11 to 0.24 s, one voice every 0.5 to 1.4 s. The nearest first. What is heard is whole and sharp, what is not heard is in the roar.
- No voice recipe cuts below 7 kHz, no steel below 14 kHz. Mud under 200 Hz is kept for what is heavy.
- Near and far stay different: the farther, the duller and the fewer. What a power does stays above the war.
- Music steps back by 4 dB while men fight, so that they are heard.

## Rules for the builder

- Nothing here is read by the battle and nothing draws from its dice; no light, camera or rule changes. The recorded battles replay exactly.
- No words in any voice, no marching steps, no marching drum, nothing thin or buzzing. No wet sounds of wounds.
- Pain is rare so that it counts: a scream not more often than every 9 s, a dying man's breath every 14 s, and no recording twice within four of its kind.
- Every recording used is CC0 or public domain and is listed in CREDITS.md. Some reels of the USC library hold film music: no such part is used.
- Old film reels hiss: their noise is taken away with a measured gate per band, never so far that the voice turns to water.
- Options: the Sounds slider rules all of it. The dull ears and the heart are part of "Great moments" and go off with it.
- Frame time: no more than 0.1 ms on the whole battle.

## How it is built

- `WarTale` (new): which of the six parts it is, from what WarEar already counts (at the blade, on their way, shots, phase, squads that flee). Pure arithmetic, tested without a scene.
- `WarEar`: beds follow the part; gates per host; swings before blows; the near man.
- `WarMan` (new): breath, heart and dull ears of the man near the camera.
- Buses: `War` (to SFX) with the filter of the dull ears; `WarBed` (to War) with the gap and the compressor that listens to `WarNear`; `WarNear` (to War).
- Recipes in `tools/audio/battle.py`; cleaning of the old reels by `tools/audio/foley.py` (a layer's `hiss`).

## Approaches

- **In a man's ears (chosen).** The most work; the nearest to what was asked.
- War film: bigger than life, booms and dark tones. Its low end hides single sounds.
- Clear only: today's plan, unmuffled. No fear before and no silence after.

## Downloads

68 recordings, 371 MB, from the USC Optical Sound Effects Library on archive.org (Red Library, Gold Library, Sunset Editorial), each part marked CC0 1.0: swords (8), armour, arrows and ram (5), men (29), crowds in battle (13), horses (12), a raven (1).

## Proof

- Near film: at least 4 strokes or voices a second stand out by 10 dB or more between 1 and 8 kHz (before: about 2 by 7 dB).
- Voices: 95 % of their energy reaches at least 2.5 kHz (before: 1.0 to 1.65 kHz).
- Far film: at least 8 dB between the waiting, the height of the fight and the silence (before: 2 dB).
- No clipped sample; the whole not louder than before by more than 1 dB.
- Tests: the six parts from made-up counts; who may cry and how often; buses exist and listen to each other; the dull ears end; silent on the bench; the battle's fingerprint is the same with sound and without.
- The user hears old and new side by side before it lands.

## As built (2027-01-02)

- 251 files, 1,536 in the whole catalog. New kinds: mail, hurt, strain, scream, dying, sobs, calls, a cry for each host, harness, cough, prayer, a drawn sword, breath, panting, heart, dull ears, arrows in a shield and in a man, neighs, shrieks, snorts, ravens, and the field when it is over.
- Changed against the plan: blows come 0.12 to 0.3 s apart in uneven bursts (about 3 to 4 a second), not every 0.11 to 0.24 s, and not all at one level. Without gaps the near sounds hid each other. Who falls is heard alone for a second. Arrows are heard three times more seldom while men fight hand to hand.
- The roar steps back by up to 5 dB when the camera comes near. The fear of the man beside the camera grows as the lines come nearer, and his heart is heard before they meet.
- Measured on one battle of level 5, old and new, the same battle second for second until a stone lands (the hit's short freeze runs on the wall clock, so even two films with the same sound part there):
  - Far: 8 dB between the wait and the height of the fight (before 4), 8 to 9 dB down to the quiet at the end (before: nothing at all was heard there).
  - Near: strokes stand 8 to 10 dB over what lies under them, the best tenth 11 to 14 dB (before 7, and 8 to 9), 2 to 4 a second. The plan's 4 a second by 10 dB is not reached: more blows a second hide each other again.
  - Background 13 dB under the near sounds. All voices reach 2.5 kHz or more. Loudness within 1 dB of the old one, no clipped sample.
  - The ear takes 0.16 ms a frame in a debug build, 0.045 ms more than before.
- All 114 recorded battles replay exactly (2027-01-02, `refs_check.sh --only=^crusade_`): only the sound changed.
