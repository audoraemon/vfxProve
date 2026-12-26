class_name PrayersScenes
extends RefCounted
## The words the people of First Prayers say, and nothing else (Mission Talk). The poor are waiting for somebody to answer; two Faithful watch the
## shrine, and zealous brothers keep the frightened ones for the Temple. How a row is written: SceneText. Everyone here is a man or a woman, so
## nobody says "he" or "she"; one who is answered need not have seen a sign; nobody says how to answer one or how to turn a guard's eyes. The
## moments are PrayersBoardDirector.TALK_MOMENTS and what MissionTalk adds to them.

const ROWS: Array = [
	# --- The poor, waiting ------------------------------------------------------------------------------------------------------------------
	{"when": &"need", "kind": &"stage", "say": [[&"doubter", "If somebody up there hears me, cough."]]},
	{"when": &"need", "kind": &"stage", "say": [[&"doubter", "Halcyon has a gold roof. Mine has a hole."]]},
	{"when": &"need", "kind": &"stage", "say": [[&"doubter", "I asked the Temple for bread."], [&"bystander", "And?"], [&"doubter", "They gave me a song."]]},
	{"when": &"need", "kind": &"stage", "set": &"b", "say": [[&"doubter", "I'll believe it when I see it."], [&"bystander", "See what?"],
		[&"doubter", "That's the trouble."]]},
	{"when": &"need", "kind": &"stage", "set": &"b", "say": [[&"doubter", "My children asked who helps us."], [&"bystander", "What did you say?"],
		[&"doubter", "Eat your soup."]]},
	{"when": &"need", "kind": &"stage", "set": &"b", "not": [&"answered", &"first"], "say": [[&"doubter", "Nobody answers people like us."]]},

	{"when": &"kept", "kind": &"stage", "say": [[&"brother", "Say the prayer again."], [&"afraid", "I said it twice."], [&"brother", "You said it quietly."]]},
	{"when": &"kept", "kind": &"stage", "say": [[&"afraid", "Can I go home?"], [&"brother", "After the Temple."], [&"afraid", "You said that yesterday."]]},
	{"when": &"kept", "kind": &"stage", "set": &"b", "say": [[&"afraid", "My mother prayed at the old well."], [&"brother", "Your mother was wrong."],
		[&"afraid", "She was happy."]]},
	{"when": &"kept", "kind": &"stage", "set": &"b", "say": [[&"brother", "The Temple will make you strong."], [&"afraid", "I only wanted to be warm."]]},
	{"when": &"led", "kind": &"react", "say": [[&"brother", "Come. The priests are waiting for you."], [&"afraid", "I'm not ready."]]},
	{"when": &"led", "kind": &"react", "say": [[&"afraid", "Where are we going?"], [&"brother", "You know where."]]},
	{"when": &"led", "kind": &"stage", "set": &"way", "say": [[&"afraid", "Is it cold in the Temple?"], [&"brother", "Only at first."]]},
	{"when": &"taken", "kind": &"react", "say": [[&"brother", "One more soul for the Temple."]]},
	{"when": &"taken", "kind": &"react", "say": [[&"doubter", "They took one of us to the Temple.", {"mood": &"sorrow"}]]},

	# --- Those who watch ------------------------------------------------------------------------------------------------------------------------
	{"when": &"guard", "kind": &"stage", "not": [&"below", &"first"], "say": [[&"guard", "Nobody prays down there any more."], [&"guard2", "Then why are we here?"]]},
	{"when": &"guard", "kind": &"stage", "say": [[&"guard", "Halcyon told me to stand here."], [&"guard2", "He told you?"], [&"guard", "A priest told me."]]},
	{"when": &"guard", "kind": &"stage", "set": &"b", "say": [[&"guard", "What's down there?"], [&"guard2", "Old candles."], [&"guard", "Is that all?"],
		[&"guard2", "Old hopes."]]},
	{"when": &"guard", "kind": &"stage", "set": &"b", "say": [[&"bystander", "Is there something to see?"], [&"guard", "No. That's why I'm watching it."]]},
	{"when": &"look", "kind": &"react", "say": [[&"looker", "What in Halcyon's name is that?"]]},
	{"when": &"look", "kind": &"react", "say": [[&"looker", "Do you see that? Tell me you see that."]]},
	{"when": &"dreamt", "kind": &"stage", "say": [[&"dreamer", "What was I doing?"], [&"guard", "We're watching."], [&"dreamer", "Watching what?"]]},
	{"when": &"dreamt", "kind": &"stage", "say": [[&"dreamer", "I came here for something."]]},
	{"when": &"patrol", "kind": &"stage", "say": [[&"patrol", "The poor are quiet here."], [&"patrol2", "They have no bread to shout with."]]},
	{"when": &"patrol", "kind": &"stage", "say": [[&"patrol", "Do you smell candles?"], [&"patrol2", "I smell you."]]},
	{"when": &"patrol", "kind": &"stage", "set": &"b", "not": [&"torn"], "say": [[&"patrol", "Would you tell, if you saw them pray?"], [&"patrol2", "Wouldn't you?"]]},

	# --- The hidden shrine (Tier 2) ------------------------------------------------------------------------------------------------------------------
	{"when": &"raising", "kind": &"stage", "say": [[&"keeper", "Nobody looks twice at me. Good."]]},
	{"when": &"raising", "kind": &"stage", "say": [[&"keeper", "My back was not made for holy work."]]},
	{"when": &"raised", "kind": &"react", "say": [[&"keeper", "There. It's not straight. It will do."]]},
	{"when": &"raised", "kind": &"react", "say": [[&"keeper", "A small house for somebody big."]]},
	{"when": &"torn", "kind": &"react", "say": [[&"patrol", "They had a shrine down there."], [&"patrol2", "Had?"]]},
	{"when": &"torn", "kind": &"react", "say": [[&"keeper", "Stones can be put back.", {"mood": &"sorrow"}]]},

	# --- One is answered ------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"answered", "kind": &"react", "say": [[&"comer", "Now. It has to be now."]]},
	{"when": &"answered", "kind": &"react", "say": [[&"comer", "I'm going. Don't ask me where."]]},
	{"when": &"answered", "kind": &"react", "say": [[&"comer", "My feet know the way. How?"]]},
	{"when": &"waits", "kind": &"stage", "say": [[&"comer", "Not yet. Wait. Not yet."]]},
	{"when": &"waits", "kind": &"stage", "say": [[&"comer", "I've waited all my life. I can wait."]]},
	{"when": &"waits", "kind": &"stage", "say": [[&"comer", "Look like you're doing nothing. Good."]]},
	{"when": &"below", "kind": &"stage", "say": [[&"below", "Hello? It's me. I don't know the words."]]},
	{"when": &"below", "kind": &"stage", "say": [[&"below", "I brought nothing. I have nothing."]]},
	{"when": &"below", "kind": &"stage", "say": [[&"below", "It's dark. Why am I not afraid?"]]},
	{"when": &"below", "kind": &"stage", "set": &"b", "say": [[&"below", "For my mother. For my children. For bread."]]},
	{"when": &"below", "kind": &"stage", "set": &"b", "say": [[&"below", "Are you there? You are. You are there."]]},
	{"when": &"first", "kind": &"react", "say": [[&"believer", "I'm still poor. But somebody knows it."]]},
	{"when": &"first", "kind": &"react", "say": [[&"believer", "It heard me. All of it."]]},
	{"when": &"first", "kind": &"stage", "set": &"after", "say": [[&"bystander", "Where have you been?"], [&"believer", "Somewhere quiet."]]},
	{"when": &"second", "kind": &"react", "say": [[&"believer", "There are two of us now."]]},
	{"when": &"second", "kind": &"stage", "set": &"after", "say": [[&"believer", "Did it speak to you too?"], [&"believer2", "Not with words."]]},

	# --- Somebody runs to tell ------------------------------------------------------------------------------------------------------------------------------
	{"when": &"report", "kind": &"react", "say": [[&"runner", "I saw them! The Temple must know!"]]},
	{"when": &"report", "kind": &"react", "say": [[&"bystander", "What's the hurry?"], [&"runner", "Heretics! Under our feet!"]]},
	{"when": &"after_report", "kind": &"react", "not": [&"report"], "say": [[&"doubter", "There was a runner just now."], [&"bystander", "And?"], [&"doubter", "And now there isn't."]]},
	{"when": &"danger", "kind": &"react", "say": [[&"afraid", "Is it angry with us?", {"mood": &"fear"}], [&"brother", "It's angry with you.", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"guard", "Halcyon, look over here! Quickly!", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"doubter", "So somebody does listen."]]},
	{"when": &"known", "kind": &"react", "say": [[&"brother", "Don't say its name!", {"mood": &"fear"}], [&"afraid", "I only thought it."]]},

	# --- After the win ----------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "say": [[&"believer", "Same place tomorrow?"], [&"believer2", "Quietly."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"doubter", "What happened to you?"], [&"believer", "Somebody answered."]]},
	{"when": &"won", "kind": &"stage", "set": &"after", "say": [[&"believer", "I'll bring a candle next time."]]},

	# --- The last line of a lost night ----------------------------------------------------------------------------------------------------------------------------------
	{"when": &"end_gaze", "kind": &"last", "say": [[&"witness", "The Temple knows. All of it."]], "anywhere": true},
	{"when": &"end_few", "kind": &"last", "say": [[&"doubter", "I waited. Nobody answered me."]]},
	{"when": &"end_few", "kind": &"last", "say": [[&"witness", "Maybe somebody listens next year."]], "anywhere": true},

	# --- Between the moments ----------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"need", "kind": &"quiet", "say": [[&"doubter", "Just one word. I'd take one word."]]},
	{"when": &"need", "kind": &"quiet", "say": [[&"doubter", "Cold hands. Warm soup. Please."]]},
	{"when": &"kept", "kind": &"quiet", "say": [[&"brother", "Stay close. Where I can see you."]]},
	{"when": &"kept", "kind": &"quiet", "say": [[&"afraid", "I didn't do anything."]]},
	{"when": &"guard", "kind": &"quiet", "say": [[&"guard", "Watching a hole in the ground."]]},
	{"when": &"guard", "kind": &"quiet", "say": [[&"guard", "Don't yawn. Halcyon sees yawns."]]},
	{"when": &"patrol", "kind": &"quiet", "say": [[&"patrol", "Round and round we go."]]},
	{"when": &"waits", "kind": &"quiet", "say": [[&"comer", "Breathe. Look at the sky. Breathe."]]},
	{"when": &"first", "kind": &"quiet", "won": true, "say": [[&"believer", "I want to sing. I'd better not."]]},
	{"when": &"first", "kind": &"quiet", "won": true, "say": [[&"believer", "Nobody must see me smile."]]},
]
