"""Veil's choir (docs/superpowers/specs/2027-01-02-veil-power-sounds.md): writes the scores tools/audio/music_render.py renders.

    python tools/audio/veil_scores.py          # writes the scores and prints their names for music_render.py

People who hum with closed mouths, low and close to each other: a cluster of half tones that never opens into a chord. It sinks, and does not come back up.
"""
from passage_scores import part, score


def main() -> None:
    swell = [[0, 18], [1.6, 96], [3.0, 84], [5.6, 14]]
    for i, (a, b) in enumerate([(("D3", "Eb3", "A2"), ("C#3", "D3", "Ab2")), (("E3", "F3", "B2"), ("Eb3", "E3", "Bb2")), (("C3", "C#3", "G2"), ("B2", "C3", "F#2"))]):
        # The god's voice under a great blow: a cluster, and the same a half tone lower.
        score(f"voice_veil_{i + 1}", 6.5, [
            part("hum", -14, [[0, n, 2.2, 92] for n in a] + [[1.9, n, 3.4, 90] for n in b], swell),
            part("hum", -19, [[0.12, a[0][:-1] + "2", 2.0, 80], [2.0, b[0][:-1] + "2" if b[0][-1] == "3" else "B1", 3.2, 80]], swell)], False, 5.5, 0.45)
    # The held night: they hum as long as it lasts, a breath at a time, and no breath begins where another ends.
    breath = [[0, 12], [3, 70], [6, 22], [9, 74], [12.5, 20], [16, 72], [20, 24], [23, 66], [26, 12]]
    score("veil_hum", 27.0, [
        part("hum", -17, [[0, "D3", 6.8, 70], [5.8, "C#3", 7.2, 72], [12.2, "D3", 8.2, 70], [19.6, "C#3", 6.2, 68]], breath),
        part("hum", -19, [[1.4, "A2", 8.6, 66], [9.4, "Ab2", 8.8, 68], [17.6, "A2", 8.2, 66]], breath),
        part("hum", -22, [[3.2, "Eb3", 5.2, 60], [14.6, "Eb3", 5.6, 60]], breath)], True, 4.5, 0.4)
    # Something is taken: one short hum that is cut off as the breath goes.
    for i, n in enumerate(("D3", "C3", "E3", "B2")):
        score(f"veil_gone_{i + 1}", 2.4, [part("hum", -14, [[0, n, 0.62, 84]], [[0, 60], [0.35, 100], [0.6, 20]])], True, 2.6, 0.3)


if __name__ == "__main__":
    main()
