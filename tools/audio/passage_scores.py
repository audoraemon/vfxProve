"""Passage's choir (docs/superpowers/specs/2027-01-02-passage-power-sounds.md): writes the scores tools/audio/music_render.py renders.

    python tools/audio/passage_scores.py          # writes the scores and prints their names for music_render.py

Nothing but open fifths: a chord with no third in it is a door that stands open. The voices go up by a step and stay there.
"""
import json
from pathlib import Path

OUT = Path(__file__).resolve().parent / "music"


def part(instrument: str, level: float, notes: list, dyn: list | None = None, pan: float = 0.0) -> dict:
    """`notes`: [beat, pitch, hold, velocity]."""
    out = {"instrument": instrument, "level_db": level, "pan": pan, "notes": [dict(zip(("t", "p", "hold", "vel"), n)) for n in notes]}
    if dyn:
        out["dyn"] = dyn
    return out


def score(name: str, length: float, parts: list, mono: bool, rt60: float, mix: float) -> None:
    (OUT / f"{name}.score.json").write_text(json.dumps({"length": length, "bpm": 60, "out": f"tools/audio/music/render/{name}.wav", "mono": mono, "peak_db": -1.0,
        "reverb": {"rt60": rt60, "mix": mix}, "humanize": False, "parts": parts}) + "\n", encoding="utf-8", newline="\n")
    print(name)


def main() -> None:
    far = [[0, 40], [1.0, 112], [2.4, 100], [5.5, 25]]
    for i, (low, high) in enumerate([(("D3", "A3"), ("E3", "B3")), (("A2", "E3"), ("D3", "A3")), (("D3", "A3"), ("G3", "D4"))]):
        # The god's voice under a great blow: a fifth, then the whole chord a step up, and no way back.
        score(f"voice_passage_{i + 1}", 6.5, [
            part("choir_mixed", -14, [[0, n, 1.5, 104] for n in low] + [[1.3, n, 3.3, 108] for n in high], far), part("choir", -17, [[0.05, low[1], 1.5, 96], [1.35, high[1], 3.2, 100]], far),
            part("basses", -21, [[0, low[0][0] + "2" if low[0] != "A2" else "A1", 1.5, 88], [1.3, high[0][0] + "2", 3.1, 88]], far)], False, 5.5, 0.48)
        # Drawn up and up, and gone at 1.4 s: the beam before it takes them.
        rise = [[0, 12], [0.9, 70], [1.35, 122], [1.6, 30], [2.4, 8]]
        top = [("D4", "A4", "E5"), ("D4", "G4", "D5"), ("A3", "E4", "A4")][i]
        score(f"pass_rise_{i + 1}", 4.0, [
            part("choir", -14, [[0.0, top[0], 1.5, 92], [0.35, top[1], 1.15, 100], [0.75, top[2], 0.75, 108]], rise), part("choir_mixed", -17, [[0.0, "D3", 1.5, 96], [0.35, "A3", 1.15, 98]], rise),
            part("violins_trem", -24, [[0.3, top[1], 1.2, 80], [0.75, top[2], 0.75, 90]], rise)], True, 3.2, 0.34)
    # A way that stands open: held for as long as anybody walks it. Two long breaths that overlap, so it has no beat.
    score("pass_hold", 18.0, [
        part("choir", -18, [[0, "D4", 9.5, 74], [0, "A4", 9.5, 70], [8.5, "E4", 9.0, 72], [8.5, "B4", 9.0, 68]], [[0, 30], [4, 78], [8.5, 46], [13, 80], [17.5, 25]]),
        part("choir_mixed", -20, [[0, "D3", 9.5, 76], [0, "A3", 9.5, 72], [8.5, "D3", 9.0, 74], [8.5, "A3", 9.0, 70]], [[0, 30], [4, 78], [8.5, 46], [13, 80], [17.5, 25]])], True, 4.5, 0.42)


if __name__ == "__main__":
    main()
