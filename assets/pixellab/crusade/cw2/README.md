# Crusade War 2 art (PixelLab, art lane, 2026-12-16)

Frame names are `<direction>_NN.png`; cells are the file size. Clips drawn on the diagonals named; mirror in code for the other facings.
All PixelLab pro-flash objects (low top-down, black outline, light from the upper left). No key green anywhere (scanned).
PixelLab object ids are in `ids.json`. Rejects are archived in `C:\BURIN_NITRO\Godot\art_archive\crusade_cw2\`.

| Path | Frame size | Frames | fps (suggested) | Notes |
|---|---|---|---|---|
| `siege_tower/docked_south-west.png` | 64x64 | 1 | - | Bridge down: the docked pose and the static pose. |
| `siege_tower/roll/south-west_NN` | 64x64 | 9 | 8 | Loop. Mirror for south-east (as the ram). |
| `siege_tower/wrecked/south-west_NN` | 64x64 | 9 | 8 | One-shot, ends on embers; hold frame 08. |
| `catapult/loaded_south-west.png` | 48x48 | 1 | - | Idle, stone in the cup. |
| `catapult/throw/south-west_NN` | 48x48 | 9 | 10 | One-shot; stone leaves the cup at 04-05 (code draws the flight), frame 08 = arm spent; return to loaded. |
| `catapult/wrecked/south-west_NN` | 48x48 | 9 | 8 | One-shot; hold frame 08. |
| `halcyon_rider/{idle,gallop,charge,death}/{south-east,north-east}_NN` | 40x40 (pad into the 48 cell, bottom-centre as the knight) | 9 each | idle 6, gallop 12, charge 12, death 8 | idle/gallop/charge loop, death one-shot. `rot_*.png` = still. |
| `halcyon_rider_captain/...` | 40x40 | 9 each | as rider | Tall swallowtail pennant, crested helm. South-east shows the pennant end-on. |
| `field/stakes_a.png`, `stakes_b.png` | 32x24 | 1 each | - | Two variants. |
| `field/oil_pot_unlit.png` | 16x16 | 1 | - | |
| `field/oil_pot_lit.png` | 16x20 | 1 | - | Bottom-aligned with the unlit pot; the top 4 rows hold the wick flame (code fire adds the burn). |
| `field/barricade_whole.png`, `barricade_broken.png` | 48x32 | 1 each | - | |
| `banners/banner_{whole,torn,scorched}.png` | 16x32 | 1 each | - | Town scale, hang on walls. |
| `relics/relic_{aurelian,benedict,cassian,eudora,florian,gratia}.png` | 32x32 | 1 each | - | Sun-helm, hammer, gilded lance head, white-road shield, noon gauntlet, mercy veil. |
