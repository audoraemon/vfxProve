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
Ruling: CW32 - (the 25 is now 35, see CW-C1) The morale bars use the side colours; a god colour within 25 degrees of gold gets a dark outline and a god glyph on our marks and bar.

## Task 1: the crusade timer, veterans and the muster

Ruling: CW-P1 - The timer is stored as the absolute god night of arrival, so a save left while besieged stays besieged on load.
Ruling: CW-T1a - `Conquest.hold` and `Conquest.fall` are called after the night counter has moved on; `hold` plans the next crusade at `slot.night + CRUSADE_EVERY` as the slot then reads.
Ruling: CW-T1b - `fall` sets believers to ceil(population x 50%) (`ceili`), so a town of odd size shows at least 50% (the Capital's 214 of 427); it never raises a town already lower.
Ruling: CW-T1c - `CrusadeMuster.veteran_cap(town)` with no believers given uses the whole population (the largest host the town can field), so a save never loses veterans earned at a larger muster; `hold` caps by the muster of the believers the town has.
Ruling: CW-T1d - Squads split a unit into the most squads of at least 8 (so 8-12 each, or one squad up to 15: two squads of at least 8 need 16 figures); a unit of 13-15 stays one squad and a unit under 8 is one small squad. Priests, bearers, crew, the Champion and the knights' one squad are named singles.
Ruling: CW-T1e - Crew (4, unit H8) and the guard (6) come out of Halcyon's footmen; the ram is not a figure and is not counted in C.

## Task 3: the War Field (from lane B)

Ruling: CW17a - Day/Night: WarFieldCity.fixed_look() is -1; Mission.pick_look already honours the override, so no Mission change. The look roll is `WarField.look_roll(god_seed, night, town)` = hash([seed, night, town, "crusade", "look"]) < 0.5 DAY; `GodNight.look_for(slot, CrusadeBook.ID)` returns it (slot.seed, slot.night, the besieged town `slot.last_town`).
Ruling: CW17b - Look-dependent grade/lights: CityDef.look_grade()/look_lights() take no look, so WarFieldCity reads the active look (`TownLook.active`, set by Town.build before TownGrade and TownPools read the city) instead of a new argument. NIGHT: moonlight grade + 3 camp fires + 3 wall torches; DAY: {} (the look's own clear grade), no pools.
Ruling: CW17c - Order of the draw: the layout is needed before Town.build/WalkGrid, which come before Crowd.setup. Mission calls `(City.current() as WarFieldCity).draw(seed_value)` (and sets `town_name`) right after City.use() and before Town.build(); it uses NightVariety.seeded(seed, "crusade"), the same stream as NightVariety.of(crowd, "crusade"). Task 7 must do this every night.
Ruling: CW17d - The wood is one solid blocker rect (not edge trees): an open interior no one can reach would be a pocket WalkGrid carves.
Ruling: CW17e - WarFieldCity.roads() returns [] (CityDef.roads() is a Rect2 list read by town duties; the road is WarField.road()).
Ruling: CW17f - Priest starts are `depth` behind their squad's start, bearers `depth` in front; all 72 layouts keep them more than 3.2 apart.
Ruling: CW17g - The gate is closed ground (WarField.WALL is one solid rect); opening or breaching it must unstamp the WalkGrid cells itself (Task 6).

## Task 2: the besieged town's night

Ruling: CW-P2 - The crusade's card is a `MissionCard` with a `crusade` flag; it shows the town's tier as its tier and no "raised" badge.
Ruling: CW-T2a - `GodNight.bank` and `forfeit` read the besieged town from `slot.last_town` (the World Map sets it on Descend and the save keeps it), so a crusade abandoned by quitting and loading is lost on the right town.
Ruling: CW-T2b - A crusade's bank and forfeit move the night counter first, then call `Conquest.hold` / `Conquest.fall`, then `Conquest.plan_crusades`, so "next in 5" counts from the new night.
Ruling: CW-T2c - The crusade's clock is `CrusadeBook.DAWN` (300 s) plus the Faith clock; the crusade def's brief names no power.

## Task 7: the battle director

Ruling: CW-P3 - A run with no muster on its def (dev, behaviour_check, the bench) musters Aldermere at 198 believers: 39 militia, 117 crusaders, 0 veterans (`CrusadeDirector.DEV_TOWN`, `DEV_BELIEVERS`).
Ruling: CW-P4 - The Champion is felled by powers, not blades: his health is 40 (`CHAMPION_HEALTH`) so the militia cannot kill him unaided, three non-melee blows (`CHAMPION_WOUNDS`, through `Person.deathless`) or Death Mark's first blow kill him.
Ruling: CW-P5 - Our archers stand in a rank 1.5 behind the spear line (not on the hill): crossbows reach 7, so on the hill the line was shot at unanswered. (`WarField.archer_spots()` was unused and is removed.)
Ruling: CW-P6 - Two balance knobs the headless sims needed: the militia's blows land half as often as a crusader's (`MILITIA_BLOW`, through `WarSquad.blow_base`) and crusader footmen have 2.5 times the unit table's health (`PLATE`). The unit tables are untouched.
Ruling: CW-P7 - The militia's blades never choose the ram's crew (`WarSquad.prefer` returns `SKIP_RANK`); only a power stops the ram. Without this the line killed the crew at the gate and the ram stalled, so doing nothing could not lose by the gate. They take fighters before bearers, priests and the Champion.
Ruling: CW-P8 - The spear line stands at x 31 (`LINE_X`), the archers 1.5 and the brawlers 2.5 behind it, the veterans (when the muster has any) at the gate front. Doing nothing loses by the gate at 232.0 s on seeds 1-3 (NIGHT look, Aldermere 39 v 117).
Ruling: CW-P9 - Priests and bearers are single-figure GUARD squads that follow their host body squad (`_escort`): a priest 1.5 + depth behind and 2.5 aside by turns (so three neighbouring rings never fall within 3.2), a bearer 7 + depth behind (out of the blades' reach until the host breaks). The last priest stands with the Champion.
Ruling: CW-P10 - The host breaks camp at 25 s (`HOST_MOVES_AT`); the brawlers (20 s) and the second wave (120 s) keep the spec's stage times, the knights and the Champion too (150 s, or crusade morale 50).
Ruling: CW-P11 - New neutral director hooks `MissionDirector.row_marks()` and `row_colours()` (both `{}`); the Hud reads them to tick the four steps and to colour the two morale bars with the side colours. Other missions are unchanged.
Ruling: CW-P12 - Small public additions: `Crowd.add_soldier(at, seeds)` (a figure's rng from the director's own generator, so the crowd's rng state is untouched), `WarSquad.hand_to`, `passive`, `prefer`, `blow_base`, `WarField.gate_rect()`.
Ruling: CW-P13 - The camera only centres on the field: the whole 80 x 48 field does not fit on screen at zoom 0.85 (see the report).

## Task 10: World Map, hub, Prepare, Info Panel and results

Ruling: CW-U1 - `WorldMap.spot_state` gains "besieged" (after "dim", before "conquered"): a besieged 100% town shows no wax seal and no glow, and its plate says "Besieged: pays no Faith" (the bonus already skips it, `Conquest.conquered_towns`).
Ruling: CW-U2 - The plate's crusade word is `info_lines(id)[3]` in the spec's full wording (held "Held - the next crusade in N nights", warned "Crusade marches on <town> in N nights", besieged "Crusade at the gates of <town>"); the plate itself has 138 u beside the seal, so it draws the short forms of `crusade_plate_line()` ("Next crusade in N nights", "Crusade in N nights", "Crusade at the gates") and the heading names the town. The hub says the full line (`HubStatus.crusade_words`).
Ruling: CW-U3 - Battle symbol (CW33): `WorldMap.battle_symbol(id)` is `{shown, animated, phase}`; shown only for an open town that is warned or besieged, animated only when besieged, phase = `_t / SWORDS_LOOP` wrapped (loop 1.2 s: swords splay apart and wind up 0-35%, a fast blow that overshoots the cross 35-50%, a recoil to 60%, a swing back apart to 100%; the spark flashes 48-72%). It is drawn procedurally in the map's top layer in the 640 x 360 design frame (a 40 u medallion: dark disc, red rim, two silver blades with gold guards; warned: the same crossed and still with an amber rim), so it is crisp at every window size; besieged adds a red pulse on the additive glow layer. `symbol_rect(id)` is the first of right of the name ribbon, left of it or under it that is on the vellum and clear of every other spot's picture and ribbon, the plate, the title and Back. When the map is not `moving` (capture, headless) the loop is held on its blow frame.
Ruling: CW-U4 - A red "BESIEGED" swallow-tail banner hangs over a besieged spot's picture, under its name ribbon and people's bar.
Ruling: CW-U5 - The besieged town's card fan is the one crusade card: type "Crusade", the town's goal, lines "Your N v their M" and "If lost, the town falls to 50%", pay "Faith +20 x tier . Divine Power +80 x tier", dark ground with gold ink like the Hunt's. `night_lines` for a besieged town is ["The crusade: <town>", "Besieged: pays no Faith"].
Ruling: CW-U6 - The hub's crusade lines (`HubStatus.crusade_lines()`: the besieged first, then the warned by nights left) are drawn under the bar after the Hunt and seal lines; up to three lines stay clear of the Rite Door at every window.
Ruling: CW-U7 - Prepare for a crusade: header "HALCYON'S CRUSADE" in red; the briefing is BATTLE, WIN, LOSE, HOSTS (ours, veterans, crusaders), IF WON, IF LOST; no loadout row (the whole tree descends).
Ruling: CW-U8 - Results: the title comes from the director's reason (won by "broken": THE CRUSADE IS BROKEN, or "cleared": THE FIELD IS CLEARED; lost by "gate": THE GATE IS BROKEN, "routed": THE HOST BREAKS, "dawn": THE CRUSADE HOLDS THE FIELD); the plate keeps the Divine Power line first (with its bar and level lines), then, won: "<town> is held: P% believe", veterans kept, Faith, the next crusade's night; lost: "<TOWN> FALLS TO 50% (from P%)", veterans lost, Faith, "No crusade until <town> passes 90% again"; then the night. No Notice or believers line. The goal row is ticked or crossed by the win.
Ruling: CW-U9 - Mission Info Panel: `MissionInfo.CRUSADE` (six cards: ram, war priests, standard bearers, Champion, gate, spirit bars). Its pictures come from `CrusadeInfo.spot(director, key)` (ram, priest, bearer, champion, gate), which `InfoPanel._card` asks when the director's own `info_spot` answers nothing. Move it into `CrusadeDirector.info_spot` when the lanes merge (it only reads `ram`, `priests`, `bearers`, `champion`, `field`).
Ruling: CW-U10 - FLOW has no World Map Hunt step, so it gets no besieged-town step. New `--show` names: world-crusade, world-crusade-warned, hub-crusade, prepare-crusade, results-crusade-won, results-crusade-lost.
Ruling: CW-P14 - Review fix: doing nothing loses by the gate in both looks and for a small (8 v 24) and a large (Capital 50 v 150 with veterans) muster. It took scripted-behaviour changes, not numbers: the host halts `HOST_STANDS_SHORT` (11) short of our line (a siege, it does not storm), the knights ride to the flank and halt there, the brawlers run out only at a squad within `BRAWL_REACH` (14) of the line, the Champion guards the ram. The opposition's numbers are unchanged.
Ruling: CW-P15 - The director's banner helper is `_banner` (the base class already has an unrelated `_say(event)`). `Mission.draw_war_field(seed, def)` is the draw-and-name step, tested directly; `Mission._exit_tree` resets the war palette on quit to the menu.

## Task 8: every power on the War Field

The audit is `behaviour_check --scenario=crusade --case=probe --god=<type>:5 [--probe-keys=k] [--look=day|night]` (driver `tools/dev/crusade_probe.sh`, one process a key): each key cast at a squad in a ring, a War Priest, a squad in the open, our line, the ram and the Champion, one CRUSADEPROBE line a cast (free play, level 1, after a control `none`). The per-key table is in `.superpowers/sdd/2026-12-14-crusade/task-8-report.md`.

Ruling: CW-W1 - One cast is one ram blow and one Champion wound, however many times its fire, rot or storm lands. `MissionDirector.cast_begin(key, at)` (neutral, no-op) is told by `Rules.cast` just before the effect is built, so a cast's instant hit and its later ticks share one number (`CrusadeDirector._cast_no`). Before this Solaris, Shatter and Hellspark wrecked the ram alone, and Cinder, Hellspark and Dragon felled or nearly felled the Champion alone, in one cast.
Ruling: CW-W2 - Death Mark's first blow kills the Champion at once (CW-P4 said so; the code counted it as a wound). Every other power death is a wound.
Ruling: CW-W3 - A ring spares the pit's and the gate's deaths too (`deathless_all` on every protected crusader and on the Champion): Earthshatter, Solaris's pit, Gate Below, Deep and Heaven's Door no longer fell a ringed crusader or the Champion in one stroke. Melee (`frenzy`) is still never spared.
Ruling: CW-W4 - Discord's confusion counts as flight for a squad (`WarSquad.fled()`: half a death until it wears off, spec 8); a figure held by a whisper's attack order is the god's: the squad leaves him alone (his crusader foe holds against the squad's nearer one) and a whispered or confused footman is sent to no ram crew (`hand_to(..., skip)`).
Ruling: CW-W5 - The wall, stream, wood and tents are fixed solids (`CityDef.fixed_solids()`, the War Field's blockers; empty in a town): Eminent Domain's and Erasing Distance's cleared street (`WalkGrid.open_street`) leaves them solid. Before this Eminent Domain opened the town wall.
Ruling: CW-W6 - Freed bodies are no error: `WarSanctum` reads a priest a power killed as a Variant (assigning a freed instance to a typed Person is an error), and `WarSquad._point` no longer tests `is Object` on a freed ram (a wrecked ram is freed; its crew's order pointed at it).
Ruling: CW-W7 - Stays as built, listed for the god routes: a ring stops no hound (hounds bite, melee), no power moves or breaks the ram, Dread of the Dark needs dark ground (a NIGHT battle: refused "no_dark" in a DAY one), Blight is refused away from the ram ("no_blight"), and a power that kills our own militia by its own rules (Tempest, Tsunami, Cinder, Heavendoor, Evernight, Gate Below...) is the god's choice. Tempest or Evernight alone can rout our host and lose the night.
Ruling: CW-W1b - A lingering effect counts toward the cast that is current when it lands: effects cannot be tagged with their cast number without editing the powers' scripts, so cast 1's late burn or rot during cast 3 uses cast 3's ram blow or Champion wound, and cast 3's own hit after it counts for nothing (tested).
Ruling: CW-W8 - (controller) The god's own powers never strike our host. Every figure of ours (militia, veterans, Prophet) is spared every death a power deals (`MissionDirector.spares_from_god`, registered through `Person.deathless` with `deathless_all`; neutral default false), and our side's fled count is never added to our morale (`CrusadeDirector._count_fled`): no deaths and no morale loss from our own god's casts, so one Tempest or Evernight cannot rout our own host. A crusader's blade (`frenzy`) still kills one of ours. Supersedes the CW-W7 note on self-rout and on powers that killed our militia.

Task 9 (God routes, bot policies, the gate and references; `tools/dev/routes/crusade.gd`, `tools/dev/crusade_gate.sh`, `tests/test_crusade_routes.gd`):

Ruling: CW-G1 - One scripted policy per god type, written as a player would work the field with the type's two Tier 1 keys and nothing else (no luck, no filler cast, no director internals; `tests/test_crusade_routes.gd` scans for all three; see CW-G1b for what a filler is). Targets are the tagged ones (ram, Champion, War Priests, Standard Bearers) and Halcyon's squads; an aim refused on Sanctified Ground is skipped for its priest (always legal), never waited out. Ruin: Ember and Smite the ram (three blows), then Smite bearers, priests and the Champion. Death: Death Mark bearers, priests and the Champion once he rides, Raise the fallen. Veil: Silent Doom bearers, priests, the Champion; Blight the ram between. Passage: Windfall on the ram, then the densest of Halcyon's host; Skylift a bearer or priest (with whoever stands about him) down among our spears. Decree: the amber cell and its breath on the ram's crew, then on the squad with the most morale in it. Dominion (CW-W9, CW-W9b, CW-W9c): Mind Whisper each Standard Bearer once his squad is on the field (the bearer and his squad turn to us), a ram crewman (the whole crew turns and the ram stands until a fresh crew walks up), then a footman at a War Priest; Discord the densest knot of a wave as it arrives.
Ruling: CW-G2 - The gate is `crusade_gate.sh` (one type per call, both looks, `--judge` over the saved lines); `gate.sh` is called as for the Cube with `--extra='--dev-tree --look=<day|night>'`. PASS needs every type 2/3 in each look with idle at most 45 s, the six none runs lost, and the pooled median of the winning runs 150-240 s (CW-P19, widened from CW25's 180-240). `--muster=capital` (the Capital's host at half its believers, 50 v 150) is printed and never judged.

## Task 9b: pacing (waves)

- **CW-P16, waves:** Halcyon comes in three waves, not one static siege. Wave 1 (the footmen squads and the ram) leaves at 0:00 and marches 2.5x its table pace;
  wave 2 (pikes, crossbows, flagellants) leaves at 1:24 at 2.0x; in every wave the squads leave 8 s apart (the first at the wave's start); wave 3 (the knights, the Champion, his guard and his priest) arrives at 2:48.
  Every wave advances until it is engaged; the halt-short of CW-P14 (now 3.5 short of our line) applies only where a wave has reached it. Goal: no more than 30 s with
  no fight begun and no figure fallen while Halcyon still has unbroken squads (the director keeps `engage_gap()` for the gate).
- **CW-P17:** the Champion, his guard and his priest are not on the field until wave 3. Nothing can target him earlier, so no power ends the battle at 0:00.
- **CW-P18, no instant win:** felling the Champion costs Halcyon 40 morale (`WarMorale.CHAMPION_FELLED`) and is a step, not a win. The wins are Halcyon's morale at 0
  ("broken") or the field cleared after wave 3 ("cleared"). Weights now: Standard Bearer 4, War Priest 2, ram wrecked 8; Halcyon's break is at 100% of the crusade
  fallen (`THEIRS_BREAK` 1.0), ours at 100% of the host (`OURS_BREAK` 1.0).
- **CW-P19, target:** a scripted god wins in about 150-260 s (pooled median 150-240 s). Doing nothing loses, by the gate or by our host's rout, before dawn.

## Task 9c: Dominion turns squads

- **CW-W9:** on the War Field a Mind Whisper cast on a Halcyon Standard Bearer turns the bearer and the squad he leads to our side. Their side marks flip
  (`Person.war_side_mark` through `WarMarks.allegiance`), they fight for us and join our shieldwall at `LINE_X - 4`. It works on bearers only: the Champion, his guard,
  the priests and every other figure are whispered one at a time as the power says. The squad counts as fled for Halcyon's morale (half a death each, never rallied),
  the same as Discord; a turned figure's death costs our morale nothing. A banner says it ("THE <UNIT> FOLLOW THEIR BANNER TO YOU"). The hook is the director's
  `cast_begin(key, at, extra)` (the power script is untouched; `Rules.cast` now passes the cast's extras). There is no Crusade page in the Info Panel yet, so the
  rule is in this ruling and in the banner; when the Panel gets a Crusade page its Dominion line must state it.

## Task 9d: the ram's crew and the late push

- **CW-W9b:** a Mind Whisper on any ram crewman turns the whole crew (the crew squad) to our side, as CW-W9 turns a bearer's squad: they join our shieldwall and count
  as fled for Halcyon (half a death each, never rallied). Banner: "THE RAM'S CREW LAY DOWN THE RAM". The ram has no crew beside it and stands still; WarRam's own
  rule then sends a fresh crew from the footman squad nearest to it after `NEW_CREW_SECONDS` (it walks up; at most `NEW_CREWS` times, then the ram stands for good).
  No blow count changed, no kill power given: the answer is time and morale.
- **CW-P20, the late push:** when nothing has been engaged for 20 s (after wave 2 leaves) Halcyon's holding, line, vanguard and riding squads and the Champion charge
  our line, so no standoff outlasts 20 s while Halcyon has unbroken squads. Wave pressure only; no number changed.

## Task 9e: the defection shock

- **CW-W9c:** each time a whole squad turns (a bearer's squad under CW-W9, a ram crew under CW-W9b) Halcyon loses 10 more morale (`WarMorale.DEFECTION_SHOCK`) on top
  of the fled count: seeing comrades defect breaks spirit. Turned squads also charge the nearest Halcyon squad whenever the CW-P20 push fires. The rule is told by the
  banner and must appear in the Crusade card/Info Panel text when that page lands (MissionInfo.CRUSADE is not on this branch; it is on feat/crusade-map):
  "A Mind Whisper on a Standard Bearer or a ram crewman turns his whole squad to you. Halcyon loses 10 more spirit each time a squad defects."

## Task 9f: no break before wave 3

- **CW-P21:** Halcyon's spirit floors at 1 (`WarMorale.theirs_floor`) until wave 3 is on the field, so it cannot break before the Champion arrives; the floor lifts when
  `_arrive_champion` runs. General rule, every god. The HUD row reads "HALCYON n% - A WAVE IS STILL COMING" while the floor holds. The step text "Break their spirit" is unchanged.

## Task 9 review fixes

- **CW-G1b, what a filler is:** a cast between the waves is allowed when it deals a real effect (a kill, a rout, a mark, a ram blow); a filler is a cast with no effect,
  and none is allowed. The policies' `front_work` and `squad_work` are such casts (they aim at a living crusader). `tests/test_crusade_routes.gd` checks it by effect,
  not by the `is_fill` text: every cast of a real battle must be aimed within reach of a crusader or the ram.
- **CW-W9d, success only:** a bearer's or a crewman's squad turns only when the whisper took (the figure is held by it at the next look, 2 s at most): a refused or
  resisted whisper turns nothing. Turned figures take our side's settings (spared the god's own deaths, CW-W8, the militia's blow and target order).
- A turn of the ram's crew after the ram is wrecked does nothing (no banner, no shock, no empty crew).
- The knights are never pushed from camp before wave 3 (the CW-P20 push skips them until `KNIGHTS_AT`).

## Task 13: bench, integration, launcher

- **CW-B1, no number tuned:** the bench met CW27 with room (below), the gate passed on the first full run (six types x DAY and NIGHT, 12 of 12, pooled median 177 s,
  do-nothing lost 6/6), and the dressing's four camp solids moved no `crusade_*` reference (44 of 44 unchanged, no flip). No morale, pace, blow or health number changed.
- **CW-B2, the bench's peak:** `--mission=crusade --bench --bench-after=185` lets the battle run 185 s (waves 1-3 and the Champion on the field) with the camera on the
  middle of the living figures, then times 9 s. `--bench` heals every figure each frame (it used to heal once a second and, on a freed figure, errored). `bench[...]` now also prints
  `med_ms`, `low1_ms` (the mean of the slowest 1% of frames) and `low1_fps`. The label names the living figures (`crusade-144figs`): 148 stand at 0:00 on the Capital
  muster (50 v 150 believers by one figure in five), and a few fall in a bench despite the healing (overkill in one frame).
- **CW-B3, Info Panel text (CW-W9c, CW-P21):** the Mind Whisper rule is told without naming the power (the book's verbs-only lint): "Turn one and his squad defects: 10 more lost" on the bearers'
  card, "Kill or turn its crew and it stops" on the ram's, "Theirs cannot break while a wave is still coming" on the spirit bars'. The Champion's card rings his rear place until wave 3 brings him.
- **CW-B4, the night grade of the War Field's stream:** the field's own NIGHT grade no longer sets `calm`, so the look's 0.85 greys the dark blue water as the town's river is greyed.
- **CW-B5, the launcher:** `--play=crusade [--god=<type>]` (Game.play_id) opens the crusade straight on `user://test_play.cfg`, with the dev muster (Aldermere, 198 believers).

## Milestone review fix wave

- **CW-C1, clash window:** `WarPalette.CLASH_DEG` is 35 degrees, replacing CW32's 25 (Dominion's and Decree's colours sit close to gold; the outline and glyph now cover them).
- **CW-F1, abandoning a crusade:** the pause confirm says what really happens (`PauseMenu.CONFIRM_CRUSADE`): "Abandon and the crusade holds the field: <town> falls to N%, its veterans are lost."
  A town already at or under the fall reads "stays at N%". No Notice moves. The hub's forfeit line (`GodNight.CRUSADE_ABANDONED`) names the town and its percent the same way.
- **CW-F2, veterans:** squads turned from Halcyon (`_turned`) are not counted by `survivors()`: the town keeps only its own militia, up to a third of the host. Prepare says "survivors kept, up to N".
- **CW-F3, endings:** the win reasons are "broken" (Halcyon's spirit) and "cleared" (the field after wave 3), "THE CRUSADE IS BROKEN" and "THE FIELD IS CLEARED". The unused "champion" reason is gone (CW-P18).
  The cards and the mission text say "Break their spirit, or clear the field, before dawn." The spirit bars' card tells CW12 and CW28: spirit falls with every death and flight and a god's kill near the host lifts ours.
- **CW-F4, risen on the War Field:** a zombie raised from a militia corpse on the War Field wears `WarPalette.material()` like every militia figure (no raw key green); Raise is not restricted.

## Polish round, lane F: formation and the army look (2026-12-15)

- **CW-L1, slots:** every squad has a fixed slot grid by unit (`WarFormation`): footmen three ranks, pikes four (deep), crossbows two loose ranks, our spears a two-rank shieldwall, knights a wedge, flagellants and our brawlers a loose mob. Figures keep their slot; a hole (a death, a fled figure) is filled from the rear, so the rear ranks step up.
- **CW-L2, column and line:** a squad marching in the open is a column (three files); a foe within 16 units (21 to leave) wheels it into a line facing him. A line's front rank fights while the ranks behind hold (pikes and our spears fight two deep; loose units and shooters of the all-fight styles fight whole). A foe at a rear figure's own blade still draws him out.
- **CW-L3, in step:** a squad on the march goes at 0.8 of its figures' pace (`WarSquad.MARCH_STEP`, held on each figure so the column does not stutter) and the walk clock is staggered per rank and file. Marching tight made Halcyon's waves arrive together; the old blob drift had been staggering them. To keep the fights coming one after another (CW-P16) `WAVE_STAGGER` rose from 8 to 14 s. No Halcyon strength changed.
- **CW-L4, shooters:** a standing melee line goes out at a shooter within 9 units (`SIGHT_SHOOTER`); before, a line shot at from just beyond its blades stood and died.
- **CW-L5, rout:** a squad with half its living running breaks formation, scatters for home (ours to the gate, Halcyon's to its camp) and re-forms, under its old order, when fewer than a fifth still flee.
- **CW-L6, veterans:** veterans stand a shield rank before the spear line (`VET_FRONT`), no longer at the gate. (The dev muster has none; the gate rows are unaffected.)
- **CW-L7, zoom and look:** the crusade rests at zoom 1.0 (`MissionBook.CRUSADE_ZOOM`, the wheel still reaches 0.85 and up); the simulation's own view is unchanged. Banners lead every squad of five or more (`WarBanners`), and pooled dust trails the marching columns (`WarDust`, 96 puffs, one draw).
- **CW-L8, our colour on `--play`:** a `--play=crusade --god=<type>` night's def names no god, so the director's colour read failed and the spirit bar's half was grey; `Mission` now hands the type to the director (`god_hint`).
- **CW-L9, final tuning:** knights fight two deep in the wedge; our archers are one loose line that all fight. The scripted policies changed, never Halcyon: Dominion's discord is allowed once `x > -8` or after 60 s; Passage's windfall needs two in reach, throws OIL (a burning line) rather than stone, waits for the knights only from 20 s before them to 12 s after, and with no mark left its Skylift lifts the densest knot of Halcyon's host (four or more) back to their camp at x -34 (lifting them into our spears hurt our own line).
- **CW-L10, round 2, tight ranks:** slot error on the march is held to a mean of about 0.4 (test bound 0.6): a marching figure aims `MARCH_LEAD` (0.85) ahead of its slot because it stops within `Person.GOAL_REACH` of its post, retargets on a 0.15 move, hurries past 0.8 from its slot, and the lead's pace drops (to 0.6, `HOLD_BACK`) while the mean error is over 0.5. The figures walk at full pace (`FIGURE_STEP` 1.0) and the lead at `MARCH_STEP` 0.8, so they close up on it and stop at their slots; the waves stay apart by `WAVE_STAGGER` 14 s, not by loose slots. Passage is 3/3 again. Crop strips and fields take a NIGHT grade (`WarFieldFloor.CROP_NIGHT`); the pan's caption reads ANY KEY TO SKIP.

<!-- The two sections below (lanes M and B of the polish round) were dropped when feat/crusade-fig and feat/crusade-map merged into feat/crusade-war; restored from 24198b69 and 8d9643bb on 2026-12-16. -->

## Polish round, lane M: moments, scenes, feedback and music (2026-12-15)

- **CW-M-1, the opening is intro time, not battle time:** the opening plays inside Mission's intro (`_rules.set_process(false)`), so `rules.time_left` and the director's `elapsed` (and with them the 300 s clock and
  the wave times 0, 84 and 168 s) start only after it. It is the intro banner, a 4.0 s pan (`tour_pace()` 0.5 s a move, 0.667 s a hold; Halcyon's host, our line, our gate), then the herald's and our Prophet's lines
  (`opening_lines()`, 2.4 s apart). Any key skips all of it (`skip_on_any_key()`) and drops its banners. A scripted run takes no intro at all (`_scripted`), and the gate and routes harness set `_intro_left = 0`, so no
  `crusade_` reference row moved from the scenes (see the report).
- **CW-M-2, the camera and the world are touched in real play only:** WarMoments' shake, kick, glide and hit-stop run only when `Impact.hitstop_enabled` (a gate or routes run turns it off; a bench is also excluded), so no replay
  checksum can move through the camera's position (which steps off-screen people less often). The drawing (sparks, dust, rings, banners) always runs; it reads the battle and changes none of it.
- **CW-M-3, the wave telegraph:** a horn (`town_horn`) sounds, a dust plume rises from the camp (or the Champion's rear) and the view is nudged toward it, 8 s before wave 2 (76 s) and wave 3 (160 s) leave camp. Wave 1 is
  announced by the herald's horn in the opening.
- **CW-M-4, the Champion's entrance:** at 168 s a one-second slow-down (hit-stop 1.0 s at 0.22), his name and title on a second banner (`WarScenes.CHAMPIONS`, one of six by the field's own draw), the fanfare, and the
  `music_sting_start` sting. His chase stems (Task 11) play while he rides.
- **CW-M-5, ram and gate:** a ram blow shakes the view (0.42) and stops the world 0.06 s; the gate giving way shakes 0.9, stops 0.16 s and bursts into dust. Both only when the gate is near the view.
- **CW-M-6, the endings:** a win raises the god's banner over the survivors (the view glides to them); a loss raises Halcyon's sun banner over the gate. The ending plays 5.5 s (`ending_seconds()`) instead of 3.
- **CW-M-7, music tiers (Music.set_intensity through `music_heat()`):** opening 0.12 (calm and tension), wave 1 0.32 (base stem), wave 2 0.5 (drums in), wave 3 0.6 (still under CHASE_UNTIL 0.66, so the Champion's chase
  stems play), the Champion felled or the battle won 0.85 (all three stems, the lead too). No march drum and no march loop were added.

## Polish round, lane B: the field itself (farmland, battle scars, sky to dawn)
- **CW-PB1 (farmland is flat or solid).** Fields (wheat, plough, stubble, burnt) are painted into the baked ground, walkable, and the lane tramples through them. Every standing piece (the four steadings, six haystacks, four hedge runs, three stone walls) is a WalkGrid blocker in `WarFarm.solids()`, appended to `WarFieldCity.blockers()`, kept 0.8 clear of every road bend, knight line, squad start, the ford, the gate and our spear line (tested in all 72 layouts). The windmill stands past the map's north edge. Stakes (the `militia_barricade`, sheared to run along the line) and the torch posts are visual only: no blocker in the battle lane, nothing a route can hit.
- **CW-PB2 (DAY dawn reading).** The clock is the night's countdown to dawn, so both looks brighten as it runs out. DAY begins a touch hazier and cooler (late-afternoon smoke), clears to the day's own grade by about 55%, and ends in a low golden glow. A late afternoon sinking to dusk was rejected: the figures would lose contrast exactly when the fight is hardest. NIGHT goes from the moon-grey to a rose-gold first light. Only the town grade's own uniforms move (`WarDawn`).
- **CW-PB3 (scars stay, capped).** Trampled ground (1600 cells), scorch (48), craters (16), blight stains (16), broken-gear sprites (40), dropped standards (14) and bodies (180) accumulate and never fade. The Remains' own 45 s corpse is handed on to a persistent decal when it lapses (a body taken up by Death's powers is not). Scorch from fire and lightning powers, craters from smite-free ground-tearing powers, blight stains from Veil and Death's plague. No number of the battle reads any of it.
- **CW-PB4 (the end of the field).** When the battle ends, in a win or a loss, eleven crows circle the field and land among the dead; the smoke columns of the two burning steadings go on. Nothing of it is a figure or counted.

## Crusade War 2, Task 2: battalion blocks (2026-12-16)
- **CW2-1 (blocks, both sides).** A battalion is up to three squads of one unit, one role and one wave under one banner: Halcyon's line footmen (`H1:line`), pikes (`H2:hold`) and crossbows (`H3:shoot`), and our spears (`F1:line`) and archers (`F2:shoot`). The flagellants, brawlers, single figures, crews, the guard, the knights and the veterans are never grouped. `WarBattalion.plan` groups consecutive entries of one muster list, three at a time (a fourth squad stays plain). Aldermere: footmen 3+3 and crossbows 2 for Halcyon, the two spear squads for us; the Capital: footmen 3+3+2, pikes 2, crossbows 2, our three spear squads.
- **CW2-2 (a grid of squads).** A block pins its squads' leads and facing to one lead (`WarSquad.anchor`, `face_with`, `shape_from`; empty is a plain squad, byte for byte). Each member keeps its slots, look, rout and turn. A member that routs, is turned by Dominion or hands figures to the ram's crew leaves (`WarBattalion.release`), keeps the order and the road it had, and does not rejoin; the rest close up centred; the last one alone is a plain squad. The squads' Callables capture the block, so `dissolve()` runs at teardown.
- **CW2-3 (column and abreast).** A block marching with no foe near is a column (members one behind another, each in its own COLUMN, three files); formed (any member's foe within the forming range), holding, charging or shooting it stands abreast (each member in its LINE). Offsets: abreast the member widths plus one `gap_x`, in column the depths plus one column `gap_y`. A column follows its lead's trail (a ring of points every 0.5 units), so it bends round a corner like a snake: a rigid column swung its tail by 2-4 units at every waypoint. Round the ford and the road bends the block walks the road (`_block_points_road`), not the open ground, where the farm's fences and stacks broke it up.
- **CW2-4 (one banner, one stagger).** `WarBanners` draws one banner per block, `BATTALION_BANNER_SCALE` 1.5 times a squad's, carried by the first slot of the middle member abreast and of the first member in column; members draw none. Only the tail of a column kicks up dust. Waves send blocks `BATTALION_STAGGER` (28 s) apart; plain squads keep the old 14 s only where they stand alone in the wave order (the same constant is used for every mover of a wave).
- **CW2-T2a (superseded, round 2).** The loose 0.65 bound is gone. A block stands close (BLOCK_GAP_X 0.45 across, BLOCK_GAP_Y 0.6 between ranks, about 1.3 and 1.7 body widths), one rectangle (3 files x 9 ranks in column, 9 files x 3 ranks abreast), every figure within one slot of its slot is pulled onto it (WarSquad.LOCK_REACH 1.0, a lerp then exactly) except in melee contact, a rout or the god's hand, and the mean slot error is held under a quarter of a slot gap (test). A block member has no ring or pennant of its own; the banner is the mark. Blocks now march at full pace (no slot-error hold-back), so wave 3 finds Halcyon lower than before; the Champion test reads his 40 from a full bar.

## Crusade War 2, Task 5: the director's deploy, our side and the outcome (2026-12-17)
- **CW2-T5a (the blow cuts are a share, not an aura).** `WarSquad.aura()` takes the best of the squad's base, its bearers and `extra_aura`, so it can never go below the base 1.0; the ford's `WADE_BLOW` and the hill's `UPHILL_BOLT` are therefore a new neutral `WarSquad.blow_cut` (Callable(Person) -> share at most 1.0, empty = nothing) that multiplies the result. `CrusadeDirector._cut_halcyon` answers it; the spec's "`_aura_halcyon` gives WADE_BLOW" is met by that hook.
- **CW2-T5b (placed, not walked; the standing position is never re-placed).** `apply_deploy` is refused once the clock has run (`elapsed > 0`). Choosing the position our host already stands at only redoes the works, so the GATE default moves no figure and every crusade reference stays as it was. Any other position places our blocks and singles at `WarDeploy.anchors` at once (`WarSquad.snap`, `WarBattalion.place_at`: figures on their slots, nearest walkable), facing the foe, and re-aims Halcyon's routes (`to` and `pts` are rebuilt from each route's lane shares).
- **CW2-T5c (the host's end points).** Halcyon's route ends at `line + facing * (HOST_STANDS_SHORT + back) + side * lane` of the position (the gate's numbers bit for bit); a shooter's at 7 before the line. At the FORD the host stops in the water, so a route keeps only the west bank as a waypoint; at the ford and the hill the knights' flank ride ends at our archers' spot, at the gate where it always did. Squads that come over (CW-W9) and a block's late push use the front of the line where it stands (`_front_point`); the brawlers' "far" rule is the distance in front of the line along its facing.
- **CW2-T5d (the oil burns by the director).** WarWorks lays no fire; each look the director scorches every Halcyon figure and engine standing in a lit patch (`GroundFire.BURN_KILL` seconds in it, then `field.kill(.., &"fire")`), never ours, never the risen, never a figure inside a Sanctified ring (the ring spares the kill itself). While a patch burns the director's cast count is the patch's cast (and is restored after), so a patch is one blow on an engine and one wound on the Champion however long it burns (CW-W1).
- **CW2-T5e (the report's marks).** `fallen` counts the figures of our non-turned squads that fall (the Prophet in; a god's cast cannot kill them, CW-W8; a turned squad's figures and the risen are not counted). `banners` counts every Standard Bearer felled or turned, and is reported only when the crusade is won. `deploy` is {at, works, price}; the price is what Mission tells (`MissionDirector.deploy_paid`, 0 for a run with no slot or no panel), so the report never claims Faith that was not paid.
- **CW2-T5f (arrows wait for the clock).** While the deploy is up (`Hud.deploy_up`, set by Mission) the director's edge arrows are left out of the tag layout; the diamonds on the map stay and the arrows return with the clock.
- **CW2-T5g (harness).** `behaviour_check --scenario=crusade --deploy=<gate|ford|hill> --works=<stakes,oil,oil,barricade>` applies a scripted deploy before the clock (nothing charged, never `deploy_last`); the case `none_works` casts nothing with all four works bought at the position. `--deploy=auto` is refused until Task 10 brings the type's table.

## Crusade War 2, Task 6: Halcyon's tools in the battle (2026-12-17)
- **CW2-T6a (the dock pot).** The gate's second oil pot stays at `TOWER_DOCK`, under the docked tower. A cast aimed at the docked tower lights it; the burn is fire (two blows on the tower, once per cast) and it also burns the front rank of the load on the wall (slots at x 36.2 are inside OIL_R 2.5, x 37.6 are not).
- **CW2-T6b (one gate counter).** The director keeps the gate's blows left in `_gate`, shared by the ram and the unbar. The gate falls when it reaches 0 however it fell (`_break_gate` is idempotent). Level 1 is unchanged: the count is the ram's own.
- **CW2-T6c (the barricade holds every engine).** The barricade stops the tower and the catapult as it stops the ram (an `obstacle` hook added to WarCatapult; the tower had it).
- **CW2-T6d (who may pick whom).** An engine's crew and the load are SKIP for the militia while the engine lives; the load is also SKIP before it has landed. Only archers pick the landed load, a spear never does. A wrecked engine's men are fair.
- **CW2-T6e (tools arrive late).** The tool squads and engines are made at wave 2 and the riders at 120 s, never at the start, so no power finds them earlier.
- **CW2-T6f (a lifted load figure).** A load figure lifted off the wall (Skylift) no longer counts for the unbar; he is released from the load's pace and handed to the nearest footman squad.
- **CW2-T6g (the load leaves).** After the unbar the load climbs down: its figures leave the roster quietly (no fall recorded, no morale), are freed, and the field forgets them.
- **CW2-T6h (the catapult's target).** The block with the most living figures within CATAPULT_REACH (ours; Halcyon's when the crew is turned); the stone is aimed at the figure nearest the block's centre. A stone is a crusader blow (`hurt_at`, frenzy), so it can kill an archer and wound a spear.
- **CW2-T6i (a turned catapult crew).** They keep the arm, are ours, and no fresh Halcyon crew comes. The tower's turned crew is replaced once.
- **CW2-T6j (tags).** The RIDERS place tag is kept through the tags cache cull (a tag with no `who` is no longer culled).
- **CW2-T6k (the captain).** The riders' captain is the first rider and wears `halcyon_rider_captain` (via `design_wanted`), with its own tag. A whisper that takes on him turns the whole riders' squad (success only).
- **CW2-T6l (the unbar threat).** The unbar is a NightThreat with its clock, so the HUD and the info panel show it.
- **CW2-T6m (stationed load).** A landed load is a `WarSquad.stationed` squad: it only reaps the fallen and counts the fled; it never dresses or takes posts, and `release_figures` drops figures without a fall.
- **CW2-T6n (harness).** `behaviour_check --crusade-level=N` runs the dev muster at Halcyon's level N; `--probe-spots=tools` stages the tower, load, catapult, crew, rider, captain, pots, barricade and stakes, making what the last spot's watch spent anew before each spot.
- **CW2-T6o (a squad dressing a freed figure).** `WarSquad._dress` walks its slot table untyped and drops a freed figure (a crew the powers killed whole is freed before the squad dresses again), which was a script error in the probe.
- **CW2-T6p (the dock on the plain curtain; round 2).** `WarTower.TOWER_DOCK` (and `WarDeploy.TOWER_DOCK`) moves from (34.5, -7.0) to (34.5, -9.2): the plain curtain between the wall towers at y -14.0 and -4.4, its wheels on the grass, the ramp on the wall walk. The tower keeps `DOCKED_Z` 1: the wall is one far-sorted sprite, so sorted by its foot alone the wall draws over the tower (checked: `r2_*_tower_docked_z0.png`, the tower half hidden behind the curtain). The spec's -7.0 was the first number; the coordinator moved it.
- **CW2-T6q (the second oil pot in front of the dock; replaces T6a's pot place).** The gate's second pot stands `WarDeploy.DOCK_POT_BACK` 2.2 in front of the dock (`WarDeploy.DOCK_POT`, (32.3, -9.2)), on the grass and not under the tower. It is inside the tower's burn reach (OIL_R 2.5) and outside the load's (4.1 from the front rank), so the oil still burns the tower (fire, two blows) and no longer burns the load on the wall. A cast aimed at the tower itself no longer lights it (light radius 1.5); a cast aimed at the pot does.
- **CW2-T6r (the load comes over the wall).** The load steps out of the tower at the ramp's top (x 35.1, drawn `WALK_H` 72 px up, `RAMP_TOP` 0.8 of it) and walks to its places on the wall walk over `CROSS_SECONDS` 1.5 (x 36.2 and 36.9, two ranks of four, 0.9 apart), drawn up there (`deck_h`) above the wall's sprite (z_index 1) with its shadow up there too (`DummyEnemy` now lifts the foot shadow by `deck_h`). The logic is unchanged (ground x 36.2-36.9 still counts for the unbar); a figure a power carries off the ramp is not walked back. They stay on the wall for the unbar (20 s), then climb down and leave as before.
- **CW2-T6s (the riders gallop).** The riders ride the lane under the CHARGE order (`gallop` on the route): the march's 0.8 share and the column's pace made them cover only about 0.7 units a second, so at 126 s they still stood among our camp's tents. Charging, they leave the camp's edge within seconds, ride at about 2 units a second in their wedge (measured in the capture: from the north edge to about y -9 by 127 s). No Halcyon number changed (the unit's pace 1.8 is the same).
- **CW2-T6t (harness).** `behaviour_check --case=cw2play --prefix=<p> --screen --out=<dir>` takes viewport shots with the HUD and, with `--screen`, asks `tools/dev/screen_grab.py` for a real screen capture of the game window (the PowerShell route is blocked by the execution policy).


## Crusade War 2, Task 10: routes, scripted deploys, gate sets and references (2026-12-17)

- **CW2-T10a (the scripted deploys).** `routes/crusade.gd` `deploy_for(type, level)` is spec 7.1's table as data (`DEPLOYS`): a position and its works at level 1 (Ruin FORD + oil x2, Death HILL + stakes, Veil HILL + barricade, Passage FORD + barricade, Decree GATE + barricade, Dominion GATE + stakes), then each tool in `CrusadeBook.tools_for(level)` adds its cell (tower: Death oil x1, Veil oil x2, Dominion oil x1; riders: Ruin, Passage and Decree stakes x1; the catapult adds nothing). The position never changes with the level. Always `WarDeploy.valid`, at most 46 Faith (the dearest is Veil at a level with the tower: 36). No cell was changed after the gate: every table cell stayed spec 7.1's.
- **CW2-T10b (what each set plays).** `base` = the default deploy at level 1, DAY and NIGHT. `pos:ford` / `pos:hill` = level 1 with the position forced and the type's own works bought (`--deploy=<p> --works=auto`: `deploy_for(type, 1).works`), so every god is proven at both positions, not only at its own. `works` = `none_works` (all four works, nothing cast) at each of the three positions. `lv:N` = `--deploy=auto --crusade-level=N` (the type's whole scripted deploy at Halcyon's level N). The none run of every set casts nothing and stands on the default deploy (gate, no works) at the set's level, except in `pos:*` where it keeps the forced position and buys nothing (spec 7.1: "the none case always uses WarDeploy.DEFAULT"; at a forced position there is nothing else to force).
- **CW2-T10c (looks).** `pos`, `lv` and `works` runs play DAY on an odd seed and NIGHT on an even one (CW2-22): `gate.sh --look-alt` (behaviour_check gets `--look=day|night` per seed), so each saved file is `crusade.<type>.alt[.<deploy>][.lv<N>].txt` and the reference row of seed 1 says `--look=day`. The base set keeps its two looks (three seeds each). The median is judged on the base set only (150-240 s); the others print it.
- **CW2-T10d (the judge).** `crusade_gate.sh --judge=<dir> --set=base|pos|works|lv|all` prints one line per set: `set=base pass=K/6 none_lost=K/6 median=S`, `set=pos:ford|hill`, `set=lv:N` (`pass=K/6 none_lost=K/3 median idle`), `set=works lost=K/9`, then `set=all`. A set PASSes when every type's gate line says `route=god:<that type>` and PASS (wins at least 2/3, idle at most 45 s), the one type that ran `--with-none` lost its three none runs in each look, and (base only) the pooled median is 150-240 s. The older line `crusade_gate tier=1 ...` is replaced by `set=base`.
- **CW2-T10e (the answers to the tools, every cast aimed at a live crusader, engine or pot).** Each `act_<type>` first runs `tools_<type>` (nothing when the level brings nothing, so level 1 plays as before: the 42 base rows are unchanged). The tower is answered once docked or under `TOWER_URGENT` (60 s) from its dock, the catapult once emplaced (`urgent()`); an engine is struck where it stands (it rolls at a walk). Ruin: Ember then Smite the engine; Death: Mark the tower's and the catapult's crew until it stands, then the riders' captain and the riders; Veil: Blight then Silent Doom the engine, then the captain and riders; Passage: Windfall oil on the engine (fire: two blows on the tower), Skylift a crew back to camp, Skylift the riders' knot back to the edge they came from; Decree: the cell round the tower's, then the catapult's, then the ram's crew (as it did for the ram), and round a knot of riders; Dominion: Whisper the riders' captain, then a crewman of the tower, the catapult or the ram. Every type lights an oil pot with its cheap cast when `POT_WANT` (4: footman 1, priest 4, bearer 8, engine 6) stand in its burning reach. Tier 1 keys only; no filler.
- **CW2-T10f (a public read of the pots).** `WarWorks.unlit_spots()` (new, neutral) gives the places of the pots not yet lit, so the policies aim at what the field shows and never at a private member.
- **CW2-T10g (`--deploy=auto`, `--works=auto`).** `behaviour_check` reads the type's `deploy_for` at `--crusade-level` for `--deploy=auto` (position and works) or `--works=auto` (works at a forced position); only the play case reads it, so a none run is the default deploy (or the forced position with no works). `--case=none_works` in `gate.sh`/`crusade_gate.sh` runs the anti-goal's three seeds and judges them lost.
- **CW2-T10h (what the gate showed before the answers).** With `deploy_for` and the level-1 policies unchanged, five of 51 calls failed: Ruin at levels 5 and 6 (1/3, 0/3) and Passage at levels 4, 6 and 7 (1/3 each); every position set and `none_works` already passed. The answers above (Ruin: the tower, the catapult; Passage: the engines and the riders' knot) took all five to 2/3 or better. No Halcyon number was touched; no deploy cell was changed.

## Crusade War 2, spec §13 (CW2-1 to CW2-22; CW2-1 to CW2-4 are also under Task 2 with the build's wording; marked (user) = the user decided)

- **CW2-1.** (user) A battalion is up to three squads of one unit, one role and one wave under one banner, on both sides; Halcyon's line footmen and crossbows and our spears and archers form them.
- **CW2-2.** A battalion is a grid of squads, not one bigger squad: each member keeps its slots, look, rout and turn; a member that routs, turns or is handed to a crew leaves it and does not rejoin.
- **CW2-3.** A marching battalion is a column of its members one behind another; formed, holding or shooting it stands its members abreast; the offset between members is one figure gap.
- **CW2-4.** Waves send battalions BATTALION_STAGGER (28 s) apart; one banner per battalion, members draw none.
- **CW2-5.** (user) The deploy is intro time after the opening, at most 20 s, Ready starts the clock, the opening's any-key skip never skips it; leaving before the clock spends and forfeits nothing.
- **CW2-6.** (user) Three positions, GATE (default, today's numbers), FORD and HILL, with the gains and costs of spec §4.2; engines are the god's job at every position (CW-P7 extended to every engine and crew).
- **CW2-7.** Position anchors move to clear the farm's solids; the farm never moves for a position.
- **CW2-8.** (user) Works are stakes (10 Faith), up to two oil pots (8 each) and a barricade (20), paid when the clock starts in the same write as `in_night`; a run with no god slot pays nothing; abandoning refunds nothing.
- **CW2-9.** An oil pot fires only from a god cast aimed within 1.5; its burn is that cast's (CW-W1); a ring and CW-W8 apply.
- **CW2-10.** The barricade is no WalkGrid blocker: figures cross it slowed, engines stop and strike it three times.
- **CW2-11.** The bots' default deploy is GATE with no works; scripted deploys are the fixed table in `routes/crusade.gd`; the player's default is their last deploy at that town.
- **CW2-12.** (user) Survivors stay veterans as CW6 and CW-F2 say; Deploy shows them.
- **CW2-13.** (user) On a won crusade each militia figure killed costs one believer of the town, never below 50%; a lost crusade costs nothing beyond its fall.
- **CW2-14.** (user) Every Standard Bearer felled or turned in a won crusade is a banner taken; they hang on the town's walls (six shown), added after every other decor piece; a loss takes none and none back.
- **CW2-15.** (user) A won crusade whose Champion fell sends his relic to the God's Chamber; each crusade's Champion is the first of the six this god has not felled.
- **CW2-16.** New `GodSlot` keys `crusades`, `trophies`, `relics`, `deploy_last` load empty from old saves, drop unknown towns and ids, clamp counts; no version bump.
- **CW2-17.** (user) The level is one plus the crusades fought at that town (won, lost or abandoned): 2 tower, 3 catapult, 4 riders, then the pairs tower+catapult, catapult+riders, tower+riders in turn; never all three.
- **CW2-18.** (user) Every tool's figures come from Halcyon's footmen; C, the shares and H1-H9 never change; a tool that would leave fewer than 16 line footmen is not brought, and every screen shows what the muster brings.
- **CW2-19.** The tower takes 3 power blows (fire two), docks to cost our morale 10 and lands 8 on the wall walk, who unbar 4 gate blows after 20 s while 3 stand.
- **CW2-20.** The catapult throws every 14 s at our largest block with a 2.5 s shadow; its stone is a crusader blow; 2 power blows wreck it; a turned crew throws at Halcyon.
- **CW2-21.** The riders (6, H10) ride in at 120 s from the edge opposite the knights' flank, telegraphed 8 s ahead; their captain's turn turns them.
- **CW2-22.** Gate sets: base (level 1, default deploy, both looks), positions (FORD and HILL forced, level 1), none_works (every position), and levels 2-7 (scripted deploys); position and level rows use DAY on odd seeds and NIGHT on even.

## Crusade War 2, Task 1: save, levels, muster and the fallen cost

- **CW2-T1a.** A tool that does not fit ends the level's list: the first that fails the 16-line-footmen test drops itself and every tool after it (a pair keeps its first only when the first fits).
- **CW2-T1b.** Tool figures leave H1 (`units[H1]` is reduced); the tower's crew, its load and the catapult's crew are tracked as named roles, not in `units[H8]`/`units[H1]` again; the riders are `units[H10]`. `total(CRUSADE_SIDE)` still equals C.
- **CW2-T1c.** H10 wears the holy_knight design until its own art lands (PeopleArt has no halcyon_rider yet; test_crusade_muster requires every roster design in the atlas).
- **CW2-T1d.** `Conquest.fallen_cost` mutates the slot like `hold`/`fall`; `take_banners` returns the number taken now; a forfeit's crusade dict carries the same new keys with zeros.
- **CW2-T1e.** `deploy_last` is saved from `crusade.deploy` on a bank (won or lost); the forfeit has no outcome and keeps the old one. `crusades` is capped at 99 like trophies.

## Crusade War 2, Task 3: deploy data (positions, works, perks)

- **CW2-12.** Position anchors that cannot fit a muster's widest row move as data: the ford's archers lean 1.3 toward the field's middle and its stakes sit 2.0 ahead, 4 long (CW2-7 applied).

## Crusade War 2, Task 4: the tower, the catapult and the riders, headless

- **CW2-T4-1.** The riders' lane runs at x 29.4 (between our two tents on either edge), not 22: the farm's solids (haystack, stone wall, barn, farmhouses) close x 22 on both edges; x 29.4 is clear of every blocker, the hill and the wood in all 72 layouts.
- **CW2-T4-2.** TOWER_ARRIVE 205 s is the absolute docking time for a tower set out at TOWER_START 84 s (121 s of road); the director builds it with wave 2.
- **CW2-T4-3.** One cast counts once on the tower, with the heavier of its hits (fire 2); a docked tower needs no crew (crew turned or killed after docking changes nothing); a wreck stops the unbar for good and leaves the load stationed on the wall for the director.
- **CW2-T4-4.** The tower's load is stationed, never pathed (wall is solid); an unbar counts a figure only if alive and not fled, frightened or confused; fewer than 3 pauses the count (tag "UNBAR HELD n").
- **CW2-T4-5.** The catapult's first stone lands CATAPULT_EVERY after it is emplaced; a stone under its shadow is committed unless the catapult is wrecked or the battle ends; no target holds the countdown at the warning mark ("CATAPULT - HOLDS"). Catapult pace 0.7 u/s (in place about 23 s after setting out on a 16-unit road; tune).

## Crusade War 2, Task 7: the Deploy panel

- **CW2-T7a.** The panel's finished signal is `deployed(d)`, not `ready` (Node already has a `ready` signal); `changed(d)` is as planned.
- **CW2-T7b.** W is the oil pot key and also a pan key, so while the panel is up the arrow keys pan and WASD do not (the pan resumes with the clock).
- **CW2-T7c.** A night with no god slot (`works_faith == -1`) opens no panel at all (the plan's "no slot pays nothing" read as "no deploy"); the panel itself also shows works free if ever given -1.
- **CW2-T7d.** The deploy keeps `_intro_left` up (intro time: nothing steps, the clock stays stopped); the camera glides over the chosen position's line, and a pan by the player lets the glide go.
- **CW2-T7e.** Ghost list format (director's `deploy_ghosts()`): {kind: row|ring|line|pot, a, b | at, r, faint, foe, label}; built by `CrusadeDeploy.ghosts_for(field, choice)`.
- **CW2-T7f.** A dock is at most 22% of the screen's width; the town name plate over the gate is hidden during the deploy.

## Crusade War 2, Task 8: World Map, Prepare, Info and Results words

- **CW2-T8a.** A crusade town's map plate grows upward one row per extra row, capped at a top of 239 (Aldermere's click area ends at 238); the content hangs from the plate's bottom.
- **CW2-T8b.** Halcyon's level ("2nd crusade") is written beside the town's name on the plate; the plate's rows are the tool (a pair is shortened to a list when too wide), the state, veterans and banners, the cost of a fall, and the pay.
- **CW2-T8c.** Prepare's BATTLE row gives way to BRINGS (the ram is its first word) and COST is added; a crusade briefing has a one-line hint so the rows clear it.
- **CW2-T8d.** The hub's marks line is drawn in small text under its crusade line; with four or more lines the stack starts higher and steps by 13.
- **CW2-T8e.** The works card shows whenever `works_faith >= 0` (a god slot); its spot key is answered by the director in Task 7.

## Crusade War 2, Task 9: banners on the town walls, relics in the Chamber

- **CW2-T9a.** Relics are 16x16 in the Chamber (the room draws 2 px per unit, so 32 would be twice as fine as the painting and 64 wide); the niche holds six in 2 columns x 3 rows. Filled from the sill up.
- **CW2-T9b.** A banner's decor node sorts SORT_NUDGE (20 px) lower than its ground point (drawing unchanged), because wall pieces' sort point is their front corner.
- **CW2-T9c.** Banner cloth order by spot: whole, torn, whole, scorched, whole, torn (one banner reads whole).

## Crusade War 2, Task 11: art

- **CW2-T11a (art review).** The art lane's sheets were judged against spec §10's bar (`.superpowers/sdd/2026-12-16-cw2/art/00_quality_bar.md`; sheets 01-06 beside it); the tower and catapult are object sheets in the 48 px war atlas drawn like the ram, the riders are 9-frame clips (frame 0 dropped), the works are War Field atlas cells; banners and relics came in with Task 9.

## Crusade War 2, Task 12: sounds, bench, launchers and the gate (2026-12-17)
- **CW2-T12a (the tools' sounds).** Seven one-shot kinds in `WarSound` (`CW2`): TOWER_LEAVES (`giant_step`, -6 dB, once as the tower leaves camp), TOWER_DOCKS (`collapse_timber`, +2), UNBAR (`cg_shut`, -3), CATAPULT_THROW (`jg_windup`, -4, at the stone's release), STONE_LANDS (`collapse_stone`, +1), RIDERS_HORN (`town_horn`, +2, at the 8 s telegraph) and RIDERS_HOOVES (`msn_knights`, once as the riders enter at the charge). Existing `Sfx.CATALOG` cues only; none loops; no march drum, no march loop, no rolling bed for the engines (the user disliked the soldiers' march). `test_war_sound` checks each kind maps to an existing non-loop cue.
- **CW2-T12b (the bench).** `--bench` on the crusade now reads `--muster=capital`, `--crusade-level=N` (Mission) and `--bench-works` (every work laid: one stakes, two oil pots, the barricade, at the gate). Bench rows are judged on the median of runs when one run shows a 1% low just under 60 fps: the DAY rows swing (one of three runs of the same row read 56 fps, the other two 69 and 90).
- **CW2-T12c (the play launchers).** `--play=crusade` takes `--crusade-level=N` (the dev muster at Halcyon's level N) and `--faith=N` (a purse so the Deploy panel opens; there is no god slot, so nothing is paid or saved). `Play - Crusade Deploy.bat` uses `--show=crusade-deploy` (a real slot on user://test_show*.cfg: veterans, banners, Faith paid on Ready).
- **CW2-T12d (the CI judge from refs).** `gate.sh --from-refs` looks a none run up without its `--god` first (the crusade's none rows keep `--dev-tree`), then without `--dev-tree` as before. Only seed 1 has a reference row for the new sets, so the CI judge reads seed 1 of them.
- **CW2-T12e (user answers to spec section 14, 2026-12-16).** Q1, Q2: one tool per crusade, then a rotating pair, never all three. Q3: a lost crusade still raises Halcyon's level. Q4: one believer per fallen figure on a win, which may drop the town under 90% (the next crusade then waits until the town is back to 90%). Q5: works last one battle only.
- **CW2-T12f (suite part timeout).** `run_suite_parallel.sh` stops a part after 3600 s, not 1800: part 5 runs longer than 30 minutes on this machine (the base branch too), and the old cap killed it with no result line.

## Crusade War 2, review fixes (2026-12-18)
- **CW2-R1 (the gate's countdown).** The gate falls on the director's shared `_gate` count, which the ram's strikes and the tower's unbar both lower; the strip's "The gate falls" and the bar's gate read that count (`_gate * RAM_STRIKE`), never the ram's own, so after an unbar the clock shows the time that is left.
- **CW2-R2 (the stone's shadow).** A stone's shadow is held while its catapult still has a stone to throw (`aim() != INF`): each step the director lifts the shadow's end to `now + next_in`, so a frozen catapult, whose countdown waits, keeps its shadow, and it is taken off the moment the stone lands. No stone falls unshadowed.
- **CW2-R3 (a block's last member, turned).** When a block is down to one member (a plain squad that is still the block's) and that member is turned, the block's road and start are dropped and the block is dissolved, so our turned squad does not walk Halcyon's road.
- **CW2-R4 (idle crews).** The crew of a wrecked catapult, and the crew of a tower wrecked after it landed, stop being passive and guarded and charge to our line as the footmen do (the load on the wall stays put, CW2-T4-3).
- **CW2-R5 (works refused at the clock).** If the Faith falls short when the clock starts, the works come down (`Mission.works_refused` / `CrusadeDirector.refuse_works`), the position stands, the night's report names a price of 0, and the banner says NOT ENOUGH FAITH: THE WORKS ARE NOT LAID.
- **CW2-R6 (pace holds).** A squad turned inside the stakes or the ford loses Halcyon's works' pace hold on every figure.
- **CW2-R7 (veterans after the fallen).** A won crusade takes the fallen's cost first and keeps the veterans after, so the veterans' cap reads the believers that are left.
- **CW2-R8 (works in Results).** Results say "Works: -N Faith" whenever works were paid, on a win, a loss and a forfeit. The slot saves the price paid at the clock (`in_night_works`, cleared with the night) so a forfeit can tell it.
- **CW2-R9 (take_left).** `WarBattalion.take_left` returns at once when nobody has left (no allocation per block per frame).
- **CW2-R10 (crews and the rings).** Spec 0 holds for the tools' crews: a tool crewman who comes out of camp, or is pulled fresh from a footman squad, is set the short way off any living War Priest or Standard Bearer until he stands more than 3.2 from all of them (`RING_APART`).

## Crusade War 3

- **CW3-3 (rank-1 lean).** In a held line the front rank fights with the side's leash (ours 0.5, Halcyon 0.8); rank 1 may engage with a leash of `REAR_LEAN` 0.25; deeper ranks wait in slot and step up (file first).
- **CW3-9 (veterans).** `VET_FRONT` is 0.3 (was 1.8): the veterans are the front rank's centre, half a step before the spears. A foe at contact is then still in reach of the line's ends.
- **CW3-10 (flank guard).** The charge brawlers are two half-squads, one behind each end of the line (0.85 of the brawlers' span), with `loose_leash` `FLANK_REACH` 5.0.
- **CW3-T1 (standing dress).** A halted lead (under 0.05 u/s) lets figures dress at `DRESS_CAP` x march, never under `DRESS_MIN`, so a line forms in seconds. `LONE_DIGEST` re-pinned.
- **CW3-T2 (leash and blows).** A figure with a leash does not turn on its attacker by itself (`hurt()`); the leash decides who fights. Plain `hold_line` squads are locked like anchored ones.
- **CW3-T3 (contact).** Halcyon's foot halts `CONTACT_GAP` 0.9 before our front rank (`VET_FRONT` + gap when veterans stand). The old `back` key of the pikes and `WarDeploy.host_target` are stale.
- **CW3-16 (archers on the wall).** Every F2 figure stands on `WarWallWalk.slots()` from the start at every position, in two perched squads (north, south of the gate); the first n slots fill front rank first, nearest the gate first, north and south in turn (ten archers: five a side). `F2:shoot` left `WarBattalion.GROUPED`; the deploy rows place the footmen only (`anchors.archers` is the walk's middle, `archers_span` its half length, never a row). A figure on the walk is set down (`wrap_to`, `hold_ground`), drawn `deck_h` up at `z_index` 1, and is `braced`: a blow does not shove him (the wall is solid to the grid, a shove would walk him off the walk).
- **CW3-17 (wall archers' reach and aim).** `WALL_REACH_BONUS` 3.0 at every position (reach 10), applied at spawn and again by every `_stand_at`. `_prefer_wall_archer` ranks the tower's landed load 0, a crossbowman 1, a rider or knight 2, the rest 3 (the old fighter ranking within each); engine crews stay skipped.
- **CW3-19 (the hill).** `HILL_LINE` (9, -12.6), the hill's south crest; `HILL_ARCHERS`, `HILL_REACH` and `UPHILL_BOLT` are gone; `uphill_blow` 0.75 cuts every Halcyon blow at a figure on the hill, `uphill_pace` 0.7 stays. Words: the spec's "Hold the crest ... strike weaker" names two powers to `MissionVerbs` (hold, strike), so the card reads "Stand on the crest: foes climb slowly and fight weaker uphill."
- **CW3-20 (the tower on the wall).** When the tower docks, `WarWallWalk.give_way` moves the archers near the dock along the walk (the director's glide at `DECK_PACE`, the walk clip shown through `walk_anim_until`). The landed load and the archers trade blows from the director's look: each strikes the nearest figure of the other side within `DECK_REACH` at his own swing time for his squad's blow (`WarSquad.blow_of`), `hurt(blow, null)`, no path, no Person fight. The load's figures are `braced` too (`WarTower.station`).
- **CW3-21 (the catapult's rota).** `WarCatapult.wall_turn()` is true on the 1st, 3rd, ... stone aimed (`_aimed`, counted when a stone is aimed, never when the provider is only asked). On a wall turn the stone goes to the side with most living archers within `CATAPULT_REACH` (north on a tie), at the archer nearest the middle of that side's archers; with no archer in reach the stone keeps CW2's largest block. A stone on the walk hurts every figure up there within `STONE_R`, both sides (the landed load as well as the archers), and nobody on the ground below. Banner "THE CATAPULT TURNS ON THE WALL" the first time.
- **CW3-22 (crossbows at the gate).** At the gate each crossbow squad of a block (or the one squad) walks to a `FLANK_SHOT` stand when the block reaches its last waypoint: the first to the north stand, the last to the south, a single squad to the nearer, a second at the same stand one pace behind; they leave the block (`release`) and shoot there (`_prefer_crossbow`: the wall archers first, then the figures at the line's ends). A bolt at a figure on the walk keeps `WALL_COVER` 0.6 (every position; blades are not cut). At the ford and the hill nothing changes (7 before the line).
- **CW3-23 (riders and knights).** The riders ride at our Prophet while he lives, then at the rear rank's figure nearest them; the knights at the ford and the hill charge a goal read each look: the rear-rank figure of our line nearest the squad. The knights at the gate charge as before. `_archer_centre` now means the middle of the wall archers.
- **CW3-24 (the walk clip).** The director's glide along the wall walk shows the walk clip every frame (`Person.show_walk(WarTower.WALK_SHOW)`), as the tower's ramp does.
- **CW3-T6 (shots from the wall).** `WarShots.add` takes two optional lifts (`up_from`, `up_to`, screen pixels): a shot from or at a figure on the walk starts or ends `deck_h` up; a stone aimed at the walk ends there. Neutral 0 for every ground shot.
- **CW-W8 on the wall (CW3 task 3 fix).** A frenzy death of ours was spared only when the kill kind was not `frenzy`; a hound's bite (`hurt_from`), a maddened friend's blow, and a power's own frenzy kill (the Grave Tide slam) all use `frenzy`, so they killed wall archers (Passage `houndgate`: 6). `spares_from_god` now spares a `frenzy` death unless Halcyon's own figure dealt it (`Person.blow_side`, set only while `hurt()` hands the death on) or it is his stone or deck blow (`CrusadeDirector._weapon_blow`). It reads the figure, not the place, so every figure of our host is spared by every power, perched or not.
- **CW3-24b (slots 0.4 outward, not applied).** `FRONT_X`/`BACK_X` are the siege tower's load numbers (`WarTower.SLOT_XS`); moving the archers alone breaks the load and archer parity and many pinned tests, and the captures read well with the clearance as it is. Left as is.
- **CW3-T8a (named veterans in the line).** The named are the first figures of the veterans' squad (its first slots are the front rank's centre, highest rank in the middle, then kills, then id); every named veteran fights as an F4 veteran, even one who earned his name as an archer or a spearman (the list stores no unit, and veterans fight as F4). No health, blow or pace changes: a name is a marker, not a stat.
- **CW3-T8b (the marker).** Pips and the pennant are drawn in the figure's own body (`Person.rank_pips`, `vet_colour`, `_draw_rank`), not in `WarMarks`: the marks layer lies under every figure, so a pip over a head would be covered by the rank behind. No node, no ring or pennant is added to the marks (a test counts both). Gold pips (3 px each) in a dark bar over the head, a thin god-colour pennant at his shoulder with its flag at head height, unlit so they read at night.
- **CW3-27a (kill credit).** Each squad notes at every look which foe each of its fighting figures was on; at the next look a foe that is dead or freed is credited to the lowest slot of the figures that were on him in that squad. `WarSquad.kill_ledger` (shared by all our squads) makes it once over the whole host; two squads on one foe: the first look to see him dead credits him. Any death counts, a power's too (the cause is not read), as the ruling says. The tally is kept per template slot, so a fallen figure keeps his count and `kills_report()` lists everyone.
- **CW3-29a (the fall).** A named veteran's death is seen by his squad's look: one banner "<NAME> FALLS" and the `horn` cue, once, and his id in the report's `named_fell`. `named_fell()` also adds a named figure dead but not yet seen by a look (the battle's last quarter second), so the report hides no loss.
- **CW3-T8c (Deploy).** The dock lists each named veteran on two lines: the pips squares then the name, then "K kills, B battles" under it (dim) and "They hold the centre."; the rank title is left to Prepare's NAMED row, Results and the pips (title, kills and battles do not fit one 130 px line). Every name the lists can make fits beside the pips (tested). Prepare's row NAMED is one line, the highest rank's name and " +N" when it fits (the plate was already full to the hint line: a ninth row, the rows a pixel closer, and IF WON now says "veterans up to N", a line shorter than "survivors kept up to N").
- **CW3-T8d (Results).** Won: "Fell: <name> (K kills, B battles)", "Named: <name> (K kills)", "Rises to <title>: <name>", "<title> <name>: N kills this battle" for the other survivors, and "No longer named (no veteran's place): <name>" for each name `Conquest.name_veterans` released (the town kept fewer veterans than named: `result.crusade.named_released`). Lost: "Lost with the veterans: <name> (K kills, B battles)" each. `name_veterans` rows gained `battle` (this battle's kills).
- **CW3-T8e (HUD strip not built).** The spec's HUD strip of living named veterans under OUR PROPHET is not drawn: the only HUD vehicle is a labelled map tag over each head, and five name plates over the front rank cover the fight (the marker rule). The director offers `named_living()` for a later strip.

### Crusade War 3, Task 9 (commanders in battle)
- CW3-T9a: a temperament is read once at `_begin` (`WarCommander.plan`); Marshal = CW2/CW3 battle (every knob equals the base; no commander banner, tag or escort).
- CW3-T9b: Zealot: wave 2 and its horn 14 s early (70 s, horn 62 s, its own banner), foot blocks end their road at CHARGE and press on arrival, knights charge to the line (halt 0), flagellants set out first in each wave, push after 10 s; "EARLY CHARGE n" counts 10..1 on each block in camp.
- CW3-T9c: Siege-master: the first footman block of wave 1 guards the ram, the first pike block of wave 2 the tower (else the catapult), GUARD ring 2.5 beside the engine; other foot blocks halt 9 before the front rank until the ram's first blow, the tower's dock, the catapult's second stone, or 30 s after the first block halted; stones fall on the wall every throw; crossbows take flank stands at every position (a pace past the line's end away from the gate). "ESCORT" and "SIEGE HOLDS n" tags.
- CW3-T9d: Hunter: knights, riders and flagellants run for our Prophet, then our named veterans by rank, then CW2's targets; crossbows rank them before anyone (-1); the Champion's guard joins at wave 3 with a banner; "HUNTERS - OUR PROPHET / A <RANK>" tag. Until Task 8 names the figures, the named list is paired with the first living figures of the veterans' squad.

### Crusade War 3, Task 11 (routes, gate sets and references)
- CW3-T11a: the Hunter's quarry is the named figures themselves (`_named_at`, Task 8), so the HUNTERS tag shows the veteran's own name (upper case), not a stand-in rank word; a named veteran with no figure in the line is skipped.
- CW3-T11b: gate sets: `cmd:zealot` (level 1), `cmd:siege` (level 5), `cmd:hunter` (level 4, six veterans, three named) on the type's scripted deploy; `wall:2`, `wall:3` (the gate with the type's works); `--bar` default 3 (gate.sh `--wins=`), `--bar=2` reproduces CW2's judge; the base set prints `drift=<median-177>` and fails past MEDIAN_DRIFT 15. Saved keys `alt.auto.cmd-<id>.lv<N>`, `alt.gate.wall.lv<N>`.
- CW3-T11c: Passage lifts a mark only when at most LIFT_LONE (2) of Halcyon's stand within the beam of him, and never a knot with the Champion in it. Trace: the lift of a crowded bearer set about nine of Halcyon's down in our spears in the first seconds (ford seed 3 lost 79 -> 0 spirit by t=50; hill seeds 2 and 3 lost to the same). A lone mark is still set down in our spears.
- CW3-T11d: Ruin (and every policy using `front_work`) strikes the foremost footman every 10 s (the killing power recharges in 10 s) and, once wave 3 has come and the Champion is dead, keeps striking to the end; before, the policy fell silent after the Champion (spirit left at 0.5 never reached empty: ruin hill 0/3 by dawn, ford seed 2).
- CW3-T11e: Decree holds the ram's crew only from RAM_HOLD_FROM (130 s): the ram reaches the gate at 200 s, so the early holds (3 held) cost the amber that would hold 20-28 of the host (ford seed 2 lost; 3/3 with ours at 82-100 spirit).
- CW3-T11f: Death fells the Champion before it marks the tools' crews (his death is 40 of Halcyon's spirit) and, while our spirit is under RAISE_BELOW (55), raises the fallen before it marks footmen (a risen footman's kills are the line's; a god's mark is worth half, `GOD_KILL_GIVES`). Raising on a healthy line made ford, level 2 and the Zealot's runs lose by the gate, so it is conditional.
- CW3-T11g: test helpers: `test_crusade_tools._wreck_ram` lets the ram's clock pass between blows (BLOW_GAP), `test_crusade_routes._answers` clears the sanctum's rings (the priests' rings held casts at the wall off).
- CW3-T11h: Death's remaining cells below 3/3 (level 3, 5, 6, Siege-master, Hunter) and Passage against the Zealot seed 3 stay open with the numbers in the Task 11 report; no Halcyon number was touched.
- CW3-T11i: the crusade_lv5_death_play_1 flip (won -> lost, gate) came from CW3 Task 3 (b7f128a7, archers on the wall walk, hill crest): bisect at level 5 seed 1 won on 38f20bc9, fb03655f, 0cd2c914, bd8523d4 and lost identically from b7f128a7 to ad754648. Not the Death policy (the 0c4f0d10 policy lost it too). The hill is now the weakest place for Death; the scripted Death deploy stands at the gate (Death 15/15 cells at the gate in the cell test, ford lost two level 5 runs).
- CW3-T11j: scripted deploys of Death and Passage move to the gate (the table, not Halcyon): Passage against the Zealot seed 3 won with 89 spirit at the gate (lost at the ford and the hill); explicit `--deploy=ford|hill` sets still run their own position.

### Crusade War 3, spec section 14 (the design rulings, as binding text; 2026-12-18)
Ruling: CW3-1 - (user) Foot squads march at the steady pace of today and charge at 1.2x only for the last 6 units; mounted figures (knights, the Champion, riders) gallop at 1.6x; overrides the charge pace in CW-P20 and CW-P16's push.
Ruling: CW3-2 - Every War Field figure's speed is capped through a neutral Person.speed_cap set by its squad: dressing at 1.15x its lead, fighting at its squad's march speed, crews at 1.25x their engine, a rout at 1.3x the march; a power's panic is not capped.
Ruling: CW3-3 - (user) Our footmen hold one shield line: the front rank fights, the spears' second rank strikes from its slots, every rank behind waits; overrides CW-L2's "a foe at a rear figure's blade draws him out" for our line.
Ruling: CW3-4 - A fighter on the War Field is leashed to his slot (ours 0.5, Halcyon's 0.8, loose units 1.2) and never chases beyond it.
Ruling: CW3-5 - A hole in the front rank is filled by the man behind it in the same file first; with no rear left the line shortens from its ends.
Ruling: CW3-6 - A pressed front file bends back up to 1.2 and eases forward when the pressure goes; bend moves slots only, no fight number.
Ruling: CW3-7 - (user) A broken line is a visible event: a member squad that breaks (CW-L5) raises "THE LINE BREAKS ON THE LEFT/IN THE CENTRE/ON THE RIGHT", a cue and a shake; the block closes up; a rallied member stands behind the block's end and does not rejoin.
Ruling: CW3-8 - Halcyon's foot ends every march and charge in line with its front rank 0.9 before ours and holds there under PRESS; overrides the CW-P20 push's end point (it no longer aims inside our line).
Ruling: CW3-9 - Our veterans are the centre of the front rank; overrides CW-L6's "a shield rank before the spear line".
Ruling: CW3-10 - Our brawlers are the line's flank guard, two halves behind its ends, going out only at a foe within 5 of their post; overrides CW-P10's brawler stage and CW-P14's BRAWL_REACH run-out.
Ruling: CW3-11 - (user) The ground is textured from PixelLab isometric floor tiles assembled into seamless screen-space swatches and painted in the one bake by a shader over a CPU zone map; the CW2 palette painting is the fallback when no swatch file exists.
Ruling: CW3-12 - The stream's water scrolls in one overlay quad (one draw); the ford and the baked water under it stay still.
Ruling: CW3-13 - (user) The field's dressing is baked (flat litter), low (one layer under every figure, no blocker) or tall (sorted, a WalkGrid blocker off the battle lane), within the budgets 600 / 160 / 24; a piece that fails a clearance is dropped, never a road or a layout moved.
Ruling: CW3-14 - New dressing set names draw through stand-ins from the existing atlas until their art lands.
Ruling: CW3-15 - The town's name plate sits on the gatehouse lintel (30 px up, 76 x 14), sorted with the gate.
Ruling: CW3-16 - (user) Every archer of ours stands on the wall walk beside and above the gate at every deploy position; archers form no block; overrides CW2-1 for our archers, CW-P5, CW-P8's archer rank and CW-L9's archer line.
Ruling: CW3-17 - The wall walk is WarWallWalk's slots (x 36.2 and 36.9, y +-3 to +-11 step 1, clear of the wall towers), drawn 72 px up; its figures are set down, never pathed; moves along it are the director's glide.
Ruling: CW3-18 - Wall archers reach 3.0 farther and shoot a landed load, crossbows, riders and knights before the line's contact; engine crews stay skipped (CW-P7, CW2-T6d).
Ruling: CW3-19 - (my call) Deploy positions place the footmen only; HILL's line stands on the hill's south crest at (9, -12.6) where every Halcyon blow at a figure on the hill keeps 0.75 and climbing keeps 0.7; HILL_ARCHERS and HILL_REACH are gone; overrides CW2-6's hill row.
Ruling: CW3-20 - (user) A docked tower makes the archers near its dock give way along the walk; its landed load and the archers next to it trade blows on the walk (director-run, reach 1.1).
Ruling: CW3-21 - (user) While archers stand on the walk in its reach, every second stone (the first included) falls on the wall side with the most archers; overrides CW2-20's target and CW2-T6h.
Ruling: CW3-22 - (user) At the gate Halcyon's crossbows split to two flank stands at (31.5, +-12.8) and shoot the wall archers first; a bolt at a figure on the walk keeps 0.6.
Ruling: CW3-23 - The riders ride at our Prophet, then the rear of our line's nearer end, then our nearest block; the knights at the ford and the hill charge the line's nearer end; overrides CW2-21's archer target and CW2-T5c's knights clause.
Ruling: CW3-24 - A figure moved by a director's glide (the ramp, the wall walk) shows its walk clip through a neutral Person.walk_anim_until.
Ruling: CW3-25 - Passage reaches 3/3 at the ford, the hill and level 7 through its scripted policy only (no number, no deploy cell unless the trace names the deploy).
Ruling: CW3-26 - (user) Up to five veterans of a town are named; names are derived from the slot's seed, the town and an id, never stored; rank pips come from battles and kills.
Ruling: CW3-27 - A kill is credited to the figure of ours that was on the foe at the last look before he fell (the lower slot if two were); arrows count the same.
Ruling: CW3-28 - A survivor with 3 or more kills earns a free name at a won crusade, most kills first; at least three are named when the town keeps three veterans; new names come out of the veteran count.
Ruling: CW3-29 - (user) A named veteran who falls is gone for good: a banner names him in battle and Results list him; a lost or abandoned crusade loses every named veteran with the veterans and Results name them.
Ruling: CW3-30 - New GodSlot keys `named` and `named_serial` load empty from old saves, drop unknown towns, keep ids unique, clamp kills and battles, and never hold more named than veterans; no version bump.
Ruling: CW3-31 - (user, extended) Halcyon's commander is a Marshal (CW2's battle), a Zealot, a Siege-master or a Hunter; a temperament changes orders, targets and stage times only, never a figure's numbers or a morale weight.
Ruling: CW3-32 - The first crusade at a town is led by a Marshal; each later one by one of the three temperaments other than the last, picked by a fixed hash of the seed, the town and the crusade count; never twice in a row; no saved key.
Ruling: CW3-33 - The level still decides what Halcyon brings (CW2-17, CW2-18); the temperament decides how it is used and never adds or removes a tool.
Ruling: CW3-34 - The Hunter hunts our leaders (the Prophet, then the named veterans by rank) with his knights, riders and vanguard, and his guard joins the hunt at wave 3.
Ruling: CW3-35 - The Siege-master's host waits at 9 before our line until an engine strikes or 30 s pass, then pushes as CW-P20 says; his escorts walk with the ram and the tower.
Ruling: CW3-36 - The Zealot's wave 2 leaves 14 s early (its telegraph with it), his blocks do not halt short, his push waits 10 s.
Ruling: CW3-37 - Gate sets add cmd:zealot (level 1), cmd:siege (level 5), cmd:hunter (level 4, six veterans, three named) on the type's scripted deploy, and wall:2, wall:3 (the gate with the type's works); every type must win 3/3 in every set (raised from 2/3); the base set's median must also stay within 15 s of 177.
Ruling: CW3-38 - All 101 crusade reference rows are re-recorded once after the last battle-changing task; 35 new rows (seed 1 of each new case) make 136.

### Crusade War 3, Task 12 (art)
- CW3-T12a: variants are shader slots and atlas entries, not more terrain ids (zone map unchanged); meadow and hill pick their variant per 6x6-cell block, 50/50; `water_flow` scrolls at alpha x0.55 in the one water mesh.
- CW3-T12b: marks at or past the wall (catapult shadows, deploy ghosts) draw in a child WallOver, lifted by `WarWallWalk.WALK_H`, so they sit where the archers stand.
- CW3-T12c: the ford swatch is recoloured to the stream blue and its two ends feather into the water (vertex alpha, dither within 4 cells of the stream); one draw.

### Crusade War 3, Task 13 (sounds, bench, launchers, gate)
- CW3-T13a (sounds): two new one-shot kinds in `WarSound`, both existing catalog cues, neither a loop: `NAMED_FALLS` (`msn_standard`, -3 dB) at a named veteran's fall (it used the plain `HORN`), `COMMANDER_HORN` (`town_horn`, +3 dB) at the Zealot's early wave telegraph (other commanders keep `HORN`). `LINE_BREAKS` (`msn_dismay`, -2 dB, Task 2) stays. No march drum, no march loop, no Sonniss file. `WarSound.CUES` holds 26 kinds; the old test pin (23) was already stale and failed on the branch before this task.
- CW3-T13b (launchers): `--play=crusade` also takes `--commander=<id>`, `--veterans=N` and `--named=K` (the bench's flags, same dev muster and named table), so the Zealot, Siege and Hunter launchers need no show fixture. Six launchers in `Desktop\KAK Test Builds` (Line, Wall, Zealot, Siege, Hunter, Named Results) on `user://test_play.cfg` / `test_show*.cfg`.
