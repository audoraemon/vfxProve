# KAK Tier 2 review: The Mask, The Usurper, The Trial and the collapse fix -- design

Status: design, not built. Date: 2026-12-07. Branch: `feat/tier2-review` (off Develop-Main `d677e84a`).
Sources (binding): the user's play-test decisions `.superpowers/t2review/decisions.md` (2026-12-07); the Tier 2 design
`2026-12-01-kak-tier2-missions-design.md` (§5.3-5.5); `docs/KAK_Tier2_Plan2_Rulings.md` (R1-R31); `docs/KAK_Mission_Info_Panel_Rulings.md`
(P1-P16); the mission design lessons (memory `kak-mission-design-lessons`, `kak-mission-playstyle-intent`).
Code read: `mask_director.gd`, `mask_ledger.gd`, `usurper_director.gd`, `usurper_ledger.gd`, `trial_director.gd`, `mission_director.gd`
(`_take_inside` 632, `_bring_out` 641), `shelter_manager.gd` (collapse kills 200-215), `witness_log.gd`, `mission_info.gd`,
`tools/dev/routes/god_t2/{mask,usurper}.gd`, `tools/dev/god_gate.sh`.

All numbers below are starting values for the builder to tune against the gates (§6). A number marked **(fixed)** is the user's.

## 0. Design lessons check

| Binding rule | The Mask | The Usurper | The Trial + collapse fix |
|---|---|---|---|
| **No waiting** (timed wait <= 60 s; doing nothing loses; idle <= 45 s) | Groups chat 15 s and walk 5 s per leg: a whole group is still at most 5 s at a time, and every test can be cast from 0:00. Walk-out at 3:00 + 40 s walk loses if nothing is done. | Every councillor, sworn man and rival can be acted on from 0:00. The council sits **early** (§3.4) the moment both rivals are out and three back Oren, so a fast player never waits for 4:00. Doing nothing: the 4:00 vote fails, the night is lost. | Unchanged (gate idle <= 45 s, 5D). The collapse rule adds no wait. |
| **Chain pacing** (next item <= 45 s after the last) | Four groups, two tests each, then two stops: eight or more acts over 3:00. A wrong guess pulls the walk-out in by a minute. | Sworn men (4), supporters (3), rivals (2), council: 9-10 acts; the two arrests come at 1:00 and 2:00 as fresh items. | Unchanged. |
| **Opposition is work** (spread > two Silent Doom radii) | Groups' stops >= 6.0 apart; the Eyes kept >= APART 2.4 apart on loops, the walk-out and runs; the escort shield (R4a) stays. | Sworn men >= 3.3 apart (more than two night Doom radii, 1.6 x 2) and 1.7-2.2 from their rival; arrest wardens trail as Oren's do (councillor 1.9+ from a warden). | Unchanged. |
| **No luck** | No guess can ever win: an Eye stopped while still masked warns the other (§2.4), and a warned Eye is warded against the kind that warned him (§2.5). | No random draw: arrests, guests and the vote are fixed by NightVariety lists. | A director-held person **always** dies in a collapse (no TRAPPED_SHARE roll, unlike a sheltering townsman). |
| **No hidden losses** (warn every instant loss; DO NOT KILL tags; the winning strike never also loses) | No new instant loss. A cast with a masked suspect in reach shows "HE MAY BE INNOCENT"; each cost has a banner; the walk-out is a countdown tag. A win is judged before a loss in the same step (unchanged). | New losses: the 4:00 vote (countdown tag + strip row from 0:00), fewer than three free councillors (their tags read DO NOT KILL once only three are left). Oren never goes within OREN_APART of a rival in command, even on his way to the council. | New loss: Hesta dies when the Watch House falls on her (its tag reads "HESTA INSIDE - DO NOT DESTROY" while she is in; a why-not on a cast that would bring it down). Every held person whose death loses gets the same building tag (§1.3). |
| **The bell never loses** | `MissionDef.lantern` unchanged (KIND_WATCH). | Unchanged (KIND_WATCH). | Unchanged. |
| **Clarity** (edge arrows, countdown tags, verbs-only hints/steps) | Moving groups keep their "?" tags and edge arrows; runners and the walk-out count down. New hint/step words are verbs only. | Sworn men, councillors, arrests and the council each tagged; the arrest and the vote count down. | Building tags for held people; Trial words updated (§5). |
| **Every god wins with its own T1+T2** (god_gate 6/6) | Proven routes §2.8; gate default + LAYOUTS 0-5. | Proven routes §3.7; gate default + LAYOUTS 0-3, day and night. | Gate default + LAYOUTS 0-5, day and night (re-run: the collapse fix changes the Trial). |
| **One power alone loses** (24/24) | Two kinds to unmask (R12); a guess warns and wards (§2.4-2.5); one strike never holds both Eyes. | Two rivals, two kinds (spec 5.4), unchanged. | Two categories, two kinds (T1), unchanged. |
| **Median not judged** | Printed only. | Printed only. | Printed only. |
| **Vary spots per night** | LAYOUTS x EYE_PLANS x ROLE_PLANS as now, plus LOOP_PLANS (start stop, direction). | Oren's beats as now, plus COUNCIL_PLANS (which market spots, which homes, which arrest first) and SWORN_SIDES. | Unchanged. |
| **Omens/Feud/Mask day-only** | `DAY_ONLY = true` kept. | Day and night. | Day and night. |
| **Two kinds built in; the town reacts once** | Unmasking needs a fear and a wonder; the ward is the reaction to a guess. | One replacement per rival (a sworn man), once. | One replacement per person, one rebuild, one regather (unchanged). |

## 1. The shared collapse fix (every mission)

### 1.1 The rule
Anyone a director has taken inside a structure dies, kind `&"collapse"`, at the moment that structure is destroyed -- as a townsman
sheltering there would (ShelterManager), with two differences, both for "no luck": **every** held person dies (no TRAPPED_SHARE roll,
no rescue), and a hit under half health or a fire does **not** throw him out (the director decides when he comes out).

### 1.2 How
- `MissionDirector._take_inside(p, s, within: Structure = null)`: `within` (default `s`) is the building he is held in. Callers that hide a
  person at a point but mean a building pass it: Hesta and her two escorts (the Watch House = the barracks structure at
  `Places.at(&"barracks")`), the Mask's innocents at the walk-out (the Temple structure), the Usurper's people in the Watch House (Vey,
  his men, his sworn men when shut in, jailed councillors). `s == null` and `within == null` (a rider, a Citadel gate) is held in nothing
  and never dies of a collapse.
- The base keeps `_held := {}` (instance id -> {p, s}), cleared by `_bring_out`. It listens to `crowd._env.structure_destroyed` (connected
  in `setup()`, unhooked by a base non-virtual `_unhook_collapse()` that `Rules.teardown()` and both `mission.gd` teardown calls run before
  `director.teardown()`, since 41 subclasses override `teardown()` without `super`). On a destroyed `s`: each living held person in it is
  brought out at `s`'s door (`_open_door`, else its centre) and killed `crowd._field.kill(p, &"collapse", s.center())`; the base records
  `_collapsed[id] = s`.
- Reads: `held_in(p) -> Structure`, `collapsed_in(p) -> Structure` (the building that killed him). A director that reads a cause kind
  (Trial slots, Usurper falls, Mask harm) uses `WitnessLog.structure_cause(collapsed_in(p)).kind` when `cause_of(p)` names nothing.
- Mira's House keeps its own `_enter` and `_flush` (its house is the mission's subject and already has a destroyed rule); it is not changed.

### 1.3 Warning (no hidden losses)
- Virtual `MissionDirector.loses_on_death(p) -> bool` (default false). Trial: Hesta. Each other director answers for its own DO NOT KILL
  people (Task A's audit, §6).
- Base non-virtual read `inside_tags() -> Array[MapTag]`: for each building holding a person whose death loses, a red place tag
  "`<NAME>` INSIDE - DO NOT DESTROY". The HUD appends it right after `director.tags()` (hud.gd:861).
- `MissionDirector.collapse_why(key, at) -> String` helper (verbs only): a cast whose structure damage would reach a building holding such a
  person says "SOMEONE YOU NEED IS INSIDE". Directors call it from their `why_not()` (Trial, and any audited mission with such a person).

### 1.4 What it changes (on purpose)
- Trial: bringing the Hall down on the Magistrate is a people break (its kind = the act that felled the Hall). Bringing the Watch House down
  on Hesta loses at once ("hesta"), warned by the tag.
- Usurper: Vey shut in the Watch House (Brask fell first, U2) dies with it: a rival death of the felling act's kind (accusation rules apply).
- Mask: innocents gone into the Temple die with it: each counts as an innocent killed (§2.3).
- Older missions that take people inside a building (Armoury, the AssassinateDirector family incl. Tax Collector, Crown's Bread, Exodus /
  Face Halcyon / Hide the Faithful, Heart of Faith, Heretic Hunt, Lost Lamb board, Lantern Eye, Ringers / Witness): the same rule. Any
  of their reference rows may move; each move must be explained by a held person's collapse death in that run (§6, Task A).

## 2. The Mask

### 2.1 Groups walk (decision: option A)
- Each of the six PLACES becomes a **loop of three stops** (LOOP_STOPS, one per place: the place's vetted point and two new ones). Each stop
  is a copy of today's place geometry: its three suspects stand on an arc of RING 0.95 round the stop facing its far onlooker (FAR 3.75 out
  on the stop's own facing, LOOP_FACES); a **stall** (Structure MARKET_STALL, role `&"mask_stall"`, 0.9 x 0.7) stands 1.1 behind the stop
  centre, and its **keeper** (untagged stranger) stands at the centre among them (S20's near bystander: 0.95 from each, body seen by all
  three, outside a day Doom's 0.8). The far onlooker (R20/R21) stays at that stop and keeps there.
- Vetting (a test pins each): every stop walkable, >= WALL_ROOM 1.0 inside the walls, a road to the Temple door of 16-26 u; legs between
  stops of one loop 3.0-4.5 u; every stop of a place >= 6.0 from every stop of every other place (today's closest pair is 6.08).
- Timing: CHAT_SECONDS = 15 at each stop, then the three walk the leg together in LEG_SECONDS = 5 (each member's pace set so all three
  arrive together; at most 1.0 apart while walking). A loop is 60 s.
- NightVariety: LOOP_PLANS = six entries [start stop 0/1/2] x [clockwise, counter-clockwise]; group g turns the drawn plan by g (as
  ROLE_PLANS). Drawn after the three existing picks, so the existing draws do not shift.
- Reactions (FEAR_RUN, home/stare/pass) work as now from where the member stands; afterwards each walks back to his slot at the group's
  current stop and the loop resumes when all three living members are back, or BACK_MAX = 8 s after the last reaction ended.
- R27 and R30 hold unchanged: a test counts when every living, outdoor member saw it. Walking together keeps them in one sight.

### 2.2 The mask comes off (R19 and R25 removed)
- `_shield`'s masked branch, `_shrug()` and `keeps_alive()` (Blight and Slumber passing over masked suspects) are removed. A suspect can be
  killed, lifted, held, burned and made ill like anyone.
- A sick or wounded suspect stays with his group (the director keeps him on duty; illness is not a stop and not a cost).
- R4a, the warden shield on a **running** Eye, stays exactly as now (single-target kills and lone holds turned away while a warden within
  SHIELD_R 1.0 is on guard; a strike that takes his wardens too goes through).

### 2.3 The cost of a wrong kill (the user's two costs)
- **Innocent killed** = a suspect who is not an Eye dies, or is taken out of the walls or led out of a gate (the same acts that stop an Eye).
  A wound, a burn, sickness or a hold is no cost.
- Cost 1 **(fixed)**: the first innocent killed warns both Eyes: they run at once for the Temple, each with two wardens (§2.6). Banner
  `AN INNOCENT - THE EYES ARE RUNNING` (kept).
- Cost 2 **(fixed)**: each innocent killed moves LEAVE_AT 60 s sooner (LEAVE_STEP = 60), never sooner than the clock + LEAVE_WARN = 10 s,
  so the walk-out always comes with a 10 s countdown. Banner `AN INNOCENT FALLS - THE WALK-OUT COMES SOONER`; the Temple tag reads
  `WALK-OUT IN m:ss`. The timeline's "leave" event is moved (as `_file_report` moves "report").
- Pre-cast warning: `why_not()` returns `HE MAY BE INNOCENT - THE EYES WOULD RUN` when a killing or lifting cast's reach holds a masked
  suspect -- the same words for every suspect, Eye or not (Review Focus 2). Replaces MASK_BANNER.
- See Open question 1: while cost 1 starts both runs, cost 2 changes nothing for the Eyes.

### 2.4 A masked Eye stopped warns the other (new, for "no luck")
- An Eye stopped while still masked (the ledger has not unmasked him) warns the other Eye at once, seen or not. Banner
  `AN EYE FALLS UNMASKED - THE OTHER RUNS`. An unmasked Eye stopped unseen warns no one; seen by the other Eye's group, as now
  (`SEEN - THE OTHER EYE RUNS`).
- Why: with the mask gone, two lucky single-target guesses (2/12 x 1/11) would win with one power. This makes every guess -- right or
  wrong -- start a warned run, so testing stays the only safe path. Open question 2.

### 2.5 The ward (new, keeps the one-power gate)
- A warned Eye is **warded** against the sign kind of every act that warned him (the innocent's killing kind, or the kind that stopped the
  other Eye): an act of a warded kind does nothing to him -- a death is spared, a hold shaken off, a lift sets him back where he stood.
  Pre-cast why-not and after-banner: `THEY KNOW THAT SIGN - USE ANOTHER`. Warded kinds show on his tag ("WARDED: SKY" in words of the
  sign, not the power).
- Why: without the shield, one wide power can kill the first group on a guess and then catch the warned runner through his escort with
  the same power. The ward makes the race winnable only with a second kind -- the spec's "two kinds, built in" -- so a one-power bot loses
  every night by the rules, not by tuning. Open question 2.

### 2.6 The warned run (kept, re-stated with numbers)
- Each warned Eye runs at once by a route of at least MIN_RUN 35 s through one of the places, RUN_PACE 0.625, two wardens (nearest free
  soldiers, else new ones at the Temple door) at ESCORT_PACE 1.5 closing to CLOSE 0.4; the two runners' routes planned together and kept
  >= APART 2.4 apart; edge-arrowed; tag `TEMPLE IN m:ss`.
- Won by: stopping him (dead, out of the walls, led out of a gate) with an act that reaches through the escort and is not of a warded kind,
  or holding him at a Temple door sealed by No Leaving (F10, unchanged) until he is stopped.

### 2.7 The walk-out (R4b, one change)
- At LEAVE_AT every suspect walks for the Temple door as now. **Change:** the two Eyes' ways are planned as a pair (`_plan_pair`), kept
  >= APART apart, and their arrivals are staggered by ARRIVE_GAP = 6 s (the farther group walks on; the nearer one slows to keep the gap),
  so no strike at the door ever takes both Eyes at once. Innocents arriving go into the Temple (held in it, §1).

### 2.8 Proven routes (testing path, each god's own four powers)
| God | Fear test | Wonder test | Stop each unmasked Eye unseen |
|---|---|---|---|
| Ruin | Tornado or Scatter 3+ from the members | Ember the group's stall (fire) | Smite |
| Death | Gravecall past the group | Death Mark the stall keeper (body) | Death Mark |
| Veil | Blight a house by the stop | Doom the keeper (body) | Doom |
| Passage | Houndgate at a distance | Windfall goods, or Skylift the far onlooker (R20) | Skylift out of the walls |
| Decree | No Leaving round the group (WALL, R21) | Breath on the keeper (body) | No Leaving + Breath |
| Dominion | Madness on a stranger near the stop | Wisp | Whisper him out of the river gate |
Recovery after a guess: stop the runners with a second kind (Ruin, Passage, Decree, Dominion have one that stops; Death and Veil can stop a
runner only with their DEATH kind, so after a DEATH guess they must seal or lose -- accepted, the gate proves the testing path).

### 2.9 Why one power cannot win
Unmasking needs a fear and a wonder (two kinds, R12). Without unmasking, every stop or innocent's death warns the remaining Eye(s)
(§2.3-2.4), who are then warded against that one kind (§2.5); one strike never holds both Eyes (§2.1 spacing, §2.7). So a single kind can
stop at most one Eye.

## 3. The Usurper

### 3.1 Sworn men (decision 1)
- SWORN = 2 per rival (the decision's "2-3"; two keeps the yard legible). Untagged in the watch's cloak, they keep near him: Vey's walk
  2.2 behind him at +-50 deg of his heading (3.37 apart); Brask's stand at two vetted points round the yard (SWORN_SIDES, NightVariety).
  Placement rules (a test pins each, day and night): 1.7-2.2 from their rival; >= 3.3 from each other; >= 1.7 from every one of his men,
  drill stands and patrol loop points; inside the night quiet sight 2.25 of him.
- **Seeing:** a sworn man sees his rival's fall when he is alive, out of doors, awake, not held by the god, not frightened (PANIC/FLEE),
  not in a frenzy, and within `Suspicion.QUIET_SIGN_SIGHT` x the light of the rival's spot (`crowd.witnesses_of`, the rule `_men_seeing_at`
  uses for his men).
- **Replacement (the town reacts once):** a rival who falls (death, vanishing, disgrace, unfit) in a sworn man's sight is replaced: the
  nearest seeing sworn man takes his duties (walks his beat or drills the yard, his men follow him), takes his tag (`IN VEY'S PLACE`), and
  the other sworn man becomes one of the men. Banner `HIS SWORN MAN TAKES HIS PLACE`. The replaced fall goes to no ledger: no accusation,
  no kind recorded, no natural excuse used. The replacement falls by the same rules; his fall puts the rival's slot out for good (ledger,
  alibi and same-hand as now). One replacement per rival.
- Disgrace counts only the rival's men (DISGRACE_SEEN 3, unchanged); a sworn man seeing the disgrace replaces him.
- Verbs: "Get him alone", "Take his sworn men".

### 3.2 The council (decision 2)
- **When:** VOTE_AT = 240 s (**4:00 into the night**; 1:30 left on the 5:30 clock -- Open question 4). From CALL_AT = 210 s, or at once
  when both rivals are out and three supporters are won (the **early call**), Oren walks to the council.
- **Where:** the Watch House door (the cells' door, `_cells_at`), Oren within COUNCIL_R 1.5 of a point 1.0 in front of it, supporters
  within 3.0 of Oren -- at the door in the open, not taken inside (Open question 5). While any rival is still in command Oren waits at the
  vetted COUNCIL_WAIT point (>= OREN_APART 5.0 from the yard, Vey's beat and the door; <= 8 s walk from the door) and steps to the door
  only when both are out, so a blast at a rival never reaches him (spec 5.4's hidden-loss fix).
- **The vote:** VOTE_HOLD = 10 s after Oren reaches the door on an early call, else at VOTE_AT. It passes when both rivals' slots are
  out, Oren is free (not accused, not marched) and at the door, and at least SUPPORT_NEED = 3 supporters stand with him: **win**
  ("OREN IS NAMED CAPTAIN"). An early vote that fails does not lose: it waits for VOTE_AT. At VOTE_AT a failed vote **loses**
  (lose id "council": "THE COUNCIL NAMES ANOTHER").
- Win = both rivals out of command AND Oren seated by the vote **(fixed)**. `UsurperLedger.won()` becomes `ready(oren_alive)` (both out,
  not accused); the director's vote decides the win. Stars: 3 (two rivals, the vote), capped below total until the vote passes (B3).

### 3.3 Supporters (decision 2)
COUNCILLORS = 6, tagged `COUNCILLOR` (grey), `FOR OREN` (gold) once won. Three kinds of councillor, two of each:
- **Undecided** (win over): stand at two of three vetted market spots (COUNCIL_PLANS), >= 2.4 apart, each with an untagged stranger 2.0
  from him (outside a night Doom's 1.6, inside the night quiet sight 2.25). One who sees a **wonder** (the Mask's wonder set, shared:
  a body, a fire, a light, fallen goods, a lift; `MaskDirector.test_of` moved to a shared static) while not frightened turns FOR OREN.
- **Guests** (frighten away from the rivals): one walks with Vey's party, GUEST_OFF 2.6 behind him; one watches Brask's drill from the
  yard's edge, 2.6 from Brask. One who runs in fear (PANIC/FLEE) from a sign while within GUEST_TURN 4.0 of his rival or the rival's men
  turns FOR OREN when his fear ends. A guest whose rival is already out of command is won as an undecided is.
- **Outspoken** (protect): at their homes' doors (two of three vetted homes, COUNCIL_PLANS). At ARREST_AT = [60, 120] s (which first:
  COUNCIL_PLANS) two watchmen sent by a rival (new soldiers, not his men) seize one and march him to the cells in ARREST_SECONDS = 45
  (Oren's march machinery: WARDEN_TRAIL 1.0, the prisoner 2.9 behind, SEIZE_REACH 1.7). Tag `TO THE CELLS m:ss`. The march broken with
  him alive (no warden left able: dead, frightened, asleep, held, walled in, burning, named a criminal) -> FOR OREN. Reaching the cells ->
  **jailed** (taken inside the Watch House, §1), out of the vote.
- Supporters keep to their spot (one frightened walks back to it) and walk to the Watch House door when the council is called (pace set
  to arrive within 25 s).
- **Too few left** (a new instant loss): when fewer than three councillors are alive and not jailed, the night is lost at once (lose id
  "council"). Warned: once only three free councillors remain, their tags read `COUNCILLOR - DO NOT KILL` (red); the strip row
  `COUNCILLORS 4 FREE - 3 NEEDED` shows from 0:00. Any free councillor can always still be won (no dead end).

### 3.4 Kept from today
Oren's beats (OREN_BEATS, OREN_APART 5.0), the alibi (ALIBI_SEEN 4, ALIBI_FAR 6.0), the accusation and R3/R18/R23, the march
(MARCH_SECONDS 45), the order reaction (Brask commands + patrols double / Vey keeps to the Watch House, U2 door shows every 30 s for 6 s).
Supporters give no special alibi; they count as people like anyone.

### 3.5 Banners and words (verbs only)
`HIS SWORN MAN TAKES HIS PLACE`; `HE IS FOR OREN`; `A COUNCILLOR IS TAKEN TO THE CELLS`; `THE COUNCIL MEETS - OREN WALKS TO THE WATCH
HOUSE`; `THE COUNCIL VOTES`; `OREN IS NAMED CAPTAIN`; `TOO FEW COUNCILLORS - THE COUNCIL CANNOT SIT`. Why-not: `HIS SWORN MEN WOULD SEE
IT` (a cast that would fell a rival in a sworn man's sight). Steps: "Take his sworn men", "Win three councillors", "Bring Oren to the
council".

### 3.6 Why one power cannot win
Unchanged: both slots must fall to different kinds (same_hand otherwise), and a same_hand accusation clears only for a third kind (R3).
Sworn replacements do not record a kind, so they open no loophole; the slot's kind is its final fall's.

### 3.7 Proven routes (each god's own four powers)
| God | Sworn men | Supporters (3) | Rivals |
|---|---|---|---|
| Ruin | Scatter frightens them off | Ember a stall by the undecided (2); Smite an arrest warden pair (1) | Smite Vey alone (SKY, excused once); Scatter Brask before his men (EARTH, disgrace) |
| Death | Death Mark each | Death Mark a stranger by the undecided (2); Gravecall past Vey's guest (1) | Raise near Vey's men (UNDERWORLD, disgrace); Death Mark Brask with an alibi or the Recovery route |
| Veil | Doom each (or Slumber one at a time) | Doom a stranger (2); Slumber the arrest wardens (1) | Slumber Vey before his men (TRANCE); Blight Brask (PLAGUE, unfit) |
| Passage | Skylift each | Windfall goods by the undecided (2); Houndgate by Brask's guest (1) | Skylift Vey (VANISHING, alibi or Recovery); Houndgate at the yard (UNDERWORLD, disgrace) |
| Decree | Bound the pair (ONE FATE, both fall as one) | Breath on a stranger (2); No Leaving on an arrest pair (1) | Redefine Vey (JUDGEMENT, disgrace); Breath on Brask (DEATH) with No Leaving trapping a crowd by Oren (alibi) |
| Dominion | Wisp lures them away | Wisp in sight of the undecided (2); Madness by Vey's guest (1) | Madness on Vey (MADNESS); Wisp holds Brask before his men (WONDER) |

## 4. The Trial

- The collapse fix (§1.4): the Magistrate in the Hall and Hesta in the Watch House cell. Hesta's tag on the Watch House and the why-not
  (§1.3). The Hall is >= 8 from the Watch House on every layout (a test), so one blast never both breaks the Magistrate and kills Hesta
  (the winning strike never also loses).
- **New platform art** (separate art task, set `gpt_trial_platform`: footprint 1.0 x 0.7, height 24, manifest kind HOUSE). The platform
  keeps its gameplay: **Structure kind MARKET_STALL, role `&"platform"`, PLATFORM_SIZE 1.0 x 0.7, PLATFORM_H 10** -- Skylift takes only
  stalls/crates/trees (Passage's place route), fire, Blight's stall rot and the 25 health all key on it. Only the drawing changes: the
  platform is raised with `art_tag = &"gpt_trial_platform"` and `SpriteArt.name_for` draws a role-`platform` structure's `gpt_*` tag (one
  guarded branch), with the set's own damaged and ruins stills. Setting the manifest's kind HOUSE or role `gpt` would make it a dwelling
  (HouseRegistry, `_house_near`) and unliftable: not done. PLATFORM_SIZE changes only if the art needs it, at most 1.3x.

## 5. The info panel (verbs only, each <= 120 chars, purpose <= 200; test_mission_info enforces)

**mask** -- purpose unchanged. Cards:
1. The suspects (`group:0`): "Twelve suspects, marked ?, walk in four groups of three from stall to stall, talking at each. Two groups hide an Eye."
2. A fright (`group:1`), 3. A wonder (`group:2`): unchanged.
4. Every one must see (`group:3`): "A test counts only if every one of the group outside saw it. A stranger lifted away is a wonder; walled in, a fright."
5. A wrong guess (""): "Kill an innocent and both Eyes run for the Temple, escorted. Each innocent killed brings the walk-out a minute sooner."
6. A running Eye (`eye`): "Stop a masked Eye, or one the other group sees, and the other runs. A runner shrugs off the sign kind that warned him."

**usurper** -- purpose: "Captain Vey commands the watch, Sergeant Brask is next, and Lieutenant Oren prays to you. Take both rivals out of command,
then win Oren the council's vote 4:00 into the night." Cards: Lieutenant Oren (`oren`, unchanged); The rivals (`vey`): "Vey walks the north
street, Brask drills the yard. Each is out if dead, gone, shamed before three of his men, or sick."; Sworn men (`sworn`): "Two sworn men keep
near each rival. One who sees his master fall takes his place. Get the rival alone, or take them too."; The accusation (`cells`): "A death
names Oren unless four saw him elsewhere; two rivals taken by one kind of act always do. Free him on the march."; Supporters (`council`):
"Win three of six: show the undecided a wonder, frighten a guest away from his rival, or save the outspoken from arrest."; The council
(`watch_house`): "By 4:00 into the night, or once both rivals are out, Oren stands at the Watch House with three supporters to be named."

**trial** -- The Magistrate: "He works in the Hall, walking out 2:45 into the night; bring the Hall down and he dies. A second comes if he
falls." Hesta: "She waits in the Watch House cell until 3:00 into the night; bring it down and she dies. Free her through a gate." Others
unchanged.

`MissionDef.goal/lose` for the Usurper: goal "Take Vey and Brask out of command and bring Oren to the council with three supporters";
goal_label "Oren named Captain"; lose "Oren dies or reaches the cells, too few councillors are left, or the council at 4:00 into the night
does not name him". The Mask's and the Trial's defs are unchanged.

## 6. Proof
- Each mission: god gate 6/6 default and every layout (Usurper also `--look=night`), one-power 24/24 lost, the none run lost, its 21
  reference rows re-recorded **with the reason** "t2review: the rules changed on purpose (decisions 2026-12-07)".
- The collapse fix: Task A audits every `_take_inside` site (building or none, its own destroyed handling, whose death loses) into the
  rulings doc; the full reference set runs on GitHub (ci.sh); every moved row is explained by a held person's collapse death in that run,
  else it is a bug.
- FLOW alone on a quiet, plugged-in machine before landing.

## 7. Open questions for the user
1. **The Mask's second cost seldom bites.** The first innocent killed already sends both Eyes running, so a walk-out a minute sooner then
   changes nothing for them. Options: (a) build both costs as decided (cost 2 is mostly a clock on the screen); (b) warn the Eyes only
   when the innocent's death is **seen** by a member of an Eye's group, the minute always. **My pick: (b)** -- both costs then matter, a
   quiet wrong guess costs time and a loud one costs the race, and the one-power gate still holds by §2.4-2.5. Built as (a) by default
   behind one constant (WARN_NEEDS_SIGHT = false) so the switch is a one-line change.
2. **The two new Mask rules** (§2.4: a masked Eye stopped warns the other; §2.5: runners warded against the warning kind) are mine, not in
   the decisions. Without them a one-power player can win by guessing (lucky picks) or by catching the warned runner with the same power,
   and the 24/24 gate fails. **My pick: keep both** -- they are the smallest rules that keep "guessing loses" true by the rules.
3. **Sworn men: 2 or 3 per rival.** **My pick: 2** -- three more men in Brask's crowded yard cannot keep 3.3 apart, and two already force
   "get him alone".
4. **"About 4:00"**: 4:00 into the night (1:30 left on the clock) or 4:00 on the clock (1:30 in)? **My pick: into the night** (VOTE_AT
   240 s), as every other time in these designs; with the early call no one waits for it.
5. **"Stand in the Watch House"**: the council meets at its door, in the open, not inside. **My pick: the door** -- inside, Oren and his
   supporters would be hidden and a collapse would kill them unseen.
6. **Too few councillors loses at once** (with DO NOT KILL tags once three are left) rather than running on to a vote that cannot pass.
   **My pick: lose at once** -- no hidden dead end.
