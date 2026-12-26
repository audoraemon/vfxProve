class_name FaithfulScenes
extends RefCounted
## The words the people of Hide the Faithful say, and nothing else (Mission Talk). The Inquisition searches house by house; two households of
## believers sit behind their doors and then walk out of the town by themselves. How a row is written: SceneText. Believers and inquisitors are
## men and women, so nobody says "he" or "she"; a believer taken is alive in the Temple; the watch may only be away. The moments are
## HideFaithfulDirector.TALK_MOMENTS and what MissionTalk adds to them.

const ROWS: Array = [
	# --- Behind the door --------------------------------------------------------------------------------------------------------------------------
	{"when": &"inside", "kind": &"stage", "needs": [&"night"], "say": [[&"home", "Blow out the candle."], [&"home", "I can't see you."], [&"home", "Good. Neither can they."]]},
	{"when": &"inside", "kind": &"stage", "say": [[&"home", "How many doors until ours?"], [&"home", "Don't count. Pack."]]},
	{"when": &"inside", "kind": &"stage", "set": &"b", "say": [[&"home", "Take the bread. Leave the plates."], [&"home", "Those are my good plates."]]},
	{"when": &"inside", "kind": &"stage", "set": &"b", "say": [[&"home", "If they ask, we're cousins."], [&"home", "We don't look like cousins."], [&"home", "Bad cousins, then."]]},
	{"when": &"inside", "kind": &"stage", "set": &"c", "say": [[&"home", "Does it hear us when we whisper?"], [&"home", "I hope it hears nothing else."]]},
	{"when": &"inside", "kind": &"stage", "set": &"c", "say": [[&"home", "We could say we don't believe."], [&"home", "Can you say it?"], [&"home", "No."]]},

	# --- The search ------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"search", "kind": &"stage", "say": [[&"inquisitor", "Next door. Halcyon loves an open door."]]},
	{"when": &"search", "kind": &"stage", "say": [[&"inquisitor", "Somebody here prays to the wrong one."], [&"bystander", "I don't pray at all."], [&"inquisitor", "That's also on my list."]]},
	{"when": &"search", "kind": &"stage", "set": &"b", "say": [[&"inquisitor", "Have you seen people whispering?"], [&"bystander", "Only about you."]]},
	{"when": &"search", "kind": &"stage", "set": &"b", "say": [[&"bystander", "What do you want from them?"], [&"inquisitor", "Names. Then more names."]]},
	{"when": &"at_door", "kind": &"react", "say": [[&"inquisitor", "Open in Halcyon's name!"]]},
	{"when": &"at_door", "kind": &"react", "say": [[&"inquisitor", "Knock, knock. The Temple."]]},
	{"when": &"at_door", "kind": &"react", "say": [[&"inquisitor", "I smell a candle. Just blown out."]]},
	{"when": &"watch", "kind": &"stage", "say": [[&"guard", "Who are we looking for?"], [&"guard2", "People who look afraid."], [&"guard", "That's everyone."]]},
	{"when": &"watch", "kind": &"stage", "say": [[&"guard", "What did they do?"], [&"guard2", "They prayed."], [&"guard", "And?"], [&"guard2", "To somebody else."]]},

	# --- Out of the door, and walking ---------------------------------------------------------------------------------------------------------------------
	{"when": &"slip_out", "kind": &"react", "say": [[&"lamp", "Out. Stay behind me. Don't run."], [&"believer", "I want to run."]]},
	{"when": &"slip_out", "kind": &"react", "say": [[&"believer", "I forgot to lock the door."], [&"lamp", "Leave it."]]},
	{"when": &"walking", "kind": &"stage", "say": [[&"believer", "What do we say if they stop us?"], [&"lamp", "That we're lost."], [&"believer", "We are."]]},
	{"when": &"walking", "kind": &"stage", "say": [[&"believer", "Is it with us?"], [&"lamp", "It must be. We're still walking."]]},
	{"when": &"walking", "kind": &"stage", "set": &"b", "needs": [&"watch"], "not": [&"broken"], "say": [[&"lamp", "Don't look at the soldiers."], [&"believer", "They're looking at me."], [&"lamp", "Then smile."]]},
	{"when": &"walking", "kind": &"stage", "set": &"b", "say": [[&"believer", "I've never been outside the walls."], [&"lamp", "It's the same. With more grass."]]},
	{"when": &"walking", "kind": &"stage", "set": &"street", "say": [[&"bystander", "A walk? Now?"], [&"lamp", "Fresh air. For the cousins."]]},
	{"when": &"walking", "kind": &"stage", "set": &"street", "say": [[&"bystander", "Go. I never saw you."], [&"believer", "Bless you."], [&"bystander", "Please don't."]]},
	{"when": &"hurry", "kind": &"react", "say": [[&"lamp", "Nobody is looking. Run!"]]},

	{"when": &"trail", "kind": &"react", "say": [[&"inquisitor", "Warm beds. They just left."]]},
	{"when": &"trail", "kind": &"react", "say": [[&"inquisitor", "Three cups on the table. After them!"]]},

	# --- Seized, freed, taken --------------------------------------------------------------------------------------------------------------------------------
	{"when": &"seized", "kind": &"react", "say": [[&"captor", "You. Whose name do you whisper?"], [&"caught", "Not yours.", {"mood": &"fear"}]]},
	{"when": &"seized", "kind": &"react", "say": [[&"caught", "Tell them I was brave!", {"mood": &"fear"}]]},
	{"when": &"seized", "kind": &"stage", "set": &"march", "say": [[&"captor", "Say you're sorry and it goes faster."], [&"caught", "I'm sorry for you."]]},
	{"when": &"seized", "kind": &"stage", "set": &"march", "say": [[&"caught", "Are you listening? Please be listening.", {"mood": &"faith"}]]},
	{"when": &"after_seized", "kind": &"react", "not": [&"seized", &"taken", &"dead"], "say": [[&"freed", "They let go of me. Why?"]]},
	{"when": &"after_seized", "kind": &"react", "not": [&"seized", &"taken", &"dead"], "say": [[&"freed", "I prayed and it worked. It worked!"]]},
	{"when": &"taken", "kind": &"react", "say": [[&"believer", "They have one of us.", {"mood": &"sorrow"}], [&"lamp", "Keep walking. Cry later."]]},
	{"when": &"dead", "kind": &"react", "say": [[&"believer", "We can't just leave them there.", {"mood": &"sorrow"}], [&"lamp", "We have to.", {"mood": &"sorrow"}]]},
	{"when": &"one_out", "kind": &"react", "say": [[&"believer", "Somebody got out!"], [&"lamp", "Don't cheer. Walk."]]},

	# --- The other side ------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"one_inquisitor", "kind": &"react", "say": [[&"inquisitor", "Where is my partner?", {"mood": &"worry"}]]},
	{"when": &"one_inquisitor", "kind": &"react", "say": [[&"inquisitor", "I'll search alone. It's fine. It's fine.", {"mood": &"fear"}]]},
	{"when": &"relief", "kind": &"react", "say": [[&"newcomer", "The Temple sent me. What did I miss?"]]},
	{"when": &"broken", "kind": &"react", "say": [[&"bystander", "Nobody stands at the gates now."], [&"bystander2", "Who watches us now?"]]},
	{"when": &"danger", "kind": &"react", "say": [[&"inquisitor", "Witchcraft! I knew it!", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"home", "Was that for us, or at us?", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"home", "They know its name now."], [&"home", "We knew it first.", {"mood": &"faith"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"inquisitor", "It's real. Oh no. It's real.", {"mood": &"fear"}]]},

	# --- After the win --------------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "say": [[&"bystander", "Somebody left in a hurry."], [&"bystander2", "They left nice plates."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"bystander", "The cousins moved out."], [&"bystander2", "I never believed they were cousins."]]},

	# --- The last line ----------------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"end_faithful_lost", "kind": &"last", "say": [[&"witness", "They only wanted to pray.", {"mood": &"sorrow"}]], "anywhere": true},
	{"when": &"end_faithful_lost", "kind": &"last", "say": [[&"inquisitor", "That's enough. The rest will talk."]]},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"inquisitor", "Enough. We begin again tomorrow."]]},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"witness", "They'll be back. They always are.", {"mood": &"worry"}]], "anywhere": true},

	# --- Between the moments --------------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"inside", "kind": &"quiet", "say": [[&"home", "Shh. Boots."]]},
	{"when": &"inside", "kind": &"quiet", "say": [[&"home", "Hold my hand. Not so hard."]]},
	{"when": &"inside", "kind": &"quiet", "say": [[&"home", "Whisper it once more."]]},
	{"when": &"walking", "kind": &"quiet", "say": [[&"lamp", "Slowly. Like a Sunday."]]},
	{"when": &"walking", "kind": &"quiet", "say": [[&"believer", "Don't trip. Don't trip."]]},
	{"when": &"search", "kind": &"quiet", "say": [[&"inquisitor", "Everybody hides something."]]},
	{"when": &"watch", "kind": &"quiet", "say": [[&"guard", "I hope they're quick."]]},
]
