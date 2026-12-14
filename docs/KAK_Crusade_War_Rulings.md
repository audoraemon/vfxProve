# KAK Crusade War: rulings

Every `Ruling:` line of the spec (§13) and the plan, and any made while building, is kept here.

## Spec §13 (CW1-CW33)

Ruling: CW1 - A crusade is planned at the end of a banked or forfeited night for a town at 90% or more with none planned, arriving 2 of the god's nights later.
Ruling: CW2 - After a won crusade the next arrives 5 nights later; a town below 90% has a far-off crusade called off, but never one inside the 2-night warning.
Ruling: CW3 - The crusade is the next night played in the besieged town (its only card); other towns draw as usual.
Ruling: CW4 - A besieged town pays no conquered Faith and says so on its plate.
Ruling: CW5 - A due Lantern Hunt comes before a crusade; Awaken ignores crusades.
Ruling: CW6 - Won: town Held, Faith 20 x tier, Divine Power MAIN_DP x tier, surviving militia up to a third of the host kept as veterans.
Ruling: CW7 - Lost or abandoned: believers to 50% of the population (never raised), veterans lost, no crusade planned until 90% again; opened towns stay open.
Ruling: CW8 - A crusade night counts, ticks a seal, carries cast abilities and pays the conquered-towns bonus; it does not move the Notice, `last_mission` or the bags.
Ruling: CW9 - (user, Q1) Our host is floor(believers / 5), at least 8; Halcyon's is 3 x ours; both together at most 200 (host cut to 50).
Ruling: CW10 - Dawn at 300 s plus the Faith clock is a loss ("the crusade holds the field").
Ruling: CW11 - Win checks run before loss checks in the same step.
Ruling: CW12 - No morale regenerates; a god kill within 10 of our host gives our morale +0.5.
Ruling: CW13 - A cast aimed into Sanctified Ground is refused before payment; crusaders inside a ring are spared power deaths; non-lethal effects still reach in.
Ruling: CW14 - The War Priest stands outside his own ring; his death lifts it.
Ruling: CW15 - The ram takes 3 power blows; melee cannot hurt it; it rolls only with 2 crew; 2 new crews at most, 20 s each.
Ruling: CW16 - Our gate is a director object with 8 ram blows, not a Structure; no power breaks it.
Ruling: CW17 - (user, Q6, Q8) The War Field is one pocket city, `crusade_field`, 80 x 48, one gatehouse backdrop with the town named on its banner; each crusade rolls DAY or NIGHT 50/50, seeded from the god's seed, night and town.
Ruling: CW18 - The new map and its classes are "War Field" / `War*`; `Battlefield` is the existing shared world node.
Ruling: CW19 - No Suspicion (pocket), no Lantern (`lantern = ""`), the Might gauge as on any night.
Ruling: CW20 - Raised dead hunt only Halcyon's side on the War Field.
Ruling: CW21 - Skylift cannot lift the ram; Leaving Is Prohibited holds it; Ember and Blight may target it.
Ruling: CW22 - Placeholder figures are existing designs through `PeopleArt.STAND_INS` plus `tabard_tint`; all war figures share one palette-key material, never a material per figure.
Ruling: CW23 - The mounted knight and the Champion go in a second atlas with 48 px cells.
Ruling: CW24 - Arrows and bolts are streaks in one batched layer; ranged units are Person fighters with a longer reach.
Ruling: CW25 - The gate binds Aldermere's size (H 39, C 117) on seeds 1-3 in both looks (DAY and NIGHT) with the pooled median judged at 180-240 s; the capped size (H 50, C 150) is reported, not judged, and is the bench's size.
Ruling: CW26 - Stealth is a deliberate gap on the War Field; Divine Patronage is the morale lift and the risen.
Ruling: CW27 - Frame budget: peak median frame <= 110% of Aldermere's quiet bench, 1% low above 60 fps, draw calls no more than Aldermere's.
Ruling: CW28 - Fear-broken crusaders leave the field only while crusade morale is below 30; above it they come back calm.
Ruling: CW29 - (user) Halcyon is white and gold with a gold sun-cross; our host is peasant browns with a flat key green (about #3cff3c) that one shared palette-key shader swaps to the god's colour; the key green appears in no other troop or field sprite.
Ruling: CW30 - (user) Every squad has a ground ring and pennant of its side's colour (gold / god colour), fixed screen size, in one batched layer; figures away from their squad (Champion, priests, bearers, Prophet, ram, stragglers over 6 units) carry their own ring.
Ruling: CW31 - (user) Turned crusaders and raised dead wear our mark while they fight for us; a whisper's end gives the gold mark back.
Ruling: CW33 - (user, Q2) While a crusade is at the gates the World Map shows an animated crossed-swords symbol (two swords clashing, looping) beside the town; during the countdown a still symbol and the "marches in N nights" line.
Ruling: CW32 - The morale bars use the side colours; a god colour within 25 degrees of gold gets a dark outline and a god glyph on our marks and bar.

## Task 1: the crusade timer, veterans and the muster

Ruling: CW-P1 - The timer is stored as the absolute god night of arrival, so a save left while besieged stays besieged on load.
Ruling: CW-T1a - `Conquest.hold` and `Conquest.fall` are called after the night counter has moved on; `hold` plans the next crusade at `slot.night + CRUSADE_EVERY` as the slot then reads.
Ruling: CW-T1b - `fall` sets believers to floor(population x 50%), so a town of odd size can show 49% (the Capital's 213 of 427); it never raises a town already lower.
Ruling: CW-T1c - `CrusadeMuster.veteran_cap(town)` with no believers given uses the whole population (the largest host the town can field), so a save never loses veterans earned at a larger muster; `hold` caps by the muster of the believers the town has.
Ruling: CW-T1d - Squads split a unit into the most squads of at least 8 (so 8-12 each); a unit of 13-15 stays one squad and a unit under 8 is one small squad. Priests, bearers, crew, the Champion and the knights' one squad are named singles.
Ruling: CW-T1e - Crew (4, unit H8) and the guard (6) come out of Halcyon's footmen; the ram is not a figure and is not counted in C.
