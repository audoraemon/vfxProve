"""Fit the Codex-painted card art to game files.

usage: python tools/dev/card_art/fit_cards.py <raw dir> <out dir>

Writes <out>/<id>.webp (the oil scenes, 768x1152, full colour) and <out>/kit/<piece>.png; prints FRAME_SLICE_PX=<n>.
Metal pieces are painted once in silver on flat #FF00FF, cut to alpha (smooth edge) and recoloured per metal by a
luminance gradient map (METAL_STOPS). The seal, gem, symbols and back keep the first set's COLOURS colours and hard edge.
"""
import importlib.util
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = Path(__file__).resolve().parent
_spec = importlib.util.spec_from_file_location("fit_layers", HERE.parent / "descend_art" / "fit_layers.py")
fit_layers = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(fit_layers)
is_key = fit_layers.is_key

COLOURS = 128
MEDALLION_MAX = 192  # long side, px (drawn about 24-40 u)
CARD = (512, 768)
SCENE = (768, 1152)  # the oil paintings keep their full colour and more of their size
SCENES = ["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers", "three_omens", "feud", "mask", "usurper",
          "trial", "hide_faithful", "silence_witness", "crusade", "miras_house", "broken_lanterns", "bell_ringers",
          "market_panic", "informer", "unknown"]
# A scene painted again by the other light (oil_prompts.CARDS): <id>_day or <id>_night beside <id>.
TWINS = ["warning_day", "tax_collector_day", "spoiled_harvest_day", "lost_lamb_day", "first_prayers_day", "hide_faithful_day", "silence_witness_day",
         "crusade_day", "miras_house_day", "broken_lanterns_day", "bell_ringers_day", "market_panic_day", "informer_day", "usurper_night", "trial_night"]
METALS = ["bronze", "silver", "gold", "gilded", "radiant", "dark"]
METAL_PIECES = ["frame", "banner", "medallion", "plate"]
# metal -> (shadow, mid, highlight) RGB stops of the luminance gradient map
METAL_STOPS = {
    "bronze": ((30, 16, 9), (118, 71, 38), (208, 148, 98)),  # old bronze, dark enough for pale ink
    "silver": ((36, 33, 30), (142, 135, 124), (216, 208, 192)),  # aged silver, warm beside the oil paint
    "gold": ((58, 36, 6), (204, 152, 24), (255, 230, 110)),  # warm yellow gold
    "gilded": ((46, 8, 14), (176, 82, 58), (240, 160, 124)),  # deeper red-gold, rose undertone, dark shadows
    "radiant": ((130, 108, 78), (240, 224, 186), (255, 253, 244)),  # pale white-gold, near-ivory, highest value
    "dark": ((12, 10, 20), (56, 50, 74), (222, 176, 72)),  # near-black iron with gold highlights
}
# The dark metal's lettered pieces: the luminance is bent, so their flat middles stay near-black iron (pale ink reads on it) and only the engraved
# highlights turn gold.
DARK_BEND = {"banner": 4.0, "plate": 4.0, "medallion": 3.4}
SYMBOLS = ["intercept", "kill", "destroy", "protect", "cult", "omens", "feud", "mask", "usurper", "trial", "anchors", "break",
           "three_acts", "hunt", "crusade"]
SYMBOL_PX = 64


def quantize(img: Image.Image) -> Image.Image:
    """Quantize the colour to COLOURS (no dither), keeping any alpha."""
    rgba = img.convert("RGBA")
    q = rgba.convert("RGB").quantize(colors=COLOURS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    q.putalpha(rgba.getchannel("A"))
    return q


def key_alpha(img: Image.Image) -> np.ndarray:
    """Bool opaque mask: not magenta (is_key) and not the painted magenta bleed (fit_layers.key_mask)."""
    a = np.asarray(img.convert("RGB"))
    k = fit_layers.key_mask(img)
    opaque = np.asarray(k) > 0
    isk = (a[..., 0] > 150) & (a[..., 2] > 150) & (a[..., 1] < np.minimum(a[..., 0], a[..., 2]) - 70)
    return opaque & ~isk


def cut(img: Image.Image, scale: float) -> Image.Image:
    """Key at painted size, box-downscale colour, take alpha by majority, hard edge."""
    rgb = img.convert("RGB")
    op = key_alpha(rgb)
    size = (max(1, round(rgb.width * scale)), max(1, round(rgb.height * scale)))
    small = rgb.resize(size, Image.Resampling.BOX)
    amask = Image.fromarray((op * 255).astype(np.uint8), "L").resize(size, Image.Resampling.BOX)
    out = small.convert("RGBA")
    out.putalpha(amask.point(lambda v: 255 if v >= 128 else 0))
    return fit_layers.despill(out)  # no magenta cast left on the metal


def cut_soft(img: Image.Image, scale: float) -> Image.Image:
    """Key at painted size with a smooth edge: the metal's colour is spread out over the key first, so no magenta is mixed into the rim."""
    rgb = np.asarray(img.convert("RGB"))
    op = ndimage.binary_erosion(key_alpha(img), iterations=2)
    near = ndimage.distance_transform_edt(~op, return_distances=False, return_indices=True)
    size = (max(1, round(img.width * scale)), max(1, round(img.height * scale)))
    out = Image.fromarray(rgb[near[0], near[1]]).resize(size, Image.Resampling.LANCZOS).convert("RGBA")
    out.putalpha(Image.fromarray((op * 255).astype(np.uint8), "L").resize(size, Image.Resampling.BOX))
    return out


def trim(img: Image.Image) -> Image.Image:
    box = img.getchannel("A").getbbox()
    return img.crop(box) if box else img


def recolour(img: Image.Image, stops, bend=1.0) -> Image.Image:
    a = np.asarray(img).astype(np.float32)
    lum = (0.299 * a[..., 0] + 0.587 * a[..., 1] + 0.114 * a[..., 2])
    solid = a[..., 3] > 128
    if bend != 1.0:  # the broad sheen would bend into a gold smear across the dark iron: only the engraving's own relief may turn gold
        k = max(img.size) / 24
        w = ndimage.gaussian_filter(solid.astype(np.float32), k)
        lum = lum - ndimage.gaussian_filter(np.where(solid, lum, 0), k) / np.maximum(w, 1e-3) + float(lum[solid].mean())
    lo, hi = np.percentile(lum[solid], [2, 98]) if solid.any() else (0, 255)
    t = np.clip((lum - lo) / max(hi - lo, 1.0), 0, 1) ** bend
    s = np.array(stops, dtype=np.float32)
    rgb = np.where((t < 0.5)[..., None], s[0] + (s[1] - s[0]) * (t * 2)[..., None], s[1] + (s[2] - s[1]) * ((t - 0.5) * 2)[..., None])
    out = np.dstack([rgb, a[..., 3]]).clip(0, 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def frame_slice_px(frame: Image.Image) -> int:
    """Corner size: how far from each corner the border stops changing (the plain repeating band begins)."""
    al = np.asarray(frame.getchannel("A")) > 128
    h, w = al.shape
    best = 0
    # thickness of the border along each edge, per position; the corner ends where it settles to its middle value
    for prof in (al[: h // 2].sum(axis=0), al[h // 2:].sum(axis=0), al[:, : w // 2].sum(axis=1), al[:, w // 2:].sum(axis=1)):
        n = len(prof)
        mid = np.median(prof[n // 3: 2 * n // 3])
        ok = np.abs(prof - mid) <= 2
        start = 0
        for i in range(n // 2):  # first index after which it stays settled for 24 samples
            if ok[i: i + 24].all():
                start = i
                break
        else:
            start = n // 4
        best = max(best, start, n - 1 - _last_unsettled(ok))
    return int(-(-best // 8) * 8)


def _last_unsettled(ok: np.ndarray) -> int:
    n = len(ok)
    for i in range(n - 1, n // 2, -1):
        if ok[max(0, i - 23): i + 1].all():
            return i
    return n * 3 // 4


def components(op: np.ndarray, grow: int):
    lab, n = ndimage.label(ndimage.binary_dilation(op, iterations=grow))
    return lab * op, n


def cut_seal_gem(im: Image.Image, only, kit: Path) -> bool:
    """Cut seal, seal_cracked and gem (left to right) from a seal_gem sheet; write the names in `only`."""
    rgb = im.convert("RGB")
    op = key_alpha(rgb)
    lab, n = components(op, 6)
    sizes = ndimage.sum(op, lab, range(1, n + 1))
    keep = [i + 1 for i in np.argsort(sizes)[::-1][:3]]
    keep.sort(key=lambda i: ndimage.center_of_mass(lab == i)[1])
    if len(keep) != 3:
        return False
    full = cut(rgb, 1.0)
    for name, i in zip(["seal", "seal_cracked", "gem"], keep):
        if name not in only:
            continue
        piece = full.copy()
        al = np.asarray(piece.getchannel("A")) * ndimage.binary_dilation(lab == i, iterations=6)
        piece.putalpha(Image.fromarray(al.astype(np.uint8), "L"))
        quantize(trim(cut_scaled(trim(piece), 0.25))).save(kit / f"{name}.png")
    return True



MARKS = {2: ("laurel", 96)}  # by third of the sheet; the sun and the moon on it are not used


def cut_marks(im: Image.Image, kit: Path) -> list:
    """Cut the sheet's pieces in MARKS (one third of the sheet each) into square pictures; return the names not found."""
    rgb = im.convert("RGB")
    op = key_alpha(rgb)
    lab, n = components(op, 5)
    thirds = {}
    for i in range(1, n + 1):
        m = lab == i
        if m.sum() >= 200:
            thirds.setdefault(min(2, int(ndimage.center_of_mass(m)[1] // (rgb.width / 3))), []).append(i)
    full = cut(rgb, 1.0)
    lost = []
    for k, (name, px) in MARKS.items():
        if k not in thirds:
            lost.append(name)
            continue
        m = ndimage.binary_dilation(np.isin(lab, thirds[k]), iterations=5) & (np.asarray(full.getchannel("A")) > 0)
        piece = full.copy()
        piece.putalpha(Image.fromarray((m * 255).astype(np.uint8), "L"))
        piece = trim(piece)
        piece = cut_scaled(piece, (px - 4) / max(piece.size))
        canvas = Image.new("RGBA", (px, px), (0, 0, 0, 0))
        canvas.paste(piece, ((px - piece.width) // 2, (px - piece.height) // 2))
        quantize(canvas).save(kit / f"{name}.png")
    return lost


def main():
    raw, out = Path(sys.argv[1]), Path(sys.argv[2])
    kit = out / "kit"
    kit.mkdir(parents=True, exist_ok=True)
    missing = []

    def src(n):
        p = raw / n / f"{n}.png"
        if p.exists():
            return Image.open(p)
        missing.append(n)
        return None

    for n in SCENES + TWINS:
        im = src(n)
        if im is not None:
            im.convert("RGB").resize(SCENE, Image.Resampling.LANCZOS).save(out / f"{n}.webp", quality=95, method=6)

    slice_px = None
    for p in METAL_PIECES:
        im = src(p)
        if im is None:
            continue
        master = cut_soft(im, CARD[0] / im.width) if p == "frame" else trim(cut_soft(im, 0.5))
        if p == "medallion" and max(master.size) > MEDALLION_MAX:
            master = master.resize([round(v * MEDALLION_MAX / max(master.size)) for v in master.size], Image.Resampling.LANCZOS)
        if p == "frame":
            master = master.resize(CARD, Image.Resampling.LANCZOS) if master.size != CARD else master
            slice_px = frame_slice_px(master)
        for m in METALS:
            recolour(master, METAL_STOPS[m], DARK_BEND.get(p, 1.0) if m == "dark" else 1.0).save(kit / f"{p}_{m}.png")

    im = src("seal_gem")
    if im is not None:
        if not cut_seal_gem(im, ["seal", "seal_cracked", "gem"], kit):
            missing.append("seal_gem(3 objects not found)")
    # Per-piece source override: <raw>/overrides/gem/seal_gem.png replaces the gem (the approved first-round gem).
    gem_src = raw / "overrides" / "gem" / "seal_gem.png"
    if gem_src.exists():
        cut_seal_gem(Image.open(gem_src), ["gem"], kit)

    im = src("symbols")
    if im is not None:
        rgb = im.convert("RGB")
        op = key_alpha(rgb)
        lab, n = components(op, 5)
        cw, ch = rgb.width / 4, rgb.height / 4
        cells = {}
        for i in range(1, n + 1):
            m = lab == i
            if m.sum() < 200:
                continue
            cy, cx = ndimage.center_of_mass(m)
            cells.setdefault((min(3, int(cy // ch)), min(3, int(cx // cw))), []).append(i)
        full = cut(rgb, 1.0)
        for idx, slug in enumerate(SYMBOLS):
            ids = cells.get((idx // 4, idx % 4))
            if not ids:
                missing.append(f"symbol_{slug}")
                continue
            m = np.isin(lab, ids)
            m = ndimage.binary_dilation(m, iterations=5) & (np.asarray(full.getchannel("A")) > 0)
            piece = full.copy()
            piece.putalpha(Image.fromarray((m * 255).astype(np.uint8), "L"))
            piece = trim(piece)
            k = (SYMBOL_PX - 4) / max(piece.size)
            piece = cut_scaled(piece, k)
            canvas = Image.new("RGBA", (SYMBOL_PX, SYMBOL_PX), (0, 0, 0, 0))
            canvas.paste(piece, ((SYMBOL_PX - piece.width) // 2, (SYMBOL_PX - piece.height) // 2))
            quantize(canvas).save(kit / f"symbol_{slug}.png")

    im = src("marks")
    if im is not None:
        missing += cut_marks(im, kit)

    im = src("back")
    if im is not None:
        quantize(im.convert("RGB").resize(CARD, Image.Resampling.BOX)).convert("RGB").save(kit / "back.png")

    if slice_px is not None:
        print(f"FRAME_SLICE_PX={slice_px}")
    if missing:
        print("MISSING:", ", ".join(missing))


def cut_scaled(img: Image.Image, k: float) -> Image.Image:
    """Box-downscale an already-keyed RGBA image, alpha by majority."""
    size = (max(1, round(img.width * k)), max(1, round(img.height * k)))
    rgb = img.convert("RGB").resize(size, Image.Resampling.BOX).convert("RGBA")
    al = img.getchannel("A").resize(size, Image.Resampling.BOX).point(lambda v: 255 if v >= 128 else 0)
    rgb.putalpha(al)
    return rgb


if __name__ == "__main__":
    main()
