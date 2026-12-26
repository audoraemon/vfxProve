class_name MirasScenes
extends RefCounted
## The words the people of Mira's House say, and nothing else (Mission Talk). The grieving walk past a door that has been shut since the burning;
## some go in, read, and come out changed. How a row is written: SceneText. What the book says stays in the book. A townsman who answers may be
## one of Halcyon's Faithful, so his words must fit either; nobody points one out. The Inquisitor is never "he" or "she". The moments are
## MirasHouseDirector.TALK_MOMENTS and what MissionTalk adds to them.

const ROWS: Array = [
	# --- The grieving ------------------------------------------------------------------------------------------------------------------------
	{"when": &"grief", "kind": &"stage", "say": [[&"mourner", "I still set the table for two."]]},
	{"when": &"grief", "kind": &"stage", "say": [[&"mourner", "I walk past her door every day."], [&"bystander", "Everyone does. Quickly."]]},
	{"when": &"grief", "kind": &"stage", "say": [[&"mourner", "They told us not to cry for Mira."], [&"mourner2", "Who's crying?"], [&"mourner", "You are."]]},
	{"when": &"grief", "kind": &"stage", "set": &"b", "say": [[&"mourner", "Do you ever dream of her door?"], [&"mourner2", "Not so loud."]]},
	{"when": &"grief", "kind": &"stage", "set": &"b", "say": [[&"mourner", "How long until it stops hurting?"], [&"bystander", "I'll tell you when I know."]]},
	{"when": &"grief", "kind": &"stage", "set": &"b", "say": [[&"mourner", "The priest said time heals."], [&"mourner2", "Whose time?"]]},

	# --- Inside, and out again --------------------------------------------------------------------------------------------------------------------
	{"when": &"reading", "kind": &"react", "say": [[&"reader", "Somebody left a candle here."]]},
	{"when": &"reading", "kind": &"react", "say": [[&"reader", "Dust on everything. Not on the book."]]},
	{"when": &"reading", "kind": &"react", "say": [[&"reader", "How could anyone know that?"]]},
	{"when": &"first", "kind": &"react", "say": [[&"believer", "I'm not crying. It's the dust."]]},
	{"when": &"first", "kind": &"react", "say": [[&"believer", "I read it. I read all of it."]]},
	{"when": &"first", "kind": &"stage", "set": &"after", "say": [[&"bystander", "You look different."], [&"believer", "I slept badly. For years."]]},
	{"when": &"first", "kind": &"stage", "set": &"after", "say": [[&"believer", "I feel lighter."], [&"mourner", "What did you eat?"], [&"believer", "Nothing. I read."]]},
	{"when": &"second", "kind": &"react", "say": [[&"believer", "You too?"], [&"believer2", "Me too."]]},
	{"when": &"second", "kind": &"react", "say": [[&"believer", "I am not the only one. Good."]]},
	{"when": &"third", "kind": &"react", "say": [[&"believer", "Three of us. That's nearly a choir."]]},
	{"when": &"turned", "kind": &"react", "say": [[&"mourner", "Not now. I can't. Not now."]]},

	# --- The Temple ---------------------------------------------------------------------------------------------------------------------------------
	{"when": &"inquisitor", "kind": &"stage", "say": [[&"inquisitor", "This town still smells of her smoke."]]},
	{"when": &"inquisitor", "kind": &"stage", "say": [[&"bystander", "Are you looking for someone?"], [&"inquisitor", "Always."]]},
	{"when": &"search", "kind": &"stage", "say": [[&"inquisitor", "Open. The Temple is cleaning."]]},
	{"when": &"search", "kind": &"stage", "say": [[&"inquisitor", "Every house here hides something."]]},
	{"when": &"search", "kind": &"stage", "set": &"b", "say": [[&"bystander", "What are you looking for?"], [&"inquisitor", "I'll know it when I burn it."]]},
	{"when": &"crier", "kind": &"react", "say": [[&"crier", "It's true! I read it! It's all true!"]]},
	{"when": &"crier", "kind": &"react", "not": [&"fire", &"ruined"], "say": [[&"crier", "Come and read! Why won't you read?!"]]},
	{"when": &"crier", "kind": &"react", "say": [[&"mourner", "Be quiet! They'll hear you!", {"mood": &"fear"}], [&"crier", "Let them hear!"]]},
	{"when": &"vigil", "kind": &"react", "say": [[&"bearer", "Halcyon's light, walk before us."]]},
	{"when": &"vigil", "kind": &"react", "say": [[&"mourner", "Here they come with their prayers."], [&"mourner2", "Look sad. The right kind of sad."]]},
	{"when": &"report", "kind": &"react", "say": [[&"runner", "At her house! They're at her house!"]]},
	{"when": &"report", "kind": &"react", "say": [[&"runner", "The Temple must hear this! Now!"]]},
	{"when": &"after_report", "kind": &"react", "say": [[&"mourner", "Somebody ran past me to the Temple."], [&"bystander", "And then?"], [&"mourner", "And then nobody did."]]},

	# --- The house is gone --------------------------------------------------------------------------------------------------------------------------------
	{"when": &"fire", "kind": &"react", "say": [[&"mourner", "First her. Now her house.", {"mood": &"sorrow"}]]},
	{"when": &"fire", "kind": &"react", "say": [[&"inquisitor", "Burn it. Twice, if you must."]]},
	{"when": &"fire", "kind": &"stage", "set": &"after", "say": [[&"mourner", "Is it all gone?"], [&"believer", "Not all of it."]]},
	{"when": &"fire", "kind": &"stage", "set": &"after", "say": [[&"mourner", "I should have gone in there long ago.", {"mood": &"sorrow"}]]},
	{"when": &"ruined", "kind": &"react", "say": [[&"mourner", "Her house... it was all we had left.", {"mood": &"sorrow"}]]},
	{"when": &"danger", "kind": &"react", "not": [&"fire", &"ruined"], "say": [[&"mourner", "Not that house! Leave us that house!", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"mourner", "Is that who she prayed to?"], [&"mourner2", "Don't ask me that here.", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"believer", "Now they all hear it.", {"mood": &"faith"}]]},

	# --- After the win --------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "say": [[&"believer", "Do we tell the others?"], [&"believer2", "Slowly. One at a time."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"mourner", "You're smiling."], [&"believer", "Am I? Don't tell anyone."]]},
	{"when": &"won", "kind": &"stage", "set": &"after", "say": [[&"believer", "I'll set the table for one now."]]},

	# --- The last line of a lost night --------------------------------------------------------------------------------------------------------------------------------
	{"when": &"end_gaze", "kind": &"last", "say": [[&"witness", "The Temple has seen enough. Go home."]], "anywhere": true},
	{"when": &"end_few", "kind": &"last", "say": [[&"mourner", "It's gone. And I said nothing.", {"mood": &"sorrow"}]]},
	{"when": &"end_few", "kind": &"last", "say": [[&"witness", "Nothing left of her but smoke.", {"mood": &"sorrow"}]], "anywhere": true},

	# --- Between the moments ----------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"grief", "kind": &"quiet", "say": [[&"mourner", "Her favourite cup is still on my shelf."]]},
	{"when": &"grief", "kind": &"quiet", "say": [[&"mourner", "Don't cry. Not where they can see."]]},
	{"when": &"grief", "kind": &"quiet", "say": [[&"mourner", "She always waved from that door."]]},
	{"when": &"grief", "kind": &"quiet", "say": [[&"mourner", "I forgot her voice today. Almost."]], "needs": [&"day"]},
	{"when": &"grief", "kind": &"quiet", "say": [[&"mourner", "I'll sleep when I'm tired enough."]]},
	{"when": &"inquisitor", "kind": &"quiet", "say": [[&"inquisitor", "Smile, everyone. I'm counting."]]},
	{"when": &"first", "kind": &"quiet", "won": true, "say": [[&"believer", "I remember every word."]]},
	{"when": &"first", "kind": &"quiet", "won": true, "say": [[&"believer", "Look normal. Look normal."]]},
]
