class_name InformerScenes
extends RefCounted
## The words the people of The Informer say, and nothing else (Mission Talk). Somebody in town sells names to the Temple, and four craftsmen
## know where; they stand at their doors with their friends and behave as if they knew nothing. How a row is written: SceneText. SECRET until he is
## found: who he is, where he hides, and the trade of a contact nobody has named; a contact who is gone need not be dead; nobody says what makes
## a contact talk. The moments are InformerDirector.TALK_MOMENTS and what MissionTalk adds to them.

const ROWS: Array = [
	# --- At their doors, no word yet ----------------------------------------------------------------------------------------------------------
	{"when": &"idle", "kind": &"stage", "set": &"a", "say": [[&"pal", "You're quiet."], [&"idle", "I'm always quiet."], [&"pal", "No. You're not."]]},
	{"when": &"idle", "kind": &"stage", "set": &"a", "say": [[&"pal", "Are you waiting for someone?"], [&"idle", "Me? No. Why? Who says so?"]]},
	{"when": &"idle", "kind": &"stage", "set": &"b", "say": [[&"idle", "Nice door, isn't it?"], [&"pal", "It's your door."], [&"idle", "I like to stand at it."]]},
	{"when": &"idle", "kind": &"stage", "set": &"b", "say": [[&"pal", "How's business?"], [&"idle", "What business?"], [&"pal", "Your business."], [&"idle", "Ah. That one."]]},
	{"when": &"idle", "kind": &"stage", "set": &"c", "say": [[&"pal", "They say names cost money now."], [&"pal2", "What does mine cost?"], [&"pal", "I'd give it away."]]},
	{"when": &"idle", "kind": &"stage", "set": &"c", "say": [[&"pal", "Why do you watch the road?"], [&"idle", "It's a good road."]]},
	{"when": &"idle", "kind": &"stage", "set": &"d", "say": [[&"pal", "Can you keep a secret?"], [&"pal2", "Yes."], [&"pal", "So can I. That's why I'm not telling you."]]},

	# --- The word has come ------------------------------------------------------------------------------------------------------------------------
	{"when": &"word", "kind": &"react", "say": [[&"contact", "A letter? No. An old bill."]]},
	{"when": &"word", "kind": &"react", "say": [[&"contact", "Who said that? There's nobody."]]},
	{"when": &"word", "kind": &"react", "say": [[&"friend", "What did it say?"], [&"contact", "What did what say?"]]},
	{"when": &"word", "kind": &"stage", "set": &"b", "say": [[&"friend", "You've gone pale."], [&"contact", "It's the light."]]},
	{"when": &"word", "kind": &"stage", "set": &"b", "say": [[&"friend", "Is somebody in trouble?"], [&"contact", "Not me. Not yet."]]},
	{"when": &"word", "kind": &"stage", "set": &"c", "say": [[&"contact", "Shouldn't you go home?"], [&"friend", "I like it here."], [&"contact", "Of course you do."]]},
	{"when": &"word", "kind": &"stage", "set": &"c", "say": [[&"friend", "You can tell me anything."], [&"contact", "That's what worries me."]]},
	{"when": &"word", "kind": &"stage", "set": &"d", "say": [[&"friend", "You keep looking at your door."], [&"contact", "Somebody might knock."]]},
	{"when": &"word", "kind": &"stage", "set": &"d", "say": [[&"contact", "What were we saying?"], [&"friend", "Nothing. You stopped."], [&"contact", "Good. Let's keep it so."]]},
	{"when": &"word", "kind": &"stage", "set": &"e", "say": [[&"contact", "How do people keep a secret?"], [&"friend", "They tell it to me."]]},
	{"when": &"word", "kind": &"stage", "set": &"e", "say": [[&"friend", "You should sit down."], [&"contact", "I worry better standing."]]},
	{"when": &"word", "kind": &"stage", "set": &"f", "say": [[&"friend", "Did somebody call you?"], [&"contact", "No. Did you hear a name?"]]},
	{"when": &"word", "kind": &"stage", "set": &"f", "say": [[&"contact", "Do I talk in my sleep?"], [&"friend", "How would I know?"]]},
	{"when": &"word", "kind": &"stage", "set": &"g", "say": [[&"friend", "Is it getting colder?"], [&"contact", "Only here, I think."]]},
	{"when": &"word", "kind": &"stage", "set": &"g", "say": [[&"contact", "Did anybody follow you?"], [&"friend", "Why would they follow me?"]]},

	# --- One talks ------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"turned", "kind": &"react", "say": [[&"done", "I said something. What did I say?"]]},
	{"when": &"turned", "kind": &"react", "say": [[&"done", "Why is my mouth so dry?"]]},
	{"when": &"turned", "kind": &"react", "say": [[&"donefriend", "What's wrong with you?"], [&"done", "My head. It's so quiet in there."]]},
	{"when": &"turned_two", "kind": &"react", "say": [[&"done", "I didn't tell anyone. Did I?", {"mood": &"worry"}]]},
	{"when": &"turned_two", "kind": &"react", "say": [[&"donefriend", "Is something wrong?"], [&"done", "I can't remember.", {"mood": &"worry"}]]},
	{"when": &"turned_two", "kind": &"stage", "set": &"street", "say": [[&"bystander", "People mutter to themselves now."], [&"bystander2", "Who else would listen?"]]},

	# --- He is found ---------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"found", "kind": &"react", "say": [[&"informer", "I have the names! Let me through!"]]},
	{"when": &"found", "kind": &"react", "say": [[&"informer", "The Temple! Where's the Temple?!"]]},
	{"when": &"found", "kind": &"stage", "say": [[&"informer", "Every one of them. I wrote them all down."]]},
	{"when": &"found", "kind": &"stage", "say": [[&"informer", "They'll pay me twice for this."]]},
	{"when": &"found", "kind": &"stage", "set": &"street", "say": [[&"bystander", "Who's that?"], [&"bystander2", "Nobody. I see nobody."]]},
	{"when": &"after_hiding", "kind": &"react", "say": [[&"informer", "Is it gone? It's gone. Go. Go!", {"mood": &"fear"}]]},

	# --- The town around it --------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"danger", "kind": &"react", "say": [[&"pal", "Inside! Let's go inside!", {"mood": &"fear"}], [&"idle", "I can't. I'm... looking at the road.", {"mood": &"worry"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"friend", "Did you hear that?!", {"mood": &"fear"}], [&"contact", "I hear nothing. I never do.", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"pal", "Do we know anyone who prays to it?"], [&"idle", "No! Nobody! Why?", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"bystander", "Now a name is worth double.", {"mood": &"worry"}]]},
	{"when": &"tolled", "kind": &"react", "say": [[&"pal", "What does the bell want?", {"mood": &"worry"}], [&"idle", "Not me. I hope not me.", {"mood": &"worry"}]]},

	# --- After the win ----------------------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "say": [[&"bystander", "There was a list, they say."], [&"bystander2", "A list of what?"], [&"bystander", "Of us."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"bystander", "I hid my candles for nothing."], [&"bystander2", "What candles?"], [&"bystander", "What? Nothing."]]},

	# --- The last line of a lost night ---------------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"end_names", "kind": &"last", "needs": [&"found"], "say": [[&"informer", "Here. Names. All of them."]]},
	{"when": &"end_names", "kind": &"last", "say": [[&"witness", "They're reading out names in there.", {"mood": &"fear"}]]},
	{"when": &"end_names", "kind": &"last", "say": [[&"witness", "Somebody gave them names.", {"mood": &"fear"}]], "anywhere": true},
	{"when": &"end_cold", "kind": &"last", "say": [[&"friend", "We were only talking. Only talking.", {"mood": &"sorrow"}]]},
	{"when": &"end_cold", "kind": &"last", "say": [[&"witness", "That one knew something, I think.", {"mood": &"worry"}]]},
	{"when": &"end_cold", "kind": &"last", "say": [[&"witness", "Now nobody will say a word."]], "anywhere": true},

	# --- Between the moments ----------------------------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"idle", "kind": &"quiet", "say": [[&"idle", "Just standing. Standing is allowed."]]},
	{"when": &"idle", "kind": &"quiet", "say": [[&"idle", "Look bored. Look bored."]]},
	{"when": &"idle", "kind": &"quiet", "say": [[&"idle", "Not a word all week."]]},
	{"when": &"idle", "kind": &"quiet", "say": [[&"pal", "Bread went up again."], [&"pal2", "Everything goes up."]]},
	{"when": &"idle", "kind": &"quiet", "say": [[&"pal", "I like this street."], [&"pal2", "You like any street."]]},
	{"when": &"idle", "kind": &"quiet", "say": [[&"pal", "What are we talking about?"], [&"pal2", "I stopped listening."]]},
	{"when": &"word", "kind": &"quiet", "say": [[&"contact", "Say nothing. Say nothing."]]},
	{"when": &"word", "kind": &"quiet", "say": [[&"friend", "Is your collar too tight?"]]},
	{"when": &"found", "kind": &"quiet", "say": [[&"informer", "Don't run. They look when you run."]]},
]
