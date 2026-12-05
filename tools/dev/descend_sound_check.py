#!/usr/bin/env python
"""Descend transition sound gate (art pass A, r23 review): two checks the headless suite cannot make.

1. Reproducible: every procedural script (tools/audio/procedural/<category>/<cue>.py) is run again into a scratch folder
   (KAK_PROCEDURAL_OUT) and its WAV must match the committed one byte for byte.
2. Under the music: the dive's wind and parting whoosh overlap; their mix as played -- each at its catalog dB, the whoosh
   starting PART_AT into the dive as DescendTransition plays it -- is measured (ITU-R BS.1770-4, tools/audio/loudness.py)
   over the dive (DIVE_SECONDS) and must sit at least MARGIN_DB under the battle music's base stem as played
   (its LUFS + Music.DB). The landing whump is measured the same way, alone, and printed (it plays after the overlap).

    python tools/dev/descend_sound_check.py          # exit 1 on a mismatch or a mix too loud
Needs numpy, scipy and soundfile. Run from anywhere.
"""
import hashlib
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "audio"))
import loudness  # noqa: E402

PROCEDURAL = ROOT / "tools" / "audio" / "procedural"
TRANSITION = ROOT / "src" / "game" / "ui" / "descend_transition.gd"
MARGIN_DB = 3.0
MUSIC_REF = "music_battle_base"


def _const(name):
    text = TRANSITION.read_text(encoding="utf-8")
    return float(re.search(r"^const %s\s*:?=\s*(-?[0-9.]+)" % name, text, re.M).group(1))


def _sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def reproducible():
    ok = True
    with tempfile.TemporaryDirectory() as tmp:
        env = dict(os.environ, KAK_PROCEDURAL_OUT=tmp)
        for script in sorted(PROCEDURAL.glob("*/*.py")):
            category, cue = script.parent.name, script.stem
            subprocess.run([sys.executable, str(script)], check=True, env=env, capture_output=True)
            built = Path(tmp) / category / (cue + ".wav")
            kept = ROOT / "assets" / "audio" / category / (cue + ".wav")
            same = built.exists() and kept.exists() and _sha(built) == _sha(kept)
            print(f"{'same' if same else 'DIFFERS':8s} {category}/{cue}.wav")
            ok = ok and same
    return ok


def _played(cue):
    """The cue's file as floats (n x 2) at its catalog dB, and that dB."""
    for c, res, db in loudness.catalog():
        if c == cue:
            x, fs = sf.read(loudness.res_to_file(res), dtype="float64", always_2d=True)
            if x.shape[1] == 1:
                x = np.repeat(x, 2, axis=1)
            return x * 10.0 ** (db / 20.0), fs
    raise SystemExit("no cue %s in the catalog" % cue)


def levels():
    wind, fs = _played("descend_wind")
    part, _ = _played("descend_part")
    land, _ = _played("descend_land")
    dive = int(round(_const("DIVE_SECONDS") * fs))
    at = int(round(_const("PART_AT") * fs))
    mix = np.zeros((max(dive, at + part.shape[0]), 2))
    mix[: min(dive, wind.shape[0])] += wind[:dive]
    mix[at: at + part.shape[0]] += part
    music = dict((c, l) for c, _f, l, _p in loudness.read_tsv())[MUSIC_REF] + loudness.music_db()
    numbers = {
        "wind alone (dive)": loudness.integrated_lufs(wind[:dive], fs),
        "whoosh alone": loudness.integrated_lufs(part, fs),
        "wind + whoosh (dive, as played)": loudness.integrated_lufs(mix[:dive], fs),
        "landing whump": loudness.integrated_lufs(land, fs),
        "battle music (%s, as played)" % MUSIC_REF: music,
    }
    for name, value in numbers.items():
        print(f"{value:7.2f} LUFS  {name}")
    overlap = numbers["wind + whoosh (dive, as played)"]
    ok = overlap <= music - MARGIN_DB
    print(f"{'ok' if ok else 'TOO LOUD'}: wind + whoosh {overlap:.2f} vs music {music:.2f} - {MARGIN_DB:.1f} dB")
    return ok


if __name__ == "__main__":
    a = reproducible()
    b = levels()
    sys.exit(0 if a and b else 1)
