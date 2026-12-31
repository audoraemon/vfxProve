# Dominion's ten powers, as real as pixels allow

Batch 2 of `2026-12-30-power-visuals.md`; its eleven-line bar and its rules hold here unchanged. Drawing only: what a power does, when, whom it
hits, the order of its draws from the god's dice, the camera and the lights that the crowd and the war ask about stay as they are.

## The sign

The user's decision: Dominion's sign is sunlight that falls on the ground as through a church window, with shafts in dusty air. It takes the
place of the drawn star and rings, in the air and on the ground, and of the large glyph that hung in a black box over the place.

- **On the ground:** the light of a leaded window: panes of old, uneven glass in straw, honey and amber with a few pieces of rose and blue, and the
  shadow of the stone and lead between them. Light and shade are one picture, so it reads on bright paving at noon without burning out to white.
- **In the air:** the same window carried up along the sun's own direction (the towns' shadows fall that way too). A shaft is as bright as the
  glass the light has passed through, so every shaft stands over its own pane. Dust drifts in it.
- **Beginning, blow, end:** the panes light up one after another; the light flares when the power takes hold; at its end a cloud draws over it.
- The place keeps its exact size: the window's rim is the power's edge.
- Each power has its own window: a great rose for the Voice, a wheel that breaks for the Schism, bull's-eye glass for the Clear Mind.

## What is wrong now, and what each becomes

Judged from photographs of the version before (`41345b936`), by day and by night, five moments each.

| Power | Now | It becomes |
|---|---|---|
| Anathema, cursed | A neon violet diagram over the square and the houses, a violet glaze, neon boxes round the houses. | The window's light falls cold and its panes go dead one by one. What is left creeps to the houses: a torn, nearly colourless shade round each wall, and ash that lifts off it. |
| Anathema, hallowed | Gold lines, a white blot, drawn boxes. | A gold window, then one shaft of sunlight for each house, resting on its roof and on the paving round it. |
| Clear Mind | Blue lines over ground, houses and air for 30 s, a white blot. | Pale daylight through bull's-eye glass: round panes whose ripples move slowly, as long as the trance holds. |
| Divine Schism | A star, a red glaze, a flat red ribbon on the ground. | A wheel window that strains, then breaks along the crack: one half stays gold, the other falls through blood-red glass. Splinters of glass fly. A real crack in the paving. |
| Sacred Sanctuary | A star, a white blot, a black and gold hoop. | A window as large as the sanctuary, round or square, whose rim of small lights is the wall. It stays, quietly, for as long as the wall stands. |
| Voice of God | A star, straight white spokes, a smooth pillar, threads to each person. | A great rose over the whole square that lights ring by ring; when the Voice speaks the shafts blaze and a short ray falls on each one as the command reaches him. |
| Saint or Sinner | A star, a white blot, straight threads. | A medallion window that draws together on the chosen one. The saint walks in a shaft of sunlight, the sinner in a red one. |
| Will-o'-Wisp | Four flat discs, a drawn circle. | A cold flame of marsh gas with a pale heart and a trailing skin; its light on the stones; dew that glints where its hold ends. |
| Madness Bloom | Hardly a mote. | Small dark flowers push out of the paving's joints, open, breathe out their dust and wither. |
| Discord | A few violet dots. | A small eddy of dust, straw and scraps that turns once round the place and falls. |
| Mind Whisper | Almost nothing, on purpose (grade A). | Stays. Its file also serves Walking Corpse and several missions. |

## Order of work

1. The window light on one power (Sacred Sanctuary), shown to the user as a picture before anything else follows.
2. The other powers that carry the sign, then the three that do not.
3. Dice digest old against new, tests, frame times, draw calls, a film side by side, the user's yes, the full check on GitHub, landing.

## As built

- **`WindowLight`** (`src/fx/dominion/window_light.gd`) lays one window: `fall(owner, at, half, kind, glass, tall)` gives its light on the ground and
  its shafts, `drive()` / `put()` move both, `close()` draws the cloud over it. `rays(owner)` lays a short ray on each person a power takes. Eight
  windows are baked as distance fields in `assets/fx/windows.png` by `tools/dev/fx_sheets/windows.py`; the palettes are GOLD, PALE, BLOOD and COLD.
- **Light that cannot burn out.** The picture has 8 bits and the glow pass blooms everything over 0.8, so an added light turns pale paving into one
  white blot. The window's light goes over into the glass's own colour instead and stops at `most` (0.76 by day, 0.56 by night, where the town's
  darkness is laid over it afterwards and `bright` lifts it).
- **Kept for the game's sake.** Crowd, war and town ask about the lights a power registers. Every old pulse of light is still registered with the
  same place, radius, colour, strength and life, only unseen: `WindowLight.glow()`. No light was added.
- Anathema's window is a round lattice parted by a cross of stone. A lattice along the ground's own axes lies as diamonds on the screen; one turned
  by 45 degrees lies as bricks and reads as a drawn grid.
- The Schism's window breaks along the crack: the halves drift apart, one gold, one blood red. The crack is `CrackNet`'s, with the same number of
  draws from the god's dice as the ribbon before.
- Will-o'-Wisp, Madness Bloom and Discord carry no window: a cold flame with a ring of dew, dark flowers, an eddy of straw and scraps.
- Mind Whisper is unchanged.
- **An unseen light lights no street.** The alarmed town adds a warm street lamp for every warm registered light by day (`TownMood.power_blazes()`).
  It passes over a light whose own pool is hidden, or Dominion's light would count twice and wash the panes out.

## Speed

Old against new in turn, 1280x720, RTX 4050 Laptop. "Lower half": the mean of the quicker half of the runs, because the machine's own load moved
single runs between 7 and 40 ms.

| Power | Draw calls | Frame, ms | How measured |
|---|---|---|---|
| Sacred Sanctuary | 418 to 374 | 8.36 to 8.45 | lower half of 16 runs each |
| Voice of God | 720 to 636 | 11.84 to 11.82 | the same |
| Divine Schism | 805 to 567 | 10.42 to 10.62 | the same |
| Clear Mind | 365 to 353 | 8.08 to 8.00 | the same |
| Saint or Sinner | 420 to 381 | 8.04 to 8.02 | the same |
| Madness Bloom | 302 to 304 | 7.28 to 7.42 | lower half of 24 runs each |
| Discord | 302 to 304 | 6.88 to 7.01 | the same |
| Anathema, cursed | 345 to 327 | 8.07 to 7.93 | mean of 12, quiet machine |
| Anathema, hallowed | 352 to 338 | 8.44 to 8.11 | the same |
| Will-o'-Wisp, enthrall | 382 to 380 | 7.50 to 7.28 | the same |

The graphics card does 0.1 to 0.6 ms more a frame in Anathema and the wisp, and up to 0.9 ms in Divine Schism (the shafts add up fourteen looks a pixel). It was not the limit on this
laptop; a weaker card was not tried.
