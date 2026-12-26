class_name WitnessScenes
extends RefCounted
## The words the people of Silence the Witness say, and nothing else (Mission Talk). Four households saw something; one man after another walks to
## the Temple to tell it, with a mate before and a mate behind. How a row is written: SceneText. Nobody ever says what was seen, and nobody says
## who can carry the word on. A silenced man may only have left the town. The moments are SilenceWitnessDirector.TALK_MOMENTS and what MissionTalk
## adds to them.

const ROWS: Array = [
	# --- Behind the door -----------------------------------------------------------------------------------------------------------------------
	{"when": &"waiting", "kind": &"stage", "say": [[&"home", "Say it again. What did you see?"], [&"home", "I told you. I can't say it."], [&"home", "Then what will you tell them?"]]},
	{"when": &"waiting", "kind": &"stage", "say": [[&"home", "Stay home. Please."], [&"home", "I can't sleep until I've said it."]]},
	{"when": &"waiting", "kind": &"stage", "set": &"b", "not": [&"known"], "say": [[&"home", "Will they believe us?"], [&"home", "They're priests. They have to."]]},
	{"when": &"waiting", "kind": &"stage", "set": &"b", "say": [[&"home", "You had your eyes shut."], [&"home", "I still saw it."]]},
	{"when": &"waiting", "kind": &"stage", "set": &"c", "say": [[&"home", "Put on your good shirt."], [&"home", "For the Temple?"], [&"home", "For your mother. They'll all look."]]},
	{"when": &"waiting", "kind": &"stage", "set": &"c", "say": [[&"home", "If I tell it wrong, stop me."], [&"home", "You always tell it wrong."]]},
	{"when": &"waiting", "kind": &"stage", "set": &"street", "say": [[&"bystander", "They haven't opened the door in days."], [&"bystander2", "What happened to them?"],
		[&"bystander", "Something they saw."]]},

	# --- On the way -------------------------------------------------------------------------------------------------------------------------------
	{"when": &"set_out", "kind": &"react", "say": [[&"teller", "Straight to the Temple. Don't stop."], [&"mate", "I wasn't going to."]]},
	{"when": &"set_out", "kind": &"react", "say": [[&"mate", "Keep talking. It helps."], [&"teller", "What about?"], [&"mate", "Anything."]]},
	{"when": &"walk", "kind": &"stage", "say": [[&"teller", "It was bigger than the roof."], [&"mate", "Last time it was bigger than the hill."]]},
	{"when": &"walk", "kind": &"stage", "say": [[&"teller", "What if they ask me to draw it?"], [&"mate", "You can't draw a cow."]]},
	{"when": &"walk", "kind": &"stage", "set": &"b", "say": [[&"mate", "Don't walk so fast."], [&"teller", "Don't look behind you."], [&"mate", "Why? Why not?"]]},
	{"when": &"walk", "kind": &"stage", "set": &"b", "say": [[&"mate", "Why does it have to be us?"], [&"teller", "Because we looked."]]},
	{"when": &"walk", "kind": &"stage", "set": &"street", "say": [[&"bystander", "Where are you off to?"], [&"teller", "To church."], [&"bystander", "You?"]]},
	{"when": &"walk", "kind": &"stage", "set": &"street", "say": [[&"bystander", "They look like they saw a ghost."], [&"mate", "I wish it was a ghost."]]},
	{"when": &"near", "kind": &"react", "say": [[&"teller", "I see the doors. I see the doors!"]]},
	{"when": &"near", "kind": &"react", "say": [[&"mate", "Nearly there. Know your words?"], [&"teller", "I've forgotten all of them."]]},
	{"when": &"relay", "kind": &"react", "say": [[&"runner", "I'll tell them! I'll tell them all!", {"mood": &"fear"}]]},
	{"when": &"relay", "kind": &"react", "say": [[&"runner", "It knows. It knows we saw!", {"mood": &"fear"}]]},
	{"when": &"relay", "kind": &"react", "say": [[&"runner", "For him! I'll say it for him!", {"mood": &"fear"}]]},

	# --- One after another falls silent ------------------------------------------------------------------------------------------------------------
	{"when": &"one_stopped", "kind": &"stage", "say": [[&"home", "The neighbours went before us."], [&"home", "And?"], [&"home", "Nobody has come back to say."]]},
	{"when": &"one_stopped", "kind": &"stage", "say": [[&"home", "We could just forget it."], [&"home", "I've tried."]]},
	{"when": &"three_stopped", "kind": &"stage", "not": [&"known", &"tolled"], "say": [[&"home", "Are we the only ones who still know?"], [&"home", "Lower your voice."]]},
	{"when": &"three_stopped", "kind": &"stage", "say": [[&"teller", "It's only us now, isn't it?"], [&"mate", "Walk. Don't count."]]},
	{"when": &"danger", "kind": &"react", "say": [[&"home", "It's back! Get away from the window!", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"teller", "That's the sound! That's what I heard!", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"home", "Now they all believe us.", {"mood": &"fear"}], [&"home", "I liked it better before.", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"bystander", "So they were not mad.", {"mood": &"worry"}], [&"bystander2", "I told everyone they were.", {"mood": &"worry"}]]},
	{"when": &"tolled", "kind": &"react", "say": [[&"home", "Did somebody else tell them?", {"mood": &"worry"}]]},

	# --- After the win ----------------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "say": [[&"offduty", "I saw nothing. I was never there."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"bystander", "Weren't they going to the Temple?"], [&"bystander2", "I don't ask any more."]]},
	{"when": &"won", "kind": &"stage", "set": &"after", "say": [[&"bystander", "What did they see, anyway?"], [&"bystander2", "Do you want to know?"], [&"bystander", "No."]]},

	# --- The last line of a lost night ----------------------------------------------------------------------------------------------------------------------
	{"when": &"end_word", "kind": &"last", "say": [[&"teller", "Priests! I have to tell you something!"]]},
	{"when": &"end_word", "kind": &"last", "say": [[&"witness", "He's at the door. He's telling them."]]},
	{"when": &"end_word", "kind": &"last", "say": [[&"witness", "Now the Temple knows it too."]], "anywhere": true},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"home", "We're too tired now. We'll go tomorrow."]]},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"witness", "Somebody saw it. They'll talk soon.", {"mood": &"worry"}]], "anywhere": true},

	# --- Between the moments ----------------------------------------------------------------------------------------------------------------------------------
	{"when": &"waiting", "kind": &"quiet", "say": [[&"home", "Don't open the shutters."]]},
	{"when": &"waiting", "kind": &"quiet", "say": [[&"home", "I still see it when I blink."]]},
	{"when": &"waiting", "kind": &"quiet", "say": [[&"home", "Tell it from the beginning."]]},
	{"when": &"walk", "kind": &"quiet", "say": [[&"teller", "It was there. It was really there."]]},
	{"when": &"walk", "kind": &"quiet", "say": [[&"mate", "The big door. Just the big door."]]},
	{"when": &"walk", "kind": &"quiet", "say": [[&"mate", "I should have looked at my feet."]]},
]
