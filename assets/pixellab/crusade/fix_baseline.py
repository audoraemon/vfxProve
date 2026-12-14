"""Shift frames vertically so the lowest opaque row matches frame 0 of the clip (fixes the 2 px baseline wobble)."""
import glob
from PIL import Image
C = "assets/pixellab/crusade/"
for clip, d in [("h3_crossbowman/shoot", "north-east"), ("h5_flagellant/running-4-frames", "south-east"), ("h6_warpriest/walking-4-frames", "south-east")]:
    fs = sorted(glob.glob(C + clip + "/" + d + "_*.png")); ref = None
    for f in fs:
        im = Image.open(f).convert("RGBA"); b = im.split()[3].getbbox()[3]
        if ref is None: ref = b; continue
        dy = ref - b
        if dy:
            out = Image.new("RGBA", im.size); out.paste(im, (0, dy)); out.save(f); print(f, "shift", dy)
