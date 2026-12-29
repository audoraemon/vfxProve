# Great powers up close

The third of the eight improvements the user chose on 2026-12-29. The largest effects were drawn with flat shapes, neon colours and straight cuts, so
they looked less real than the town they strike. Drawing only: what a power does, when, and how many dice it throws are unchanged.

- **Tsunami.** The wave, its back, the flood and the spray take the colours of a real sea (`shaders/sea.gdshaderinc`): dark green-blue water, a light
  lip, foam in warm greys and white. The face has a hollow trough, tongues of foam falling from the crest, lace on the water and a boiling foot
  (`tsunami_wall.gdshader`), and both ends run out instead of ending in a cut. The crash throws up white water that tears into clots and drops
  (`sea_splash.gdshader`); it was a bundle of blue spikes.
- **Light of Solaris.** The pillar is fire on whole art pixels: a white-hot heart, eight tones of flame, tongues along its edge and round its foot
  (`solar_beam.gdshader`). The dark ash that crossed it like hairs is embers.
- **Tornado.** The funnel is cloud and dust lit from the left, with a skirt of dust, not white stripes on glass (`tornado_funnel.gdshader`). What it
  carries is the same cut stones and beams that fly off a broken house (`PuffArt`). The glow at its foot, which looked like a fire, is faint.
- **Pale Serpent.** Its body was a chain of flat circles. It is a drawn body now: scales, a belly and a mane of feathers, for each of 16 ways it can lie
  and seven thicknesses. A ring of broad scales hides the joint of neck and body. `tools/dev/fx_sheets/serpent_body.py` makes both pictures.
- **The Gate Below.** The rift has a far wall of cut earth in beds, so it reads as a hole and not as black paint.
- **Beams.** Every beam stands on a round foot on the ground (`FxParts.standing()`); they ended in a straight cut.
- **White-hot light.** The grade of the town turned the heart of a beam blue-grey at night and beige by day. What is drawn at almost full red and nearly
  full green keeps its light (`keep_glare` in `TownLook.grade()`), and so does bright fire, which a cloud's shadow turned khaki by day. Fire counts
  only where everything round it is bright: market cloth and skin have a few pixels of the same colours. No lit wall, cloth, foam or feather is that bright (`tests/test_great_powers.gd`).
- **Steady noise.** The noise that all effects share (`vnoise()` and `hash22c()` in `common.gdshaderinc`) takes its corners from whole numbers
  (`lattice()`). With a hash of real numbers the graphics card worked one corner out in two slightly different ways, and fast noise showed hard
  horizontal lines across the fire. The patterns of the other effects differ from before, with the same character.
- **Cut ruins.** The ruins of the two townhouses and of the barn, and the last frames of the townhouses' collapse, ended in a straight cut at their left
  edge. `tools/dev/mend_ruins.py` gave them a broken end.

`shaders/billow.gdshaderinc` holds the heaped, lit billows that foam and dust share.
