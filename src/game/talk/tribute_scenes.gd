class_name TributeScenes
extends RefCounted
## The words the people of The King's Tribute say, and nothing else (Mission Talk). The collectors go from door to door and enjoy it; behind each
## door somebody is poor and has a tongue of their own. How a row is written: SceneText. A debtor is a voice behind a door, with no body, no name
## and no sex. A collector may be dead, gone or home sick, so nobody says which; there are three or four, so nobody counts them. The moments are
## TributeDirector.TALK_MOMENTS and what MissionTalk adds to them.

const ROWS: Array = [
	# --- On the round ----------------------------------------------------------------------------------------------------------------
	{"when": &"round", "kind": &"stage", "say": [[&"collector", "Smile. The King is coming to your door."]]},
	{"when": &"round", "kind": &"stage", "say": [[&"collector", "So many doors. So little shame."]]},
	{"when": &"round", "kind": &"stage", "say": [[&"collector", "Knock, take, thank you. Knock, take."]]},
	{"when": &"round", "kind": &"stage", "set": &"street", "say": [[&"bystander", "We paid last month."], [&"collector", "And you did it so well."]]},
	{"when": &"round", "kind": &"stage", "set": &"street", "say": [[&"bystander", "What does the King need it for?"], [&"collector", "For being King."]]},
	{"when": &"round", "kind": &"stage", "set": &"street", "say": [[&"collector", "You there. Where do you live?"], [&"bystander", "Nowhere. Far away."]]},
	{"when": &"round", "kind": &"stage", "set": &"wait", "say": [[&"home", "Stop breathing. He's coming."]]},
	{"when": &"round", "kind": &"stage", "set": &"wait", "say": [[&"home", "Not our door. Please, not our door."]]},
	{"when": &"round", "kind": &"stage", "set": &"wait", "say": [[&"home", "I counted it again. It's still not enough."]]},
	{"when": &"round", "kind": &"stage", "set": &"wait2", "say": [[&"home", "Put it in the flour."], [&"home", "No. They always look in the flour."]]},
	{"when": &"round", "kind": &"stage", "set": &"wait2", "say": [[&"home", "That coin is for the winter."]]},
	{"when": &"round", "kind": &"stage", "set": &"escort", "needs": [&"escorted"], "say": [[&"escort", "Do they ever pay with a smile?"], [&"collector", "They pay. I smile."]]},
	{"when": &"round", "kind": &"stage", "set": &"escort", "needs": [&"escorted"], "say": [[&"escort", "My aunt lives in this street."], [&"collector", "Then she can pay first."]]},

	# --- At a door: eight seconds ----------------------------------------------------------------------------------------------------
	{"when": &"knock", "kind": &"stage", "say": [[&"knocker", "Open up. The King is thirsty."], [&"debtor", "The river is that way."]]},
	{"when": &"knock", "kind": &"stage", "say": [[&"knocker", "Tax."], [&"debtor", "Nobody is home."], [&"knocker", "Then nobody pays double."]]},
	{"when": &"knock", "kind": &"stage", "set": &"b", "say": [[&"debtor", "Take the chair. Leave the coin."], [&"knocker", "I'll take the coin. Keep the chair."]]},
	{"when": &"knock", "kind": &"stage", "set": &"b", "say": [[&"knocker", "I hear you breathing in there."], [&"debtor", "Is there a tax on that?"]]},
	{"when": &"knock", "kind": &"stage", "set": &"c", "say": [[&"debtor", "It's for the doctor. Please."], [&"knocker", "The King is never ill. Pay."]]},
	{"when": &"knock", "kind": &"stage", "set": &"c", "say": [[&"debtor", "It's all we have. Please."], [&"knocker", "That makes it easy to count."]]},
	{"when": &"knock", "kind": &"stage", "set": &"d", "say": [[&"knocker", "One coin for the King."], [&"debtor", "And the other?"], [&"knocker", "For the walk here."]]},
	{"when": &"knock", "kind": &"stage", "set": &"d", "say": [[&"debtor", "You took it last week!"], [&"knocker", "That was last week's."]]},
	{"when": &"knock", "kind": &"stage", "set": &"e", "say": [[&"knocker", "Don't cry on the coins. They rust."]]},
	{"when": &"knock", "kind": &"stage", "set": &"e", "say": [[&"debtor", "I hope it falls out of your bag."]]},
	{"when": &"knock", "kind": &"stage", "set": &"f", "say": [[&"debtor", "What do we eat tomorrow?"], [&"knocker", "Less."]]},
	{"when": &"knock", "kind": &"stage", "set": &"f", "say": [[&"debtor", "I have a cousin at the palace."], [&"knocker", "So does everyone. Pay."]]},

	# --- With a full bag -----------------------------------------------------------------------------------------------------------------
	{"when": &"carry", "kind": &"stage", "say": [[&"collector", "Hear that? That's the sound of duty."]]},
	{"when": &"carry", "kind": &"stage", "say": [[&"collector", "My back hurts. A good sign."]]},
	{"when": &"carry", "kind": &"stage", "set": &"street", "say": [[&"bystander", "Is that all from our street?"], [&"collector", "Your street was generous."]]},
	{"when": &"carry", "kind": &"stage", "set": &"street", "say": [[&"bystander", "Heavy, is it?"], [&"collector", "Don't you worry about me."], [&"bystander", "I wasn't."]]},
	{"when": &"homeward", "kind": &"stage", "say": [[&"homeward", "That was the last door. Now to the gate."]]},
	{"when": &"homeward", "kind": &"stage", "say": [[&"homeward", "One bag, straight to the Treasury."]]},
	{"when": &"homeward", "kind": &"stage", "set": &"street", "say": [[&"bystander", "There goes our winter."], [&"homeward", "The King keeps it warm for you."]]},
	{"when": &"secured", "kind": &"react", "say": [[&"collector", "The first bag is in. Walk faster."]]},
	{"when": &"secured", "kind": &"react", "say": [[&"bystander", "I heard it drop into the chest.", {"mood": &"sorrow"}], [&"bystander2", "I heard mine."]]},

	# --- What the player does ---------------------------------------------------------------------------------------------------------------
	{"when": &"one_down", "kind": &"react", "say": [[&"collector", "One of us is missing. Who saw him?", {"mood": &"worry"}], [&"bystander", "Nobody. Ask the next street."]]},
	{"when": &"one_down", "kind": &"react", "say": [[&"collector", "One of us less. The King won't care.", {"mood": &"worry"}]]},
	{"when": &"one_down", "kind": &"react", "set": &"doors", "say": [[&"home", "Is that one less knocking tonight?"]], "needs": [&"night"]},
	{"when": &"one_down", "kind": &"react", "set": &"doors", "say": [[&"home", "One of them never came. Good."]]},
	{"when": &"last_one", "kind": &"react", "say": [[&"collector", "Am I the only one left?", {"mood": &"fear"}]]},
	{"when": &"last_one", "kind": &"react", "say": [[&"collector", "I don't like this street.", {"mood": &"fear"}], [&"bystander", "It doesn't like you."]]},
	{"when": &"murder", "kind": &"react", "say": [[&"bystander", "They'll say we did it.", {"mood": &"fear"}], [&"bystander2", "I wish.", {"mood": &"worry"}]]},
	{"when": &"murder", "kind": &"react", "say": [[&"bystander", "He was at my door this week.", {"mood": &"worry"}], [&"bystander2", "He won't be next week.", {"mood": &"worry"}]]},
	{"when": &"deputy", "kind": &"react", "say": [[&"deputy", "I only came to guard him. Now I collect."]]},
	{"when": &"deputy", "kind": &"react", "say": [[&"deputy", "Is there a trick to the smiling?"]]},
	{"when": &"dropped", "kind": &"react", "say": [[&"bystander", "He dropped the bag!"], [&"bystander2", "Nobody saw that. Pick up your end."]]},
	{"when": &"shut", "kind": &"react", "say": [[&"collector", "I knocked. Did I knock? I think I did.", {"mood": &"worry"}]]},
	{"when": &"sealed", "kind": &"react", "say": [[&"collector", "This door won't open. It just won't.", {"mood": &"worry"}]]},
	{"when": &"ruined", "kind": &"react", "say": [[&"collector", "That house can't pay any more.", {"mood": &"worry"}], [&"bystander", "It paid with everything.", {"mood": &"sorrow"}]]},
	{"when": &"ruined", "kind": &"react", "say": [[&"bystander", "Somebody lived there.", {"mood": &"sorrow"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"collector", "Who threw that?!", {"mood": &"fear"}], [&"bystander", "Look up. Nobody throws like that.", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"collector", "I have the King's seal!", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"collector", "Does the King tax gods?", {"mood": &"worry"}], [&"bystander", "Go on. Knock on that one.", {"mood": &"worry"}]]},
	{"when": &"known", "kind": &"react", "set": &"door", "say": [[&"home", "Whoever you are, start with him.", {"mood": &"faith"}]]},

	# --- After the win ------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "say": [[&"collector", "This is not enough. The King will ask."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"collector", "I'll tell him the bag had a hole."]]},
	{"when": &"won", "kind": &"stage", "set": &"street", "say": [[&"bystander", "They came up short."], [&"bystander2", "Who did?"], [&"bystander", "For once, not us."]]},
	{"when": &"won", "kind": &"stage", "set": &"door", "say": [[&"home", "It's quiet. Is it over?"], [&"home", "Take the coin out of the flour."]]},

	# --- The last line of a lost night ----------------------------------------------------------------------------------------------------------
	{"when": &"end_quota", "kind": &"last", "say": [[&"collector", "That's enough. The King will be pleased."]]},
	{"when": &"end_quota", "kind": &"last", "say": [[&"witness", "The King has enough. This month.", {"mood": &"sorrow"}]], "anywhere": true},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"collector", "Tomorrow we knock again."]]},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"witness", "The King still wants his coin.", {"mood": &"worry"}]], "anywhere": true},

	# --- Between the moments ----------------------------------------------------------------------------------------------------------------------
	{"when": &"round", "kind": &"quiet", "say": [[&"collector", "Door, coin, door, coin."]]},
	{"when": &"round", "kind": &"quiet", "say": [[&"collector", "They hate the bag, not me."]]},
	{"when": &"round", "kind": &"quiet", "say": [[&"collector", "My mother wanted me to be a baker."]]},
	{"when": &"carry", "kind": &"quiet", "say": [[&"collector", "Seven, eight. Where was I?"]]},
	{"when": &"round", "kind": &"quiet", "needs": [&"escorted"], "say": [[&"escort", "I guard the bag. Not him. The bag."]]},
	{"when": &"round", "kind": &"quiet", "needs": [&"escorted"], "say": [[&"escort", "I'd rather guard a wall."]]},
	{"when": &"round", "kind": &"quiet", "say": [[&"home", "Shh. Don't move the chair."]]},
	{"when": &"round", "kind": &"quiet", "say": [[&"home", "Maybe he forgets us."]]},
	{"when": &"round", "kind": &"quiet", "say": [[&"home", "Sell the goose, then. Sell the goose."]]},
]
