# Objects redrawn with more detail

The user asked on 2027-01-01 for the town's plain objects to be redrawn with higher detail, in four groups, in this order: street things; rocks and
bushes; mills, barn and harbour; walls and towers. Each group is shown to the user in the town before it lands.

## What was wrong

The buildings carry 60 to 72 percent textured pixels. The street's things carried 4 to 16 flat colours on 12 to 34 px: a barrel read as a brown
cylinder and a crate as a flat box.

## How they are made

1. A sheet of objects is painted large on flat magenta (Codex CLI, `concepts/street/`), at the game's angle and with its light from the upper left.
   The old pictures go along as the reference for the way each object faces.
2. `tools/dev/make_street_things.py` cuts each object out, shrinks it, gives it the town's own strength of colour (saturation about 0.56, light about
   0.34), keeps 32 colours and a hard edge. It adds no noise and draws nothing by hand.
3. The pictures are in finer pixels than the world's: four of them to three (`"scale": 0.75` in the manifests), the same as the townspeople
   (`PeopleArt.HD_SCALE`). An object stands as large as before with a third more pixels each way.

## In the code

- `DecorSprites`: a set's `size`, `anchor`, `glow`, `glass` and `end_post` stay in world px whatever its scale; `px` is the picture's size in its own
  pixels and `source()` turns a part of the set into a part of the picture.
- `ArtKit.tex()` takes the size to draw at.
- Shadows (`TownShadows.decor_mask()`) and lamplight (`TownRelief._card()`) are made at the size an object is drawn.
- A street lamp has three ways to stand in the town: as decor, as a structure (`SpriteArt`, where the scale becomes `fit`) and as the town look's own
  prop (`TownLookDecor.town_lamp()`). All three read the same picture and the same glass.
- Buildings keep the world's own pixels.

## Rocks, bushes and flowers

- Painted in finer pixels like the street's things. The leaves take the greens of the town's trees, tone for tone (`as_trees()`); petals and stone keep
  their own colours. `rock_4`, a flat ledge, is new.
- A bush is painted as six to eight lobes, each light on its upper left and dark underneath. Single leaves are lost at 25 px; lobes are not.
- `make_season_trees.py --autumn` makes their autumn and winter pictures. The roses have fallen by autumn and the berries by winter, when a bush is a fan
  of bare stems (`stems()`).
- In winter snow lies on the rocks and on the log piles (`snowed()`). The log with the axe in it has no winter picture: the snow would sit on the axe.

## Mills, barn, landing stage, boats and ship

- `tools/dev/make_painted_buildings.py` lays the paint back on the old picture pixel for pixel. The sheets were painted over a plan of the building
  (`plan_*.png`), so the outline, the corners, the lit windows and the size are the old ones, and shadows, face maps, collapse and the ground plan hold.
- The sails and the wheel still turn as `ref_convert/mills.py` draws them, in the colours of old wood and worn cloth. The ship's ropes and pennant and
  the line on the water are the drawn ones too.
- The boats that are rowed on the river keep their shape (`make_river_boats.py`). Their wood is a fifth greyer, to match the redrawn boats at the bank.

## Towers

- `tools/dev/furnish_towers.py` paints a trapdoor, racks, arrows, stones or a table on the roof of each of the nine tower pictures, lays a few blocks of
  the wall new and fades the banners differently. The plain pictures are kept in `concepts/street/towers/`.
- The things are part of the picture: nothing more is drawn, and a tower that is cut or falls takes them along.
- The same tool writes the towers' face maps: in winter the snow lies on the roof and on top of the things. The fire and its stand stay clear of it.

## Face maps

- The street lamps have a new size, so `tools/dev/face_maps.py street_lamp_wood street_lamp_iron` made their maps again (`test_real_light` compares the sizes).
- The barn and the two mills keep the old maps: their outline and corners are the old ones, and the tool does not find a roof in the new colours. A run
  of the tool without names leaves them alone (`KEPT`).

## Tuning

`art_tuning.json` corrected the old drawings' size and tint. The entries of the redrawn kinds are gone: the new pictures have the right size and tone.
