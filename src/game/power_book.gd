class_name PowerBook
extends RefCounted
## The draftable powers: Might price, cooldown (seconds), how they are aimed, their effect script and icons, and
## their Authority (v0.08: the draft's tabs).
## Prices are the loadout budget (v0.08): a mission's draft may spend its Might capacity on them, and nothing
## is spent once the mission runs. Cooldowns follow spec §2's rule of thumb, the larger of the old cooldown and 3x
## the old DP cost. Aim "drag" = press at the start point, drag the direction, release; aim "whisper" (v0.08) = press
## on a person, drag to where they should go, release; aim "two clicks" = one click for each of the power's two places
## (Mirrorfold Passage, Divine Congregation). The quiet powers (v0.05, "quiet") register no danger for the
## town and raise no alarm when cast (Crowd.on_cast()): Silent Doom's deaths count only if someone saw them, Blight
## adds one alarm; a quiet power with an "alarm" unsettles the town by that much when cast. A power with "modes" is cast
## in one of them (Targeting: Q and E step through them; the effect is told which in extra["mode"]); a mode may aim
## its own way ("aim"), cover its own ground ("area") and wait its own cooldown ("cooldown", mode_cooldown()).
## A row's "look" (Town Suspicion) is what the town takes the cast for; see look().

const POWERS := [
	{"key": "doom", "name": "Silent Doom", "path": "res://src/fx/quiet/silent_doom.gd",
		"blurb": "Everyone within reach is struck down, unseen.",
		"dp": 1, "cooldown": 10.0, "aim": "click", "shape": "everyone within 0.8 (1.6 in the dark) struck down, unseen", "quiet": true,
		"authority": "veil",
		"levels": [
			{"RADIUS": [0.8, 1.6], "cooldown": 10.0},
			{"RADIUS": [0.8, 1.75], "cooldown": 9.5},
			{"RADIUS": [0.85, 1.9], "cooldown": 9.0},
			{"RADIUS": [0.85, 2.05], "cooldown": 8.5},
			{"RADIUS": [0.9, 2.2], "cooldown": 8.0, "twist": true, "twist_text": "No Witness: the nearest who saw it falls too"}]},
	{"key": "whisper", "name": "Mind Whisper", "path": "res://src/fx/dominion/mind_whisper.gd",
		"blurb": "Press a person: send them walking, at someone, or to burn a building.",
		"dp": 1, "cooldown": 8.0, "aim": "whisper",
		"shape": "press a person: walk, attack or burn -- send them somewhere (8 s), set them on someone, or at a building; not the same one again for 20 s", "quiet": true,
		"authority": "dominion",
		"levels": [
			{"REACH": 10.0, "ATTACK_SECS": 10.0, "cooldown": 8.0},
			{"REACH": 11.0, "ATTACK_SECS": 11.0, "cooldown": 7.5},
			{"REACH": 12.0, "ATTACK_SECS": 12.0, "cooldown": 7.0},
			{"REACH": 13.0, "ATTACK_SECS": 13.0, "cooldown": 6.5},
			{"REACH": 14.0, "ATTACK_SECS": 14.0, "cooldown": 6.0, "twist": true, "twist_text": "Held String: whisper the same one again"}]},
	{"key": "smite", "look": "lightning", "name": "Smite", "path": "res://src/fx/ruin/smite.gd",
		"blurb": "A bolt falls where you click. It kills all there and hurts a building.",
		"dp": 1, "cooldown": 10.0, "aim": "click", "shape": "one bolt: whoever stands there, and a blow to one building",
		"authority": "ruin",
		"levels": [
			{"KILL_R": 0.6, "DAMAGE": 45.0, "cooldown": 10.0},
			{"KILL_R": 0.65, "DAMAGE": 50.0, "cooldown": 9.5},
			{"KILL_R": 0.7, "DAMAGE": 55.0, "cooldown": 9.0},
			{"KILL_R": 0.75, "DAMAGE": 60.0, "cooldown": 8.5},
			{"KILL_R": 0.8, "DAMAGE": 65.0, "cooldown": 8.0, "twist": true, "twist_text": "Gathered Storm: drag to widen the bolt (2.5x at most)",
				"aim": "drag"}]},
	{"key": "ember", "look": "fire", "name": "Ember", "path": "res://src/fx/ruin/ember.gd",
		"blurb": "One spark sets a building or a person alight.",
		"dp": 1, "cooldown": 15.0, "aim": "click", "shape": "one spark that sets one building or one person alight (he runs burning, lights what he brushes, and dies)", "quiet": true,
		"authority": "ruin",
		"levels": [
			{"START_LEVEL": 0.45, "REACH": 1.0, "cooldown": 15.0},
			{"START_LEVEL": 0.5, "REACH": 1.0, "cooldown": 14.0},
			{"START_LEVEL": 0.55, "REACH": 1.2, "cooldown": 13.0},
			{"START_LEVEL": 0.6, "REACH": 1.2, "cooldown": 12.0},
			{"START_LEVEL": 0.65, "REACH": 1.4, "cooldown": 11.0, "twist": true, "twist_text": "Fire Trail: burning ground round the house, or behind the man"}]},
	{"key": "deathmark", "name": "Death Mark", "path": "res://src/fx/death/death_mark.gd",
		"blurb": "One grows frail, then dies. The body draws a crowd; the mark may pass on.",
		"dp": 1, "cooldown": 2.0, "aim": "click",
		"shape": "one grows frail and slow, dies in 4.5 s; the body draws a crowd, and from level 2 the mark passes to one who comes to look (1, 2, then 3 times)",
		"quiet": true, "authority": "death",
		"levels": [
			{"MARK_TIME": 4.5, "LEAPS": 0, "GAWKERS": 8, "LOOK_R": 4.0, "cooldown": 2.0},
			{"MARK_TIME": 4.5, "LEAPS": 1, "GAWKERS": 9, "LOOK_R": 4.25, "cooldown": 2.0},
			{"MARK_TIME": 4.5, "LEAPS": 2, "GAWKERS": 10, "LOOK_R": 4.5, "cooldown": 2.0},
			{"MARK_TIME": 4.5, "LEAPS": 3, "GAWKERS": 11, "LOOK_R": 4.75, "cooldown": 2.0},
			{"MARK_TIME": 4.5, "LEAPS": 3, "GAWKERS": 12, "LOOK_R": 5.0, "cooldown": 2.0, "twist": true,
				"twist_text": "The Wake: the last body rises as a zombie"}]},
	{"key": "raise", "name": "Raise the Dead", "path": "res://src/fx/death/raise_the_dead.gd",
		"blurb": "Every body in the ring rises to hunt the living, or its soul to haunt them.",
		"dp": 1, "cooldown": 25.0, "aim": "click", "needs": "body", "pick_r": 3.0,
		"shape": "click near bodies (every remain within 3 of the cursor is marked, eight rise at most, the oldest first): ZOMBIE -- each gets up for 30 s and hunts the nearest, and whoever they kill gets up too, 2 more in all for the whole cast; SPIRIT -- each soul rises for 20 s, drifts after its own nearest group, and everyone within 4 of one flees; it only haunts, it possesses no one, and a body with no soul to raise is marked in red",
		"authority": "death", "modes": [
			{"key": "zombie", "name": "ZOMBIE"},
			{"key": "spirit", "name": "SPIRIT", "needs": "soul"}],
		"levels": [
			{"ZOMBIE_LIFE": 30.0, "CHAIN": 3, "SPIRIT_LIFE": 20.0, "cooldown": 25.0},
			{"ZOMBIE_LIFE": 32.0, "CHAIN": 3, "SPIRIT_LIFE": 21.0, "cooldown": 24.0},
			{"ZOMBIE_LIFE": 34.0, "CHAIN": 4, "SPIRIT_LIFE": 22.0, "cooldown": 23.0},
			{"ZOMBIE_LIFE": 36.0, "CHAIN": 4, "SPIRIT_LIFE": 23.0, "cooldown": 22.0},
			{"ZOMBIE_LIFE": 38.0, "CHAIN": 5, "SPIRIT_LIFE": 24.0, "cooldown": 21.0, "twist": true, "twist_text": "Body and Soul: each half brings the other"}]},
	{"key": "noleave", "name": "Leaving Is Prohibited", "path": "res://src/fx/decree/leaving_is_prohibited.gd",
		"blurb": "Nobody in the circle can leave it for a time.",
		"dp": 1, "cooldown": 20.0, "aim": "click", "shape": "nobody in the circle can leave it, 15 s",
		"quiet": true, "alarm": 0.5, "authority": "decree",
		"levels": [
			{"RADIUS": 3.0, "HOLD_TIME": 15.0, "cooldown": 20.0},
			{"RADIUS": 3.15, "HOLD_TIME": 16.0, "cooldown": 19.0},
			{"RADIUS": 3.3, "HOLD_TIME": 17.0, "cooldown": 18.0},
			{"RADIUS": 3.45, "HOLD_TIME": 18.0, "cooldown": 17.0},
			{"RADIUS": 3.6, "HOLD_TIME": 19.0, "cooldown": 16.0, "twist": true, "twist_text": "Held for Trial: the freed are named criminal"}]},
	{"key": "skylift", "name": "Skylift", "path": "res://src/fx/control/skylift.gd",
		"blurb": "A beam lifts what stands at one spot and drops it at another.",
		"dp": 1, "cooldown": 20.0, "aim": "two clicks", "shape": "a beam takes whatever stands at the first click -- people, goods, a stall -- and drops it at the second: the goods land as a heap that crushes and bars the way",
		"quiet": true, "alarm": 0.5, "authority": "passage",
		"levels": [
			{"RADIUS": 2.5, "T_TAKE": 1.4, "cooldown": 20.0},
			{"RADIUS": 2.7, "T_TAKE": 1.3, "cooldown": 19.0},
			{"RADIUS": 2.9, "T_TAKE": 1.2, "cooldown": 18.0},
			{"RADIUS": 3.1, "T_TAKE": 1.1, "cooldown": 17.0},
			{"RADIUS": 3.3, "T_TAKE": 1.0, "cooldown": 16.0, "twist": true, "twist_text": "Stay Put: the landed stand rooted 10 s"}]},
	{"key": "windfall", "name": "Windfall", "path": "res://src/fx/control/windfall.gd",
		"blurb": "A load falls from the sky: stone bars, oil burns, goods, plague.",
		"dp": 1, "cooldown": 25.0, "aim": "drag", "shape": "a load dropped from the sky along the drag: crushes what is under it; STONE bars the way, OIL burns, GOODS draw looters, PLAGUE sickens who clears it; Q/E",
		"authority": "passage", "modes": [
			{"key": "stone", "name": "STONE"}, {"key": "oil", "name": "OIL"}, {"key": "goods", "name": "GOODS"}, {"key": "plague", "name": "PLAGUE"}],
		"levels": [
			{"LENGTH": 3.6, "SEGMENTS": 6, "CLEAR_WORK": 150.0, "cooldown": 25.0},
			{"LENGTH": 3.9, "SEGMENTS": 6, "CLEAR_WORK": 165.0, "cooldown": 24.0},
			{"LENGTH": 4.2, "SEGMENTS": 7, "CLEAR_WORK": 180.0, "cooldown": 23.0},
			{"LENGTH": 4.5, "SEGMENTS": 8, "CLEAR_WORK": 195.0, "cooldown": 22.0},
			{"LENGTH": 4.8, "SEGMENTS": 8, "CLEAR_WORK": 210.0, "cooldown": 21.0, "twist": true, "twist_text": "Heart of the Fall: a meteor and a boulder at the middle"}]},
	{"key": "hellspark", "name": "Hellmouth Spark", "path": "res://src/fx/control/hellmouth_spark.gd",
		"blurb": "A furnace door opens: those near it burn, houses catch fire.",
		"dp": 1, "cooldown": 20.0, "aim": "click", "shape": "a small door to the furnace opens on the ground for 6 s: whoever stands within 1.5 burns, every building in reach catches",
		"authority": "passage",
		"levels": [
			{"RADIUS": 1.5, "OPEN": 6.0, "cooldown": 20.0},
			{"RADIUS": 1.65, "OPEN": 6.5, "cooldown": 19.0},
			{"RADIUS": 1.8, "OPEN": 7.0, "cooldown": 18.0},
			{"RADIUS": 1.95, "OPEN": 7.5, "cooldown": 17.0},
			{"RADIUS": 2.1, "OPEN": 8.0, "cooldown": 16.0, "twist": true, "twist_text": "Wandering Mouth: click once to move the open mouth"}]},
	{"key": "wisp", "name": "Will-o'-Wisp", "path": "res://src/fx/control/will_o_wisp.gd",
		"blurb": "A pale light lures calm people to stand round it. ENTHRALL holds them.",
		"dp": 2, "cooldown": 30.0, "aim": "click", "shape": "lures up to 25 calm people, 12 s; or ENTHRALL holds all near the light, 30 s (cooldown 75 s); Q/E",
		"quiet": true, "authority": "dominion", "modes": [
			{"key": "lure", "name": "LURE"}, {"key": "enthrall", "name": "ENTHRALL", "area": {"r": 4.0, "roam": 0.0}, "cooldown": 75.0}],
		"levels": [
			{"LURE_MAX": 25, "WISP_TIME": 12.0, "ENTHRALL_TIME": 30.0, "cooldown": 30.0},
			{"LURE_MAX": 27, "WISP_TIME": 13.0, "ENTHRALL_TIME": 32.0, "cooldown": 28.0},
			{"LURE_MAX": 30, "WISP_TIME": 14.0, "ENTHRALL_TIME": 34.0, "cooldown": 26.0},
			{"LURE_MAX": 32, "WISP_TIME": 15.0, "ENTHRALL_TIME": 37.0, "cooldown": 25.0},
			{"LURE_MAX": 35, "WISP_TIME": 16.0, "ENTHRALL_TIME": 40.0, "cooldown": 24.0, "twist": true, "twist_text": "Procession: click again to lead the light"}]},
	{"key": "discord", "name": "Discord", "path": "res://src/fx/quiet/discord.gd",
		"blurb": "People in the circle forget their task and wander off.",
		"dp": 2, "cooldown": 30.0, "aim": "click", "shape": "people forget their task, 15 s", "quiet": true,
		"authority": "dominion",
		"levels": [
			{"DISCORD_R": 1.2, "DISCORD_TIME": 15.0, "cooldown": 30.0},
			{"DISCORD_R": 1.3, "DISCORD_TIME": 16.0, "cooldown": 28.0},
			{"DISCORD_R": 1.4, "DISCORD_TIME": 17.0, "cooldown": 26.0},
			{"DISCORD_R": 1.5, "DISCORD_TIME": 18.0, "cooldown": 24.0},
			{"DISCORD_R": 1.6, "DISCORD_TIME": 20.0, "cooldown": 22.0, "twist": true, "twist_text": "Tangled Threads: forgetting spreads one hop"}]},
	{"key": "belllies", "name": "The Bell Lies", "path": "res://src/fx/decree/the_bell_lies.gd",
		"blurb": "The bell tolls that all is well, or calls the guard to a place. Q and E pick.",
		"dp": 2, "cooldown": 60.0, "aim": "click", "shape": "the bell tolls all is well, now and for 45 s; or calls the guard to a place; Q/E",
		"quiet": true, "authority": "decree", "modes": [
			{"key": "well", "name": "ALL IS WELL"}, {"key": "guard", "name": "CALL THE GUARD", "area": {"r": 1.5}}]},
	{"key": "breath", "look": "miasma", "name": "Breathing Is Prohibited", "path": "res://src/fx/decree/breathing_is_prohibited.gd",
		"blurb": "The air goes out of a circle. Three seconds inside kills.",
		"dp": 2, "cooldown": 25.0, "aim": "click", "shape": "no air in the circle for 8 s: 3 s inside kills, leaving saves",
		"authority": "decree",
		"levels": [
			{"RADIUS": 2.5, "HOLD_TIME": 8.0, "cooldown": 25.0},
			{"RADIUS": 2.65, "HOLD_TIME": 8.5, "cooldown": 24.0},
			{"RADIUS": 2.8, "HOLD_TIME": 9.0, "cooldown": 23.0},
			{"RADIUS": 2.95, "HOLD_TIME": 9.5, "cooldown": 22.0},
			{"RADIUS": 3.1, "HOLD_TIME": 10.0, "cooldown": 21.0, "twist": true, "twist_text": "And None May Leave: sealed for the first 2 s"}]},
	{"key": "heaven", "name": "Heaven Splitter", "path": "res://src/fx/set2/heaven_splitter.gd",
		"dp": 2, "cooldown": 30.0, "aim": "drag", "shape": "line + 8 fissures", "authority": "ruin"},
	{"key": "scatter", "name": "Scatter Strike", "path": "res://src/fx/ruin/scatter_strike.gd",
		"blurb": "Bursts of fire erupt at random from the ground over a wide circle.",
		"dp": 2, "cooldown": 30.0, "aim": "click", "shape": "twelve bursts from the ground, thrown at random over a wide circle, 4 s", "authority": "ruin",
		"levels": [
			{"BLASTS": 12, "KILL_R": 0.9, "cooldown": 30.0},
			{"BLASTS": 13, "KILL_R": 0.9, "cooldown": 29.0},
			{"BLASTS": 14, "KILL_R": 1.0, "cooldown": 28.0},
			{"BLASTS": 15, "KILL_R": 1.0, "cooldown": 27.0},
			{"BLASTS": 16, "KILL_R": 1.1, "cooldown": 25.0, "twist": true, "twist_text": "Seeking Bursts: each burst finds someone near"}]},
	{"key": "madness", "name": "Madness Bloom", "path": "res://src/fx/curse/madness_bloom.gd",
		"blurb": "A madness grows, spreads from mind to mind and breaks into frenzy.",
		"dp": 2, "cooldown": 40.0, "aim": "click", "shape": "a madness that grows, spreads and breaks into frenzy",
		"quiet": true, "alarm": 0.2, "authority": "dominion",
		"levels": [
			{"RADIUS": 1.5, "SEED": 0.02, "cooldown": 40.0},
			{"RADIUS": 1.65, "SEED": 0.04, "cooldown": 38.0},
			{"RADIUS": 1.8, "SEED": 0.06, "cooldown": 36.0},
			{"RADIUS": 1.95, "SEED": 0.08, "cooldown": 34.0},
			{"RADIUS": 2.1, "SEED": 0.1, "cooldown": 32.0, "twist": true, "twist_text": "Directed Frenzy: the broken hunt soldiers"}]},
	{"key": "blight", "name": "Blight", "path": "res://src/fx/quiet/blight.gd",
		"blurb": "Rots a building and leaves dusk round it, or sickens a person.",
		"dp": 2, "cooldown": 20.0, "aim": "click", "shape": "a building rots, losing its use or its light, and the ground within 3 (5 in the dark) of it stays dusk, 3 buildings at most; a person within 0.5 falls ill and goes home to bed (with the 2 nearest within 2 in the dark)", "quiet": true,
		"authority": "veil",
		"levels": [
			{"DUSK_R": [3.0, 5.0], "ILL_MOST": [1, 3], "ILL_REACH": 2.0, "cooldown": 20.0},
			{"DUSK_R": [3.1, 5.3], "ILL_MOST": [1, 3], "ILL_REACH": 2.2, "cooldown": 19.0},
			{"DUSK_R": [3.2, 5.6], "ILL_MOST": [1, 4], "ILL_REACH": 2.4, "cooldown": 18.0},
			{"DUSK_R": [3.3, 5.9], "ILL_MOST": [1, 4], "ILL_REACH": 2.6, "cooldown": 17.0},
			{"DUSK_R": [3.4, 6.2], "ILL_MOST": [1, 5], "ILL_REACH": 2.8, "cooldown": 16.0, "twist": true, "twist_text": "Watchful Rot: the watch falls ill in your rot"}]},
	{"key": "thorns", "name": "Thornwall", "path": "res://src/fx/control/thornwall.gd",
		"blurb": "A bramble wall rises and blocks the way for a while.",
		"dp": 2, "cooldown": 42.0, "aim": "drag", "shape": "3-unit bramble wall, 25 s", "quiet": true,
		"authority": "passage"},
	{"key": "pilgrim", "name": "Pilgrim Road", "path": "res://src/fx/control/pilgrim_road.gd",
		"dp": 2, "cooldown": 35.0, "aim": "drag", "shape": "the road itself travels: for 15 s whoever stands on the 6-long lane is carried along it at a run and thrown off its end, into whatever stands there",
		"authority": "passage"},
	{"key": "deep", "name": "Door to the Deep", "path": "res://src/fx/control/door_to_the_deep.gd",
		"blurb": "A black whirlpool slows all near it and drags them under.",
		"dp": 2, "cooldown": 40.0, "aim": "click", "shape": "a door opens in the ground and a whirlpool of black water turns over a circle of 4 for 25 s: everyone in it slows to a third and is drawn to the middle, where the door takes them; fires go out, buildings soak",
		"authority": "passage",
		"levels": [
			{"RADIUS": 4.0, "SPAN": 25.0, "PULL_CORE": 0.75, "cooldown": 40.0},
			{"RADIUS": 4.25, "SPAN": 26.0, "PULL_CORE": 0.8, "cooldown": 38.5},
			{"RADIUS": 4.5, "SPAN": 28.0, "PULL_CORE": 0.85, "cooldown": 37.0},
			{"RADIUS": 4.75, "SPAN": 30.0, "PULL_CORE": 0.9, "cooldown": 35.5},
			{"RADIUS": 5.0, "SPAN": 31.0, "PULL_CORE": 0.95, "cooldown": 34.0, "twist": true, "twist_text": "Standing Water: the flood stays 20 s and slows"}]},
	{"key": "houndgate", "name": "Hound Gate", "path": "res://src/fx/control/hound_gate.gd",
		"blurb": "A Hellgate opens and hellhounds run out to hunt the nearest.",
		"dp": 2, "cooldown": 40.0, "aim": "click", "shape": "a Hellgate rises and opens: four hellhounds run out and hunt whoever is nearest for 30 s; a lone soldier falls to one, two can bring one down",
		"authority": "passage",
		"levels": [
			{"HOUNDS": 4, "HUNT": 30.0, "BLOWS": 4, "cooldown": 40.0},
			{"HOUNDS": 4, "HUNT": 32.0, "BLOWS": 4, "cooldown": 38.5},
			{"HOUNDS": 5, "HUNT": 34.0, "BLOWS": 4, "cooldown": 37.0},
			{"HOUNDS": 6, "HUNT": 36.0, "BLOWS": 5, "cooldown": 35.5},
			{"HOUNDS": 6, "HUNT": 38.0, "BLOWS": 5, "cooldown": 34.0, "twist": true, "twist_text": "Quarry: click a person and every hound hunts them"}]},
	{"key": "gravecall", "name": "Gravecall", "path": "res://src/fx/death/gravecall.gd",
		"blurb": "Wraiths rise where you mark, and haunt where you send them.",
		"dp": 2, "cooldown": 30.0, "aim": "two clicks",
		"shape": "no body needed: the first click marks where 3 wraiths rise out of the ground, the second sends them (a route is drawn between the two); they drift through walls and haunt a circle of 3 there for 20 s, and a soldier a wraith passes through is frozen for 3 s",
		"authority": "death",
		"levels": [
			{"SPIRITS": 3, "HAUNT": 20.0, "FREEZE": 3.0, "cooldown": 30.0},
			{"SPIRITS": 3, "HAUNT": 21.0, "FREEZE": 3.25, "cooldown": 29.0},
			{"SPIRITS": 4, "HAUNT": 22.0, "FREEZE": 3.5, "cooldown": 28.0},
			{"SPIRITS": 4, "HAUNT": 23.0, "FREEZE": 3.75, "cooldown": 27.0},
			{"SPIRITS": 5, "HAUNT": 24.0, "FREEZE": 4.0, "cooldown": 26.0, "twist": true, "twist_text": "Swelling Host: those who die there haunt too"}]},
	{"key": "tornado", "look": "storm", "name": "Tornado Tempest", "path": "res://src/fx/set2/tornado_tempest.gd",
		"blurb": "A roaming vortex tears through the town and flings people about.",
		"dp": 3, "cooldown": 45.0, "aim": "click", "shape": "roaming vortex, 10 s", "authority": "ruin",
		"levels": [
			{"PULL_RADIUS": 3.2, "LIFETIME": 10.0, "cooldown": 45.0},
			{"PULL_RADIUS": 3.4, "LIFETIME": 11.0, "cooldown": 45.0},
			{"PULL_RADIUS": 3.6, "LIFETIME": 12.0, "cooldown": 42.0},
			{"PULL_RADIUS": 3.8, "LIFETIME": 13.0, "cooldown": 40.0},
			{"PULL_RADIUS": 4.0, "LIFETIME": 14.0, "cooldown": 38.0, "twist": true, "twist_text": "Twin Funnels: splits in two as it dies"}]},
	{"key": "pestilence", "name": "Pestilence", "path": "res://src/fx/curse/pestilence.gd",
		"blurb": "A fast plague spreads through the crowds.",
		"dp": 3, "cooldown": 48.0, "aim": "click", "shape": "a fast plague spreading through crowds", "quiet": true,
		"authority": "death",
		"levels": [
			{"INFECT_MAX": 3, "INFECT_R": 1.2, "cooldown": 48.0},
			{"INFECT_MAX": 3, "INFECT_R": 1.3, "cooldown": 46.0},
			{"INFECT_MAX": 4, "INFECT_R": 1.4, "cooldown": 44.0},
			{"INFECT_MAX": 4, "INFECT_R": 1.5, "cooldown": 42.0},
			{"INFECT_MAX": 5, "INFECT_R": 1.6, "cooldown": 40.0, "twist": true, "twist_text": "Foul Dead: its dead breathe plague 15 s"}]},
	{"key": "guise", "name": "Corpse Guise", "path": "res://src/fx/death/corpse_guise.gd",
		"blurb": "Up to 4 faithful pass as the walking dead: the law can't see them for 25 s.",
		"dp": 3, "cooldown": 50.0, "aim": "click",
		"shape": "the 4 nearest within 2 pass as the walking dead for 25 s, each under a grey shroud with a closed eye over the head: soldiers, watchmen and inquisitors look straight past them, and Death's own undead leave them alone",
		"quiet": true, "authority": "death",
		"levels": [
			{"MOST": 4, "MARK_R": 2.0, "SPAN": 25.0, "cooldown": 50.0},
			{"MOST": 4, "MARK_R": 2.1, "SPAN": 27.0, "cooldown": 48.0},
			{"MOST": 5, "MARK_R": 2.2, "SPAN": 29.0, "cooldown": 46.0},
			{"MOST": 5, "MARK_R": 2.3, "SPAN": 31.0, "cooldown": 44.0},
			{"MOST": 6, "MARK_R": 2.4, "SPAN": 33.0, "cooldown": 42.0, "twist": true, "twist_text": "Deathless: a hidden one falls, then rises"}]},
	{"key": "walker", "name": "Walking Corpse", "path": "res://src/fx/death/walking_corpse.gd",
		"blurb": "A body gets up and does your bidding: walk, go in, or kill without a sound.",
		"dp": 3, "cooldown": 30.0, "aim": "two clicks", "needs": "body", "reaches_hidden": true,
		"shape": "click a body, then give it its first order; it gets up for up to 40 s, nobody panics, and a Death sigil hangs over it; click it again to open the wheel: WALK -- it goes there by the streets and stands and waits; ATTACK -- it goes for the person you click, one within 6 it can see, for up to 10 s (at 1.6 of a walk) and kills them by touch, silently, leaving a body, 2 kills in all; ENTER -- it goes into the building under the click and lies hidden there, a plague body bringing the plague in to 3 sheltering there; orders reach 12; at the end it lies down where it stands; once the power is ready again, a click away from it raises another body and the first lies down",
		"quiet": true, "authority": "death",
		"levels": [
			{"WALK_LIFE": 40.0, "KILLS_MOST": 2, "ATTACK_R": 6.0, "cooldown": 30.0},
			{"WALK_LIFE": 42.0, "KILLS_MOST": 2, "ATTACK_R": 6.25, "cooldown": 29.0},
			{"WALK_LIFE": 44.0, "KILLS_MOST": 3, "ATTACK_R": 6.5, "cooldown": 28.0},
			{"WALK_LIFE": 46.0, "KILLS_MOST": 3, "ATTACK_R": 6.75, "cooldown": 27.0},
			{"WALK_LIFE": 48.0, "KILLS_MOST": 4, "ATTACK_R": 7.0, "cooldown": 26.0, "twist": true, "twist_text": "Borrowed Life: victims leave no body"}]},
	{"key": "dragon", "name": "Dragonfire Parade", "path": "res://src/fx/set2/dragonfire_parade.gd",
		"blurb": "A dragon breathes a cone of fire and burns all before it.",
		"dp": 3, "cooldown": 54.0, "aim": "click", "shape": "cone, faces down-right on screen", "authority": "ruin",
		"levels": [
			{"BREATH_TIME": 2.4, "SWEEP_ARC": 1.0, "cooldown": 54.0},
			{"BREATH_TIME": 2.6, "SWEEP_ARC": 1.0, "cooldown": 52.0},
			{"BREATH_TIME": 2.8, "SWEEP_ARC": 1.1, "cooldown": 50.0},
			{"BREATH_TIME": 3.0, "SWEEP_ARC": 1.2, "cooldown": 48.0},
			{"BREATH_TIME": 3.2, "SWEEP_ARC": 1.3, "cooldown": 46.0, "twist": true, "twist_text": "Second Breath: breathes again, back the other way"}]},
	{"key": "mirror", "name": "Mirrorfold Passage", "path": "res://src/fx/control/mirrorfold_passage.gd",
		"blurb": "A way in along the drag; whoever crosses it comes out at the click.",
		"dp": 3, "cooldown": 54.0, "aim": "drag then click", "shape": "a way in laid along the drag, a street wide, 2 to 6 long; a way out at the click: whoever and whatever crosses comes out there, 30 s",
		"quiet": true, "authority": "passage",
		"levels": [
			{"MAX_LEN": 6.0, "MIRROR_TIME": 30.0, "cooldown": 54.0},
			{"MAX_LEN": 6.5, "MIRROR_TIME": 32.0, "cooldown": 52.0},
			{"MAX_LEN": 7.0, "MIRROR_TIME": 35.0, "cooldown": 50.0},
			{"MAX_LEN": 7.5, "MIRROR_TIME": 38.0, "cooldown": 48.0},
			{"MAX_LEN": 8.0, "MIRROR_TIME": 40.0, "cooldown": 46.0, "twist": true, "twist_text": "Mirror Twins: glass twins the town attacks; shards cut"}]},
	{"key": "magnify", "name": "Magnify", "path": "res://src/fx/decree/magnify.gd",
		"dp": 3, "cooldown": 75.0, "aim": "click", "shape": "doubles what is already there: fires, cracks, madness, spells",
		"quiet": true, "alarm": 1.0, "authority": "decree"},
	{"key": "redefine", "name": "Redefine", "path": "res://src/fx/decree/redefine.gd",
		"blurb": "Name up to three people; for 25 s the law agrees.",
		"dp": 3, "cooldown": 45.0, "aim": "click", "shape": "up to 3 people by the click named for 25 s: the guards hunt a criminal, pass an officer, see no nobody; Q/E",
		"quiet": true, "authority": "decree", "modes": [
			{"key": "criminal", "name": "CRIMINAL"}, {"key": "officer", "name": "OFFICER"}, {"key": "nobody", "name": "NOBODY"}],
		"levels": [
			{"MAX_NAMED": 3, "SPAN": 25.0, "cooldown": 45.0},
			{"MAX_NAMED": 3, "SPAN": 27.0, "cooldown": 43.0},
			{"MAX_NAMED": 4, "SPAN": 29.0, "cooldown": 41.0},
			{"MAX_NAMED": 4, "SPAN": 31.0, "cooldown": 39.0},
			{"MAX_NAMED": 5, "SPAN": 33.0, "cooldown": 37.0, "twist": true, "twist_text": "Precedent: name one near a named one"}]},
	{"key": "bound", "name": "Bound in Law", "path": "res://src/fx/decree/bound_in_law.gd",
		"blurb": "Two people within 10 share one fate for 20 s.",
		"dp": 3, "cooldown": 45.0, "aim": "two clicks", "shape": "two people within 10 of each other share one fate for 20 s: struck, felled, stunned, asleep, seized or dead, both are",
		"quiet": true, "authority": "decree",
		"levels": [
			{"REACH": 10.0, "SPAN": 20.0, "cooldown": 45.0},
			{"REACH": 10.5, "SPAN": 22.0, "cooldown": 43.0},
			{"REACH": 11.0, "SPAN": 24.0, "cooldown": 41.0},
			{"REACH": 11.5, "SPAN": 26.0, "cooldown": 39.0},
			{"REACH": 12.0, "SPAN": 28.0, "cooldown": 37.0, "twist": true, "twist_text": "Party to the Bond: attackers join the bond"}]},
	{"key": "disorder", "look": "none", "name": "Disorder", "path": "res://src/fx/decree/disorder.gd",
		"blurb": "For 15 s every choice in a circle goes wrong.",
		"dp": 3, "cooldown": 45.0, "aim": "click", "shape": "a circle of 5 for 15 s: the frightened run toward the danger, a guard goes for the farthest man, no shelter takes anyone in, the farthest gate",
		"authority": "decree",
		"levels": [
			{"RADIUS": 5.0, "HOLD_TIME": 15.0, "cooldown": 45.0},
			{"RADIUS": 5.25, "HOLD_TIME": 16.0, "cooldown": 43.0},
			{"RADIUS": 5.5, "HOLD_TIME": 17.0, "cooldown": 41.0},
			{"RADIUS": 5.75, "HOLD_TIME": 18.0, "cooldown": 39.0},
			{"RADIUS": 6.0, "HOLD_TIME": 19.0, "cooldown": 37.0, "twist": true, "twist_text": "Bad Counsel: leavers carry the disorder 8 s"}]},
	{"key": "unseen", "name": "Unseen Hour", "path": "res://src/fx/quiet/unseen_hour.gd",
		"blurb": "For a while nothing in the circle is seen: no alarm, nobody comes.",
		"dp": 3, "cooldown": 60.0, "aim": "click", "shape": "for 20 s (30 in the dark) nothing within 5 (7 in the dark) is seen: no alarm, no fright, nobody comes",
		"quiet": true, "authority": "veil",
		"levels": [
			{"RADIUS": [5.0, 7.0], "VEIL_TIME": [20.0, 30.0], "cooldown": 60.0},
			{"RADIUS": [5.1, 7.4], "VEIL_TIME": [20.5, 32.0], "cooldown": 58.0},
			{"RADIUS": [5.2, 7.8], "VEIL_TIME": [21.0, 34.0], "cooldown": 56.0},
			{"RADIUS": [5.3, 8.2], "VEIL_TIME": [21.5, 36.0], "cooldown": 54.0},
			{"RADIUS": [5.4, 8.6], "VEIL_TIME": [22.0, 38.0], "cooldown": 52.0, "twist": true, "twist_text": "Eyes Within: see the watch; leavers stay blind"}]},
	# The Veil's seven (Veil authority powers spec §5.3-§5.10). Each is small in the light and full size in the dark (VeilRules):
	# the shape line gives both.
	{"key": "slumber", "name": "Slumber", "path": "res://src/fx/veil/slumber.gd",
		"blurb": "Everyone in a small circle falls asleep where they stand.",
		"dp": 3, "cooldown": 40.0, "aim": "click",
		"shape": "everyone within 1.5 (3.5 in the dark) sleeps where they stand, 20 s; a blow or a hurt wakes them (in the dark only a hurt)",
		"quiet": true, "authority": "veil",
		"levels": [
			{"RADIUS": [1.5, 3.5], "SLEEP_TIME": 20.0, "cooldown": 40.0},
			{"RADIUS": [1.55, 3.75], "SLEEP_TIME": 22.0, "cooldown": 38.0},
			{"RADIUS": [1.6, 4.0], "SLEEP_TIME": 24.0, "cooldown": 36.0},
			{"RADIUS": [1.65, 4.25], "SLEEP_TIME": 26.0, "cooldown": 34.0},
			{"RADIUS": [1.7, 4.5], "SLEEP_TIME": 28.0, "cooldown": 32.0, "twist": true, "twist_text": "Heavy Air: who walks in sleeps too"}]},
	{"key": "cloak", "name": "Cloak of Night", "path": "res://src/fx/veil/cloak_of_night.gd",
		"blurb": "The nearest few walk hidden from the watch for a while.",
		"dp": 3, "cooldown": 45.0, "aim": "click",
		"shape": "the 3 nearest within 2 (8 within 4 in the dark) are hidden from the watch for 25 s",
		"quiet": true, "authority": "veil",
		"levels": [
			{"MARK_R": [2.0, 4.0], "MOST": [3, 8], "SPAN": 25.0, "cooldown": 45.0},
			{"MARK_R": [2.05, 4.25], "MOST": [3, 9], "SPAN": 27.0, "cooldown": 43.0},
			{"MARK_R": [2.1, 4.5], "MOST": [3, 10], "SPAN": 29.0, "cooldown": 41.0},
			{"MARK_R": [2.15, 4.75], "MOST": [4, 11], "SPAN": 31.0, "cooldown": 39.0},
			{"MARK_R": [2.2, 5.0], "MOST": [4, 12], "SPAN": 33.0, "cooldown": 37.0, "twist": true, "twist_text": "Averted Eyes: the watch near them turns away"}]},
	{"key": "dreamless", "name": "Dreamless", "path": "res://src/fx/veil/dreamless.gd",
		"blurb": "The nearest sit down to rest and never wake; a sleeper just vanishes.",
		"dp": 3, "cooldown": 35.0, "aim": "click",
		"shape": "the nearest within 1 (4 within 2 in the dark) sit down and never wake, found in 20 s; one asleep is taken at once",
		"quiet": true, "authority": "veil",
		"levels": [
			{"REACH": [1.0, 2.0], "MOST": [1, 4], "REST": 20.0, "cooldown": 35.0},
			{"REACH": [1.05, 2.25], "MOST": [1, 5], "REST": 22.0, "cooldown": 33.5},
			{"REACH": [1.1, 2.5], "MOST": [1, 6], "REST": 24.0, "cooldown": 32.0},
			{"REACH": [1.15, 2.75], "MOST": [2, 7], "REST": 26.0, "cooldown": 30.5},
			{"REACH": [1.2, 3.0], "MOST": [2, 8], "REST": 28.0, "cooldown": 29.0, "twist": true, "twist_text": "Found by No One: never found; a finder rests"}]},
	{"key": "dread", "name": "Dread of the Dark", "path": "res://src/fx/veil/dread_of_the_dark.gd",
		"blurb": "The dark nearby becomes a wall, and those inside it freeze.",
		"dp": 4, "cooldown": 70.0, "aim": "click",
		"shape": "for 25 s the dark ground within 6 (12 in the dark) is dreaded: nobody steps in, everyone inside freezes; no dark, refused",
		"quiet": true, "authority": "veil",
		"levels": [
			{"REACH": [6.0, 12.0], "HOLD": 25.0, "cooldown": 70.0},
			{"REACH": [6.25, 12.0], "HOLD": 27.5, "cooldown": 67.0},
			{"REACH": [6.5, 12.0], "HOLD": 30.0, "cooldown": 64.0},
			{"REACH": [6.75, 12.0], "HOLD": 32.5, "cooldown": 61.0},
			{"REACH": [7.0, 12.0], "HOLD": 35.0, "cooldown": 58.0, "twist": true, "twist_text": "The Dark Takes Who Looks: who stops is taken"}]},
	{"key": "shadowplay", "name": "Shadow Play", "path": "res://src/fx/veil/shadow_play.gd",
		"blurb": "A circle of people sleep while their shadows carry on in their place.",
		"dp": 5, "cooldown": 90.0, "aim": "click",
		"shape": "everyone within 3 (6 in the dark) sleeps for 30 s while a shadow keeps their task; in the dark soldiers' shadows fade, taken",
		"quiet": true, "authority": "veil",
		"levels": [
			{"RADIUS": [3.0, 6.0], "SPAN": 30.0, "cooldown": 90.0},
			{"RADIUS": [3.1, 6.3], "SPAN": 32.0, "cooldown": 87.0},
			{"RADIUS": [3.15, 6.6], "SPAN": 34.0, "cooldown": 84.0},
			{"RADIUS": [3.25, 6.9], "SPAN": 36.0, "cooldown": 81.0},
			{"RADIUS": [3.3, 7.2], "SPAN": 38.0, "cooldown": 78.0, "twist": true, "twist_text": "The Shadows Keep Watch: who comes close joins"}]},
	{"key": "swallow", "name": "The Swallowing Dark", "path": "res://src/fx/veil/the_swallowing_dark.gd",
		"blurb": "A black circle grows unseen, then the dark swallows all inside.",
		"dp": 6, "cooldown": 999.0, "aim": "click",
		"shape": "a black circle grows unseen to 10 (from its dusk to 14 in the dark) at 0.5 a second, then everyone and everything inside is gone; once a descent",
		"quiet": true, "authority": "veil",
		"levels": [
			{"FULL_R": [10.0, 14.0], "GROW": 0.5},
			{"FULL_R": [10.2, 14.5], "GROW": 0.55},
			{"FULL_R": [10.4, 15.0], "GROW": 0.6},
			{"FULL_R": [10.6, 15.5], "GROW": 0.65},
			{"FULL_R": [10.8, 16.0], "GROW": 0.7, "twist": true, "twist_text": "The Moon's Face: craters eat who stays"}]},
	{"key": "evernight", "name": "Evernight", "path": "res://src/fx/veil/evernight.gd",
		"blurb": "Night falls on the whole town, and the dark takes the lone.",
		"dp": 6, "cooldown": 999.0, "aim": "click",
		"shape": "night over the town for 60 s (90 on a NIGHT mission): every Veil power full size, the lone taken every 2 s (1.5), 5 at a time rising to 10, each claimed by the dark a take ahead, soldiers' torches the only light; once a descent",
		"quiet": true, "authority": "veil",
		"levels": [
			{"NIGHT_TIME": [60.0, 90.0], "TAKE_LAST": 10, "TORCHES": 6},
			{"NIGHT_TIME": [62.0, 93.0], "TAKE_LAST": 10, "TORCHES": 6},
			{"NIGHT_TIME": [64.0, 96.0], "TAKE_LAST": 11, "TORCHES": 6},
			{"NIGHT_TIME": [66.0, 99.0], "TAKE_LAST": 11, "TORCHES": 5},
			{"NIGHT_TIME": [68.0, 102.0], "TAKE_LAST": 12, "TORCHES": 5, "twist": true, "twist_text": "The False Light: at dawn the torches take"}]},
	{"key": "congregation", "name": "Divine Congregation", "path": "res://src/fx/dominion/divine_congregation.gd",
		"dp": 4, "cooldown": 60.0, "aim": "two clicks", "shape": "a district walks to the place of the first click, 25 s",
		"quiet": true, "alarm": 0.3, "authority": "dominion"},
	{"key": "oath", "name": "Oathbound", "path": "res://src/fx/dominion/oathbound.gd",
		"dp": 2, "cooldown": 45.0, "aim": "click", "shape": "binds up to four to stay, or to hold a place, 60 s; Q/E",
		"quiet": true, "authority": "dominion", "modes": [
			{"key": "remain", "name": "REMAIN"},
			{"key": "hold", "name": "HOLD A PLACE", "aim": "two clicks", "area": {"shape": "pick"}}]},
	{"key": "echo", "name": "Command Echo", "path": "res://src/fx/dominion/command_echo.gd",
		"dp": 2, "cooldown": 45.0, "aim": "click", "shape": "a command planted in a few that passes from one to the next; Q/E",
		"quiet": true, "alarm": 0.2, "authority": "dominion", "modes": [
			{"key": "home", "name": "GO HOME"},
			{"key": "go", "name": "GO THERE", "aim": "two clicks", "area": {"shape": "pick"}}]},
	{"key": "turncoat", "name": "Turncoat", "path": "res://src/fx/dominion/turncoat.gd",
		"dp": 3, "cooldown": 60.0, "aim": "click", "shape": "one turns on its own side: a soldier fights, another sabotages, 30 s",
		"quiet": true, "authority": "dominion"},
	{"key": "hatred", "name": "Manufactured Hatred", "path": "res://src/fx/dominion/manufactured_hatred.gd",
		"dp": 3, "cooldown": 60.0, "aim": "click", "shape": "a group comes to hate one kind, and goes for them; Q/E picks whom",
		"quiet": true, "alarm": 0.5, "authority": "dominion", "modes": [
			{"key": "soldier", "name": "THE GUARD"}, {"key": "clergy", "name": "THE CLERGY"},
			{"key": "engineer", "name": "THE ENGINEERS"}]},
	{"key": "clearmind", "name": "Clear Mind", "path": "res://src/fx/dominion/clear_mind.gd",
		"blurb": "Everyone in the circle senses nothing unusual. Whoever walks in joins them.",
		"dp": 3, "cooldown": 60.0, "aim": "click", "shape": "everyone in the circle senses nothing special, 30 s; whoever walks in joins",
		"quiet": true, "alarm": 0.3, "authority": "dominion",
		"levels": [
			{"RADIUS": 5.0, "TRANCE_TIME": 30.0, "cooldown": 60.0},
			{"RADIUS": 5.4, "TRANCE_TIME": 32.0, "cooldown": 57.0},
			{"RADIUS": 5.8, "TRANCE_TIME": 34.0, "cooldown": 54.0},
			{"RADIUS": 6.2, "TRANCE_TIME": 37.0, "cooldown": 51.0},
			{"RADIUS": 6.5, "TRANCE_TIME": 40.0, "cooldown": 48.0, "twist": true, "twist_text": "Sleepwalk: click again to walk the entranced"}]},
	{"key": "saint", "name": "Saint or Sinner", "path": "res://src/fx/dominion/saint_or_sinner.gd",
		"blurb": "One is chosen. Everyone round them guards them at all cost, or kills them.",
		"dp": 3, "cooldown": 60.0, "aim": "wheel", "shape": "one is chosen; everyone round them guards them at all cost, or kills them: the wheel picks",
		"quiet": true, "alarm": 0.5, "authority": "dominion", "modes": [
			{"key": "saint", "name": "SAINT", "glyph": [0b01110, 0b10001, 0b01110, 0b00100, 0b01110], "color": Color(1.0, 0.9, 0.6, 0.9)},
			{"key": "sinner", "name": "SINNER", "glyph": [0b01110, 0b10001, 0b01110, 0b00100, 0b00100], "color": Color(1.0, 0.3, 0.25, 0.9)}],
		"levels": [
			{"RADIUS": 6.0, "SPAN": 30.0, "cooldown": 60.0},
			{"RADIUS": 6.4, "SPAN": 32.0, "cooldown": 57.0},
			{"RADIUS": 6.8, "SPAN": 34.0, "cooldown": 54.0},
			{"RADIUS": 7.2, "SPAN": 37.0, "cooldown": 51.0},
			{"RADIUS": 7.5, "SPAN": 40.0, "cooldown": 48.0, "twist": true, "twist_text": "Passed Mark: the mark outlives its bearer"}]},
	{"key": "priority", "name": "Rewrite Priority", "path": "res://src/fx/dominion/rewrite_priority.gd",
		"dp": 4, "cooldown": 75.0, "aim": "click", "shape": "a district puts one thing above all else, 25 s; Q/E picks it",
		"quiet": true, "alarm": 1.0, "authority": "dominion", "modes": [
			{"key": "work", "name": "WORK"}, {"key": "worship", "name": "WORSHIP"}, {"key": "hide", "name": "HIDE"},
			{"key": "escape", "name": "ESCAPE"}, {"key": "ignore", "name": "IGNORE"}]},
	{"key": "verdict", "name": "Mob Verdict", "path": "res://src/fx/dominion/mob_verdict.gd",
		"dp": 4, "cooldown": 90.0, "aim": "two clicks", "shape": "a district judges the one, or the building, of the first click",
		"quiet": true, "alarm": 2.0, "authority": "dominion"},
	{"key": "delusion", "name": "Collective Delusion", "path": "res://src/fx/dominion/collective_delusion.gd",
		"dp": 4, "cooldown": 90.0, "aim": "click", "shape": "a district believes a danger that is not there, or that all is well",
		"quiet": true, "authority": "dominion", "modes": [
			{"key": "danger", "name": "FALSE DANGER"}, {"key": "calm", "name": "ALL IS WELL", "area": {"r": 7.0}}]},
	{"key": "anathema", "name": "Anathema", "path": "res://src/fx/dominion/anathema.gd",
		"blurb": "A district is cursed so nobody stays, or hallowed so everyone does.",
		"dp": 4, "cooldown": 90.0, "aim": "click", "shape": "a district's buildings are cursed (nobody inside, fires left) or hallowed (everyone inside, and stays), 40 s; Q/E",
		"quiet": true, "alarm": 1.0, "authority": "dominion", "modes": [
			{"key": "cursed", "name": "CURSED"}, {"key": "hallowed", "name": "HALLOWED"}],
		"levels": [
			{"RADIUS": 6.0, "SPAN": 40.0, "cooldown": 90.0},
			{"RADIUS": 6.4, "SPAN": 44.0, "cooldown": 86.0},
			{"RADIUS": 6.8, "SPAN": 48.0, "cooldown": 82.0},
			{"RADIUS": 7.2, "SPAN": 52.0, "cooldown": 78.0},
			{"RADIUS": 7.5, "SPAN": 55.0, "cooldown": 74.0, "twist": true, "twist_text": "Spreading Mark: spreads to buildings near"}]},
	{"key": "sanctuary", "name": "Sacred Sanctuary", "path": "res://src/fx/dominion/sacred_sanctuary.gd",
		"blurb": "People at the first click wall off the second and set on who enters.",
		"dp": 4, "cooldown": 90.0, "aim": "two clicks", "shape": "the people at the first click wall the place at the second and set on whoever enters, 40 s; right-click: shape",
		"quiet": true, "alarm": 1.0, "authority": "dominion", "alt_steps_mode": true, "modes": [
			{"key": "circle", "name": "CIRCLE"}, {"key": "rect", "name": "RECTANGLE"}],
		"levels": [
			{"MAX_GUARDS": 40, "SPAN": 40.0, "PICK_R": 5.0, "cooldown": 90.0},
			{"MAX_GUARDS": 44, "SPAN": 44.0, "PICK_R": 5.25, "cooldown": 86.0},
			{"MAX_GUARDS": 48, "SPAN": 48.0, "PICK_R": 5.5, "cooldown": 82.0},
			{"MAX_GUARDS": 52, "SPAN": 52.0, "PICK_R": 5.75, "cooldown": 78.0},
			{"MAX_GUARDS": 55, "SPAN": 55.0, "PICK_R": 6.0, "cooldown": 74.0, "twist": true, "twist_text": "Pressed into Service: intruders guard"}]},
	{"key": "curfew", "name": "Curfew", "path": "res://src/fx/decree/curfew.gd",
		"dp": 4, "cooldown": 90.0, "aim": "click", "shape": "everyone in the circle sleeps where they stand, 30 s; a loud blow or a hurt wakes them",
		"quiet": true, "alarm": 1.0, "authority": "decree"},
	{"key": "erase", "name": "Erasing Distance", "path": "res://src/fx/decree/erasing_distance.gd",
		"blurb": "A dragged line folds to its middle, crushes, springs back.",
		"dp": 4, "cooldown": 60.0, "aim": "drag", "shape": "a line up to 10 long: within 1 crushed at its middle, buildings on it felled, within 2 cracked, within 3 thrown down; rubble left on it",
		"authority": "decree",
		"levels": [
			{"MAX_LEN": 10.0, "CRUSH_W": 1.0, "THROW_W": 3.0, "cooldown": 60.0},
			{"MAX_LEN": 10.5, "CRUSH_W": 1.05, "THROW_W": 3.15, "cooldown": 58.0},
			{"MAX_LEN": 11.0, "CRUSH_W": 1.1, "THROW_W": 3.3, "cooldown": 56.0},
			{"MAX_LEN": 11.5, "CRUSH_W": 1.15, "THROW_W": 3.45, "cooldown": 54.0},
			{"MAX_LEN": 12.0, "CRUSH_W": 1.2, "THROW_W": 3.6, "cooldown": 52.0, "twist": true, "twist_text": "Shortcut: the ends stay joined as a door"}]},
	{"key": "eminent", "name": "Eminent Domain", "path": "res://src/fx/decree/eminent_domain.gd",
		"blurb": "A dragged road is claimed: all on it torn down.",
		"dp": 4, "cooldown": 80.0, "aim": "drag", "shape": "a strip 10 long and 2 wide: every building, wall, stall, tree and piece of decor on it torn down, everyone on it thrown clear and knocked down at half health; leaves a clear street lined with rubble",
		"authority": "decree",
		"levels": [
			{"LENGTH": 10.0, "HALF_W": 1.0, "cooldown": 80.0},
			{"LENGTH": 10.5, "HALF_W": 1.05, "cooldown": 77.0},
			{"LENGTH": 11.0, "HALF_W": 1.1, "cooldown": 74.0},
			{"LENGTH": 11.5, "HALF_W": 1.15, "cooldown": 71.0},
			{"LENGTH": 12.0, "HALF_W": 1.2, "cooldown": 68.0, "twist": true, "twist_text": "Further Claim: a second strip, round a corner"}]},
	{"key": "fenced", "name": "Fenced Rule", "path": "res://src/fx/decree/fenced_rule.gd",
		"blurb": "A fenced district holds two of five rules for 30 s.",
		"dp": 5, "cooldown": 80.0, "aim": "click", "shape": "a circle of 7 for 30 s under two rules, your faithful too: NO RUNNING, NO ARMS (no guard strikes or seizes), NO DOORS, NO SIGHT (none sees past 2), NO LEAVING; Q/E",
		"authority": "decree", "modes": [
			{"key": "run_arms", "name": "NO RUNNING + NO ARMS"}, {"key": "run_doors", "name": "NO RUNNING + NO DOORS"},
			{"key": "run_sight", "name": "NO RUNNING + NO SIGHT"}, {"key": "run_leave", "name": "NO RUNNING + NO LEAVING"},
			{"key": "arms_doors", "name": "NO ARMS + NO DOORS"}, {"key": "arms_sight", "name": "NO ARMS + NO SIGHT"},
			{"key": "arms_leave", "name": "NO ARMS + NO LEAVING"}, {"key": "doors_sight", "name": "NO DOORS + NO SIGHT"},
			{"key": "doors_leave", "name": "NO DOORS + NO LEAVING"}, {"key": "sight_leave", "name": "NO SIGHT + NO LEAVING"}],
		"levels": [
			{"RADIUS": 7.0, "HOLD_TIME": 30.0, "cooldown": 80.0},
			{"RADIUS": 7.25, "HOLD_TIME": 32.0, "cooldown": 77.0},
			{"RADIUS": 7.5, "HOLD_TIME": 34.0, "cooldown": 74.0},
			{"RADIUS": 7.75, "HOLD_TIME": 36.0, "cooldown": 71.0},
			{"RADIUS": 8.0, "HOLD_TIME": 38.0, "cooldown": 68.0, "twist": true, "twist_text": "Third Clause: add one more rule"}]},
	{"key": "allroads", "name": "All Roads Lead Here", "path": "res://src/fx/control/all_roads_lead_here.gd",
		"blurb": "Every road in a district leads the people to one spot.",
		"dp": 4, "cooldown": 90.0, "aim": "click", "shape": "for 25 s every road in a district of 10 ends at the click: up to 80 people keep their own minds, but every way they take brings them here",
		"quiet": true, "alarm": 1.0, "authority": "passage",
		"levels": [
			{"RADIUS": 10.0, "MAX_PEOPLE": 80, "SPAN": 25.0, "cooldown": 90.0},
			{"RADIUS": 10.5, "MAX_PEOPLE": 88, "SPAN": 27.0, "cooldown": 87.0},
			{"RADIUS": 11.0, "MAX_PEOPLE": 95, "SPAN": 29.0, "cooldown": 84.0},
			{"RADIUS": 11.5, "MAX_PEOPLE": 102, "SPAN": 31.0, "cooldown": 81.0},
			{"RADIUS": 12.0, "MAX_PEOPLE": 110, "SPAN": 33.0, "cooldown": 78.0, "twist": true, "twist_text": "The Last Mile: a door of stars takes the gathered"}]},
	{"key": "yesterday", "name": "Yesterday's Door", "path": "res://src/fx/control/yesterdays_door.gd",
		"dp": 4, "cooldown": 90.0, "aim": "click", "shape": "a district of 6 steps back 10 s: everyone in it is where they stood, doing what they did, 10 seconds ago; the dead stay dead",
		"quiet": true, "alarm": 1.0, "authority": "passage"},
	{"key": "foldward", "name": "The Folded Ward", "path": "res://src/fx/control/the_folded_ward.gd",
		"blurb": "A square folds shut: nobody gets out, or nobody gets in.",
		"dp": 4, "cooldown": 90.0, "aim": "click", "shape": "a square of 6 folded so its edges meet, 25 s: NO WAY OUT, whoever walks out walks back in at the far side; NO WAY IN, whoever walks in walks out at the far side; Q/E",
		"quiet": true, "alarm": 1.0, "authority": "passage", "modes": [
			{"key": "out", "name": "NO WAY OUT"}, {"key": "in", "name": "NO WAY IN"}],
		"levels": [
			{"HALF": 3.0, "SPAN": 25.0, "cooldown": 90.0},
			{"HALF": 3.25, "SPAN": 27.0, "cooldown": 87.0},
			{"HALF": 3.5, "SPAN": 29.0, "cooldown": 84.0},
			{"HALF": 3.75, "SPAN": 31.0, "cooldown": 81.0},
			{"HALF": 4.0, "SPAN": 33.0, "cooldown": 78.0, "twist": true, "twist_text": "Pocket Square: click to carry the square away"}]},
	{"key": "tsunami", "look": "flood", "name": "Tsunami Breaker", "path": "res://src/fx/set2/tsunami_breaker.gd",
		"blurb": "A wall of water rolls across the town and sweeps away all in its path.",
		"dp": 4, "cooldown": 60.0, "aim": "drag", "shape": "moving wall", "authority": "ruin",
		"levels": [
			{"LENGTH": 6.5, "WIDTH": 8.0, "cooldown": 60.0},
			{"LENGTH": 7.0, "WIDTH": 8.5, "cooldown": 58.0},
			{"LENGTH": 7.5, "WIDTH": 9.0, "cooldown": 55.0},
			{"LENGTH": 8.0, "WIDTH": 10.0, "cooldown": 53.0},
			{"LENGTH": 8.5, "WIDTH": 11.0, "cooldown": 50.0, "twist": true, "twist_text": "Backwash: drags the living back"}]},
	{"key": "gravity", "name": "Gravity Distortion", "path": "res://src/fx/gravity_distortion.gd",
		"dp": 3, "cooldown": 60.0, "aim": "click", "shape": "pull field", "authority": "ruin"},
	{"key": "laser", "name": "Walking Laser Grid", "path": "res://src/fx/walking_laser_grid.gd",
		"dp": 3, "cooldown": 66.0, "aim": "drag", "shape": "moving lane", "authority": "ruin"},
	{"key": "orbital", "name": "Orbital Strike", "path": "res://src/fx/orbital_strike.gd",
		"dp": 3, "cooldown": 66.0, "aim": "click", "shape": "random bombardment", "authority": "ruin"},
	{"key": "cinder", "name": "Cinderfall Barrage", "path": "res://src/fx/set2/cinderfall_barrage.gd",
		"blurb": "A volcano rises and rains burning stone on the town.",
		"dp": 4, "cooldown": 75.0, "aim": "click", "shape": "volcano + stone rain", "authority": "ruin",
		"levels": [
			{"STONES": 20, "RADIUS": 5.8, "cooldown": 75.0},
			{"STONES": 22, "RADIUS": 5.8, "cooldown": 72.0},
			{"STONES": 24, "RADIUS": 6.2, "cooldown": 70.0},
			{"STONES": 26, "RADIUS": 6.6, "cooldown": 66.0},
			{"STONES": 28, "RADIUS": 7.0, "cooldown": 62.0, "twist": true, "twist_text": "Lava Pool: a burning pool stays 15 s"}]},
	{"key": "judgement", "name": "Judgement of the Ancients", "path": "res://src/fx/set2/judgement_of_the_ancients.gd",
		"dp": 4, "cooldown": 90.0, "aim": "click", "shape": "8 punches + slam", "authority": "ruin"},
	{"key": "glacial", "name": "Glacial Cataclysm", "path": "res://src/fx/set2/glacial_cataclysm.gd",
		"dp": 4, "cooldown": 90.0, "aim": "click", "shape": "burst + freeze + ice", "authority": "ruin"},
	{"key": "solaris", "name": "Light of Solaris", "path": "res://src/fx/solaris/light_of_solaris.gd",
		"blurb": "A pillar of sunfire burns the spot, then leaves a pit that takes all.",
		"dp": 4, "cooldown": 105.0, "aim": "click", "shape": "5 s pillar of sunfire; leaves a pit that takes all who enter",
		"authority": "ruin",
		"levels": [
			{"RADIUS": 2.2, "BEAM_TIME": 5.0, "cooldown": 105.0},
			{"RADIUS": 2.4, "BEAM_TIME": 5.0, "cooldown": 100.0},
			{"RADIUS": 2.6, "BEAM_TIME": 5.5, "cooldown": 100.0},
			{"RADIUS": 2.8, "BEAM_TIME": 6.0, "cooldown": 95.0},
			{"RADIUS": 3.0, "BEAM_TIME": 6.5, "cooldown": 90.0, "twist": true, "twist_text": "Wandering Sun: drifts toward the crowd"}]},
	{"key": "voice", "name": "Voice of God", "path": "res://src/fx/dominion/voice_of_god.gd",
		"blurb": "One command the whole town obeys. Q and E pick the command.",
		"dp": 5, "cooldown": 180.0, "aim": "click", "shape": "one command the whole town obeys; Q/E picks it",
		"quiet": true, "alarm": 6.0, "authority": "dominion", "modes": [
			{"key": "kneel", "name": "KNEEL"}, {"key": "halt", "name": "HALT"}, {"key": "flee", "name": "FLEE"},
			{"key": "gather", "name": "GATHER"}, {"key": "return", "name": "RETURN"}, {"key": "silence", "name": "SILENCE"},
			{"key": "judge", "name": "JUDGE"}],
		"levels": [
			{"COMMAND_X": 1.0, "GATHER_CAPACITY": 150, "cooldown": 180.0},
			{"COMMAND_X": 1.1, "GATHER_CAPACITY": 160, "cooldown": 170.0},
			{"COMMAND_X": 1.2, "GATHER_CAPACITY": 175, "cooldown": 160.0},
			{"COMMAND_X": 1.3, "GATHER_CAPACITY": 185, "cooldown": 150.0},
			{"COMMAND_X": 1.4, "GATHER_CAPACITY": 200, "cooldown": 140.0, "twist": true, "twist_text": "Second Word: click again for a second command"}]},
	{"key": "gatebelow", "name": "The Gate Below", "path": "res://src/fx/death/the_gate_below.gd",
		"blurb": "The ground splits; hands drag the living under and their souls wither.",
		"dp": 5, "cooldown": 90.0, "aim": "click",
		"shape": "the ground splits into a jagged rift filling the 6 around the click for 12 s, with 36 grasping hands reaching up all over it; every 0.5 s they drag the nearest within 6 to its edge and under, leaving no body; when it closes every soul it took climbs out as a wraith, flies out along its own sector of the ring, then hunts the nearest living person within 12 of it in that sector for 20 s: a wraith's touch withers him for 6 s (grey, slowed, panicking) and he dies where he stands, leaving a body; 3 touches and it is spent",
		"authority": "death",
		"levels": [
			{"REACH": 6.0, "EDGE": 4.2, "SPAN": 12.0, "WRAITH_TOUCHES": 3, "cooldown": 90.0},
			{"REACH": 6.25, "EDGE": 4.375, "SPAN": 12.5, "WRAITH_TOUCHES": 3, "cooldown": 87.0},
			{"REACH": 6.5, "EDGE": 4.55, "SPAN": 13.0, "WRAITH_TOUCHES": 4, "cooldown": 84.0},
			{"REACH": 6.75, "EDGE": 4.725, "SPAN": 13.5, "WRAITH_TOUCHES": 4, "cooldown": 81.0},
			{"REACH": 7.0, "EDGE": 4.9, "SPAN": 14.0, "WRAITH_TOUCHES": 5, "cooldown": 78.0, "twist": true, "twist_text": "Graves Answer: graves drag the living down"}]},
	{"key": "abolition", "name": "Abolition", "path": "res://src/fx/decree/abolition.gd",
		"blurb": "One law is void for 15 s: the clock, the escape limit or the ward. Once only.",
		"dp": 5, "cooldown": 999.0, "aim": "click", "shape": "one law is void for 15 s: the clock (time stops), the escape limit, the ward; Q/E; once",
		"quiet": true, "alarm": 4.0, "authority": "decree", "modes": [
			{"key": "clock", "name": "THE CLOCK"}, {"key": "escape", "name": "THE ESCAPE LIMIT"},
			{"key": "ward", "name": "THE CITADEL'S WARD"}]},
	{"key": "tempest", "look": "storm", "name": "Wrath of the Sky", "path": "res://src/fx/ruin/tempest.gd",
		"blurb": "A storm covers the town; bolts fall, rain drives people in. Once only.",
		"dp": 5, "cooldown": 999.0, "aim": "click", "shape": "a storm over the whole town: 25 s of bolts, the rain drives people in; once",
		"authority": "ruin",
		"levels": [
			{"STORM_TIME": 25.0, "VOLLEY": Vector2i(5, 7), "VOLLEY_EVERY": 1.3},
			{"STORM_TIME": 27.0, "VOLLEY": Vector2i(5, 7), "VOLLEY_EVERY": 1.3},
			{"STORM_TIME": 29.0, "VOLLEY": Vector2i(6, 8), "VOLLEY_EVERY": 1.3},
			{"STORM_TIME": 31.0, "VOLLEY": Vector2i(6, 8), "VOLLEY_EVERY": 1.2},
			{"STORM_TIME": 33.0, "VOLLEY": Vector2i(7, 9), "VOLLEY_EVERY": 1.2, "twist": true, "twist_text": "Called Bolts: click to call a bolt every 3 s"}]},
	{"key": "shatter", "look": "quake", "name": "Earthshatter", "path": "res://src/fx/ruin/earthshatter.gd",
		"blurb": "The ground tears open from click to click, and stays so. Once only.",
		"dp": 5, "cooldown": 999.0, "aim": "two clicks", "shape": "the ground torn open from one click to the next, slowly; the crack stays; once",
		"authority": "ruin",
		"levels": [
			{"MAX_LENGTH": 18.0, "HALF": 1.1, "SPEED": 2.0},
			{"MAX_LENGTH": 20.0, "HALF": 1.2, "SPEED": 2.0},
			{"MAX_LENGTH": 22.0, "HALF": 1.2, "SPEED": 2.2},
			{"MAX_LENGTH": 24.0, "HALF": 1.3, "SPEED": 2.2},
			{"MAX_LENGTH": 26.0, "HALF": 1.4, "SPEED": 2.5, "twist": true, "twist_text": "Fault Lines: forks twice as it runs"}]},
	{"key": "everydoor", "name": "Every Door", "path": "res://src/fx/control/every_door.gd",
		"dp": 5, "cooldown": 999.0, "aim": "click", "shape": "every door in town for 20 s: SHUT, nobody goes in or out of a building or the town; OPEN, everyone inside is thrown into the street and no building takes anyone; Q/E; once",
		"quiet": true, "alarm": 1.0, "authority": "passage", "modes": [
			{"key": "shut", "name": "SHUT"}, {"key": "open", "name": "OPEN"}]},
	{"key": "schism", "name": "Divine Schism", "path": "res://src/fx/dominion/divine_schism.gd",
		"blurb": "Two sides form, each sure the other is the enemy. Once a descent.",
		"dp": 6, "cooldown": 999.0, "aim": "click", "shape": "two sides, each sure the other is the enemy; once a descent",
		"authority": "dominion", "modes": [
			{"key": "faction", "name": "FACTION SPLIT"}, {"key": "purge", "name": "PURGE", "area": {"r": 1.5}},
			{"key": "custom", "name": "CUSTOM", "aim": "two clicks", "area": {"shape": "regions", "r": 5.0}},
			{"key": "spreading", "name": "SPREADING", "area": {"r": 3.0}},
			{"key": "tumult", "name": "TUMULT"}],
		"levels": [
			{"REGION": 14.0, "MAX_FIGHTERS": 140, "DURATION": 25.0},
			{"REGION": 15.0, "MAX_FIGHTERS": 150, "DURATION": 27.0},
			{"REGION": 16.0, "MAX_FIGHTERS": 160, "DURATION": 29.0},
			{"REGION": 17.0, "MAX_FIGHTERS": 170, "DURATION": 32.0},
			{"REGION": 18.0, "MAX_FIGHTERS": 180, "DURATION": 35.0, "twist": true, "twist_text": "Turn the Tide: click a fighter to turn them"}]},
	{"key": "pale", "name": "Pale Reign", "path": "res://src/fx/death/pale_reign.gd",
		"blurb": "A district goes grey; pale ghosts run it, and every death adds one.",
		"dp": 6, "cooldown": 120.0, "aim": "click",
		"shape": "the colour drains out of a district of 10 for 16 s, grey and silent: everyone in it crawls, its fires gutter, the bell is hushed; 4 pale ghosts pour out at once and every 1.5 s the weakest one still there dies without a sound and rises as your grey-eyed servant for 20 s (16 at most); every death in the district adds a ghost (24 at a time); the ghosts run through walls at 2.2 times a walk, kill by touch only inside the district, and at the 24th kill they kill no more but run on and frighten, all the reign, and sink when it ends",
		"authority": "death",
		"levels": [
			{"RADIUS": 10.0, "SPAN": 16.0, "HORDE_KILLS": 24, "cooldown": 120.0},
			{"RADIUS": 10.25, "SPAN": 17.0, "HORDE_KILLS": 26, "cooldown": 116.0},
			{"RADIUS": 10.5, "SPAN": 18.0, "HORDE_KILLS": 28, "cooldown": 112.0},
			{"RADIUS": 10.75, "SPAN": 19.0, "HORDE_KILLS": 30, "cooldown": 108.0},
			{"RADIUS": 11.0, "SPAN": 20.0, "HORDE_KILLS": 32, "cooldown": 104.0, "twist": true, "twist_text": "The Pall Grows: each death widens the grey"}]},
	{"key": "fargate", "name": "The Far Gate", "path": "res://src/fx/control/the_far_gate.gd",
		"dp": 6, "cooldown": 999.0, "aim": "click", "shape": "a door of stars opens for 15 s: up to 40 people within 10 walk through it with their dogs and goods, gone for the night; soldiers resist; once a descent",
		"quiet": true, "alarm": 1.0, "authority": "passage"},
	{"key": "heavendoor", "name": "Heaven's Door", "path": "res://src/fx/control/heavens_door.gd",
		"blurb": "A great door falls from heaven and draws all before it in.",
		"dp": 6, "cooldown": 999.0, "aim": "drag", "shape": "a great door falls from heaven: it crushes where it lands, then opens and for 12 s draws in everyone and everything in the half circle of 16 before it; buildings there are torn apart; drag to face it; once a descent",
		"authority": "passage",
		"levels": [
			{"PULL_R": 16.0, "SPAN": 12.0, "PULL_FAR": 0.6, "LAND_DAMAGE": 40.0},
			{"PULL_R": 17.0, "SPAN": 13.0, "PULL_FAR": 0.68, "LAND_DAMAGE": 45.0},
			{"PULL_R": 18.0, "SPAN": 14.0, "PULL_FAR": 0.75, "LAND_DAMAGE": 50.0},
			{"PULL_R": 19.0, "SPAN": 15.0, "PULL_FAR": 0.82, "LAND_DAMAGE": 55.0},
			{"PULL_R": 20.0, "SPAN": 16.0, "PULL_FAR": 0.9, "LAND_DAMAGE": 60.0, "twist": true, "twist_text": "Twin Doors: two doors back to back, the whole circle"}]},
	{"key": "deaddoors", "name": "Doors of the Dead", "path": "res://src/fx/control/doors_of_the_dead.gd",
		"blurb": "Every door opens onto hell; the dead pour out. Once a descent.",
		"dp": 6, "cooldown": 999.0, "aim": "click", "shape": "every door in a district of 12 opens onto the other side: the air turns cold and everyone in it slows, the houses throw out whoever sheltered there, and for 45 s hellhounds, ghosts and demons pour out without end to hunt the town and claw it down; once a descent",
		"authority": "passage",
		"levels": [
			{"RADIUS": 12.0, "MAX_DOORS": 18, "SPAN": 45.0, "MAX_SPIRITS": 160},
			{"RADIUS": 12.5, "MAX_DOORS": 20, "SPAN": 49.0, "MAX_SPIRITS": 175},
			{"RADIUS": 13.0, "MAX_DOORS": 21, "SPAN": 52.0, "MAX_SPIRITS": 190},
			{"RADIUS": 13.5, "MAX_DOORS": 22, "SPAN": 56.0, "MAX_SPIRITS": 205},
			{"RADIUS": 14.0, "MAX_DOORS": 24, "SPAN": 60.0, "MAX_SPIRITS": 220, "twist": true, "twist_text": "Rise Again: the horde's dead rise as ghosts"}]},
	{"key": "cage", "name": "The Closing Cage", "path": "res://src/fx/decree/the_closing_cage.gd",
		"blurb": "A ring of bars closes in and crushes. Once a descent.",
		"dp": 6, "cooldown": 999.0, "aim": "click", "shape": "a ring of bars round a district of 12 closes to 1.5 across over 30 s: nobody passes it, people are pushed in ahead of it, one pinned against a building is cut down, every building it reaches is crushed, and at the end all inside die; once a descent",
		"authority": "decree",
		"levels": [
			{"RADIUS": 12.0, "CLOSE_TIME": 30.0},
			{"RADIUS": 12.5, "CLOSE_TIME": 29.0},
			{"RADIUS": 13.0, "CLOSE_TIME": 28.0},
			{"RADIUS": 13.5, "CLOSE_TIME": 27.0},
			{"RADIUS": 14.0, "CLOSE_TIME": 26.0, "twist": true, "twist_text": "Dragged Cage: click to drag the cage along"}]},
	{"key": "sealed", "name": "The Sealed Verdict", "path": "res://src/fx/decree/the_sealed_verdict.gd",
		"blurb": "A district is written down; at 30 s all inside die.",
		"dp": 6, "cooldown": 999.0, "aim": "click", "shape": "a district of 10 written into the ledger: the town sees nothing and goes on, walking in and out; at 30 s the bell strikes once and everyone inside at that moment dies where he stands, without a cry, indoors too; once a descent",
		"quiet": true, "authority": "decree",
		"levels": [
			{"RADIUS": 10.0, "COUNTDOWN": 30.0},
			{"RADIUS": 10.5, "COUNTDOWN": 29.0},
			{"RADIUS": 11.0, "COUNTDOWN": 28.0},
			{"RADIUS": 11.5, "COUNTDOWN": 27.0},
			{"RADIUS": 12.0, "COUNTDOWN": 26.0, "twist": true, "twist_text": "The Ledger Remembers: all who stood in it die"}]},
	{"key": "serpent", "name": "The Pale Serpent", "path": "res://src/fx/death/pale_serpent.gd",
		"blurb": "A vast serpent glides in on cold fog; its shadow kills. Once a descent.",
		"dp": 6, "cooldown": 999.0, "aim": "drag",
		"shape": "a vast feathered serpent, twice the old size, rises out of the ground and glides along the drag (14 at most) for 10 s, then loops once, a wave of fog and frost rolling ahead of it and the lights dimming as it comes: whoever its shadow crosses (4 wide) dies at once without a sound and lies whole, ready to rise, and the soul flies into the serpent; everyone out in the open within 8 ahead of it, in a cone of 30 degrees each side, panics; houses are left standing; whoever sees it rise within 12 sickens for 20 s, slowed, and takes the plague if it is in town; everyone within 5 of it flees; drag to send it; once a descent",
		"authority": "death",
		"levels": [
			{"LENGTH": 14.0, "BAND": 2.0, "SIGHT": 12.0, "SICK": 20.0},
			{"LENGTH": 14.5, "BAND": 2.1, "SIGHT": 12.5, "SICK": 21.0},
			{"LENGTH": 15.0, "BAND": 2.2, "SIGHT": 13.0, "SICK": 22.0},
			{"LENGTH": 15.5, "BAND": 2.3, "SIGHT": 13.5, "SICK": 23.0},
			{"LENGTH": 16.0, "BAND": 2.4, "SIGHT": 14.0, "SICK": 24.0, "twist": true, "twist_text": "Shed Skin: a sick band along its path"}]},
	{"key": "gravetide", "name": "Grave Tide", "path": "res://src/fx/death/grave_tide.gd",
		"blurb": "Graves burst; the dead storm in with a bone giant. Once a descent.",
		"dp": 6, "cooldown": 999.0, "aim": "click",
		"shape": "the graves of the whole city burst (up to 24, one in each district and between), each raising a skeleton warrior and a ghoul that hunt from where they rose; every unused body in town (up to 30, the oldest first) gets up as a zombie too, 60 of the living dead at most, each for 40 s, and they claw down the buildings they pass; a giant of bones assembles at the grave nearest the click over 1.2 s and walks the town by the streets from grave to grave, hunting any soldier within 10: it lives 60 s, lands with a slam and slams again every 3 s (soldiers within 3.5 die, everyone else is thrown back and frightened, and the buildings in reach are struck), takes 12 blows, claws down the walls in its way, fells a soldier with a blow, and the undead within 6 of it move 20% faster; the buildings a night needs standing are spared; once a descent",
		"authority": "death",
		"levels": [
			{"GIANT_LIFE": 60.0, "GIANT_BLOWS": 12, "SLAM_R": 3.5, "SLAM_WRECK": 60.0},
			{"GIANT_LIFE": 63.0, "GIANT_BLOWS": 13, "SLAM_R": 3.6, "SLAM_WRECK": 65.0},
			{"GIANT_LIFE": 66.0, "GIANT_BLOWS": 14, "SLAM_R": 3.7, "SLAM_WRECK": 70.0},
			{"GIANT_LIFE": 69.0, "GIANT_BLOWS": 15, "SLAM_R": 3.8, "SLAM_WRECK": 75.0},
			{"GIANT_LIFE": 72.0, "GIANT_BLOWS": 16, "SLAM_R": 4.0, "SLAM_WRECK": 80.0, "twist": true, "twist_text": "Scattered Bones: the giant falls to skeletons"}]},
	{"key": "nova", "name": "Nuclear Nova", "path": "res://src/fx/nuclear_nova.gd",
		"dp": 4, "cooldown": 120.0, "aim": "click", "shape": "huge circle", "authority": "ruin"},
]
const ICON_DIR := "res://assets/pixellab/icons/"
## Preview clips for the draft: each power recorded once from the sandbox (bash tools/capture.sh --capture-clip)
## into one sprite sheet -- CLIP_FRAMES frames spread over the whole effect, CLIP_COLUMNS to a row.
const CLIP_DIR := "res://assets/clips/"
const CLIP_FRAMES := 16
const CLIP_COLUMNS := 4
const CLIP_SIZE := Vector2i(152, 86)
## How fast the draft plays a clip: 16 frames at 8 a second is a two-second time-lapse of the whole power.
const CLIP_FPS := 8.0


## How far each power is seen and heard, how severe it is and how long it stays dangerous (v0.04 local awareness):
## [sight, sound, severity, seconds]. People inside its area plus Person.THREAT_MARGIN run clear of it; within sight
## or earshot they stop and look; beyond that they go on with their day.
const REACH := {
	"heaven": [6.0, 9.0, 0.5, 3.0], "tornado": [8.0, 11.0, 0.6, 10.0], "dragon": [8.0, 11.0, 0.6, 5.0],
	"tsunami": [8.0, 12.0, 0.7, 5.0], "gravity": [6.0, 9.0, 0.6, 6.0], "laser": [7.0, 10.0, 0.6, 6.0],
	"orbital": [9.0, 14.0, 0.7, 6.0], "cinder": [10.0, 16.0, 0.8, 8.0], "judgement": [9.0, 14.0, 0.8, 6.0],
	"glacial": [8.0, 12.0, 0.7, 6.0], "solaris": [12.0, 16.0, 0.9, 6.5], "smite": [5.0, 9.0, 0.4, 2.0], "schism": [14.0, 18.0, 0.8, 8.0],
	"nova": [40.0, 40.0, 1.0, 4.0],
	"scatter": [7.0, 10.0, 0.6, 5.0],
	"windfall": [5.0, 8.0, 0.5, 3.0],
	"hellspark": [5.0, 8.0, 0.6, 6.0],
	"pilgrim": [6.0, 9.0, 0.4, 15.0],
	"deep": [5.0, 8.0, 0.4, 4.0],
	"houndgate": [6.0, 9.0, 0.6, 30.0],
	# Raise the Dead: the dead getting up in the street is seen and heard as a hound gate's hounds are; the danger lasts the
	# zombies' 30 s (a spirit's is its own fright)
	"raise": [6.0, 9.0, 0.6, 30.0],
	# Gravecall: three pale spirits rising and drifting through the street are seen and heard like a spirit's wail; the danger lasts the haunt
	"gravecall": [5.0, 8.0, 0.5, 20.0],
	# Heaven's Door: a door taller than a house falling out of a shaft of light is seen and heard across the town, as the
	# Light of Solaris is; the danger lasts its opening and its pull
	"heavendoor": [16.0, 22.0, 0.9, 16.0],
	# Doors of the Dead: a district's doors burning cold and the other side pouring out of them is seen and heard far
	# off; the danger lasts the span
	"deaddoors": [16.0, 20.0, 1.0, 50.0],
	# The Gate Below: the ground opening into a pit ringed in bone and pale arms dragging people under are seen and heard
	# across the square; the danger lasts the pit's 12 s
	"gatebelow": [10.0, 14.0, 0.8, 12.0],
	# Pale Reign: a district gone grey is seen across the town, but it is silent (it hushes the town), so it is heard only
	# near; the danger lasts its 16 s
	"pale": [14.0, 10.0, 0.8, 16.0],
	# The Pale Serpent: a serpent the size of a street gliding over the roofs is seen across the town and heard far (wind and
	# feathers); the danger lasts its glide and loop
	"serpent": [24.0, 16.0, 0.9, 14.0],
	# Grave Tide: the dead getting up all over the town are seen far and heard (bone grinding, the giant's steps); the danger
	# is held where the horde converges, the click, while it gathers
	"gravetide": [20.0, 18.0, 0.9, 20.0],
	"shatter": [8.0, 12.0, 0.8, 6.0],
	# Tempest: seen by the whole town as it gathers; the cast's own danger is small (the bolts frighten, one by one)
	"tempest": [40.0, 40.0, 0.3, 2.0],
	# Breathing Is Prohibited: a grey-gold haze where sound dies is seen more than heard; dangerous while the air is gone
	"breath": [6.0, 6.0, 0.6, 8.0],
	# Erasing Distance: a street folding shut like cloth and tearing open again is seen and heard across a district;
	# the danger lasts the fold and the spring back
	"erase": [10.0, 14.0, 0.8, 4.0],
	# Disorder: a crooked bell tolling over a market is heard across a district; its danger is the toll itself, short
	"disorder": [8.0, 12.0, 0.4, 3.0],
	# Eminent Domain: a street of houses torn down in one roar is seen and heard across a district; the danger is the
	# tear and the throw
	"eminent": [10.0, 16.0, 0.8, 3.0],
	# Fenced Rule: a ring of iron posts driven into a district rings across it; its danger is the driving, short and mild
	"fenced": [9.0, 13.0, 0.4, 3.0],
	# The Closing Cage: a ring of brass bars grinding in across a district is seen and heard far off; the danger is
	# deadly and lasts the whole close
	"cage": [16.0, 20.0, 1.0, 31.0],
}
## When each loud power first kills (v0.11.2, spec §3.2): seconds after the cast, read from its effect script's own constants
## (tests/test_awareness.gd checks each). A loud power's danger counts from here (Crowd.on_cast()); the town looks at the
## build-up until then. Quiet powers (Ember too) register no danger and have none.
const IMPACT := {
	"smite": 0.35, "heaven": 1.4, "tornado": 1.0, "dragon": 1.2, "tsunami": 1.9, "gravity": 0.8, "laser": 2.0,
	"orbital": 1.45, "cinder": 1.2, "judgement": 2.0, "glacial": 1.2, "solaris": 1.2, "schism": 1.8, "nova": 2.3, "tempest": 5.0, "scatter": 0.9, "shatter": 1.2, "windfall": 0.8,
	"hellspark": 0.6, "pilgrim": 0.8, "deep": 0.8, "houndgate": 3.0, "heavendoor": 1.2, "deaddoors": 2.6,
	"breath": 0.5, "erase": 2.1, "disorder": 0.85, "eminent": 0.8, "fenced": 0.8, "cage": 0.8,
	"raise": 0.8, "gravecall": 0.8, "gatebelow": 2.5, "pale": 1.5, "serpent": 1.0, "gravetide": 1.2,
}
## For a cast with no known power (the sandbox, scripted tests): v0.03's single 7-unit fright, heard to 10.
const REACH_DEFAULT := [7.0, 10.0, 0.6, 4.0]


## Seconds from a loud power's cast to its first impact (IMPACT), 0.0 for any other key.
static func impact(key: String) -> float:
	return float(IMPACT.get(key, 0.0))


## What a witness of this power's cast takes it for (Suspicion): the row's "look" (the word "none" is Suspicion.NONE);
## without one a quiet power, or an unknown key (the sandbox's and scripted tests' cast), has none and a loud power is
## Suspicion.UNNATURAL.
static func look(key: String) -> StringName:
	var row := get_power(key)
	if row.is_empty():
		return Suspicion.NONE
	if row.has("look"):
		var word: String = row["look"]
		return Suspicion.NONE if word == "none" else StringName(word)
	return Suspicion.NONE if row.get("quiet", false) else Suspicion.UNNATURAL


static func get_power(key: String) -> Dictionary:
	for p: Dictionary in POWERS:
		if p.key == key:
			return p
	return {}


## The highest ability level (god P1, spec §5.4): levels run 1 to MAX_LEVEL.
const MAX_LEVEL := 5
## The levels at which a power costs one more Might (spec §6): reaching 3 adds 1, reaching 5 adds 1.
const MIGHT_STEPS := [3, 5]
## What level_change() says for a power whose row has no `levels` table yet (Ruin's and Dominion's powers have one; the other rows do not yet).
const NO_LEVELS := "Levels to come"
## The keys a level table holds besides stats: level 5's twist flag, its one-line text, and the aim the twist may bring (aim_at():
## Smite's Gathered Storm is a drag).
const TWIST_KEYS := ["twist", "twist_text", "aim"]


## What a power costs in Might at a level (spec §6): its `dp` plus one for each MIGHT_STEPS entry the level has reached.
## The level is clamped to 1-MAX_LEVEL; 0 for an unknown key. (The "dp" field keeps its name, ruling C1.)
static func might(key: String, level := 1) -> int:
	var p := get_power(key)
	if p.is_empty():
		return 0
	var lv := clampi(level, 1, MAX_LEVEL)
	var total := int(p.get("dp", 0))
	for step: int in MIGHT_STEPS:
		if step <= lv:
			total += 1
	return total


## True when the power's row has a `levels` table (an Array of MAX_LEVEL Dictionaries, index 0 = level 1, each mapping a stat name
## to the number its effect reads; index 4 also holds "twist": true and "twist_text").
static func has_levels(key: String) -> bool:
	return not _table(get_power(key)).is_empty()


## A row's levels table, or an empty Array when it has none.
static func _table(entry: Dictionary) -> Array:
	var t: Variant = entry.get("levels")
	return t as Array if t is Array else []


## The entry's value for `stat` at `level` (clamped 1-MAX_LEVEL) when it has a table naming that stat, else `base`.
static func stat_in(entry: Dictionary, level: int, stat: String, base: Variant) -> Variant:
	var table := _table(entry)
	if table.is_empty():
		return base
	var row: Variant = table[clampi(level, 1, table.size()) - 1]
	if row is Dictionary and (row as Dictionary).has(stat):
		return (row as Dictionary)[stat]
	return base


## A power's number for `stat` at `level`: its table's value, or `base` (the effect's own constant) without one.
static func level_stat(key: String, level: int, stat: String, base: Variant) -> Variant:
	return stat_in(get_power(key), level, stat, base)


## What an effect calls for each number its level may change: `PowerBook.stat(extra, "<key>", "<stat>", CONST)`. The level is
## extra["level"] (Rules.cast() puts it on every cast), 1 when absent. A power with no table plays exactly as it always did.
static func stat(extra: Dictionary, key: String, stat_name: String, base: Variant) -> Variant:
	return level_stat(key, int(extra.get("level", 1)), stat_name, base)


## The cooldown a power's mode carries (Will-o'-Wisp's ENTHRALL), or -1.0 when the mode has none (or the power no such mode): the cast
## then takes the power's own, at its level.
static func mode_cooldown(key: String, mode_key: String) -> float:
	for m: Dictionary in get_power(key).get("modes", []):
		if String(m.get("key", "")) == mode_key and m.has("cooldown"):
			return float(m.cooldown)
	return -1.0


## A power's cooldown in seconds at `level`: the "cooldown" its table gives that level, else the row's own; 0.0 for an unknown key.
## (Tempest and Earthshatter have no cooldown stat: they stay at the row's 999, once.)
static func cooldown(key: String, level := 1) -> float:
	var p := get_power(key)
	if p.is_empty():
		return 0.0
	return float(stat_in(p, level, "cooldown", p.get("cooldown", 0.0)))


## True when this cast carries a power's level-5 twist: its level is 5 and that row's level 5 has one. Level 1-4, no level and a
## power without a table are all false -- an effect gates its twist on this before it draws a random number or schedules anything.
static func twist_at(extra: Dictionary, key: String) -> bool:
	return int(extra.get("level", 1)) == MAX_LEVEL and bool(stat(extra, key, "twist", false))


## How a power is aimed at `level`: that level's row's "aim" when it has one (Smite's level 5 is a drag), else the power's own
## ("click" for an unknown key).
static func aim_at(key: String, level: int) -> String:
	return aim_in(get_power(key), level)


## aim_at() for a row given directly.
static func aim_in(entry: Dictionary, level: int) -> String:
	return String(stat_in(entry, level, "aim", entry.get("aim", "click")))


## The one-line twist a power gains at level 5, or "" for a power without one.
static func twist(key: String) -> String:
	return twist_in(get_power(key))


## The entry's level-5 twist text ("" when it has no table or no twist).
static func twist_in(entry: Dictionary) -> String:
	var table := _table(entry)
	if table.size() < MAX_LEVEL:
		return ""
	var top: Variant = table[MAX_LEVEL - 1]
	if top is Dictionary and bool((top as Dictionary).get("twist", false)):
		return String((top as Dictionary).get("twist_text", ""))
	return ""


## What level_change() calls a stat when it prints it: the name an effect reads -> a few plain words (R4). A stat not named here
## prints under its own name. "<key>.<stat>" beats "<stat>" for the one name two powers use differently.
const STAT_LABELS := {
	"KILL_R": "kill radius", "DAMAGE": "damage", "cooldown": "cooldown", "START_LEVEL": "start fire", "REACH": "reach",
	"PULL_RADIUS": "pull radius", "LIFETIME": "life", "BLASTS": "bursts", "RADIUS": "radius", "cinder.RADIUS": "rain radius",
	"BEAM_TIME": "burn time", "BREATH_TIME": "breath", "SWEEP_ARC": "sweep", "LENGTH": "travel", "WIDTH": "wall width",
	"STONES": "stones", "STORM_TIME": "storm", "VOLLEY": "bolts", "VOLLEY_EVERY": "volley every",
	"MAX_LENGTH": "longest crack", "HALF": "fall width", "SPEED": "crawl",
	"whisper.REACH": "walk reach", "ATTACK_SECS": "attack", "DISCORD_R": "circle", "DISCORD_TIME": "forgetting",
	"SEED": "starting madness", "LURE_MAX": "lure cap", "WISP_TIME": "lure time", "ENTHRALL_TIME": "enthrall",
	"TRANCE_TIME": "trance", "SPAN": "span", "MAX_GUARDS": "guards", "PICK_R": "guard reach", "anathema.RADIUS": "district",
	"COMMAND_X": "command length", "GATHER_CAPACITY": "gather cap", "REGION": "region", "MAX_FIGHTERS": "fighters",
	"DURATION": "length",
	# Death's and Decree's twenty (the Death and Decree ability levels spec). SPAN keeps "span" for Dominion's rows; theirs read "time".
	"MARK_TIME": "death in", "LEAPS": "leaps", "GAWKERS": "gawkers", "LOOK_R": "drawn from", "ZOMBIE_LIFE": "zombie time", "CHAIN": "chain",
	"SPIRIT_LIFE": "spirit time", "INFECT_MAX": "infected", "INFECT_R": "reach", "SPIRITS": "wraiths", "HAUNT": "haunt",
	"FREEZE": "freeze", "MOST": "hidden", "MARK_R": "reach", "guise.SPAN": "time", "WALK_LIFE": "walk time",
	"KILLS_MOST": "kills", "ATTACK_R": "attack reach", "EDGE": "rift", "WRAITH_TOUCHES": "wraith touches",
	"gatebelow.SPAN": "time", "pale.SPAN": "time", "HORDE_KILLS": "kills", "BAND": "shadow", "SIGHT": "seen from",
	"SICK": "sickness", "GIANT_LIFE": "giant time", "GIANT_BLOWS": "giant blows", "SLAM_R": "slam",
	"SLAM_WRECK": "slam on walls", "HOLD_TIME": "hold", "MAX_NAMED": "named", "redefine.SPAN": "time", "bound.SPAN": "time",
	"MAX_LEN": "line", "CRUSH_W": "crush", "THROW_W": "throw", "HALF_W": "width", "CLOSE_TIME": "closes in",
	"COUNTDOWN": "bell in",
	# The Veil's ten (the Veil ability levels spec). A sized stat prints "light / dark".
	"ILL_MOST": "fall ill", "ILL_REACH": "ill reach", "blight.DUSK_R": "rot dusk", "SLEEP_TIME": "sleep", "cloak.SPAN": "hidden for",
	"VEIL_TIME": "veil time", "dreamless.MOST": "sit down", "REST": "found in", "HOLD": "hold", "shadowplay.SPAN": "play",
	"FULL_R": "full size", "GROW": "growth", "NIGHT_TIME": "night", "TAKE_LAST": "most taken", "TORCHES": "torches",
	# Passage's ten (the Passage ability levels spec gave none: the tree printed the constants' names).
	"skylift.T_TAKE": "lifts in", "windfall.SEGMENTS": "heaps", "windfall.CLEAR_WORK": "clearing work", "houndgate.HOUNDS": "hounds",
	"houndgate.HUNT": "hunt", "houndgate.BLOWS": "blows to fell", "hellspark.OPEN": "open for", "deep.PULL_CORE": "pull",
	"mirror.MIRROR_TIME": "open for", "allroads.MAX_PEOPLE": "people", "deaddoors.MAX_DOORS": "doors",
	"deaddoors.MAX_SPIRITS": "spirits", "heavendoor.PULL_R": "pull reach", "heavendoor.PULL_FAR": "rim pull",
	"heavendoor.LAND_DAMAGE": "landing blow",
}


## What reaching `level` changes for a power, as the tables give it: "radius 1.5 -> 1.7, damage 40 -> 46" (level 5 ends with the
## twist text); "" at level 1; NO_LEVELS for a power without a table.
static func level_change(key: String, level: int) -> String:
	return level_change_in(get_power(key), level)


## level_change() for a row given directly (built from level_rows_in(), so the two never disagree).
static func level_change_in(entry: Dictionary, level: int) -> String:
	if _table(entry).is_empty():
		return NO_LEVELS
	if level < 2:
		return ""
	var parts := PackedStringArray()
	for r: Dictionary in level_rows_in(entry, level):
		parts.append("%s %s -> %s" % [r.label, r.old, r.new])
	if mini(level, MAX_LEVEL) == MAX_LEVEL and twist_in(entry) != "":
		parts.append(twist_in(entry))
	return ", ".join(parts)


## A power's short player-facing description: its row's "blurb", else its "shape" with the first letter capitalised ("" for an unknown key).
static func blurb(key: String) -> String:
	var p := get_power(key)
	var b := String(p.get("blurb", ""))
	if b != "":
		return b
	var shape := String(p.get("shape", ""))
	return shape.substr(0, 1).to_upper() + shape.substr(1)


## The stats that change on reaching `level`, as [{"label", "old", "new"}] in table order (the twist keys left out); [] at level 1 or
## below and for a power without a table.
static func level_rows(key: String, level: int) -> Array:
	return level_rows_in(get_power(key), level)


## level_rows() for a row given directly.
static func level_rows_in(entry: Dictionary, level: int) -> Array:
	var table := _table(entry)
	var out := []
	if table.is_empty() or level < 2:
		return out
	var lv := mini(level, table.size())
	var before: Dictionary = table[lv - 2]
	var after: Dictionary = table[lv - 1]
	for name: String in after:
		if TWIST_KEYS.has(name):
			continue
		if not before.has(name) or before[name] != after[name]:
			out.append({"label": _stat_label(entry, name), "old": _stat_text(before.get(name, "?")), "new": _stat_text(after[name])})
	var dusk := VeilRules.dusk_row(String(entry.get("key", "")), level)
	if not dusk.is_empty():
		out.append(dusk)
	return out


## The words level_change() prints for a stat of this row (STAT_LABELS, else the stat's own name).
static func _stat_label(entry: Dictionary, name: String) -> String:
	var own := "%s.%s" % [String(entry.get("key", "")), name]
	return String(STAT_LABELS.get(own, STAT_LABELS.get(name, name)))


## A stat's value as level_change() prints it: a Vector2i "5-7", a Veil pair "light / dark", anything else as str().
static func _stat_text(v: Variant) -> String:
	if v is Array and (v as Array).size() == 2:
		return "%s / %s" % [str((v as Array)[0]), str((v as Array)[1])]
	if v is Vector2i:
		return "%d-%d" % [(v as Vector2i).x, (v as Vector2i).y]
	return str(v)


## What is wrong with a row's levels table; empty when valid: MAX_LEVEL tables, every stat named in all of them with one kind of
## value (numbers count as one kind), and the twist ("twist": true plus a non-empty "twist_text") at level 5 only.
static func levels_problems(entry: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var table := _table(entry)
	var label := String(entry.get("key", "?"))
	if table.size() != MAX_LEVEL:
		out.append("%s: needs %d level tables, has %d" % [label, MAX_LEVEL, table.size()])
		return out
	var names := {}
	for i in table.size():
		if not table[i] is Dictionary:
			out.append("%s: level %d is not a Dictionary" % [label, i + 1])
			return out
		for name: String in (table[i] as Dictionary):
			if not TWIST_KEYS.has(name):
				names[name] = true
	for name: String in names:
		var kind := -1
		for i in table.size():
			var row: Dictionary = table[i]
			if not row.has(name):
				out.append("%s: stat %s is missing at level %d" % [label, name, i + 1])
				continue
			var k := typeof(row[name])
			k = TYPE_FLOAT if k == TYPE_INT else k
			if kind >= 0 and k != kind:
				out.append("%s: stat %s changes type at level %d" % [label, name, i + 1])
			kind = k
	for i in table.size():
		var row: Dictionary = table[i]
		if i < MAX_LEVEL - 1:
			if row.has("twist") or row.has("twist_text"):
				out.append("%s: only level %d may carry a twist (level %d does)" % [label, MAX_LEVEL, i + 1])
		else:
			if not (row.has("twist") and row["twist"] == true):
				out.append("%s: level %d needs \"twist\": true" % [label, MAX_LEVEL])
			if String(row.get("twist_text", "")).strip_edges() == "":
				out.append("%s: level %d needs a twist_text" % [label, MAX_LEVEL])
	return out


## Decree rules the rules themselves: what is allowed, what is true, what is law (prohibit, distort, abolish).
## Dominion holds what was Disorder too: to command a mind and to break one are the same Authority.
## The Authorities (v0.08; before, the kinds): what a power commands, and the draft's tabs, in tab order.
const AUTHORITIES := ["ruin", "veil", "dominion", "passage", "decree", "death"]
## Their titles, index for index.
const AUTHORITY_TITLES := ["RUIN", "VEIL", "DOMINION", "PASSAGE", "DECREE", "DEATH"]


## The keys of an Authority's powers, in book order.
static func of_authority(authority: String) -> PackedStringArray:
	var out := PackedStringArray()
	for p: Dictionary in POWERS:
		if String(p.get("authority", "")) == authority:
			out.append(p.key)
	return out


## A power's Authority, or "" for an unknown key.
static func authority_of(key: String) -> String:
	return String(get_power(key).get("authority", ""))


## An Authority's title ("DEATH"), or "" for an unknown one.
static func authority_title(authority: String) -> String:
	var i := AUTHORITIES.find(authority)
	return String(AUTHORITY_TITLES[i]) if i >= 0 else ""


## A power's family (v0.11.1, spec §7.1): what it does, not its Authority (Decision 25). A mission's main step has a route in
## two families, loadout A's and loadout B's (RouteBook); the gate proves both.
const FAMILY := {
	"doom": "veil", "blight": "veil", "unseen": "veil", "slumber": "veil", "cloak": "veil", "dreamless": "veil", "dread": "veil",
	"shadowplay": "veil", "swallow": "veil", "evernight": "veil",
	"deathmark": "death", "pestilence": "death", "raise": "death", "gravecall": "death", "guise": "death", "walker": "death", "gatebelow": "death", "pale": "death", "serpent": "death", "gravetide": "death",
	"smite": "strike", "heaven": "strike", "tornado": "strike", "tsunami": "strike", "gravity": "strike", "laser": "strike",
	"orbital": "strike", "judgement": "strike", "glacial": "strike", "solaris": "strike", "nova": "strike", "tempest": "strike", "scatter": "strike", "shatter": "strike",
	"ember": "fire", "dragon": "fire", "cinder": "fire",
	"whisper": "lead", "oath": "lead", "saint": "lead", "echo": "lead", "congregation": "lead", "priority": "lead", "voice": "lead",
	"wisp": "draw", "delusion": "draw", "clearmind": "draw",
	"discord": "hold", "sanctuary": "hold", "anathema": "hold",
	"madness": "turn", "turncoat": "turn", "hatred": "turn", "verdict": "turn", "schism": "turn",
	"noleave": "decree", "breath": "decree", "belllies": "decree", "magnify": "decree", "redefine": "decree", "bound": "decree", "disorder": "decree", "curfew": "decree", "erase": "decree", "eminent": "decree", "fenced": "decree", "abolition": "decree", "cage": "decree", "sealed": "decree",
	"thorns": "passage", "mirror": "passage", "skylift": "passage", "windfall": "passage",
	"hellspark": "passage", "pilgrim": "passage", "deep": "passage", "houndgate": "passage",
	"allroads": "passage", "yesterday": "passage", "everydoor": "passage", "fargate": "passage",
	"foldward": "passage", "heavendoor": "passage", "deaddoors": "passage",
}


## A power's family (FAMILY), or "" for an unknown key.
static func family(key: String) -> String:
	return String(FAMILY.get(key, ""))


## A quiet power (v0.05): its cast is no danger the town can see.
static func is_quiet(key: String) -> bool:
	return bool(get_power(key).get("quiet", false))


static func keys() -> PackedStringArray:
	var out := PackedStringArray()
	for p: Dictionary in POWERS:
		out.append(p.key)
	return out


## 84x84 painted icon (Prepare cards), or null when it has not been painted yet.
static func icon(key: String) -> Texture2D:
	return _texture(ICON_DIR + key + ".png")


## 42x42 copy for the HUD slots, or null when it has not been painted yet.
static func hud_icon(key: String) -> Texture2D:
	return _texture(ICON_DIR + "hud/" + key + ".png")


## A texture that may not exist yet (a new power before its icon is painted): null rather than a load error.
static func _texture(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


static func clip_path(key: String) -> String:
	return CLIP_DIR + key + ".png"


## The power's preview sheet, or null when it has not been recorded.
static func clip(key: String) -> Texture2D:
	var path := clip_path(key)
	return load(path) if ResourceLoader.exists(path) else null


## Where frame `i` sits in a sheet.
static func clip_frame(i: int) -> Rect2:
	return Rect2(Vector2(float(i % CLIP_COLUMNS) * CLIP_SIZE.x, float(i / CLIP_COLUMNS) * CLIP_SIZE.y), Vector2(CLIP_SIZE))


## A power's key or name standing in `text` as a whole word, any case: the word found, or "". The one copy of the copy sweep
## (Mission Info's book, the tutorial's tip cards).
static func named_in(text: String) -> String:
	for p: Dictionary in POWERS:
		for word in [String(p.get("key", "")), String(p.get("name", ""))]:
			if word == "":
				continue
			var re := RegEx.create_from_string("(?i)\\b" + _escape(word) + "\\b")
			if re.search(text) != null:
				return word
	return ""


## A regex-safe copy of `word` (a power's key or name may hold a metacharacter, as Will-o'-Wisp's hyphen or a dot).
static func _escape(word: String) -> String:
	var out := ""
	for ch in word:
		if "\\^$.|?*+()[]{}-".contains(ch):
			out += "\\"
		out += ch
	return out
