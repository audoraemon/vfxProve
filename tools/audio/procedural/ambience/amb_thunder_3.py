"""amb_thunder_3: thunder far off, take 3 of 3 (tools/audio/procedural/thunder.py)."""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from procedural import rng_for, write  # noqa: E402
from thunder import far_thunder  # noqa: E402

write("ambience", "amb_thunder_3", far_thunder(rng_for("amb_thunder_3"), 5.0, 3, 0.7), peak_db=-3.0)
