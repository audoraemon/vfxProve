class_name UsurperScenes
extends RefCounted
## The words the people of The Usurper say, and nothing else (Mission Talk). A loud captain, a louder sergeant, a quiet lieutenant on his wall, and
## a council that must choose. How a row is written: SceneText. A rival out of command may be alive, sick or ashamed, so nobody says "dead"; a man
## in his place is another man; nobody says or hints that Oren prays, or that he did anything. The moments are UsurperDirector.TALK_MOMENTS and
## what MissionTalk adds to them.

const ROWS: Array = [
	# --- The captain on his street ---------------------------------------------------------------------------------------------------------------
	{"when": &"street", "kind": &"stage", "say": [[&"vey", "Walk straighter. People are looking."], [&"veyman", "Nobody is looking, Captain."], [&"vey", "Then make them look."]]},
	{"when": &"street", "kind": &"stage", "say": [[&"veyman", "My feet hurt, Captain."], [&"vey", "Your feet belong to the city."]]},
	{"when": &"street", "kind": &"stage", "set": &"b", "say": [[&"vey", "What do the people say of me?"], [&"veyman", "Nothing, Captain."], [&"vey", "Good. Make sure of it."]]},
	{"when": &"street", "kind": &"stage", "set": &"b", "say": [[&"sworn", "I'd die for you, Captain."], [&"vey", "Do it quietly."]]},

	# --- The sergeant in his yard ------------------------------------------------------------------------------------------------------------------
	{"when": &"yard", "kind": &"stage", "say": [[&"brask", "Left! Left! Your other left!"]]},
	{"when": &"yard", "kind": &"stage", "say": [[&"braskman", "What are we training for?"], [&"brask", "For more training."]]},
	{"when": &"yard", "kind": &"stage", "set": &"b", "say": [[&"braskman", "How long do we march in circles?"], [&"brask", "Until it's a square!"]]},
	{"when": &"yard", "kind": &"stage", "set": &"b", "say": [[&"braskman", "When do we eat, Sergeant?"], [&"brask", "When I'm captain!"]]},

	# --- The lieutenant on his wall -------------------------------------------------------------------------------------------------------------------
	{"when": &"wall", "kind": &"stage", "say": [[&"oren", "Four steps. Turn. Four steps. Turn."]]},
	{"when": &"wall", "kind": &"stage", "not": [&"vey_out", &"brask_out"], "say": [[&"oren", "Third in line. It's a long line."]]},
	{"when": &"wall", "kind": &"stage", "set": &"b", "say": [[&"oren", "Nobody asks the man on the wall."]]},
	{"when": &"wall", "kind": &"stage", "set": &"b", "not": [&"vey_out", &"brask_out", &"replaced"], "say": [[&"oren", "Vey shouts. Brask shouts. I count stones."]]},

	# --- The council ------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"market", "kind": &"stage", "not": [&"vey_out", &"brask_out", &"replaced"], "say": [[&"councillor", "Vey or Brask. Vey or Brask."], [&"stranger", "Is that all we have?"],
		[&"councillor", "It's all that shouts."]]},
	{"when": &"market", "kind": &"stage", "say": [[&"stranger", "Who gets your vote?"], [&"councillor", "Whoever lets me sleep."]]},
	{"when": &"market", "kind": &"stage", "set": &"b", "say": [[&"councillor", "They both sent me wine."], [&"stranger", "Which was better?"], [&"councillor", "The cheap one."]]},
	{"when": &"market", "kind": &"stage", "set": &"b", "say": [[&"stranger", "What does a captain even do?"], [&"councillor", "Shout. And I pay for it."]]},
	{"when": &"outspoken", "kind": &"stage", "say": [[&"outspoken", "The watch robs us! I said it!"], [&"bystander", "You said it very loud."]]},
	{"when": &"outspoken", "kind": &"stage", "say": [[&"outspoken", "I'll say it to their faces!"], [&"bystander", "They have big faces."]]},
	{"when": &"arrest", "kind": &"react", "say": [[&"warden", "You talk too much. Come."], [&"arrested", "I haven't even started!"]]},
	{"when": &"arrest", "kind": &"react", "say": [[&"arrested", "Remember my name!"], [&"bystander", "What is your name?"]]},
	{"when": &"arrest", "kind": &"stage", "set": &"way", "say": [[&"warden", "Quiet."], [&"arrested", "That's what you're afraid of. Words."]]},
	{"when": &"arrest", "kind": &"stage", "set": &"way", "say": [[&"arrested", "I helped to pay for those boots."], [&"warden", "They pinch."]]},
	{"when": &"jailed", "kind": &"react", "say": [[&"prisoner", "There's room for more in here!"]]},
	{"when": &"jailed", "kind": &"react", "say": [[&"prisoner", "I can still talk! Can you hear me?"]]},
	{"when": &"friend", "kind": &"react", "say": [[&"friend", "I know who gets my vote now."]]},
	{"when": &"friend", "kind": &"react", "say": [[&"friend", "Enough shouting. I want the quiet one."]]},
	{"when": &"friend", "kind": &"stage", "set": &"after", "needs": [&"wall"], "say": [[&"friend", "Not the loud one. The one on the wall."], [&"bystander", "There's one on the wall?"], [&"friend", "Exactly."]]},
	{"when": &"three_friends", "kind": &"react", "say": [[&"friend", "I think there are enough of us now."]]},

	# --- A rival is out of command ----------------------------------------------------------------------------------------------------------------------------
	{"when": &"vey_out", "kind": &"react", "say": [[&"veyman", "Who gives the orders now?"], [&"veyman2", "Don't look at me."]]},
	{"when": &"vey_out", "kind": &"react", "say": [[&"veyman", "What do we do now?"], [&"veyman2", "Look busy."]]},
	{"when": &"brask_out", "kind": &"react", "say": [[&"braskman", "Do we still drill?"], [&"braskman2", "Left, right. Until somebody says stop."]]},
	{"when": &"brask_out", "kind": &"react", "say": [[&"braskman", "It's so quiet without the shouting."]]},
	{"when": &"one_out", "kind": &"stage", "say": [[&"stranger", "I hear the watch has lost a man."], [&"councillor", "Which one?"], [&"stranger", "A loud one."]]},
	{"when": &"both_out", "kind": &"stage", "say": [[&"councillor", "Both of them. So fast."], [&"stranger", "Who is left?"]]},
	{"when": &"both_out", "kind": &"stage", "not": [&"accused"], "say": [[&"friend", "Now it's simple."], [&"bystander", "It's never simple."]]},
	{"when": &"shut", "kind": &"react", "say": [[&"veyinside", "Bar the door! Nobody comes in!", {"mood": &"fear"}]]},
	{"when": &"shut", "kind": &"react", "say": [[&"veyinside", "Is it still out there? Look! You look!", {"mood": &"fear"}]]},
	{"when": &"shut", "kind": &"stage", "say": [[&"bystander", "The Captain hides in his own house."], [&"bystander2", "From what?"], [&"bystander", "He didn't stay to say."]]},
	{"when": &"replaced", "kind": &"react", "say": [[&"standin", "I have his keys. I give the orders now."]]},
	{"when": &"replaced", "kind": &"react", "say": [[&"standin", "Nothing changes. Do as I say."]]},

	# --- They blame Oren -------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"accused", "kind": &"react", "say": [[&"councillor", "They say it was Oren."], [&"stranger", "Who says?"], [&"councillor", "Everyone who wants his wall."]]},
	{"when": &"accused", "kind": &"react", "say": [[&"braskman", "Ask Oren where he was!", {"mood": &"anger"}]]},
	{"when": &"accused", "kind": &"react", "say": [[&"veyman", "Ask Oren who gains from it!", {"mood": &"anger"}]]},
	{"when": &"wardens", "kind": &"react", "say": [[&"warden", "There. The one on the wall."]]},
	{"when": &"march", "kind": &"react", "not": [&"council"], "say": [[&"oren", "I was on my wall. Ask anyone."], [&"warden", "Nobody looks at the wall."]]},
	{"when": &"march", "kind": &"react", "say": [[&"warden", "Nothing personal, Lieutenant."], [&"oren", "It feels personal."]]},
	{"when": &"march", "kind": &"stage", "say": [[&"bystander", "What did he do?"], [&"warden", "We'll know when he says it."]]},
	{"when": &"after_march", "kind": &"react", "not": [&"accused"], "say": [[&"oren", "I still don't know what I did."]]},
	{"when": &"after_march", "kind": &"react", "not": [&"accused", &"council"], "say": [[&"oren", "Back to the wall, then."]]},

	# --- The council meets --------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"council", "kind": &"react", "say": [[&"friend", "They're calling the council. Come."]]},
	{"when": &"council", "kind": &"react", "say": [[&"councillor", "The council. And I still can't choose."]]},
	{"when": &"gathered", "kind": &"stage", "say": [[&"friend", "Can you read, Lieutenant?"], [&"oren", "Yes."], [&"friend", "Then you're better than the last one."]]},
	{"when": &"gathered", "kind": &"stage", "say": [[&"friend", "Will you shout at us?"], [&"oren", "I don't like shouting."], [&"friend", "He has my vote."]]},

	# --- The town around it ----------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"danger", "kind": &"react", "say": [[&"veyman", "Captain! What was that?", {"mood": &"fear"}], [&"vey", "Nothing! Stand in front of me!", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"brask", "Who told you to look up?!", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"councillor", "Do we vote while that is out there?", {"mood": &"fear"}], [&"stranger", "Vote faster.", {"mood": &"fear"}]]},

	# --- After the win ------------------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "say": [[&"friend", "Congratulations, Captain."], [&"oren", "Is there a bigger coat?"]]},
	{"when": &"won", "kind": &"stage", "say": [[&"friend", "Your first order, Captain?"], [&"oren", "Everyone go and eat."]]},
	{"when": &"won", "kind": &"stage", "set": &"street", "say": [[&"stranger", "Who's the captain now?"], [&"stranger2", "Somebody quiet."], [&"stranger", "Is that allowed?"]]},

	# --- The last line of a lost night ---------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"end_oren", "kind": &"last", "say": [[&"witness", "Not Oren. He never hurt anyone.", {"mood": &"sorrow"}]], "anywhere": true},
	{"when": &"end_cells", "kind": &"last", "say": [[&"warden", "In you go, Lieutenant."]]},
	{"when": &"end_cells", "kind": &"last", "say": [[&"oren", "Somebody watch my wall."]]},
	{"when": &"end_cells", "kind": &"last", "say": [[&"witness", "They've locked up Oren. Of all people.", {"mood": &"sorrow"}]], "anywhere": true},
	{"when": &"end_council", "kind": &"last", "say": [[&"councillor", "It's decided. It isn't Oren."]]},
	{"when": &"end_council", "kind": &"last", "say": [[&"witness", "Another one who shouts. Wonderful."]], "anywhere": true},

	# --- Between the moments ----------------------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"street", "kind": &"quiet", "say": [[&"vey", "My street. My stones. My boots."]]},
	{"when": &"street", "kind": &"quiet", "say": [[&"veyman", "Don't sigh. He hears sighs."]]},
	{"when": &"yard", "kind": &"quiet", "say": [[&"braskman", "Dust. I eat dust."]]},
	{"when": &"yard", "kind": &"quiet", "say": [[&"brask", "Again! Again! Again!"]]},
	{"when": &"wall", "kind": &"quiet", "say": [[&"oren", "Good wall. It never talks back."]]},
	{"when": &"wall", "kind": &"quiet", "say": [[&"oren", "I can see my mother's roof from here."]]},
	{"when": &"market", "kind": &"quiet", "say": [[&"councillor", "Being important is mostly standing."]]},
	{"when": &"market", "kind": &"quiet", "say": [[&"stranger", "I once voted for a goat."]]},
]
