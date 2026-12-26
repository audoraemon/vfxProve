class_name LambScenes
extends RefCounted
## The words the people of The Lost Lamb say, and nothing else (Mission Talk). A boy priest has run from the Temple and hides; the Temple's men
## look for him without hurry. How a row is written: SceneText. A gate that is clear may be watched again, a guard who is not there may be alive,
## and at Tier 2 there are three who ran: rows of one
## and rows of many stand apart by the moment `many`. The moments are LambBoardDirector.TALK_MOMENTS and what MissionTalk adds.

const ROWS: Array = [
	# --- In hiding ------------------------------------------------------------------------------------------------------------------------------
	{"when": &"hiding", "kind": &"stage", "say": [[&"lamb", "I only wanted to see the sea."]]},
	{"when": &"hiding", "kind": &"stage", "say": [[&"lamb", "They'll cut my hair again."]]},
	{"when": &"hiding", "kind": &"stage", "say": [[&"lamb", "Don't cry. They'll hear you cry."]]},
	{"when": &"hiding", "kind": &"stage", "set": &"street", "say": [[&"bystander", "Shouldn't you be in the Temple?"], [&"lamb", "Shouldn't you be quiet? Please?"]]},
	{"when": &"hiding", "kind": &"stage", "set": &"street", "say": [[&"bystander", "Are you lost, boy?"], [&"lamb", "I'm trying to be."]]},
	{"when": &"hiding", "kind": &"stage", "set": &"street", "say": [[&"lamb", "Did you see soldiers?"], [&"bystander", "I see soldiers every day."]]},
	{"when": &"hiding", "kind": &"stage", "set": &"plan", "say": [[&"lamb", "One street. Then the gate. Then the sea."]]},
	{"when": &"hiding", "kind": &"stage", "set": &"plan", "say": [[&"lamb", "I left them a note. Was that stupid?"]]},

	# --- The Temple's men ---------------------------------------------------------------------------------------------------------------------------
	{"when": &"search", "kind": &"stage", "not": [&"many"], "say": [[&"investigator", "A boy in a robe. How far can he get?"]]},
	{"when": &"search", "kind": &"stage", "needs": [&"many"], "say": [[&"investigator", "Three robes. How far can they get?"]]},
	{"when": &"search", "kind": &"stage", "say": [[&"investigator", "Did you see a priest run by?"], [&"bystander", "I never look at priests."]]},
	{"when": &"search", "kind": &"stage", "set": &"door", "not": [&"many"], "say": [[&"investigator", "I'm looking for a boy."], [&"bystander", "We have three. Take one."]]},
	{"when": &"search", "kind": &"stage", "set": &"door", "needs": [&"many"], "say": [[&"investigator", "I'm looking for three boys."], [&"bystander", "I have four. Take them."]]},
	{"when": &"search", "kind": &"stage", "set": &"door", "say": [[&"investigator", "Every door in this town looks guilty."]]},
	{"when": &"guard", "kind": &"stage", "not": [&"many"], "say": [[&"warden", "What did he take?"], [&"warden2", "Himself."]]},
	{"when": &"guard", "kind": &"stage", "needs": [&"many"], "say": [[&"warden", "What did they take?"], [&"warden2", "Themselves."]]},
	{"when": &"guard", "kind": &"stage", "not": [&"many"], "say": [[&"warden", "All this for one boy."], [&"warden2", "He belongs to the Temple."], [&"warden", "Like a chair?"]]},
	{"when": &"guard", "kind": &"stage", "needs": [&"many"], "say": [[&"warden", "All this for three boys."], [&"warden2", "They belong to the Temple."], [&"warden", "Like chairs?"]]},
	{"when": &"guard", "kind": &"stage", "set": &"b", "say": [[&"warden", "I'd run too."], [&"warden2", "Don't say that so loud."]]},
	{"when": &"guard", "kind": &"stage", "set": &"b", "say": [[&"bystander", "Is the gate closed?"], [&"warden", "Only for priests."]]},
	{"when": &"patrol", "kind": &"stage", "not": [&"many"], "say": [[&"patrol", "What does he look like?"], [&"patrol2", "Scared, I suppose."]]},
	{"when": &"patrol", "kind": &"stage", "needs": [&"many"], "say": [[&"patrol", "What do they look like?"], [&"patrol2", "Scared, I suppose."]]},
	{"when": &"patrol", "kind": &"stage", "not": [&"many"], "say": [[&"patrol", "If you see him, what do you do?"], [&"patrol2", "Look the other way?"], [&"patrol", "Wrong answer."]]},
	{"when": &"patrol", "kind": &"stage", "needs": [&"many"], "say": [[&"patrol", "If you see one, what do you do?"], [&"patrol2", "Look the other way?"], [&"patrol", "Wrong answer."]]},
	{"when": &"hunters", "kind": &"react", "say": [[&"searcher", "The Temple wants all of them back."]]},

	# --- On his way ------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"walking", "kind": &"react", "say": [[&"walker", "Now. Now. Before I think about it."]]},
	{"when": &"walking", "kind": &"react", "say": [[&"walker", "If I stop now, I stop for good."]]},
	{"when": &"walking", "kind": &"stage", "set": &"way", "say": [[&"walker", "Walk normally. How do I walk normally?"]]},
	{"when": &"walking", "kind": &"stage", "set": &"way", "say": [[&"walker", "No bell tells me what to do now."]]},
	{"when": &"walking", "kind": &"stage", "set": &"way", "say": [[&"bystander", "Nice robe."], [&"walker", "It's not mine. I mean, thank you."]]},
	{"when": &"halted", "kind": &"react", "say": [[&"halted", "Soldiers. Don't move. Don't breathe."]]},
	{"when": &"halted", "kind": &"react", "say": [[&"halted", "I'm a wall. I'm just a wall."]]},
	{"when": &"doorway", "kind": &"react", "say": [[&"hidden", "Quiet! I'm not here."]]},
	{"when": &"doorway", "kind": &"react", "say": [[&"hidden", "Please don't scream. I'm only a priest."]]},
	{"when": &"bolting", "kind": &"react", "say": [[&"walker", "Run! Run, you stupid feet!", {"mood": &"fear"}]]},
	{"when": &"bolting", "kind": &"react", "say": [[&"walker", "Was that for me?!", {"mood": &"fear"}]]},
	{"when": &"guided", "kind": &"react", "say": [[&"guided", "Who put me here? Who are you?", {"mood": &"worry"}]]},
	{"when": &"guided", "kind": &"react", "say": [[&"guided", "A miracle? I skipped those lessons."]]},
	{"when": &"pursued", "kind": &"react", "say": [[&"investigator", "There! The robe! Stop him!"]]},
	{"when": &"pursued", "kind": &"react", "say": [[&"investigator", "Stop, boy! Nobody is angry!"]]},

	# --- Caught, and free again --------------------------------------------------------------------------------------------------------------------------
	{"when": &"seized", "kind": &"react", "say": [[&"captor", "Got you. Home we go."], [&"caught", "That's not my home!", {"mood": &"fear"}]]},
	{"when": &"seized", "kind": &"react", "say": [[&"caught", "Let go! I don't believe any more!", {"mood": &"fear"}], [&"captor", "You don't have to. You sweep."]]},
	{"when": &"seized", "kind": &"stage", "set": &"march", "say": [[&"captor", "Why did you run?"], [&"caught", "Why does nobody else?"]]},
	{"when": &"seized", "kind": &"stage", "set": &"march", "say": [[&"caught", "You could say you never saw me."], [&"captor", "I could. I like my job."]]},
	{"when": &"seized", "kind": &"stage", "set": &"street", "say": [[&"bystander", "He's only a boy!"], [&"captor", "Then he'll be quick to teach."]]},
	{"when": &"after_seized", "kind": &"react", "not": [&"seized", &"taken", &"dead"], "say": [[&"freed", "I'm free? I'm free!"]]},
	{"when": &"after_seized", "kind": &"react", "not": [&"seized", &"taken", &"dead"], "say": [[&"freed", "Thank you. Whoever that was."]]},
	{"when": &"taken", "kind": &"react", "say": [[&"other", "They took one of us back.", {"mood": &"sorrow"}]]},
	{"when": &"dead", "kind": &"react", "say": [[&"other", "He was braver than me.", {"mood": &"sorrow"}]]},
	{"when": &"one_out", "kind": &"react", "say": [[&"other", "One of us made it. One of us!"]]},

	# --- The town around it -------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"dreamt", "kind": &"stage", "say": [[&"dreamer", "What was I looking for?"], [&"bystander", "Your supper?"], [&"dreamer", "That must be it."]]},
	{"when": &"danger", "kind": &"react", "say": [[&"lamb", "I'm sorry! I'm sorry I ran!", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "not": [&"many"], "say": [[&"warden", "Is that because of the boy?", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "needs": [&"many"], "say": [[&"warden", "Is that because of the boys?", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"lamb", "You're not the one they taught me.", {"mood": &"faith"}]]},
	{"when": &"known", "kind": &"react", "not": [&"many"], "say": [[&"investigator", "Did the boy bring this here?", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "needs": [&"many"], "say": [[&"investigator", "Did the boys bring this here?", {"mood": &"fear"}]]},

	# --- After the win --------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "not": [&"many"], "say": [[&"warden", "Did you see him go?"], [&"warden2", "See who?"], [&"warden", "Good man."]]},
	{"when": &"won", "kind": &"stage", "needs": [&"many"], "say": [[&"warden", "Did you see them go?"], [&"warden2", "See who?"], [&"warden", "Good man."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"investigator", "What do I write in the book?"], [&"bystander", "Gone to see the world."]]},
	{"when": &"won", "kind": &"stage", "set": &"after", "not": [&"many"], "say": [[&"bystander", "The little priest got away."], [&"bystander2", "I hope he finds shoes."]]},
	{"when": &"won", "kind": &"stage", "set": &"after", "needs": [&"many"], "say": [[&"bystander", "Some of them got away."], [&"bystander2", "I hope they find shoes."]]},

	# --- The last line --------------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"end_lamb_taken", "kind": &"last", "say": [[&"captor", "Here's your boy. Lock the door this time."]]},
	{"when": &"end_lamb_taken", "kind": &"last", "say": [[&"witness", "They took him back to the Temple.", {"mood": &"sorrow"}]], "anywhere": true},
	{"when": &"end_lamb", "kind": &"last", "not": [&"many"], "say": [[&"witness", "He only wanted to leave.", {"mood": &"sorrow"}]], "anywhere": true},
	{"when": &"end_lamb", "kind": &"last", "needs": [&"many"], "say": [[&"witness", "They only wanted to leave.", {"mood": &"sorrow"}]], "anywhere": true},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"lamb", "That was my chance. They'll count us now."]]},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"witness", "Somebody still wants to leave this town."]], "anywhere": true},

	# --- Between the moments ----------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"hiding", "kind": &"quiet", "say": [[&"lamb", "My sandals are too loud."]]},
	{"when": &"hiding", "kind": &"quiet", "say": [[&"lamb", "I miss the soup. Only the soup."]]},
	{"when": &"hiding", "kind": &"quiet", "say": [[&"lamb", "What does the sea smell like?"]]},
	{"when": &"guard", "kind": &"quiet", "not": [&"many"], "say": [[&"warden", "He used to bring us water."]]},
	{"when": &"guard", "kind": &"quiet", "needs": [&"many"], "say": [[&"warden", "One of them used to bring us water."]]},
	{"when": &"guard", "kind": &"quiet", "say": [[&"warden", "Stand here, they said. So I stand."]]},
	{"when": &"patrol", "kind": &"quiet", "not": [&"many"], "say": [[&"patrol", "My boy is his age."]]},
	{"when": &"patrol", "kind": &"quiet", "needs": [&"many"], "say": [[&"patrol", "My boy is their age."]]},
	{"when": &"search", "kind": &"quiet", "say": [[&"investigator", "Doors, doors, doors."]]},
	{"when": &"walking", "kind": &"quiet", "say": [[&"walker", "Not the big street. Not the big street."]]},
]
