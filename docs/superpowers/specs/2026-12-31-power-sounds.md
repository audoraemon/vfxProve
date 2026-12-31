# The powers, as real to the ear as to the eye

The user's wish (2026-12-31): the powers have been redrawn to look real, so their sound and the ambience should be as real and as dramatic.
Sound only: what a power does, when, whom it hits and how many of the game's dice it throws stay the same.

## Decided by the user (2026-12-31)

- **Style: a real disaster with a god's voice under it.** Real thunder, stone, fire and water carry the sound. Under the big hits lies a faint divine
  layer, one per god. Not pure realism (the gods would sound alike), not a film trailer (tiring over a long night).
- **First batch:** the twelve powers whose picture is done (Smite, Ember, Scatter Strike, Earthshatter, Dragonfire Parade, Cinderfall Barrage, Wrath of
  the Sky, Tsunami Breaker, Light of Solaris, Tornado Tempest, The Pale Serpent, The Gate Below), and the drama: great moments, the town's mood, the
  aftermath. The other gods follow as their pictures land.
- **New recordings may be downloaded** when they are CC0 or public domain. Every file is listed in `tools/audio/foley/SOURCES.md`.

## What was wrong (measured on a94331aa7)

1. Slow motion slowed the sound with the clock: at a great moment the strike played at 0.35 of its pitch, about 18 semitones low.
2. The mood, the bars and the aftermath (with its crows) had no sound.
3. Tornado's wind, the blaze of Solaris and the rise of the Tsunami had almost nothing below 250 Hz.
4. Lava, the dragon's breath and the tornado's wind were loops of two seconds: the ear hears the cycle.
5. Every power sound was mono, and none rolled away over the roofs. Nothing in the town answered a blow.
6. Ember: the user's note of 2026-11-19, "like flies flying, not blazing fire". It had nothing below 250 Hz.

## The bar

A sound is ACCEPTED only if it passes every line.

1. **It is a recording of the real thing,** or of something that behaves like it. No synthetic zap, no video game blip.
2. **It has weight.** A big hit has energy below 80 Hz and a clear crack above 2 kHz, not only the middle.
3. **It has a beginning, a blow and an end.** Quick to strike, slow to die. The end is longer than the blow.
4. **It is in a place.** The blow is where it strikes; its echo rolls away to both sides.
5. **It follows the picture.** The loudest instant falls on the frame that strikes; what stays on the ground is still heard.
6. **No loop is shorter than eight seconds,** and none has an event that gives the cycle away.
7. **No take twice in a row,** three takes or more for what is heard often.
8. **It leaves room.** Played levels stay where they were (`loudness.py --table`), so the balance between powers does not move.
9. **The god's voice is felt, not heard.** It lies at least 12 dB under the blow.

## How a big power is built

| Part | What | Where it lives |
|---|---|---|
| Warning | the ground, the air or the sky before it comes | the power's own cue |
| Blow | crack, body and weight, mono, at the place | the power's own cue |
| Body | the loop while it lasts | the power's own cue |
| Echo | the blow rolling away over the town, stereo | `Sfx.ECHO`, shared by kind: thunder, blast, stone, water, fire, wind |
| Voice | the god under it | `Sfx.VOICE`, one per god, at most one every few seconds |
| Remains | debris, hiss, embers | `Sfx.AFTERMATH` as before |
| The town's answer | shutters, tiles and glass, then a dog far off | `Ambience`, from the loudest blows only |

## The drama

- **A great moment.** The blow keeps its own pitch (the clock slows, the sound hardly does). The town's beds and the music fall away as the bars close,
  so the blow stands alone, and come back as the bars open. A sight that comes late is led in by a held breath.
- **The last blow.** One deep toll, then the same silence.
- **The town's mood.** Three stereo beds that follow `TownMood`: a restless wind (uneasy), a storm wind with a low drone (emergency), and roaring air with
  embers and a far low choir (collapse). They replace the calm bed as it goes; birds and children fall silent with the same dials.
- **The aftermath.** The mood's beds and the crowd's go; what is left is wind over ruins, small fires, crows, and one far bell. How much of it follows how
  grim the view is.

## Rules

- Nothing in the rules reads any of it. Its dice are its own. A scripted run hears what it heard before.
- A switch: `-- --echo=off` leaves out echo, voice and the town's answer.
- No recording that may not be in a public repository.
- The user hears old and new side by side on a page before anything lands.

## The mixer (found while filming)

The Master bus's compressor began at -12 dB with a 0.02 ms attack: it cut the front off every blow and pressed all of them to one level, so Smite
landed as hard as the Tsunami whatever the files held. It now begins at -8 dB, 2.5:1, with a 12 ms attack and a 180 ms release: the crack comes
through, a great blow stays greater than a small one, and the limiter behind it (-0.5 dB) still stops clipping. Calm play is under the threshold and
sounds as before.
