# Sun and shade, and people out of the dark

The user's wish (2026-12-28): what fits this game's look best? Measured on photographs of both towns and set against how other games do it, two
things held it back: by day most of the picture (six pixels in ten of the market and the church square) was one tan, and by night about one
person in four was hardly to be told from the street behind. Looks only: no rule, no person and no power reads any of it.

## Day (`TownLook.sun()`, DAY)

- **Walls by the way they face.** `structure_sprite.gdshader` `sun_light()` reads the building's face map (the one the lamps use at night):
  what is turned to the sun, up and to the left, is warm, what is turned away stands in the blue of the sky.
- **Pale stone takes 0.4 of the tint** (`SUN_PALE`). It shows every colour laid on it: the cathedral came out orange and blue-grey.
- **The cathedral's light is on the sun's side.** It was painted with the long side bright and the front dark, and its face map split it at
  one line. `tools/dev/small_decor/sunlit_cathedral.py` lifts the front, lays the long side back a little (each as a whole, so recesses and
  buttresses keep their depth; turning every stone round was tried and lost it); `face_maps.py` takes the sides from it.
- **Blue shade.** The grade's darks, the cast shadows and the shaded faces go toward blue, the highlights a little less yellow, and the
  brightest pixels are held back less.
- **Grey stones.** The streets' cobbles are grey and the squares' slabs pale (`GroundSkin.COBBLE_GREY`, `FLAG_PALE`), in DAY and NIGHT.

## Night (`Moonlit`, NIGHT)

- **People and animals are lifted** (`moonlit.gdshader`, one material for everybody): dark and middle tones brighter, the dark outline as it
  is. Warm colours are lifted less, because the grade takes bright warm pixels for flames.
- **The lamplight** (`Moonlit.LAMPS`) no longer fills dark outlines or turns every cloth amber.
- Tried and dropped: a moonlit edge on the figures (it replaced the dark outline that sets them off, and they blended in more), and a
  darker street (measured on the same frozen frames it helped nobody: the dark outlines need something lighter behind them).

## Not touched

CURRENT, the Cube and the war's field (pockets; the war's figures wear `WarPalette`).

## Switches

`--sun=off`, `--moonlit=off`: the look as it was before.

## Measured

- Day: tan was 60% of the picture at the church and is 46%; the market 68% and 59%; the gate 43% and 40%. (Before the cathedral's fix.)
- Night, 113 figures on the same frozen frames: hard to see 42%, now 21%; a figure against the street behind it 1.73 times the street's own
  contrast, now 2.30.
- Frame time, the look switched on and off inside one running town: day +1.5% (0.15 ms), night +2.0% (0.2 ms). The same draw calls.
