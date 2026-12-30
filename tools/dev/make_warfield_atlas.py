"""Packs the War Field's sprites into ONE atlas (assets/pixellab/warfield/atlas.png + atlas.json), so the whole field's props draw from one texture.
Sources: the town's own decor sets (trees, bushes, rocks, fence, reeds: assets/pixellab/decor, anchors from its manifest), the Citadel's wall,
tower and gate stills (assets/pixellab/buildings, anchors from SpriteArt's manifest) and the war props made for the field (assets/pixellab/warfield/<name>/intact.png).
usage: python tools/dev/make_warfield_atlas.py [--all]      (from the project root)
Without --all only the sprites the atlas does not hold yet are added, under the ones it has: those stay as they are to the pixel, though their
sources may have been redrawn since. --all packs everything anew from the sources as they are today: the field's trees, walls and reeds change with them."""
import json
import os
import sys
from PIL import Image, ImageOps

DECOR = ['forest_oak_1', 'forest_oak_2', 'forest_oak_3', 'forest_pine_1', 'forest_pine_2', 'bush_1', 'bush_2', 'bush_3',
         'rock_1', 'rock_2', 'rock_3', 'fence_x', 'reeds_1', 'reeds_2', 'flowers_1', 'flowers_2', 'flowers_3', 'flowerbed_1',
         'flowerbed_2', 'signpost', 'logs_1', 'shrub_1', 'shrub_2', 'cart_1']
WAR = ['halcyon_pavilion_a', 'halcyon_pavilion_b', 'halcyon_pavilion_large', 'halcyon_standard', 'halcyon_rack', 'militia_tent_a',
       'militia_tent_b', 'camp_fire', 'militia_barricade', 'haystack']
# Battle scars (polish lane B): flat decals drawn half size (nearest) and anchored at their middle.
DECALS = ['dropped_banner_halcyon', 'dropped_banner_ours', 'debris_halcyon', 'debris_ours']
BUILD = [('citadel_wall', 'intact'), ('citadel_tower', 'intact'), ('citadel_gate', 'intact'), ('citadel_gate', 'damaged'),
         ('citadel_gate', 'ruins'), ('gpt_farmhouse', 'intact'), ('gpt_farmhouse', 'damaged'), ('gpt_farmhouse', 'ruins'),
         ('barn', 'intact'), ('barn', 'damaged'), ('barn', 'ruins'), ('windmill', 'intact'), ('windmill', 'damaged'),
         ('gpt_granary', 'intact'), ('gpt_granary', 'damaged'), ('torch_post', 'intact'), ('gpt_wagon', 'intact'), ('gpt_waysidecross', 'intact'),
         ('gpt_watchtower', 'ruins'), ('gpt_milestone', 'intact')]
FOOT = 3
# Crusade War 3 dressing (assets/pixellab/warfield/cw3/<name>.png, trimmed, foot = bottom middle): every name of WarFieldDressing.STAND_IN, plus the extras. A name with no file
# yet is skipped (the field then draws its stand-in, CW3-14); the finished art is packed the day its files are copied in.
CW3 = ['tuft_1', 'tuft_2', 'tuft_3', 'tuft_4', 'stones_1', 'stones_2', 'stones_3', 'shield_halcyon_1', 'shield_halcyon_2', 'shield_ours_1', 'shield_ours_2',
       'spears_1', 'spears_2', 'spears_3', 'helm_1', 'helm_2', 'bones_1', 'bones_2', 'puddle_1', 'puddle_2', 'mud_1', 'ash_pile', 'stump_1', 'stump_2',
       'rock_small_1', 'rock_small_2', 'reeds_bank_1', 'reeds_bank_2', 'reeds_bank_3', 'grave_mound_1', 'grave_mound_2', 'fence_down_1', 'fence_down_2',
       'standard_pole_down', 'logs_pile', 'cart_broken', 'cart_overturned', 'fence_broken_1', 'fence_broken_2', 'fence_broken_3', 'boulder_1', 'boulder_2',
       'boulder_3', 'bush_big_1', 'bush_big_2', 'bush_big_3', 'tent_ruined_ours', 'tent_torn_halcyon', 'haystack_2', 'haystack_3', 'tree_lone_oak', 'tree_dead',
       'tree_birch', 'tree_lone_pine', 'graves_1', 'graves_2', 'graves_3', 'siege_debris_1', 'siege_debris_2', 'siege_debris_3', 'siege_debris_4',
       'stump_burnt_1', 'stump_burnt_2']
# Crusade War 2 works (assets/pixellab/crusade/cw2/field/<name>.png): anchored at the bottom middle (the lit pot is 4 px taller, bottom-aligned with the unlit).
CW2_FIELD = ['stakes_a', 'stakes_b', 'oil_pot_unlit', 'oil_pot_lit', 'barricade_whole', 'barricade_broken']

entries = []  # (name, image, anchor)
dm = json.load(open('assets/pixellab/decor/manifest.json', encoding='utf-8'))
for n in DECOR:
    im = Image.open('assets/pixellab/decor/%s/intact.png' % n).convert('RGBA')
    entries.append((n, im, dm[n]['anchor']))
# The new river's reeds: the towns' as they are redrawn (reeds_1 and reeds_2 stay the old field's).
for n in ('reeds_1', 'reeds_2'):
    im = Image.open('assets/pixellab/decor/%s/intact.png' % n).convert('RGBA')
    entries.append(('river_' + n, im, dm[n]['anchor']))
for n in WAR:
    im = Image.open('assets/pixellab/warfield/%s/intact.png' % n).convert('RGBA')
    entries.append((n, im, [round(im.width / 2), im.height - FOOT]))
for n in CW2_FIELD:
    im = Image.open('assets/pixellab/crusade/cw2/field/%s.png' % n).convert('RGBA')
    entries.append((n, im, [im.width // 2, im.height - 1]))
for n in CW3:
    f = 'assets/pixellab/warfield/cw3/%s.png' % n
    if os.path.exists(f):
        im = Image.open(f).convert('RGBA')
        entries.append((n, im, [im.width // 2, im.height - 1]))
for n in DECALS:
    im = Image.open('assets/pixellab/warfield/%s/intact.png' % n).convert('RGBA')
    im = im.resize((im.width // 2, im.height // 2), Image.BOX)
    # box-filtered halves leave soft alpha: snap it so the sprite stays hard-edged pixel art
    px = im.load()
    for yy in range(im.height):
        for xx in range(im.width):
            r, g, b, a = px[xx, yy]
            px[xx, yy] = (r, g, b, 255 if a >= 128 else 0)
    entries.append((n, im, [im.width // 2, im.height // 2]))
# The field's stone wall, sheared to run along the iso axes (a front-facing wall: every column drops half a pixel per pixel across).
sw = Image.open('assets/pixellab/warfield/stone_wall/intact.png').convert('RGBA')
sw = sw.crop((0, 0, 56, sw.height))
for name, flip in (('stone_wall_x', False), ('stone_wall_y', True)):
    out_im = Image.new('RGBA', (sw.width, sw.height + sw.width // 2), (0, 0, 0, 0))
    for xx in range(sw.width):
        off = (sw.width - 1 - xx) // 2 if flip else xx // 2
        out_im.paste(sw.crop((xx, 0, xx + 1, sw.height)), (xx, off))
    anchor = [sw.width - 1, sw.height - 3] if flip else [0, sw.height - 3]
    entries.append((name, out_im, anchor))
# Our barricade, sheared the same way so it runs along the line (ground y, down-left on screen).
bc = Image.open('assets/pixellab/warfield/militia_barricade/intact.png').convert('RGBA')
out_im = Image.new('RGBA', (bc.width, bc.height + bc.width // 2), (0, 0, 0, 0))
for xx in range(bc.width):
    out_im.paste(bc.crop((xx, 0, xx + 1, bc.height)), (xx, (bc.width - 1 - xx) // 2))
entries.append(('militia_barricade_y', out_im, [bc.width - 1, bc.height - 3]))
bm = json.load(open('assets/pixellab/buildings/manifest.json', encoding='utf-8'))
for n, still in BUILD:
    im = Image.open('assets/pixellab/buildings/%s/%s.png' % (n, still)).convert('RGBA')
    entries.append((n if still == 'intact' else '%s_%s' % (n, still), im, bm[n]['anchor']))

# The stone bridge (tools/dev/landmarks/war_bridge.py): its deck and its near parapet, whole and broken.
for n, d in json.load(open('assets/pixellab/warfield/bridge/bridge.json', encoding='utf-8')).items():
    im = Image.open('assets/pixellab/warfield/bridge/%s.png' % n).convert('RGBA')
    entries.append(('bridge_' + n, im, d['anchor']))

# The field's own trees and stones (tools/dev/small_decor/make_war_trees.py, make_war_stones.py), and the towns' undergrowth as it is redrawn.
for n, d in json.load(open('assets/pixellab/warfield/trees/trees.json', encoding='utf-8')).items():
    entries.append(('wild_' + n, Image.open('assets/pixellab/warfield/trees/%s.png' % n).convert('RGBA'), d['anchor']))
for n, d in json.load(open('assets/pixellab/warfield/stones/stones.json', encoding='utf-8')).items():
    entries.append(('wild_' + n, Image.open('assets/pixellab/warfield/stones/%s.png' % n).convert('RGBA'), d['anchor']))
for n in ['bush_%d' % i for i in range(1, 6)] + ['shrub_1', 'shrub_2', 'shrub_3', 'scarecrow', 'logs_1', 'fence_x', 'fence_y']:
    im = Image.open('assets/pixellab/decor/%s/intact.png' % n).convert('RGBA')
    entries.append(('wild_' + n, im.crop((0, 0, dm[n]['size'][0], im.height)), dm[n]['anchor']))  # the first picture of a set that sways

# The besieged town behind the wall (WarTown) and the empty village (WarVillage): the towns' own houses as they are today, the village's with dark windows.
TOWN = ['townhouse_a', 'townhouse_b', 'gpt_patrician', 'gpt_patrician_3', 'gpt_patrician_4', 'gpt_rowhouses', 'gpt_rowhouses_2',
        'gpt_rowhouses_3', 'gpt_shophouse', 'gpt_shophouse_2', 'gpt_shophouse_3', 'gpt_tenement', 'cottage_red', 'cottage_blue', 'gpt_bakery', 'gpt_butcher',
        'gpt_potter', 'gpt_shacks', 'cathedral', 'gpt_well_shrine']
VILLAGE = ['gpt_farmhouse', 'cottage_red', 'cottage_blue', 'gpt_chapel', 'gpt_hut', 'gpt_granary', 'barn', 'well', 'gpt_beehives', 'gpt_orchard']
YARDS = ['barrel_1', 'barrel_3', 'crates_1', 'crates_2', 'crates_4', 'garden_1', 'garden_2', 'garden_3', 'garden_4']


def building(n):
    d = bm[n]
    return Image.open('assets/pixellab/buildings/%s/intact.png' % n).convert('RGBA').crop((0, 0, d['size'][0], d['size'][1]))


# Windows no mask names: boxes (px) in the picture.
PANES = {'gpt_hut': [(16, 34, 25, 44), (32, 42, 41, 49)], 'barn': [(58, 71, 67, 84)], 'gpt_chapel': [(0, 44, 124, 123), (78, 30, 92, 46)],
         'gpt_farmhouse': [(17, 41, 27, 53), (42, 53, 53, 65), (56, 60, 66, 72)]}


def put_out(im, n):
    """The windows of building `n` without a light in them: every warm pixel at a lit pane (its glow mask marks some of them) becomes dark glass."""
    near = {(xx, yy) for x0, y0, x1, y1 in PANES.get(n, []) for yy in range(y0, y1) for xx in range(x0, x1)}
    for f in ('glow_mask', 'glow_mask_look'):
        path = 'assets/pixellab/buildings/%s/%s.png' % (n, f)
        if os.path.exists(path):
            m = Image.open(path).convert('RGBA')
            lit = m.load()
            for yy in range(m.height):
                for xx in range(m.width):
                    if lit[xx, yy][3] > 127:
                        near |= {(xx + i, yy + j) for i in range(-3, 4) for j in range(-4, 5)}
    px = im.load()
    for xx, yy in near:
        if 0 <= xx < im.width and 0 <= yy < im.height:
            r, g, b, al = px[xx, yy]
            if al > 127 and r > 140 and r - b > 75 and g > 75:
                px[xx, yy] = (58, 62, 78, 255) if r > 225 else (44, 46, 60, 255)
    return im


def river_mill():
    """The watermill for the river's west bank: turned about so that its wheel stands in the river, its walls and roof lit anew from the upper left,
    its own strip of water taken out (the wheel dips into the living river)."""
    im = ImageOps.mirror(put_out(building('watermill'), 'watermill'))
    px = im.load()
    for yy in range(im.height):
        for xx in range(im.width):
            r, g, b, a = px[xx, yy]
            if a < 128:
                continue
            stone = xx > 70 and abs(r - g) < 14 and abs(g - b) < 22 and r < 175 and yy > 60  # the strip's kerb
            if b > r + 20 or (stone and xx > 84 and yy > 62):
                px[xx, yy] = (0, 0, 0, 0)
            elif r > 90 and r > 1.9 * g:  # tiles: the great slope now looks away from the sun
                px[xx, yy] = (int(r * 0.76), int(g * 0.76), int(b * 0.86), a)
            elif r > 130 and abs(r - g) < 30 and xx <= 68:  # the gable, now to the sun
                px[xx, yy] = (min(int(r * 1.32), 236), min(int(g * 1.30), 220), min(int(b * 1.22), 180), a)
            elif r > 170 and abs(r - g) < 40 and xx > 68:  # the long wall, now in shade
                px[xx, yy] = (int(r * 0.74), int(g * 0.74), int(b * 0.80), a)
            elif xx > 84:
                px[xx, yy] = (int(r * 0.86), int(g * 0.86), int(b * 0.92), a)
    return im


points = {}  # name -> named points in its picture (px): where a town house's smoke leaves it, the wall's flames and name plate
for n in TOWN:
    entries.append(('home_' + n, building(n), bm[n]['anchor']))
    if 'chimney' in bm[n]:
        points['home_' + n] = {'chimney': bm[n]['chimney']}
for n in VILLAGE:
    entries.append(('empty_' + n, put_out(building(n), n), bm[n]['anchor']))
entries.append(('empty_watermill', river_mill(), [bm['watermill']['size'][0] - 1 - bm['watermill']['anchor'][0], bm['watermill']['anchor'][1]]))
for n in YARDS:
    im = Image.open('assets/pixellab/decor/%s/intact.png' % n).convert('RGBA')
    entries.append(('yard_' + n, im.crop((0, 0, dm[n]['size'][0], im.height)), dm[n]['anchor']))
if os.path.exists('assets/pixellab/warfield/wall/wall.json'):
    for n, d in json.load(open('assets/pixellab/warfield/wall/wall.json', encoding='utf-8')).items():
        entries.append(('curtain_' + n, Image.open('assets/pixellab/warfield/wall/%s.png' % n).convert('RGBA'), d['anchor']))
        points['curtain_' + n] = {k: v for k, v in d.items() if k in ('flame', 'flame_s', 'flame_n', 'plate')}

# The river is drawn wherever the ground holds one of these two colours (war_land.gdshader): no picture may hold them.
KEYS = [(38, 66, 74), (34, 39, 41)]
for name, im, anchor in entries:
    if not name.startswith(('home_', 'empty_', 'yard_', 'curtain_')):
        continue
    px = im.load()
    for yy in range(im.height):
        for xx in range(im.width):
            r, g, b, a = px[xx, yy]
            if any(abs(r - k[0]) <= 2 and abs(g - k[1]) <= 2 and abs(b - k[2]) <= 2 for k in KEYS):
                px[xx, yy] = (r + 5, g, b, a)

W = 512
x = y = row_h = 0
placed = []
kept = None
if '--all' not in sys.argv and os.path.exists('assets/pixellab/warfield/atlas.json'):
    kept = json.load(open('assets/pixellab/warfield/atlas.json', encoding='utf-8'))
    kept_im = Image.open('assets/pixellab/warfield/atlas.png').convert('RGBA')
    entries = [e for e in entries if e[0] not in kept]
    y = kept_im.height + 1
for name, im, anchor in sorted(entries, key=lambda e: -e[1].height):
    if x + im.width > W:
        x, y, row_h = 0, y + row_h + 1, 0
    placed.append((name, im, anchor, x, y))
    x += im.width + 1
    row_h = max(row_h, im.height)
H = y + row_h
atlas = Image.new('RGBA', (W, H), (0, 0, 0, 0))
out = {}
if kept is not None:
    atlas.paste(kept_im, (0, 0))
    out.update(kept)
for name, im, anchor, px, py in placed:
    atlas.paste(im, (px, py))
    out[name] = {'rect': [px, py, im.width, im.height], 'anchor': [anchor[0], anchor[1]]}
    out[name].update(points.get(name, {}))
atlas.save('assets/pixellab/warfield/atlas.png')
json.dump(out, open('assets/pixellab/warfield/atlas.json', 'w', encoding='utf-8', newline='\n'), indent=1)
print('atlas', atlas.size, len(out), 'sprites')
