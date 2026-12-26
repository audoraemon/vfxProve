# Clothes in other colours

**Why.** A town of 260 citizens has 16 looks. 29.2% of the people had someone in the very same picture within 1.6 ground units of them, so a crowd read as
copies. The user chose more clothing colours made from the art we have: no new generated art, no change to any mission.

**What the player sees.** The same people in ten colours of clothes: the one they were painted in, and nine dyes (madder red, moss, linen, woad blue, orange,
plum, teal, weld yellow, rose). Faces, hair, hoods, aprons, hats, belts and boots stay. No browns: they vanish on the tan streets.

**Who is never dyed.** Soldiers and guards, the clergy, the bell keeper, the rescue corps, the engineers, the mayor and nobles, and anyone a mission gives a
look of his own (`Person.design_wanted`), so that a part to play is still known by its clothes.

**How.**
- `tools/dev/make_people_hd.py` cuts the clothes out of every frame (`clothes()`) and packs them once more, in greys, into the sharper people's atlas. The
  colours that are clothes are listed for each look in `make_people_hd.json` ("cloth"): `sure` ones are only ever clothes, `shade` ones are shared with hair
  or skin. A patch without a sure colour, or a small one ringed by hair and skin, is left out, and so is what is like no colour of the standing pose (tears).
- Only the two views that face right are packed; the game mirrors them. They fit in the space the atlas had left: it stays 3072 x 13056 pixels, and the
  bodies in it are the same pixels as before.
- A dyed person's design is named `look#dye` (`resident_b#moss`). `PeopleArt.info()` gives the body's table plus the place of the clothes and the dye, and
  `PeopleArt.draw_cloth()` draws them over a body just drawn. The living, the dead where they lie, a body being carried and the walking dead all use it.
- The dye comes from the order people were made in (`stagger_key()`), never from the crowd's random numbers, so no mission changes.
- Off in a headless run; `-- --clothes=own` turns it off in the game.

**Measured** (The Tax Collector, calm town, 260 people): a double within 1.6 units 29.2% before, 2.1% after; 16 different looks before, 124 after. Mission
bench, three pairs run in turn: 77.5 / 81.0 / 103.8 frames a second without, 80.2 / 88.7 / 108.6 with (a busy machine), the same 636-637 draw calls.

**Known.** `resident_a`'s bucket has the very yellow of his coat, so in the bucket brigade it takes a little of his dye. A crouching child may show only four
pixels of clothes.

**Tests.** `tests/test_clothes.gd`: names, tables, no dyed pixel beside a body in any frame of any move, no frame that loses its clothes, no soldier dyed.
