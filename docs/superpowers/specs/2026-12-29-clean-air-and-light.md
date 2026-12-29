# Clean air and light

The second of the eight improvements the user chose on 2026-12-29. Four things in the air and the light showed how they were made (`CleanAir`). Drawing
only: no rule asks any of it. `--clean-air=off` brings back what was.

- **Haze.** The mist of the country was round pale clouds with a checkered edge, crossed by bright stripes. It now lies along the ground in long flat
  banks (`town_mist.gdshader`, `flat_banks`), fades in sixteen steps instead of eight, and is thinner at noon. The sunbeams outside the walls are fainter
  at noon and fade in 28 steps instead of ten, so no checkers show, and they
  come in over five ground units past the walls, not on a straight line. Evenings and dawns keep how thick their mist is.
- **Lamp posts.** A lit post was brightened by its lamp so far that the night's grade took the wood for a flame, and the whole post glowed orange. It is
  warm wood now.
- **Torches at noon.** The torches of the walls, the bridges, the forges and the squares burn low, with a thread of smoke. In the evening, at dawn and by
  night they burn high. The watch fires on the towers are painted into the towers and burn all day.
- **The fire in a street torch's bowl** was four rectangles. It is a drawn flame now (`tools/dev/fx_sheets/low_torch.py` makes both).
- **The stone bridge** had slabs blotched with orange. They keep their light and take the colour of the plain slabs (`tools/dev/fx_sheets/calm_bridge.py`,
  run once on the art; `--clean-air=off` does not bring the orange back).

## Looked at and left

The Capital's river ends in a straight line at the edge of the drawn ground, and so does the mist. The player's camera never shows that edge
(`Mission.clamp_view()`), only a test camera without the limit does.
