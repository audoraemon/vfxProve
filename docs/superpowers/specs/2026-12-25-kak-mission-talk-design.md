# Mission Talk: the people of a mission and of a wish speak (design)

Date: 2026-12-25. Status: approved by the user on 2026-12-25 ("Approve, build it").
A fresh reader checked it against the code; the five questions and twenty faults found are settled in the text.
It builds on Town Talk (`2026-12-25-kak-town-talk-design.md`, landed `17895016`, play test passed 2026-12-25).

Marks used here: **[user]** = the user decided it. **[call]** = my own choice, for the user to check.

## 1. Intent

Town Talk gave the town a voice. The people a mission is about are still silent: whoever carries a mission tag or a wish tag
never speaks. So in The Trial a woman is accused, marched and judged, and nobody says a word.

Mission Talk lets these people show what they feel, at the moment it happens. The player should understand each person's
situation from what is said on the map, without opening a panel.

**[user]** Example, The Trial: the accused cries and begs for their life, the crowd is angry about the crime, and the one who
judges passes judgement.
**[user]** The people of a wish are included.

One fact makes The Trial stronger than an ordinary court scene: Hesta's crime is that she believes in the player. She begs
the judge, and she prays to the player.

## 2. Goals, non-goals, anti-goals

**Goals**
- At normal play zoom the player hears the key moments of a mission without doing anything.
- Each main person has a clear feeling that changes with the story: hope, fear, anger, pride, relief, grief.
- People react to what the player does, within a few seconds.
- The people of a wish ask, fear, thank or grieve.

**Non-goals for this round**
- No change to how a mission plays, to a result, to where people walk, or to any number.
- No hints. The player still works out the way alone. **[user]**
- No sounds, no new character art, no new animations.
- No words for Tier 3 to 5, the crusade, the Cube, or trait wishes.

**Anti-goals (a failure even if it works)**
- Words that cover a target, a tag, a countdown or a banner.
- So much talk that the player stops reading it.
- A line that is not true, or that gives away a secret (who the Eyes are in The Mask, where the Informer hides).
- A slower game.

## 3. Approaches

| Way | What it is | Trade-off |
|---|---|---|
| **1. Scenes that react (chosen, [user])** | Each stage of a mission has short written scenes, and there are reactions to what the player does | Most writing, strongest story |
| 2. Mood lines | Each person has a few lines for the present feeling | Quick to write, but nobody answers anybody |
| 3. Scenes plus hints | Way 1, and some lines tell what helps | Breaks the rule that the player finds the way |

How the words show: **out loud [user]**. The other two ways were a mark only (a busy player misses the story) and a subtitle
low on the screen (the eyes leave the town).

## 4. Order of the work

**[user]** The Trial first.

| Round | What | Then |
|---|---|---|
| 1 (this build) | The Trial complete, and the 16 wishes that can appear in it | Play test; the user corrects tone and amount |
| 2 | The other 16 missions, and the other 22 wishes | Play test |

The 16 wishes: moneylender, watchtower, tax collector, child, brother, sign, bailiff, neighbours, bully, pressed, the widow's
house, no soldier dies, the silent bell, the temple, the quiet street, do it unseen.

Round 1 builds everything that is not words, so round 2 is mostly writing.

## 5. What the player sees

### 5.1 Out loud
- The **main people** of a mission or a wish speak out loud: their words open by themselves at normal play zoom.
- Main people in The Trial: the Accuser or the deputy, the Magistrate or the second one, Hesta, her two guards. In a wish: the
  one who prays, and the people the wish is about. One voice from the crowd or a carpenter may answer them in the same scene.
- **At most 2 bubbles out loud at once** on the whole screen. **[user]** Of two scenes, the more urgent goes first (5.4).
- A scene is 1 to 4 lines, each 2.5 to 4 s by its length, as in Town Talk. Only the trial itself has a longer one (section 7).
- Words are at most two rows, about 42 letters, in the Town Talk bubble. The colour shows the feeling.
- Out loud works from zoom **0.7** up. Farther out only marks show, because the people are too small to connect to a bubble.
  **[call]**
- **The words fold away while a power is aimed**, and the scene waits: its time stops, and it goes on after the cast, if it is
  still true. **[call]** The trial's own scene cannot wait, because the verdict does not: it skips lines instead (section 7).

### 5.2 Between the moments
- Between scenes a main person has only a mark, with a picture of the feeling. Zoom in, or rest the mouse on it, to read a
  quiet line. Marks and words then follow the rules of Town Talk (at most 14 marks, 3 open groups close up).
- After a scene its people are quiet for 12 to 20 s, unless something happens. **[call]**
- The crowd round the platform has marks (angry, afraid, curious). Their words open like Town Talk's.

### 5.3 Marks and colours
New pictures: tear, angry face, judge's hammer, praying hands, open hand (thanks). The old ones stay.
New colours: pale blue = sorrow and begging, orange = anger, pale grey = the law. The old ones stay: amber = worry, red = fear,
violet = prayer, cream = daily life. **[call]** The picture always carries the meaning too.

### 5.4 Which scene goes first
1. A reaction to something that just happened. It waits at most 12 s for its turn; then it is old and dropped.
2. A stage of the mission. It waits until its first speaker is on the screen, as long as it is still true, so the player does
   not miss it by looking elsewhere for a moment.
3. A wish.
4. Quiet lines between the moments.
5. Town Talk. Its marks and near words go on beside a scene, but give way where they would lie on it. **[call]**

**Off the screen.** The game already draws an arrow at the screen's edge toward a tagged person. When such a person has a scene
ready, their mark (for example the tear) stands beside that arrow. The words come when the camera gets there. **[call]**

### 5.5 With the tags
- A main person has a name tag ("HESTA - DO NOT KILL"). The bubble stands above that tag, its tail pointing down at it. It
  never covers a tag, a countdown, a banner or the slot bar.
- Round the platform several tags stand close together (MAGISTRATE, PLATFORM, VERDICT IN). There an out-loud bubble may stand
  higher or more to a side, with a longer tail. Only when nothing is free does it become a mark, and tries again.
- Hesta in her cell has no body on the map. **Her voice comes from the cell**: the bubble stands over the tag of the cell door,
  and the tear stands beside the arrow that points there while the door is off the screen. So the player knows her from the
  start and not only from 3:00 on. **[call]**

### 5.6 Body and clothes
Only drawn, never a real change, and only while the person stands still and nothing else claims the body. The pictures for these
moves exist for every citizen; that a person on duty shows them is new. Guards have no kneeling and no pointing. **[call]**

| Who | Move while speaking |
|---|---|
| Hesta | kneels when she begs or prays; cowers when the crowd shouts |
| Accuser | points at her |
| Magistrate | talks; points for the verdict |
| Crowd | points or talks |
| The one who prays a wish | kneels and prays |

**Hesta is always drawn as a woman** (the green dress), and **the Magistrate and the second one in rich clothes** (the yellow
robe). Today the game takes the citizen who stands nearest, so Hesta can look like a craftsman and the judge like a farmer.
Only the picture changes, not who is taken. **[call]**

### 5.7 Where it stays quiet
- As Town Talk: under F1, under pause, in the intro, and when the Options box "Town talk" is off. That one box switches both.
  **[call]**
- New: at the end of a night **one last line** may stand during the slow motion (2 to 3 s), when its speaker is on the screen
  and it keeps clear of the title. A lost night takes the mission's line. A won one takes the thanks of a granted wish.
  **[call]**

## 6. Rules for the words

- **True when said.** A line needs its facts: who is alive, who is there and near enough to answer, what stands, what happened.
  It is checked again right before each line, not only when the scene begins. If a speaker dies in the middle, the scene ends
  there and the reaction comes.
- **Day and night.** About a third of the nights play by day. A line that names the time has a day form and a night form.
- **No hints.** Nobody says what would stop the trial, which way is free, or what is about to break.
- **No secrets.** A line about a hidden person is the same whether that person is the hidden one or not.
- **What the town knows.** Before the town knows that a god is here, only the ones who pray (Hesta and the people of the wishes)
  speak to the god or of its deeds.
- **Tone.** Main people are serious: they really fear, hate and hope. The dark humour of Town Talk stays with the bystanders,
  the guards and the Magistrate's boredom. **[call]** No real religion is named. Nobody jokes about a child.
- **Not everybody hates her.** In the crowd there is always one voice of doubt or pity beside the anger. **[call]**
- A scene is said once a night. Each stage has 2 or 3 scenes to pick from, so a second night of The Trial sounds different.
- The words stand in text files apart from the logic, one for The Trial and one for wishes, so any line is easy to change.

## 7. The Trial, scene by scene

This is a first writing of the real words, one scene for most moments. The build adds one or two more for each stage. Times are
the mission's own; they pass faster after the bell has rung. "Tonight" is "today" by day.

**0:00 to 1:30, before it begins**

| Moment | Words |
|---|---|
| Hesta, from the cell | "Are you there? It's dark in here." / "I never stopped praying to you." |
| The Accuser and a guard at the Temple | "Tonight she answers for it." / "And if her god answers?" / "Then it answers to me." |
| The two carpenters, across the platform | "How high do they want it?" / "High enough to see her cry." |

**1:30 the Accuser preaches, 2:00 the crowd comes**

| Moment | Words |
|---|---|
| The Accuser and a bystander | "She prayed to a god that is not ours!" / "Who did?" / "Hesta." / "She mended my coat." |
| The angry crowd | "My barn burned. That was her." / "She was asleep." / "That's how they do it." |
| The voice of pity | "She sat with my mother all winter." / "Not so loud." |
| Quiet lines of the Accuser | "One light. One god." / "We warned her. Twice." |

**2:30 the platform is ready, 2:45 the Magistrate comes**

| Moment | Words |
|---|---|
| The two carpenters | "It's finished!" / "Is it safe?" / "For whom?" |
| The Magistrate on the way | "Let us be quick. I have guests." |
| The Magistrate on the platform | "Is there proof?" / "She prays, Your Honour." / "To whom?" / "That is the proof." |

**3:00 Hesta is marched to the square** (about 12 s of walking)

| Moment | Words |
|---|---|
| On the way, Hesta and a guard | "I only prayed. Please." / "Walk." / "I never hurt anyone." |
| In the square, Hesta and the crowd | "Shame on her!" / "You know me! All of you!" / "We thought we did." |
| Hesta alone, on her knees | "Please. If you can hear me." |

**3:30 the trial runs, 20 seconds.** This is the one long scene:

> 1. Magistrate: "Silence. I will judge."
> 2. Accuser: "She called a strange god to our door."
> 3. Hesta: "It listened. You never did."
> 4. Crowd: "Guilty! Guilty!"
> 5. Magistrate: "Will no one speak for her?"
> 6. Hesta, on her knees: "Now. Please. Now."

It fits itself to the time that is left, also when the clock runs faster or the player aims: line 6 always comes last before the
verdict, then 2 and 4 are kept, then the others. When the trial was stopped and starts again, it is short: Magistrate: "Again.
From the start." / Hesta: "Now. Please. Now."

**One thing is broken for good, and the trial never starts.** Then everybody waits in the square until the player breaks a second
thing, or dawn comes:

| Who is still there | Words |
|---|---|
| The crowd | "Is there a trial or not?" / "They won't say." |
| The Magistrate and a guard | "How long must I stand here?" / "Until somebody knows, Your Honour." |
| The Accuser | "We wait. All night, if we must." |
| Hesta | "Nobody judges me. Is that you?" |

**What the player does**

| What happened | Words |
|---|---|
| The Accuser is dead, before he preached | "He had a whole speech ready." |
| The Accuser is dead, after he began | "He stopped in the middle of a word." / "Which word?" |
| The Accuser is gone, alive | "Where did the Accuser go?" / "Look busy." |
| The deputy arrives, after the first one had begun | "Where did he stop?" / "At 'guilty'." |
| The second Magistrate comes | "Where is the first one?" / "Don't ask, Your Honour." |
| The platform falls, and they build again | Carpenter: "That was good wood!" / "They want it again." |
| The platform falls under the Magistrate | "Who built this?!" |
| It falls a second time | Carpenter: "I'm not building a third." |
| The crowd comes back | "Are we going back?" / "I left my chair there." |
| Hesta's guards are gone | Hesta: "They let go. They let go!" |
| Hesta gets out of a gate | Hesta: "You heard me. You heard me." |
| The trial stops while it runs | Magistrate: "Order! I want order!" / Hesta: "Was that you?" |
| The town learns that a god is here | Accuser: "You see? She called it here!" / Hesta, if she is in the square: "I did." |

**After the win.** Often one of the main people is gone by then, so each one who is still there has a line of their own:

| Who | Words |
|---|---|
| The Magistrate | "No verdict tonight. And I had guests." |
| The Accuser | "This is not over." |
| Hesta in the square | "Nobody judged me. You heard." |
| Hesta in the cell | "It's quiet out there. Was that you?" |
| Hesta is still marched out at 3:00 (the game does that) | Hesta: "Why? It's over." / Guard: "Nobody told us." |
| The crowd | "So was she guilty?" / "Nobody finished." |

**The last line of a lost night**

| End | Words |
|---|---|
| The verdict | Magistrate: "Guilty." |
| Hesta dies in the square | Crowd: "She's dead. Nobody even judged her." |
| Hesta dies in the cell | whoever stands near the Watch House: "She was still in there." |

When Hesta dies after the win, the night goes on. The crowd says: "It was over. And now she's dead."

## 8. The wishes

Each wish gets words for these moments. A moment is left out where nobody is there to speak.

| Moment | When | Who speaks |
|---|---|---|
| The prayer | early in the night, once the one who prays is on the screen | the one who prays |
| Fear | see below | the one who prays, or the one in danger |
| The other side | when they stand near, or act | the bully, the bailiff, the soldier, the press gang, the cruel collector |
| Granted | at once | the one who prays, or the one who was saved, if still in the town |
| Not answered | when the wish fails in the night | whoever is left alive of them |

**When fear speaks.** Somebody walks to take a person or to a door (child, pressed, bailiff): when that walk begins. A place or a
street must stay whole, or nobody may see: when a danger lands near it. All others: once, when half of the night is gone. A wish
that nobody granted says nothing more at the end. **[call]**

Eight of the sixteen wishes have only the one who prays (the houses, the watchtower, the sign, the temple, the bell, the quiet
street, do it unseen). The others have a second person who can speak.

Examples:

| Wish | Prayer | In between | Granted | Not answered |
|---|---|---|---|---|
| Save my child (a grown one; the town's children are never used) | "That soldier wants my child. Please." | "Mother!" / Soldier: "Keep walking." | "You're here. You're here." | "I prayed. I prayed." |
| Free my son from the press gang | "He's all I have." | Son: "I'm no soldier!" / "You are now." | Son: "I'm going home." | "He never even had boots." |
| Scare off the bully | "Make him afraid. Just once." | Bully: "This street is mine." | "Did you see his face?" | "He'll come back. He always does." |
| Get my brother out | "Get my brother out of here." | Brother: "I can't stay. I can't leave." | "He's out. He's really out." | "I only had one brother." |
| Spare the temple | "Spare the temple. I was wed there." | "That was close. Please, not the temple." | "It still stands. Thank you." | "We were wed there." |
| Do it unseen | "Whatever you do, don't let them see." | "Did they see? Did anyone see?" | "Nobody saw. Nobody knows." | "They saw. They'll blame us." |

A wish that must hold until the end (the temple, the widow's house) is granted when the god leaves, so its thanks are the last
line of that night (5.7).

The one who prays is often no relative of the person in the wish: the game picks both by chance. So lines say "my son" only in
wishes where the wish's own text says it, and the widow's neighbour speaks for the widow.

## 9. Constraints

- **Decoration only**, as Town Talk **[user]**: it moves nobody, changes no mind, timer or result, and has its own random
  numbers. Proof as before: all recorded runs give the same results with talk on.
- **Off** in tests, reference tools, FLOW and captures, unless asked for by an argument.
- **Frame rate**: Town Talk and Mission Talk together stay within 1.5 frames a second of talk off, and at most 4 extra draw
  calls. Asking a mission for its people must not build its tags anew (that cost up to 2.6 ms before).
- A person can be freed at any moment: key by instance id, check before use.
- A mission gives its people and their state through one new read-only question. The talk decides nothing for the mission.
- Files of the crusade session stay untouched: `src/game/war/*`, `src/game/mission/crusade_director.gd`.
- The repository is public: no private names.

## 10. How it is put together

| Part | Job |
|---|---|
| Mission talk (new, beside Town Talk) | Watches the mission and the wishes, picks scenes, keeps their time and order |
| The mission's director (small addition) | Answers: who are the main people now, where do they stand, which stage is it |
| The wish (small addition) | Answers: who prays, who is in it, how does it stand |
| Scene words (new, one file for The Trial, one for wishes) | Only words and the facts each needs |
| Talk layer (changed) | Out-loud bubbles, above the tags, with a longer tail where tags are stacked; a voice from a place; a mark beside an edge arrow; waits while aiming; one line in the ending |
| Marks (changed) | Five new pictures, three new colours |
| Person (small addition) | A drawn move while speaking, also on duty |

## 11. Done means

1. Every moment of section 7 was seen in the real game, in pictures, and every line is true there.
2. The 16 wishes have been seen speaking: prayer, granted and not answered.
3. All recorded runs are the same with talk on; the suite, the references and FLOW pass on GitHub with nothing re-recorded.
4. Frame rate inside the budget of section 9, with the numbers written down.
5. Tests: at most 2 bubbles out loud; no bubble on a tag or banner; a scene waits while aiming and goes on; the trial's scene at
   normal, 1.5 and 2 times the clock; a dead or freed speaker; a night that ends in the middle of a scene; the Options box;
   each line fits two rows.
6. A "Play - Mission Talk (The Trial).bat", and the user's play test.

## 12. Left to the builder

Names of classes and files, how the text file is written, how often the facts are read, exact pixels of the marks and of the
place above a tag, fades, and how a voice from a place is told to the talk layer.

## 13. Later, not now

Short murmurs and crying as sounds, the crowd's roar at the verdict, words for Tier 3 to 5 and the crusade, and lines that
remember an earlier trial ("They tried another one last week").
