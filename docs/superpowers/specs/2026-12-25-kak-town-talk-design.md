# Town Talk: the town remembers (design)

Date: 2026-12-25. Status: approved by the user on 2026-12-25 ("I approve the design").
From the #ideas post "Adding some conversation text on citizen npc". Mock-up pictures are in that post.
A fresh reader checked this document against the code; its seven questions and two corrections are settled in the text.

Marks used here: **[user]** = the user decided it. **[call]** = my own choice, for the user to check.

## 1. Intent

The player is a god who does terrible things to a town. Today the town screams and runs, then says nothing about it.
Town Talk gives the town a voice: citizens who already stand together hold small conversations about what the god just
did, what happened on the last nights, what is coming tonight, and their own small lives.

It should make the player feel two things: "these are people", and "they noticed what I did".

**[user]** What people say must relate to coming events and to the god's past actions.
**[user]** Far away the player sees a symbol; close up, the words.

## 2. Goals, non-goals, anti-goals

**Goals**
- From far away the player sees where people talk, and which groups talk about the god's deeds.
- Close up the player reads short conversations, two or more people answering each other.
- The town reacts within seconds to a power it saw, and remembers the last nights in that town.
- Every line is true: nobody speaks of something that did not happen.

**Non-goals for this round**
- No hints, clues or rewards in the talk. Missions play exactly as they do now.
- No new sounds, no new paintings, no change to where people walk.
- No talk from soldiers, animals, or people inside houses. **[call]**
- No talk in the Cube, the War Field, a crusade night or a Remembrance. **[call]**

**Anti-goals (a failure even if it works)**
- Boxes that hide the town, a target or a mission tag.
- The same line heard again and again.
- A line that lies, or that gives away a mission's secret (who wears the Mask, where the cellar is).
- A slower game.

## 3. Approaches

| Way | What it is | Trade-off |
|---|---|---|
| 1. Loose lines | One person, one line, picked by topic | Cheapest. Feels like signs, not talk |
| **2. The town remembers (chosen, [user])** | Groups answer each other; the town keeps a small memory of each night | More words to write, one small addition to the god's save |
| 3. Talk that matters | Gossip spreads, changes Suspicion, gives hints | Changes missions, needs new balance and new reference runs |

Way 2 was chosen because it gives the feeling that was asked for without touching how missions play. Way 3 can be built
on top of it later.

## 4. What the player sees

### 4.1 Far away: the mark
- **[user]** A small speech mark over the group: `[...]` for daily life, a small topic picture when the group talks
  about the god's deeds or about tonight.
- Pictures: lightning, fire, wind, water, cracked ground, sickness, skull, eye (something unnatural, or "a god is here"),
  bell, sword (soldiers, a crusade), sun over a hill (tonight), candle (faith). **[call]** **[review]**
- Colour tells the mood: cream = daily life, amber = worry, red = fear, violet = believers. **[call]** The picture always
  carries the meaning too, so colour is never the only sign.
- One mark for each group, never more than **14** on screen. When there are more groups, those about the god's deeds and
  those nearest the middle of the screen come first. **[call]**
- A mark keeps the same size on screen at every zoom.

### 4.2 Close up: the words
- **[user]** The words open when the player zooms in, or when the mouse rests on a mark.
- Zoom: they open from zoom **1.15** and close again under **1.05**, so they never flicker at the edge. Normal play zoom
  is 0.85, the closest is 2.4 (it was 1.6 when this was written). **[call]**
- Zoomed in, the **3** groups nearest the middle of the screen open. The others keep their mark. **[call]**
- Mouse: resting **0.25 s** on a mark opens that group at any zoom; it closes 0.4 s after the mouse leaves. **[call]**
- **[user]** Never while a power is being aimed. **[call]** While a power is picked, all words also fold back into marks,
  so the player always has a clear view of the target. They open again after the cast.
- The one who speaks has the bubble, with its tail over that person's head. The line before it stays a moment, faded,
  over the other person, so it reads as question and answer. **[call]**
- A bubble has at most two lines of text, about 42 letters in all.

### 4.3 In danger
- When a danger lands, conversations near it stop at once. Up to **4** people shout one short thing: "Fire!", "Run!",
  "The roof!" The shout lasts 1.2 s. Far away it is a red mark with the topic picture. **[call]**
- "The roof!" only for what has a roof: a bridge, a dock, a stall or a tower gets "Look out!" or "Get back!". Children
  never shout. In a hushed town or place nobody shouts, and a fall in a veiled place or a hushed town is neither shouted
  at nor talked of. **[review]**
- Calm groups farther away, who saw it, turn to it as their next topic.

### 4.4 Where it stays quiet
- Bubbles and marks lie under the game's own plates, tags and banners. A bubble that would cover a plate or a mission
  tag folds back to its mark.
- Someone who carries a mission tag, a wish tag or a witness's thought ("JUST A STORM") never has a mark or a bubble,
  nor does anyone a mission holds.
- Hidden with the rest of the interface (F1), under pause, during the intro and at the end of the night.
- The Options panel has a new tick box, **Town talk**, on at first. **[call]**

## 5. What people talk about

### 5.1 Topics, in order
A group that starts a conversation takes the first topic below that is true now, except that each step down has a fair
chance, so one topic never fills the whole town. Of the talks on screen, once there are 4 or more: what just happened and
how strange it is up to a half, last nights up to a third, coming nights and tonight up to a quarter each. **[review]**

| # | Topic | True when | Mark |
|---|---|---|---|
| 1 | What just happened | The group saw a power, a death or a building fall in the last 60 s | the look, amber or red |
| 2 | How strange this night is | The town is uneasy, or it knows a god is here | eye, amber or red |
| 3 | Last nights | The town remembers something (section 6) | the old deed, amber |
| 4 | Coming nights | A crusade marches on this town (the World Map warns of it too, from 2 nights before) | sword, amber |
| 5 | Tonight | The mission has lines (section 5.3) | sun over a hill, cream while calm, else amber **[review]** |
| 6 | Faith | One of the group is a believer | candle, violet **[review]** |
| 7 | Daily life | Always | `[...]`, cream |

### 5.2 How a conversation goes
- Two or three people, 2 to 4 lines, each 2.5 to 4 s by its length. Then the group rests 6 to 14 s. **[call]**
- Roles matter: a baker talks about bread, a child asks questions, a washer complains about soot, a merchant complains
  about everything. A line can ask for one role; without that role in the group it is not used.
- A lone merchant or baker by day now and then calls out: "Hot bread! Yesterday's price!" **[call]** **[review]**
- A child talks only with one grown-up, in lines written for the two of them. A child with no grown-up near says nothing.
  **[review]**
- **No line comes twice in one night** while unused lines of its topic are left.
- Halcyon's Faithful, who watch for the god, talk like everybody else. Nothing marks them: in some missions finding them
  is the player's work. **[call]**
- When fewer than 3 groups are on the screen (above the slot bar), one person standing alone there may mutter a single
  line, so a close look at a quiet night street is not silent. **[call]** **[review]**
- What they say follows what the town believes. While the town is calm they explain a storm away. When it is uneasy they
  doubt. When it knows, they say it.

### 5.3 Tonight
- Lines about tonight speak only of what everybody in town knows: the tax collector is coming, the fair is on, there
  will be a trial.
- They never speak of what the god wants, never give a route, and never touch a secret of the mission. Each mission's
  lines are checked against its brief for this.
- A mission's lines stop once its main goal is won. "Quiet night" is said only while nothing has been seen, died, fallen
  or rung. **[review]**
- Written this round: what Endless Night deals now. That is the ten missions of Tier 1 and Tier 2, the five older Tier 2
  missions the Capital still plays (Mira's House, Broken Lanterns, Bell-Ringers, Market Panic, The Informer), and the
  first two Hunts. Every other mission uses general lines ("Early to bed. Bar the door."). **[call]**
- About a third of nights play in daylight, and some missions always do. A line that names the time has a day form and a
  night form ("today", "tonight"). A line that only fits the dark is used only in the dark.

### 5.4 The tone, with examples
**[user]** Plain words with dark humour. The humour comes from ordinary worries beside terrible events. Nobody jokes
about a hurt child, and no real religion is named.

| Topic | Example |
|---|---|
| Just happened, calm town | "Lightning. From a clear sky." / "It happens." / "Three times?" |
| Just happened, fire | "The granary is burning!" / "All of it?" / "The bread too." |
| Uneasy | "My mother says a god is angry." / "Your mother says that about the soup." |
| The town knows | "It's a god. It has to be." / "Which one?" / "Does it matter?" |
| Last night, target dead | "The tax man is dead." / "Good. Who do we pay now?" |
| Last night, many dead | "Who lives in that house now?" / "People who haven't heard." |
| Last night, building fallen | "The tavern stands again." / "They always start with the tavern." |
| Last night, god failed | "The collector got through." / "Then hide the good spoons." |
| Last night, bell rang | "Did you sleep?" / "With that bell? I prayed." |
| Coming crusade | "Knights are coming. Hundreds." / "To save us?" / "From us, I think." |
| Tonight, tax collector | "He comes tonight." / "I have nothing left." / "He takes that too." |
| Tonight, the trial | "Did she do it?" / "There's a trial. Someone did." |
| Faith, a believer | "I asked, and it answered." / "What did it say?" / "It doesn't say. It does." |
| Daily, baker | "Bread's smaller." / "The price isn't." |
| Daily, washer | "Ash on the sheets again." / "Call them grey." |
| Daily, child | "Why is there a hole there?" / "Eat your bread." |

About **220** short conversations this round: about 60 daily, 45 for what just happened, 35 for last nights, 55 for
tonight, 25 for the rest. **[call]** I write them. They sit in one text file apart from the logic, so the user can read
and change any line.

## 6. What the town remembers

- **This night:** the powers the town saw (by how they look: lightning, fire, storm, flood and so on), who died, which
  buildings fell, the bell, and whether the town became uneasy or knew.
- **Past nights:** for each town, the last **3** nights: the mission, won or lost, up to three looks seen, how many died
  (none, a few, many), up to two kinds of building that fell, whether the bell rang, whether the town knew. **[call]**
- **The town starts each night whole again**: its buildings stand and its houses are full, because the game rebuilds it.
  So lines about past nights speak of the rebuilding and of the new neighbours, never of a ruin or an empty street that
  is not there. **[call]**
- It is saved with the god, so each god has its own memory in each town, and a new god starts with a clean town.
- An old save has no memory. It loads as before, and the first night played fills it.
- A night the player gives up counts as a lost night with what was seen until then. When the game is closed in the middle
  of a night, only "this mission, lost" is remembered. **[call]**
- A crusade counts as one of the three nights: the town held, or the town fell. It gets a few lines of its own. An Awaken
  rite does not count, because it happens outside the town. **[call]**
- Older nights are spoken of less: last night most, three nights ago least.
- In a mission outside Endless Night (campaign, board, DEV) there is no past; people talk about this night only.
- The tick box in Options hides the talk only. The town still remembers. **[call]**

## 7. Constraints

- **Decoration only.** Talk never moves a person, never changes a mind, a timer, the bell, Suspicion or a mission, and
  never draws from the game's own random numbers. Proof: a run with talk on and the same run with talk off give the same
  checksums. (Changed while planning: no new tool. `behaviour_check.gd` plays whole missions with real powers in both
  towns, so with talk on it must give the checksums already recorded.)
- **Off** in the reference tools, the test runner, FLOW, scripted runs and captures, as the town's animals are, unless a
  run asks for it with an argument.
- **Frame rate** is bound by draw calls. Budget: within 1 frame a second of talk off, and at most 6 extra draw calls far
  and 15 near, in Aldermere and in the Capital, at zoom 0.5, 0.85 and 1.6. Measured in one worktree, on and off in turn.
  Over budget means fewer marks before anything else.
- Marks come from one small texture made in code, so they batch. Nothing redraws while nothing changes.
- The group search never walks the whole crowd in one frame.
- A person can be freed at any moment: key by instance id, check before use.
- Files of the Crusade session stay untouched: `src/game/war/*`, `src/game/mission/crusade_director.gd`.
- `feat/people-hd` (bigger people, zoom up to 2.4) lands separately: place marks by `tag_top()`, never by a fixed height.
- Fonts and sizes follow `UiTheme.font_for()` and `px()`; text stays sharp at every window size.
- The repository is public: no private names, no licensed sounds.

## 8. How it is put together

| Part | Job |
|---|---|
| Town talk (new, beside the crowd) | Finds groups of 2-3 calm people within 1.3 units, picks topics and lines, keeps time. Own random numbers |
| Town memory (new) | Collects this night; packs it for the save; answers "is this true?" for a line |
| Talk text (new) | Only words: topic, needs (role, mission, look, state), lines |
| Talk layer (new, in the interface) | Draws marks and bubbles, under the HUD's own things |
| Person (small change) | A drawing offset and a facing, used only while talking |
| God's save (small change) | One new field: town -> last 3 nights |
| Options (small change) | One tick box |

**Two people on one spot.** Measured: by day up to half of the standing people share one exact spot with somebody (43 of
105 in Aldermere, 103 of 187 in the Capital); at night about one in six (15 of 77 and 21 of 140). Talkers there are **drawn** side by side, about 7 pixels apart, facing each other. Their real
place does not move. **[call]** Only those drawn nearer than 7 pixels move, by what is missing, eased over 0.25 s.
**[review]**

**Are there enough groups?** Yes, so nobody has to walk anywhere new. Groups in the whole town at any moment, after the
first 20 s:

| Town | By day | At night, with the night's rules (many people stay indoors) |
|---|---|---|
| Aldermere, 260 citizens | 21 to 28 | 11 to 20 |
| Capital, 504 citizens | 28 to 50 | 15 to 26 |

**A walker leaves.** If one of the group leaves, gets a goal, is frightened, dies or goes indoors, the conversation ends
and its bubble closes. Nobody waits for a line to finish.

## 9. Done means

1. The recorded checksums again with talk on, with powers cast in the run, in Aldermere and the Capital.
2. The full suite and all references pass on GitHub with no reference changed.
3. Frame rate inside the budget of section 7, numbers written down.
4. Tests: every line fits two rows; no line repeats while others are left; every memory line needs its recorded fact;
   held and tagged people never talk; old, damaged and oversized saves load; freed people; the tick box.
5. Real pictures far and near, in both towns, by day and by night, looked at.
6. A "Play - Town Talk.bat" for the user, and the user's play test.

## 10. Left to the builder

Names of classes and files, the shape of a line in the text file, how groups are found cheaply, the exact pixels of the
marks, fades, how a bubble picks its side near the screen's edge, and which buildings share a word ("house", "stall").

## 11. Later, not now

Guards who grumble, short murmur sounds, a line that hints at a wish, gossip that spreads (way 3), talk on crusade
nights, lines for the missions of Tier 3 to 5 as they come back.
