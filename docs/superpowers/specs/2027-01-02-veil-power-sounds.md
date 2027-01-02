# Veil: the sound of its ten powers

2027-01-02. Follows `2026-12-31-power-sounds.md`, `2027-01-01-holy-power-sounds.md` and `2027-01-02-passage-power-sounds.md`, whose bar, tools and rules
hold here too. The pictures these sounds follow: `2027-01-01-power-visuals-veil-death.md` (living shadow).

## What the user chose

- Style: **the dark eats sound**. Where the shadow falls the town goes dull and quiet. Then one hears what is close: heavy cloth, a slow breath, cold air
  along the stones. The Swallowing Dark and Evernight have deep earth under them. The town's sound comes back when the power ends. Veil's voice: people who
  hum with closed mouths, barely there.
- 22 new recordings from the USC film sound library (CC0), 78 MB, in the sound library outside the repo.

Two other styles were shown: *something alive* (a huge animal; the scariest, but less secret than Veil is) and *deep night* (wind, owls, wolves; close to
Passage's wind).

## What was wrong

Measured on 2027-01-02, before any change:

- No echo from the walls and no god's voice. The four gods done before have both.
- Unseen Hour (20 s), Shadow Play (30 s), Cloak of Night (25 s), Dread of the Dark (25 s) and Dreamless (20 s) are silent after the cast, while their
  pictures stay. Only The Swallowing Dark is heard as it ends.
- Evernight takes a group of people every 2 s without a sound, and the dawn comes back without one.
- Ghost moans, a vampire's bite, slime and a gravity machine from game packs stand in for shadow.
- All but Silent Doom and Blight have one take: every cast sounds the same.

## The dark eats sound

`src/audio/veil_hush.gd` (`VeilHush`) looks at the ground the camera looks at, five points of it, ten times a second. Ground under Unseen Hour or Evernight, and inside The Swallowing
Dark, counts whole; dusk that a Veil cast left counts a little under half. Blight's footholds do not count: they stay all night, and the town would never be
heard again. As much as it finds, the town's beds and its placed sounds (water, mills, work, animals) sink and go dull. Voices, screams, alarms, blows, powers and music
are not touched: the player needs them. It only reads; it draws from no dice and wakes nobody.

## The powers

| Power | What is heard, and when |
|---|---|
| Silent Doom | A thread of smoke is drawn down with a breath that goes in and does not come out; at 0.45 s a soft fall, cloth, nothing else |
| Blight | Damp climbs the wall: timber groans under it, grains of plaster run off; at 0.8 s a beam gives inside the wall. A person: a shiver, a cough's worth of breath |
| Slumber | Two lids of heavy cloth close from both sides and meet at 0.6 s; a long breath out. **New:** the sleepers breathe, slower and slower |
| Cloak of Night | Strips of cloth whip up and wind round, shut at 0.5 s. **New:** the cloak drops as its time is up |
| Unseen Hour | A great gauze is thrown out over the roofs and lies down at 0.7 s. **New:** still air under it while it lies; it is drawn off at the end and the town is back |
| Dreamless | A silk thread is drawn out of a sleeper's breath, 0.8 s. **New:** at the end the breath that fails |
| Dread of the Dark | The wall stands up out of the ground, cloth and earth, at full at 0.8 s. **New:** it breathes while it stands, and sinks back |
| Shadow Play | Shadows are peeled off the stones like wet cloth and stand at 1.0 s. **New:** they lie down again |
| The Swallowing Dark | The ground sighs open; a slow pull with stones going over the edge, 20 s without a repeat, swelling with the circle; the rim heaves up for 1.4 s; it shuts, once, far down |
| Evernight | Night runs out over the town for 3 s, lamp after lamp goes out. 27 s of held night without a repeat, heard wherever the camera is. **New:** each taking is a breath drawn into the dark; at level 5 the false torches are swallowed; the dawn gives the air back |
| The Pale Eye (level 5) | A lid that opens: one small wet breath and a thin ring. Three takes |
| A cast that finds nothing | Cloth that falls on empty ground |

## Over the town

- Echo and voice only where Veil is a doomsday: the Swallowing Dark's fold (stone) and Evernight's front (wind). The quiet powers stay without them, and none of them ducks the music:
  they are for the god's ears (`test_power_sounds`, the Veil's quiet band).
- `voice_veil`: closed mouths, a low cluster that sinks by half a tone.

## Levels

A cue keeps the loudness it had, as the game plays it, within 0.2 dB. New cues lie under their cast: ends 2 dB or more, held loops 6 dB or more.

With the town gone, a held loop is all there is to hear. The first films of Unseen Hour, Dread and Evernight were a blanket over the speaker: next to nothing above 1 kHz. Now
cold air lies over the cloth, the breath and the hum, 15 to 25 dB under the body, in slow gusts. A steady hiss hid Dread's single breaths, so its air lies lowest.

## How it is checked

`python tools/audio/veil_powers.py --check`: the blows' weight and edge, loops of 18 s or longer without a seam, later moments on their frame. Then the
sound suites with a new one for what is held and let go and for the hush; recorded missions replay exactly; the old and the new sound side by side on a page for the
user.

What cannot be measured is whether it is beautiful: that is the user's to judge.
