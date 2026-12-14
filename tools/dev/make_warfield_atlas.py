"""Packs the War Field's sprites into ONE atlas (assets/pixellab/warfield/atlas.png + atlas.json), so the whole field's props draw from one texture.
Sources: the town's own decor sets (trees, bushes, rocks, fence, reeds: assets/pixellab/decor, anchors from its manifest), the Citadel's wall,
tower and gate stills (assets/pixellab/buildings, anchors from SpriteArt's manifest) and the war props made for the field (assets/pixellab/warfield/<name>/intact.png).
usage: python tools/dev/make_warfield_atlas.py      (from the project root)"""
import json
import os
from PIL import Image

DECOR = ['forest_oak_1', 'forest_oak_2', 'forest_oak_3', 'forest_pine_1', 'forest_pine_2', 'bush_1', 'bush_2', 'bush_3',
         'rock_1', 'rock_2', 'rock_3', 'fence_x', 'reeds_1', 'reeds_2']
WAR = ['halcyon_pavilion_a', 'halcyon_pavilion_b', 'halcyon_pavilion_large', 'halcyon_standard', 'halcyon_rack', 'militia_tent_a',
       'militia_tent_b', 'camp_fire']
BUILD = [('citadel_wall', 'intact'), ('citadel_tower', 'intact'), ('citadel_gate', 'intact'), ('citadel_gate', 'damaged'),
         ('citadel_gate', 'ruins')]
FOOT = 3

entries = []  # (name, image, anchor)
dm = json.load(open('assets/pixellab/decor/manifest.json', encoding='utf-8'))
for n in DECOR:
    im = Image.open('assets/pixellab/decor/%s/intact.png' % n).convert('RGBA')
    entries.append((n, im, dm[n]['anchor']))
for n in WAR:
    im = Image.open('assets/pixellab/warfield/%s/intact.png' % n).convert('RGBA')
    entries.append((n, im, [round(im.width / 2), im.height - FOOT]))
bm = json.load(open('assets/pixellab/buildings/manifest.json', encoding='utf-8'))
for n, still in BUILD:
    im = Image.open('assets/pixellab/buildings/%s/%s.png' % (n, still)).convert('RGBA')
    entries.append((n if still == 'intact' else '%s_%s' % (n, still), im, bm[n]['anchor']))

W = 512
x = y = row_h = 0
placed = []
for name, im, anchor in sorted(entries, key=lambda e: -e[1].height):
    if x + im.width > W:
        x, y, row_h = 0, y + row_h + 1, 0
    placed.append((name, im, anchor, x, y))
    x += im.width + 1
    row_h = max(row_h, im.height)
H = y + row_h
atlas = Image.new('RGBA', (W, H), (0, 0, 0, 0))
out = {}
for name, im, anchor, px, py in placed:
    atlas.paste(im, (px, py))
    out[name] = {'rect': [px, py, im.width, im.height], 'anchor': [anchor[0], anchor[1]]}
atlas.save('assets/pixellab/warfield/atlas.png')
json.dump(out, open('assets/pixellab/warfield/atlas.json', 'w', encoding='utf-8'), indent=1)
print('atlas', atlas.size, len(out), 'sprites')
