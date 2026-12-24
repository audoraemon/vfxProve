"""usage: python tools/dev/card_art/contact_sheet.py <fitted dir> <png>

One sheet: every scene at game size (116x197 u at 3 px/u = 348x591) and at 2x; every metal's frame, banner, medallion and plate;
symbols, seal, gem and back.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from fit_cards import METALS, METAL_PIECES, SCENES, SYMBOLS, TWINS  # noqa: E402

GAME = (348, 591)
BG = (40, 36, 44)


def tile(path: Path, size=None):
    if not path.exists():
        return None
    im = Image.open(path).convert("RGBA")
    return im.resize(size, Image.Resampling.LANCZOS) if size else im


def main():
    out, dest = Path(sys.argv[1]), Path(sys.argv[2])
    kit = out / "kit"
    W = 2800
    rows = []  # (label, [images])

    def grid(label, imgs, w, pad=12):
        imgs = [i for i in imgs if i is not None]
        per = max(1, (W - pad) // (w + pad))
        for k in range(0, len(imgs), per):
            rows.append((label if k == 0 else "", imgs[k:k + per]))

    grid("scenes, game size (3 px/u)", [tile(out / f"{n}.webp", GAME) for n in SCENES + TWINS], GAME[0])
    grid("scenes, 2x", [tile(out / f"{n}.webp", (GAME[0] * 2, GAME[1] * 2)) for n in SCENES], GAME[0] * 2)
    for p in METAL_PIECES:
        ims = [tile(kit / f"{p}_{m}.png") for m in METALS]
        if p == "frame":
            ims = [i.resize((i.width // 2 * 1, i.height // 2 * 1), Image.Resampling.NEAREST) if i else None for i in ims]
        grid(f"{p} x {' '.join(METALS)}", ims, max([i.width for i in ims if i] or [10]))
    misc = [tile(kit / f"symbol_{s}.png", (128, 128)) for s in SYMBOLS]
    grid("symbols (2x)", misc, 128)
    grid("seal, seal_cracked, gem, back", [tile(kit / f"{n}.png") for n in ("seal", "seal_cracked", "gem")] + [tile(kit / "back.png", (348, 522))], 348)

    pad, lab_h = 12, 22
    heights = [max(i.height for i in imgs) + lab_h + pad for _, imgs in rows]
    sheet = Image.new("RGB", (W, sum(heights) + pad), BG)
    d = ImageDraw.Draw(sheet)
    y = pad
    for (label, imgs), h in zip(rows, heights):
        d.text((pad, y), label, fill=(230, 220, 190))
        x = pad
        for im in imgs:
            sheet.paste(im, (x, y + lab_h), im)
            x += im.width + pad
        y += h
    sheet.save(dest)
    print(dest, sheet.size)


if __name__ == "__main__":
    main()
