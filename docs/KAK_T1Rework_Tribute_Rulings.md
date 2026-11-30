# The King's Tribute (Tier 1 rework): rulings

Board only (W-R1). Binding above these: the user's T1-R1..T1-R13 (`.superpowers/sdd/tier1-rework/rulings.md`), notably T1-R3 (quota 50 of 100 with the
hand-over), T1-R4 (tag COLLECTOR) and T1-R13 (Death Mark 2.0 s cooldown, 4.5 s to death, no leap at level 1; merged from god/deathmark-adjust).

## Controller rulings (plan)
- TR-1 The board director is `TributeDirector extends TaxCollectorDirector`; `TributeBoard.apply` sets it, the goal and lose texts, the objectives
  (QuotaObjective + dawn; no AssassinateObjective) and the shared Unseen reward.
- TR-2 No counting-house, no guards (escorts are Tier 2), no chain, no smoke-out, no flush, no mob. All three collectors set out at 0:00 from their own starts.
- TR-3 A collector who reaches the Treasury secures his satchel and is done for the night. The hand-over goes only to collectors still on their rounds; with
  none left the houses are lost (THE LAST COLLECTOR FALLS).
- TR-4 "Nearest living collector" is by straight distance from where the removed man fell or stood; ties go to the lower index. Handed-over houses are
  appended to the taker's round in the removed man's order.
- TR-5 Blight on a board collector sends him home sick (`quarry()` is false on the board), which removes him as a kill does.
- TR-6 The doorstep hush is a QuietRings ring per collector, held only while he knocks, moved to his door at each knock; radius 2.5 (above the 2.0 witness reach).
- TR-7 A door is sealed when its door point lies inside a live, sealed Leaving Is Prohibited when he starts to knock or while he knocks.
- TR-8 Every collector's tag reads COLLECTOR.
- TR-9 A fright is PANIC, FLEE or SHELTER. With no hiding place he is not sent anywhere: he resumes his round when the fright passes.
- TR-10 The board steps are their own list (`tax_collector.board` in `text/tribute_text.gd`), read through `MissionSteps.board_steps()` /
  `night_steps()`, appended at the end of `mission_steps.gd` under `# --- tribute ---`; `MissionSteps.current()` (outside that block) now reads `night_steps()`, which
  returns the mission's own list for every mission without a `.board` list. The single-star night keeps its six steps (Mission Rework session's ruling).
- TR-11 Tuning round 1 (plan order, step 1): COLLECT 6 -> 8 s. Doing nothing then loses at about 64-70 s (it was 57-64 s; the design guessed about 85 s),
  and Decree's margin grows from about 3 s to about 9 s.
- TR-13 A collector already in the Treasury who dies there later is removed of nothing (no banner, no ledger change).
- TR-12 The Tier 1 FLOW check (`game.gd:_flow_tier1`) accepts the board Tribute's unguarded collectors; that is one condition in this mission's own FLOW step.
- TR-14 Night-to-night variety (T1-R14). `TributeDirector._plan()` makes one `NightVariety.of(crowd, "tax_collector")` stream (a test sets `variety` first).
  It draws in this order: the quota from QUOTAS [45, 50, 55]; then, for each collector, the house he knocks first (any of his round's three) and the order of
  the other two (REST_ORDERS). Each house keeps its own coin, and the hundred coin stay the same. The ledger takes the drawn quota, and the HUD row shows it.
  Starts, houses and the Treasury do not vary. "The order of their rounds" is read as the order of each round's houses, since all three collectors set out at 0:00.
  Fair by construction: a reordered round is only longer than the design's, which gives the god more time. tests/test_tribute_rework.gd walks every quota and
  every order, with the town's hardest quota of 55: the same houses and coin, all three on their rounds at 0:00 to the drawn first door, and doing nothing
  still loses before dawn. The goal, lose and brief name no number; they say "its quota".
  Each round always makes the same two draws, so a town with shorter rounds never shifts the next round's picks. A collector is still set down
  at his start (in the Capital, his round's first house as found) and walks to the drawn first door from there.

## Implementer rulings (director)
- B starts at (3.5, -8.0), not the design's (7, -8): that point snaps into a walled pocket with no path to any door in Aldermere. The nine houses are distinct and reached from the starts.
- A town with its own rounds and default starts (the Capital) starts each collector at his first house; a missing coin entry is 10.
- A fright during a knock ends the knock: any satchel is dropped, the door stays due, and he goes back to it when the fright passes. That door's coin is not lost.
- Sent home sick has no banner of its own beyond the hand-over banner; with nothing to hand over it reads A COLLECTOR GOES HOME SICK.
- A collector who reaches the Treasury empty-handed banners HE REACHES THE TREASURY EMPTY-HANDED.
- `safe_threats()` returns none: no loss warning, the ledger decides.
- The doorstep ring is released after every knock through `move_spot(i, spot(i))`, because the rings' own release covers only spots held at setup.
- The why-not for "lead" counts only when the whispered man's goal is outside the walls; otherwise, if he carries coin, it reads HE STOPS, BUT KEEPS THE SATCHEL.
- A kill on a collector who carries coin shows no why-not, because it counts (his satchel is lost). HIS DOORS PASS ON appears only for an empty satchel.

## Implementer rulings (scripted policy)
- Death, Veil and Ruin wait for an unseen kill only while the night has slack: the first securing, minus the casts still to come, minus the cooldown,
  minus 12 s. They never wait longer than 12 s since the last cast.
- The Death Mark skips a collector when a nearer bystander would take the mark (`DeathMarkFx.target_at`), and skips one already marked.
- Spares are cast whenever they are ready and the kill is not, since each only removes coin: Blight or Ember on a house of the soonest collector, and Discord on a knocker.
- Decree lays the cell by its own rule (Breathing Is Prohibited ready within 8 s) so the second pair starts at 20 s; the third kill lands at 54.4 s.
- Dominion hops only walking collectors; a knocker is Discord's work.

## Open questions
- T-OQ1 Doing nothing loses at about 64-70 s, faster than the design's 85 s guess, because the collectors' roads are shorter than estimated. Keep it, or lengthen the rounds?
- T-OQ2 Dominion is the slowest clear (67-87 s): two or three whisper hops per collector. It is fine for the gate. A play test should say whether it feels like work or like waiting.
- T-OQ3 The Capital (dev-only): `Mission.def_for` builds the board def and moves it into the town, so the Capital's DEV card plays the board Tribute with the
  town's eight houses (90 coin), each collector starting at his first house. A test sets it up and runs 20 s; nobody has gated or play-tested it.
