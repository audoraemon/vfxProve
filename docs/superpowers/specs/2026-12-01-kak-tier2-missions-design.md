# KAK Tier 2 ("Omen") missions: design

Status: design, not built. Date: 2026-12-01. Branch: `feat/tier2-design` (off Develop-Main `fca87afc`+).
Sources: the Mission Rework GDD (`KAK_Systemic_Mission_and_Wish_Redesign_GDD.docx`, text in
`vfxProve-warning/.superpowers/sdd/warning/gdd-mission-rework.md`), the landed Warning rework
(`2026-11-26-kak-warning-rework-design.md`), the Tier 1 rework drafts (`vfxProve-warning/.superpowers/sdd/tier1-rework/`), and the
user's answers in this conversation.

## 1. Intent

The user wants Tier 2 to be **more complex, more strategic, and harder than "use one ability to win"**, while keeping every Tier 1
rework rule. The five missions are **new**, not redesigns of the old Tier 2 boards. Each must play in a **completely different style
from Tier 1**.

Tier 1 missions all share one shape: *stop something reaching somewhere* (Warning, Tribute, Harvest), or *protect or bring someone
somewhere* (Lost Lamb, First Prayers). Tier 2 uses other shapes:

| Mission | Shape | Results title |
|---|---|---|
| The Three Omens | make yourself **seen**: stealth turned inside out | The Herald |
| The Feud | turn the town **on itself**: frame and provoke | The Puppet Master |
| The Mask | **investigate**: find a hidden agent, then deal with him | The Seer |
| The Usurper | **arrange who rules**: order and precision matter | The Kingmaker |
| The Trial | **break an event's conditions**, each of a different kind | The Advocate |

## 2. Goals, non-goals, anti-goals

**Goals**
- Five Tier 2 board missions with the shapes above.
- Each god wins every mission with **its own four powers** (Tier 1 + Tier 2 spots of its type) on seeds 1-3.
- **No mission can be won with one power.** A bot limited to any single power of its god loses every mission, on every seed.
- ~~A median win of **180-240 s** on the 5:30 Tier 2 clock~~ dropped by the user 2026-12-03 after the Three Omens play test: the fast pace is fine; the median is printed, never judged.

**Non-goals**
- Reworking or scaling the Tier 1 families to Tier 2 (the GDD's "escorted witnesses" and similar). That is a later step.
- Wishes for the new missions. Two "household" wishes per mission come in a later step (§9).
- Changing the campaign. Mira's House and Broken Lanterns stay campaign nights, untouched.
- Divine Insight (the GDD's inspect tool).

**Anti-goals** (a failure even if it technically works)
- Any mission where one power, cast again and again, wins.
- Any route that depends on luck: street traffic, a lucky guess, a random walk.
- Any loss the player could not see coming.
- Any forced wait.

## 3. Constraints

### 3.1 Tier 1 rework rules (unchanged, binding)
1. The goal is a world outcome. No mission checks a named power, a cast count or an Authority.
2. Everything needed can be acted on from 0:00.
3. At least three distinct routes (Prevention, Interruption, Recovery), all open from 0:00.
4. Doing nothing loses. No timed wait over 60 s. An acting player idles 45 s at most.
5. A win is given the moment success is durable. A loss is final.
6. Steps and hints are **verbs only**; they never name a power (MissionVerbs).
7. No luck. No hidden losses: anyone whose death loses is tagged DO NOT KILL, and every instant loss is warned with a countdown.
8. The bell never loses outright. A toll turns the Lantern (`MissionDef.lantern`), except where §5.1 rules otherwise.
9. Night variety: each mission draws some positions and numbers from vetted fair lists with `NightVariety` (from
   `feat/tier1-groundwork`). It never changes whether a god can win.
10. Clarity: every moving target is edge-arrowed. Tags count down. A why-not banner says why an act did not count
    (`MissionDirector.why_not`).
11. Each design has a playstyle-coverage table over the GDD's eight playstyles.

### 3.2 Tier 2 additions (user-approved 2026-12-01)
1. **Two kinds of target.** Every mission mixes people with places, objects or crowds.
2. **The town reacts once.** One replacement per key role, escorts that close in, or a changed patrol after the first strike.
   The first move changes the situation; the second move must answer it.
3. **Spread and moving.** Key pieces stand at least 3 Silent Doom radii (2.4 u) apart and walk, so no single cast or spot covers them.
4. **Parallel threads** force a choice of order.
5. **Loud vs quiet.** Loud play is faster but hardens the town. Quiet play is slower but safe.
6. **The one-power gate** (§4.3).
7. **Two kinds, built in.** Each mission's rules require acts of at least two different sign kinds (§4.2), and each power has exactly
   one kind. That makes "one power cannot win" true by the rules, not only by tuning. Each mission's "Why one power cannot win"
   section names the rule.

### 3.3 Technical constraints
- Build on `feat/tier1-groundwork` (NightVariety, the shared Unseen banner and results mark, the `--play=<mission> --god=<type>`
  launcher). Start after the Tier 1 batch has landed, or branch from that groundwork if it has not.
- Reference rows: the new missions add new rows. No existing row may move. Retired board missions' rows are removed only with the
  user's approval (§7).
- Town Suspicion's delay-only rule holds: the town never learns sooner than before. The sign kinds in §4.2 are a separate table and
  never feed `Suspicion`.
- Every heavy run goes through `kak-tools/heavy.sh`. Landing goes through `kak-tools/LANDING_QUEUE.md`.

## 4. Shared Tier 2 groundwork

### 4.1 WitnessLog: who saw what
Four missions depend on witnesses. Build one record and share it.
- One entry per notable event: a cast's visible effect, a death, a fall, a vanishing, a building lost.
- Each entry holds: its sign kind (§4.2), place, time, who was harmed, the **people who saw it** (the existing sight and earshot
  rules in `Crowd` awareness), and the **nearest seen person** of each named faction at that moment.
- Read-only for directors. It holds no rules of its own and must not change any existing behaviour or reference row.
- Uses:
  - Omens: which crowd saw which kind.
  - Feud: blame (who stood nearest).
  - Usurper: alibi (was Oren seen elsewhere) and disgrace (did his men see it).
  - Mask: how each suspect reacted.

### 4.2 Sign kinds: one per power
A sign kind is what a mortal sees happen. **Each power has exactly one kind.** Two powers of the same kind count as one. This is
what makes the Omens and the Feud need different powers. Table for Tier 1 + Tier 2 powers (extend for higher tiers later):

| Kind | What they see | Powers (Tier 1-2) |
|---|---|---|
| SKY | lightning, wind, a load falling from heaven | smite, tornado, windfall |
| EARTH | the ground bursts | scatter |
| FIRE | flames from nowhere | ember, hellspark |
| DEATH | someone falls dead, no hand on them | deathmark, doom, breath |
| UNDERWORLD | the dead rise, wraiths, hellhounds | raise, gravecall, houndgate |
| PLAGUE | rot and sickness | pestilence, blight |
| TRANCE | people sleep, forget, act not themselves | slumber, discord, whisper |
| MADNESS | frenzy that spreads | madness |
| WONDER | a light that draws and holds them | wisp |
| VANISHING | someone or something taken up and away | skylift |
| WALL | people cannot leave an empty circle | noleave |
| ONE FATE | two fall as one | bound |
| JUDGEMENT | the guard turns on an innocent | redefine |
| (none) | nothing the crowd can see | cloak |

Kinds per god:
- Ruin: SKY, EARTH, FIRE.
- Death: DEATH, UNDERWORLD, PLAGUE.
- Veil: DEATH, PLAGUE, TRANCE.
- Passage: VANISHING, SKY, UNDERWORLD, FIRE.
- Decree: WALL, DEATH, JUDGEMENT, ONE FATE.
- Dominion: TRANCE, MADNESS, WONDER.

Every god has at least three. A test pins this for every Tier 1-2 power.

### 4.3 The Tier 2 gate
- **God bots:** six scripted bots, one per type, each limited to its own four powers. Each must win every mission on seeds 1-3.
- **One-power bots:** for each god and each of its four powers, a bot limited to that one power, playing as well as a scripted
  policy can. It must **lose** every mission on seeds 1-3. If one wins, the mission is redesigned or retuned; the bar is never lowered.
  A one-power win **blocks the landing**: the fix goes back to the user as a design question, and the mission never ships with a note.
- **Pacing:** the median is printed, never judged (the user 2026-12-03). Idle at most 45 s. Doing nothing loses.
- **Variety:** every NightVariety choice is walked once (`NightVariety.fixed`).

### 4.4 The board
- `TierBook.MISSIONS[1]` becomes the five new ids.
- **All five old Tier 2 board missions leave the board:** Mira's House, Broken Lanterns, The Bell-Ringers, Market Panic and The
  Informer. Their code stays as long as anything else uses it.
- Mira's House and Broken Lanterns stay campaign nights, through the campaign's own definitions (`campaign_def.gd`), untouched.
- Each mission gets a play launcher, "Play - <mission>.bat", in `Desktop\KAK Test Builds`.

## 5. The missions

All numbers are first guesses for the builder to tune against §4.3. Every mission uses NightVariety for the places marked *(varies)*.

### 5.1 The Three Omens: make yourself seen

**Fantasy.** The town gathers in three places tonight. Halcyon's priests walk among them, ready to explain away anything strange.
Show each crowd a different sign of your power, and make it stick.

**Setup at 0:00**
- Three crowds of about 12 people each, standing and talking (fair life's talking groups), at three of five vetted gathering spots
  *(varies)*: the market fountain, the tavern yard, the Temple steps' edge, the gate square and the mill green.
- One priest of Halcyon stands with each crowd, inside his calming circle of radius 6.

**How a sign counts**
- A crowd *sees* a sign when at least 4 of its members witness it (WitnessLog).
- **The priest explains it.** If that crowd's priest is inside his circle, awake and free when the sign happens, he explains it over
  5 s and the sign does not count. If he is killed, put to sleep, lured or carried off, or the crowd is pulled away from him during
  those 5 s, the sign counts. This is the Interruption route.
- **Natural signs need a second sign.** SKY, EARTH and FIRE look like weather or accident. One alone is "just a storm". It counts only
  if the same crowd sees a second sign of a different kind within 30 s. The crowd's kind is then the second sign's.
  - The **opening** sign may be of any kind, even one another crowd already holds. Only the closing sign's kind must be new.
  - The priest explains each sign on its own. An explained opening sign is cancelled, and the pair must start again.
- **A believing crowd is durable.** Its tag shows THEY BELIEVE and its kind. It cannot be undone.
- **Three different kinds.** A sign of a kind another crowd already holds does not count. The why-not banner says
  "THEY HAVE SEEN THAT - SHOW THEM SOMETHING NEW".

**The town reacts (Tier 2)**
- A priest who dies or vanishes is replaced once. A new priest walks from the Temple, taking about 30-40 s.
- **Bell ruling (user, 2026-12-01).** When the bell tolls, the Temple sends a second priest to every crowd that does not yet believe,
  and replaces a lost priest at once. **The Lantern does not turn.** Loud play stays a real choice with a real cost, and the bell never
  loses.
- A crowd that falls under 4 living members before it believes regathers at its spot within 30 s, with townsfolk who come to see.
  No crowd is ever lost for good.

**Win:** three crowds believe, each with a different kind.
**Lose:** at 4:00 the High Priest's night sermon ends and every crowd that does not yet believe goes home. The sermon is shown as a
countdown from 0:00. Dawn also loses.

**Routes**
- Prevention: deal with a priest before you show his crowd anything (lure, sleep, banish, kill).
- Interruption: break the explanation in its 5 s.
- Recovery: an explained crowd can still be shown a new kind, and a lost priest's replacement can be met on his way.

**Why one power cannot win.** Three kinds are needed, and each power has one kind.

**Playstyles**
| Playstyle | Route |
|---|---|
| Destruction | a natural sign plus a ruinous second sign |
| Elimination | remove the priests |
| Manipulation | lure a priest away; turn the crowd's eyes |
| Stealth | **inverted**: being seen is the goal; quiet acts serve to remove the priests |
| Chaos | panic carries one crowd away from its priest |
| Divine Patronage | the believing crowds are your first converts (results line) |
| Sabotage, Containment | partly: seal a priest inside a circle away from his crowd |

**Proven-route sketch for each god** (the gate proves the real routes)
- Ruin: all three of Ruin's kinds are natural, so every crowd needs a pair, and the crowd takes the second sign's kind:
  - crowd A: Smite its priest (SKY), then Scatter (EARTH), giving EARTH;
  - crowd B: Scatter (EARTH), then Ember (FIRE), giving FIRE;
  - crowd C: Ember (FIRE), then Smite or Tornado (SKY), giving SKY.

  This is Ruin's hard mission.
- Death: Death Mark priest A; his body draws the crowd (DEATH). Raise him for crowd B (UNDERWORLD). Pestilence in crowd C after its
  priest is drawn to a body (PLAGUE).
- Veil: Slumber priest A and his crowd's edge (TRANCE). Doom priest B (DEATH, unseen kill, so the crowd sees a man fall). Blight a house
  by crowd C (PLAGUE) while its priest sleeps.
- Passage: Skylift priest A away (VANISHING), Houndgate at crowd B (UNDERWORLD), Hellspark by crowd C (FIRE, natural, paired with a
  Windfall).
- Decree: No Leaving traps priest A outside his circle while Breath shows crowd A a death (DEATH). Bound two of crowd B (ONE FATE).
  Redefine a crowd C member, and the guard turns on him in front of everyone (JUDGEMENT).
- Dominion: Wisp pulls crowd A from its priest (WONDER). Madness in crowd B (MADNESS). Discord priest C, then Whisper a crowd member
  to walk into the fountain (TRANCE).

**Risks**
- Ruin depends on natural pairs, so its windows are tight.
- JUDGEMENT must read as a sign to the crowd: show a "?!" thought tag.
- The priest's 5 s explanation must be readable: a speech plate and a ring that fills.

### 5.2 The Feud: turn the town on itself

**Fantasy.** The Town Watch (blue) and the Temple Wardens (red) keep an uneasy truce. Tonight they walk the streets in mixed pairs.
Make them come to blows.

**Setup at 0:00**
- Three mixed patrols, each **two watchmen and two wardens** walking together, on three district beats *(varies: from five vetted
  beats)*.
  - When one of a side is hit, his partner of the same side is the witness, and the other side is always the nearest. This is the
    luck fix.
  - Within a patrol, partners walk 2.6 apart, so one blast does not take a whole side.
- Each side has a post: the Watch House and the Temple gate.
- A **Truce Captain** of each side waits at the Hall.

**Grudge**
- Each district has a grudge of 0-100. A **brawl** breaks out at 100: the patrol and any of its side within reach fight (the existing
  melee from Madness Bloom). A brawl, once started, counts for good.
- Acts that raise a district's grudge (WitnessLog decides who saw and who stood nearest):
  - **Blamed harm**: a member of side A is killed, hurt, burned, sickened or carried off, seen by side A, while a member of side B is
    the nearest seen person. +50.
  - **Open attack**: a member of side B attacks side A (sent, maddened, or set on by the guard). +50.
  - **Shame**: side A's members flee, sleep or are held, in front of side B. +50.
- **Two different kinds.** A district's two acts must be of different sign kinds (§4.2). A second act of the same kind adds nothing.
  The why-not banner says "THEY HAVE SEEN THAT TRICK".
- **An unblamed harm**, with no member of the other side nearest, adds nothing and makes both sides wary: the town's alarm rises as
  usual.

**The town reacts (Tier 2)**
- At grudge 50 the Truce Captains walk to that district to calm it. Once there, they lower the grudge to 0 over 8 s. Each captain can
  be dealt with, and each is replaced once from the Hall.
- **If the town knows a god is here** (Suspicion latch), both sides unite: every grudge halves at once and the banner shows
  "THEY SEE THE GOD'S HAND". The Lantern rule is the usual one (`KIND_WATCH`).

**Win:** brawls in two districts.
**Lose:** at 4:30 the Truce Captains sign the Concord at the Hall, after which no grudge can rise (countdown from 0:00). Dawn also
loses.

**Routes**
- Prevention: keep the captains from the Hall, which delays the Concord.
- Interruption: build grudge on the beats.
- Recovery: re-raise a district the captains calmed, or stop a captain on his way.

**Why one power cannot win.** Two different kinds per district.

**Playstyles**
| Playstyle | Route |
|---|---|
| Chaos | the core |
| Manipulation | open attacks, false orders |
| Elimination | blamed kills; stopping the captains |
| Stealth | every act must look like the other side's work; seen divine acts unite them |
| Containment | hold a captain away from the Hall |
| Destruction | burn a side's post in front of the other (blamed harm) |
| Sabotage, Divine Patronage | gaps: no route |

**Proven-route sketch for each god**
- Ruin: Smite a warden beside his watchman (SKY, blamed harm), then Ember the watchman's cloak (FIRE, blamed harm).
- Death: Death Mark a warden (DEATH, blamed), then Raise him to attack the watchman (UNDERWORLD, open attack).
- Veil: Doom a watchman (DEATH, blamed), then Slumber the next watchman before his warden (TRANCE, shame).
- Passage: Hellspark under a warden (FIRE, blamed), then Skylift a watchman into the wardens' yard (VANISHING, shame).
- Decree: Breath on a watchman (DEATH, blamed), then Redefine the warden as a criminal so the watch seizes him (JUDGEMENT, open attack).
- Dominion: Whisper a watchman to attack (TRANCE, open attack), then Madness on the warden (MADNESS, open attack).

**Risks**
- "Nearest seen person" must be fair and readable. Show a red or blue BLAMED plate over the one blamed.
- Brawls must end so the town stays playable; they burn out after about 20 s.

### 5.3 The Mask: find the hidden agent

**Fantasy.** Two of Halcyon's Eyes hide among the townsfolk. Before the night is out they will carry what they have seen to the
Temple. Find them by how they behave, then stop them.

**Setup at 0:00**
- Twelve SUSPECTS (tagged "?") in four groups of three, at four places *(varies)*.
- Two of the twelve are the Eyes *(varies)*.
- At 3:00 each Eye leaves for the Temple, a walk of about 40 s. The report is a countdown from 0:00.

**Tells** (fixed, visible, never random)
- **Fear:** at a loud sign in sight, ordinary folk run home. An Eye runs toward the Temple for 4 s, then stops.
- **Wonder:** at something that draws folk to stare (a body, a fire, a light, fallen goods), ordinary folk stop and stare. An Eye
  looks once and walks on.
- **Watch:** an Eye never walks within 3 of a watchman. Patient players can see this by watching.
- After a test, every suspect who reacted like ordinary folk is marked CLEARED (grey) and keeps the mark.
- **A timid innocent in each group.** One innocent per group *(varies)* also runs toward the Temple at a fear, but stares at a
  wonder like ordinary folk.
  - The fear test alone leaves two candidates in a group: the Eye and the timid one.
  - Telling them apart needs the wonder test too.
  - Unmasking therefore needs **a loud sign and a staring sign**, two different kinds.

**What counts as harm, and what warns**
- **Harm to a suspect who is not an Eye** warns both Eyes. They run at once for the Temple, each picking up two wardens as an escort.
  The why-not banner says "AN INNOCENT - THE EYES ARE RUNNING". It is a race, not a loss: each run is at least 35 s and both are
  edge-arrowed.
- **Harm to a passer-by who is not a suspect** warns no one. A stranger's body is a fair wonder test.
- **Stopping an Eye in sight of the other Eye's group** warns the other Eye, who runs escorted. Stopping him unseen warns no one.
- **The escort shields.** A warned Eye runs with his two wardens at his heels, and they close in to 0.6. Only an act that reaches
  him through them stops him (lifted, held in place, frozen by fear, or struck in a wide area). The escort is the Tier 2 reaction.

**Win:** both Eyes stopped (dead, banished, or held so neither can report before dawn).
**Lose:** an Eye reaches the Temple. Dawn also loses.

**The town reacts (Tier 2).** Warned Eyes run escorted, the escort spread at 2.4 u, and the Temple door opens to them.

**Routes**
- Prevention: test, unmask, and remove the Eyes where they stand.
- Interruption: catch them on the run.
- Recovery: after a bad guess, cut off the run, or seal the Temple door.

**Why one power cannot win.**
- Unmasking needs a loud sign and a staring sign, which are two different kinds.
- A one-power player who guesses between the Eye and the timid innocent loses that coin-flip half the time. A wrong guess sets two
  escorted runners going.
- The gate proves it (§4.3). If a one-power bot still wins, strengthen the escort or the spread; never weaken the tells.

**Playstyles**
| Playstyle | Route |
|---|---|
| Stealth | the core: test unseen, strike clean |
| Elimination | remove the Eyes |
| Containment | seal or hold the runners |
| Manipulation | lead an Eye somewhere quiet |
| Chaos | the fear test |
| Destruction, Sabotage | break the Temple's door to buy time (partial) |
| Divine Patronage | gap |

**Proven-route sketch for each god**
- Ruin: Tornado at a distance (fear test), Ember a house nearby (wonder test: folk stare at the fire), then Smite the unmasked Eye.
- Death: Grave Call wraiths past the groups (fear test), Death Mark a passer-by (wonder test: the body), then Death Mark the Eye.
- Veil: Doom a passer-by (wonder test: the body), Blight a house by the groups (fear test: the sick are carried off), then Doom the
  Eye unseen.
- Passage: Houndgate at a distance (fear test), Windfall GOODS (wonder test), then Skylift the Eye out of town.
- Decree: Breath placed beside a group (fear test: choking air), Breath on a passer-by (wonder test: the body), then No Leaving on the
  unmasked Eye and Breath on him. Decree's one-power risk is the highest; the gate decides, and §4.3 holds.
- Dominion: Madness on a passer-by (fear test: the frenzy), Wisp (wonder test), then Whisper the Eye to walk out of the river gate.

### 5.4 The Usurper: arrange who rules

**Fantasy.** Captain Vey, Halcyon's man, commands the watch. Sergeant Brask comes next. Lieutenant Oren, third in line, secretly
prays to you. Put Oren in command.

**Setup at 0:00**
- Vey walks the Watch House and the north beats with two of his men.
- Brask drills at the barracks yard.
- Oren (gold, DO NOT KILL) walks the walls alone *(the beats vary)*. His beat never comes within 5 of Vey or Brask, so a blast at
  them never reaches him (the hidden-loss fix).

**Taking a rival out of command** (each counts once)
- **Death or vanishing.** It works, but see Accusation below.
- **Disgrace.** The rival is seen by at least 3 of his own men fleeing in fear, asleep on duty, held, or in a frenzy. It needs no
  death, so it brings no accusation.
- **Unfit.** The rival falls sick and goes home to bed.

**Accusation** (the one-power fix)
- When a rival dies or vanishes, the Temple asks who gains: Oren. Oren is accused **unless** at least 4 people saw him somewhere else
  at that moment (an alibi, from WitnessLog).
- The **first** rival death by a natural sign (SKY, EARTH, FIRE) is excused as an act of heaven. A second one is "no accident", as
  with Suspicion's AGAIN.
- **Two rivals, two kinds.** If both rivals fall to acts of the **same sign kind**, by any means (death, disgrace or sickness), the
  Temple calls it one hand at work and accuses Oren, alibi or not. The why-not banner says "THE SAME HAND TWICE - THEY SUSPECT OREN".
- An accused Oren is marched by two wardens to the cells, about 45 s, shown as a countdown. Freeing him on the way is the Recovery
  route. If he reaches the cells, the night is lost.

**Order matters (the town reacts)**
- If Vey falls first, Brask takes command and doubles the patrols around the barracks yard.
- If Brask falls first, Vey keeps command and stays inside the Watch House with his men. He must be drawn out or reached there.

**Win:** both Vey and Brask out of command, with Oren free. Oren takes command at once.
**Lose:** Oren dies; Oren reaches the cells; dawn.

**Routes**
- Prevention: disgrace or sicken the rivals, with no death and so no accusation.
- Interruption: kill with an alibi made first.
- Recovery: free an accused Oren on his way to the cells.

**Why one power cannot win.** The two rivals must fall to acts of different kinds, or Oren is accused whatever his alibi.

**Playstyles**
| Playstyle | Route |
|---|---|
| Manipulation | the core |
| Elimination | with alibis |
| Stealth | disgrace and sickness leave no body |
| Divine Patronage | Oren is your believer |
| Chaos | panic disgraces |
| Containment | hold a rival in front of his men |
| Destruction, Sabotage | gap |

**Proven-route sketch for each god**
- Ruin: Smite Vey (SKY, excused as heaven's act). Brask's men see him flee a Scatter Strike (EARTH, disgrace).
- Death: Death Mark a stranger by Oren; the body draws a crowd around him (alibi). Death Mark Brask (DEATH). Raise near Vey's men so
  Vey flees (UNDERWORLD, disgrace).
- Veil: Slumber Vey before his men (TRANCE, disgrace). Blight Brask's quarters so he falls ill (PLAGUE, unfit).
- Passage: Windfall GOODS by Oren to draw a crowd (alibi). Skylift Vey out of town (VANISHING). Houndgate at the yard so Brask flees
  (UNDERWORLD, disgrace).
- Decree: Redefine names Vey a criminal, and his own watch seizes him before his men (JUDGEMENT, disgrace). No Leaving traps a group
  around Oren (alibi), then Breath on Brask (DEATH).
- Dominion: Madness on Vey before his men (MADNESS, disgrace). Wisp enthralls Brask's drill (WONDER, held before his men, disgrace).

### 5.5 The Trial: break the trial's conditions

**Fantasy.** A believer, Hesta, will be tried in the square at 3:30. The trial needs its Accuser, its Magistrate, a finished platform
and a crowd. Make the verdict impossible.

**Setup at 0:00** (all in motion from the start)
- **The Accuser** (Brother Cael) walks from the Temple to the square with two wardens and preaches there from 1:30.
- **The Magistrate** works in the Hall and walks to the square at 2:45.
- **The platform**: carpenters build it in the square, finishing at 2:30.
- **The crowd** gathers in the square from 2:00. The trial needs at least 15.
- **Hesta** sits in the Watch House cell and is marched to the square at 3:00.
- Building and route positions *(vary)*.

**Conditions come in three categories**
- People: the Accuser or the Magistrate.
- Place: the platform.
- Crowd: at least 15 at the trial's start.

**Breaking a condition durably**
- People: removed, and the one replacement (a deputy accuser from the Temple, a second magistrate from the Citadel) is also removed
  or cannot arrive before 3:30.
- Place: the platform is broken, and the carpenters' one rebuild is also broken or cannot finish in time.
- Crowd: fewer than 15 can be in the square at 3:30. A scattered crowd regathers once.

**The accused is a fourth category.** Hesta free and out of a gate (on foot, lifted or led) breaks the "accused" category.

**Win:** two categories durably broken **by acts of different sign kinds**. Breaking both people counts once.
- Freeing Hesta alone is not enough. It still needs a second category broken by another kind of act.
- Skylift taking Hesta out, plus Skylift taking the platform, is one kind: no win.
**Lose:** the verdict. The trial starts with every condition met and runs 20 s, shown as a countdown. Dawn also loses.

**The town reacts (Tier 2)**
- One replacement for each person.
- One rebuild of the platform.
- When the town knows a god is here, the wardens around the square double.

**Routes**
- Prevention: stop the platform and the people before 3:30.
- Interruption: break the trial in its 20 s.
- Recovery: free Hesta on the march.

**Why one power cannot win.** The two broken categories must be broken by different kinds of act. Smite on the platform and its
rebuild, plus Smite scattering the crowd, is SKY twice: no win.

**Playstyles**
| Playstyle | Route |
|---|---|
| Destruction | the platform |
| Elimination | the people |
| Manipulation | turn the Accuser; confuse the carpenters |
| Chaos | scatter the crowd |
| Containment | seal the Magistrate in the Hall |
| Sabotage | rot the platform |
| Stealth | quiet removals |
| Divine Patronage | free Hesta |

**Proven-route sketch for each god**
- Ruin: Smite the platform, then again after the rebuild (SKY, place); Scatter Strike on the crowd (EARTH, crowd).
- Death: Death Mark the Accuser and then the deputy (people); Raise the dead in the square (crowd).
- Veil: Blight the platform and its rebuild (place); Doom the Accuser and the deputy (people).
- Passage: Skylift the platform, as a stall, out of the square (place); Houndgate at the crowd (crowd).
- Decree: No Leaving on the Hall door at 2:45 and again (people); Breath in the crowd (crowd).
- Dominion: Discord the carpenters until it is too late (place); Madness in the crowd (crowd).

**Risk.** It is close to the old "stop an event" shape. Kept as the fifth mission by the user's choice (2026-12-01).

## 6. Approaches considered (user picked A, 2026-12-01)
- **A. All five designed on paper, one built first (The Three Omens), then the other four built together.** Picked. Paper catches
  clashes between the missions. The first build proves WitnessLog, the sign kinds and the one-power gate before four missions depend
  on them. Omens goes first because it uses the most of what exists (Town Suspicion's natural looks and excuses, fair life's groups)
  and has the one-power rule built in.
- B. All five built in parallel, as Tier 1 was. Faster if it works, but a flaw in the shared WitnessLog breaks all five.
- C. One mission at a time, design then build. Safest, but slowest, and clashes between missions show late.

## 7. Build order
1. Groundwork (§4): WitnessLog, the sign-kind table and its test, and the Tier 2 gate (god bots and one-power bots). No existing
   reference row may move.
2. The Three Omens, built and gated to §4.3, with a play launcher. **The user play-tests it before step 3.**
3. The Feud, The Mask, The Usurper and The Trial, in parallel worktrees, each gated.
4. The board switch (§4.4), retiring three old board missions. Their reference rows go only with the user's word.
5. One landing for the batch through the landing queue.

## 8. Decisions
**The user's (2026-12-01)**
- New missions, not redesigns; shapes different from Tier 1.
- Tier 1 rules kept, plus the Tier 2 additions in §3.2, including the one-power gate.
- The five missions and all the rule fixes in §5.
- Omens' bell ruling: the bell brings more priests and never turns the Lantern.
- Approach A, with Omens first.

**My calls** (the user may overrule)
- The sign-kind table (§4.2), one kind per power.
- Each mission's deadlines (Omens 4:00, Feud 4:30, Mask 3:00 + walk, Trial 3:30) and the counts (12 per crowd, 12 suspects, 2 Eyes,
  15 for the trial).
- Results titles.
- All five old Tier 2 missions leave the board; the campaign keeps its own two.
- In the Usurper, the first natural death is excused.
- Brawls burn out after about 20 s.
- From the builder check (2026-12-01):
  - the "two kinds" rule built into every mission (§3.2 item 7);
  - in Omens, the opening sign of a natural pair may be any kind, and the priest explains each sign separately;
  - Feud patrols of two plus two;
  - the Mask's timid innocent, what counts as harm, and the shielding escort;
  - in the Usurper, two rivals fall to two kinds;
  - in the Trial, Hesta is a fourth category, and the two broken categories need two kinds;
  - a one-power win blocks the landing.

**Left to the builder:** director and class names; exact positions and vetted lists; tag and plate looks; scripted bot policies;
tuning to the gate; how retired board ids are kept for the campaign and tests.

## 9. Later (not in this design)
- Two household wishes per mission, written in the GDD's eight wish types (user decision 2026-12-05, Wish Rework on
  feat/wish-rework, spec `2026-12-05-kak-wish-rework-design.md`). Each wish names an outcome any route can reach, never a power, and
  is either a **deed** (granted when done) or a **protection** (must still hold at ascent). Candidates:
  | Mission | Wish | Type | Kind |
  |---|---|---|---|
  | Mask | no innocent suspect is harmed tonight | Salvation | protection |
  | Feud | no one dies in my street | Salvation | protection |
  | Usurper | Oren walks free while his family can see him | Reunion | deed |
  | Omens | my child sees a wonder | Devotion | deed |
  | Trial | Hesta's house still stands | Salvation | protection |
  The second wish per mission is left to the wish-building step.
- The sign kinds for Tier 3-5 powers.
- Scaling the Tier 1 families to Tier 2 (the GDD's Tier 1-to-5 tables).
