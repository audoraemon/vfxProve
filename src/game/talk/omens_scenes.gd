class_name OmensScenes
extends RefCounted
## The words the people of The Three Omens say, and nothing else (Mission Talk). Three crowds listen to a sermon: the priests explain every wonder
## away, and the people nod, get hungry, and one crowd after another sees something nobody can explain. How a row is written: SceneText. Every
## line must be true when it is said, whatever the sign was, gives no hint and no secret, and is at most 42 letters long. The moments are
## OmensDirector.TALK_MOMENTS and what MissionTalk adds to them.

const ROWS: Array = [
	# --- The sermon ---------------------------------------------------------------------------------------------------------------
	{"when": &"sermon", "kind": &"stage", "set": &"signs", "say": [[&"priest", "Signs are for fools."], [&"people", "And if I see one?"],
		[&"priest", "Then we know what you are."]]},
	{"when": &"sermon", "kind": &"stage", "set": &"signs", "say": [[&"priest", "If you see a wonder, close your eyes."], [&"people", "And then?"],
		[&"priest", "Then there is no wonder."]]},
	{"when": &"sermon", "kind": &"stage", "set": &"light", "say": [[&"priest", "One light. Say it with me."], [&"people", "One light."],
		[&"people2", "One lunch. I'm hungry."]]},
	{"when": &"sermon", "kind": &"stage", "set": &"light", "say": [[&"priest", "Halcyon sees every one of you."], [&"people", "Even behind the barn?"],
		[&"priest", "Above all behind the barn."]]},
	{"when": &"sermon", "kind": &"stage", "set": &"long", "say": [[&"people", "How long does he talk?"], [&"people2", "Until we agree."],
		[&"people", "I agreed at the start."]]},
	{"when": &"sermon", "kind": &"stage", "set": &"long", "say": [[&"people", "What did he say?"], [&"people2", "Same as last week."],
		[&"people", "I wasn't here last week."], [&"people2", "You missed nothing."]]},
	{"when": &"sermon", "kind": &"stage", "set": &"roof", "say": [[&"priest", "Who keeps the storm from your roof?"], [&"people", "The roofer?"],
		[&"priest", "Halcyon!"]]},
	{"when": &"sermon", "kind": &"stage", "set": &"roof", "say": [[&"priest", "Who fills your cup?"], [&"people", "My sister."],
		[&"priest", "Halcyon fills your cup."], [&"people", "She won't like that."]]},
	{"when": &"sermon", "kind": &"stage", "set": &"feet", "say": [[&"people", "My feet believe him already."], [&"people2", "And the rest of you?"],
		[&"people", "The rest of me wants a chair."]]},
	{"when": &"sermon", "kind": &"stage", "set": &"feet", "say": [[&"people", "Is it a sin to sit down?"], [&"people2", "Only if he sees you."]]},
	{"when": &"sermon", "kind": &"stage", "set": &"doubt", "say": [[&"people", "I prayed to Halcyon for my mother.", {"mood": &"worry"}],
		[&"people2", "Did he hear you?"], [&"people", "She was buried in spring.", {"mood": &"sorrow"}]]},
	{"when": &"sermon", "kind": &"stage", "set": &"doubt", "say": [[&"people", "If he's so sure, why does he shout?", {"mood": &"worry"}],
		[&"people2", "Keep nodding.", {"mood": &"worry"}]]},
	{"when": &"sermon", "kind": &"stage", "set": &"wife", "say": [[&"people", "They say I never listen."], [&"people2", "Who says that?"],
		[&"people", "I don't know. I wasn't listening."]]},
	{"when": &"sermon", "kind": &"stage", "set": &"wife", "say": [[&"people", "I like the part with the light."], [&"people2", "It's all the part with the light."]]},
	{"when": &"sermon", "kind": &"stage", "set": &"sky", "not": [&"known"], "say": [[&"priest", "The sky is empty. Look at it."], [&"people", "You said not to look up."],
		[&"priest", "Look at it once."]]},
	{"when": &"sermon", "kind": &"stage", "set": &"sky", "not": [&"known"], "say": [[&"priest", "There is nothing up there but light."], [&"people", "And birds."],
		[&"priest", "And birds."]]},

	{"when": &"late", "kind": &"stage", "say": [[&"priest", "I am nearly done. Stay a little."]]},
	{"when": &"late", "kind": &"stage", "say": [[&"people", "Is that the end?"], [&"people2", "He's breathing in. It's not the end."]]},

	# --- A priest explains a sign (five seconds): the second time he is less sure -------------------------------------------------
	{"when": &"explain", "kind": &"react", "not": [&"was_after_explain"], "say": [[&"explainer", "That was the weather. Only the weather."]]},
	{"when": &"explain", "kind": &"react", "not": [&"was_after_explain"], "say": [[&"explainer", "Nobody saw anything."], [&"people", "I did."]]},
	{"when": &"explain", "kind": &"react", "not": [&"was_after_explain"], "say": [[&"explainer", "I can explain. One moment."]]},
	{"when": &"again_explain", "kind": &"react", "say": [[&"explainer", "Again? No. Not again. It's nothing."]]},
	{"when": &"again_explain", "kind": &"react", "say": [[&"explainer", "Eyes on me! On me!", {"mood": &"anger"}]]},
	{"when": &"again_explain", "kind": &"react", "say": [[&"explainer", "Marsh gas. It was marsh gas."]]},

	# --- A crowd believes ------------------------------------------------------------------------------------------------------------
	{"when": &"first", "kind": &"react", "say": [[&"believer", "Did you see it?"], [&"believer2", "I saw it. We all saw it."]]},
	{"when": &"first", "kind": &"react", "say": [[&"believer", "That was not Halcyon."], [&"believer2", "Then who was it?"], [&"believer", "Somebody who looks at us."]]},
	{"when": &"first", "kind": &"react", "set": &"beaten", "say": [[&"beaten", "It was a trick! Listen to me!"], [&"believer", "We are done listening."]]},
	{"when": &"first", "kind": &"react", "set": &"beaten", "say": [[&"beaten", "You saw nothing!"], [&"believer", "You had your back to it."]]},
	{"when": &"second", "kind": &"react", "say": [[&"believer", "I came here to nod."], [&"believer2", "And now?"], [&"believer", "Now I'm shaking."]]},
	{"when": &"second", "kind": &"react", "say": [[&"believer", "He told us to close our eyes."], [&"believer2", "I'm glad I peeked."]]},
	{"when": &"second", "kind": &"react", "set": &"beaten", "say": [[&"beaten", "Halcyon, say something. Please.", {"mood": &"fear"}]]},
	{"when": &"second", "kind": &"react", "set": &"beaten", "say": [[&"beaten", "I have no explanation.", {"mood": &"fear"}], [&"believer", "We have one."]]},

	{"when": &"first", "kind": &"stage", "set": &"after", "say": [[&"believer", "Do we still have to stand here?"], [&"believer2", "I don't want to leave."]]},
	{"when": &"first", "kind": &"stage", "set": &"after", "say": [[&"believer", "Who do we tell?"], [&"believer2", "Everyone. No. Nobody. Everyone."]]},
	{"when": &"first", "kind": &"stage", "set": &"rest", "say": [[&"priest", "Another crowd has lost its head."], [&"people", "How?"], [&"priest", "They looked."]]},
	{"when": &"first", "kind": &"stage", "set": &"rest", "say": [[&"people", "I hear the others saw something."], [&"people2", "What was it?"],
		[&"people", "Nobody can say it twice the same."]]},
	{"when": &"second", "kind": &"stage", "set": &"after", "say": [[&"believer", "My hands are still shaking."], [&"believer2", "Good. So are mine."]]},
	{"when": &"second", "kind": &"stage", "set": &"after", "say": [[&"believer", "I feel very small."], [&"believer2", "I feel seen."]]},
	{"when": &"second", "kind": &"stage", "set": &"rest", "say": [[&"priest", "You are the last with any sense."], [&"people", "Why us?"],
		[&"priest", "Do not ask. Stand there."]]},
	{"when": &"second", "kind": &"stage", "set": &"rest", "say": [[&"people", "Are we the only ones left?"], [&"people2", "Left of what?"],
		[&"people", "I don't know. It feels like that."]]},

	# --- The priest is not there, or not himself -----------------------------------------------------------------------------------------
	{"when": &"no_priest", "kind": &"react", "say": [[&"flock", "He stopped in the middle."], [&"flock2", "In the middle of what?"],
		[&"flock", "I wasn't listening."]]},
	{"when": &"no_priest", "kind": &"react", "say": [[&"flock", "Who finishes the sermon now?"], [&"flock2", "Maybe that was the end."]]},
	{"when": &"no_priest", "kind": &"stage", "set": &"wait", "say": [[&"flock", "Can we go home?"], [&"flock2", "Nobody said so."], [&"flock", "Nobody is here to say so."]]},
	{"when": &"priest_lost", "kind": &"react", "say": [[&"flock", "What is wrong with him?"], [&"flock2", "Maybe it's part of the sermon."]]},
	{"when": &"priest_lost", "kind": &"react", "say": [[&"flock", "Has he forgotten his words?"], [&"flock2", "He has forgotten us."]]},
	{"when": &"coming", "kind": &"react", "not": [&"tolled"], "say": [[&"newpriest", "I can't read his notes."]]},
	{"when": &"coming", "kind": &"react", "not": [&"tolled"], "say": [[&"newpriest", "I only light the candles. Why me?"]]},
	{"when": &"coming", "kind": &"react", "needs": [&"tolled"], "say": [[&"newpriest", "Talk louder than the bell, they said."]]},
	{"when": &"two_priests", "kind": &"stage", "say": [[&"priest", "One light!"], [&"priest2", "One light!"], [&"people", "We heard it the first time."]]},
	{"when": &"two_priests", "kind": &"stage", "say": [[&"people", "Now there are two of them."], [&"people2", "Do they take turns?"], [&"people", "I hope not."]]},
	{"when": &"alone", "kind": &"react", "say": [[&"lonely", "Come back! I am not finished!"]]},
	{"when": &"alone", "kind": &"react", "say": [[&"lonely", "I have preached to fewer than this."]]},
	{"when": &"judged", "kind": &"react", "say": [[&"shocked", "They did nothing! You all saw it!"]]},
	{"when": &"judged", "kind": &"react", "say": [[&"shocked", "Is that how the guard works now?"]]},

	# --- The town around it --------------------------------------------------------------------------------------------------------------
	{"when": &"danger", "kind": &"react", "needs": [&"sermon"], "say": [[&"people", "What was that?!", {"mood": &"fear"}], [&"priest", "The sermon goes on!"]]},
	{"when": &"danger", "kind": &"react", "needs": [&"sermon"], "say": [[&"people", "Did he do that?", {"mood": &"fear"}], [&"people2", "He looks as scared as you.", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"people", "He said there is only one.", {"mood": &"fear"}], [&"people2", "I counted two.", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"priest", "Do not name it! It has no name!", {"mood": &"fear"}], [&"people", "You're the one shouting."]]},
	{"when": &"tolled", "kind": &"react", "say": [[&"priest", "The bell! Stay where you are!", {"mood": &"worry"}], [&"people", "Is that an order or a sermon?"]]},

	# --- After the win --------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "say": [[&"believer", "What do we do now?"], [&"believer2", "Whatever it asks."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"believer", "I want to tell my mother."], [&"believer2", "What will you say?"], [&"believer", "That she was right to be afraid."]]},
	{"when": &"won", "kind": &"stage", "set": &"beaten", "say": [[&"beaten", "I told them not to look up."]]},
	{"when": &"won", "kind": &"stage", "set": &"beaten", "say": [[&"beaten", "Who do I preach to now?"], [&"believer", "Try listening."]]},

	# --- The last line of a lost day -------------------------------------------------------------------------------------------------------
	{"when": &"end_sermon", "kind": &"last", "say": [[&"priest", "And that is all. Go home."]]},
	{"when": &"end_sermon", "kind": &"last", "not": [&"was_first"], "say": [[&"people", "He's done. Nothing happened."]]},
	{"when": &"end_sermon", "kind": &"last", "needs": [&"was_first"], "say": [[&"people", "Now I'll go and ask the others."]]},
	{"when": &"end_sermon", "kind": &"last", "say": [[&"witness", "The sermon is over. Let's go home."]], "anywhere": true},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"people", "I'm going home. He can talk alone."]]},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"witness", "We still don't agree about the sky."]], "anywhere": true},

	# --- Between the moments ---------------------------------------------------------------------------------------------------------------
	{"when": &"sermon", "kind": &"quiet", "say": [[&"priest", "They nod. Do they listen?"]]},
	{"when": &"sermon", "kind": &"quiet", "say": [[&"priest", "Say it again. Slower."]]},
	{"when": &"sermon", "kind": &"quiet", "say": [[&"priest", "Halcyon is watching. So am I."]]},
	{"when": &"sermon", "kind": &"quiet", "say": [[&"people", "I came for bread."], [&"people2", "And got a sermon."]]},
	{"when": &"sermon", "kind": &"quiet", "say": [[&"people", "Nod when he looks at you."], [&"people2", "I am nodding."]]},
	{"when": &"sermon", "kind": &"quiet", "say": [[&"people", "He has a good voice."], [&"people2", "He has a long voice."]]},
	{"when": &"sermon", "kind": &"quiet", "say": [[&"people", "Who's minding your shop?"], [&"people2", "Halcyon, he says."]]},
	{"when": &"sermon", "kind": &"quiet", "say": [[&"people", "Is he looking at me?"], [&"people2", "He's looking at everyone."], [&"people", "That's worse."]]},
	{"when": &"sermon", "kind": &"quiet", "say": [[&"people", "Did you bring a coin for the plate?"], [&"people2", "I brought a button."]]},
	{"when": &"first", "kind": &"quiet", "won": true, "say": [[&"believer", "I keep looking up."], [&"believer2", "I can't look down."]]},
	{"when": &"first", "kind": &"quiet", "won": true, "say": [[&"believer", "Nobody will believe us."], [&"believer2", "We believe us."]]},
	{"when": &"first", "kind": &"quiet", "won": true, "say": [[&"believer", "I'm not scared."], [&"believer2", "You're holding my hand."]]},
	{"when": &"second", "kind": &"quiet", "won": true, "say": [[&"believer", "It was real. It was real."]]},
	{"when": &"first", "kind": &"quiet", "won": true, "say": [[&"beaten", "I had notes. I had such good notes."]]},
]
