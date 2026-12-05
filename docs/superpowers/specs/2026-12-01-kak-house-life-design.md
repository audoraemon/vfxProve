# KAK House Life: show who is inside (design)

Date: 2026-12-01. Branch `feat/house-life` (from feat/Develop-Main ec301ab2). Source: the user's Discord idea "People in the house"
(#ideas, 2026-11-30) and the chat that followed (decisions in section 12).

## 1. Goal

Let the player read, without numbers, which houses have people inside and how many: lit windows count the people, chimney
smoke says someone is home, an empty house shows no sign of people. Around that, the houses tell their family's story (dead,
fled, frightened, trapped), and the town never looks dead by day.

Success: in the DAY and NIGHT looks, a player can point at a house and say "empty", "a few" or "full" and be right; each
state in section 4 shows in captures the user approves; CURRENT is unchanged (every exact reference holds); the suite, FLOW
and the mission gates pass; no frame-time loss beyond section 10's budget.

## 2. Scope

- **Buildings:** dwellings and shelters only, this round.
  - A dwelling is a house a family lives in. In Aldermere that means `role == &"house"`, `kind == HOUSE` and `art_tag in [&"", &"townhouse"]` (`ruin_wish.gd:27`). In the Capital it means the `CapitalPlots.HOMES` sets.
  - A shelter is a building `ShelterManager.is_shelter()` accepts: the temple, barracks, tavern, workshop and townhouse.
- **Looks:** DAY and NIGHT only, like every Visual Upgrade change. CURRENT stays exactly as it is, including its smoke on every house and its random windows, so the exact references recorded in CURRENT do not move.
- **Not this round:** other buildings (granary, smithy, mill and the rest); painted shutters (they need new art for every set, see section 11).

## 3. Who lives where, and who is inside

A new `HouseRegistry` (RefCounted, built by Town after the crowd) is the one place that answers both questions.

**Residents.** Each citizen with a `profile.home` gets the dwelling nearest that point, within 2 units, as their house.
- Aldermere's home point stands in front of the house its family was dealt (`crowd.gd:688`), so this always finds that house.
- The Capital's home anchors get the nearest `HOMES` set.
- Farmers keep their barn, which is not a dwelling, so they have no house here.
- This is computed once at build time with no random roll. Missions that make people (visitors, refugees) add them as they arrive.

**Inside count** of a building:
- shelter occupants (`crowd.shelters.occupants(s)`);
- plus its residents with `night_indoors`;
- plus its residents with `home_sick` who are at home;
- plus its residents resting indoors (section 3a).

Trapped people are not counted as inside; they show as dust (section 5.2).

**Capacity** is the scale for "full":
- a dwelling: its number of residents, at least 1;
- a shelter: `ShelterManager.capacity(s)`.

### 3a. Resting indoors (the one gameplay change)

Today a citizen "at home" stands outdoors at the door point for the length of the stay (`RoutineManager`, 10-30 s, longer at
night). New, in DAY and NIGHT only:
- **Who goes in:** a calm citizen who arrives home for a stay walks through the door and is hidden, the same way as `night_indoors` (`inside`, out of the field, out of reach of every effect that does not reach indoors).
  - This is a new flag, `rest_indoors`, so existing `inside` guards keep their meaning.
  - Eligibility is `NightRules.eligible()`: only ordinary, calm, unreserved people, never one a director holds or calls busy.
  - A share `REST_INSIDE = 0.6` of home stays go in. The others stand at the door as today, so streets stay busy.
  - The roll is hashed from the person and the stay count, not drawn from the crowd's random numbers.
- **When they come out:**
  - when the stay ends, through the door;
  - at once when fright lands within `ShelterManager.CLEAR_REACH` of the house, when the alarm reaches EVACUATION, or when the house burns or drops under `ShelterManager.FLUSH_HP`. They come out running, like a shelter's flush.
- **If the house collapses:** the same rule as a shelter. Those inside die or are trapped under the rubble for the rescue squads.
  - This makes a full house a real target, which is why the signals matter.
  - Ruling: same as shelters, for one rule across the game. If wrong, the cost is one constant (`REST_COLLAPSE_KILLS`) and a refs pass.
- **Switch:** `HouseLife.rest_indoors` (static, default on). Off, the routine behaves exactly as today in every look.

## 4. What each state shows

`lit = 0` when nobody is inside; otherwise `lit = max(1, ceil(slots * inside / capacity))`, where `slots` is the number of
separate windows the building has (section 6).

| State | Windows | Chimney | Door and ground |
|---|---|---|---|
| Empty | all dark | no smoke | shut; no glow |
| A few (1-2, or under a third) | `lit` windows | thin plume (2 puffs) | night: a small glow at the door |
| About half | `lit` windows | normal plume | night: window pools on the ground in front |
| Full (`inside >= capacity`) | all windows | thick plume (tall puffs) | as half, plus a shadow crosses a lit window every 6-12 s |

- **Day:** the windows show only faintly in sunlight, at 60% of their night strength (35% read as no light at all in review, 2026-12-03). Smoke and the door carry the signal.
- **Night:** the windows and their pools on the ground carry it. TownPools' pool alpha scales with `lit / slots` and is 0 when the house is empty.
- **Door:** when someone goes in or out, the door opens for 0.6 s. At night it shows a wedge of light on the street; by day, a dark gap.
  - The door point is the house's front centre, the same point as the residents' home.
  - A procedural house has a plank door. On a sprite house, the opening is drawn as a dark slit on the front wall, at the base.

## 5. Story states (all requested)

1. **Frightened in a shelter.** While any shelter occupant is frightened (not calm), its lit windows flicker faster: the shader's flicker rate is doubled and its amplitude raised. The flicker never goes faster than 3 changes a second.
2. **Trapped under rubble.** A ruin with `crowd.rescue.trapped_at(s) > 0` sends up a small dust puff from a random point of its footprint every 1.5-2.5 s, plus a faint knock (section 8). It stops when the last one is rescued or dies.
3. **Full cathedral.** At 75% of capacity or more, the temple's windows are all lit and boosted (`window_boost` up), so it glows. It marks the target.
4. **A family that died.** When every resident of a dwelling is dead and at least one died in this mission, the house goes dark for good:
   - no light, no smoke, no ambient life, no dog;
   - the door is left ajar: a black slit 4 px wide and 10 px tall at the front centre, never animated (sized to read at zoom 0.5,
     where it is 2 screen px; review 2026-12-03: the first 1 px slit could not be told from an empty house).
   It stays dark even if strangers shelter there; shelters are a different list.
5. **A family that fled.** When every living resident has escaped the town (`crowd.escaped`), the house shows:
   - the door wide open: a black opening 8 px wide and 11 px tall (4 screen px at zoom 0.5), and by day the light floor inside
     shows in its bottom 2 px (sandstone colours); at night the opening is black alone;
   - no light and no smoke;
   - by day, its ambient life stays (the washing still hangs).
6. **Fear at night.** When a power lands (`crowd.danger_landed`), every lived-in house within the danger's radius plus `FEAR_REACH = 6` units reacts:
   - its windows go dark for 1.5-3 s (hashed per house);
   - then one candle is lit for 2 s;
   - then the windows return to the true count, one more window every 0.5 s.
   By day, the smoke thins for the same time instead.

## 6. Windows as separate slots

- **Sprite houses:** a new `window_glow.py --slots` pass rewrites each set's glow mask.
  - It finds each window as a connected group of lit pixels, merging groups closer than 2 px.
  - It orders the groups bottom-up, then left to right. That order is stable, and the ground floor lights first.
  - It writes the slot number into the mask's red channel (`red = (k + 1) * 16 / 255`, up to 15 slots) and keeps alpha as it is. CURRENT, which reads only alpha, sees no change.
  - The shader gets a `lit_slots` int, a `fear_dark` float and a `shadow_t` float. It is still one material per sprite, so this adds no draw calls.
- **Sets without a mask:** these sets get one from `--look` (the existing look-only masks). A set where the tool finds no window gets one slot covering the whole mask. A house with no mask at all shows only smoke and the door.
- **Procedural houses:** `Structure._windows` and `HouseArt`'s windows each get a slot index. `w[3]` (lit) becomes `slot < lit` in DAY and NIGHT. CURRENT keeps its random 35%.

## 7. Day life, not tied to people

These run by day only. They keep the town alive and are never read as "someone inside". Each is drawn by code in palette
colours (ArtKit), with no new painted art. Each is picked per house by `ArtKit.hash01`, so the same house always gets the same
things.

| Thing | Where | Motion |
|---|---|---|
| Washing line | 1 in 4 dwellings, on free ground beside the house (not road, not footprint) | two posts, a line, 3 cloths swaying (2 s period, out of step) |
| Window boxes | under the lowest window slot of 1 in 3 dwellings | 3-px flower box; the flowers nod gently |
| Birds | roof ridges of any lived-in or empty dwelling | a bird lands, pecks 4-8 s, flies off; at most 6 on screen |
| Cat on the step | 1 in 6 dwellings, at the door point | sits; tail flicks; leaves when the house burns or a power lands near |

- **Dead family:** all of these stop on the house, the washing line included.
- **Fled family:** the washing line and window boxes stay. The cat and birds still come and go.

## 8. Sound

A full or half-full house near the camera plays muffled voices plus a soft hearth crackle, as a quiet loop.
- It reuses `FireSounds`' pool model: 3 voices on the nearest lived-in houses within reach of the screen centre.
- The volume follows `inside / capacity`. An empty house is silent.
- During its fear dark (section 5.6) the voices hush.

A trapped ruin plays a faint knock with each dust puff.

- **Sources:** only CC0 library sounds or synth renders, credited in `assets/audio/CREDITS.md`. Never Sonniss; the repo is public.
- **Silent** in FLOW, `--capture` and headless runs, as the music is.

## 9. The dog and the hover

**The dog at the door**
- 1 in 3 dwellings (hashed) has a dog, drawn from the existing dog breeds' sprites.
- It is a visual-only `HouseDog`, not an `Animal`, so it never enters the crowd, the field or any mission count.
- **While the family lives there,** it lies at the door point.
- **When a resident flees,** it trots after the first one, moving toward that person's position each frame at their pace, and vanishes when they escape.
- **When the family dies,** the dog is gone.
- **When a power lands near,** it runs off and comes back after 20 s.

**Hover a house** (DAY and NIGHT, when no power is being aimed):
- The mouse must rest 0.3 s on a dwelling's footprint (`battlefield.mouse_ground()`).
- The house's outline glows softly; the town already draws building outlines.
- Each living resident out in the town gets a soft ring at their feet in the same colour. Residents inside add nothing; the windows already show them.
- There are no numbers and no panel. It ends when the mouse leaves.
- It is visual only and reads nothing the player cannot already see.

## 10. Structure, switches and cost

| Unit | File | Job |
|---|---|---|
| `HouseRegistry` | `src/game/town/house_registry.gd` (new) | residents per house, inside count, capacity, the state per house (empty / few / half / full / dead / fled / fear timer), the trapped ruins; pure reads of the crowd |
| Resting indoors | `src/game/crowd/routine_manager.gd`, `person.gd` (`rest_indoors`) | section 3a |
| `HouseLife` | `src/game/town/house_life.gd` (new, one Node2D) | draws the door wedges, dust, day life and dogs; drives each house's window uniforms and the smoke level; owns the fear timers |
| Window slots | `tools/dev/ref_convert/window_glow.py --slots`, `structure_sprite.gdshader`, `structure.gd`, `house_art.gd` | section 6 |
| Smoke level | `src/game/town/chimney_smoke.gd` | per-house level 0-3 from HouseLife (DAY/NIGHT); CURRENT as today |
| Ground pools | `src/game/town/town_pools.gd` | pool alpha follows `lit / slots` |
| Sound | `src/audio/house_sounds.gd` (new) | section 8 |
| Hover | `src/game/ui/house_hover.gd` (new) | section 9 |

- **Switches:** `HouseLife.on` (static, default on; off means the DAY/NIGHT houses look as they do today) and `HouseLife.rest_indoors`. Motion stops in `--capture` and headless runs; captures still show each state.
- **Determinism:** everything visual uses its own hashes or its own RandomNumberGenerator, never the crowd's. Only section 3a changes what happens in a night.
- **Cost budget:** under 0.3 ms a frame on this machine at the default zoom, and no new draw call per house.
  - Window changes are shader uniforms.
  - Day life draws at most about 40 small shapes on screen.
  - Smoke saves its draws on empty houses.
  - A quiet-machine bench is run before landing.

## 11. Tests and checks

`tests/test_house_life.gd`:
- every Aldermere and Capital citizen with a home gets a dwelling; no dwelling is left without residents except by plan;
- the inside count for each source (a shelter, night-indoors, home-sick, resting) matches the managers;
- the lit table: 0 people gives 0 lit, 1 gives at least 1, full gives all slots;
- smoke levels 0-3 match the table;
- dead and fled families turn the house dark, with the door ajar or wide open;
- the fear timeline: dark, then one candle, then the true count;
- dogs follow a fleeing resident and are gone with a dead family;
- the hover picks a house and its living residents;
- CURRENT draws exactly as before (sprite uniforms unset, smoke on every house);
- `rest_indoors` off leaves the routine unchanged in every look.

Resting-indoors tests:
- only eligible people go in;
- they come out on fright, alarm, fire and damage;
- a collapse kills or traps them like a shelter;
- no director-reserved person ever goes in.

`window_glow.py --slots` test (Python): stable slot order, alpha unchanged, slot count per set listed for review.

Gates:
- the suite and FLOW;
- every exact reference unchanged (they run in CURRENT);
- the Aldermere digest and `crowd_check` unchanged;
- the mission gates run in DAY and NIGHT, since resting indoors can change a mission's numbers. A gate that moves is looked at before anything is tuned: fix the rule first, never the opposition.

Captures for the user before anything is committed as final art: every state in sections 4 and 5, by day and by night; the
day life; the dog leaving; the hover. Plus a short animated strip.

## 12. Decisions (the user, 2026-12-01)

1. Inside counts shelters, night stay-homes in a real house, the trapped (as dust) and routine rest at home (they walk in): yes.
2. By day, some animation always plays so the town never looks dead: yes. This is section 7, kept apart from the people signals.
3. Start with houses and shelters: yes.
4. All suggested ideas: yes. That covers the frightened-shelter flicker, the trapped dust, the full cathedral, day shutters (replaced, see below), the dead family, the fled family, fear at night, sound, the dog and the hover.

Ruling: painted shutters are left out of this round. They need new art for every set, so the door, smoke and the faint day
windows carry the day signal instead. The cost if this is wrong is one art round later, and the slots already give the shutter
positions.

## 13. Order of work

1. `HouseRegistry` and its tests (residents, counts, states).
2. Window slots: the tool pass over every set's mask, a contact sheet of slot numbers for review, the shader, and procedural windows.
3. Smoke levels and ground pools.
4. `HouseLife`: doors, fear, the dead and fled families, the frightened shelter, trapped dust, the cathedral.
5. Day life, dogs, hover.
6. Resting indoors (section 3a) behind its switch, its tests, then the mission gates in DAY and NIGHT.
7. Sound.
8. Captures and the strip to the user; tune on their word.
9. Landing: queue, suite, refs, FLOW, bench.
