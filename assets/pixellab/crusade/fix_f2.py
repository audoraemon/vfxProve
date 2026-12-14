"""F2 archer: red/blue fletching and red tuft -> browns, hood lightened one step. Originals in _orig_f2/."""
import colorsys, glob, os, shutil
from PIL import Image
C = "assets/pixellab/crusade/"
if not os.path.isdir(C + "_orig_f2"): shutil.copytree(C + "f2_archer", C + "_orig_f2")
for p in glob.glob(C + "f2_archer/**/*.png", recursive=True):
    im = Image.open(p).convert("RGBA"); px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if not a: continue
            h, s, v = colorsys.rgb_to_hsv(r/255, g/255, b/255); hd = h*360
            if ((hd >= 345 or hd <= 12) and s > 0.45) or (190 <= hd <= 260 and s > 0.3):
                k = 0.62 if v > 0.6 else 0.45
                px[x, y] = (int(150*k/0.62), int(105*k/0.62), int(65*k/0.62), a)
            elif 0.12 < v < 0.38 and hd < 58 and s < 0.7 and not (g > r + 20):
                nv = min(0.52, v * 1.5); rr, gg, bb = colorsys.hsv_to_rgb(h, s, nv)
                px[x, y] = (int(rr*255), int(gg*255), int(bb*255), a)
    im.save(p)
