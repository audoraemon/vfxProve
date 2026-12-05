"""Tests for window_glow.py --slots (House Life Task 2, Track A; spec section 6): each lit window of a glow mask becomes a
numbered slot, written into the mask's red channel as (k + 1) * 16, alpha left byte for byte as it was.

Run from the project root:
  python tools/dev/ref_convert/test_window_slots.py
"""
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import window_glow as wg  # noqa: E402


def _mask(w, h, boxes):
    """An RGBA mask as window_glow.py writes it: opaque white on the boxes' pixels, clear elsewhere. Boxes are
    (x0, y0, x1, y1) inclusive."""
    a = np.zeros((h, w, 4), np.uint8)
    for x0, y0, x1, y1 in boxes:
        a[y0:y1 + 1, x0:x1 + 1] = (255, 255, 255, 255)
    return a


def _slot_at(a, x, y):
    return int(a[y, x, 0]) // 16 - 1


def test_merge_and_order():
    # Two blobs 2 px apart (one clear column between: one window behind a mullion) and one far away, higher up.
    a = _mask(40, 30, [(2, 20, 3, 23), (5, 20, 6, 23), (30, 4, 32, 6)])
    out, n = wg.slot_mask(a)
    assert n == 2, "two slots, not %d" % n
    # Bottom-up: the low window (rows 20-23) is slot 0, the high one slot 1.
    assert _slot_at(out, 2, 20) == 0 and _slot_at(out, 6, 23) == 0, "the merged low window is slot 0"
    assert _slot_at(out, 31, 5) == 1, "the high window is slot 1"
    assert out[20, 2, 0] == 16 and out[5, 31, 0] == 32, "red is (k + 1) * 16"
    assert np.array_equal(out[..., 3], a[..., 3]), "alpha is byte-identical"
    assert np.array_equal(out[a[..., 3] == 0], a[a[..., 3] == 0]), "clear pixels are left as they were"
    assert np.array_equal(out[..., 1:3], a[..., 1:3]), "green and blue are left as they were"


def test_far_apart_stay_apart():
    # 3 px apart (two clear columns between): two windows.
    a = _mask(20, 10, [(2, 4, 3, 6), (6, 4, 7, 6)])
    out, n = wg.slot_mask(a)
    assert n == 2, "two windows, not %d" % n


def test_left_to_right_on_a_row():
    # Same bottom row: left first.
    a = _mask(40, 10, [(30, 3, 31, 6), (2, 3, 3, 6), (16, 3, 17, 6)])
    out, n = wg.slot_mask(a)
    assert n == 3
    assert [_slot_at(out, x, 4) for x in (2, 16, 30)] == [0, 1, 2], "left to right"


def test_cap_at_fifteen():
    # 20 single windows in a row, each 4 px apart: capped at 15 slots; the extra ones join the nearest slot.
    boxes = [(2 + 4 * i, 5, 3 + 4 * i, 7) for i in range(20)]
    a = _mask(90, 12, boxes)
    out, n = wg.slot_mask(a)
    assert n == 15, "15 slots, not %d" % n
    lit = out[..., 3] > 127
    slots = set((out[..., 0][lit] // 16 - 1).tolist())
    assert slots == set(range(15)), "every pixel holds a slot 0-14: %s" % sorted(slots)
    # The 16th to 20th windows (x 62..81) lie past the 15th (x 58-59): they join it.
    for i in range(15, 20):
        assert _slot_at(out, 2 + 4 * i, 5) == 14, "window %d joins the nearest slot" % i
    assert np.array_equal(out[..., 3], a[..., 3]), "alpha is byte-identical"


def test_empty_mask():
    a = _mask(10, 10, [])
    out, n = wg.slot_mask(a)
    assert n == 0 and np.array_equal(out, a), "an empty mask has no slot and is unchanged"


def test_file_round_trip():
    a = _mask(40, 30, [(2, 20, 3, 23), (5, 20, 6, 23), (30, 4, 32, 6)])
    with tempfile.TemporaryDirectory() as d:
        p = Path(d) / "glow_mask.png"
        Image.fromarray(a, "RGBA").save(p)
        before = np.array(Image.open(p).convert("RGBA"))
        assert wg.slot_file(p) == 2
        after = np.array(Image.open(p).convert("RGBA"))
        assert np.array_equal(after[..., 3], before[..., 3]), "alpha unchanged on disk"
        assert wg.slot_file(p) == 2, "a second pass reads the same slots"
        again = np.array(Image.open(p).convert("RGBA"))
        assert np.array_equal(again, after), "a second pass changes nothing"


def main():
    tests = [v for k, v in sorted(globals().items()) if k.startswith("test_") and callable(v)]
    failed = 0
    for f in tests:
        try:
            f()
            print("ok   %s" % f.__name__)
        except AssertionError as e:
            failed += 1
            print("FAIL %s: %s" % (f.__name__, e))
    print("%d passed, %d failed" % (len(tests) - failed, failed))
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
