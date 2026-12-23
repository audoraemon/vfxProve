# Tutorial spotlight animation (style B) — design

Date: 2026-12-23. Approved by the user: "I like B the most. Let's go with B", after watching the four demo clips
(Now / A / B / C) recorded from the throwaway spike `spike/tip-anim` 46961b28 in `vfxProve-tipanim`.
Builds on the Tutorial (spec `2026-12-23-kak-tutorial-design.md`, landed feat/staging f7d143cd).

## Intent
Today a spotlight card appears all at once: dim, hole, gold frame, card and chime in one frame, and between cards the hole
jumps. The user wants the focus to be led, not snapped, so the player's eye follows the spotlight to what matters.

## Goals
- The spotlight closes in on its target, lands with one flash, then the card appears.
- Between cards on the same screen, the spotlight glides to the next target; the screen never goes dark in between.
- Cards that ask the player to act show a small bobbing gold arrow beside the target.
- Closing opens the spotlight back out and the game returns smoothly.

## Non-goals / anti-goals
- No typed-out text, no sparkles (style C was shown and not chosen).
- No new art, no new sounds, no PixelLab: shapes in UiTheme colours, the existing `ui_notice` chime.
- The animation must never cost a fast player time: a press during it acts at once.
- Scripted runs are untouched (no Tips node there); no reference row may move.

## Approaches (shown as videos; the user picked B)
- **A, fade only:** dim and card fade; the hole still jumps. Cheapest and calmest; still a jump between cards.
- **B, close in and glide (chosen):** the spotlight leads the eye to each target and between targets.
- **C, B plus typing text and sparkles:** showier; typing slows reading and wears by the tenth card.

## The design (B), numbers from the approved clip
| Moment | What happens | Time |
|---|---|---|
| Open | dim fades in from 0 while the hole shrinks from the whole screen onto the target, ease-out cubic | 0.35 s |
| Land | gold frame flashes (alpha 1 for 0.2 s), a second outline grows 10 px outward while fading; chime plays now (not at open); then the normal pulse | ripple 0.3 s |
| Card | fades in and rises 6 px into place, starting at landing | 0.15 s |
| Next card, same screen | hole glides and reshapes old rect to new rect, ease-in-out, dim stays; old card fades out first | glide 0.3 s, old card 0.1 s |
| Close | hole grows to the whole screen while the dim fades out | 0.2 s |
| Action card | gold chevron beside the target on the side away from the card, bobbing 3 px at 1.5 Hz | while shown |

- A card that closes waits 0.08 s (HOLD) for a next card before running the close, so a chained card glides instead.
- Any key or click during open, glide or close snaps the animation to its end, then the press acts as it does today
  (Enter on Next goes on at once).
- Time is real time, not game time, so it runs while the night is frozen under a card. Under a block (pause, loss
  warning, Mission Info…) the overlay is suspended as today; when it returns, the open plays again.
- A target that moves mid-animation (resize, camera) is followed: the animation aims at the live target.
- Card input rules, Esc, the confirm and the card-up states are unchanged and true from the moment `show_card` is called.

## Left to the builder
Internal structure of the overlay (phases, helpers), exact easing helper names, the arrow's exact shape and size.
