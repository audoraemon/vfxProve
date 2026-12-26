class_name LanternsScenes
extends RefCounted
## The words the people of Broken Lanterns say, and nothing else (Mission Talk). A flame-bearer and two acolytes walk from shrine to shrine and
## keep Halcyon's lights burning; when one breaks, the faithful pray and the Knights come. How a row is written: SceneText. A light that broke
## can still be lit again until it is drained; nobody says how the bearer or a Knight could be drawn away. The moments are
## BrokenLanternsDirector.TALK_MOMENTS and what MissionTalk adds to them.

const ROWS: Array = [
	# --- The round of the flame --------------------------------------------------------------------------------------------------------------
	{"when": &"round", "kind": &"stage", "not": [&"relit", &"passed"], "say": [[&"acolyte", "Does it ever go out?"], [&"bearer", "Not while I carry it."]]},
	{"when": &"round", "kind": &"stage", "say": [[&"acolyte", "My arm is asleep."], [&"bearer", "Halcyon's arm never sleeps."]]},
	{"when": &"round", "kind": &"stage", "set": &"b", "say": [[&"acolyte", "How many more?"], [&"bearer", "The same ones again."], [&"acolyte", "And then?"], [&"bearer", "And then again."]]},
	{"when": &"round", "kind": &"stage", "set": &"b", "not": [&"passed"], "say": [[&"acolyte", "Who carried it before you?"], [&"bearer", "Somebody with shorter eyebrows."]]},
	{"when": &"round", "kind": &"stage", "set": &"street", "needs": [&"day"], "say": [[&"bystander", "Why do you light them by day?"], [&"bearer", "So that he can see us."]]},
	{"when": &"round", "kind": &"stage", "set": &"street", "needs": [&"night"], "say": [[&"bystander", "Can I light my pipe on that?"], [&"bearer", "Do you want to be struck down?"]]},
	{"when": &"round", "kind": &"stage", "set": &"street", "say": [[&"bystander", "My children say good night to it."], [&"bearer", "It says good night to them."]]},

	# --- A light breaks -------------------------------------------------------------------------------------------------------------------------
	{"when": &"broken", "kind": &"react", "say": [[&"bearer", "A light is gone. Which one? Run!"]]},
	{"when": &"broken", "kind": &"react", "not": [&"relit", &"drained_one"], "say": [[&"acolyte", "That has never happened before."], [&"bearer", "Then don't say it. Walk faster."]]},
	{"when": &"broken", "kind": &"react", "set": &"street", "say": [[&"bystander", "The shrine is only stones now.", {"mood": &"fear"}]]},
	{"when": &"hurry", "kind": &"stage", "say": [[&"bearer", "Cover the flame with your hand!"], [&"acolyte", "It burns!"], [&"bearer", "Then it's alive!"]]},
	{"when": &"hurry", "kind": &"stage", "say": [[&"bearer", "Faster. Don't let it die. Faster."]]},
	{"when": &"relit", "kind": &"react", "say": [[&"bearer", "There. Burn. And stay burning."]]},
	{"when": &"relit", "kind": &"react", "say": [[&"acolyte", "It's lit again! Look! It's lit!"]]},
	{"when": &"drained_one", "kind": &"react", "say": [[&"bystander", "It feels colder here."], [&"bystander2", "It was only a lamp."], [&"bystander", "Then why are you shaking?"]]},
	{"when": &"drained_one", "kind": &"react", "say": [[&"praying", "One light less. Don't stop."]]},
	{"when": &"drained_one", "kind": &"react", "say": [[&"acolyte", "That one won't burn any more, will it?"], [&"bearer", "Don't look back. Walk."]]},
	{"when": &"half", "kind": &"react", "not": [&"drained_one", &"broken"], "say": [[&"bystander", "I counted the lights. None is missing."], [&"bystander2", "Count them again."]]},
	{"when": &"half", "kind": &"react", "needs": [&"drained_one"], "say": [[&"bystander", "I counted the lights again.", {"mood": &"worry"}], [&"bystander2", "And?"], [&"bystander", "I don't want to count again.", {"mood": &"worry"}]]},

	# --- Prayers -------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"praying", "kind": &"stage", "say": [[&"praying", "Halcyon, keep the light. Keep the light."]]},
	{"when": &"praying", "kind": &"stage", "say": [[&"praying", "Louder. He must hear us."], [&"praying2", "He hears. I hope he hears."]]},
	{"when": &"praying", "kind": &"stage", "set": &"b", "say": [[&"praying", "My knees hurt."], [&"praying2", "Offer it up."], [&"praying", "I offer him my knees."]]},
	{"when": &"praying", "kind": &"stage", "set": &"b", "say": [[&"bystander", "Does it help?"], [&"praying", "It's still burning, isn't it?"]]},
	{"when": &"last_light", "kind": &"react", "say": [[&"kneeler", "This is the last one. Stay close."]]},
	{"when": &"last_light", "kind": &"stage", "set": &"round", "say": [[&"kneeler", "And if it goes out?"], [&"kneeler2", "Then we sit in the dark together."]]},
	{"when": &"last_light", "kind": &"stage", "set": &"round", "say": [[&"kneeler", "One light. We only need one."]]},

	# --- The Knights ----------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"knights", "kind": &"react", "say": [[&"knight", "Temple Knights! Away from the shrines!"]]},
	{"when": &"knights", "kind": &"react", "say": [[&"bystander", "Knights. For a lamp."], [&"bystander2", "Don't say lamp when they hear you."]]},
	{"when": &"guarding", "kind": &"stage", "say": [[&"bystander", "I only want to pray."], [&"knight", "Pray from over there."]]},
	{"when": &"guarding", "kind": &"stage", "say": [[&"bystander", "You trained ten years for this?"], [&"knight", "It's a holy lamp."]]},
	{"when": &"guarding", "kind": &"stage", "set": &"b", "say": [[&"knight", "Nothing gets past me."], [&"bystander", "What about from above?"], [&"knight", "Don't."]]},

	# --- The bearer falls --------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"passed", "kind": &"react", "say": [[&"bearer", "I have it! I have the flame!", {"mood": &"fear"}]]},
	{"when": &"passed", "kind": &"react", "say": [[&"bearer", "It's heavier than it looked.", {"mood": &"worry"}]]},
	{"when": &"no_bearer", "kind": &"stage", "say": [[&"bystander", "Who lights them now?"], [&"bystander2", "Nobody, I think."]]},
	{"when": &"no_bearer", "kind": &"stage", "set": &"prayers", "say": [[&"praying", "Nobody carries the flame now."], [&"praying2", "Then pray louder."]]},
	{"when": &"no_bearer", "kind": &"stage", "set": &"prayers", "say": [[&"praying", "Who lights it if it breaks?"], [&"praying2", "Don't say breaks."]]},
	{"when": &"no_bearer", "kind": &"stage", "set": &"alone", "say": [[&"praying", "There is still a light. Look at it."]]},
	{"when": &"danger", "kind": &"react", "say": [[&"knight", "Shield the light! Not me, the light!", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"praying", "Don't look up. Just pray.", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"bearer", "The flame didn't even move. I did.", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "needs": [&"drained_one"], "say": [[&"bearer", "So that's who blows them out.", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"bystander", "Two gods and one candle.", {"mood": &"worry"}], [&"bystander2", "I'm on the candle's side.", {"mood": &"worry"}]]},

	# --- After the win ------------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "say": [[&"bystander", "All the shrines are cold."], [&"bystander2", "I don't feel any different."], [&"bystander", "That's what frightens me."]]},
	{"when": &"won", "kind": &"stage", "set": &"bearer", "say": [[&"bearer", "I have a flame and nowhere to put it."]]},
	{"when": &"won", "kind": &"stage", "set": &"bearer", "say": [[&"acolyte", "Can we put it down now?"], [&"bearer", "Where?"]]},

	# --- The last line of a lost night ------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"end_gaze", "kind": &"last", "say": [[&"praying", "He heard us! Halcyon heard us!"]]},
	{"when": &"end_gaze", "kind": &"last", "say": [[&"witness", "Something is looking down at us."]], "anywhere": true},
	{"when": &"end_relit", "kind": &"last", "say": [[&"bearer", "And there is still a light."]]},
	{"when": &"end_relit", "kind": &"last", "say": [[&"witness", "The light still burns. It is enough."]], "anywhere": true},

	# --- Between the moments ------------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"round", "kind": &"quiet", "say": [[&"bearer", "Shrine, flame, prayer. Shrine, flame."]]},
	{"when": &"round", "kind": &"quiet", "say": [[&"bearer", "Mind the wind."]]},
	{"when": &"round", "kind": &"quiet", "say": [[&"acolyte", "I want to carry it once. Just once."]]},
	{"when": &"round", "kind": &"quiet", "say": [[&"acolyte", "Don't sneeze. Don't sneeze."]]},
	{"when": &"praying", "kind": &"quiet", "say": [[&"praying", "Keep the light. Keep the light."]]},
	{"when": &"praying", "kind": &"quiet", "say": [[&"praying", "I forgot the third verse."]]},
	{"when": &"guarding", "kind": &"quiet", "say": [[&"knight", "Stand. Shine. Don't scratch."]]},
	{"when": &"guarding", "kind": &"quiet", "say": [[&"knight", "It's warm here, at least."]]},
]
