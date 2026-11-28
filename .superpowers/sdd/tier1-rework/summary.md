# Tier 1 rework: summary (revision 1)

Drafts only; every recommendation is provisional. Each mission is reworked on the board only, as the Warning was. Every one can be acted on from 0:00, is won the moment success is certain, and can be won by each god with its two starters. Details: the mission files, `warning.md` (the landed Warning) and `groundwork.md` (shared code).

## What changed in revision 1
- **A different core for each mission.**
  - Tribute: catch the collectors on their rounds (no posts).
  - Harvest: spoil the grain itself.
  - Lamb: protect and guide him past a pursuing investigator.
  - Prayers: answer a need.
- **Tribute.** Quota 50 of 100; a killed collector's houses pass on, so all three matter. Fastest win about 20 s (was 11 s).
- **Prayers.** The poor slip past the well guards while they look away: at a wonder, a fire, a body or goods, or while confused. Four gods now win without a kill.
- **Looks.** Tribute: coin per house. Harvest: a draining bar per granary.
- **Lamb.** Gates show WATCHED or CLEAR; his tag says why he waits; he re-plans after 4 s stalled.
- **Hints.** Every hint names three playstyles' verbs.
- **Shared pieces for all five missions, the Warning included:**
  - one Unseen banner and one results mark. The Warning's rule stays identical, so no ref moves;
  - a `--play=<mission> --god=<type>` launcher, so each mission can have its own "Play - <mission>.bat".
- **Groundwork guard.** Sharing the Warning's quiet-ring code must leave every Warning reference row byte-identical.

## How each god wins
- **The King's Tribute.** Kill or banish all three collectors, or deny the coin: burn, rot or seal houses, confuse him at a door, or scare him into dropping his satchel. About 20 s for Veil and Ruin, and 41-54 s for the others.
- **The Broken Harvest.** The crown needs 60 of 100. Veil rots a granary, Ruin fells one, Passage lifts the sacks, Decree seals the door, Dominion has a watchman burn his own granary, and Death scares the loaded carter. Each wins in about 18-31 s.
- **The Lost Lamb.** Each god clears one gate's warden, the pursuer and the patrol. About 21-64 s, except Death at about 103 s.
- **First Prayers.** Veil, Ruin, Passage and Dominion win without a kill (about 40-61 s). Death and Decree win with kills (about 69-70 s).

**Coverage gaps.** Crops, the mill and breaching a wall are not covered. In the Warning, Destruction and Sabotage can only break the bell, which buys time; Patronage comes only through wishes.

## Questions (each with my recommendation)
1. Should a watcher who is confused at his post forget his task for the night? **Yes.**
2. Tribute quota: 50/100 with the hand-over, or 33/100? **50.**
3. Rename the "TAX COLLECTOR" tag to "COLLECTOR"? **Yes.**
4. Add the Harvest mill? **Not at Tier 1.**
5. Should a dropped load spoil the whole granary (your earlier ruling)? **Keep it.**
6. *New:* should Blight rot a granary even while it is guarded? **Yes.**
7. Add the barred postern as a third way out for the Lamb? **Not at Tier 1.**
8. *New:* should the investigator be faster than the acolyte? **Yes.**
9. Keep the brothers' shepherding as the pressure in Prayers? **Yes.**
10. *New:* give Decree a kill-free way into Prayers? **No.**
11. *New:* two of the Warning's hint lines name only "kill". Add board-only lines with three playstyles? **Yes**; it changes text only.

## What cannot be met, and why
- **"Denying two teams is not enough."** Removing collectors meets it: two removed are never enough. Denying coin cannot: with any quota of 34 or more, two of the three teams hold enough coin on their own.
- **A kill-free Prayers route for every god.** Death needs a body, and Decree's breath-scare window (2-4 s) is too short to rely on.
- **Harvest "things, not people."** Death has no starter that harms a building, so its route scares the carter instead.

## Risks
- **Thin margins.** Ruin's fire windows in Prayers have about 3 s; the Lamb runs for Decree and Dominion have 5-8 s.
- **To check in code.** Blight's illness as "sick", Skylift's drop range, the whisper's burn order, a gawking guard as off watch, the fill-ring bar.
- **Riskiest groundwork step:** sharing the quiet-ring code.
