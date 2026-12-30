# The War Field as real land, part 3: the village, the town and its wall

> **For agentic workers:** one builder does all tasks in order in this session, one helper paints the wall; a fresh reviewer reads the finished part.

**Goal:** the war is fought before a real town: behind the wall lie its streets, houses and cathedral under chimney smoke, the wall itself is stone with
a walk wide enough for the men on it, and by Halcyon's camp lies a farm village whose people have fled.

**Architecture:** the town is painted into the ground's texture once (`WarTown`, through `WarFieldFloor`'s pieces and zone map), so it costs a battle
nothing. The wall stays a node of its own (`WarCurtain`, pictures from the stone model maker). The village's six houses on the map are sorted among the
men; the rest of it, and the watermill, stand past the south edge in front of everyone (`WarVillage`).

**Spec:** `docs/superpowers/specs/2026-12-29-kak-war-terrain-design.md`, layers 3 (the mill), 7 and 8.

## Constraints

- `WarField`, `WarWallWalk` and every rule stay: archers' slots, stairs and the siege tower's dock are where they were; the pictures come to them.
- New solids: only the village's houses, chapel and well, inside `Rect2(-33, 19, 15, 4)`, where nobody trod in 102 battles. Both looks have them.
- The camera looks from the town's side: no picture of the town may cover the wall's walk, the gate, its name plate or the reserve's square.
- `--terrain=old` still draws the old field. No PixelLab. No mirrored light (the mill is turned about and lit anew).

## Tasks

1. **Pictures.** `make_warfield_atlas.py` adds the towns' houses as they are today (`home_`), the village's with dark windows (`empty_`), the mill for a west
   bank, gardens and stores (`yard_`), the wall (`curtain_`). `tools/dev/landmarks/war_wall.py` models the wall: runs that repeat every three units, two stairs,
   gate (whole, scarred, ruined), tower, and a run along x for the north side.
2. **`WarTown`**: streets, square, yards and churchyard as ground; houses, stores and trees as pieces; the wall's shade; chimney smoke in one node.
3. **`WarVillage`**: houses with solids, the houses past the edge, yards, gardens, fences, the lane from the camp road and the street to the mill.
4. **`WarCurtain`**: the wall, its towers, the gate by its blows, the name plate, torches, the north wall.
5. **Tests** (`tests/test_war_land.gd`): the town covers nothing of the wall, walk, gate or square; the village's solids lie on untrodden ground; no
   window lit; the wall's walk is where the archers are drawn; pictures and numbers of the old look unchanged.
6. **Proof:** field tests, photographs by day and night, hidden men, contrast, build time, speed old against new, GitHub, a fresh review. Then the user's yes.
