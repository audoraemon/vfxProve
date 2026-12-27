# Ground and shadows

The towns' ground is painted richer, and the shadows lie softer on it. On in every town, day and night; `--ground=off` shows the plain ground and the old shadows. The battlefield and the Cube paint their own ground and are unchanged.

## What the player sees

- Stones laid one by one: cobbles in rows with jittered joints, slabs of three sizes on the squares, the gate squares' stone circles in rings. Moss grows in the joints where few people walk, dust fills them where many do. Stones are missing along the edges, and some slabs are cracked.
- Roads with two wheel tracks, grass between them, ragged sides and pebbles. Trails have one trodden line. A trail that stops within 1.8 ground units of another way runs on into it. A foot path leads from every house to the street.
- Grass in blades and tufts, taller in patches and along every edge, with drifts of flowers. The wood's floor fades into the meadow over about a unit and a half.
- A building's shadow is dark and crisp at its foot, softer and paler at its far end. Trees cast their crowns in leafy patches that start at the trunk. The shadow's colour is less violet.

## How it works

`TownFloor` still paints the whole ground once into one texture when the town is built, so a finished ground costs nothing while playing. `GroundSkin.build()` (`src/game/town/ground_skin.gd`) replaces the drawing calls with three passes on the graphics card:

1. **The map** (`MapPaint`, `WallPaint`): one flat colour for each kind of ground, and how near a building stands.
2. **The fields** (`ground_fields.gdshader`): how grassy each spot is and which soil lies under it. The roads come in as a small texture of straight pieces (`way_list()`).
3. **The skin** (`ground_skin.gdshader`): the ground itself, made of small marks on jittered grids in a few flat colours. No grain is sprinkled over it.

The outcrops, the river with its banks, the cliff and the baked decor are painted over it as before (`TownFloor.paint_kept()`).

A frame paints at most 5 million pixels (`STRIP_PIXELS`), so a slow graphics card is not held up by a whole city at once. Until the last strip is done, about eight frames, the texture is plain grass. The two helper textures are freed afterwards.

The shadow masks (`TownShadows.bake_mask()`) keep, in their lightness, how high above the ground the shadow comes from. `town_silhouette.gdshader` softens the rim by it in flat steps. `town_tree_shade.gdshader` draws the trees' shadows, one quad each.

## Measured (RTX 4050 laptop, 1920x1080)

| | Plain | Rich |
|---|---|---|
| The Capital's first frame | 2.4 s | 0.9 s |
| One strip on the graphics card | | 3 to 6 ms |
| Frame rate by day: gate, market, far view | 152, 130, 84 | 156, 139, 87 |
| Texture memory, the Capital | 617 MB | 616 MB |

The frame rates are two runs each, taken by turns, on a laptop with other programs open: read them as "no difference".

## Rules for later changes

- No dithered or black bands round a building's foot, and no blobs under trees: both were tried and taken out.
- A new kind of ground needs an `Id` in `GroundSkin`, the same number in `ground_noise.gdshaderinc`, and a place in `paint_map()`.
- The cart tracks stay last in `way_list()`: the shaders count on it.

Tests: `tests/test_ground_skin.gd`, `tests/test_town_shadows.gd`. Pictures: `tools/dev/real_light/shots.gd`.
