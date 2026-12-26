class_name HarvestScenes
extends RefCounted
## The words the people of The Broken Harvest say, and nothing else (Mission Talk). The crown's grain leaves the town load by load: the carters
## haul it hungry, the watchmen guard what they may not eat. How a row is written: SceneText. Carters and watchmen are townsfolk, men and women,
## so nobody says "he" or "she"; they walk, no cart is drawn, so nobody names one; a granary can be spoiled and still stand, so nobody says it
## is gone; there are three or four of them. Who speaks of an event is the watch it befell: `sooty` (its granary burns or was just put out),
## `smoked` (its granary burnt down), `rotwatch` and `rotcarter`, `lonely` (one left on guard), `waiter` (no carter lives). The moments are
## HarvestBoardDirector.TALK_MOMENTS and what MissionTalk adds to them.

const ROWS: Array = [
	# --- At the granary door -----------------------------------------------------------------------------------------------------------
	{"when": &"loading", "kind": &"stage", "say": [[&"keeper", "You load until it's empty."], [&"carter", "And then what do we eat?"]]},
	{"when": &"loading", "kind": &"stage", "say": [[&"keeper", "Don't spill any."], [&"carter", "I'd eat what I spill."], [&"keeper", "That's why."]]},
	{"when": &"loading", "kind": &"stage", "set": &"b", "say": [[&"carter", "Lift with me."], [&"keeper", "I'm only here to look."]]},
	{"when": &"loading", "kind": &"stage", "set": &"b", "say": [[&"carter", "This one is light."], [&"keeper", "Mice."], [&"carter", "Mice eat better than us."]]},
	{"when": &"loading", "kind": &"stage", "set": &"c", "not": [&"new_carter"], "say": [[&"carter", "I grew this. My own field."], [&"keeper", "Then you know where it goes."]]},
	{"when": &"loading", "kind": &"stage", "set": &"c", "not": [&"new_carter"], "say": [[&"keeper", "Name?"], [&"carter", "You ask me every time."], [&"keeper", "It's on the list."]]},

	{"when": &"watch", "kind": &"stage", "say": [[&"keeper", "I can smell bread in there."], [&"keeper2", "It's grain."], [&"keeper", "I'm hungry, not stupid."]]},
	{"when": &"watch", "kind": &"stage", "say": [[&"keeper", "What if we took one sack?"], [&"keeper2", "They count them."], [&"keeper", "Who counts them?"], [&"keeper2", "We do."]]},
	{"when": &"watch", "kind": &"stage", "set": &"b", "say": [[&"bystander", "One cup. For my mother."], [&"keeper", "I can't."], [&"bystander", "You can. You won't."]]},
	{"when": &"watch", "kind": &"stage", "set": &"b", "say": [[&"bystander", "Is that ours?"], [&"keeper", "It was."]]},
	{"when": &"watch", "kind": &"stage", "set": &"c", "say": [[&"keeper", "Did you hear that?"], [&"keeper2", "That was my stomach."]]},
	{"when": &"watch", "kind": &"stage", "set": &"c", "say": [[&"keeper", "Guarding bread. I wanted dragons."], [&"keeper2", "Bread is safer."]]},

	# --- On the road -----------------------------------------------------------------------------------------------------------------------
	{"when": &"haul", "kind": &"stage", "say": [[&"hauler", "A whole winter. On my back."]]},
	{"when": &"haul", "kind": &"stage", "say": [[&"hauler", "Don't look at it. Don't look at me."]]},
	{"when": &"haul", "kind": &"stage", "set": &"street", "say": [[&"bystander", "Where does it all go?"], [&"hauler", "Uphill. It always goes uphill."]]},
	{"when": &"haul", "kind": &"stage", "set": &"street", "say": [[&"bystander", "Leave us one sack!"], [&"hauler", "They'd take my hand for it."]]},
	{"when": &"haul", "kind": &"stage", "set": &"street2", "say": [[&"bystander", "My children are watching you go."], [&"hauler", "So are mine."]]},
	{"when": &"haul", "kind": &"stage", "set": &"street2", "say": [[&"bystander", "The crown can't eat all that."], [&"hauler", "It has horses."]]},
	{"when": &"haul", "kind": &"stage", "set": &"self", "say": [[&"hauler", "If I dropped a sack, nobody would cry."]]},
	{"when": &"back", "kind": &"stage", "say": [[&"returner", "Empty hands. Best part of the job."]]},
	{"when": &"back", "kind": &"stage", "say": [[&"returner", "They didn't even say thank you."]]},
	{"when": &"back", "kind": &"stage", "say": [[&"returner", "There's cake on the table up there."]]},
	{"when": &"half_fed", "kind": &"react", "say": [[&"bystander", "They have half of it already.", {"mood": &"worry"}], [&"bystander2", "Half of what?"], [&"bystander", "Of us."]]},

	# --- What the player does ---------------------------------------------------------------------------------------------------------------
	{"when": &"fire", "kind": &"react", "say": [[&"sooty", "Fire! Fire at the granary!", {"mood": &"fear"}]]},
	{"when": &"fire", "kind": &"react", "say": [[&"sooty", "The roof! Get the water!", {"mood": &"fear"}]]},
	{"when": &"fire", "kind": &"react", "set": &"street", "say": [[&"bystander", "The grain is burning!", {"mood": &"fear"}], [&"bystander2", "It smells like bread.", {"mood": &"sorrow"}]]},
	{"when": &"after_fire", "kind": &"react", "say": [[&"sooty", "It's out. It's out."], [&"sooty2", "My eyebrows went with it."]]},
	{"when": &"after_fire", "kind": &"react", "say": [[&"sooty", "Who left a candle in there?", {"mood": &"worry"}], [&"sooty2", "Nobody goes in there.", {"mood": &"worry"}]]},
	{"when": &"rot", "kind": &"react", "say": [[&"rotwatch", "What is that smell?", {"mood": &"worry"}]]},
	{"when": &"rot", "kind": &"react", "say": [[&"rotcarter", "It's moving. The grain is moving.", {"mood": &"fear"}]]},
	{"when": &"spoiled", "kind": &"react", "won": true, "say": [[&"jobless", "What do we guard now?"], [&"jobless2", "Our jobs."]]},
	{"when": &"spoiled", "kind": &"react", "won": true, "say": [[&"jobless", "All that grain. Not one loaf."], [&"jobless2", "Not for us, anyway."]]},
	{"when": &"spoiled", "kind": &"react", "won": true, "say": [[&"jobless", "I was guarding that."]]},
	{"when": &"burnt", "kind": &"react", "won": true, "say": [[&"smoked", "A whole winter, gone to smoke."], [&"smoked2", "It smells like breakfast."]]},
	{"when": &"spoiled", "kind": &"react", "set": &"street", "won": true, "say": [[&"bystander", "The crown won't get that one.", {"mood": &"worry"}],
		[&"bystander2", "And we get none.", {"mood": &"sorrow"}]]},
	{"when": &"spoiled", "kind": &"react", "set": &"street", "won": true, "say": [[&"bystander", "Better nobody has it than them."], [&"bystander2", "Say that again in winter.", {"mood": &"worry"}]]},
	{"when": &"spoiled_twice", "kind": &"react", "won": true, "say": [[&"keeper", "First theirs, then ours?", {"mood": &"worry"}], [&"keeper2", "Stand closer to the door.", {"mood": &"worry"}]]},
	{"when": &"spoiled_twice", "kind": &"react", "won": true, "say": [[&"hauler", "Another one. And I'm still walking.", {"mood": &"worry"}]]},
	{"when": &"no_carter", "kind": &"react", "say": [[&"waiter", "Who hauls it now?", {"mood": &"worry"}], [&"waiter2", "Don't look at me."]]},
	{"when": &"no_carter", "kind": &"react", "say": [[&"waiter", "We have no carter. What now?", {"mood": &"worry"}]]},
	{"when": &"new_carter", "kind": &"react", "say": [[&"newcarter", "They said it pays well."], [&"keeper", "Did they say why?"]]},
	{"when": &"new_carter", "kind": &"react", "say": [[&"newcarter", "I've never carried grain before."]]},
	{"when": &"one_keeper", "kind": &"react", "say": [[&"lonely", "I don't like standing here alone.", {"mood": &"fear"}]]},
	{"when": &"one_keeper", "kind": &"react", "say": [[&"lonely", "Hello? Is anybody coming?", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"keeper", "Was that near the grain?", {"mood": &"fear"}], [&"keeper2", "It was near enough.", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"keeper", "Can it smell the grain too?", {"mood": &"fear"}], [&"keeper2", "Ask it. I'll stand here.", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "set": &"street", "say": [[&"bystander", "Is it hungry?", {"mood": &"fear"}], [&"bystander2", "Then that makes two of us.", {"mood": &"worry"}]]},

	# --- After the win ----------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "say": [[&"keeper", "The crown won't be fed."], [&"keeper2", "Neither will we."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"keeper", "Do we still guard the rest?"], [&"keeper2", "Until somebody says no."]]},
	{"when": &"won", "kind": &"stage", "set": &"road", "say": [[&"hauler", "I'll just keep walking. Nobody told me."]]},
	{"when": &"won", "kind": &"stage", "set": &"street", "say": [[&"bystander", "Not enough for the crown."], [&"bystander2", "Can we sweep the floor?"]]},

	# --- The last line of a lost night --------------------------------------------------------------------------------------------------------------
	{"when": &"end_fed", "kind": &"last", "say": [[&"witness", "That's the last we needed. Shut the gate."]]},
	{"when": &"end_fed", "kind": &"last", "say": [[&"keeper", "There goes our winter.", {"mood": &"sorrow"}]]},
	{"when": &"end_fed", "kind": &"last", "say": [[&"witness", "They have what they came for.", {"mood": &"sorrow"}]], "anywhere": true},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"keeper", "And after all that, I still smell bread."]]},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"witness", "They'll come back for the rest.", {"mood": &"worry"}]], "anywhere": true},

	# --- Between the moments ----------------------------------------------------------------------------------------------------------------------------
	{"when": &"watch", "kind": &"quiet", "say": [[&"keeper", "Don't think about soup."]]},
	{"when": &"watch", "kind": &"quiet", "say": [[&"keeper", "I count the boards. Forty."]]},
	{"when": &"watch", "kind": &"quiet", "say": [[&"keeper", "Your turn to look left."], [&"keeper2", "I looked left yesterday."]]},
	{"when": &"watch", "kind": &"quiet", "needs": [&"night"], "say": [[&"keeper", "Are you asleep?"], [&"keeper2", "Not any more."]]},
	{"when": &"loading", "kind": &"quiet", "say": [[&"carter", "One more. One more. One more."]]},
	{"when": &"loading", "kind": &"quiet", "not": [&"new_carter"], "say": [[&"carter", "My hands know the weight."]]},
	{"when": &"haul", "kind": &"quiet", "say": [[&"hauler", "Left foot. Right foot. Don't eat it."]]},
	{"when": &"haul", "kind": &"quiet", "say": [[&"hauler", "Mind the stones."]]},
	{"when": &"haul", "kind": &"quiet", "say": [[&"hauler", "I dream about this road."]]},
	{"when": &"back", "kind": &"quiet", "say": [[&"returner", "Down is easier."]]},
]
