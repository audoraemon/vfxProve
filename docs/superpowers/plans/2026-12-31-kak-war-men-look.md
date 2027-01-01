# The men: how it is built (battle visuals, round 2)

Design: `docs/superpowers/specs/2026-12-31-kak-war-men-look-design.md` (approved by the user 2026-12-31). Built by one hand in one worktree; this page holds the decisions, not the code.

## Decisions

- **The sheet.** `tools/dev/men/make_looks.py` dresses the frames of the people's atlas: 49 looks for the eight kinds of foot soldiers, `assets/pixellab/people_hd/looks.png` and `looks.json`. Look 0 is the soldier as he was. The idle row holds the breath (frames 0 to 3) and then LOOK, SHIFT, LIFT and COVER; `under` is the walk under arrows. The poses are large enough to notice: the whole head turns, a step and a raised weapon come from the walk and the strike, and a raised shield is a broad tilted board on a lifted arm.
- **The name.** A design may name a look after a `~` ("militia_spear~3"). `PeopleArt.info()` answers for it with the look's own blocks and the kind's own foot, size, shadow and frame counts, so nobody's step or timing changes. The four extra poses are counted only in entry 15 of `info()`: entry 4 stays four breaths, or engine crews and other bystanders would raise shields for nothing. `plain()` gives the kind.
- **The number.** `WarRanks.look` (a byte a man) and `Person.war_look`. It goes with the man: out of the ranks, back in, at rest, to a body on the field, to the ending. `WarSquad.dress_apart()` deals the numbers once, when both armies stand, so that neighbours differ. It comes from a hash, never from a die of the battle's.
- **Standing.** `PeopleArt.stand_frame()` reads a fixed table by man and quarter second. Who fights, or stands under a god's word, only breathes.
- **Under arrows.** `WarMoments` hears where an arrow lands and tells the layers (`WarRankLayer.cover_at`) and the fighters (`Person.cover`).
- **No rule reads any of this.** The layer redraws through `_stir`; it never makes the ranks' points anew.
- `--men=old` shows the men as they were until the play test has passed. `--engines=old` and `--tread=off` are gone.

## Proof

- `tests/test_war_looks.gd`; the picture tests of the ranks, the wake, the rest, the march and the ending.
- All references of the crusade and the 258 battles: no difference.
- The whole battle on screen, looks against `--men=old`: at most 3 % slower.
- Brightness and contrast of both armies within 5 % of before.
- A film for the user before it lands.
