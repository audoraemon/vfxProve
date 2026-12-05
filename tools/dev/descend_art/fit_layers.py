"""Fit the Codex-painted descend transition layers to the game's pixel grid.

usage: python tools/dev/descend_art/fit_layers.py <painted dir> <out dir> [--preview <png>]

Each layer is box-downscaled onto the art grid, quantized to at most COLOURS colours, and (for keyed layers) its flat
magenta background (#FF00FF) is cut to alpha with a hard edge. Layers are drawn a little larger than the 640x360 screen
(LAYER_SIZE) so their slow drift never shows an edge. The god silhouette is cropped to its figure and scaled to GOD_H px.
"""
import sys
from pathlib import Path

from PIL import Image

LAYER_SIZE = (704, 396)  # 1.1 x the 640x360 art screen: room to drift
GOD_H = 120
COLOURS = 48
# name -> keyed (magenta background cut to alpha)
LAYERS = {
    "night_sky": False, "night_far": True, "night_near": True,
    "day_sky": False, "day_far": True, "day_near": True,
}


def is_key(r: int, g: int, b: int) -> bool:
    """Magenta and its painted fringe: red and blue high, green well below both."""
    return r > 150 and b > 150 and g < min(r, b) - 70


def key_mask(img: Image.Image) -> Image.Image:
    rgb = img.convert("RGB")
    mask = Image.new("L", rgb.size, 255)
    px, mp = rgb.load(), mask.load()
    for y in range(rgb.height):
        for x in range(rgb.width):
            if is_key(*px[x, y]):
                mp[x, y] = 0
    return mask


def quantize(img: Image.Image, keyed: bool) -> Image.Image:
    rgb = img.convert("RGB")
    q = rgb.quantize(colors=COLOURS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out = q.convert("RGBA")
    if keyed:
        out.putalpha(img.getchannel("A"))
    return out


def fit_layer(src: Path, keyed: bool) -> Image.Image:
    img = Image.open(src).convert("RGBA")
    if keyed:
        img.putalpha(key_mask(img))
    # Box-downscale colour, but take alpha by majority (nearest after a box blur would leave half-alpha fringes).
    small = img.resize(LAYER_SIZE, Image.Resampling.BOX)
    if keyed:
        a = small.getchannel("A").point(lambda v: 255 if v >= 160 else 0)
        small.putalpha(a)
        # Kill any magenta that survived the downscale at the cut edge.
        px = small.load()
        for y in range(small.height):
            for x in range(small.width):
                r, g, b, al = px[x, y]
                if al and is_key(r, g, b):
                    px[x, y] = (r, g, b, 0)
    return quantize(small, keyed)


def fit_god(src: Path) -> Image.Image:
    img = Image.open(src).convert("RGBA")
    img.putalpha(key_mask(img))
    box = img.getchannel("A").getbbox()
    if box:
        img = img.crop(box)
    w = max(1, round(img.width * GOD_H / img.height))
    small = img.resize((w, GOD_H), Image.Resampling.BOX)
    small.putalpha(small.getchannel("A").point(lambda v: 255 if v >= 160 else 0))
    return quantize(small, True)


def main() -> None:
    args = sys.argv[1:]
    if len(args) < 2:
        print(__doc__)
        sys.exit(1)
    src_dir, out_dir = Path(args[0]), Path(args[1])
    preview = Path(args[args.index("--preview") + 1]) if "--preview" in args else None
    out_dir.mkdir(parents=True, exist_ok=True)
    made: dict[str, Image.Image] = {}
    for name, keyed in LAYERS.items():
        src = src_dir / f"{name}.png"
        if not src.exists():
            print(f"missing {src}")
            continue
        made[name] = fit_layer(src, keyed)
        made[name].save(out_dir / f"{name}.png")
        print(f"{name}: {made[name].size} colours<={COLOURS} keyed={keyed}")
    god = src_dir / "god_rising.png"
    if god.exists():
        made["god_rising"] = fit_god(god)
        made["god_rising"].save(out_dir / "god_rising.png")
        print(f"god_rising: {made['god_rising'].size}")
    if preview:
        # Night and day stacks at 2x, side by side, the god over the night one.
        sheet = Image.new("RGBA", (LAYER_SIZE[0] * 2, LAYER_SIZE[1]), (0, 0, 0, 255))
        for i, look in enumerate(["night", "day"]):
            stack = Image.new("RGBA", LAYER_SIZE, (0, 0, 0, 255))
            for part in ["sky", "far", "near"]:
                layer = made.get(f"{look}_{part}")
                if layer:
                    stack.alpha_composite(layer)
            if look == "night" and "god_rising" in made:
                g = made["god_rising"]
                stack.alpha_composite(g, ((LAYER_SIZE[0] - g.width) // 2, LAYER_SIZE[1] - g.height - 20))
            sheet.paste(stack, (LAYER_SIZE[0] * i, 0))
        sheet.resize((sheet.width * 2, sheet.height * 2), Image.Resampling.NEAREST).save(preview)
        print(f"preview {preview}")


if __name__ == "__main__":
    main()
