class_name WarningScenes
extends RefCounted
## The words the people of The Warning say, and nothing else (Mission Talk). A star falls over the town; the watchmen who saw it stand at their
## posts with their fear, then run to tell the bellkeeper. How a row is written: SceneText. A warning can be stopped with nobody dead, so nobody
## says who died, and nobody says what would stop a runner. The moments are StarfallDirector.TALK_MOMENTS and what MissionTalk adds to them.

const ROWS: Array = [
	# --- The star, and the men at their posts -------------------------------------------------------------------------------------------
	{"when": &"star", "kind": &"react", "say": [[&"watchman", "What... what was that?"]]},
	{"when": &"star", "kind": &"react", "say": [[&"watchman", "It fell. It fell right at us."]]},
	{"when": &"post", "kind": &"stage", "say": [[&"watchman", "Did you see that?"], [&"bystander", "See what?"], [&"watchman", "The star. It looked at me."]]},
	{"when": &"post", "kind": &"stage", "say": [[&"bystander", "You're white as milk."], [&"watchman", "Stars don't fall like that."], [&"bystander", "How do they fall?"],
		[&"watchman", "Away from me."]]},
	{"when": &"post", "kind": &"stage", "set": &"legs", "not": [&"tolled"], "say": [[&"watchman", "I must go and tell them."], [&"bystander", "Then go."],
		[&"watchman", "My legs are still thinking."]]},
	{"when": &"post", "kind": &"stage", "set": &"legs", "not": [&"tolled"], "say": [[&"watchman", "If I'm wrong, they'll laugh."], [&"bystander", "And if you're right?"],
		[&"watchman", "Then nobody laughs."]]},
	{"when": &"post", "kind": &"stage", "set": &"alone", "say": [[&"watchman", "Breathe. Then run. Breathe. Then run."]]},
	{"when": &"post", "kind": &"stage", "set": &"alone", "say": [[&"watchman", "Twenty years at this gate. Never that."]]},
	{"when": &"post", "kind": &"stage", "set": &"alone", "say": [[&"watchman", "Mother said count to a hundred. Forty."]]},
	{"when": &"post", "kind": &"stage", "set": &"escort", "needs": [&"escorted"], "say": [[&"escort", "Did you drink before you came here?"],
		[&"watchman", "Not enough."]]},
	{"when": &"post", "kind": &"stage", "set": &"escort", "needs": [&"escorted"], "say": [[&"escort", "Are you sure it was a star?"], [&"watchman", "I'm sure it was not a bird."]]},

	{"when": &"keeper", "kind": &"stage", "say": [[&"bystander", "Is it heavy, that bell?"], [&"keeper", "Only when it rings for a reason."]]},
	{"when": &"keeper", "kind": &"stage", "say": [[&"keeper", "I love this bell. I hate the stairs."]]},
	{"when": &"keeper", "kind": &"stage", "set": &"supper", "say": [[&"keeper", "They all eat when I ring."], [&"bystander", "You forgot to ring last week."],
		[&"keeper", "Then they all got thinner."]]},
	{"when": &"keeper", "kind": &"stage", "set": &"supper", "say": [[&"bystander", "Did something fall?"], [&"keeper", "Nobody tells me anything."]]},

	# --- Running ---------------------------------------------------------------------------------------------------------------------------
	{"when": &"run", "kind": &"react", "say": [[&"runner", "The bell! Let me through!"]]},
	{"when": &"run", "kind": &"react", "say": [[&"runner", "I saw it! I saw it fall!"]]},
	{"when": &"run", "kind": &"react", "say": [[&"runner", "Out of the way! Out of the way!"]]},
	{"when": &"run", "kind": &"stage", "set": &"street", "say": [[&"bystander", "Where is he running?"], [&"bystander2", "Away from something."]]},
	{"when": &"run", "kind": &"stage", "set": &"street", "say": [[&"bystander", "I've never seen a watchman run."], [&"bystander2", "I've never seen one awake."]]},
	{"when": &"run", "kind": &"stage", "set": &"breath", "say": [[&"runner", "Don't look up. Don't look up."]]},
	{"when": &"run", "kind": &"stage", "set": &"breath", "say": [[&"runner", "Too much bread. Too many years."]]},
	{"when": &"relay", "kind": &"react", "say": [[&"runner", "Oh no. Oh no. I'll go. I'll go!", {"mood": &"fear"}]]},
	{"when": &"relay", "kind": &"react", "say": [[&"runner", "Somebody has to ring it!", {"mood": &"fear"}]]},
	{"when": &"relay", "kind": &"react", "say": [[&"runner", "Why me? Why was I looking?", {"mood": &"fear"}]]},
	{"when": &"told", "kind": &"react", "say": [[&"keeper", "A star? Say it slowly."], [&"teller", "Ring! Ring! Ring!"]]},
	{"when": &"told", "kind": &"react", "say": [[&"keeper", "I'm going, I'm going. My knees!"]]},
	{"when": &"told", "kind": &"react", "say": [[&"keeper", "All those stairs, for a star."]]},

	# --- The bell, and the one who runs to the Temple ------------------------------------------------------------------------------------------
	{"when": &"tolled", "kind": &"react", "say": [[&"bystander", "That's the bell. Why is it the bell?", {"mood": &"fear"}]]},
	{"when": &"tolled", "kind": &"react", "say": [[&"bystander", "Is there a fire?", {"mood": &"worry"}], [&"bystander2", "I see no fire.", {"mood": &"fear"}]]},
	{"when": &"herald", "kind": &"react", "say": [[&"herald", "To the Temple. They must hear it from me."]]},
	{"when": &"herald", "kind": &"react", "say": [[&"herald", "Let me pass. The Temple. Let me pass."]]},
	{"when": &"herald", "kind": &"stage", "say": [[&"bystander", "What did you see?"], [&"herald", "Ask the priests tomorrow."]]},
	{"when": &"herald", "kind": &"stage", "say": [[&"herald", "Halcyon, make me loud."]]},
	{"when": &"herald", "kind": &"stage", "set": &"breath", "say": [[&"herald", "Not far. Not far. Why is it so far?"]]},

	# --- What the player does -------------------------------------------------------------------------------------------------------------------
	{"when": &"dreamt", "kind": &"stage", "say": [[&"dreamer", "What was I going to say?"], [&"bystander", "Something about a star."], [&"dreamer", "What star?"]]},
	{"when": &"dreamt", "kind": &"stage", "say": [[&"dreamer", "I think I fell asleep standing up."], [&"bystander", "With your eyes open?"]]},
	{"when": &"one_stopped", "kind": &"stage", "not": [&"tolled"], "say": [[&"watchman", "Why has nobody rung yet?", {"mood": &"worry"}]]},
	{"when": &"one_stopped", "kind": &"stage", "not": [&"tolled", &"run"], "say": [[&"watchman", "The others must have seen it too.", {"mood": &"worry"}],
		[&"bystander", "Then where are they?", {"mood": &"worry"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"watchman", "What was that? Is it back?!", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"keeper", "Is that one for the bell?!", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"watchman", "It was never a star.", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"keeper", "What do I ring for a god?", {"mood": &"fear"}], [&"bystander", "Loud. Ring it loud.", {"mood": &"fear"}]]},

	# --- After the win ------------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "not": [&"told", &"was_told", &"tolled"], "say": [[&"keeper", "Nobody came. The rope is dry."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"bystander", "Did you see a star fall?"], [&"bystander2", "No. Did you?"], [&"bystander", "No."]]},
	{"when": &"won", "kind": &"stage", "set": &"after", "say": [[&"bystander", "Somebody saw something."], [&"bystander2", "Who?"], [&"bystander", "Nobody will say."]]},

	# --- The last line of a lost night ---------------------------------------------------------------------------------------------------------------
	{"when": &"end_lantern", "kind": &"last", "say": [[&"herald", "Open the doors! You must hear this!"]]},
	{"when": &"end_lantern", "kind": &"last", "say": [[&"witness", "The Temple knows now. We all will."]], "anywhere": true},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"keeper", "And here we all are. Still here."]]},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"witness", "Somebody still has a story to tell."]], "anywhere": true},

	# --- Between the moments ----------------------------------------------------------------------------------------------------------------------------
	{"when": &"post", "kind": &"quiet", "say": [[&"watchman", "It had a tail. Did it have a tail?"]]},
	{"when": &"post", "kind": &"quiet", "say": [[&"watchman", "I blinked. Why did I blink?"]]},
	{"when": &"post", "kind": &"quiet", "say": [[&"watchman", "My hands won't stop."]]},
	{"when": &"post", "kind": &"quiet", "say": [[&"watchman", "Why did I look up? Why did I?"]]},
	{"when": &"keeper", "kind": &"quiet", "say": [[&"keeper", "Up, ring, down. That's my whole life."]]},
	{"when": &"keeper", "kind": &"quiet", "say": [[&"keeper", "What? Speak up. I'm a bellkeeper."]]},
	{"when": &"post", "kind": &"quiet", "needs": [&"escorted"], "say": [[&"escort", "Walk with him, they said. He shakes."]]},
	{"when": &"herald", "kind": &"quiet", "say": [[&"herald", "One foot. Then the other foot."]]},
]
