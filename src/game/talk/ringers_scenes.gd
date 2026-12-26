class_name RingersScenes
extends RefCounted
## The words the people of The Bell-Ringers say, and nothing else (Mission Talk). Three watch posts each send a man to ring the bell himself, with
## two mates at his heels; the ones still waiting are voices behind the door of their tower. How a row is written: SceneText. The posts may go out
## in any order and a mate who is not there may be alive, so nobody says either. The moments are BellRingersDirector.TALK_MOMENTS and what
## MissionTalk adds to them.

const ROWS: Array = [
	# --- Waiting in the tower --------------------------------------------------------------------------------------------------------------
	{"when": &"waiting", "kind": &"stage", "say": [[&"post", "Who goes first out of the door?"], [&"post", "You. You're the ringer."], [&"post", "I was afraid of that."]]},
	{"when": &"waiting", "kind": &"stage", "say": [[&"post", "Is it time?"], [&"post", "No."], [&"post", "Is it time now?"]]},
	{"when": &"waiting", "kind": &"stage", "set": &"b", "say": [[&"post", "Did you bring gloves for the rope?"], [&"post", "I brought soup."]]},
	{"when": &"waiting", "kind": &"stage", "set": &"b", "say": [[&"post", "Stay close to me when we run."], [&"post", "You run like my grandmother."]]},
	{"when": &"waiting", "kind": &"stage", "set": &"c", "say": [[&"post", "I saw something from the window."], [&"post", "Then don't look out of the window."]]},
	{"when": &"waiting", "kind": &"stage", "set": &"c", "say": [[&"post", "Say the prayer again."], [&"post", "I only know the first line."]]},
	{"when": &"waiting", "kind": &"stage", "set": &"street", "not": [&"set_out", &"run", &"alone", &"relay", &"queue", &"climb"],
		"say": [[&"bystander", "They're whispering in that tower."], [&"bystander2", "Watchmen always whisper."],
		[&"bystander", "Not about boots."]]},

	# --- At the door, and running --------------------------------------------------------------------------------------------------------------
	{"when": &"set_out", "kind": &"react", "say": [[&"ringer", "To the bell! Stay on my heels!"], [&"mate", "Go! Go!"]]},
	{"when": &"set_out", "kind": &"react", "say": [[&"mate", "Lanterns up! Go!"]]},
	{"when": &"set_out", "kind": &"react", "say": [[&"ringer", "If I fall, you ring it."], [&"mate", "Don't fall."]]},
	{"when": &"run", "kind": &"stage", "say": [[&"mate", "Slower!"], [&"ringer", "Faster!"]]},
	{"when": &"run", "kind": &"stage", "say": [[&"mate", "I left the soup on the fire."], [&"ringer", "Run!"]]},
	{"when": &"run", "kind": &"stage", "set": &"street", "say": [[&"bystander", "What's the hurry?"], [&"mate", "The bell!"]]},
	{"when": &"run", "kind": &"stage", "set": &"street", "say": [[&"bystander", "Look at them run."], [&"bystander2", "I don't like it when they run."]]},
	{"when": &"alone", "kind": &"react", "say": [[&"ringer", "Where are the others? Where are you?!", {"mood": &"fear"}]]},
	{"when": &"alone", "kind": &"react", "say": [[&"ringer", "They were right behind me.", {"mood": &"fear"}]]},
	{"when": &"relay", "kind": &"react", "say": [[&"ringer", "Then I'll ring it! Move!", {"mood": &"fear"}]]},
	{"when": &"relay", "kind": &"react", "say": [[&"ringer", "He's down. The bell. The bell!", {"mood": &"fear"}]]},

	# --- At the bell -------------------------------------------------------------------------------------------------------------------------------
	{"when": &"queue", "kind": &"react", "say": [[&"ringer", "Hurry up, up there! I'm next!"]]},
	{"when": &"queue", "kind": &"react", "say": [[&"ringer", "One rope for all of us. Who planned this?"]]},
	{"when": &"climb", "kind": &"react", "say": [[&"mate", "Climb! Don't look down!"]]},
	{"when": &"climb", "kind": &"react", "say": [[&"mate", "Is he up yet?"], [&"mate2", "He's as slow as a priest."]]},
	{"when": &"climb", "kind": &"react", "say": [[&"bystander", "Who is that on the tower?"], [&"bystander2", "Somebody in a hurry."]]},
	{"when": &"after_climb", "kind": &"react", "not": [&"tolled"], "say": [[&"bystander", "The bell never rang."], [&"bystander2", "Good. Or is it bad?"]]},
	{"when": &"called", "kind": &"react", "say": [[&"keeper", "Now they want me? Now?"]]},
	{"when": &"called", "kind": &"react", "say": [[&"keeper", "It's my bell. I'll ring it properly."]]},
	{"when": &"keeper", "kind": &"stage", "say": [[&"keeper", "They want my rope. My poor old rope."]]},
	{"when": &"keeper", "kind": &"stage", "say": [[&"bystander", "Isn't ringing your job?"], [&"keeper", "They say it's too important for me."]]},

	# --- The toll, and the man who runs on ------------------------------------------------------------------------------------------------------------
	{"when": &"tolled", "kind": &"react", "say": [[&"bystander", "The bell! What does it mean?", {"mood": &"fear"}], [&"bystander2", "It means go inside.", {"mood": &"fear"}]]},
	{"when": &"tolled", "kind": &"react", "say": [[&"mate", "He did it! He rang it!"]]},
	{"when": &"herald", "kind": &"react", "needs": [&"tolled"], "say": [[&"herald", "I rang it. Now the Temple must open."]]},
	{"when": &"herald", "kind": &"react", "needs": [&"tolled"], "say": [[&"herald", "My ears! Which way is the Temple?"]]},
	{"when": &"herald", "kind": &"stage", "needs": [&"tolled"], "say": [[&"bystander", "Was that you up there?"], [&"herald", "What? I can't hear you."]]},
	{"when": &"herald", "kind": &"stage", "say": [[&"herald", "Halcyon will know what to do. He must."]]},
	{"when": &"herald", "kind": &"stage", "set": &"head", "needs": [&"tolled"], "say": [[&"herald", "The bell is still ringing in my head."]]},
	{"when": &"herald", "kind": &"stage", "set": &"head", "needs": [&"tolled"], "say": [[&"herald", "Everyone heard it. I hope he did too."]]},

	# --- One post after another has failed ----------------------------------------------------------------------------------------------------------------
	{"when": &"one_stopped", "kind": &"stage", "not": [&"tolled"], "say": [[&"post", "Listen."], [&"post", "I hear nothing."], [&"post", "That's what I mean."]]},
	{"when": &"one_stopped", "kind": &"stage", "not": [&"tolled"], "say": [[&"post", "Somebody should have rung by now."], [&"post", "Then it's up to us."]]},
	{"when": &"two_stopped", "kind": &"stage", "not": [&"tolled"], "say": [[&"post", "Are we the last ones?"], [&"post", "Tie your boots."]]},
	{"when": &"two_stopped", "kind": &"stage", "not": [&"tolled"], "say": [[&"post", "Still no bell. Is anyone left?"], [&"post", "Us."]]},
	{"when": &"danger", "kind": &"react", "say": [[&"post", "What was that? Open the door!", {"mood": &"fear"}], [&"post", "You open it!", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "needs": [&"run"], "say": [[&"mate", "Keep running! Keep running!", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"post", "A god. They want us to ring at a god.", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"bystander", "Can it hear the bell too?", {"mood": &"fear"}]]},

	# --- After the win ----------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "not": [&"tolled"], "say": [[&"bystander", "Was somebody going to ring?"], [&"bystander2", "I heard boots. Then I didn't."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"offduty", "I only carried the lantern."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"keeper", "Nobody is on my rope. Good."]]},

	# --- The last line of a lost night ----------------------------------------------------------------------------------------------------------------------------
	{"when": &"end_lantern", "kind": &"last", "needs": [&"tolled"], "say": [[&"herald", "Did you hear it? Then hear me!"]]},
	{"when": &"end_lantern", "kind": &"last", "say": [[&"witness", "First the bell. Now the Temple."]], "anywhere": true},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"keeper", "My rope. Now I may ring again."]]},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"witness", "They'll try that bell again.", {"mood": &"worry"}]], "anywhere": true},

	# --- Between the moments ----------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"waiting", "kind": &"quiet", "say": [[&"post", "Is that soup still warm?"]]},
	{"when": &"waiting", "kind": &"quiet", "say": [[&"post", "I can feel my knees."]]},
	{"when": &"waiting", "kind": &"quiet", "say": [[&"post", "Shh. Not so loud."]]},
	{"when": &"run", "kind": &"quiet", "say": [[&"ringer", "The rope. Just the rope."]]},
	{"when": &"run", "kind": &"quiet", "say": [[&"mate", "Behind him. Stay behind him."]]},
	{"when": &"keeper", "kind": &"quiet", "say": [[&"keeper", "They never oil it."]]},
	{"when": &"keeper", "kind": &"quiet", "say": [[&"keeper", "Thirty years. And they send boys."]]},
]
