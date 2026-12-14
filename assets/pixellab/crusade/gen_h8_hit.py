"""Round 4: H8 ram "hit". Both PixelLab rerolls of the hit made the log's outer end fade into a floating dark smudge (or turned the log into a ball),
so the hit is built from the ram's own rotation image: frame 0 is the reference (unshifted), then a recoil along the road (up and to the right,
the ram faces south-west), a hard slam forward and a settle. Every pixel stays at full alpha; nothing is redrawn. Originals in the round4 archive."""
from PIL import Image
D = "assets/pixellab/crusade/h8_battering_ram/"
base = Image.open(D + "rot_south-west.png").convert("RGBA")
OFFS = [(0, 0), (1, 0), (2, -1), (3, -1), (1, 0), (-2, 1), (-3, 1), (-1, 0), (0, 0)]
for i, (dx, dy) in enumerate(OFFS):
    f = Image.new("RGBA", base.size, (0, 0, 0, 0))
    f.paste(base, (dx, dy))
    f.save(D + "hit/south-west_%02d.png" % i)
