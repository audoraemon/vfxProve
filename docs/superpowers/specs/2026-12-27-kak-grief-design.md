# Grief: the town mourns its dead (design)

Status: draft, waiting for the Game Director's approval. Branch `feat/grief`, cut from `feat/staging` 1ff76a7f.
Points marked **[call]** were decided by Claude and are open to correction.

## 1. Why

The Game Director asked how to make the town more lively and more real after Town Talk and Mission Talk (2026-12-27), and chose
grief. Today people run from a danger, wait, and go back to their day. Nobody misses the dead. A kill should leave somebody behind.

What the game already has:
- Families: everyone in a house shares `CitizenProfile.family`, and a child knows its family's grown-ups (`Person.kin`).
- The poses `pray` (on the knees) and `cower`, shown by `Person.act_on()` without touching the person's mind.
- Words out loud at normal zoom, quiet marks that open close up, the sorrow colour and the tear mark (Mission Talk).
- `TownMemory`, which knows which deaths the town could have noticed.
- `ElbowRoom`, which already draws people a little aside of where the rules have them, with `foot_px()` and `seen_ground()` for whatever
  must follow the picture.

What it does not have: any reaction to the death of one's own family, names for ordinary people, or a trace at the place of a death.

## 2. Goals, non-goals, anti-goals

**Goals**
- When someone dies in sight of their family, the player sees and reads that somebody lost them.
- The loss lasts: the family carries it for the rest of the night, and the place is remembered.
- It is true: only people who could know of the death mourn it, and the right person is named.

**Non-goals for this round**
- Nobody walks anywhere because of grief. No gathering at the body, no funeral, no grave.
- No effect on faith, suspicion, alarm, missions or Devotion. No hints.
- No new sounds and no PixelLab art. No grief of soldiers or animals. Nothing carried over to the next night.

**Anti-goals (a failure even if it works)**
- A mission result or a recorded reference run that changes.
- A joke beside a weeping person.
- Twenty people crying the same line after one large power.
- Grief that hides a target, a tag or a mission scene.

## 3. Approaches

| | What it is | Gives | Costs |
|---|---|---|---|
| **A. Shown only (picked)** | Those already near react where they stand; the place gets flowers | No mission result changes, small | They mourn at a distance, when and for as long as they happen to stop |
| B. They go to the body | Family walks back and kneels there, neighbours gather | The strongest picture; mourners can be used as bait | People stand in new places: every mission is tested and balanced again |
| C. Grief is a rule | B, and mourners change faith, anger or the alarm | A new system to play with | The largest; balance work in every mission |

The Game Director picked A on 2026-12-27. B can follow as a round of its own and reuse the words, names, poses and flowers.

## 4. What the player sees

1. **The cry.** Within about a second of the death, one person near cries out the name, out loud at normal zoom: "Robin! ROBIN!"
   Whoever is in danger still runs; the words run with them.
2. **The weeping.** From the first moment a tear mark stands over whoever lost somebody. Once they are out of danger and stop
   anywhere, they fall to their knees, turned to the place, with one or two lines: "Get up. Robin. Get up." A child of the family stands beside, silent.
3. **The comfort.** Somebody standing close by may answer once: "Come away from there."
4. **The rest of the night.** The family's talk is about the lost one, and the tear mark shows over it. Nobody jokes near them.
5. **The place.** Later, when people walk past, they leave a candle by night and flowers by day, up to three. The player sees by the
   small lights where he has killed.

## 5. Who mourns

For each death of a citizen the town could have noticed, look for mourners among the living who are out of doors. Grief has its own
filter: that of `TownMemory._on_enemy_killed()` (not a hidden, hushed or vanished death, a doom's only when somebody saw it), except
that a child's death counts here, and a soldier's does not.
1. **Family**: the same `family`, within 10 units of the place (shorter at night and in dusk, by `Crowd.sight_scale_at()`).
   The nearest grown-up cries; up to two grown-ups and the children of the family weep.
2. **A friend [call]**, when no family is near, within 6 units and one only: whoever was in a conversation with the dead in the last 30
   seconds, else one who works at the same workplace, else a neighbour, whose home stands within 3 units of the dead one's.
   (Neighbours were added on 2026-12-27 after a measurement: without them 53% of the Capital's people have a mourner near, with them
   about 85%; Aldermere 78% and about 94%.)
3. **Nobody**: no cry. The place may still get its candle or flowers.

Never a mourner: a soldier; anyone with a mission tag, in a written scene or on a director's duty; anyone held by a power, mad, asleep
or sick unto death.

The death of a **named** person of the mission is left to its written scenes: no cry and no weeping. Named means alone in their role
in the director's `talk_cast()` (Hesta, the Accuser). A role held by many (the crowd of The Trial) is not named: they are mourned, and
they mourn, like anyone.

**Many deaths at once.** One cry in any 6 seconds, the nearest to the middle of the screen first. At most 4 people weep at a time, one
per death; a family that lost several names only one. All who lost somebody still carry it for the night.

**A child who dies [call].** As in Town Talk, nobody speaks of it: no cry, no name, no line. A grown-up of the family kneels in silence,
and the place gets its flowers.

## 6. When they weep, and for how long

Measured on 2026-12-27 on GitHub (a throwaway probe, Aldermere and the Capital, two nights each, four Smites a night; 15 Smites
killed a citizen):

| | |
|---|---|
| Smites with family of a dead person within 10 units (children counted) | 12 of 15 |
| Smites where one of that family stayed free for 3 seconds or more in the next 14 | 7 of 15 |
| Aldermere's people with family within 8 units on a calm night | about 78% |
| The Capital's (two in five of its families are one person alone) | about 50% |

This is a small sample, and it did not separate children, who do not cry out. So the cry can come most of the time, but the weeping at once only about every second time: the others are still running or are sent on.
Grief may not stop them, so it waits for them instead. (Measured in Aldermere: the first pause lasts about a second, for the routine
sends a frightened person on at once; at one of their next stops all four mourners followed stayed 20 seconds.)
- **Free** means: mind calm or recovering, no goal, and at least 8 seconds left of the stay the routine has given them. The first time a
  mourner has been free for half a second, within 90 seconds of the death and wherever that is, they kneel. If fewer than 3 of 4 deaths
  with a mourner end in somebody weeping, the Game Director is told before more is built.
- It ends when they get a goal, are frightened, are taken by a power or a scene, or after 20 seconds. Each mourner weeps once. Grief never
  delays anybody: the routine sends them on when it would have.

**Kneeling on one spot.** People who look at rest shuffle: every second or so they take a few steps, up to 0.6 units about their place. A
kneeling person would slide on their knees. So the mourner is **drawn** on the spot where they knelt, through the offset `ElbowRoom`
already draws people aside with, while the rules have them where they really are. When the two are more than 1 unit apart, they get up.
`foot_px()` and `seen_ground()` follow the picture, as they do for everybody drawn aside.

No cry or weeping during the evacuation or the collapse, and none in the last scene of the night.

## 7. Names

Ordinary people have no names today, and a name is what makes the cry work. Each citizen gets one from a list of 40 or more, picked by a
hash of the person, so no random stream moves. **[call]** The names suit a man or a woman alike (Robin, Wyn, Merle, Perrin), because the
game does not record which a person is. None is the name of a figure in a mission, a wish or the war. No two people of one family share
one. The name is seen only in grief; no tag shows it.

## 8. The words

In `src/game/talk/grief_text.gd`, one table of rows with the facts each row needs, checked as Town Talk's are. `{name}` stands for the
dead. About 60 rows, each line at most 42 letters with the longest name put in:

| Set | Rows | Needs |
|---|---|---|
| Cry | 10 | the town calm or knowing |
| Weeping | 16 | family or friend; calm, uneasy or knowing; the look of what killed |
| Comfort | 10 | — |
| Later, two people | 14 | family with anyone; family with family |
| Later, alone | 10 | — |

- The family is never funny. A neighbour may be dry, never cruel: "Did he suffer?" "It was quick." "How do you know?"
- No line says husband, sister or son: the game does not know. No line says "he" or "she" of the dead.
- Once the town knows a god is there, the lines may speak to it: "We prayed to you. We prayed!" Before that nobody blames a god.
- Children have no lines.

## 9. How it fits the talk that exists

- Grief is a third voice beside `TownTalk` and `MissionTalk`: `src/game/talk/grief.gd`, a node the mission makes and drops with them.
  It borrows people from Town Talk as Mission Talk does.
- **One owner at a time.** `TownTalk.lend()` keeps no owner today, so Mission Talk could take a mourner and later give back somebody it
  no longer holds. `lend()` and `take_back()` therefore learn who borrowed. A mission's scene may take a person from grief, and grief
  lets go at once and leaves the pose alone; grief never takes one from a scene.
- **Order of voices:** a mission's scene first, then the cry, then everything else. There are never more than 2 bubbles out loud. A
  scene uses both, its present line and the faded one before it; a cry then takes the faded one's place and does not wait. A weeping
  line waits until no scene speaks. While a power is aimed, words fold away as they do now.
- The cry and the first weeping line are out loud, seen from zoom 0.70. Comfort and later talk are quiet marks that open close up. **[call]**
- `TownTalk` gets one topic above all others, `&"grief"`, true for a group that holds somebody who lost someone tonight. A group within
  6 units of a weeping person says nothing.
- The Options box "Town talk" switches grief off too, flowers and poses included. **[call]**
- Off wherever Town Talk is off: the Cube, the War Field, crusade nights, remembrances, tests and reference tools.

## 10. Candles and flowers

- For every citizen the town could know to be dead, family near or not. Soldiers get none: their own carry them away. **[call]**
- From 20 seconds after a death, below the evacuation: each time a calm grown-up walks past within 1.5 units, one is laid, with at least
  15 seconds between two and at most three at a place. By night the first is a candle; by day all are flowers.
- Drawn in one node under the people, from one small texture: the flower pictures that exist and a candle of a few pixels with a soft
  painted glow. No light is added to `LightField`.
- At most 12 places; deaths within 2 units share one. Never on water, a doorway or blocked ground: then there is none.
- A power that lands on them, or a building that falls on them, takes them away.

## 11. Limits it must keep

- **No result changes.** Grief sets no goal, mind, anchor or stay and draws from its own generator. Proof: all recorded reference runs
  on GitHub with grief forced on, each run printing how many wept, so a run in which nobody mourned proves nothing.
- **Frame time.** At most 0.1 ms a frame in the real game with 4 weeping and 12 places, measured in one run by the talk's own cost tool,
  and no extra draw call beyond the flowers' one. Nothing measurable while nobody has died.
- Freed people: every list is keyed by instance id and checked before use.

## 12. How we know it works

1. Tests for who mourns (family, friend, nobody; hidden deaths; cast members; tags), the limits after many deaths, names, the text rules,
   the flowers' rules, and everybody given back at the end.
2. The scripted nights print each cry, line and place, the seconds from death to weeping, and the deaths nobody wept for. Every line is read.
3. Photos of played nights by day and night, at three zooms, looked at before landing.
4. The proof of section 11, the full suite on GitHub, FLOW alone on the laptop.
5. Then the Game Director's play test: "Play - Grief.bat".

## 13. Later, not now

Way B, funerals and graves, soft sobbing sounds, soldiers who mourn a comrade, a cry when guards find a hidden body, and candles still
standing the next night (the scars of last night).
